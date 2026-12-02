# LinQ replacement backpack PCB: schematic spec v0.2 (2026-10-30)

A small board in the wall box behind a Makerfabs MaTouch ESP32-S3 Rotary 2.1".
It replaces the bench wiring (DuPont, perfboard, Wago, MAX13487E module, SHT45 breakout)
with one assembled board, a small sensor board and four cables. It is meant to be shared with the community,
so every setting is in software: no jumpers.

Bus facts this is based on: [rs485-bus.md](rs485-bus.md)
(38 400 8N1 Modbus RTU, LinQ = master, Qube = slave 1, 5 V on the wall cable, measured 5.5 V).

Items marked **VERIFY** must be checked before ordering.

## 1. Block diagram

```
 Wall cable                          Backpack (round, Ø ≤ 48 mm)
 +5V ─┐                              ┌──────────────────────────────────────────────────┐
 GND ─┼─ J1 4-pole terminal ── F1 PTC ─ Q1 rev.pol. ─ D1 TVS ─┬─ J2 2-pole push-in ══ 90° USB-C pigtail ══► MaTouch USB-C
 A  ──┤                                                       └─ U1 LDO 3.3 V ── +3V3_BP
 B  ──┘                                                                              │
        A/B ── D2 SM712 ── U2 THVD1406 (auto-direction) ◄── U4 OR gate ◄── TX         │
                │   │         R ───────────────────────────────────────► RX          │
                │   └─ K1 optoMOS + 120 Ω  (termination, /TERM)                      │
                └───── K2/K3 optoMOS + 1 kΩ pull-up A / pull-down B (bias, /BIAS)   │
                                                                                      │
        U3 TCA9554 I2C expander (0x20): P0 TX_INHIBIT, P1 /TERM, P2 /BIAS, P3 /LED      │
        J5 STEMMA QT / JST-SH 4p: I2C + 3V3_BP ══ cable ══► SHT45 satellite in the adapter ring│
        J3 PicoBlade 4p: I2C  (SDA, SCL, GND)  ══ cable ══► MaTouch I2C port           │
        J4 PicoBlade 4p: UART (TX, RX, GND)    ══ cable ══► MaTouch UART port          │
                                                                                      │
        All backpack logic runs on +3V3_BP. The 3V3 pins of J3/J4 are NOT connected     │
        (0 Ω DNP pad), so two regulators are never paralleled.                         │
                                                                                      └
```

## 2. Functional blocks

### 2.1 Power input
| Ref | Part | Notes |
|---|---|---|
| J1 | 4-pole **low-profile push-in** terminal at the board edge, wire entry sideways: **Phoenix PTSM 0,5/4-2,5-H THR** or clone (2.5 mm pitch, ~5 mm high, 0.14–0.5 mm²; **VERIFY** the LinQ cable gauge) | pin order **1 B, 2 A, 3 GND, 4 +5V** (A/B on the RS485 side of the board); silkscreen the labels; add "A/B as labelled on the Qube" |
| F1 | PTC resettable fuse 1206, 0.75 A hold | MaTouch peaks ~0.45 A, backpack < 0.1 A |
| Q1 | P-MOSFET reverse-polarity protection (e.g. AO3401A / DMG2305UX), gate to GND via 10 k, 5.6 V Zener G-S optional | a mis-wired wall cable must not kill the MaTouch |
| D1 | TVS SMBJ6.0A (6.0 V stand-off) | the bus measures 5.5 V, so **not** SMBJ5.0A (leaks above 5.0 V) |
| C1 | 22 µF + 100 nF | bulk for the MaTouch backlight/Wi-Fi peaks |
| J2 | 2-pole **vertical** push-in terminal (Phoenix PTSM 0,5/2-2,5-V THR or clone) | power to the MaTouch through a **90° USB-C plug pigtail** (VBUS + GND wires; pin 1 = +5V/red). KiCad has no vertical USB-C receptacle footprint, and a sideways receptacle + plug does not fit the 6 mm between board and box wall. No CC resistors: VBUS is always on |
| U1 | LDO 3.3 V, 500 mA (TLV75533PDBVR or AP2112K-3.3) + 1 µF in/out | backpack load < 40 mA; keep it far from the SHT45 |

