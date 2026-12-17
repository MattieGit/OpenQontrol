#!/usr/bin/env python3
"""Build the backpack and satellite boards (placement, nets, outline) with the
KiCad 9 Python API. Routing is left to KiCad's interactive router (or Freerouting).

Parts and nets come from gen_netlist.py; placement lives here. Run inside the
KiCad 9 environment with the Python API (pcbnew):  python3 build_pcb.py
Output: backpack/backpack.kicad_pcb, satellite/satellite.kicad_pcb (+ .kicad_pro).
"""
import os
import sys

import pcbnew

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_netlist as g  # noqa: E402

FP_BASE = os.environ.get("KICAD_FOOTPRINTS", "/usr/share/kicad/footprints")
LOCAL_LIBS = {"qube_linq_diy": os.path.join(HERE, "lib", "qube_linq_diy.pretty")}   # own footprints
CX, CY = 100.0, 100.0   # board centre on the KiCad page (mm)

# Fixed parts: (x, y, rotation°) relative to the centre; +y = down.
# Top: MaTouch connectors. Left: 5 V out + sensor cable (vertical). Bottom: wall terminal.
BACKPACK_FIXED = {
    "J3": (-8, -18.5, 0), "J4": (6, -18.5, 0),
    "J5": (-17, -8, 0), "J2": (-17, 4, 90),
    "J1": (0, 15.5, 180),
    "H1": (-15.5, 14.5, 0), "H2": (15.5, 14.5, 0),
}
# Everything else is packed automatically: each part goes to the free spot
# (courtyards may not overlap, must stay inside the outline) closest to its
# group's target point, biggest parts first.
BACKPACK_GROUPS = {
    (-6, -10): ["U3", "C7", "R14", "R16", "R17", "D3", "R13", "R15"],   # I2C expander, LED
    (3, -10): ["U4", "C6", "R7"],                                         # TX gate
    (9, -2): ["U2", "C5", "R4", "R5", "R6"],                              # transceiver
    (13, 6): ["K1", "R8", "R9", "K2", "K3", "R10", "R11", "R12"],         # termination/bias
    (7, 10): ["D2"],                                                      # bus TVS near J1 A/B (right)
    (-6, 11): ["F1", "Q1", "R1", "D1", "C1", "C2"],                       # input protection
    (-8, 2): ["U1", "C3", "C4"],                                          # LDO
}
# Parts that must sit next to a specific pad (placed after their anchor):
# decoupling caps at the supply pin, option resistors at their connector,
# test points next to the signal they probe.
BACKPACK_NEAR = {
    "C5": ("U2", "8"), "C6": ("U4", "5"), "C7": ("U3", "16"), "C3": ("U1", "1"), "C4": ("U1", "5"),
    "C1": ("J2", "1"), "C2": ("Q1", "2"),   # bulk at the MaTouch feed, HF at the input
    "R4": ("U2", "2"), "R5": ("U2", "2"), "R6": ("U2", "3"), "R7": ("U4", "2"),
    "R14": ("J3", "2"), "R15": ("J4", "2"), "R16": ("J3", "3"), "R17": ("J3", "4"),
    "TP1": ("D1", "1"), "TP2": ("U1", "5"), "TP3": ("U1", "2"), "TP4": ("D2", "1"), "TP5": ("D2", "2"),
    "TP6": ("J4", "4"), "TP7": ("J4", "3"), "TP8": ("U4", "4"),
    "TP9": ("U3", "9"), "TP10": ("U3", "10"), "TP11": ("U3", "13"),
}
BACKPACK_R = 24.0

# 10 x 18 mm, clips into the adapter ring (no hole). STCC4 (optional) at the top, SHT45 in
# the middle, cable connector at the bottom edge. The STCC4 averages 100 uA: no self-heating
# worth keeping the SHT45 further away for.
SATELLITE_FIXED = {"U2": (0, -5.6, 0), "C2": (3.4, -5.6, 90), "U1": (-1.5, -1.0, 0), "C1": (1.6, -1.0, 90),
                   "J1": (0, 5.6, 0)}
SATELLITE_SIZE = (10, 18)

