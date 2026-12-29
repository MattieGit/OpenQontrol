# Remote setup: display in the living room, bridge at the Qube (DRAFT)

The link between the two devices has been tested on hardware with fixed IP addresses. Still to be tested: the link with
broadcast (the default), and controlling a real Qube through the bridge.

For homes where the wall box with the LinQ cable is not where the thermostat should be.

- **Bridge** (`firmware/openqontrol-bridge.yaml`): a Seeed XIAO ESP32-S3 + the backpack in
  `hardware/enclosure/qube_bridge_box.scad`, next to the Qube. It IS the thermostat
  (`control_qube_master`: LinQ emulation over RS485, failsafe), without a display.
- **Display** (`firmware/openqontrol-display.yaml`): a MaTouch with the sensor board on its
  I2C port, no backpack (e.g. the desk stand). It sends the room temperature/humidity and the
  knob actions, and shows what the bridge reports.

## The link

The two talk directly over UDP on the normal Wi-Fi network (ESPHome `udp` +
`packet_transport`), encrypted with a shared key (`openqontrol_link_key` in secrets.yaml,
which the starter files pass on as `link_key`; the same on both) and with a rolling code against replays. It runs alongside each device's
normal Wi-Fi/API connection to Home Assistant; HA is not needed for control.

### Creating the link key

ESPHome turns any string into a 256-bit key (SHA-256), but use a long random one: 32 random
bytes written as 64 hex characters. Generate it once, on any computer:

```
openssl rand -hex 32
# or
python3 -c "import secrets; print(secrets.token_hex(32))"
```

Put exactly the same value in the `secrets.yaml` of BOTH devices (display and bridge):

```yaml
openqontrol_link_key: "3f9c...a1"   # the 64 hex characters from above
```

A different key on one side shows up as "Bridge connected" / "Display connected" staying off
in Home Assistant. Changing the key later means reflashing both.

- Display → bridge (every 5 s and on change): room temperature, humidity, and commands
  (target + heat on/off + a sequence number; applied once per new number).
- The bridge confirms each command at once. Until then the display repeats it every 0.4 s, for
  at most 8 s; without a confirmation the screen says "Niet ingesteld" and the command is dropped.
  Both devices log this under `link` ("confirmed after ... ms").
- Bridge → display: confirmed command number, target, heat on/off, heating, failsafe, outside and hot-water temperature.
- Nothing heard for 120 s (`link_timeout_s`): "Display connected" / "Bridge connected" go off in HA, both devices log
  it under `link`, and the display shows "Bridge onbereikbaar". 2 min later, so about 4 min after the last packet, the
  bridge's room-sensor failsafe takes over (HA fallback sensor, else the weather curve). A house cools slowly, so
  this delay does no harm, and a short interruption does not trigger the failsafe.
- Default addressing is broadcast (255.255.255.255) on the local network, so both must be on
  the same subnet/VLAN. Nothing has to be set, and a new router or other IP addresses make no difference.
- Optional: set `link_addresses` on each device to the address of the OTHER one. Wi-Fi repeats a lost packet to one
  address, but not a broadcast. Only do this with DHCP reservations in your router, because the link breaks when an
  address changes. Reserve them in the router rather than with `manual_ip`, which also stops working on another subnet.
- The link does not work through client isolation (often on for guest networks), between VLANs, or, with broadcast,
  when the access points filter broadcast traffic.
- Both packages turn Wi-Fi power saving off, which otherwise delays or loses packets.
- Use the same OpenQontrol version on both devices and update them together.

Why not ESP-NOW: it uses the Wi-Fi radio's current channel, so both devices must stay on
the same channel as their access points. With several access points on different channels
(common), the link would break when one device roams.

## Replacing a device

Give the new board the same YAML file (same `name` and `link_key`), install it, and then **restart the other device**
("Restart" on its device page in HA, *Herstarten* in the display's settings, or power). The same applies after erasing
a board's flash.

Why: every packet carries a counter that only goes up, so that recorded packets cannot be replayed. A new or erased
board starts counting from the beginning, and the other device refuses that as old (`Rolling code for … is old` in its
log) until it restarts. This is not done automatically, because that would also let recorded packets in.

## Wiring the XIAO

See the header of `firmware/packages/board_xiao_esp32s3.yaml` (I2C D4/D5, UART D6/D7,
I2C at 10 kHz on the ESP32's internal pull-ups, so no resistors are needed with a short cable;
for a longer one, fit the backpack's DNP 4.7 k R16/R17).
