# OpenQontrol

An open, Nest-style room thermostat for the HR-Energy Qube heat pump, as a DIY replacement for the LinQ wall
unit: a Makerfabs MaTouch ESP32-S3 Rotary 2.1" running ESPHome, an SHT45 room sensor (optional STCC4 CO2), and
an RS485 link to the Qube on the existing LinQ wall cable.

<p align="center"><img src="docs/images/display.jpg" width="420" alt="OpenQontrol on the wall: heating, target 20.5 °C, room 19.7 °C, outside 8.4 °C"></p>

Not affiliated with or endorsed by HR-Energy. Qube and LinQ are names of their products, used here only to say
what this is compatible with.

## Status

**Test round (v0.5, December 2026; boards v0.3).** One OpenQontrol has been on the wall since 2026-12-02, in place of the
LinQ, and controls the Qube by itself (LinQ emulation). It is now going to a small group of test users. Expect
rough edges, and please report what you find (see [Feedback](#feedback)).

| Works (verified on a Qube) | Not yet verified |
|---|---|
| Room thermostat on the knob: heat/off, target 15-25 °C, press to confirm | "Warm water program" (daily DHW window written to the Qube) |
| Driving the Qube over RS485 as the LinQ did ("LinQ room" enabled on the Qube) | Failsafe on HA's room sensor (the weather-curve fallback is tested) |
| Outside and hot-water temperature read from the Qube | The Home Assistant blueprints as blueprints (the automations they come from run) |
| Room-sensor failsafe, boot target, lock-out when another controller is on the bus | Other wall boxes than the first install's 60 mm flush box |
| Home Assistant entities and settings on the device page; works without HA or Wi-Fi | |
| CO2 (STCC4) with a forced recalibration | |

## What it does

- **Thermostat on the wall.** Turn the knob to pick a temperature, **press to confirm** (no press within
  10 s = cancelled, so a bump never changes the heating). The ring turns orange while the heat pump heats.
  Press without a change for the menu: heating on/off, extra warm water, info. The display texts are Dutch.
- **Drives the Qube itself** over the LinQ wall cable, like the LinQ did. Heating keeps working without Home
  Assistant or Wi-Fi.
- **One switch in Home Assistant:** "Qube control" = *Off (listen only)* (a dry run: it shows what it would
  send) or *Thermostat*. The knob also has its own climate entity, so HA dashboards, voice and automations can
  use it.
- **Safe by default:** it never transmits while another controller (a LinQ) talks on the bus; a broken room
  sensor shows "Sensorfout" and switches to a failsafe (20 °C on an HA sensor, else the Qube's weather curve).
- **Extras:** outside and hot-water temperature on the info page, "Extra warm water" (with an HA automation),
  CO2 on the info page with a subtle alert icon above a threshold you set in HA, a night-time CO2 calibration,
  an optional daily hot-water window for installs without HA.

Details: [`docs/master-mode.md`](docs/master-mode.md).

## Photos

| MaTouch front | MaTouch back | Backpack (v0.3) | Sensor board (v0.3, with CO2) |
|---|---|---|---|
| <img src="docs/images/matouch-front.jpg" width="200" alt="MaTouch ESP32-S3 Rotary 2.1 front"> | <img src="docs/images/matouch-back.jpg" width="200" alt="MaTouch back with the I2C/UART ports and USB-C"> | <img src="docs/images/backpack.jpg" width="200" alt="Backpack PCB v0.3: wall terminal J1 at the top, USB-C power J2 on the right, PicoBlade J3/J4 and JST-SH J5 at the bottom"> | <img src="docs/images/sensor-board.jpg" width="110" alt="Sensor board: STCC4 (U2), SHT45 (U1), JST-SH connector (J1)"> |
| the display and controller (Makerfabs) | the ports the backpack connects to: J1 I2C, J2 UART, USB-C power | Ø 48 mm, at the bottom of the wall box: wall cable in J1 (top), USB-C pigtail J2 (right), MaTouch J3/J4 and sensor J5 (bottom) | 10 × 18 mm: STCC4 CO2 (U2, optional), SHT45 (U1), cable to the backpack (J1) |

The MaTouch product photos are © Makerfabs and are not covered by this project's licences.

## Getting started (test users)

Plan an afternoon for the build and the desk test, and keep the LinQ: you can go back to it at any time. Read
[`docs/installation.md`](docs/installation.md) alongside these steps (details and pitfalls), and
[`docs/tips-and-faq.md`](docs/tips-and-faq.md) for the LinQ swap and practical tips.

### What you need

- A Qube heat pump with the LinQ wall unit (4-wire cable: +5 V, GND, D+, D−), and access to the Qube's
  **installer menu** (to enable "LinQ room").
- Home Assistant with **ESPHome 2026.10 or newer** (tested on 2026.11.2). Recommended: the Qube heat pump
  integration (HACS) - the info page and the blueprints use its entities.
- The parts in the [parts list](#parts): the MaTouch, a backpack + sensor board (for the test round: from the
  maintainer), the printed adapter ring and three cables.
- A multimeter, a small screwdriver, Kapton or electrical tape.

### Steps

1. **Check the cables** before anything else (installation.md, section 1): the JST-SH sensor cable must be
   pin-1-to-pin-1, the PicoBlade cables same-direction. Both were wrong in the first build.
2. **Print the adapter ring** (`hardware/enclosure/adapter_ring.stl`, PETG) and hold it against your wall box.
   It has slots for screw bosses at 12, 3, 6 and 9 o'clock; for a different box, adjust the `lug_*`
   parameters in `adapter_ring.scad`. Box set deeper than the wall? Use `adapter_ring_deep.stl` (installation.md).
3. **Prepare the firmware.** In the ESPHome Device Builder, create a new device and replace its YAML with
   [`firmware/matouch-qube-thermostat.yaml`](firmware/matouch-qube-thermostat.yaml). That one file is all you
   need: ESPHome downloads the packages from this repository when it compiles. Then go through its sections:
   - *Settings*: name, your HA entity IDs (the defaults are the Qube integration's) and calibration.
     `outside_tx_entity` is the HA sensor with your outdoor temperature (see step 9.4): set your own entity, or
     keep `sensor.outdoor_temperature` and create an HA template sensor with that ID (you can then change the
     source in HA without reflashing);
   - *Packages*: enable `sensor_stcc4` if your sensor board is the *with-co2* variant;
   - *Network*: add the secrets listed there to your `secrets.yaml`.
4. **First flash over USB.** Connect the MaTouch's own USB-C port straight to your computer (not through the
   backpack's pigtail: that one has no data lines) and install from the ESPHome dashboard. Later updates go
   over Wi-Fi.
5. **Desk test** (installation.md, "Desk test first"): feed 5 V into the backpack, check the voltages, connect
   everything, and look for 0x15, 0x20, 0x44 (and 0x64) in the I2C scan of the log.
6. **Add it to Home Assistant** (ESPHome integration, it is discovered). If the device is in an area when you
   add it, the entity IDs get the area name in front; rename them now if you prefer short IDs.
7. **Install it on the wall** with the Qube **switched off** (installation.md, section 2 and 3): D+ → A,
   D− → B; measure ≈ +1.5 V between D+ and D− first. Switch the Qube on, check 5 V on the pigtail, then plug in
   the display.
8. **First day: listen only.** "Qube control" starts as *Off (listen only)*. The LinQ is gone, so the Qube runs
   on its own for now (or on HA's Qube thermostat). Check that:
   - the room temperature is plausible: compare with a thermometer next to it, and set `temp_offset` (the
     first install needed −1.6);
   - "Qube control status" says `dry run: would send demand ON/off` and follows the target;
   - "Other controller on RS485" is **off**.
9. **Let it control the Qube.**
   1. On the Qube, enable **"LinQ room"** in the installer menu.
   2. If HA has its own Qube thermostat, switch it **off** - or import the
      [hand-over blueprint](home-assistant/blueprints/openqontrol_handover.yaml), which does this for you.
   3. Set "Qube control" to **Thermostat**.
   4. **Outdoor temperature.** The LinQ also sent the Qube an outdoor temperature from its weather data. If
      your Qube has no outdoor sensor of its own (terminals XP1-7/10 unused), its weather curve depends on
      that value: without the LinQ it stays frozen at the last one. Check the Qube's outside temperature in
      HA against a real one. If it does not follow, switch **"Send outside temperature to the Qube"** on
      (source `outside_tx_entity`, step 3) and check that the Qube's value follows within a minute. With an
      outdoor sensor of its own, leave it off. "Outside temperature status" and "Buitentemp. fout" on the
      display warn when the value cannot be kept up to date
      ([master-mode.md](docs/master-mode.md#sending-the-outside-temperature-to-the-qube)).
   5. Within a few seconds: status `LinQ: demand …`, "Qube responding" on, "RS485 Modbus exceptions" 0. Raise
      the target 1 K above the room: the heat pump should start after its own delays.
10. **Optional:** import the [hot-water](home-assistant/blueprints/openqontrol_hot_water.yaml) blueprint for
    "Extra warm water", and the [CO2 calibration](home-assistant/blueprints/openqontrol_co2_calibration.yaml)
    blueprint if you have a trusted CO2 sensor in the same room.

**Going back:** set "Qube control" to *Off (listen only)*, switch HA's Qube thermostat back on (or reconnect
the LinQ), and disable "LinQ room" on the Qube if the LinQ is not back.

### Feedback

Please report problems and observations as a GitHub issue (or to the maintainer directly), with:
- what you did and what you expected;
- the ESPHome log around the moment (`esphome logs <your yaml>`), and the states of "Qube control status",
  "Qube responding", "Other controller on RS485" and "Room sensor status";
- photos when it is about fit, the adapter ring or the wiring.

Useful to hear about even when all is well: your wall box type, the `temp_offset` you ended up with, and how the
room temperature compares with your old LinQ.

## Firmware

Each setup has one starter file. Everything you normally change is in that file: settings, which packages to use,
and your network.

| Starter file | For |
|---|---|
| [`matouch-qube-thermostat.yaml`](firmware/matouch-qube-thermostat.yaml) | the wall thermostat that replaces the LinQ (display + backpack) |
| [`openqontrol-remote.yaml`](firmware/openqontrol-remote.yaml) | a display without the backpack that operates a thermostat in Home Assistant |
| [`openqontrol-bridge.yaml`](firmware/openqontrol-bridge.yaml) + [`openqontrol-display.yaml`](firmware/openqontrol-display.yaml) | draft: bridge at the Qube, display in the living room ([`remote-setup.md`](docs/remote-setup.md)) |

**Updating.** The starter file pins a version (`ref: v0.5`). Read the release notes, change `ref` to the newer tag and
install. Don't use `main` on a device that controls your heating.

**Changing more.** Every package lists its extra settings under `substitutions` at the top; set them in your own file.
You can also change or remove parts of a package from your own file with
[`!extend` and `!remove`](https://esphome.io/components/packages/). To edit the packages themselves (or to build
without internet access to GitHub), copy `firmware/packages/` next to your file and replace the `packages:` section:

```yaml
packages:
  board: !include packages/board_matouch_rotary_21.yaml
  sensor: !include packages/sensor_sht45.yaml
  # ... one line per package that your starter file uses
```

**Coming from v0.5 or older.**
- "Room sensor fault" and "Outside temperature fault" are now called "Room sensor status" and "Outside temperature
  status". HA sees them as new entities: change automations that use the old ones, and delete the old entities.
- Both boards now have a "Restart" button. Remove your own if you had added one with that name.
- The starter files now use `qube_1_…` as the example entity IDs, the Qube integration's default. Keep the IDs in your
  own file if they work.
- With a bridge: update the bridge and the display together.

**Coming from v0.3 or older.** The packages no longer contain the Wi-Fi, API and OTA settings, because ESPHome doesn't
allow `!secret` in packages from GitHub. Copy section 3 (*Network*) of the starter file into your own file, and for the
bridge/display also add `link_key: !secret openqontrol_link_key` to the substitutions. Keep your own `name`, and your
existing `api_encryption_key`: otherwise HA sees a new device and the update over Wi-Fi is refused. For the `ota:` part,
see *Encrypted updates* below.

**Encrypted updates (coming from v0.4 or older).** Updates over Wi-Fi are now encrypted with the API key, instead of
protected by a separate `ota_password`. New devices need nothing extra. For a device that is already installed:

1. Open the device log and look for the `Encryption:` line under *Over-The-Air updates*.
   - `offered, plaintext accepted`: go to step 2. This is what v0.4 shows when your `api:` block has an encryption key.
   - No such line: keep `password: !secret ota_password` under `ota:`, install once with ESPHome 2026.10 or newer, and
     check again.
2. Replace the password line, so that the block looks like this, and install over Wi-Fi:

   ```yaml
   ota:
     - platform: esphome
       encryption:
   ```

3. The log now shows `Encryption: required`. Install once more to check that encrypted updates work. After that you can
   delete `ota_password` from your `secrets.yaml`, if no other device uses it.

Don't change `api_encryption_key` along the way, and keep a copy of it: from step 2 on the device only accepts updates
made with that key. Without it you need a USB cable to install new firmware.

The packages:

| Package | What |
|---|---|
| `board_matouch_rotary_21` | display (ST7701S over mipi_rgb), backlight, knob + push button, CST826 touch, I2C |
| `sensor_sht45` | SHT45 temperature/humidity with `temp_offset` (humidity corrected to the true temperature); readings outside 5-35 °C become unknown |
| `ha_info` | outside, supply and hot-water temperature and heat pump status from HA for the info page; "Extra warm water" (fires an event for an HA automation) |
| `control_qube_master` | **default:** the knob is the thermostat (ESPHome thermostat, own climate entity in HA) and, with "Qube control" = Thermostat, drives the Qube over RS485 (LinQ emulation). Reads outside and hot-water temperature from the Qube, room-sensor failsafe, optional daily hot-water window. See [`docs/master-mode.md`](docs/master-mode.md) |
| `control_ha` | **alternative:** HA's climate entity is the thermostat and the knob is its remote (needs "Allow the device to perform Home Assistant actions" in the ESPHome integration options). The knob never writes to the bus |
| `ui_nest` | home screen (orange while heating, tick ring, setpoint), menu, info page, sensor-fault screen, dimming; turn + press to confirm |
| `rs485_monitor` | UART on GPIO44 (38 400 8N1), hex log, reply checking, "Other controller on RS485" |
| `backpack_v1` | the backpack PCB: TCA9554 switches for TX, termination and bias; "RS485 bus mode" with the lock-out while another master is active |
| `sensor_stcc4` | optional STCC4 CO2 sensor, every 60 s, compensated with the SHT45; `calibrate_co2` action; CO2 on the info page and an optional CO2 alert (settings "CO2 alert" + "CO2 alert threshold", default on at 1200 ppm) |

Use exactly one control package. Technical settings (bus mode, protocol, RS485 termination and bias) are
disabled by default in HA; the defaults are right for a normal install.

Home Assistant blueprints (hand-over with an HA Qube thermostat, extra warm water, CO2 calibration) are in
[`home-assistant/blueprints/`](home-assistant/blueprints/).

## Documentation

- [`installation.md`](docs/installation.md): cables, desk test, adapter-ring fit, wiring (LinQ D+/D− → A/B),
  wall installation, troubleshooting.
- [`master-mode.md`](docs/master-mode.md): how the knob drives the Qube, settings, safety rules, entities, the
  first supervised test.
- [`tips-and-faq.md`](docs/tips-and-faq.md): swapping the LinQ, practical tips (cable bundling, location,
  calibration) and an FAQ.
- [`rs485-bus.md`](docs/rs485-bus.md): the sniffed Qube ↔ LinQ bus (38 400 8N1 Modbus RTU, register map).
- [`backpack-pcb-spec.md`](docs/backpack-pcb-spec.md): backpack schematic spec, BOM, depth budget, open items.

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
| `firmware/` | ESPHome starter files (one per setup) + the packages they load | running on the first install (control_qube_master, backpack, STCC4) |
| `home-assistant/blueprints/` | HA automations for the hand-over, extra warm water, CO2 calibration | written from working automations |
| `hardware/kicad/` | `gen_netlist.py` (parts + nets), `build_pcb.py` (placement), `route.py` (Freerouting + GND planes), satellite board, BOMs | v0.3: built and installed |
| `hardware/fab/<board>/` | PCBWay order files: `-gerbers.zip`, `-bom.csv`, `-centroid.csv` (made by `kicad/fab.py`); the satellite has `with-co2/` and `without-co2/` | v0.3 |
| `hardware/renders/` | copper renders of the routed boards | |
| `hardware/enclosure/` | `adapter_ring.scad` (+ `.stl`/`.3mf`), `adapter_ring_deep.scad` (+ `.stl`/`.3mf`, deep-set box: 10 mm longer, tapered back), `front_view.py` drawing | v2.4 (tighter, longer grip on the back of the MaTouch) |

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
v2.4 (2026-12-04): in v2.3 the back of the MaTouch could still turn in the ring (one layer of washi tape made it tight), so the
grip bore is Ø50.4 (was 50.6, `fit_clearance` 0.2) and holds the last 11 mm of the fixed back (was 6, `grip_len`); the turning part
stays 1 mm clear of the close bore when pressed.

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
