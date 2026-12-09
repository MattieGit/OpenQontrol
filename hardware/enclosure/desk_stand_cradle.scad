// Desk stand, concept B "cradle": the round MaTouch pod lies tilted back 35° in a low cradle that wraps the bottom of
// the pod (like a puck in a bowl). The satellite sits in the front of the cradle, below the pod, with slots in the
// front face and air from underneath. Lower and more compact than the pedestal; the sensor is closer to the display.
// Export with OpenSCAD >= 2025 snapshot, --backend=manifold. PETG, 0.2 mm. Shares matouch_pod.scad.
//
// Parts (all without supports):
//   cradle : printed upright (solid, 15 % infill is plenty). Underside: sensor pocket, 2 screw holes, rubber feet
//   front  : pod front with 2 extra screw bosses at the bottom, printed face down     cap: printed flat
// Assembly: (1) satellite cable up through the cradle into the pod; satellite pressed into its pocket. (2) USB-C
// panel extension into the cap, cables into the MaTouch, cap onto the pod front (3x M3x8 from the back). (3) pod
// into the cradle, 2x M3x16 from underneath. (4) MaTouch into the front.

include <matouch_pod.scad>

/* [Cradle] */
elev       = 35;
pod_c      = [0, 57];
slab       = [108, 95];        // footprint
slab_y0    = -40;              // front edge
slab_h     = [18, 30];         // height at the front / back edge
slab_r     = 18;               // plan corner radius
soft       = 3;                // edge rounding
mount_x    = 12;               // the two bottom screws, pod frame x = ±mount_x
mount_p    = [-33.5, -24];     // their pod-frame (y, z): behind the collar, against the bottom of the shell
cable_at   = [0, -41, -14];    // cable hole through the bottom of the pod shell, pod frame

/* [Sensor pocket] */
sens_y     = -30;
pocket_h   = 9;

/* [Preview] */
part = "assembly";   // [assembly, exploded, section, cradle, front, cap]
ghosts = true;

module slab_block() {
    minkowski() {
        intersection() {
            translate([0, slab_y0 + slab[1] / 2, 0]) linear_extrude(slab_h[1]) offset(r = slab_r - soft)
                square([slab[0] - 2 * slab_r, slab[1] - 2 * slab_r], center = true);
            // sloping top
            translate([0, slab_y0 + soft, slab_h[0] - soft]) rotate([atan((slab_h[1] - slab_h[0]) / (slab[1] - 2 * soft)), 0, 0])
                translate([-100, -50, -100]) cube([200, 200, 100]);
        }
        sphere(soft, $fn = 24);
    }
}

module cradle() {
    difference() {
        intersection() { slab_block(); translate([-100, -100, 0]) cube([200, 300, 200]); }
        // the pod sinks into the slab (with clearance), extended forward so nothing touches the knob ring
        pod_place(elev, pod_c) { translate([0, 0, pod_back - 0.3]) cylinder(d = pod_back_d + 0.6, h = 0.01); hull() {
            translate([0, 0, pod_back - 0.3]) cylinder(d = pod_back_d + 0.6, h = cap_t + 0.3);
            translate([0, 0, -taper_from]) cylinder(d = pod_d + 0.6, h = taper_from + 40);
        } }
        // sensor pocket open underneath, board pressed into the ceiling recess (parts down), slots in the front face
        translate([-sat_len / 2 - 1.5, sens_y - sat_w / 2 - 1.5, -1]) cube([sat_len + 3, sat_w + 3, pocket_h + 1]);
        translate([-sat_len / 2 - 0.15, sens_y - sat_w / 2 - 0.15, pocket_h - 0.01]) cube([sat_len + 0.3, sat_w + 0.3, sat_t + 0.05]);
        for (x = [-8 : 4 : 8]) translate([x - 0.9, slab_y0 - 5, 2]) cube([1.8, sens_y - slab_y0 + 5, 5]);
        // cable channel: pocket -> hole in the bottom of the pod
        hull() {
            translate([0, sens_y + sat_w / 2, 2]) cylinder(d = 7, h = 1);
            translate(pod_world(cable_at, elev, pod_c)) sphere(d = 7);
        }
        // screws from underneath into the pod's bottom bosses
        for (sx = [-1, 1]) let(p = pod_world([sx * mount_x, mount_p[0], mount_p[1]], elev, pod_c)) translate([p[0], p[1], -1]) {
            cylinder(d = 3.4, h = p[2] + 1);
            cylinder(d = 6.5, h = p[2] - 12 + 1);   // counterbore: an M3x16 reaches 12 mm up
        }
        // USB cable leaves over the back of the slab: shallow groove
        translate([-4.5, pod_world([0, usb_pos[1], pod_back], elev, pod_c)[1], 0]) cube([9, 100, 100]);
        for (x = [-38, 38], y = [slab_y0 + 14, slab_y0 + slab[1] - 14]) translate([x, y, -1]) cylinder(d = 10.5, h = 2);
    }
}

// pod front with two bosses at the bottom for the cradle screws (45° undersides: prints face down)
module front_for_cradle() {
    difference() {
        pod_front(cable_hole = cable_at) {
            for (sx = [-1, 1]) hull() {
                translate([sx * mount_x - 5, -pod_d / 2, mount_p[1] - 4]) cube([10, 13, 8]);
                translate([sx * mount_x - 5, -pod_d / 2, mount_p[1] + 4]) cube([10, 4, 13]);
            }
        }
        for (sx = [-1, 1]) translate([sx * mount_x, mount_p[0], mount_p[1]]) rotate([elev - 90, 0, 0]) cylinder(d = screw_hole, h = 30, center = true);
    }
}

module assembly(explode = 0) {
    color([0.86, 0.84, 0.80]) cradle();
    pod_place(elev, pod_c) translate([0, -explode * 0.3, explode]) {
        color([0.96, 0.95, 0.92]) front_for_cradle();
        color([0.8, 0.8, 0.78]) pod_cap();
        if (ghosts) { translate([0, 0, explode * 0.8]) ghost_matouch(); ghost_usb_socket(); }
    }
    if (ghosts) translate([-sat_len / 2, sens_y - sat_w / 2, pocket_h - explode * 0.4]) ghost_satellite();
}

if (part == "cradle") cradle();
else if (part == "front") rotate([180, 0, 0]) front_for_cradle();
else if (part == "cap") translate([0, 0, -pod_back]) pod_cap();
else if (part == "exploded") assembly(50);
else if (part == "section") intersection() { assembly(); translate([0, -100, -10]) cube([100, 200, 200]); }
else assembly();

echo(str("cradle: display centre ", pod_c[1], " mm high, top ", pod_world([0, pod_d / 2, 0], elev, pod_c)[2], " mm"));
