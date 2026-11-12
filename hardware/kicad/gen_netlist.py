#!/usr/bin/env python3
"""Generate KiCad netlists + BOMs for the backpack and the SHT45 satellite.

Single source of truth for parts and connections (spec: docs/backpack-pcb-spec.md).
Output, next to this script:
  backpack.net, satellite.net    import in Pcbnew: File > Import > Netlist
  bom-backpack.csv, bom-satellite.csv

Pin numbers follow the KiCad standard footprints named below. Parts marked
"VERIFY" in the notes column must be checked against the datasheet/footprint
before ordering. Run: python3 gen_netlist.py
"""
import csv
import os
import uuid

HERE = os.path.dirname(os.path.abspath(__file__))

R0603 = "Resistor_SMD:R_0603_1608Metric"
C0603 = "Capacitor_SMD:C_0603_1608Metric"
C0805 = "Capacitor_SMD:C_0805_2012Metric"
SOT23 = "Package_TO_SOT_SMD:SOT-23"
SOT235 = "Package_TO_SOT_SMD:SOT-23-5"
SOP4 = "Package_SO:SOP-4_3.8x4.1mm_P2.54mm"
TP = "TestPoint:TestPoint_Pad_D1.0mm"
PICOBLADE = "Connector_Molex:Molex_PicoBlade_53398-0471_1x04-1MP_P1.25mm_Vertical"
JSTSH = "Connector_JST:JST_SH_SM04B-SRSS-TB_1x04-1MP_P1.00mm_Horizontal"
JSTSH_V = "Connector_JST:JST_SH_BM04B-SRSS-TB_1x04-1MP_P1.00mm_Vertical"


class Board:
    def __init__(self, name):
        self.name = name
        self.parts = []      # (ref, value, footprint, mpn, note, dnp)
        self.nets = {}       # net -> [(ref, pin)]

    def part(self, ref, value, footprint, mpn="", note="", dnp=False, **pins):
        """pins: pad=net, e.g. part("R1", "10k", R0603, _1="A", _2="B")."""
        self.parts.append((ref, value, footprint, mpn, note, dnp))
        for pad, net in pins.items():
            if net:
                self.nets.setdefault(net, []).append((ref, pad.lstrip("_")))

    def r(self, ref, value, a, b, note="", dnp=False):
        self.part(ref, value, R0603, note=note, dnp=dnp, _1=a, _2=b)

    def c(self, ref, value, a, b, fp=C0603):
        self.part(ref, value, fp, _1=a, _2=b)

    def write(self):
        comps = []
        for ref, value, fp, mpn, note, dnp in self.parts:
            fields = f'(field (name "MPN") "{mpn}") (field (name "Note") "{note}")'
            if dnp:
                fields += ' (field (name "DNP") "yes")'
            comps.append(
                f'    (comp (ref "{ref}") (value "{value}") (footprint "{fp}")\n'
                f'      (fields {fields})\n'
                f'      (libsource (lib "qube-linq-diy") (part "{value}") (description ""))\n'
                f'      (sheetpath (names "/") (tstamps "/"))\n'
                f'      (tstamps "{uuid.uuid5(uuid.NAMESPACE_URL, self.name + ref)}"))')
        nets = []
        for code, (net, nodes) in enumerate(sorted(self.nets.items()), start=1):
            n = " ".join(f'(node (ref "{r}") (pin "{p}"))' for r, p in nodes)
            nets.append(f'    (net (code "{code}") (name "{net}") {n})')
        text = ('(export (version "E")\n'
                f'  (design (source "gen_netlist.py") (tool "gen_netlist.py") (sheet (number "1") (name "/") (tstamps "/")))\n'
                '  (components\n' + "\n".join(comps) + ')\n'
                '  (nets\n' + "\n".join(nets) + '))\n')
        with open(os.path.join(HERE, f"{self.name}.net"), "w") as f:
            f.write(text)
        with open(os.path.join(HERE, f"bom-{self.name}.csv"), "w", newline="") as f:
            w = csv.writer(f)
            w.writerow(["Ref", "Value", "Footprint", "MPN", "DNP", "Note"])
            for ref, value, fp, mpn, note, dnp in self.parts:
                w.writerow([ref, value, fp.split(":")[1], mpn, "DNP" if dnp else "", note])
        single = [n for n, nodes in self.nets.items() if len(nodes) < 2]
        print(f"{self.name}: {len(self.parts)} parts, {len(self.nets)} nets"
              + (f", single-node nets: {single}" if single else ""))


# ---------------------------------------------------------------- backpack
bp = Board("backpack")

