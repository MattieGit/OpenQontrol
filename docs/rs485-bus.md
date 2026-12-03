# Qube ↔ LinQ RS485 bus (sniffed 2026-10-30)

Captured with the DIY LinQ replacement (MaTouch ESP32-S3 + MAX13487E, listen-only,
ESPHome `thermostat-knob`). 80 s capture: 22 711 bytes, 2 700 CRC-valid frames, no junk.

## Line settings

| | |
|---|---|
| Physical | RS485 on the LinQ wall cable (5 V supply measures 5.5 V, 1 A) |
| Speed | 38 400 baud, 8N1 (bit time measured 25.6 µs) |
| Protocol | Modbus RTU |
| Master | LinQ |
| Slave | Qube controller, address 1 |
| Floats | float32, big-endian word order (ABCD) |
| Idle level | A–B = +1.54 V with only the Qube connected: the Qube biases the bus; no termination needed at 38 400 baud over ~10 m. The wall-cable labels are correct (A = +) |

**Reply time (2026-12-03, knob as master):** most replies come within ~10-20 ms, but FC16 writes to
holding 223 (room setpoint) were answered after ~190 ms. A master must wait at least ~250 ms for a reply
before it treats bus traffic as someone else's (the firmware waits 400 ms).

The register space is the same one HA reads over Modbus TCP (the library addresses
43, 44, 46, 101 and 169 hold the same values on both).

## What the LinQ writes (every ~1.5-2 s)

| Type | Addr | Value seen | Meaning |
|---|---|---|---|
| holding f32 | 160 | 21.6-21.8 | **LinQ room temperature** → appears as `sensor.qube_modbus_roomtemp` (input 75) |
| holding f32 | 223 | 21.0 | LinQ room setpoint (likely) |
| holding f32 | 221 | 59-60 | probably LinQ room humidity % (changes slowly) |
| holding f32 | 1002 | 59-60 | same value as 221 |
| holding f32 | 158 | 8.5 | outside temperature from the LinQ's internet weather (matches Met.no; the Qube's own sensor read 9.7); **3276.7 = no data** (seen 6 times in 42 h, minutes each) |
| holding f32 | 207 | 1-4, 9, 50 | **weather symbol** (not DHW): changes only with the 30-min weather update; 1 clear, 2 fair, 3 partly cloudy, 4 cloudy, 9 light rain (yr numbering, matches HA Met.no), 50 = probably none/unknown |
| holding f32 | 46 | 50.0 | `tapw_timeprogram_dhws_prog`: DHW program setpoint |
| holding f32 | 209 | 3.6 | wind speed, m/s (internet weather, matches Met.no) |
| holding f32 | 211 | 92.0 | outside relative humidity, % (internet weather) |
| holding f32 | 225 | 0.0 | precipitation (internet weather; 0 = dry) |
| holding u16 (FC16, 1 reg) | 1005, 1006 | 418-965; 17-3726 | **air quality** from the LinQ's own sensor: 1005 = CO2 ppm (eCO2, night floor ~420, follows the ground-floor OpenAir CO2 shape), 1006 = VOC (ppb-like; cooking/occupancy peaks). Not counters. 1006 every ~5.5 s, 1005 on change |
| coil (FC15) | 19 | toggles 0/1 | `bms_demand`: LinQ heat demand |
| coil (FC15) | 62 | 0; **1 daily 12:00-14:00** | the LinQ's **DHW program window** (set up as 12-14 h in the LinQ; owner, 2026-11-02). The Qube map names coil 62 `en_plantsetp_compens`; **ignored** with LinQ disabled: HA reads it as on all day and DHW is run by HA |

### Written only on a user action (24 h capture, LinQ app actions 2026-10-31)

| Type | Addr | Values | Meaning |
|---|---|---|---|
| holding u16 (FC16, 1 reg) | 1009 | 0 off, 2 DHW only, 3 heating + DHW, 5 cooling + DHW | operating mode; the app has no "heating only" (1 and 4 never seen) |
| coil (FC15) | 22 | 1 with mode 5 | `bms_summerwinter` (summer/cooling) |
| coil (FC15) | 19 | dropped at once for modes 0/2, back on for 3 | heat demand follows the mode |
| holding u16 pair | 1007/1008 | 100, 205 (+0) | room setpoint × 10, written with every 223 change |
| holding u16 pair | 1100 | 510 | DHW setpoint × 10, written with 46 on "save and exit" (46 → 51.0) |
| holding u16 | 1002 | 510, 530 | humidity × 10 next to the f32 221/1002 writes (reads back 0) |
| coil (FC15) | 23 | 1 for ~3 s | `tapw_timeprogram_bms_forced`: DHW start pulse |

