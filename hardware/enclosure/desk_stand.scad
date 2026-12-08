// Desk stand for the MaTouch ESP32-S3 Rotary 2.1" (remote setup: the OpenQontrol in the living room, a separate
// bridge at the Qube, see qube_bridge_box.scad). A wedge with the display on the slanted front, the backpack on a
// removable back panel and the SHT45/STCC4 satellite in its own vented chamber at the bottom front.
// Export with OpenSCAD >= 2025 snapshot, --backend=manifold. All dimensions in mm. PETG, 0.2 mm.
//
// Side view (front on the left):
//
//        ____________________
//       /  MaTouch          |   collar + grip bore + stop tabs: same as adapter_ring.scad, the display sits
//      /==O  (Ø79 ring)  [] |   at the same depth, so the knob turns and presses the same way
//     /   |<-collar      [] |<- back panel (removable): backpack in a slot, USB-C power inlet, vents
//    /_sens_chamber______[]_|
//      vents front + floor
//
// Print the BODY face down (the slanted front on the bed): no supports, the collar points straight up. The roof of
// the sensor chamber is perpendicular to the front, so it prints as a wall. Print the BACK PANEL flat, rails up.
//
// Assembly: (1) backpack into the panel slot, wire the USB-C inlet to J1 (+5V, GND), plug the cables in;
// (2) satellite into the chamber through the slot in its roof (from the open back, connector end up), cable to J5;
// (3) MaTouch into the front, USB-C pigtail + PicoBlade I2C cable to the backpack; (4) screw the panel on (4x M3x8).

/* [Stand] */
W        = 90;     // width
D        = 80;     // depth (footprint)
H        = 95;     // height at the back
tilt     = 20;     // front face leans back this much from vertical
wall     = 2.4;
s_c      = 58;     // display centre, measured up along the front face from the bottom edge

/* [MaTouch (as adapter_ring.scad)] */
matouch_front_d = 79;
matouch_back_d  = 50;
matouch_neck_len = 26;
switch_travel   = 2;
ring_gap        = switch_travel + 1;
plate_t         = 3;     // front face thickness around the display
fit_clearance   = 0.2;
free_clearance  = 1.0;
grip_len        = 11;
lead_in         = 1.0;
collar_t        = 3.0;
stop_count      = 4;
stop_w          = 14;
stop_r          = 2;
stop_t          = 3.5;
stop_angle      = 45;

/* [Sensor chamber] */
sat_w     = 10;      // satellite board width (across)
sat_len   = 18;      // board length, connector at the top end
sat_t     = 1.6;
sat_fit   = 0.4;
ch_roof   = 16.2;    // inner roof of the chamber, up along the front (the connector end sticks out above it)
ch_wall   = 2.0;
board_off = 5.0;     // air gap between the inside of the front and the board (parts face the front)
vent_h    = 1.6;     // front slots
vent_pitch = 3.2;

/* [Back panel] */
panel_t     = 2.4;
panel_fit   = 0.25;
boss        = 8;       // square corner bosses for the panel screws
boss_len    = 10;
screw_hole  = 2.6;     // M3 self-tapping into PETG
bp_d        = 48;      // backpack Ø
bp_gap      = 5;       // backpack PCB to the panel (THT pins + air)
bp_z        = 46;      // backpack centre height (world)
slot_engage = 2.5;     // how far the rails reach over the board edge
usb_win     = [9.4, 3.6];   // USB-C receptacle window (generic 2-pin USB-C power breakout with 5.1 k CC)
usb_pcb     = [13.5, 11];   // breakout PCB pocket on the inside (glue it in); VERIFY against the board you buy
usb_pos     = [W / 2 + 22, 14];   // window centre (x, z) on the panel

/* [Preview] */
part = "assembly";   // [assembly, exploded, panel_view, body, panel, section]
ghosts = true;       // show the MaTouch, backpack and satellite in the assembly preview

$fn = 96;

