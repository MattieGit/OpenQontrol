# Installation

How to build and install OpenQontrol in place of the LinQ wall unit, with the lessons from the first build
(v0.3 boards, desk test 2026-11-29, wall installation 2026-12-02, running since).

## 1. Before you start

Parts: see the table in the [README](../README.md#parts). Tools: a multimeter (DC volts + continuity), a small
flat screwdriver (≈2 mm) or a paper clip for the push-in terminals, Kapton or electrical tape, and for adjusting a
printed ring: a hobby knife, a junior hacksaw or razor saw and a small file.

### Cables: check them, don't trust the label

Two of the three cable types needed fixing in the first build:

| Cable | What to do |
|---|---|
| **JST-SH 4-pin** (backpack J5 → sensor board) | Use a real **pin-1-to-pin-1** STEMMA QT / Qwiic cable. A cheap "JST-SH" cable turned out to be wired reversed: the symptom is `SCL is held low` in the ESPHome log, and even the touch controller (0x15) disappears from the I2C scan. Both ends of the link have GND on pin 1. |
| **PicoBlade 4-pin** (backpack J3/J4 → MaTouch I2C/UART ports) | The board needs a **same-direction** cable (pin 1 to pin 1). Ready-made double-ended cables are often sold **reversed** (pin 1 to pin 4); that is what was ordered for the first build. Fix: pop the four contacts out of the housing at **one** end (lift the small latch with a needle) and put them back in the opposite order. Check with a continuity tester: MaTouch GND must reach backpack GND, and no 3V3 pin may meet a signal pin. |
| **USB-C pigtail, 2 wires** (backpack J2 → MaTouch) | A 2-wire pigtail has no CC resistors, so a USB-C charger or laptop port gives it **no 5 V**. For a desk test, power it from a USB-A port (USB-A to the pigtail's other end, or 5 V straight into J1). On the wall this doesn't matter: the bus 5 V is always on. |

### Desk test first

Do the whole electrical test on the desk, before anything goes into the wall:

1. Flash the firmware (`firmware/matouch-qube-thermostat.yaml`; enable `sensor_stcc4` in its package list if the
   sensor board has the CO2 sensor).
2. Feed 5 V into J1 only (pins 3 GND, 4 +5V). Check **TP1 = 5 V**, **TP2 = 3.3 V**, and the polarity on J2:
   red / pin 1 = +5 V. Nothing protects the line after J2, so measure before you plug in the MaTouch.
3. Connect the cables and power up. The I2C scan should show **0x15** (touch), **0x20** (TCA9554 on the
   backpack), **0x44** (SHT45) and **0x64** (STCC4, if fitted), and the sensors should report plausible values.

### Dry-fit the adapter ring

Push the MaTouch's back into the printed ring's collar before you go to the wall. It must go in without force,
rest on the four stop tabs, and the front must turn and press freely. The tabs must not bend when you press the
display home: rings before v2.2 had 1.2 mm tabs on a 1.6 mm collar that did; reprint those. From v2.3 the back of the collar is a closed ring under the boss slots: check that your box's screw bosses end at least 19 mm below the wall face (`lug_depth`). A ring that only turns out too tight once
it is screwed to the wall, with the cables behind it, is much harder to fix.

Then hold the ring against **your** wall box. Many flush boxes have plastic bosses around their screw inserts
that stick out of the box wall (on the first install: four, at 12, 3, 6 and 9 o'clock). The ring from v2.1 on
has slots for them (`lug_count`, `lug_angle`, `lug_slot_w` in `adapter_ring.scad`). A boss may stick out at
most 5 mm (`(box_d − matouch_back_d) / 2`), or it hits the MaTouch housing itself; the `.scad` warns about that.

An older print without the slots can be fixed by hand: two saw cuts along the collar per boss, from the wall
end to the plate, then snap the strip off at the plate with pliers or flush cutters and file the edges. Keep
the four stop tabs at 45° intact. PETG melts at high rotary-tool speeds: saw, or use a low speed.

**Box set deeper than the wall** (not flush, so its bosses run further than 19 mm behind the wall face and the
back ring lands on them): print `adapter_ring_deep.stl` instead. Everything the MaTouch touches is the same
(plate, bore, grip, stop tabs at 23.5 mm); only behind the tabs it is 10 mm longer: the boss slots run to
29 mm, and the part behind the tabs tapers from Ø58 to a Ø50 back ring (33.5 mm deep), which slides into the
box more easily. For a different offset, change `deep_box_extra` (and `tail_d`) in `adapter_ring_deep.scad`.

## 2. Wiring

The LinQ's wall terminal carries four wires from the Qube. On the LinQ the bus pair is labelled **D+ / D−**:

| LinQ terminal | Backpack J1 pin | Silkscreen |
|---|---|---|
| D− | 1 | B |
| D+ | 2 | A |
| GND | 3 | GND |
| +5 V | 4 | +5V |

The Qube's A line is the "+" line (measured: A − B = +1.5 V at idle, the Qube biases the bus itself, see
[`rs485-bus.md`](rs485-bus.md)), and the backpack's THVD1406 follows TI's convention (A = non-inverting), so
the pair connects straight: **D+ → A**. Check before you connect: with the Qube on and the LinQ removed,
measure DC volts with the red probe on D+ and the black probe on D−: **≈ +1.5 V**. If it reads −1.5 V, the wires
are labelled the other way round: swap them. A swapped pair doesn't damage anything (the knob just can't read
the bus); swapped 5 V / GND is caught by the reverse-polarity protection.

(The MAX13487E module of the hand-wired prototype had its own A/B labels reversed and had to be wired crossed.
That does not apply to the backpack.)

### Push-in terminals

J1 (4-pole, wire entry from the side) and J2 (2-pole, wire entry from the top) are Phoenix PTSM push-in
terminals or clones. Every wire hole has its own release slot next to it: on J1 the four small square
openings in the top face, on J2 the rectangular openings beside the two round wire holes. To release a wire:
slide a ≈2 mm screwdriver into that wire's slot and press the release **upwards** until you feel a tiny click,
hold it there, and slide the wire straight out. Don't pull without holding the release (it damages the spring
or tears thin wire) and don't twist the screwdriver in the slot (the plastic is thin on clones). Support the
board while you press. Twist stranded wire tightly (or tin it lightly) before inserting it.

