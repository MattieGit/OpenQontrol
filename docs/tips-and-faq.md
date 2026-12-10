# Tips, tricks and FAQ

Practical lessons from the first installs. For the full build steps see [`installation.md`](installation.md); for
how the knob controls the Qube see [`master-mode.md`](master-mode.md).

## Swapping the LinQ for OpenQontrol

1. **Do everything on the desk first.** Flash the firmware, run the desk test and add the device to Home
   Assistant before you touch the wall. On the wall, the only thing left should be the wiring.
2. **Switch the Qube off.** The 5 V on the LinQ cable comes from the Qube and is always on, so a loose wire can
   short it while you work.
3. **Take the LinQ off the wall and photograph the terminal** before you undo anything. Note which colour goes to
   D+, D−, GND and +5 V. A strip of tape with the names on each wire helps.
4. **Undo the four wires and keep the LinQ.** It is your way back. Put it somewhere safe, with its screws.
5. **Measure before you connect.** Switch the Qube on and measure DC volts:
   - +5 V to GND: ≈ 5 V;
   - D+ (red probe) to D− (black probe): ≈ +1.5 V. If it reads −1.5 V, the labels are the other way round: swap
     the two.

   Then switch the Qube off again.
6. **Wire the backpack:** D− → J1 pin 1 (B), D+ → pin 2 (A), GND → pin 3, +5 V → pin 4. Wire it outside the
   box, where you can see the terminal.
7. **Fit the backpack and the ring, then the display.** Switch the Qube on and check 5 V on the USB-C pigtail
   before you plug it into the MaTouch.
