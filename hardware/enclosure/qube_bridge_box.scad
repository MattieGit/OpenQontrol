// Box for the Qube-side bridge of the remote setup: an OpenQontrol backpack + a Seeed XIAO ESP32-S3, next to the Qube.
// No display: the XIAO runs the bus side (LinQ emulation, failsafe), the living-room OpenQontrol talks to it over Wi-Fi.
// Export with OpenSCAD >= 2025 snapshot, --backend=manifold. All dimensions in mm. PETG, 0.2 mm.
//
// Top view (lid off):            north
//        +---------------------------------+
//        |   [ XIAO ESP32-S3 ]  USB-C->W   |   XIAO on a pad, header pins UP (Dupont plugs from the
//        |                                 |   PicoBlade-to-Dupont cables on J3 + J4)
//        |        J3  J4                   |
//        |      /‾‾‾‾‾‾‾‾‾\                |
//        |  J5 |  backpack | J2 -> pigtail |   backpack (Ø48) parts up on two M2.5 standoffs
//        |     |   Ø48     |               |
//        |      \___J1____/                |
//        +--------| |----------------------+
//                cable gland: LinQ wall cable (B, A, GND, +5V) into J1
//
// Print the base open side up and the lid flat (outside down). Lid: 4x M3x8 into the corner bosses.

/* [Box] */
in_x   = 60;      // inside, east-west
in_y   = 88;      // inside, north-south
in_h   = 32;      // inside height (Dupont plugs stand ~20 mm above the XIAO)
wall   = 2.2;
floor_t = 2.4;
lid_t  = 2.4;
r_out  = 4;       // rounded corners
boss   = 7;
screw_hole = 2.6; // M3 self-tapping

/* [Backpack] */
bp_d     = 48;
bp_c     = [0, -12];        // centre in the box (box centre = 0,0)
standoff_h = 5;
standoff_d = 6;
bp_holes = [[-15.5, -14.5], [15.5, -14.5]];   // H1/H2, parts-up view (J1 south)
m25_hole = 2.1;

/* [XIAO ESP32-S3] */
xiao     = [21, 17.8, 1.2];
xiao_c   = [2, 26];         // centre in the box
pad_h    = 4;               // raised pad, room for the header solder joints underneath

/* [Cable gland + mounting] */
gland_d  = 6.5;
gland_z  = 9;
ear_w    = 12;
ear_hole = 4.5;

/* [Preview] */
part = "assembly";   // [assembly, base, lid, open]
ghosts = true;

$fn = 64;
out_x = in_x + 2 * wall;
out_y = in_y + 2 * wall;
out_h = floor_t + in_h;

module rbox(x, y, h, r) linear_extrude(h) offset(r = r) square([x - 2 * r, y - 2 * r], center = true);

module base() {
    difference() {
        union() {
            rbox(out_x, out_y, out_h, r_out);
            // wall ears east/west
            for (sx = [-1, 1]) translate([sx * (out_x / 2 + ear_w / 2 - 2), 0, 0]) rbox(ear_w + 4, 30, 3.5, 3);
        }
        translate([0, 0, floor_t]) rbox(in_x, in_y, in_h + 1, max(r_out - wall, 0.5));
        for (sx = [-1, 1]) translate([sx * (out_x / 2 + ear_w / 2), 0, -1]) {
            cylinder(d = ear_hole, h = 6);
            translate([0, 0, 1 + 3.5 - 2]) cylinder(d1 = ear_hole, d2 = ear_hole + 4, h = 2.01);
        }
        // cable gland (south wall, in line with J1)
        translate([bp_c[0], -out_y / 2 - 1, floor_t + gland_z]) rotate([-90, 0, 0]) cylinder(d = gland_d, h = wall + 2);
        // vents in the north wall (top)
        for (x = [-15 : 5 : 15]) translate([x - 1.25, out_y / 2 - wall - 1, out_h - 10]) cube([2.5, wall + 2, 6]);
    }
    // lid bosses in the corners
    for (sx = [-1, 1], sy = [-1, 1])
        difference() {
            translate([sx * (in_x / 2 - boss / 2), sy * (in_y / 2 - boss / 2), 0]) translate([-boss / 2, -boss / 2, 0]) cube([boss, boss, out_h]);
            translate([sx * (in_x / 2 - boss / 2), sy * (in_y / 2 - boss / 2), out_h - 12]) cylinder(d = screw_hole, h = 13);
        }
    // backpack standoffs
    for (h = bp_holes) translate([bp_c[0] + h[0], bp_c[1] + h[1], floor_t - 0.01])
        difference() { cylinder(d = standoff_d, h = standoff_h); cylinder(d = m25_hole, h = standoff_h + 1); }
    // rest for the far edge of the backpack (north), so it does not tilt
    translate([bp_c[0] - 4, bp_c[1] + bp_d / 2 - 5, floor_t - 0.01]) cube([8, 4, standoff_h]);
    // XIAO pad: supports the middle of the board, the header rows hang over the recess on both sides
    translate([xiao_c[0], xiao_c[1], floor_t - 0.01]) difference() {
        translate([-xiao[0] / 2 - 2, -xiao[1] / 2 - 2, 0]) cube([xiao[0] + 4, xiao[1] + 4, pad_h + 1.2]);
        translate([-xiao[0] / 2 - 0.2, -xiao[1] / 2 - 0.2, pad_h]) cube([xiao[0] + 0.4, xiao[1] + 0.4, 2]);   // pocket
        for (sy = [-1, 1]) translate([-xiao[0] / 2 + 1, sy * (xiao[1] / 2 - 1.3) - 1.6, 1]) cube([xiao[0] - 2, 3.2, pad_h]);   // pin rows
        translate([-xiao[0] / 2 - 3, -5, pad_h - 0.5]) cube([4, 10, 3]);   // USB-C end open (west)
    }
    // strain relief for the wall cable: two posts with a cable-tie slot
    for (sx = [-1, 1]) translate([bp_c[0] + sx * 7 - 1.5, -in_y / 2 + 1.5, floor_t - 0.01])
        difference() { cube([3, 4, gland_z + 5]); translate([-1, 1, gland_z - 3]) cube([5, 2, 2.2]); }
}

