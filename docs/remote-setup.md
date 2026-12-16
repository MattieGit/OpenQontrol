# Remote setup: display in the living room, bridge at the Qube (DRAFT, untested)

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
the same on both) and with a rolling code against replays. It runs alongside each device's
normal Wi-Fi/API connection to Home Assistant; HA is not needed for control.

- Display → bridge (every 5 s and on change): room temperature, humidity, and commands
  (target + heat on/off + a sequence number; applied once per new number).
- Bridge → display: target, heat on/off, heating, failsafe, outside and hot-water temperature.
- No room reading for 120 s: the bridge's room-sensor failsafe takes over (HA fallback
  sensor, else the weather curve). "Display connected" / "Bridge connected" show the link in HA.
- Default addressing is broadcast (255.255.255.255) on the local network; set
  `link_addresses` to the other device's fixed IP if the network filters broadcasts.
  Both must be on the same subnet/VLAN for broadcast.

Why not ESP-NOW: it uses the Wi-Fi radio's current channel, so both devices must stay on
the same channel as their access points. With several access points on different channels
(common), the link would break when one device roams.

## Wiring the XIAO

See the header of `firmware/packages/board_xiao_esp32s3.yaml` (I2C D4/D5, UART D6/D7,
I2C at 10 kHz on the ESP32's internal pull-ups, so no resistors are needed with a short cable;
for a longer one, fit the backpack's DNP 4.7 k R16/R17).
