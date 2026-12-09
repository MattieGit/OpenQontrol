// Desk stand, concept A "pedestal" (Nest-style): the MaTouch in a round pod, tilted back 15°, on a neck over a
// round foot. The SHT45/STCC4 satellite sits in the front of the foot, ~4 cm below the pod, in its own air path
// (in under the foot, out through slots in the front edge): heat from the display rises away from it.
// Export with OpenSCAD >= 2025 snapshot, --backend=manifold. PETG, 0.2 mm. Shares matouch_pod.scad.
//
// Parts (all without supports):
//   foot  : foot + neck in one piece, printed upright. Underside: sensor pocket, cable groove, 2 ballast pockets
//           (glue in M16/M20 washers or coins), 4 rubber-foot recesses (2-3 mm feet: the sensor breathes under the foot)
//   front : pod front, printed face down     cap: pod back, printed flat
// Assembly: (1) satellite cable (PicoBlade 4p <-> JST-SH 4p, 1:1) up through the neck; satellite pressed into its
// pocket under the foot. (2) cap onto the neck pad: 2x M3x10 from inside the cap. (3) USB-C panel extension into the
// cap. (4) plug both cables into the MaTouch, pod front onto the cap: 3x M3x8 countersunk from the back.
// (5) MaTouch into the front. The USB cable runs down the groove at the back of the neck.

include <matouch_pod.scad>

/* [Pedestal] */
elev     = 15;            // display tilt (back from vertical)
pod_c    = [-24.9, 80];   // pod centre (y, z)
foot_d   = 110;
foot_h   = 16;
foot_r   = 5;
neck_y   = 20;
neck_w   = 28;
neck_dd  = 18;
pad      = [26, 30, 8];   // x, y (along the cap), thickness behind the cap
pad_y0   = -22;           // bottom edge of the pad, pod frame y
pad_screws = [[-8, -14], [8, -14]];
chan_d   = 8;             // cable channel through the neck (the PicoBlade/JST-SH plugs pass through)
chan_top = [0, -7];       // where it comes out in the cap (pod frame)

/* [Sensor pocket (underside of the foot)] */
sens_y   = -43;           // centre
pocket_h = 9;
ballast  = [[-28, 2], [28, 2]];
ballast_d = 32;
ballast_h = 9;

/* [Preview] */
part = "assembly";   // [assembly, exploded, section, foot, front, cap]
ghosts = true;

module foot_body() {
    hull() {
        cylinder(d = foot_d, h = foot_h - foot_r);
        translate([0, 0, foot_h - foot_r]) rotate_extrude() translate([foot_d / 2 - foot_r, 0]) circle(foot_r);
    }
}
module pad_block() pod_place(elev, pod_c) translate([-pad[0] / 2, pad_y0, pod_back - pad[2]]) cube([pad[0], pad[1], pad[2]]);
module neck() hull() {
    translate([0, neck_y, foot_h - 2]) scale([neck_w / neck_dd, 1, 1]) cylinder(d = neck_dd, h = 2);
    pad_block();
}

module foot() {
    difference() {
        union() { foot_body(); neck(); }
        // cable channel: underside groove (foot) + straight channel up the neck into the pad
        hull() {
            translate([0, neck_y, -1]) cylinder(d = chan_d, h = 1);
            pod_place(elev, pod_c) translate([chan_top[0], chan_top[1], pod_back - 3]) cylinder(d = chan_d, h = 4);
        }
        translate([-chan_d / 2 - 0.5, sens_y, -1]) cube([chan_d + 1, neck_y - sens_y, 7]);
        // sensor pocket, open underneath; the board is pressed into the recess in its ceiling (parts down)
        translate([-sat_len / 2 - 1.5, sens_y - sat_w / 2 - 1.5, -1]) cube([sat_len + 3, sat_w + 3, pocket_h + 1]);
        translate([-sat_len / 2 - 0.15, sens_y - sat_w / 2 - 0.15, pocket_h - 0.01]) cube([sat_len + 0.3, sat_w + 0.3, sat_t + 0.05]);
        // slots in the front edge
        for (x = [-8 : 4 : 8]) translate([x - 0.9, -foot_d / 2 - 1, 2]) cube([1.8, foot_d / 2 + sens_y + 1, 5]);
        // ballast + rubber feet
        for (b = ballast) translate([b[0], b[1], -1]) cylinder(d = ballast_d, h = ballast_h + 1);
        for (a = [30, 150, 210, 330]) rotate([0, 0, a]) translate([foot_d / 2 - 10, 0, -1]) cylinder(d = 10.5, h = 2);
        // pad screws (M3 self-tapping, from inside the cap)
        for (p = pad_screws) pod_place(elev, pod_c) translate([p[0], p[1], pod_back - pad[2] + 1]) cylinder(d = screw_hole, h = pad[2]);
        // USB cable: groove down the back of the neck and over the foot to the back edge
        translate([-4, neck_y + neck_dd / 2 - 4, foot_h - 4]) cube([8, 30, 100]);
    }
}

module cap_for_pedestal() pod_cap() {
    translate([chan_top[0], chan_top[1], pod_back - 1]) cylinder(d = chan_d, h = cap_t + 4);
    for (p = pad_screws) translate([p[0], p[1], pod_back - 1]) {
        cylinder(d = 3.4, h = cap_t + 4);
        translate([0, 0, 1 + 1.2]) cylinder(d = 6.4, h = cap_t + 4);   // head inside the pod
    }
}

module assembly(explode = 0) {
    color([0.93, 0.92, 0.88]) foot();
    pod_place(elev, pod_c) {
        translate([0, 0, explode]) {
            color([0.93, 0.92, 0.88]) pod_front();
            if (ghosts) translate([0, 0, explode * 0.6]) ghost_matouch();
        }
        color([0.8, 0.8, 0.78]) cap_for_pedestal();
        if (ghosts) ghost_usb_socket();
    }
    if (ghosts) translate([-sat_len / 2, sens_y - sat_w / 2, pocket_h - explode * 0.4]) ghost_satellite();
}

if (part == "foot") foot();
else if (part == "front") rotate([180, 0, 0]) pod_front();
else if (part == "cap") translate([0, 0, -pod_back]) cap_for_pedestal();
else if (part == "exploded") assembly(45);
else if (part == "section") intersection() { assembly(); translate([0, -100, -10]) cube([100, 200, 200]); }
else assembly();

echo(str("pedestal: foot Ø", foot_d, ", display centre ", pod_c[1], " mm high, top ",
         pod_world([0, pod_d / 2, -pod_len], elev, pod_c)[2], " mm"));