### 2.2 RS485
| Ref | Part | Notes |
|---|---|---|
| U2 | **TI THVD1406DR** (SOIC-8, 3–5.5 V, 500 kbps, auto-direction, pin-compatible with MAX13487E) on +3V3_BP | R → RX direct, D ← OR gate. Checked in the datasheet (SLLSF87A, 8.4 / table 8-2, 2026-10-31): TI ties **RE and SHDN high** for auto-direction. Then R is high-Z while D is low (own transmission) and for t_auto-dir (4–14 µs) after D rises, so the MaTouch never reads its own frames back; otherwise R follows the bus. Fit: R5 10 k RE → 3V3; R4 (0 Ω RE → GND, receiver always on, echoes own TX) is DNP. Because R floats while transmitting, the firmware enables the GPIO44 pull-up. The receiver is failsafe-high on open, shorted and idle buses; the driver actively drives the high level for t_auto-dir only, so in master mode the idle-high state relies on bias (the Qube's own +1.54 V bias, or /BIAS) |
| — | SHDN | 10 k pull-up to +3V3_BP (always on) |
| D2 | SM712 (asymmetric −7/+12 V TVS) | A, B to GND |
| K1 + R_T | optoMOS SPST (CPC1017N or TLP170A, SOP-4) in series with **100 Ω** | R_on ≈ 16 Ω, so ≈ 116–120 Ω total. LED driven active-low from /TERM (P1): 3V3 → 470 Ω → LED → P1 (the TCA9554 sinks 25 mA but sources poorly). Default off |
| K2, K3 + R_B | 2× optoMOS (same part) with **1 kΩ** A → +3V3_BP and B → GND (390 Ω only for a bus with 120 Ω termination present) | not needed on a Qube (it biases the bus itself, 1.54 V idle); kept for other installations. /BIAS (P2) sinks both LEDs in series via 270 Ω. Default off |
| U4 | 74LVC1G32 (OR gate, SOT-23-5) on +3V3_BP | D = TX OR TX_INHIBIT. TX_INHIBIT has a **10 k pull-up**, so at power-up D is held high and the board **cannot transmit** (not even the ESP32 ROM boot log on GPIO43) |

**Bus termination (2026-10-30):** the LinQ front part reads ≈ 14 MΩ across its "+/−" pins (not yet confirmed to be A/B),
and the bus failed when the MAX module's 120 Ω was added, so the original system appears **unterminated with weak bias**.
At 38 400 baud (26 µs per bit) over ~10 m (≈ 50 ns propagation) termination is not needed. Termination stays off by default.
**Qube idle level (measured 2026-10-30):** A–B = **+1.54 V** on the wall cable with only the Qube connected (LinQ and
backpack off). So the Qube biases the bus itself, far above the 200 mV fail-safe threshold, and the wall labels
are correct (A = +). The backpack bias is therefore **not needed** on a Qube: Auto = off; it stays on the board for
other installations. Fit weaker values (1 kΩ each) instead of 390 Ω, since no termination is present.
The MAX13487E module on the prototype had to be wired crossed, so that module's own A/B labels are reversed;
the THVD1406 follows the TI convention (A = non-inverting) and connects straight.

### 2.3 I2C devices
| Ref | Part | Address | Notes |
|---|---|---|---|
| U3 | TCA9554 / PCA9554 (8-bit expander, ESPHome `pca9554`) | 0x20 (A2..A0 = GND) | powers up with all pins as inputs, so the pull-ups/pull-downs set the safe state. Not PCA9536 (no ESPHome driver) |
| U5 | SHT45-AD1B (DFN-4) on a **separate satellite board** (≈ 10 × 15 mm, same panel order) with a JST-SH 4p (STEMMA QT pinout: GND, V+, SDA, SCL), cable to J5 | 0x44 | **not on the backpack**: the backpack sits ~25 mm deep in the wall box, where conduit draught and the wall temperature would falsify the room reading. The satellite lies flat in a vented ledge under the 3D-printed adapter ring, in room air and away from the MaTouch's own heat. Off-the-shelf alternative: the Adafruit SHT45 STEMMA QT breakout (what the prototype uses) |
| J5 | JST-SH 4p **vertical** (BM04B-SRSS-TB, STEMMA QT pinout) | — | I2C pass-through + 3V3_BP for the sensor; vertical because a sideways plug does not fit next to the box wall |
| R | I2C pull-ups 4.7 k | — | **DNP** by default: the MaTouch already pulls SDA/SCL up (touch controller on the same bus). **VERIFY** on the MaTouch schematic |
| — | MaTouch side | 0x15 | CST826 touch is already on this bus; no conflicts |

Expander pin map:

| Pin | Net | Default (pin = input) | Active |
|---|---|---|---|
| P0 | TX_INHIBIT | high via 10 k pull-up = TX blocked | low = TX passes |
| P1 | /TERM | high-Z = optoMOS LED dark = termination off | low = K1 LED sinks ~4.5 mA (3V3 → 470 Ω → LED → P1) = 120 Ω on |
| P2 | /BIAS | high-Z = bias off | low = K2+K3 LEDs in series (3V3 → 270 Ω → 2 LEDs → P2, ~3.3 mA) = bias on |
| P3 | /LED (green 0603, 3V3 → 1 k → LED → P3) | off | low = on = master mode active |
| P4–P7 | test pads | — | spare |

### 2.4 Connectors to the MaTouch
| Ref | Part | Pins |
|---|---|---|
| J3 | Molex PicoBlade 53398-0471 (SMD vertical) or LCSC clone | I2C: same order as the MaTouch I2C port |
| J4 | same | UART: same order as the MaTouch UART port. The MaTouch's **TX (GPIO43) → U4 input**, **RX (GPIO44) ← U2 R** |

MaTouch port pin order (read from the silkscreen; the pins sit in the same order as the labels;
board seen from the back, USB-C at the bottom right, see the Makerfabs product photo):

| Port | Position | Pins in order | Confirmed |
|---|---|---|---|
| J2 UART | top edge, horizontal ("J2" readable) | left → right: **TX (IO43), RX (IO44), 3V3, GND** | measured on the prototype, 2026-10-30 |
| J1 I2C | bottom left, vertical (rotate the photo ~counter-clockwise until "J1" is readable below the connector) | left → right: **GND, 3V3, IO17/SDA, IO18/SCL** | measured on the prototype, 2026-10-30 |

Note: read with their own label upright, the two ports run in **opposite** directions (J2 ends with GND,
J1 starts with GND). The label order says nothing about Molex pin 1, though.

**Pin-1 check (photos of the supplied cables seated in both ports, 2026-10-31):** both ports are
53398-style vertical sockets, and on **both** the GND contact sits at the same end of the housing: the
right end with the SMD leads facing you, which is pad 1 in the KiCad 53398 footprint. So in Molex
numbering both ports start with GND: **J1 = GND, 3V3, SDA, SCL** and **J2 = GND, 3V3, RX, TX** (pins 1–4).
The backpack's J3/J4 follow that (v0.3; v0.2 had J4 mirrored, TX on pin 1, which would have put the
MaTouch GND on the backpack TX line). The supplied JST→Dupont cables are black, red, white, yellow
from pin 4 to pin 1, so **yellow = GND** on both (read from the photos, confirmed with a continuity tester).

