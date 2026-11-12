#!/usr/bin/env python3
"""Fabrication outputs for PCBWay: Gerber zip, BOM and centroid per board.

  python3 fab.py backpack/backpack-routed.kicad_pcb backpack
  python3 fab.py satellite/satellite-routed.kicad_pcb satellite

Needs kicad-cli (KiCad 9). Writes ../fab/<name>/:
  <name>-gerbers.zip     copper, mask, paste, silkscreen, outline + Excellon drills
  <name>-bom.csv         grouped, PCBWay columns; DNP parts, test points and holes left out
  <name>-centroid.csv    Designator, Mid X, Mid Y, Layer, Rotation (mm, same origin as the Gerbers)
Boards with optional parts (VARIANTS) get one subfolder per variant instead, each with
the same Gerbers and its own BOM/centroid, e.g. fab/satellite/with-co2 and without-co2.
"""
import collections
import csv
import os
import shutil
import subprocess
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_netlist as g  # noqa: E402

LAYERS = "F.Cu,B.Cu,F.Paste,B.Paste,F.Silkscreen,B.Silkscreen,F.Mask,B.Mask,Edge.Cuts"
SKIP = ("TP", "H")   # test points and mounting holes are not parts
# Order variants: name -> {variant folder: refs left off}
VARIANTS = {"satellite": {"with-co2": [], "without-co2": ["U2", "C2"]}}

# Manufacturer part numbers / descriptions for PCBWay. Passives: "any equivalent".
PARTS = {
    "THVD1406DR": ("Texas Instruments", "THVD1406DR", "RS-485 transceiver, auto-direction, 3-5.5 V"),
    "TCA9554PWR": ("Texas Instruments", "TCA9554PWR", "I2C 8-bit I/O expander"),
    "74LVC1G32": ("Texas Instruments", "SN74LVC1G32DBVR", "single 2-input OR gate"),
    "TLV75533PDBVR": ("Texas Instruments", "TLV75533PDBVR", "LDO 3.3 V 500 mA"),
    "AO3401A": ("Alpha & Omega", "AO3401A", "P-MOSFET -30 V, reverse polarity protection"),
    "SMBJ6.0A": ("Littelfuse", "SMBJ6.0A", "TVS 6.0 V stand-off, unidirectional"),
    "SM712": ("Semtech", "SM712.TCT", "RS-485 TVS array -7/+12 V"),
    "CPC1017N": ("IXYS / Littelfuse", "CPC1017NTR", "optoMOS relay SPST-NO (alt: Toshiba TLP170A)"),
    "PTC 0.75A hold": ("Bourns", "MF-NSMF075-2", "PTC resettable fuse 0.75 A hold, 6 V max, 1206 (bus measures 5.5 V)"),
    "LED green": ("", "", "LED green 0603, any equivalent"),
    "Wall 5V/GND/A/B": ("Phoenix Contact", "1770908", "PTSM 0,5/ 4-2,5-H THR R32: push-in terminal 4p 2.5 mm, horizontal, reflow (THR)"),
    "MaTouch 5V out": ("Phoenix Contact", "1770953", "PTSM 0,5/ 2-2,5-V THR R44: push-in terminal 2p 2.5 mm, vertical, reflow (THR)"),
    "MaTouch I2C (J1)": ("Molex", "53398-0471", "PicoBlade 4p vertical SMD"),
    "MaTouch UART (J2)": ("Molex", "53398-0471", "PicoBlade 4p vertical SMD"),
    "SHT45 satellite": ("JST", "BM04B-SRSS-TB", "JST-SH 4p vertical SMD"),
    "to backpack J5": ("JST", "SM04B-SRSS-TB", "JST-SH 4p horizontal SMD"),
    "SHT45-AD1B": ("Sensirion", "SHT45-AD1B-R2", "temperature/humidity sensor, I2C 0x44"),
    "STCC4": ("Sensirion", "STCC4-D-R3", "CO2 sensor, I2C 0x64 (OPTIONAL: leave U2 + C2 off for no CO2; DigiKey 1649-STCC4-D-R3CT-ND, Farnell 4722718)"),
}


