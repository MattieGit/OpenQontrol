#!/usr/bin/env python3
"""Front view (room side) of the MaTouch on the wall adapter, as SVG.

Reads the parameters from adapter_ring.scad and takes the plate outline from
OpenSCAD itself (export_outline=true), so the drawing follows the model. Needs openscad.
  python3 front_view.py            -> front_view.svg next to this script
Convert to PNG with e.g.: rsvg-convert -w 1000 -b white front_view.svg -o front_view.png
"""
import math
import os
import re
import subprocess
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SCAD = open(os.path.join(HERE, "adapter_ring.scad")).read()


def param(name):
    return float(re.search(rf"^{name}\s*=\s*([-0-9.]+)", SCAD, re.M).group(1))


front_d = param("matouch_front_d")
knob_gap = param("knob_gap")
ledge_w = param("ledge_w")
ledge_gap = param("ledge_gap")
ledge_wall = param("ledge_wall")
sat_t = param("sat_t")
sat_parts = param("sat_parts")
sat_fit = param("sat_fit")
under_air = param("under_air")
front_slot_w = param("front_slot_w")
front_slot_h = param("front_slot_h")
plate_d = front_d - 2 * knob_gap
screen_d = 53.0            # 2.1" round IPS, visible area
bezel_d = screen_d + 3.0

# plate + tab outline straight from the model (OpenSCAD's SVG already has y pointing down)
with tempfile.TemporaryDirectory() as tmp:
    out = os.path.join(tmp, "outline.svg")
    subprocess.run(["openscad", "-D", "export_outline=true", "-o", out, os.path.join(HERE, "adapter_ring.scad")],
                   check=True, capture_output=True)
    plate_path = " ".join(re.search(r'<path d="([^"]+)"', open(out).read(), re.S).group(1).split())
# sensor ledge, as in the .scad (SVG y points down)
ledge_top = front_d / 2 + ledge_gap
ledge_h = 2 * ledge_wall + under_air + sat_parts + sat_t + sat_fit
cy = ledge_top + ledge_h / 2
rw, rh = ledge_w / 2, ledge_h / 2
slot_y = ledge_top + ledge_h - ledge_wall - (under_air + sat_parts) / 2   # front slot under the board
vents = [(-front_slot_w / 2, slot_y - front_slot_h / 2, front_slot_w, front_slot_h)]

# Nest-style screen content (as the firmware draws it, scaled from 480 px to screen_d mm)
k = screen_d / 480.0
ticks = []
for i in range(101):
    t = 15 + i * 0.1
    a = (t - 20) * 30 / 180 * math.pi
    active = 20.3 <= t <= 20.5
    r1, r2 = (212 * k, 234 * k)
    ticks.append((a, r1, r2, "#ffffff" if active else "#505050", 0.35 if active else 0.25))
target, room = 20.5, 20.3


def tick(a, r1, r2, color, w):
    s, c = math.sin(a), math.cos(a)
    return (f'<line x1="{r1 * s:.2f}" y1="{-r1 * c:.2f}" x2="{r2 * s:.2f}" y2="{-r2 * c:.2f}" '
            f'stroke="{color}" stroke-width="{w}" stroke-linecap="round"/>')


ta = (target - 20) * 30 / 180 * math.pi
ra = (room - 20) * 30 / 180 * math.pi
R = front_d / 2
top, bottom = -R - 12, cy + rh + 16
W = 2 * max(R, rw) + 120
svg = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{-W / 2:.1f} {top:.1f} {W:.1f} {bottom - top:.1f}" '
       f'width="{W * 10:.0f}" height="{(bottom - top) * 10:.0f}" font-family="Helvetica, Arial, sans-serif">',
       f'<rect x="{-W / 2}" y="{top}" width="{W}" height="{bottom - top}" fill="#efece6"/>',
       # wall adapter (printed part) with the sensor chin
       f'<path d="{plate_path}" fill="#f8f8f6" stroke="#9a978f" stroke-width="0.3"/>']
for vx, vy, vw, vh in vents:
    svg.append(f'<rect x="{vx:.2f}" y="{vy:.2f}" width="{vw}" height="{vh}" rx="{min(vw, vh) / 2}" fill="#6d6a63"/>')