J3/J4 are laid out so that a standard **same-direction** double-ended PicoBlade cable (10–15 cm) connects
TX → U4 input, RX ← U2 R, GND → GND, and SDA/SCL like for like. Put the signal names on the silkscreen next to J3/J4.

> **Built v0.3 (desk test 2026-11-29):** in practice the cable that works is the one that *looks* reversed
> (pin 1 to pin 4 when the ends lie side by side), so the photo-derived MaTouch pin 1 or the footprint is
> mirrored somewhere. Until that is resolved, go by a continuity check (MaTouch GND to backpack GND), not by
> "pin 1 to pin 1"; see [`installation.md`](installation.md).
Prototype check before first power-up: beep GND → GND and confirm no 3V3 pin meets a signal pin through the cable.
The 3V3 pin on J3/J4 is only a DNP 0 Ω pad.

## 3. Board

- Round, Ø ≤ 48 mm, 2 layers, 1.6 mm, two M2.5 holes. Lies at the **bottom** of the wall box, parts facing
  the MaTouch; the wall cable enters J1 sideways at the board edge.
- Depth budget (measured 2026-10-30 on the prototype, typical Dutch box Ø 60 × 50 mm):

  | From the wall surface | What |
  |---|---|
  | 0–20 mm | the whole Ø50 MaTouch housing behind the front ring sits in the adapter collar in the box (deeper adapter, 2026-11-02); the front 13 mm must stay free for turning/pressing the knob |
  | 20 mm | back edge of the housing, on the collar's stop tabs (1.2 mm); the MaTouch PCB is 5 mm further toward the screen |
  | 20–23 mm | the vertical USB-C receptacle sticks out 3 mm past the back edge |
  | 23–≈34 mm | **90° USB-C plug** (a straight plug needs 25 mm past the back edge = 45 mm, too deep with a cable bend), PicoBlade plugs and cable loops |
  | ≈34–48 mm | the backpack: tallest part ≤ 6 mm + PCB 1.6 mm, plus slack for the wall cable (≈6 mm left, was ≈13) |

