#!/usr/bin/env python3
"""Long-running capture of the LinQ <-> Qube Modbus RTU bus via the MaTouch sniffer.

Reads `esphome logs` output on stdin (the firmware logs every received chunk as
`[bus]: <micros> <HEX>`), reassembles CRC-valid Modbus RTU frames and writes to OUTDIR:

  raw.log      every bus chunk: host time, device micros, hex (for re-analysis)
  changes.log  first value and every change per (table, address), and every write
  stats.json   frame counts per function/address, junk bytes, response latency
               and poll-period figures (device clock), rewritten every 5 minutes

Usage (on the ESPHome server):
  esphome logs thermostat-knob.yaml --device <device-ip> | bus_capture.py OUTDIR
"""
import json
import os
import re
import struct
import sys
import time
from collections import Counter, defaultdict
from datetime import datetime

BAUD = 38400
CHAR_US = 10 * 1_000_000 / BAUD          # one 8N1 character on the wire
CHUNK_TIMEOUT_US = 2000                   # uart debug `after: timeout`
LINE = re.compile(r"\[bus[^\]]*\]:\s*(\d+)\s+([0-9A-F]+)")
ANSI = re.compile(r"\x1b\[[0-9;]*m")
TABLES = {1: "coil", 2: "discrete", 3: "holding", 4: "input"}


def crc16(data):
    crc = 0xFFFF
    for b in data:
        crc ^= b
        for _ in range(8):
            crc = (crc >> 1) ^ 0xA001 if crc & 1 else crc >> 1
    return crc


def crc_ok(frame):
    return len(frame) >= 4 and crc16(frame[:-2]) == frame[-2] | frame[-1] << 8


def candidates(buf, i):
    """Possible frame lengths at buf[i], most specific first."""
    if len(buf) - i < 4 or buf[i] != 1:
        return []
    fc = buf[i + 1] & 0x7F
    out = []
    if buf[i + 1] & 0x80:
        return [5]                                    # exception response
    if fc in (1, 2, 3, 4):
        if len(buf) - i >= 3:
            out.append(5 + buf[i + 2])                # response
        out.append(8)                                 # request
    elif fc in (5, 6):
        out.append(8)                                 # request == echo response
    elif fc in (15, 16):
        if len(buf) - i >= 7:
            out.append(9 + buf[i + 6])                # request
        out.append(8)                                 # response
    return out


def now():
    return datetime.now().isoformat(timespec="milliseconds")