- Calendar icon (schedule) and hand icon (manual): no own register. Only the resulting setpoint is
  sent (schedule → 10.0 °C here = 223 10 / 1007 100); a mode press without a setpoint change writes nothing.
- Cooling mode: a changed cooling setpoint goes out as 223 (15.0 at 16:40); otherwise 223 stays.
- IAQ and humidity limits set in the app are **not** sent to the Qube (LinQ-internal).
- 207 is the weather symbol (see above), not a DHW value.

### 42.5 h capture (2026-10-31 13:57 → 2026-11-02 08:24)

- 2.38 M log lines, **0 junk bytes**, no Modbus exceptions; the Qube answered every request
  (2 orphan responses in 1.75 M request/response pairs).
- Every write register except 1005/1006/1009/1007/1100 goes out every **~2.1 s** (≈71 700 writes each).
- Reads: coils 60/73/74 every ~1.5 s, coil 70 every ~4.2 s, the rest every 7.7-10.5 s; the weather
  block (158/209/211/207) changes every 30 min (at :59/:29, drifting ~10 s/h).
- **No clock/date writes** at all: the Qube never gets the LinQ's time; schedules stay in the LinQ.
- Heat demand (coil 19) switched 293 times (~3.4 per hour) under the LinQ's own thermostat.
- 2026-11-01 11:40-11:50: LinQ room temperature 21.3 → 18.5 → 21.4 °C in 10 min = known LinQ hardware fault (under investigation by the manufacturer), not the room.
- Gaps of 35-45 s in the log are sniffer side (flashes on 10-31, Wi-Fi/log drops on 11-01 11:40-11:53), not bus silence.

## What the LinQ reads (cycle of about 10 s)

The LinQ reads float registers with `count=1`, so it only gets the high word (values ±0.25 K).

| Type | Addr | Value seen | Meaning (match with HA) |
|---|---|---|---|
| holding | 0, 2 | 15.25 | unknown |
| holding | 6, 8 | 25.4 / 25.5 | supply / return temperature |
| holding | 10, 12 | 22.5 / 19.0 | source in / source out |
| holding | 16 | 47.9 | DHW tank temperature |
| holding | 43, 44, 48 | 2, 40, 40 | DHW dT, DHW User setpoint |
| holding | 73-79 | 21 / 24 / 19 / 18 | room setpoints (heat/cool day/night) |
| holding | 91, 93, 95, 97 | 35 / 32.5 / 30 / 23 | curve / no-curve / active flow setpoint (`plantsetp`, `usr_pid_heatsetp`, `heatsetp_1`) |
| holding | 101 | 32.5 | `usr_pid_heatsetp` |
| holding | 155 | 426 | unknown |
| holding | 162-237 | various | settings (169 = `regulation_buffersetp_max` 50; 201/203 = energy totals high word) |
| holding | 207-225 | | read back of its own writes |
| input | 4, 8 | 100 / 50 % | CV pump, source valve |
| input | 0, 2, 18-23, 171 | | measurements (not all mapped) |
| coil | 0-75 (≈20) | | status / enable flags (22 summer mode, 23 forced DHW, 45 anti-legionella, 66 SG-Ready B, 67 Modbus demand) |
| discrete | 3-8 | | outputs: cooling, 3-way valve, buffer pump, heater 1-3 |

## Effect on the Qube (with LinQ room/outside/DHW **disabled** on the controller)

- The Qube accepts the writes into its registers (`binary_sensor.qube_bms_demand` follows the
  LinQ's coil 19, and froze while the LinQ was unplugged on 2026-10-30 15:58-18:18).
- It does **not** act on them: on 2026-10-30, `bms_demand` was on from 15:52 to 19:48 while HA's
  `switch.qube_modbus_demand` was off, and the heat pump stayed in standby. Coil 62 (curve
  off) was written as 0 constantly, but the curve stayed enabled.
- Space heating is driven only by HA (`climate.qube_thermostat` → `switch.qube_modbus_demand`, coil 67).

## Wiring notes (MAX13487E module "RS485 V1.0")

- Header pin names are from the MCU's side: **RXD = DI** (chip pin 4), **TXD = RO** (pin 1),
  **EN = RE + SHDN** (pins 2+3).
- Listen-only: RXD and EN tied to 5 V. With DI low/floating the AutoDirection chip drives
  the bus, and the LinQ shows "Bus".
- The onboard 120 Ω termination (middle resistor "121" under the A/B header) was cut.
  With it in place the LinQ showed "Bus".
- The module's A/B are opposite to the bus labels, so they are wired crossed.
- RO → 10 k → ● → 15 k → GND, with ● to MaTouch GPIO44 (10k/15k because the bus 5 V is 5.5 V).
