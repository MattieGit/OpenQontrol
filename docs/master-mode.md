# Master mode: the knob drives the Qube

With the `control_qube_master` package the knob is the thermostat itself (ESPHome thermostat on the SHT45). With
**"Qube control" = Thermostat** it tells the Qube to heat over the old LinQ RS485 bus. Heating then keeps working
without Home Assistant or Wi-Fi.

**Verified on the first install (2026-12-02):** LinQ emulation with "LinQ room" enabled on the Qube. The
Qube takes the knob's room temperature, setpoint and demand and starts heating.

## Switching it on

The device page has one switch for this, **"Qube control"**:

- **Off (listen only)**: a dry run. The thermostat runs and "Qube control status" shows what it would send
  (`dry run: would send demand ON`). Nothing is written to the bus.
- **Thermostat**: the knob writes to the Qube, as long as no other controller was heard on the bus for 60 s
  (see "Other controller on RS485").

Before you switch to Thermostat:
1. Enable **"LinQ room"** in the Qube's installer menu.
2. Remove the LinQ from the bus, or leave it disconnected.
3. If HA has its own Qube thermostat (the Qube integration's climate), switch it **off**. Otherwise both
   control the Qube. The [handover blueprint](../home-assistant/blueprints/openqontrol_handover.yaml) does this
   for you in both directions.

"Qube control" sets the backpack's "RS485 bus mode" (Thermostat = Master, Off = Monitor). Bus mode, the
protocol, RS485 termination and RS485 bias are **disabled by default** in HA: they are technical, and the
defaults are right for a normal install. Enable them under the device's disabled entities if you need them.

## Protocols ("Qube master protocol")

| Protocol | Writes | Qube setting | Status |
|---|---|---|---|
| **LinQ emulation** (default) | every ~2 s, like the LinQ: f32 160 room temperature, f32 223 room setpoint, f32 221 room humidity, coil 19 heat demand | "LinQ room" enabled (installer menu) | **works** (2026-12-02) |
| **Direct demand** | coil 22 = 0 (winter) just before each heat start; coil 67 every 10 s and on change; room temperature to f32 160 | none | **does not work over RS485**: the Qube acknowledges the coil-67 writes, but its RS485 port has its own map, coil 67 over TCP stays off and the Qube does not heat. Kept for experiments |

Reads in both protocols, every 30 s (FC03): **outside temperature** (holding 18) and **DHW tank temperature**
(holding 16). On the RS485 port the measurements sit in holding registers 14 below the TCP input registers
that HA reads (outside 18, DHW 16, supply 6, return 8).

Frames: FC15 (one coil), FC16 (float32, word order ABCD) and FC03, one request at a time, at most one per
0.5 s. The Qube sometimes answers after ~190 ms; the knob waits 400 ms for a reply.

## Outside temperature

"Outside temperature source" (config): **Qube (RS485)** (default) or **Home Assistant**. The preferred source
is used while it is valid (fresh within 2 min, between −35 and +45 °C); otherwise the other one. "Outside
temperature source used" shows which one is active, or `unavailable`. The value is shown on the info page and
used by the failsafe.

### Sending the outside temperature to the Qube

The LinQ also wrote the **outside temperature** (f32 158, from its weather data). A Qube without an
outdoor sensor of its own on XP1-7/10 (the installation manual lists that sensor as optional with a
LinQ Up) takes the outside temperature, and so its **weather curve**, from those writes. Without them it
keeps the last value the LinQ sent: after a LinQ swap the curve sits at one fixed temperature (seen on
the first install: frozen at 6.2 °C, later 0.0 °C after a Qube restart).

Switch **"Send outside temperature to the Qube"** (config, default off) writes it every 10 s in LinQ
emulation, from `outside_tx_entity` (substitution, e.g. a weather station). Point it at a real outdoor
sensor, never at the Qube's own outside temperature entity. The default is `sensor.outdoor_temperature`:
keep it and create an HA template sensor with that ID (state = your outdoor sensor) to choose or change the
source in HA without reflashing. It writes only while HA is connected and the
value lies between −35 and +45 °C; otherwise the Qube keeps the last value. Check afterwards that the
Qube's outside temperature (HA integration, or "Outside temperature" here with source Qube) follows.

While the switch is on (and the knob controls the Qube in LinQ emulation), **"Outside temperature status"**
shows *Problem* when:

- nothing could be written for 5 min (`outside_tx_fault_min`): HA offline, the source unavailable or
  implausible, or transmitting blocked by another controller on the bus;
- the Qube's read-back outside temperature differs from the written value by more than 1.5 K for 5 min
  (the Qube does not take it, e.g. it has its own outdoor sensor);
- the source value has not changed for 6 h (`outside_tx_stale_h`): a frozen source.

The display then shows **"Buitentemp. fout"** in amber on the home screen (below the target) and an amber
"BUITEN · FOUT" tile on the info page, because the Qube's weather curve is running on an old value.
"Outside temperature write status" (diagnostic) gives the reason and the last value written. Use the fault
sensor for a notification in HA (an HA-offline fault can only be seen on the display, or by HA once the
link is back).

## Safety rules built in

- **TX only with no other master on the bus:** the backpack keeps TX blocked while another controller (a LinQ)
  has been heard in the last 60 s ("Other controller on RS485" on). It takes 3 foreign frames in 10 s; replies
  to the knob's own requests don't count.
- **Off (listen only) = dry run.**
- **Room sensor failsafe:** a room reading outside 5-35 °C counts as invalid. After 2 min without a valid
  reading, "Room sensor status" shows *Problem* and the display shows **STORING / Sensorfout**:
  1. While HA is connected, the knob regulates on the fallback room sensor (`failsafe_climate_entity`'s current
     temperature) at a fixed **20 °C** (`failsafe_target`).
  2. Otherwise the Qube heats on its **weather curve** while it is colder than 15 °C outside
     (`failsafe_outside_on`), or always when the outside temperature is unknown.

  Demand switches at most every 5 min; "off" on the thermostat is respected. The fault clears after 3 valid
  readings in a row.

  With a separate display ([remote-setup.md](remote-setup.md)) this takes about **4 minutes** after the last packet:
  the bridge first keeps using the last reading for 2 min (`link_timeout_s`), and then the 2 min above start.
- **Home Assistant or Wi-Fi away:** the device keeps running. It never restarts because HA is away, and without Wi-Fi
  only every 6 h, to recover a stuck radio (ESPHome's default is 15 min for both).
- **Leaving Thermostat or switching protocol** sends "demand off" on the coil that is no longer written. If the
  knob loses power, the Qube keeps the last values: with demand on it keeps heating on its weather curve.
- **Boot target:** a knob without a stored target starts at 20 °C (`default_target`), not at ESPHome's 15 °C
  minimum. Target changes are stored within 5 s.
- **Double thermostat (Direct demand only):** HA's Qube thermostat must be off; otherwise the status shows
  `conflict: HA thermostat is on`.

## Hot water

- **"Extra warm water"** (knob menu and device-page button) fires the "Hot water request" event. An HA
  automation then starts a forced DHW run ([hot-water blueprint](../home-assistant/blueprints/openqontrol_hot_water.yaml)).
  The knob refuses and says so when the tank is already ≥ 46 °C (`dhw_boost_below`; the Qube only starts a
  forced run below its DHW setpoint − 5 K) or HA is not connected.
- **"Warm water program"** (optional, for installs without HA; *untested*): **Off** (default) or **Daily
  window**. During the window between "Warm water window start" and "Warm water window end" (hours, local
  time via SNTP), coil 62 = 1 is written, like the LinQ's own DHW program. Needs "LinQ DHW" enabled on the
  Qube. With HA, leave it Off and run DHW from HA.

## CO2 calibration (STCC4)

The STCC4 can read too low or too high during its first days. The HA action `esphome.<node>_calibrate_co2`
(target ppm, 350-2000) does a forced recalibration right after the next measurement, while the sensor is idle.
"CO2 calibration" shows `pending`, `calibrated to X ppm (was Y, correction Z)` or `failed: …`. Calibrate against
a trusted sensor in the same room when the air is still (at night), or in fresh outdoor air (~420 ppm). The
[CO2 calibration blueprint](../home-assistant/blueprints/openqontrol_co2_calibration.yaml) does this at night,
once, when both sensors have been stable for an hour.

## Entities

| Entity | What |
|---|---|
| Thermostat (climate) | the knob's thermostat: target 15-25 °C, heat/off, 0.3 K below / above the target, ≥ 5 min run and off |
| Qube control (select) | Off (listen only) / Thermostat |
| Qube control status (diagnostic) | `LinQ: demand ON`, `dry run: would send demand off`, `blocked: other master on the bus`, `room sensor failed: …`, `conflict: …` |
| Qube responding (diagnostic) | the Qube answered one of the knob's requests in the last 30 s (only with Qube control = Thermostat) |
| Other controller on RS485 (diagnostic, problem) | another master was heard in the last 60 s: the knob does not transmit |
| Room sensor status (diagnostic, problem) | the failsafe is active |
| Outside temperature / Hot water temperature | from the Qube over RS485, HA as the fallback |
| Outside temperature source (config) / … used (diagnostic) | see above |
| Send outside temperature to the Qube (config) | LinQ emulation: write f32 158 from `outside_tx_entity` |
| Outside temperature status / Outside temperature write status (diagnostic) | see above |
| Warm water program, window start / end (config) | see Hot water |
| Extra warm water (button), Hot water request (event) | see Hot water |
| CO2 calibration (diagnostic) | result of the last calibration (with the STCC4) |
| RS485 Modbus writes / exceptions (diagnostic) | counters; exceptions should stay 0 |
| Qube master protocol, RS485 bus mode / termination / bias (config) | disabled by default |

## Home Assistant blueprints

In [`home-assistant/blueprints/`](../home-assistant/blueprints/) (import them into HA; written from the
author's working automations, the blueprint versions themselves are untested):

| Blueprint | What |
|---|---|
| `openqontrol_handover.yaml` | hands control between the knob and an HA Qube thermostat when "Qube control" changes, mirrors the target both ways, falls back to HA when the knob is unavailable for 10 min |
| `openqontrol_hot_water.yaml` | "Extra warm water" → the Qube integration's forced DHW switch on, off again when the run has ended |
| `openqontrol_co2_calibration.yaml` | one-off night-time CO2 calibration against a reference sensor |

## First test, supervised

1. Flash with `control_qube_master` and `backpack_v1`. "Qube control" stays **Off (listen only)**. Turn the
   target up and down: "Qube control status" follows (`dry run: would send demand ON/off`).
2. Enable "LinQ room" on the Qube, take the LinQ off the bus and switch HA's own Qube thermostat off.
3. Set "Qube control" to **Thermostat**. Within a few seconds: status `LinQ: demand …`, "Qube responding" on,
   exceptions 0, "Other controller on RS485" off. In the Qube integration, `sensor.qube_modbus_roomtemp` shows
   the knob's temperature.
4. Raise the target 1 K above the room: demand on, the heat pump starts (after its own delays). Lower it: demand
   off after the 5-minute minimum run.
5. Back to **Off (listen only)**: demand goes off. To return to HA control, switch HA's thermostat back on.

If "Qube responding" stays off, look at the ESPHome log at DEBUG: write lines without a reply mean the Qube
doesn't answer (check A/B, termination, slave address `qube_slave`). If "Other controller on RS485" is on,
something else (the LinQ) still talks on the bus.