- No board-to-board USB-C plug: tolerances would stress the MaTouch's receptacle. Use cables.
- Supplied cables: 90° USB-C plug pigtail (2 wires), 10–15 cm; 2× PicoBlade 4p same-direction 10–15 cm;
  1× JST-SH 4p for the satellite, ≈ 10 cm.
- Installation note: seal the conduit opening in the wall box (putty/foam) against draught. That matters
  even with the sensor in the adapter ring.
- Test points: +5V, +3V3_BP, GND, A, B, TX, RX, D (after the gate).

## 4. Firmware behaviour (ESPHome)

Settings exposed in HA and in the on-device menu:

| Setting | Values | Default |
|---|---|---|
| Bus mode | Monitor / Master | Monitor |
| Termination | Auto / On / Off | Auto = **off** (also in Master; at 38 400 baud over ~10 m reflections don't matter, and the original system appears unterminated). "On" for long cables |
| Bias | Auto / On / Off | Auto = **off** (the Qube biases the bus: 1.54 V idle). "On" for installations without master-side bias |

Safety logic:
- TX is enabled (P0 low) only in Master mode **and** when no foreign master has been heard for ≥ 60 s.
  A request frame that the backpack did not send = another master (a LinQ), so TX is immediately
  inhibited and a warning shows on the display and in HA.
- Monitor mode = TX, termination and bias all off. Safe next to a LinQ.
- Master mode = TX on; termination and bias off unless set to On.
- In Master mode the board takes over the LinQ's writes (holding 160 room temperature, coil 19 demand, the
  heartbeat at 1006; see the bus doc) and reads the status registers itself. The Qube only acts on them with
  "LinQ room" enabled on its display.
- Known caveat: on an ESP32 restart in Master mode the expander keeps P0 enabled, so the ROM boot log reaches
  the bus once. That is harmless with one master (the Qube drops frames with a bad CRC).

## 5. BOM (indicative, per board, LCSC-type pricing)

| Qty | Part | Est. € |
|---|---|---|
| 1 | THVD1406DR | 0.90 |
| 1 | TCA9554PWR | 0.40 |
| 1 | 74LVC1G32 | 0.05 |
| 3 | CPC1017N / TLP170A optoMOS | 1.80 |
| 1 | SHT45-AD1B on the satellite board (+ JST-SH 4p ×2) | 3.00 |
| 1 | TLV75533PDBVR | 0.15 |
| 1 | SM712 | 0.10 |
| 1 | SMBJ6.0A | 0.05 |
| 1 | PTC 0.75 A 1206 | 0.05 |
| 1 | AO3401A | 0.05 |
| 1 | 2-pole vertical push-in terminal (Phoenix PTSM type) | 0.40 |
| 2 | PicoBlade 4p vertical (clone) | 0.20 |
| 1 | 4-pole low-profile push-in terminal (Phoenix PTSM type) | 0.60 |
| ~25 | passives, LED | 0.20 |
| | **Components** | **≈ 8.0** |
| | PCB + assembly at 10 pcs (excl. one-off extended-part fees) | ≈ 3–5 |
| | Cables: 1× 90° USB-C pigtail, 2× PicoBlade 4p same-direction, 1× JST-SH 4p | ≈ 4 |

## 6. Open items before KiCad

