#!/usr/bin/env python3
"""replay.py RAWLOG FROM TO [BASELINE_FROM]: decode a raw.log window with bus_capture,
original timestamps, no rate limiting; prints changes/writes from FROM to TO."""
import io, os, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bus_capture as bc
raw, t_from, t_to = sys.argv[1:4]
base = sys.argv[4] if len(sys.argv) > 4 else None
cur = [""]
bc.now = lambda: cur[0]
cap = bc.Capture(tempfile.mkdtemp())
out = io.StringIO()
cap.chg = out
cap.line = lambda key, text: out.write(f"{bc.now()} {text}\n")
for line in open(raw):
    t, micros, hexs = line.split()
    if base and t < base:
        continue
    if t > t_to:
        break
    cur[0] = t
    if len(hexs) % 2 == 0:
        cap.feed(int(micros), bytes.fromhex(hexs))
for l in out.getvalue().splitlines():
    if l[:23] >= t_from and (" W " in l or "first" not in l) and not l.startswith("#"):
        print(l)