class Capture:
    def __init__(self, outdir):
        os.makedirs(outdir, exist_ok=True)
        self.outdir = outdir
        self.raw = open(os.path.join(outdir, "raw.log"), "a", buffering=1)
        self.chg = open(os.path.join(outdir, "changes.log"), "a", buffering=1)
        self.buf = bytearray()
        self.buf_t0 = None                 # device micros of buf[0] (estimated)
        self.values = {}                   # (table, addr) -> value
        self.pending = None                # (fc, start, count, t_end_us)
        self.frames = Counter()
        self.junk = 0
        self.latency = []                  # request end -> response start, us
        self.last_poll = {}                # (fc, start, count) -> t
        self.period = defaultdict(list)
        self.write_last = {}
        self.nchanges = Counter()          # per key: chatty keys (counters, room temp) get rate-limited
        self.logged_at = {}
        self.suppressed = Counter()
        self.t_stats = time.time()
        self.chg.write(f"# capture started {now()}\n")

    def feed(self, micros, data):
        # chunk is logged after a 2 ms quiet time: estimate when its first byte arrived
        t_start = micros - CHUNK_TIMEOUT_US - len(data) * CHAR_US
        if not self.buf:
            self.buf_t0 = t_start
        self.buf += data
        self.parse()
        if time.time() - self.t_stats > 300:
            self.dump_stats()

    def parse(self):
        i = 0
        while i < len(self.buf):
            lens = candidates(self.buf, i)
            if not lens:
                if len(self.buf) - i < 4:
                    break
                i += 1
                self.junk += 1
                continue
            need_more = False
            for n in lens:
                if len(self.buf) - i < n:
                    need_more = True
                    continue
                frame = bytes(self.buf[i:i + n])
                if crc_ok(frame):
                    t0 = self.buf_t0 + i * CHAR_US
                    self.frame(frame, t0, t0 + n * CHAR_US)
                    i += n
                    break
            else:
                if need_more:
                    break
                i += 1
                self.junk += 1
        del self.buf[:i]
        self.buf_t0 = (self.buf_t0 or 0) + i * CHAR_US

    def set(self, table, addr, value, how, log=True):
        key = (table, addr)
        old = self.values.get(key)
        if old != value:
            self.values[key] = value
            if not log:
                return
            self.line(key, f"{how} {table} {addr} = {self.fmt(table, value)}  "
                           f"({'first' if old is None else 'was ' + self.fmt(table, old)})")

    def line(self, key, text):
        # one-off changes are logged at once; a key that has changed 30+ times
        # (counter, room temperature) is logged at most every 10 min; raw.log has everything
        self.nchanges[key] += 1
        t = time.time()
        if self.nchanges[key] > 30 and t - self.logged_at.get(key, 0) < 600:
            self.suppressed[key] += 1
            return
        n = self.suppressed.pop(key, 0)
        self.logged_at[key] = t
        self.chg.write(f"{now()} {text}" + (f"  [+{n} changes not shown]" if n else "") + "\n")

    @staticmethod
    def fmt(table, v):
        if table in ("coil", "discrete"):
            return str(v)
        f = struct.unpack(">f", struct.pack(">I", v << 16))[0]
        return f"0x{v:04X} ({v}, f32hi {f:.4g})"

    def frame(self, f, t0, t1):
        fc = f[1]
        if fc & 0x80:
            self.frames[f"exception fc{fc & 0x7F} code{f[2]}"] += 1
            self.chg.write(f"{now()} EXCEPTION fc{fc & 0x7F} code {f[2]}\n")
            self.pending = None
            return
        if fc in (1, 2, 3, 4) and len(f) == 8 and (self.pending is None or len(f) != 5 + f[2]):
            start, count = struct.unpack(">HH", f[2:6])
            self.pending = (fc, start, count, t1)
            self.frames[f"read fc{fc} {start}+{count}"] += 1
            key = (fc, start, count)
            if key in self.last_poll:
                self.period[f"fc{fc} {start}+{count}"].append((t0 - self.last_poll[key]) / 1e6)
            self.last_poll[key] = t0
            return
        if fc in (1, 2, 3, 4):
            if not self.pending or self.pending[0] != fc:
                self.frames[f"orphan response fc{fc}"] += 1
                return
            _, start, count, treq = self.pending
            self.pending = None
            self.latency.append(t0 - treq)
            data = f[3:-2]
            if fc in (1, 2):
                for k in range(count):
                    self.set(TABLES[fc], start + k, data[k // 8] >> (k % 8) & 1, "R")
            else:
                for k in range(min(count, len(data) // 2)):
                    self.set(TABLES[fc], start + k, data[2 * k] << 8 | data[2 * k + 1], "R")
            return
        if fc in (5, 6, 15, 16):
            start = struct.unpack(">H", f[2:4])[0]
            if len(f) == 8 and fc in (15, 16):
                self.frames[f"write ack fc{fc} {start}"] += 1        # slave response
                return
            self.frames[f"write fc{fc} {start}"] += 1
            if fc == 5:
                vals = [(start, 1 if f[4] == 0xFF else 0)]
                table = "coil"
            elif fc == 6:
                vals = [(start, f[4] << 8 | f[5])]
                table = "holding"
            elif fc == 15:
                count = struct.unpack(">H", f[4:6])[0]
                vals = [(start + k, f[7 + k // 8] >> (k % 8) & 1) for k in range(count)]
                table = "coil"
            else:
                count = struct.unpack(">H", f[4:6])[0]
                vals = [(start + k, f[7 + 2 * k] << 8 | f[8 + 2 * k]) for k in range(count)]
                table = "holding"
            for addr, v in vals:
                self.set(table, addr, v, "W", log=not (fc == 16 and len(vals) == 2))
            # a float written as 2 registers: log the full value once per change
            if fc == 16 and len(vals) == 2:
                fv = struct.unpack(">f", f[7:11])[0]
                key = (start, bytes(f[7:11]))      # raw bytes: int pairs (1007 = setpoint x10) are tiny floats
                if self.write_last.get(start) != key:
                    self.write_last[start] = key
                    self.line(("f32", start), f"W holding {start} f32 = {fv:.4g}")
            self.pending = None

    def dump_stats(self):
        self.t_stats = time.time()
        lat = sorted(self.latency)

        def pct(a, p):
            return round(a[min(len(a) - 1, int(p * len(a)))] / 1000, 2) if a else None
        periods = {k: {"n": len(v), "median_s": sorted(v)[len(v) // 2], "max_s": max(v)}
                   for k, v in self.period.items() if v}
        stats = {"updated": now(), "junk_bytes": self.junk, "frames": dict(self.frames.most_common()),
                 "response_latency_ms": {"n": len(lat), "min": pct(lat, 0), "p50": pct(lat, .5),
                                         "p99": pct(lat, .99), "max": pct(lat, 1)},
                 "poll_period": periods, "known_values": len(self.values)}
        tmp = os.path.join(self.outdir, "stats.json.tmp")
        json.dump(stats, open(tmp, "w"), indent=1)
        os.replace(tmp, os.path.join(self.outdir, "stats.json"))


def main():
    cap = Capture(sys.argv[1])
    last, wraps = None, 0
    for line in sys.stdin:
        m = LINE.search(ANSI.sub("", line))
        if not m:
            if "Disconnected" in line or "Error" in line or "Successfully connected" in line:
                cap.chg.write(f"{now()} # {ANSI.sub('', line).strip()}\n")
            continue
        micros, hexs = int(m.group(1)), m.group(2)
        # micros() is 32 bit: it wraps every 71.6 min; a big jump back is a reboot
        if last is not None and micros < last:
            if last - micros > 2**31:
                wraps += 1
            else:
                cap.chg.write(f"{now()} # device clock went back: reboot\n")
                cap.last_poll.clear()
                cap.pending = None
        last = micros
        micros += wraps * 2**32
        cap.raw.write(f"{now()} {micros} {hexs}\n")
        if len(hexs) % 2 == 0:
            cap.feed(micros, bytes.fromhex(hexs))
    cap.dump_stats()


if __name__ == "__main__":
    main()