L      = H / cos(tilt);                       // slant length of the front
hole_d = matouch_back_d + 2 * fit_clearance;
free_d = matouch_back_d + 2 * free_clearance;
collar_d = free_d + 2 * collar_t;
collar_depth = matouch_neck_len - ring_gap - plate_t;
grip_top = -collar_depth + grip_len;
board_Z  = -plate_t - board_off;              // face-local Z of the board's front side
s_floor  = (wall - (board_Z - sat_t) * sin(tilt)) / cos(tilt);   // where the board rests on the floor
ch_half  = sat_w / 2 + sat_fit;

// face-local frame: X = across, Y = up along the front (s), Z = out of the front (0 = outer surface)
module face() rotate([90 - tilt, 0, 0]) children();

module profile(back_extra = 0) polygon([[0, 0], [D + back_extra, 0], [D + back_extra, H], [H * tan(tilt), H]]);
module yz_extrude(x0, w) translate([x0, 0, 0]) rotate([90, 0, 90]) linear_extrude(w) children();

module shell() {
    difference() {
        yz_extrude(0, W) profile();
        yz_extrude(wall, W - 2 * wall) offset(delta = -wall) profile(20);   // open back
    }
    // thicker front around the display (plate_t), clipped to the body
    intersection() {
        yz_extrude(0, W) profile();
        face() translate([0, 0, -plate_t]) cube([W, L, plate_t]);
    }
}

module corner_bosses() {
    for (x = [wall, W - wall - boss], z = [wall, H - wall - boss])
        intersection() {
            yz_extrude(0, W) profile();
            translate([x, D - panel_t - boss_len, z]) cube([boss, boss_len, boss]);
        }
}
module boss_holes() {
    for (x = [wall + boss / 2, W - wall - boss / 2], z = [wall + boss / 2, H - wall - boss / 2])
        translate([x, D - panel_t - boss_len - 1, z]) rotate([-90, 0, 0]) cylinder(d = screw_hole, h = boss_len + 2);
}

// display mount: the adapter collar, perpendicular to the front
module collar() {
    face() translate([W / 2, s_c, -plate_t]) {
        translate([0, 0, -collar_depth]) cylinder(d = collar_d, h = collar_depth + 0.01);
        translate([0, 0, -collar_depth - stop_t]) difference() {
            cylinder(d = collar_d, h = stop_t);
            translate([0, 0, -1]) cylinder(d = hole_d, h = stop_t + 2);
        }
        for (i = [0 : stop_count - 1]) rotate([0, 0, stop_angle + i * 360 / stop_count])
            translate([hole_d / 2 - stop_r, -stop_w / 2, -collar_depth - stop_t])
                cube([collar_d / 2 - hole_d / 2 + stop_r, stop_w, stop_t]);
    }
}
module bore() {
    face() translate([W / 2, s_c, -plate_t]) {
        translate([0, 0, grip_top]) cylinder(d = free_d, h = plate_t - grip_top + 1);
        translate([0, 0, grip_top - lead_in]) cylinder(d1 = hole_d, d2 = free_d, h = lead_in + 0.01);
        translate([0, 0, -collar_depth - 1]) cylinder(d = hole_d, h = grip_len + 1.01);
    }
}