## 3. Wall installation

1. **Switch the Qube off.** The 5 V on the wall cable comes from the Qube and is always on; with it off, a
   stray A/B wire cannot touch 5 V. Remove the LinQ.
2. **Sensor board into the ring.** It slides into the ledge from the wall side, before the ring is screwed on,
   with the JST-SH cable already plugged in. Lay the cable in the groove on the wall side of the plate; from
   v2.1 on that groove continues as a channel down the outside of the collar, so the cable isn't pinched
   between the box rim and the ring.
3. **Wire the backpack outside the box:** J1 the wall cable (table above), J5 the sensor cable, J2 the USB-C
   pigtail (red to "5V ▶"), J3/J4 the PicoBlade cables that passed the continuity check.
4. **Insulate the backpack.** It lies loose at the bottom of the box (its M2.5 holes are not used by the ring),
   so put Kapton tape (or electrical tape) on the solder side, keeping the terminal release slots, the test
   points and the connectors free. Remove or cover any metal in the box (old screws, clips, a bare earth wire),
   and make sure the MaTouch's metal USB-C plug cannot press onto the backpack's component side.
5. **Backpack into the box, then the ring.** Pull the pigtail and the PicoBlade cables through the collar and
   screw the ring to the box (the screw slots allow a little height adjustment).
6. **Switch the Qube on and measure 5 V on the pigtail** before plugging it into the MaTouch.
7. **Display last.** Plug in the PicoBlade cables and the USB-C plug, choose the rotation (the USB-C plug
   clears the stop tabs in all four), and press the MaTouch into the collar until it rests on the tabs.
   Tape the two PicoBlade cables and the USB-C pigtail together a few cm from the MaTouch first, so they
   fold into the box as one bundle (more in [`tips-and-faq.md`](tips-and-faq.md#practical-tips)).

## 4. Home Assistant

- Add the device in the ESPHome integration (it is discovered). The entity IDs get the area as a prefix if the
  device is in an area when it is added; rename them if you prefer short IDs.
- With `control_qube_master` (the default): "Qube control" starts as **Off (listen only)**. Follow
  [`master-mode.md`](master-mode.md) to let the knob drive the Qube ("LinQ room" on the Qube, HA's own Qube
  thermostat off, "Qube control" = Thermostat).
- With `control_ha`: enable **"Allow the device to perform Home Assistant actions"** in the device's ESPHome
  integration options, or the knob cannot change HA's thermostat. The knob never writes to the bus; leave
  "LinQ room" disabled on the Qube.

## 5. Troubleshooting

| Symptom | Likely cause |
|---|---|
| `SCL is held low`, I2C scan finds nothing (not even 0x15) | JST-SH sensor cable wired reversed: use a true pin-1-to-pin-1 STEMMA QT cable |
| MaTouch dead on the desk, backpack fine | 2-wire USB-C pigtail on a USB-C charger: no CC resistors, no 5 V. Use USB-A or feed J1 |
| I2C or UART dead with the backpack connected | reversed PicoBlade cable: it must be same-direction (pin 1 to pin 1); beep GND to GND (see section 1) |
| "Other controller on RS485" stays off with the LinQ still connected | A/B swapped (measure D+ − D− ≈ +1.5 V), or nothing is talking. Without the LinQ it is off by design: check "Qube responding" in Master mode instead |
| In Master mode "RS485 bus state" keeps switching to "blocked: other master on the bus" | Firmware before 2026-12-03: late Qube replies (~190 ms) fell outside the 150 ms reply window and counted as another master. Update the firmware (400 ms window, 3 foreign frames in 10 s) |
| Ring won't go into the box | screw-insert bosses: see "Dry-fit the adapter ring" |