# Power input: wall terminal, fuse, reverse polarity, TVS, bulk
bp.part("J1", "Wall 5V/GND/A/B", "TerminalBlock_Phoenix:TerminalBlock_Phoenix_PTSM-0,5-4-2.5-H-THR_1x04_P2.50mm_Horizontal",
        "Phoenix PTSM 0,5/4-2,5-H THR or clone",
        "low-profile push-in, 0.14-0.5 mm2, wire entry sideways; pin 1 = B (A/B on the RS485 side); VERIFY the LinQ cable gauge",
        _1="BUS_B", _2="BUS_A", _3="GND", _4="+5V_IN")
bp.part("F1", "PTC 0.75A hold", "Fuse:Fuse_1206_3216Metric", "", "resettable",
        _1="+5V_IN", _2="+5V_F")
bp.part("Q1", "AO3401A", SOT23, "AO3401A", "P-FET reverse polarity: D=input, S=load",
        _1="Q1_G", _2="+5V", _3="+5V_F")
bp.r("R1", "10k", "Q1_G", "GND", "Q1 gate pull-down")
bp.part("D1", "SMBJ6.0A", "Diode_SMD:D_SMB", "SMBJ6.0A", "TVS, 6.0 V stand-off (bus 5 V measures 5.5 V)",
        _1="+5V", _2="GND")
bp.c("C1", "22uF", "+5V", "GND", C0805)
bp.c("C2", "100nF", "+5V", "GND")

# Power out to the MaTouch: a 90° USB-C plug pigtail (VBUS + GND wires) in a
# vertical push-in terminal. No CC resistors needed: VBUS is always on.
bp.part("J2", "MaTouch 5V out", "TerminalBlock_Phoenix:TerminalBlock_Phoenix_PTSM-0,5-2-2.5-V-THR_1x02_P2.50mm_Vertical",
        "Phoenix PTSM 0,5/2-2,5-V THR or clone", "USB-C pigtail: red = +5V (pin 1), black = GND",
        _1="+5V", _2="GND")

# 3.3 V LDO for the backpack
bp.part("U1", "TLV75533PDBVR", SOT235, "TLV75533PDBVR", "LDO 3.3 V 500 mA; keep away from J5/sensor cable",
        _1="+5V", _2="GND", _3="+5V", _5="+3V3")
bp.c("C3", "1uF", "+5V", "GND")
bp.c("C4", "1uF", "+3V3", "GND")

# RS485 transceiver
bp.part("U2", "THVD1406DR", "Package_SO:SOIC-8_3.9x4.9mm_P1.27mm", "THVD1406DR",
        "auto-direction RS485; VERIFY RE behaviour in auto-direction mode",
        _1="RX", _2="U2_RE", _3="U2_SHDN", _4="U2_D", _5="GND", _6="BUS_A", _7="BUS_B", _8="+3V3")
bp.c("C5", "100nF", "+3V3", "GND")
# RE high, as TI specifies for auto-direction (datasheet 8.4): R is high-Z while the
# board drives D low, so the MaTouch never reads its own frames back. RX needs a pull-up
# (firmware: GPIO44 internal pull-up).
bp.r("R4", "0R", "U2_RE", "GND", "alternative: RE low = receiver always on, echoes own TX", dnp=True)
bp.r("R5", "10k", "U2_RE", "+3V3", "RE high (default fit)")
bp.r("R6", "10k", "U2_SHDN", "+3V3", "SHDN high = always on")
bp.part("D2", "SM712", SOT23, "SM712", "RS485 TVS -7/+12 V; pin 3 common",
        _1="BUS_A", _2="BUS_B", _3="GND")

# TX gate: D = TX OR TX_INHIBIT
bp.part("U4", "74LVC1G32", SOT235, "74LVC1G32DBVR", "OR gate in the TX path",
        _1="TX", _2="TX_INHIBIT", _3="GND", _4="U2_D", _5="+3V3")
bp.c("C6", "100nF", "+3V3", "GND")
bp.r("R7", "10k", "TX_INHIBIT", "+3V3", "power-up default = TX blocked")

# I2C expander
bp.part("U3", "TCA9554PWR", "Package_SO:TSSOP-16_4.4x5mm_P0.65mm", "TCA9554PWR",
        "address 0x20; ESPHome pca9554",
        _1="GND", _2="GND", _3="GND", _4="TX_INHIBIT", _5="NTERM", _6="NBIAS", _7="NLED",
        _8="GND", _9="EXP_P4", _10="EXP_P5", _11=None, _12=None, _13="EXP_INT",
        _14="SCL", _15="SDA", _16="+3V3")
bp.c("C7", "100nF", "+3V3", "GND")

# Termination: 100 R + optoMOS (R_on ~16 R) across A/B, LED sunk by /TERM
bp.part("K1", "CPC1017N", SOP4, "CPC1017N or TLP170A", "termination switch",
        _1="K1_LED", _2="NTERM", _3="K1_SW", _4="BUS_B")
bp.r("R8", "470R", "+3V3", "K1_LED", "K1 LED ~4.5 mA")
bp.r("R9", "100R", "BUS_A", "K1_SW", "termination (with R_on ≈ 120 R)")