// sensor chamber: side walls + roof (roof perpendicular to the front), open to the floor vents
module chamber_solid() {
    intersection() {
        yz_extrude(wall, W - 2 * wall) offset(delta = -wall + 0.01) profile();
        face() translate([W / 2 - ch_half - ch_wall - 1, -20, -60]) cube([2 * (ch_half + ch_wall + 1), 20 + ch_roof + ch_wall, 60 - plate_t + 0.01]);
    }
}
module chamber_void() {
    intersection() {
        yz_extrude(wall, W - 2 * wall) offset(delta = -wall) profile();
        face() translate([W / 2 - ch_half, -20, -61]) cube([2 * ch_half, 20 + ch_roof, 61 - plate_t + 0.01]);
    }
    // grooves for the board edges + the slot through the roof
    face() translate([W / 2 - ch_half - 1, -20, board_Z - sat_t - sat_fit / 2]) cube([2 * (ch_half + 1), 20 + ch_roof, sat_t + sat_fit]);
    face() translate([W / 2 - ch_half, ch_roof - 1, board_Z - sat_t - sat_fit / 2]) cube([2 * ch_half, ch_wall + 2, sat_t + sat_fit]);
    // front slots (between the front and the board: air in through the floor, past the SHT45, out at the front)
    for (s = [s_floor + 2 : vent_pitch : ch_roof - 2])
        face() translate([W / 2 - ch_half + 0.6, s, -plate_t - 1]) cube([2 * ch_half - 1.2, vent_h, plate_t + 2]);
    // floor vents in front of and behind the board
    intersection() {
        translate([0, 0, -1]) cube([W, D, wall + 1.01]);
        union() for (z0 = [-plate_t - 0.6, board_Z - sat_t - 1.2])
            face() translate([W / 2 - ch_half + 0.6, -30, z0 - (board_off - 1.4)]) cube([2 * ch_half - 1.2, 40, board_off - 1.4]);
    }
}

module feet() for (x = [12, W - 12], y = [14, D - 12]) translate([x, y, -1]) cylinder(d = 10.5, h = 1.6);

module body() {
    difference() {
        union() { shell(); corner_bosses(); collar(); chamber_solid(); }
        bore(); boss_holes(); chamber_void(); feet();
    }
}

rail_y0   = D - panel_t - bp_gap - sat_t - 2.6;   // front face of the rails
groove_y0 = D - panel_t - bp_gap - sat_t - 0.25;
module rail_block(sx) {
    x_in = W / 2 + sx * (bp_d / 2 - slot_engage);
    translate([sx > 0 ? x_in : x_in - 6, rail_y0, bp_z - 14]) cube([6, D - panel_t - rail_y0 + 0.01, 28]);
}
module rail_groove(sx) {
    x_in = W / 2 + sx * (bp_d / 2 - slot_engage - 0.01);
    x_out = W / 2 + sx * (bp_d / 2 + 0.6);
    translate([min(x_in, x_out), groove_y0, bp_z - 15]) cube([abs(x_out - x_in), sat_t + 0.5, 40]);
}

// back panel, lying in the opening; local panel coords: x = world x, z = world z, panel inner face at y = D - panel_t
module panel() {
    difference() {
        union() {
            translate([wall + panel_fit, D - panel_t, wall + panel_fit]) cube([W - 2 * (wall + panel_fit), panel_t, H - 2 * (wall + panel_fit)]);
            // backpack slot: two side rails + a foot, each with a groove at bp_gap from the panel; the board drops
            // in from the top and rests in the foot
            for (sx = [-1, 1]) rail_block(sx);
            translate([W / 2 - 8, rail_y0, bp_z - bp_d / 2 - 3.3]) cube([16, D - panel_t - rail_y0, 6]);
            // frame around the USB-C breakout
            translate([usb_pos[0] - usb_pcb[0] / 2 - 1.6, D - panel_t - 2.5, usb_pos[1] - usb_pcb[1] / 2 - 1.6])
                cube([usb_pcb[0] + 3.2, 2.5, usb_pcb[1] + 3.2]);
        }
        // grooves for the board edge (open at the top of the side rails)
        for (sx = [-1, 1]) rail_groove(sx);
        translate([W / 2 - 9, groove_y0, bp_z - bp_d / 2 - 0.3]) cube([18, sat_t + 0.5, 6]);
        // panel screws
        for (x = [wall + boss / 2, W - wall - boss / 2], z = [wall + boss / 2, H - wall - boss / 2])
            translate([x, D + 1, z]) rotate([90, 0, 0]) { cylinder(d = 3.4, h = panel_t + 2); cylinder(d1 = 6.4, d2 = 3.4, h = 1 + 1.6); }
        // USB-C window + PCB pocket
        translate([usb_pos[0], D + 1, usb_pos[1]]) rotate([90, 0, 0])
            linear_extrude(panel_t + 3) offset(r = usb_win[1] / 2 - 0.01) square([usb_win[0] - usb_win[1], 0.02], center = true);
        translate([usb_pos[0] - usb_pcb[0] / 2, D - panel_t - 2.6, usb_pos[1] - usb_pcb[1] / 2]) cube([usb_pcb[0], 2.6 + 0.8, usb_pcb[1]]);
        // chimney vents at the top
        for (x = [W / 2 - 24 : 6 : W / 2 + 24]) translate([x - 1.5, D - panel_t - 1, H - wall - 16]) cube([3, panel_t + 2, 10]);
        // label recess
        translate([W / 2, D + 0.01, 10]) rotate([90, 0, 0]) mirror([1, 0, 0]) linear_extrude(0.6)
            text("OpenQontrol", size = 5, halign = "center", font = "Liberation Sans:style=Bold");
    }
}