# Silkscreen pin labels: ref -> (labels by pad number, offset direction (dx, dy) in mm
# from the pad row, text rotation). Labels go once per pad position along the row.
BACKPACK_LABELS = {
    "J1": ({"1": "B", "2": "A", "3": "GND", "4": "5V"}, (0, -4.6), 0),
    "J2": ({"1": "5V", "2": "GND"}, (3.6, 0), 0),
    "J3": ({"1": "GND", "2": "-", "3": "SDA", "4": "SCL"}, (0, 3.9), 90),
    "J4": ({"1": "GND", "2": "-", "3": "RX", "4": "TX"}, (0, 3.9), 90),
    "J5": ({"1": "G", "2": "V", "3": "D", "4": "C"}, (0, 3.2), 0),
}
BACKPACK_TITLE = ("Qube LinQ backpack v0.3", (0, -6))
# Hand-routed satellite (Freerouting cannot fan out the SHT45: its body is a keep-out, so
# tracks must leave pads 1/2 to the left and 3/4 to the right). I2C runs on B.Cu; GND
# reaches U2 pins 3/4, C2 and J1 through the planes added by route.py --manual.
# (net, layer, width, points) relative to the board centre.
SATELLITE_TRACKS = [
    # +3V3: SHT45 -> C1 -> J1 pin 2; STCC4 pins 7+6 -> C2 -> C1
    ("+3V3", "F", 0.25, [(-0.8, -0.6), (0.4, -0.6), (1.6, -0.22)]),
    ("+3V3", "F", 0.25, [(0.4, -0.6), (-0.5, 0.6), (-0.5, 3.6)]),
    ("+3V3", "F", 0.25, [(1.025, -6.75), (1.025, -5.6), (2.6, -5.6), (3.4, -4.82)]),
    ("+3V3", "F", 0.25, [(3.4, -4.82), (3.4, -0.22), (1.6, -0.22)]),
    # GND: SHT45 pin 4 -> C1
    ("GND", "F", 0.25, [(-0.8, -1.4), (0.3, -1.4), (1.6, -1.78)]),
    # SDA: SHT45 pin 1 -> via -> B.Cu -> J1 pin 3; STCC4 pin 5 joins on B.Cu
    ("SDA", "F", 0.2, [(-2.2, -1.4), (-3.6, -1.4)]),
    ("SDA", "B", 0.2, [(-3.6, -1.4), (-3.6, 1.7), (0.5, 2.3)]),
    ("SDA", "F", 0.2, [(0.5, 2.3), (0.5, 3.6)]),
    ("SDA", "F", 0.2, [(1.025, -4.45), (1.025, -3.5)]),
    ("SDA", "B", 0.2, [(1.025, -3.5), (-3.6, -2.2), (-3.6, -1.4)]),
    # SCL: SHT45 pin 2 -> via -> B.Cu -> J1 pin 4; STCC4 pin 1 along the left edge on F.Cu
    ("SCL", "F", 0.2, [(-2.2, -0.6), (-2.9, -0.6), (-2.9, 0.3)]),
    ("SCL", "B", 0.2, [(-2.9, 0.3), (1.5, 1.7), (1.5, 2.3)]),
    ("SCL", "F", 0.2, [(1.5, 2.3), (1.5, 3.6)]),
    ("SCL", "F", 0.2, [(-1.025, -6.75), (-4.2, -6.75), (-4.2, -0.6), (-2.9, -0.6)]),
]
SATELLITE_VIAS = [("SDA", (-3.6, -1.4)), ("SDA", (0.5, 2.3)), ("SDA", (1.025, -3.5)),
                  ("SCL", (-2.9, 0.3)), ("SCL", (1.5, 2.3)),
                  ("GND", (-2.5, -4.0)), ("GND", (2.3, -2.5)),   # stitch the inner F.Cu island ...
                  ("GND", (-3.8, 3.0)), ("GND", (3.8, 3.0))]     # ... and the main F.Cu plane to B.Cu
SATELLITE_LABELS = {}   # too small; J1 uses the standard STEMMA QT pinout (pin 1 = GND, marked)
SATELLITE_TITLE = ("SHT45 QT", (0, 0))


