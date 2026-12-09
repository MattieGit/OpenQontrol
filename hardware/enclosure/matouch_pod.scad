// Shared round "pod" for the desk stands (desk_stand_pedestal.scad, desk_stand_cradle.scad): it hugs the MaTouch
// ESP32-S3 Rotary 2.1" like the Nest housing. include<> this file; it draws nothing by itself.
//
// Pod frame: z = out of the display, origin = centre of the front face of the pod (the plate the knob presses
// toward). The MaTouch sits exactly as in adapter_ring.scad: same grip bore, collar and stop tabs, front ring
// ring_gap in front of the plate (a 2.5 mm shadow line around the knob).
//
// Parts: POD FRONT (plate + collar + round shell; print face down, no supports) and POD CAP (closes the back,
// carries the USB-C panel socket; print flat). 3x M3x8 countersunk from the back join them.
// Inside: a short USB-C panel-mount extension (90° plug into the MaTouch, socket in the cap), so any USB-C charger
// and a regular C-to-C cable power it. No backpack: the satellite plugs into the MaTouch's I2C port.

/* [MaTouch (as adapter_ring.scad)] */
matouch_front_d = 79;
matouch_back_d  = 50;
matouch_neck_len = 26;
switch_travel   = 2;
ring_gap        = switch_travel + 1;
plate_t         = 3;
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

/* [Pod] */
pod_d      = 84;      // 2.5 mm larger than the knob ring all round
pod_len    = 42;      // plate face to the back of the shell (MaTouch 23 + 90° USB-C plug ~13 + slack)
pod_wall   = 2.4;
pod_chamfer = 1.2;
cap_t      = 2.4;
taper_from = 20;      // the shell is cylindrical for the first taper_from mm, then tapers to
pod_back_d = 66;      // this Ø at the back (slimmer look; 22° cone, prints face down without supports)
cap_boss_r = 29.2;    // radius of the 3 screw bosses for the cap
cap_boss_a = [90, 210, 330];
screw_hole = 2.6;     // M3 self-tapping into PETG

/* [USB-C panel socket (in the cap)] */
usb_pos    = [0, 16];       // in the cap, pod frame x/y
usb_win    = [9.4, 3.6];    // receptacle window
usb_ears   = 28;            // screw-ear spacing of the panel-mount extension; VERIFY against the one you buy
usb_ear_d  = 3.2;

/* [Satellite (SHT45 + STCC4)] */
sat_w   = 10;
sat_len = 18;
sat_t   = 1.6;

$fn = 96;

hole_d   = matouch_back_d + 2 * fit_clearance;
free_d   = matouch_back_d + 2 * free_clearance;
collar_d = free_d + 2 * collar_t;
collar_depth = matouch_neck_len - ring_gap - plate_t;
grip_top = -collar_depth + grip_len;
pod_back = -pod_len - cap_t;            // z of the outside of the cap

// pod frame -> world for a pod tilted back by elevation e, centre at c = [y, z]
function pod_world(p, e, c) = [p[0], c[0] + p[1] * sin(e) - p[2] * cos(e), c[1] + p[1] * cos(e) + p[2] * sin(e)];
module pod_place(e, c) translate([0, c[0], c[1]]) rotate([90 - e, 0, 0]) children();

