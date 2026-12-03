# OpenQontrol

An open, Nest-style room thermostat for the HR-Energy Qube heat pump, as a DIY replacement for the LinQ wall unit:
a Makerfabs MaTouch ESP32-S3 Rotary 2.1" running ESPHome, an SHT45 room sensor (optional STCC4 CO2),
and an RS485 link to the Qube on the existing LinQ wall cable.

> **Work in progress.** The v0.3 backpack and sensor boards are built and passed a desk test (2026-11-29); the
> first wall installation is under way. Master mode (the knob replaces the LinQ on the bus, LinQ emulation) is running on the first install since 2026-12-02.
> Read [`docs/installation.md`](docs/installation.md) before you order or build anything: it lists the cable
> pitfalls found so far.

Not affiliated with or endorsed by HR-Energy. Qube and LinQ are names of their products, used here only to
say what this is compatible with.

## Parts

| Part | Notes |
|---|---|
| Makerfabs **MaTouch ESP32-S3 Rotary IPS Display 2.1"** (ST7701S, 480×480, rotary knob + push) | the display and controller |
| **Backpack PCB** (`hardware/kicad/backpack`) | sits at the bottom of the wall box: wall terminal, protection, 5 V to the MaTouch, 3.3 V RS485 transceiver, switchable termination/bias |
| **Sensor ("satellite") PCB** (`hardware/kicad/satellite`) | 10 × 18 mm, SHT45, optional Sensirion STCC4 CO2; sits in the adapter ring, away from the wall-box air |
| **3D-printed adapter ring** (`hardware/enclosure`) | mounts the MaTouch on a standard Ø60 mm flush wall box and holds the sensor board |
| 1× USB-C power pigtail with a **90° plug**, 2 wires (VBUS + GND), 10–15 cm | backpack J2 → MaTouch USB-C. A straight plug is too long for the box |
| 2× Molex **PicoBlade 1.25 mm 4-pin**, double-ended, **same-direction** (pin 1 to pin 1), 10–15 cm | backpack J3/J4 → MaTouch I2C / UART ports. Ready-made cables are often *reversed* (pin 1 to pin 4): check before use, or swap the wires at one end |
| 1× **JST-SH 1.0 mm 4-pin**, true pin-1-to-pin-1 (STEMMA QT / Qwiic), ≈10 cm | backpack J5 → sensor board. Cheap "JST-SH" cables can be wired reversed (`SCL is held low`) |
| The existing LinQ wall cable (4 wires: +5 V, GND, D+, D−) | into the backpack's J1 push-in terminal: 1 = B (LinQ D−), 2 = A (LinQ D+), 3 = GND, 4 = +5 V (0.14–0.5 mm²) |

| Folder | Contents | Status |
|---|---|---|
| `firmware/` | ESPHome packages + example device config | UI, sensor, HA control and bus monitor running; backpack + STCC4 packages desk-tested on the v0.3 boards; Master mode (`control_qube_master`, LinQ emulation) running on the first install |
| `hardware/kicad/` | `gen_netlist.py` (parts + nets), `build_pcb.py` (placement), `route.py` (Freerouting + GND planes) → `backpack/backpack-routed.kicad_pcb`, satellite board, BOMs | v0.3: built, desk test passed (I2C 0x15/0x20/0x44/0x64, SHT45 + STCC4 readings) |
| `hardware/renders/` | copper renders of the routed boards | |
| `hardware/fab/<board>/` | PCBWay order files: `-gerbers.zip`, `-bom.csv`, `-centroid.csv` (made by `kicad/fab.py`); the satellite has `with-co2/` and `without-co2/` | v0.3, built |
| `hardware/enclosure/front_view.py` | front-view drawing (SVG/PNG) computed from the `.scad` parameters | |
| `hardware/enclosure/adapter_ring.scad` (+ `.stl`/`.3mf`) | parametric wall adapter (60 mm flush box) with a vented SHT45 pocket | v2 dry-fit OK with the MaTouch; v2.1 adds slots for the box's screw bosses and a protected sensor-cable path (not yet printed) |