def mm(x, y):
    return pcbnew.VECTOR2I_MM(CX + x, CY + y)


def outline_circle(board, d):
    c = pcbnew.PCB_SHAPE(board)
    c.SetShape(pcbnew.SHAPE_T_CIRCLE)
    c.SetStart(mm(0, 0))
    c.SetEnd(mm(d / 2, 0))
    c.SetLayer(pcbnew.Edge_Cuts)
    c.SetWidth(pcbnew.FromMM(0.1))
    board.Add(c)


def outline_rect(board, w, h):
    r = pcbnew.PCB_SHAPE(board)
    r.SetShape(pcbnew.SHAPE_T_RECT)
    r.SetStart(mm(-w / 2, -h / 2))
    r.SetEnd(mm(w / 2, h / 2))
    r.SetLayer(pcbnew.Edge_Cuts)
    r.SetWidth(pcbnew.FromMM(0.1))
    board.Add(r)


def courtyard_box(fp):
    """Courtyard bounding box (x0, y0, x1, y1) in mm, absolute."""
    try:
        bb = fp.GetCourtyard(pcbnew.F_CrtYd).BBox()
        if bb.GetWidth() > 0:
            return (pcbnew.ToMM(bb.GetLeft()), pcbnew.ToMM(bb.GetTop()),
                    pcbnew.ToMM(bb.GetRight()), pcbnew.ToMM(bb.GetBottom()))
    except Exception:
        pass
    bb = fp.GetBoundingBox(False)
    return (pcbnew.ToMM(bb.GetLeft()), pcbnew.ToMM(bb.GetTop()),
            pcbnew.ToMM(bb.GetRight()), pcbnew.ToMM(bb.GetBottom()))


def pack(fps, fixed, groups, radius, near=None, gap=0.25, margin=0.6, step=0.5):
    """Place the non-fixed footprints next to their group targets, then the
    'near' parts next to their anchor pads."""
    near = near or {}
    rects = []
    for ref, (x, y, rot) in fixed.items():
        fp = fps[ref]
        fp.SetOrientationDegrees(rot)
        fp.SetPosition(mm(x, y))
        rects.append(courtyard_box(fp))
    target = {ref: t for t, refs in groups.items() for ref in refs if ref not in near}
    todo = [r for r in fps if r not in fixed and r in target]
    missing = [r for r in fps if r not in fixed and r not in target and r not in near]
    sizes = {}
    for ref in todo:
        fp = fps[ref]
        fp.SetOrientationDegrees(0)
        fp.SetPosition(mm(0, 0))
        x0, y0, x1, y1 = courtyard_box(fp)
        sizes[ref] = (x0 - CX, y0 - CY, x1 - CX, y1 - CY)   # offsets from the anchor
    for ref in near:
        fp = fps[ref]
        fp.SetOrientationDegrees(0)
        fp.SetPosition(mm(0, 0))
        x0, y0, x1, y1 = courtyard_box(fp)
        sizes[ref] = (x0 - CX, y0 - CY, x1 - CX, y1 - CY)
    todo.sort(key=lambda r: -(sizes[r][2] - sizes[r][0]) * (sizes[r][3] - sizes[r][1]))
    todo += [r for r in near if r in fps]
    n = int(radius / step)
    grid = [(i * step, j * step) for i in range(-n, n + 1) for j in range(-n, n + 1)]
    lim = (radius - margin) ** 2
    for ref in todo:
        ox0, oy0, ox1, oy1 = sizes[ref]
        if ref in near:
            aref, apad = near[ref]
            ap = next(p for p in fps[aref].Pads() if p.GetNumber() == apad).GetPosition()
            tx, ty = pcbnew.ToMM(ap.x) - CX, pcbnew.ToMM(ap.y) - CY
        else:
            tx, ty = target[ref]
        best = None
        for gx, gy in sorted(grid, key=lambda p: (p[0] - tx) ** 2 + (p[1] - ty) ** 2):
            a = (gx + ox0, gy + oy0, gx + ox1, gy + oy1)
            if any(cx * cx + cy * cy > lim for cx in (a[0], a[2]) for cy in (a[1], a[3])):
                continue
            ab = (a[0] + CX - gap, a[1] + CY - gap, a[2] + CX + gap, a[3] + CY + gap)
            if any(ab[0] < r[2] and r[0] < ab[2] and ab[1] < r[3] and r[1] < ab[3] for r in rects):
                continue
            best = (gx, gy, ab)
            break
        if best is None:
            missing.append(ref)
            continue
        fps[ref].SetPosition(mm(best[0], best[1]))
        rects.append(tuple(v for v in best[2]))
    return missing