module collar_and_tabs() {
    translate([0, 0, -plate_t]) {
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
module matouch_bore() {
    translate([0, 0, -plate_t]) {
        translate([0, 0, grip_top]) cylinder(d = free_d, h = plate_t - grip_top + 1);
        translate([0, 0, grip_top - lead_in]) cylinder(d1 = hole_d, d2 = free_d, h = lead_in + 0.01);
        translate([0, 0, -collar_depth - 1]) cylinder(d = hole_d, h = grip_len + 1.01);
    }
}

module pod_outer() rotate_extrude() polygon([[0, 0], [pod_d / 2 - pod_chamfer, 0], [pod_d / 2, -pod_chamfer], [pod_d / 2, -taper_from],
                                             [pod_back_d / 2, -pod_len], [0, -pod_len]]);
module pod_inner() rotate_extrude() polygon([[0, -plate_t], [pod_d / 2 - pod_wall, -plate_t], [pod_d / 2 - pod_wall, -taper_from],
                                             [pod_back_d / 2 - pod_wall, -pod_len - 0.01], [pod_back_d / 2 - pod_wall, -pod_len - 1], [0, -pod_len - 1]]);
// cap screw bosses: radial blocks with a 45° underside (prints face down), clipped to the outside of the shell
module cap_bosses() for (a = cap_boss_a) rotate([0, 0, a]) translate([cap_boss_r - 3.25, -3.25, -pod_len])
    hull() { cube([20, 6.5, 8]); translate([6.5, 0, 0]) cube([13.5, 6.5, 8 + 6.5]); }

// children() = extra solids on the shell (mount bosses; clipped to the outside); cable_hole = radial hole, pod frame
module pod_front(cable_hole = undef) {
    difference() {
        union() {
            difference() { pod_outer(); pod_inner(); }
            collar_and_tabs();
            intersection() { pod_outer(); union() { cap_bosses(); children(); } }
        }
        matouch_bore();
        for (a = cap_boss_a) rotate([0, 0, a]) translate([cap_boss_r, 0, -pod_len - 1]) cylinder(d = screw_hole, h = 10);
        if (!is_undef(cable_hole)) translate(cable_hole) rotate([90, 0, 0]) cylinder(d = 7, h = 10, center = true);
    }
}

module pod_cap() {
    difference() {
        union() {
            translate([0, 0, pod_back]) hull() {
                translate([0, 0, pod_chamfer]) cylinder(d = pod_back_d, h = cap_t - pod_chamfer);
                cylinder(d = pod_back_d - 2 * pod_chamfer, h = cap_t);
            }
            // locating spigot inside the shell
            translate([0, 0, -pod_len]) difference() {
                cylinder(d = pod_back_d - 2 * pod_wall - 0.4, h = 2);
                translate([0, 0, -1]) cylinder(d = pod_back_d - 2 * pod_wall - 3.6, h = 4);
                for (a = cap_boss_a) rotate([0, 0, a]) translate([cap_boss_r, 0, 0]) cube([12, 9, 6], center = true);
            }
        }
        for (a = cap_boss_a) rotate([0, 0, a]) translate([cap_boss_r, 0, pod_back - 1]) {
            cylinder(d = 3.4, h = cap_t + 2);
            translate([0, 0, 1]) cylinder(d1 = 6.6, d2 = 3.2, h = 1.7);
        }
        // USB-C panel socket: window + two ear screws
        translate([usb_pos[0], usb_pos[1], pod_back - 1]) {
            linear_extrude(cap_t + 4) offset(r = usb_win[1] / 2 - 0.01) square([usb_win[0] - usb_win[1], 0.02], center = true);
            for (sx = [-1, 1]) translate([sx * usb_ears / 2, 0, 0]) cylinder(d = usb_ear_d, h = cap_t + 4);
        }
        children();
    }
}

// ---------- ghosts ----------
module ghost_matouch() {
    color([0.15, 0.15, 0.17]) translate([0, 0, ring_gap]) cylinder(d = matouch_front_d, h = 11.3);
    color([0.04, 0.07, 0.11]) translate([0, 0, ring_gap + 11.3]) cylinder(d = 53, h = 0.3);
    color([0.55, 0.57, 0.6]) translate([0, 0, ring_gap - matouch_neck_len]) cylinder(d = matouch_back_d, h = matouch_neck_len);
    color([0.2, 0.2, 0.2]) translate([-4.5, -19, ring_gap - matouch_neck_len - 11]) cube([9, 7, 11]);   // 90° USB-C plug
}
module ghost_usb_socket() {
    color([0.2, 0.2, 0.22]) translate([usb_pos[0] - 17, usb_pos[1] - 4, -pod_len + 0.01]) cube([34, 8, 2]);
    color([0.2, 0.2, 0.22]) translate([usb_pos[0] - 6, usb_pos[1] - 4, -pod_len + 2]) cube([12, 8, 10]);
}
module ghost_satellite() {
    color([0.1, 0.25, 0.6]) cube([sat_len, sat_w, sat_t]);
    color([0.9, 0.9, 0.9]) translate([sat_len - 5, 2, -2.9]) cube([4.2, 6, 2.9]);
    color([0.9, 0.9, 0.9]) translate([7.5, 3.5, -1]) cube([3, 3, 1]);
}