svg += [
    # MaTouch: rotary ring, bezel, screen
    f'<circle r="{R}" fill="#2a2a2c"/>',
    f'<circle r="{R - 0.8}" fill="none" stroke="#3d3d40" stroke-width="0.6"/>',
    *[f'<line x1="{(R - 2.6) * math.sin(a / 180 * math.pi):.2f}" y1="{-(R - 2.6) * math.cos(a / 180 * math.pi):.2f}" '
      f'x2="{(R - 1.2) * math.sin(a / 180 * math.pi):.2f}" y2="{-(R - 1.2) * math.cos(a / 180 * math.pi):.2f}" '
      f'stroke="#38383b" stroke-width="0.35"/>' for a in range(0, 360, 6)],
    f'<circle r="{bezel_d / 2}" fill="#0c0c0d"/>',
    f'<circle r="{screen_d / 2}" fill="#000"/>',
    *[tick(*t) for t in ticks],
    tick(ra, 204 * k, 236 * k, "#ffffff", 0.35),
    tick(ta, 192 * k, 238 * k, "#ffffff", 0.6),
    f'<text x="{178 * k * math.sin(ra - 0.17):.2f}" y="{-178 * k * math.cos(ra - 0.17) + 1.1:.2f}" font-size="{30 * k:.2f}" '
    f'fill="#fff" text-anchor="middle">20,3</text>',
    f'<text x="0" y="{-95 * k:.2f}" font-size="{24 * k:.2f}" fill="#969696" text-anchor="middle" '
    f'letter-spacing="0.4">DOEL</text>',
    f'<text x="{-16 * k:.2f}" y="{50 * k:.2f}" font-size="{150 * k:.2f}" font-weight="300" fill="#fff" '
    f'text-anchor="middle">20</text>',
    f'<text x="{78 * k:.2f}" y="{-22 * k:.2f}" font-size="{56 * k:.2f}" font-weight="300" fill="#fff">5</text>',
    f'<text x="0" y="{98 * k:.2f}" font-size="{24 * k:.2f}" fill="#969696" text-anchor="middle">Buiten 9,7°</text>',
]
# labels
lab = 'font-size="2.6" fill="#4a4740"'
svg += [
    f'<line x1="{R * 0.72:.1f}" y1="{-R * 0.72:.1f}" x2="{R + 6:.1f}" y2="{-R - 4:.1f}" stroke="#8a867c" stroke-width="0.2"/>',
    f'<text x="{R + 7:.1f}" y="{-R - 3.4:.1f}" {lab}>MaTouch 2.1" rotary</text>',
    f'<text x="{R + 7:.1f}" y="{-R - 0.4:.1f}" {lab} fill-opacity="0.7">ring turns + presses</text>',
    f'<line x1="{rw:.1f}" y1="{cy:.1f}" x2="{R + 6:.1f}" y2="{cy:.1f}" stroke="#8a867c" stroke-width="0.2"/>',
    f'<text x="{R + 7:.1f}" y="{cy - 0.6:.1f}" {lab}>sensor ledge</text>',
    f'<text x="{R + 7:.1f}" y="{cy + 2.6:.1f}" {lab} fill-opacity="0.7">satellite flat inside, vents below</text>',
    f'<line x1="{-R:.1f}" y1="{bottom - 7:.1f}" x2="{R:.1f}" y2="{bottom - 7:.1f}" stroke="#8a867c" stroke-width="0.25"/>',
    f'<text x="0" y="{bottom - 3.5:.1f}" {lab} text-anchor="middle">Ø {front_d:g} mm (Makerfabs drawing)</text>',
    f'<text x="{-W / 2 + 3:.1f}" y="{top + 5:.1f}" font-size="3.2" fill="#4a4740">Front view, 1:1 geometry from adapter_ring.scad</text>',
    '</svg>',
]
open(os.path.join(HERE, "front_view.svg"), "w").write("\n".join(svg) + "\n")
print(f"plate Ø {plate_d}, ledge to {cy + rh:.1f} mm below centre ({cy + rh - R:.1f} below the ring)")