Documentation in `docs/`:
- [`installation.md`](docs/installation.md): desk test, wiring (LinQ D+/D− → A/B), wall installation, cable pitfalls, troubleshooting.
- [`rs485-bus.md`](docs/rs485-bus.md): the sniffed Qube ↔ LinQ bus (38 400 8N1 Modbus RTU, register map).
- [`backpack-pcb-spec.md`](docs/backpack-pcb-spec.md): backpack schematic spec, BOM, depth budget, open items.

## Firmware

`firmware/matouch-qube-thermostat.yaml` combines the packages:

| Package | What |
|---|---|
| `board_matouch_rotary_21` | display (ST7701S over mipi_rgb), backlight, knob, button, CST826 touch, I2C, Wi-Fi/API/OTA |
| `sensor_sht45` | SHT45 temperature/humidity with `temp_offset` (humidity corrected to the true temperature); readings outside 5-35 °C become unknown |
| `ha_info` | outside, supply and hot-water temperature and heat pump status from HA for the info page; "Extra warm water" button/menu item (fires an event for an HA automation) |
| `control_ha` | **control option 1:** HA's climate entity is the thermostat, the knob is its remote (mirrors target/mode/action, sets them through HA actions) |
| `control_qube_master` | **control option 2:** the knob is the thermostat (ESPHome thermostat on the SHT45, own climate entity in HA) and, with **"Qube control" = Thermostat** drives the Qube over RS485 (LinQ emulation; needs "LinQ room" on the Qube). Reads outside and hot-water temperature from the Qube, room-sensor failsafe, optional daily hot-water program. Needs the backpack. See [`docs/master-mode.md`](docs/master-mode.md) |
| `ui_nest` | home (orange while heating, tick ring, setpoint), menu (heating, extra warm water, info), info page, dimming, sensor-fault screen; turn + **press to confirm**, no press within 10 s = cancelled |
| `rs485_monitor` | listen-only UART on GPIO44 (38 400 8N1), hex log, "Other controller on RS485" sensor (on = another master, e.g. the LinQ, is talking) |
| `backpack_v1` | only with the backpack PCB: TCA9554 switches for TX, termination and bias; "RS485 bus mode" Monitor/Master with a lock-out while another master is active |
| `sensor_stcc4` | only with the optional STCC4 on the satellite: CO2 every 60 s, compensated with the SHT45 values; `calibrate_co2` action for a forced recalibration. **Needs ESPHome ≥ 2026.10** (which needs Python ≥ 3.12) |

Use exactly one control package. With `control_ha`, enable **"Allow the device to perform Home Assistant
actions"** in the ESPHome integration options of the device, or the knob cannot change the thermostat.
With `control_qube_master`, heating keeps working without HA or Wi-Fi; the bus mode starts in Monitor (dry
run) until you set "Qube control" to Thermostat. HA blueprints for the hand-over with an HA Qube thermostat,
"Extra warm water" and the CO2 calibration are in [`home-assistant/blueprints/`](home-assistant/blueprints/).

## Hardware

Prototype wiring (works, see the bus doc): MAX13487E 5 V module with RXD(=DI)+EN on 5 V, 120 Ω removed,
A/B crossed, RO → 10k/15k divider → GPIO44; SHT45 STEMMA QT on J1; MaTouch powered by a USB-C pigtail
from the wall 5 V.

Backpack v1: round Ø 48 mm board at the bottom of the wall box. Wall 5 V/GND/A/B in a low-profile
push-in terminal (pin 1 = B, 2 = A, 3 = GND, 4 = +5V) → protection → 2-pole vertical push-in for a 90° USB-C
plug pigtail to the MaTouch; THVD1406 3.3 V auto-direction transceiver; TCA9554 expander switching TX
(via an OR gate), 120 Ω termination and 1 kΩ bias (optoMOS), all off at power-up; PicoBlade cables to the
MaTouch ports; vertical JST-SH to the satellite in the adapter ring.

Satellite (10 × 18 mm): SHT45 + optional Sensirion STCC4 CO2 sensor (U2 + C2; leave both off for no CO2),
both on the main I2C bus (0x44, 0x64). The STCC4 footprint is our own (`kicad/lib/qube_linq_diy.pretty`, from the
datasheet v1 June 2025 land pattern); its SHT4x controller pins sit on floating pads, as the datasheet requires.