def silk_text(board, text, x, y, rot=0, size=0.8, layer=None):
    t = pcbnew.PCB_TEXT(board)
    t.SetText(text)
    t.SetPosition(pcbnew.VECTOR2I(pcbnew.FromMM(x), pcbnew.FromMM(y)))
    t.SetTextAngleDegrees(rot)
    t.SetTextSize(pcbnew.VECTOR2I(pcbnew.FromMM(size), pcbnew.FromMM(size)))
    t.SetTextThickness(pcbnew.FromMM(0.15))
    t.SetLayer(layer if layer is not None else pcbnew.F_SilkS)
    board.Add(t)


def add_labels(board, fps, labels, title):
    for ref, (names, (dx, dy), rot) in labels.items():
        fp = fps.get(ref)
        if fp is None:
            continue
        # one label per pad number, at the pad closest to the board centre
        # (push-in terminals have two pads per pole)
        best = {}
        for pad in fp.Pads():
            num = pad.GetNumber()
            if num not in names:
                continue
            p = pad.GetPosition()
            x, y = pcbnew.ToMM(p.x), pcbnew.ToMM(p.y)
            d = (x - CX) ** 2 + (y - CY) ** 2
            if num not in best or d < best[num][0]:
                best[num] = (d, x, y)
        for num, (_, x, y) in best.items():
            silk_text(board, names[num], x + dx, y + dy, rot)
    if title:
        # on the back silkscreen: the back has no parts
        text, (x, y) = title
        t = pcbnew.PCB_TEXT(board)
        t.SetText(text)
        t.SetPosition(pcbnew.VECTOR2I(pcbnew.FromMM(CX + x), pcbnew.FromMM(CY + y)))
        t.SetTextSize(pcbnew.VECTOR2I(pcbnew.FromMM(1.0), pcbnew.FromMM(1.0)))
        t.SetTextThickness(pcbnew.FromMM(0.15))
        t.SetLayer(pcbnew.B_SilkS)
        t.SetMirrored(True)
        board.Add(t)


def add_tracks(board, tracks, vias):
    for net, layer, width, pts in tracks:
        ni = board.FindNet(net)
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            t = pcbnew.PCB_TRACK(board)
            t.SetStart(mm(x0, y0))
            t.SetEnd(mm(x1, y1))
            t.SetWidth(pcbnew.FromMM(width))
            t.SetLayer(pcbnew.F_Cu if layer == "F" else pcbnew.B_Cu)
            t.SetNet(ni)
            board.Add(t)
    for net, (x, y) in vias:
        v = pcbnew.PCB_VIA(board)
        v.SetPosition(mm(x, y))
        try:
            v.SetWidth(pcbnew.F_Cu, pcbnew.FromMM(0.6))   # KiCad 9: per-layer via size
            v.SetWidth(pcbnew.B_Cu, pcbnew.FromMM(0.6))
        except TypeError:
            v.SetWidth(pcbnew.FromMM(0.6))
        v.SetDrill(pcbnew.FromMM(0.3))
        v.SetNet(board.FindNet(net))
        board.Add(v)


