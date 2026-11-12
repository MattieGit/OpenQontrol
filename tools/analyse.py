#!/usr/bin/env python3
"""analyse.py RAWLOG: full-capture summary of LinQ writes, timing, gaps (uses bus_capture_new)."""
import json, os, struct, sys
from collections import defaultdict, Counter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bus_capture as bc
import tempfile

cur = [""]
bc.now = lambda: cur[0]
writes = defaultdict(list)          # key -> [(t, value)] on change
wcount = Counter()
last = {}
class Cap(bc.Capture):
    def frame(self, f, t0, t1):
        fc = f[1]
        if fc in (5, 6, 15, 16) and not (len(f) == 8 and fc in (15, 16)):
            start = struct.unpack(">H", f[2:4])[0]
            if fc == 16:
                n = struct.unpack(">H", f[4:6])[0]
                d = f[7:7 + 2 * n]
                if n == 2:
                    fv = struct.unpack(">f", d)[0]
                    hi, lo = struct.unpack(">HH", d)
                    v = round(fv, 3) if abs(fv) > 1e-6 else f"int {hi},{lo}"
                else:
                    v = struct.unpack(">%dH" % n, d)
                    v = v[0] if n == 1 else v
                key = f"hr{start}"
            elif fc == 15:
                v = f[7] & 1
                key = f"coil{start}"
            else:
                v = f[4:6].hex(); key = f"fc{fc}_{start}"
            wcount[key] += 1
            if last.get(key) != v:
                last[key] = v
                writes[key].append((cur[0], v))
        super().frame(f, t0, t1)
cap = Cap(tempfile.mkdtemp())
cap.chg = open("/dev/null", "w")
prev_t = None; gaps = []; last_m = None; wraps = 0
for line in open(sys.argv[1]):
    t, m, h = line.split()
    if prev_t and t[:19] > prev_t[:19]:
        pass
    cur[0] = t
    if prev_t:
        from datetime import datetime
        dt = (datetime.fromisoformat(t) - datetime.fromisoformat(prev_t)).total_seconds()
        if dt > 30: gaps.append((prev_t, t, round(dt)))
    prev_t = t
    m = int(m)
    if last_m is not None and m < last_m:
        cap.pending = None; cap.last_poll.clear()
    last_m = m
    if len(h) % 2 == 0:
        cap.feed(m, bytes.fromhex(h))
cap.dump_stats()
st = json.load(open(cap.outdir + "/stats.json"))
out = {"gaps": gaps, "write_counts": dict(wcount), "stats": {k: st[k] for k in ("junk_bytes", "response_latency_ms", "poll_period")},
       "exceptions": {k: v for k, v in st["frames"].items() if "exception" in k or "orphan" in k},
       "writes": {k: (v if len(v) <= 60 else v[:3] + [("...", len(v))] + v[-3:]) for k, v in writes.items()},
       "nchanges": {k: len(v) for k, v in writes.items()}}
json.dump(out, open("analysis.json", "w"), indent=1, default=str)
# coil 19 duty
c = writes.get("coil19", [])
print("coil19 changes", len(c))