// ---------- ghosts for the preview ----------
module ghost_matouch() {
    face() translate([W / 2, s_c, 0]) {
        color([0.15, 0.15, 0.17]) translate([0, 0, ring_gap]) cylinder(d = matouch_front_d, h = 11.3);
        color([0.05, 0.08, 0.12]) translate([0, 0, ring_gap + 11.3]) cylinder(d = 53, h = 0.3);
        color([0.55, 0.57, 0.6]) translate([0, 0, ring_gap - matouch_neck_len]) cylinder(d = matouch_back_d, h = matouch_neck_len);
        color([0.2, 0.2, 0.2]) translate([-4.5, -10, ring_gap - matouch_neck_len - 12]) cube([9, 7, 12]);   // 90° USB-C plug
    }
}
module ghost_backpack() {
    translate([W / 2, D - panel_t - bp_gap, bp_z]) rotate([90, 0, 0]) {
        color([0.1, 0.4, 0.2]) cylinder(d = bp_d, h = sat_t);
        color([0.85, 0.85, 0.8]) for (p = [[0, 15.5, 5], [-17, 4, 5], [-8, -18.5, 6], [6, -18.5, 6], [-17, -8, 4]])
            translate([p[0], -p[1], sat_t]) cube([7, 5, p[2]], center = false);
        color([0.15, 0.15, 0.15]) translate([2, 0, sat_t]) cube([5, 4, 1.6]);
    }
    color([0.15, 0.15, 0.15]) translate([usb_pos[0] - usb_pcb[0] / 2, D - panel_t - 2.6, usb_pos[1] - usb_pcb[1] / 2]) cube([usb_pcb[0], 1.6, usb_pcb[1]]);
}
module ghost_satellite() {
    face() translate([W / 2 - sat_w / 2, s_floor, board_Z - sat_t]) {
        color([0.1, 0.25, 0.6]) cube([sat_w, sat_len, sat_t]);
        color([0.9, 0.9, 0.9]) translate([3.5, 7.5, sat_t]) cube([3, 3, 1]);
        color([0.9, 0.9, 0.9]) translate([2, sat_len - 5, sat_t]) cube([6, 4.2, 2.9]);
    }
}

module assembly(explode = 0) {
    color([0.93, 0.92, 0.88]) body();
    translate([0, explode, 0]) {
        color([0.78, 0.8, 0.83]) panel();
        if (ghosts) ghost_backpack();
    }
    if (ghosts) { ghost_matouch(); translate([0, 0, -explode * 0.5]) ghost_satellite(); }
}

if (part == "body") body();
else if (part == "panel") rotate([-90, 0, 0]) translate([0, -D, 0]) panel();   // print orientation: flat, rails up
else if (part == "exploded") assembly(60);
else if (part == "panel_view") rotate([-90, 0, 0]) translate([0, -D, 0]) { color([0.78, 0.8, 0.83]) panel(); ghost_backpack(); }
else if (part == "section") intersection() { assembly(); translate([W / 2, -10, -10]) cube([W, D + 20, H + 20]); }
else assembly();

echo(str("stand ", W, " x ", D, " x ", H, " mm, front ", tilt, "° back; display centre ", s_c * cos(tilt), " mm high; ",
         "sensor chamber ", s_floor, "-", ch_roof, " mm up the front"));