KiCad (9.x) pipeline, run where KiCad and Freerouting are installed:
```
python3 gen_netlist.py                         # netlists + BOMs
python3 build_pcb.py                           # placed boards
python3 route.py backpack/backpack.kicad_pcb   # autoroute + GND planes -> backpack-routed.kicad_pcb
python3 route.py satellite/satellite.kicad_pcb --manual   # hand-routed in build_pcb.py: planes only
kicad-cli pcb drc backpack/backpack-routed.kicad_pcb
python3 fab.py backpack/backpack-routed.kicad_pcb backpack     # -> ../fab/backpack/
python3 fab.py satellite/satellite-routed.kicad_pcb satellite
```
Open `backpack-routed.kicad_pcb` in KiCad to review. There is no schematic drawing: `gen_netlist.py`
is the source of truth.

Adapter ring: `adapter_ring.scad` uses the Makerfabs dimension drawing (front ring Ø79, fixed back Ø50,
2 mm push travel, 26 mm housing behind the front ring) and the measured 13 mm fixed-back length. The whole Ø50
housing sinks into the box: its back sits 20 mm deep on four stop tabs at the end of the collar, so pressing the
screen cannot push the device into the wall, and only the front ring stands proud, 3 mm in front of the plate
(1 mm when pressed): screen face ≈17 mm from the wall. Only the last 6 mm of the fixed back sit in a close bore
(Ø50.6, no crush ribs: those made it too tight to insert, 2026-11-02); everything in front of that is a Ø52
clearance bore, so the turning/pressing part runs free. The SHT45 satellite (10 × 18 mm) lies flat in a slim
ledge 1 mm under the ring (30 × 7.7 mm, 14 mm off the wall, so 3.3 mm behind the screen face): parts down over
floor vents, air leaves through a front slot. It slides in from the wall side before the adapter is screwed on
(front edge in a groove, far end on a rail, plug end free); the cable runs in a 5.5 × 2.2 mm groove on the wall
side of the plate and continues, round a 45° ramp, in a 0.8 mm channel down the outside of the collar, so it is
not pinched between the box rim and the plate (v2.1). Four full-length 10 mm slots in the collar (12, 3, 6 and
9 o'clock, `lug_*` parameters) clear the plastic bosses around the box's screw inserts (v2.1). The slots split the collar
into four fingers, so from v2.2 the stop tabs are 2.4 mm thick and 8 mm wide (were 1.2 x 5 mm, they bent when
the display was pressed in) and the collar wall is 2.0 mm (was 1.6).
The Adafruit SHT45 breakout (25.4 × 17.8 mm) does not fit the ledge. The tabs sit between the cardinal points, so the USB-C plug clears them in any of the
four display rotations (0, 90, 180, 270°). The box screws (60 mm spacing) clear the Ø55 collar. v2.3 (2026-12-02): the open fingers splayed and the display sat loose, so the slots now stop at
`lug_depth` (19 mm; the bosses end above that) and a closed 4.5 mm ring ties the collar together at the back, round
notches let a box screw that pokes out of its boss pass the ring; collar wall 3 mm (Ø58), stop tabs 3.5 x 14 mm.
Set `lug_depth` past the collar end for boxes whose bosses run the full depth (no ring then).

## Licence

| What | Licence |
|---|---|
| Hardware: everything in `hardware/` (KiCad boards, netlist/placement/routing scripts, footprints, fab outputs, enclosure/adapter ring, renders) and the hardware documentation in `docs/` | [CERN-OHL-S-2.0](LICENSES/CERN-OHL-S-2.0.txt) (strongly reciprocal) |
| Software: `firmware/` (ESPHome configuration) and `tools/` | [MIT](LICENSES/MIT.txt) |

Under CERN-OHL-S, if you make and distribute boards or products based on this design, you have to share your
modified design files under the same licence and point to where they can be found (the "Source Location").

The display init sequence in `firmware/packages/board_matouch_rotary_21.yaml` is derived from the
`st7701_type5` init in [Arduino_GFX](https://github.com/moononournation/Arduino_GFX); see that project for its licence.

## Releases

Each version is a GitHub release with the files you need to order and print: per board the Gerber zip,
BOM and centroid (pick-and-place) file in PCBWay/JLCPCB format, and the adapter ring as STL and 3MF.
Releases are built by `.github/workflows/release.yml` when a version tag (`v0.3`, ...) is pushed, as a
**draft** that is checked and then published by hand.