module lid() {
    difference() {
        union() {
            rbox(out_x, out_y, lid_t, r_out);
            // locating lip
            translate([0, 0, -2]) difference() {
                rbox(in_x - 0.5, in_y - 0.5, 2.01, max(r_out - wall, 0.5));
                translate([0, 0, -1]) rbox(in_x - 3.7, in_y - 3.7, 4, 0.5);
                for (sx = [-1, 1], sy = [-1, 1]) translate([sx * (in_x / 2 - boss / 2), sy * (in_y / 2 - boss / 2), 0]) cube([boss + 1, boss + 1, 6], center = true);
            }
        }
        for (sx = [-1, 1], sy = [-1, 1]) translate([sx * (in_x / 2 - boss / 2), sy * (in_y / 2 - boss / 2), -3]) {
            cylinder(d = 3.4, h = 10);
            translate([0, 0, 3 + lid_t - 1.8]) cylinder(d1 = 3.4, d2 = 6.6, h = 1.81);
        }
        translate([0, 6, lid_t - 0.6]) linear_extrude(1) text("OpenQontrol", size = 6, halign = "center", font = "Liberation Sans:style=Bold");
        translate([0, -6, lid_t - 0.6]) linear_extrude(1) text("Qube bridge", size = 4.5, halign = "center", font = "Liberation Sans");
    }
}

// ---------- ghosts ----------
module ghost_backpack() {
    translate([bp_c[0], bp_c[1], floor_t + standoff_h]) {
        color([0.1, 0.4, 0.2]) cylinder(d = bp_d, h = 1.6);
        // connectors, parts-up view (KiCad y flipped): J1 south edge, J3/J4 north, J2/J5 west
        color([0.2, 0.55, 0.3]) translate([-6, -15.5 - 3, 1.6]) cube([12, 6, 5]);          // J1 push-in
        color([0.85, 0.85, 0.8]) translate([-17 - 3, -4 - 2.5, 1.6]) cube([6, 5, 6]);     // J2
        color([0.85, 0.85, 0.8]) for (x = [-8, 6]) translate([x - 4, 18.5 - 3, 1.6]) cube([8, 4.5, 4.5]);   // J3 J4
        color([0.85, 0.85, 0.8]) translate([-17 - 3, 8 - 2, 1.6]) cube([5, 4.5, 3]);       // J5
        color([0.15, 0.15, 0.15]) translate([6, -4, 1.6]) cube([6, 5, 1.7]);               // THVD1406
    }
}
module ghost_xiao() {
    translate([xiao_c[0], xiao_c[1], floor_t + pad_h]) {
        color([0.15, 0.15, 0.2]) translate([-xiao[0] / 2, -xiao[1] / 2, 0]) cube(xiao);
        color([0.75, 0.75, 0.78]) translate([-xiao[0] / 2 + 6, -6, xiao[2]]) cube([13, 12, 2.4]);
        color([0.7, 0.7, 0.72]) translate([-xiao[0] / 2 - 1, -4.5, xiao[2]]) cube([7.5, 9, 3.2]);   // USB-C (west)
        color([0.1, 0.1, 0.1]) for (sy = [-1, 1], i = [0 : 6]) translate([-xiao[0] / 2 + 2.5 + i * 2.54, sy * (xiao[1] / 2 - 1.3), xiao[2]]) cube([2.5, 2.5, 2.5], center = false);
        color([0.9, 0.75, 0.2]) for (sy = [-1, 1], i = [0 : 6]) translate([-xiao[0] / 2 + 3.4 + i * 2.54, sy * (xiao[1] / 2 - 1.3) + 0.9, xiao[2]]) cube([0.64, 0.64, 8.5]);
    }
}

module assembly(open = false) {
    color([0.93, 0.92, 0.88]) base();
    if (!open) color([0.78, 0.8, 0.83]) translate([0, 0, out_h]) lid();
    if (ghosts) { ghost_backpack(); ghost_xiao(); }
}

if (part == "base") base();
else if (part == "lid") rotate([180, 0, 0]) lid();
else if (part == "open") assembly(true);
else assembly();

echo(str("bridge box ", out_x, " x ", out_y, " x ", out_h + lid_t, " mm (+ ears ", ear_w, " mm each side)"));