def build(spec, fixed, groups, path, outline, radius=None, labels=None, title=None, fine=False, tracks=None,
          near=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    board = pcbnew.NewBoard(path)
    outline(board)
    if fine:
        # 0.8 mm pitch sensor: 0.2 mm tracks / 0.15 mm clearance (standard at PCBWay)
        default = board.GetDesignSettings().m_NetSettings.GetDefaultNetclass()
        default.SetTrackWidth(pcbnew.FromMM(0.2))
        default.SetClearance(pcbnew.FromMM(0.15))
    nets = {}
    for name in sorted(spec.nets):
        ni = pcbnew.NETINFO_ITEM(board, name)
        board.Add(ni)
        nets[name] = ni
    # 0.5 mm tracks for the 5 V path (the MaTouch draws up to ~0.5 A); the rest
    # uses the default class. GND stays default: it must reach 0.65 mm pitch pins,
    # and the GND planes carry the current.
    ns = board.GetDesignSettings().m_NetSettings
    power = pcbnew.NETCLASS("Power")
    power.SetTrackWidth(pcbnew.FromMM(0.5))
    power.SetClearance(pcbnew.FromMM(0.2))
    power.SetViaDiameter(pcbnew.FromMM(0.8))
    power.SetViaDrill(pcbnew.FromMM(0.4))
    ns.SetNetclass("Power", power)
    ns.SetNetclassPatternAssignment("+5V*", "Power")
    ns.RecomputeEffectiveNetclasses()
    for name, ni in nets.items():
        if name.startswith("+5V"):
            ni.SetNetClass(ns.GetNetClassByName("Power"))
    pad_net = {}
    for net, nodes in spec.nets.items():
        for ref, pin in nodes:
            pad_net[(ref, pin)] = nets[net]
    problems = []
    fps = {}
    for ref, value, fp_id, mpn, note, dnp in spec.parts:
        lib, name = fp_id.split(":")
        fp = pcbnew.FootprintLoad(LOCAL_LIBS.get(lib, f"{FP_BASE}/{lib}.pretty"), name)
        if fp is None:
            problems.append(f"{ref}: footprint {fp_id} not found")
            continue
        fp.SetReference(ref)
        fp.SetValue(value)
        fp.Value().SetVisible(False)
        fp.Reference().SetTextSize(pcbnew.VECTOR2I(pcbnew.FromMM(0.8), pcbnew.FromMM(0.8)))
        fp.Reference().SetTextThickness(pcbnew.FromMM(0.15))
        if dnp:
            try:
                fp.SetDNP(True)
                fp.SetExcludedFromBOM(True)
            except AttributeError:
                pass
        for key, val in (("MPN", mpn), ("Note", note)):
            if val:
                try:
                    fp.SetField(key, val)
                    fp.GetFieldByName(key).SetVisible(False)
                except Exception:
                    pass
        board.Add(fp)
        fps[ref] = fp
        for pad in fp.Pads():
            ni = pad_net.get((ref, pad.GetNumber()))
            if ni is not None:
                pad.SetNet(ni)
    if groups:
        for ref in pack(fps, fixed, groups, radius, near):
            problems.append(f"{ref}: could not be placed")
    else:
        for ref, (x, y, rot) in fixed.items():
            fps[ref].SetOrientationDegrees(rot)
            fps[ref].SetPosition(mm(x, y))
    if labels is not None:
        add_labels(board, fps, labels, title)
    if tracks:
        add_tracks(board, *tracks)
    pads = {(p.GetParentFootprint().GetReference(), p.GetNumber()) for p in board.GetPads()}
    for key in pad_net:
        if key not in pads:
            problems.append(f"pin {key[0]}.{key[1]} has no pad in the footprint")
    pcbnew.SaveBoard(path, board)
    print(f"{path}: {len(spec.parts)} footprints, {len(spec.nets)} nets")
    for p in problems:
        print("  PROBLEM:", p)


if __name__ == "__main__":
    build(g.bp, BACKPACK_FIXED, BACKPACK_GROUPS, os.path.join(HERE, "backpack", "backpack.kicad_pcb"),
          lambda b: outline_circle(b, 2 * BACKPACK_R), BACKPACK_R, BACKPACK_LABELS, BACKPACK_TITLE,
          near=BACKPACK_NEAR)
    build(g.sat, SATELLITE_FIXED, None, os.path.join(HERE, "satellite", "satellite.kicad_pcb"),
          lambda b: outline_rect(b, *SATELLITE_SIZE), None, SATELLITE_LABELS, SATELLITE_TITLE, fine=True,
          tracks=(SATELLITE_TRACKS, SATELLITE_VIAS))