def describe(value, footprint):
    if value in PARTS:
        return PARTS[value]
    pkg = footprint.split(":")[1].split("_")[1]
    if footprint.startswith("Resistor_SMD"):
        return ("", "", f"resistor {value} 1% {pkg}, any equivalent")
    if footprint.startswith("Capacitor_SMD"):
        rating = "10 V X5R" if value == "22uF" else "16 V X7R" if value == "1uF" else "50 V X7R"
        return ("", "", f"capacitor {value} {rating} {pkg}, any equivalent")
    return ("", "", value)


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f"failed: {' '.join(cmd)}\n{r.stdout}\n{r.stderr}")


def main(pcb, name):
    base = os.path.join(HERE, "..", "fab", name)
    shutil.rmtree(base, ignore_errors=True)
    variants = VARIANTS.get(name)
    if not variants:
        build(pcb, name, base, [])
        return
    for variant, omit in variants.items():
        build(pcb, name, os.path.join(base, variant), omit, f"{name}-{variant}")


def build(pcb, name, out, omit, label=None):
    label = label or name
    spec = {"backpack": g.bp, "satellite": g.sat}[name]
    tmp = os.path.join(out, "gerbers")
    os.makedirs(tmp)
    run(["kicad-cli", "pcb", "export", "gerbers", "--layers", LAYERS, "-o", tmp + "/", pcb])
    run(["kicad-cli", "pcb", "export", "drill", "--format", "excellon", "--excellon-units", "mm",
         "-o", tmp + "/", pcb])
    with zipfile.ZipFile(os.path.join(out, f"{label}-gerbers.zip"), "w", zipfile.ZIP_DEFLATED) as z:
        for f in sorted(os.listdir(tmp)):
            z.write(os.path.join(tmp, f), f)
    shutil.rmtree(tmp)

    # BOM, grouped by value + footprint
    groups = collections.OrderedDict()
    for ref, value, fp, mpn, note, dnp in spec.parts:
        if dnp or ref.startswith(SKIP) or ref in omit:
            continue
        groups.setdefault((value, fp), []).append(ref)
    with open(os.path.join(out, f"{label}-bom.csv"), "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["Item #", "Designator", "Qty", "Manufacturer", "Mfg Part #", "Description / Value",
                    "Package / Footprint", "Type"])
        for i, ((value, fp), refs) in enumerate(groups.items(), start=1):
            mfr, mpn, desc = describe(value, fp)
            tht = "THT" if "THR" in fp or "MountingHole" in fp else "SMD"
            w.writerow([i, ",".join(refs), len(refs), mfr, mpn, desc, fp.split(":")[1], tht])

    # centroid from KiCad's position file
    pos = os.path.join(out, "pos.csv")
    run(["kicad-cli", "pcb", "export", "pos", "--format", "csv", "--units", "mm", "--side", "both",
         "--exclude-dnp", "-o", pos, pcb])
    keep = {ref for refs in groups.values() for ref in refs}
    with open(pos) as f, open(os.path.join(out, f"{label}-centroid.csv"), "w", newline="") as o:
        w = csv.writer(o)
        w.writerow(["Designator", "Mid X", "Mid Y", "Layer", "Rotation"])
        for row in csv.DictReader(f):
            if row["Ref"] in keep:
                w.writerow([row["Ref"], row["PosX"], row["PosY"],
                            "Top" if row["Side"] == "top" else "Bottom", row["Rot"]])
    os.remove(pos)
    missing = keep - {r[0] for r in csv.reader(open(os.path.join(out, f"{label}-centroid.csv")))}
    print(f"{label}: gerbers + {len(groups)} BOM lines ({len(keep)} parts) + centroid"
          + (f"; NOT in centroid: {sorted(missing)}" if missing else ""))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
