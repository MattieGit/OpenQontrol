#!/usr/bin/env python3
"""Autoroute a board with Freerouting and add GND planes.

  python3 route.py backpack/backpack.kicad_pcb [passes]
  python3 route.py satellite/satellite.kicad_pcb --manual   # already routed: planes only

Exports Specctra DSN, runs Freerouting headless (FREEROUTING_JAR, default
/opt/freerouting/freerouting.jar), imports the SES, adds GND zones on both
layers, fills them and saves <name>-routed.kicad_pcb next to the input.
Review the result in KiCad before ordering: autorouted boards are a starting point.
"""
import os
import subprocess
import sys

import pcbnew

JAR = os.environ.get("FREEROUTING_JAR", "/opt/freerouting/freerouting.jar")


def gnd_zone(board, layer, net, outline_bbox):
    zone = pcbnew.ZONE(board)
    zone.SetLayer(layer)
    zone.SetNet(net)
    zone.SetLocalClearance(pcbnew.FromMM(0.3))
    zone.SetMinThickness(pcbnew.FromMM(0.25))
    zone.SetPadConnection(pcbnew.ZONE_CONNECTION_FULL)  # solid: no starved thermals on the small THT pads
    poly = zone.Outline()
    poly.NewOutline()
    for x, y in ((outline_bbox.GetLeft(), outline_bbox.GetTop()), (outline_bbox.GetRight(), outline_bbox.GetTop()),
                 (outline_bbox.GetRight(), outline_bbox.GetBottom()), (outline_bbox.GetLeft(), outline_bbox.GetBottom())):
        poly.Append(x, y)
    board.Add(zone)


def edge_keepout(board, width_mm=0.8, segments=96, round_board=True):
    """No-tracks/no-vias ring along the outline: Freerouting ignores KiCad's
    copper-to-edge clearance, but it does respect keepout areas."""
    import math
    bbox = board.GetBoardEdgesBoundingBox()
    cx, cy = bbox.GetCenter().x, bbox.GetCenter().y
    r_out = bbox.GetWidth() / 2 + pcbnew.FromMM(0.5)
    r_in = bbox.GetWidth() / 2 - pcbnew.FromMM(width_mm)
    w = pcbnew.FromMM(width_mm)
    o = pcbnew.FromMM(0.5)
    zone = pcbnew.ZONE(board)
    zone.SetIsRuleArea(True)
    zone.SetDoNotAllowTracks(True)
    zone.SetDoNotAllowVias(True)
    zone.SetDoNotAllowPads(False)
    zone.SetDoNotAllowFootprints(False)
    if hasattr(zone, "SetDoNotAllowCopperPour"):
        zone.SetDoNotAllowCopperPour(False)
    ls = pcbnew.LSET()
    ls.AddLayer(pcbnew.F_Cu)
    ls.AddLayer(pcbnew.B_Cu)
    zone.SetLayerSet(ls)
    poly = zone.Outline()
    poly.NewOutline()
    if round_board:
        for i in range(segments):
            a = 2 * math.pi * i / segments
            poly.Append(int(cx + r_out * math.cos(a)), int(cy + r_out * math.sin(a)))
        poly.NewHole()
        for i in range(segments):
            a = -2 * math.pi * i / segments
            poly.Append(int(cx + r_in * math.cos(a)), int(cy + r_in * math.sin(a)), 0, 0)
    else:
        l, t, r, btm = bbox.GetLeft(), bbox.GetTop(), bbox.GetRight(), bbox.GetBottom()
        for x, y in ((l - o, t - o), (r + o, t - o), (r + o, btm + o), (l - o, btm + o)):
            poly.Append(x, y)
        poly.NewHole()
        for x, y in ((l + w, t + w), (l + w, btm - w), (r - w, btm - w), (r - w, t + w)):
            poly.Append(x, y, 0, 0)
    board.Add(zone)


def main(path, passes):
    base = os.path.splitext(path)[0]
    out = base + "-routed.kicad_pcb"
    if os.path.exists(out):
        os.remove(out)   # a failed run must not leave the previous result behind
    board = pcbnew.LoadBoard(path)
    bbox = board.GetBoardEdgesBoundingBox()
    if passes:
        round_board = abs(bbox.GetWidth() - bbox.GetHeight()) < pcbnew.FromMM(0.1)
        edge_keepout(board, width_mm=0.8 if round_board else 0.5, round_board=round_board)
    if passes:
        dsn, ses = base + ".dsn", base + ".ses"
        if not pcbnew.ExportSpecctraDSN(board, dsn):
            sys.exit("DSN export failed")
        cmd = ["java", "-jar", JAR, "-de", dsn, "-do", ses, "--router.autorouter.max_passes", str(passes),
               "--gui.enabled=false"]
        print(" ".join(cmd))
        subprocess.run(cmd, check=True, timeout=1800)
        if not pcbnew.ImportSpecctraSES(board, ses):
            sys.exit("SES import failed")
    gnd = board.FindNet("GND")
    bbox = board.GetBoardEdgesBoundingBox()
    for layer in (pcbnew.F_Cu, pcbnew.B_Cu):
        gnd_zone(board, layer, gnd, bbox)
    pcbnew.ZONE_FILLER(board).Fill(board.Zones())
    pcbnew.SaveBoard(out, board)
    print("saved", out)


if __name__ == "__main__":
    arg = sys.argv[2] if len(sys.argv) > 2 else "30"
    main(sys.argv[1], 0 if arg == "--manual" else int(arg))