# Bias: 1 k A->3V3 and B->GND through K2/K3, LEDs in series sunk by /BIAS
bp.part("K2", "CPC1017N", SOP4, "CPC1017N or TLP170A", "bias pull-up switch",
        _1="K2_LED", _2="K23_MID", _3="K2_SW", _4="+3V3")
bp.part("K3", "CPC1017N", SOP4, "CPC1017N or TLP170A", "bias pull-down switch",
        _1="K23_MID", _2="NBIAS", _3="K3_SW", _4="GND")
bp.r("R10", "270R", "+3V3", "K2_LED", "K2+K3 LEDs ~3.3 mA")
bp.r("R11", "1k", "BUS_A", "K2_SW", "bias A (390R only for a terminated bus)")
bp.r("R12", "1k", "BUS_B", "K3_SW", "bias B")

# Status LED (master mode), sunk by /LED
bp.part("D3", "LED green", "LED_SMD:LED_0603_1608Metric", "", "master mode",
        _1="NLED", _2="D3_A")
bp.r("R13", "1k", "+3V3", "D3_A")

# Connectors to the MaTouch (PicoBlade, same pin order as the MaTouch ports with
# a same-direction cable). Both MaTouch ports have GND on Molex pin 1 (photos 2026-10-31:
# the GND contact sits at the same housing end on J1 and J2), so both start with GND here.
bp.part("J3", "MaTouch I2C (J1)", PICOBLADE, "Molex 53398-0471 or clone",
        "GND, 3V3, SDA, SCL; 3V3 not connected (own LDO)",
        _1="GND", _2="MT_3V3_I2C", _3="SDA", _4="SCL", _MP="GND")
bp.part("J4", "MaTouch UART (J2)", PICOBLADE, "Molex 53398-0471 or clone",
        "GND, 3V3, RX, TX; 3V3 not connected (own LDO)",
        _1="GND", _2="MT_3V3_UART", _3="RX", _4="TX", _MP="GND")
bp.r("R14", "0R", "MT_3V3_I2C", "+3V3", "never fit with the LDO: would parallel two regulators", dnp=True)
bp.r("R15", "0R", "MT_3V3_UART", "+3V3", "never fit", dnp=True)
bp.r("R16", "4.7k", "SDA", "+3V3", "I2C pull-up, only if the MaTouch lacks them", dnp=True)
bp.r("R17", "4.7k", "SCL", "+3V3", "I2C pull-up", dnp=True)

# Sensor satellite cable (STEMMA QT pinout)
bp.part("J5", "SHT45 satellite", JSTSH_V, "JST BM04B-SRSS-TB or clone", "STEMMA QT: GND, V+, SDA, SCL",
        _1="GND", _2="+3V3", _3="SDA", _4="SCL", _MP="GND")

# Mounting + test points
for i in (1, 2):
    bp.part(f"H{i}", "M2.5", "MountingHole:MountingHole_2.7mm_M2.5")
for i, net in enumerate(["+5V", "+3V3", "GND", "BUS_A", "BUS_B", "TX", "RX", "U2_D",
                         "EXP_P4", "EXP_P5", "EXP_INT"], start=1):
    bp.part(f"TP{i}", net, TP, _1=net)

# ---------------------------------------------------------------- satellite
sat = Board("satellite")
sat.part("U1", "SHT45-AD1B", "Sensor_Humidity:Sensirion_DFN-4_1.5x1.5mm_P0.8mm_SHT4x_NoCentralPad", "SHT45-AD1B",
         "I2C 0x44; no copper pour around it, slots on three sides",
         _1="SDA", _2="SCL", _3="+3V3", _4="GND")
sat.c("C1", "100nF", "+3V3", "GND")
# Optional CO2 sensor (fit for CO2, leave off otherwise). ESPHome >= 2026.10 `stcc4`
# with temperature_source/humidity_source = the SHT45 on the main bus, so the
# STCC4's own SHT4x controller pins (SDA_C/SCL_C) stay on floating pads.
sat.part("U2", "STCC4", "qube_linq_diy:Sensirion_STCC4_LGA-8_3x4mm", "STCC4-D-R3",
         "optional CO2 (thermal conductivity), I2C 0x64 (ADDR to GND); pins 2/8 floating per datasheet",
         _1="SCL", _3="GND", _4="GND", _5="SDA", _6="+3V3", _7="+3V3")
sat.c("C2", "100nF", "+3V3", "GND")
sat.part("J1", "to backpack J5", JSTSH, "JST SM04B-SRSS-TB or clone", "STEMMA QT: GND, V+, SDA, SCL",
         _1="GND", _2="+3V3", _3="SDA", _4="SCL", _MP="GND")

if __name__ == "__main__":
    bp.write()
    sat.write()
