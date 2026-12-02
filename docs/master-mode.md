# Master mode: the knob drives the Qube *(not yet verified on a Qube)*

> **Known issue (2026-12-02, verified on the first install):** "Direct demand" does not work over RS485.
> The Qube acknowledges the coil-67 writes, but its RS485 port has its own register/coil map: coil 67
> over TCP (the HA integration's `modbus_demand`) stays off and the Qube does not heat. Use **LinQ
> emulation** with "LinQ room" enabled on the Qube (verified: the Qube takes the knob's room
> temperature and demand and starts the compressor). Measurements on the RS485 port sit in holding
> registers 14 below the TCP input registers (outside 18, DHW 16, supply 6, return 8).

With the `control_qube_master` package the knob is the thermostat itself (ESPHome thermostat on the SHT45) and,
in bus mode **Master**, writes heat demand to the Qube over the old LinQ RS485 bus. Heating then keeps working
without Home Assistant or Wi-Fi. The package compiles (ESPHome 2026.10); it has **not run on a Qube yet**.

## Protocols

| "Qube master protocol" | Writes | Qube setting | Status |
|---|---|---|---|
| **Direct demand** (default) | coil 22 = 0 (winter) just before each heat start; coil 67 (Modbus demand) every 10 s and on change; room temperature to holding 160 (information only) | none | coil 67 is the register the Qube HA integration's thermostat uses over Modbus TCP; over RTU untested |
| **LinQ emulation** | every ~2 s, like the LinQ: f32 160 room temperature, f32 223 room setpoint, f32 221 room humidity, coil 19 heat demand | "LinQ room" enabled (installer menu) | untested; the frames copy what was sniffed from the LinQ ([`rs485-bus.md`](rs485-bus.md)) |

Frames: FC15 (one coil) and FC16 (float32, word order ABCD), one request at a time, at most one per 0.5 s.

## Safety rules built in

- **TX only in Master mode and only with no other master on the bus:** the backpack keeps TX blocked while a
  LinQ (or anything else) has been heard in the last 60 s. The knob's own requests and the Qube's replies to
  them don't count as foreign traffic.
- **Monitor = dry run:** the thermostat runs and the diagnostic "Qube control" shows what it would send.
- **No room temperature = demand off** (same choice as the HA integration's thermostat).
- **Leaving Master mode or switching protocol** sends "demand off" on the coil that is no longer written. If
  the knob loses power, the Qube keeps the last value: with demand on it keeps heating on its weather curve.
- **Double thermostat:** in Direct mode, Home Assistant's `climate.qube_thermostat` must be **off** (in off
  mode it leaves coil 67 alone). If it isn't, "Qube control" shows `conflict: HA thermostat is on`.

## Entities

| Entity | What |
|---|---|
| Thermostat (climate) | the knob's own thermostat: target 15-25 °C, heat/off, 0.3 K below / above the target, ≥ 5 min run and off |
| Qube master protocol (config) | Direct demand / LinQ emulation |
| RS485 bus mode (config, backpack) | Monitor (dry run) / Master |
| Qube control (diagnostic) | `dry run: would send demand ON`, `direct: demand off`, `blocked: other master on the bus`, `room sensor failed: demand off`, `conflict: …` |
| Qube responding (diagnostic) | the Qube answered one of our requests in the last 30 s (only meaningful in Master mode) |
| RS485 Modbus writes / exceptions (diagnostic) | counters; exceptions should stay 0 |

## First test (Direct demand), supervised

1. Flash with `control_qube_master` (and `backpack_v1`). Bus mode stays **Monitor**. Set the knob's target
   and check that "Qube control" follows the thermostat (`would send demand ON/off`).
2. In Home Assistant, set `climate.qube_thermostat` to **off**.
3. Set "RS485 bus mode" to **Master** (disabled by default since 2026-12-02, like "RS485 termination", "RS485 bias" and "Qube master protocol": enable it under the device's disabled entities in HA first). Within a few seconds: "Qube control" = `direct: demand …`,
   "Qube responding" = on, exceptions 0. In the Qube integration, `switch.qube_modbus_demand` follows the knob's
   demand (within one poll) and `sensor.qube_modbus_roomtemp` shows the knob's temperature.
4. Raise the target 1 K above the room: demand on, the heat pump starts (after its own delays). Lower it: demand
   off after the 5-minute minimum run.
5. Back to **Monitor**: `switch.qube_modbus_demand` must go off. To return to HA control, set
   `climate.qube_thermostat` back to heat (or flash `control_ha` again).

If "Qube responding" stays off, look at the ESPHome log at DEBUG: `write coil 67 = 1` lines without a reply
mean the Qube doesn't answer on RTU (check A/B, termination, slave address `qube_slave`).