1. Datasheet THVD1406: RE behaviour and bias checked 2026-10-31 (see 2.2); D input VIH 2 V, fine at 3.3 V.
2. MaTouch: I2C pull-ups present (port pin order and depth confirmed).
5. Adapter ring: 3D-print design (clamps the 13 mm non-rotating back, screws into the box lugs, holds the SHT45 satellite behind vents).
3. LinQ: termination yes/no (A–B on the disconnected LinQ).
4. Availability on LCSC of the optoMOS and the PicoBlade clone (fall back to Molex 53047-0410 THT).

## 7. KiCad status (v0.2, 2026-10-30)

Built headless (Debian 13, KiCad 9.0.2, Freerouting 2.5.0 on Java 25),
from the scripts in `projects/qube-linq-diy/hardware/kicad/`:

1. `gen_netlist.py`: parts + nets → `backpack.net`, `satellite.net`, BOM CSVs.
2. `build_pcb.py`: footprints, nets, Ø 48 mm outline, fixed edge connectors, the other parts packed per
   function group without courtyard overlaps; "Power" net class 0.5 mm for the +5 V path.
3. `route.py`: Freerouting autoroute + GND planes on both layers → `backpack-routed.kicad_pcb`.

Result: all 109 connections routed, KiCad DRC **0 errors, 0 unconnected** (only silkscreen-overlap warnings).
Silkscreen pin labels at J1–J5, title on the back. The satellite (10 × 16 mm, no mounting hole: it clips into
the adapter ring) is hand-routed in `build_pcb.py` because Freerouting fans out the 0.8 mm SHT45 pitch badly;
the SHT4x footprint has a keep-out over the whole body, so tracks leave the pads sideways. DRC 0 errors.
PCBWay order files (`fab.py`): `hardware/fab/<board>/` Gerber zip, BOM (grouped, MPNs for the ICs/connectors,
passives "any equivalent"), centroid (top side, mm, Gerber coordinates; test points and holes excluded).

Order codes checked 2026-10-31: Phoenix 1770908 (J1) and 1770953 (J2), PTC MF-NSMF075-2 is 6 V max
(bus 5.5 V). Review the autorouted tracks. PicoBlade pin 1: checked from photos (section 2.4), J4 fixed in v0.3. Order options: 2 layers,
1.6 mm, finish: backpack **HASL lead-free** is fine (finest pitch 0.65 mm TSSOP, all leaded parts), satellite **ENIG** preferred (leadless SHT45 DFN + STCC4 LGA want flat pads; HASL LF acceptable at some solder risk), the satellite will need a panel/rails
for assembly (10 × 16 mm). No schematic drawing yet: `gen_netlist.py` is the source.

## 8. Optional CO2 on the satellite (v0.3, 2026-10-31)

Sensirion **STCC4** (thermal-conductivity CO2, 3 × 4 × 1.2 mm metal-cap LGA-8, 400–5000 ppm ±(100 ppm + 10 %),
2.7–5.5 V, 100 µA average / 4.2 mA peak, so no self-heating next to the SHT45). Fitted as U2 + C2 (100 nF)
on the satellite, which grows to 10 × 18 mm; leave both off for no CO2.

- Wiring (datasheet v1, June 2025, Table 5): 1 SCL, 5 SDA on the main bus; 3 ADDR → GND = **0x64**; 4 VSS;
  6 VDDIO and 7 VDD → 3V3; 2 SDA_C / 8 SCL_C (its own SHT4x controller) on floating pads, as required
  when unused.
- Compensation: the STCC4 needs temperature/humidity continuously. ESPHome passes the SHT45 values
  (`temperature_source` / `humidity_source`), so the SHT45 stays on the main bus and boards without an
  STCC4 work unchanged.
- Footprint: own `qube_linq_diy:Sensirion_STCC4_LGA-8_3x4mm` (KiCad 9 has none), from datasheet Fig. 4:
  0.85 mm NSMD pads, columns 2.05 mm apart, 1.15 mm pitch, centre pads at ±1.52 mm (0.175 mm gaps to the
  corner pads, as drawn by Sensirion).
- Firmware: `packages/sensor_stcc4.yaml`, single-shot every 60 s. **Needs ESPHome ≥ 2026.10.0** (first
  release with `stcc4`, checked 2026.7–2026.10), which needs **Python ≥ 3.12**.
- Satellite routing is by hand (`SATELLITE_TRACKS` in build_pcb.py) plus 4 GND stitching vias; DRC 0 errors,
  0 unconnected.