8. **Start in "Off (listen only)"** for a day. Then enable "LinQ room" on the Qube, switch HA's own Qube
   thermostat off and set "Qube control" to Thermostat ([master-mode.md](master-mode.md#switching-it-on)).

**Going back to the LinQ:**
1. Set "Qube control" to *Off (listen only)*.
2. Switch the Qube off and reconnect the LinQ with the same four wires.
3. Switch the Qube on.

The LinQ does not need any setting on the Qube: "LinQ room" is the LinQ's own setting.

## Practical tips

- **Bundle the cables to the MaTouch.** Wrap a bit of tape around the two PicoBlade cables and the USB-C pigtail,
  a few centimetres from the MaTouch. Bundled, they fold into the box in one go when you press the display in,
  instead of three cables each finding their own way and ending up under a stop tab or the display's edge.
- **Leave just enough slack:** about 10 cm per cable is plenty. Longer cables have nowhere to go in a 60 mm box.
- **Choose the rotation before you press the display in.** The USB-C plug clears the stop tabs in all four
  positions, so pick the one where the cables bend least.
- **Press the display in straight,** with your palm on the front ring, until it rests on the four stop tabs.
  To take it out again, pull it straight out by the ring. Don't lever on the glass.
- **Insulate the backpack's solder side** with Kapton or electrical tape. It lies loose at the bottom of the box,
  and old screws, clips or a bare earth wire must not touch it.
- **Push-in terminals (J1 wall cable, J2 USB-C pigtail):** twist stranded wire tightly (or tin it lightly)
  before you push it in. To get a wire out again, use its **release slot**: every wire hole has its own small
  rectangular slot right next to it ([backpack photo](images/backpack.jpg)):
  - **J1** (the black 4-pole block at the edge of the board): the four small square openings in its top face,
    one per wire;
  - **J2** (the 2-pole block, marked "5V"): the rectangular openings beside the two round wire holes.

  Slide a small screwdriver (≈2 mm) into the slot of that wire and press the release **upwards**. You should
  feel a tiny click. Hold it up, and the wire slides out easily. Never pull a wire without holding the release:
  that damages the spring or tears thin wire. Don't twist the screwdriver in the slot either; the plastic is thin.
- **Check the cables, don't trust the label.** The JST-SH sensor cable must be pin-1-to-pin-1, and the PicoBlade
  cables must be same-direction. Both were wrong in the first build (installation.md, section 1).
- **The sensor board slides into the ring before the ring goes on the wall,** with its cable already plugged in
  and laid in the groove on the wall side.
- **Location:** the knob measures the room temperature itself. Avoid spots above a radiator, in direct sun, next
  to a door that opens to a cold hall, or above a lamp or a TV.
- **Calibrate the temperature after a day.** Put a trusted thermometer next to the display, compare for a few
  hours, and set `temp_offset` in your yaml (the first install needed −1.6). The humidity is corrected
  automatically.
- **Wi-Fi power:** `wifi_output_power` defaults to 8.5 dB to keep the ESP32 cooler, which helps the room
  reading. Raise it only if the connection is poor.
- **Rename the entities before you build automations.** If the device was in an area when you added it, the
  entity IDs start with the area name.
- **CO2:** the STCC4 can be off by a few hundred ppm during its first days. Leave it a few days, then calibrate
  it against a trusted sensor (or fresh outdoor air) with the `calibrate_co2` action or the blueprint.
- **CO2 on the display:** with the STCC4 package the info page shows "CO2 ... ppm". Above the
  *CO2 alert threshold* (device page, default 1200 ppm) a small amber CO2 icon appears at the bottom of the
  home screen and the info line reads "· ventileren"; it clears 100 ppm below the threshold. Switch
  *CO2 alert* off on the device page if you don't want it.
- **Updates go over Wi-Fi.** Only the very first flash needs USB, through the MaTouch's own USB-C port (the
  pigtail has no data lines).

## FAQ

**Does it keep heating without Home Assistant or Wi-Fi?**
Yes, with "Qube control" = Thermostat. The thermostat, the bus and the failsafe all run on the knob. Without HA
you lose the HA extras: "Extra warm water", the HA fallback sensor, and outside temperature from HA (the outside
temperature then comes from the Qube).

**What happens if the knob loses power?**
The Qube keeps the last values it got. If demand was on, it keeps heating on its own weather curve until the knob
is back or you change something on the Qube.

**Can the LinQ and OpenQontrol both be on the bus?**
Only for listening. With the LinQ connected, keep "Qube control" at *Off (listen only)*. The knob then shows
"Other controller on RS485" and never transmits, even when set to Thermostat. That is how the bus was analysed.
Only one of the two can control the Qube.

**"Other controller on RS485" is on, but the LinQ is gone.**
Something else is talking on the bus. Check that the LinQ is really disconnected. With firmware from before
2026-12-03, the knob could also mistake slow replies from the Qube for another controller: update the firmware.

**"Qube responding" is off.**
That sensor only means something with "Qube control" = Thermostat. If it stays off there:
- check A/B (measure ≈ +1.5 V from D+ to D−);
- check that "LinQ room" is enabled on the Qube;
- look at the ESPHome log for write lines without a reply.

**The display says "STORING / Sensorfout".**
The room sensor has given no plausible reading (5-35 °C) for 2 minutes. The knob is in its failsafe: it heats
to 20 °C on HA's fallback sensor, or on the Qube's weather curve. Check the JST-SH cable to the sensor board, and
look for `SCL is held low` in the log.

**Why do I have to press to confirm a new temperature?**
So that a bump or a child turning the knob never changes the heating. Without a press within 10 s the change is
cancelled ("Niet opgeslagen"). A press without a change opens the menu.

**Can it control hot water?**
"Extra warm water" (menu or device page) asks Home Assistant to start a forced DHW run; that needs the
hot-water blueprint. For installs without HA there is an optional daily "Warm water program". It needs "LinQ
DHW" on the Qube and is *not yet verified*. With HA, leave the program off and run DHW from HA.

**Why not "Direct demand"?**
It writes the Modbus demand coil that HA's Qube integration uses over TCP, but the Qube's RS485 port has its own
map, so it does nothing there. LinQ emulation is the default and works.

**The display texts are in Dutch.**
Yes, for now. Translations are welcome. The texts are in `firmware/packages/ui_nest.yaml`.

**The screen is dark or dim.**
It dims when idle. The first touch, turn or press only wakes it; it never changes anything.
