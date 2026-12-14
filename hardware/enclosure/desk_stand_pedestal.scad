// Desk stand, concept A "pedestal" (Nest-style), v2 (2026-12-10): built to stay put when the knob is pressed.
// The MaTouch in a round pod, tilted back 20°, on a short neck over a Ø120 foot filled with ~330 g of steel shot (71 cm3).
// The SHT45/STCC4 satellite sits in the front of the foot in its own air path (in through the bottom plate, out
// through slots in the front edge), ~1 cm below the pod and away from the display's heat.
// Export with OpenSCAD >= 2025 snapshot, --backend=manifold. PETG, 0.2 mm. Shares matouch_pod.scad.
//
// Why it does not tip (estimate): a press on the knob pushes along the display axis, mostly backwards. With the
// pod low (centre 72 mm), 20° tilt and the foot reaching 65 mm behind the neck, the push needs ~11-13 N (1.1-1.3 kg)
// to tip it with ~330 g ballast (~12 N with the estimated 260 g of print + MaTouch), ~6 N without. A click needs ~3-5 N. Soft silicone feet stop it sliding.
//
// Parts (all without supports):
//   foot   : foot + neck in one piece, printed upright. Hollow: ballast channels (13 mm wide, bridged), open at the
//            bottom; the sensor chamber, the cable channel and the neck root stay walled off/solid. Its underside is
//            flat, so every rib and boss starts on the bed (no supports, no floating islands)
//            The neck root has an R6 fillet (v3.4: v3.3 snapped off at the sharp corner on the foot top). Slicer:
//            6 walls, top surface pattern concentric, no ironing (the top is a slope): Bambu Studio presets (X2D, PETG) in bambu_presets/.
//   bottom : bottom plate, full Ø120 disc under the foot, printed flat; 4x M3x8 countersunk into the foot; intake
//            slots under the sensor
//   front  : pod front, printed face down     cap: pod back, printed flat
// Assembly: (1) foot upside down: fill the ballast channels with steel shot (4.5 mm BBs; 71 cm3, ~330 g), level it off,
//   screw the bottom plate on. (2) satellite cable (PicoBlade 4p <-> JST-SH 4p, 1:1) in through the sensor
//   chamber and up the neck; satellite pressed into the chamber ceiling (parts down, socket towards the neck), cable
//   pressed into the run along the bottom, before the plate goes on.
//   (3) cap onto the neck pad: 2x M3x8 pan or socket head from inside the cap (an M3x10 would bottom out in the
//   7 mm pad hole: 1.2 mm floor under the head + 7 mm hole).
//   (5) satellite cable into the MaTouch, pod front onto the cap: 3x M3x8 countersunk from the back. (6) MaTouch in,
//   USB-C port at the TOP. (7) a regular USB-C cable (plug overmold up to ~12 x 7 mm): BEFORE the bottom plate goes
//   on, thread its MaTouch end in through the opening at the back edge, along the tunnel in the bottom and up
//   through the slot behind the neck; then up the groove at the back of the neck, through the cap opening into
//   the MaTouch.
//   (8) 4 silicone bumpers (Ø12, 3 mm) in the recesses of the bottom plate.

include <matouch_pod.scad>

/* [Pedestal] */
elev     = 20;            // display tilt (back from vertical)
neck_y   = 12;            // neck centre
pod_c    = [neck_y - 43.1, 72];   // pod centre (y, z); the pad (behind the cap) lands on the neck
foot_d   = 120;
foot_c   = 5;             // foot centre (y): reaches further behind the neck than in front of the knob
foot_h   = 16;
foot_r   = 5;
foot_wall = 3;
top_skin = 3;
neck_w   = 30;
neck_dd  = 20;
pad      = [26, 30, 8];   // x, y (along the cap), thickness behind the cap
pad_y0   = -22;
pad_screws = [[-8, -14], [8, -14]];
chan_d   = 8;             // cable channel up the neck (the PicoBlade/JST-SH plugs pass through)
chan_top = [0, -7];       // where it comes out in the cap (pod frame)
usb_w    = 8;             // USB cable: groove down the back of the neck (w x d) ...
usb_d    = 4;
usb_slot = [14, 20];      // ... straight down through a slot in the foot top behind the neck (x, y) ...
usb_tun  = [14, 8];       // ... and through a tunnel along the bottom (w, h; floor = bottom plate) out at the back
usb_y0   = neck_y + neck_dd / 2 - 4;   // where the groove / slot / tunnel start (y)

/* [Bottom plate + ballast] */
plate_tb   = 2.4;
slot_w     = 13;          // ballast channel width (bridged ceiling)
rib        = 2;
bosses     = [30, 150, 210, 330];   // plate screws, angle around the foot centre
boss_r     = 42;
feet_a     = [60, 120, 240, 300];
feet_r     = 48;

/* [Sensor chamber] */
// The satellite lies with its long side pointing at the neck: its JST-SH socket (on the short side, under the
// board) faces the cable run, so the plug and cable go straight from the socket into the channel.
sens_y   = -39;           // board centre (y)
pocket_h = 9;             // ceiling of the chamber (above the table); board pressed into the recess above it
plug_len = 7;             // room in the chamber behind the board end for the plug (housing 4.25 mm + cable)
run      = [5, 5];        // cable run from the chamber to the neck (w, h; open at the bottom, closed by the plate)
// intake slots in the bottom plate: kept where v3.0 had them so an existing plate still fits (4 of the 6 open
// into the chamber, the outer two end blind under the chamber wall)
intake_x = [-8 : 3.2 : 8];
intake_y = [-50, -40];

/* [Preview] */
part = "assembly";   // [assembly, exploded, section, foot, bottom, front, cap]
ghosts = true;

cav_z0 = plate_tb;                       // ballast cavity: from the top of the plate ...
cav_z1 = foot_h - top_skin;              // ... to under the top skin
chamber = [sat_w + 3, sat_len + 3 + plug_len];   // sensor chamber footprint (x, y), plug zone at the neck end
board_y0 = sens_y - sat_len / 2;                 // board front end (y)
ch_y0 = board_y0 - 1.5;                          // chamber front / back (y)
ch_y1 = board_y0 + sat_len + 1.5 + plug_len;

module foot_body() translate([0, foot_c, 0]) hull() {
    cylinder(d = foot_d, h = foot_h - foot_r);
    translate([0, 0, foot_h - foot_r]) rotate_extrude() translate([foot_d / 2 - foot_r, 0]) circle(foot_r);
}
module pad_block() pod_place(elev, pod_c) translate([-pad[0] / 2, pad_y0, pod_back - pad[2]]) cube([pad[0], pad[1], pad[2]]);
module neck() hull() {
    translate([0, neck_y, foot_h - 2]) scale([neck_w / neck_dd, 1, 1]) cylinder(d = neck_dd, h = 2);
    pad_block();
}
// Concave fillet where the neck meets the foot top. v3.3 broke off cleanly at that layer: a sharp 90° corner on
// a single layer interface (FDM's weakest plane). The fillet spreads the bending stress over ~fillet_r / layer
// height layers and roughly doubles the bonded area at the root. Built as hulls between offset slices of the neck
// (quarter-circle profile); the neck is a hull, so every slice is convex. Each slice is smaller than the one
// below it, so the fillet never overhangs.
fillet_r = 6;
fillet_n = 8;
function fillet_off(h) = fillet_r - sqrt(max(0, fillet_r * fillet_r - (fillet_r - h) * (fillet_r - h)));
module neck_slice(h) translate([0, 0, foot_h + h - 0.01]) linear_extrude(0.01)
    offset(r = fillet_off(h) + 0.001) projection(cut = true) translate([0, 0, -(foot_h + h + 0.01)]) neck();
module neck_fillet() for (i = [0 : fillet_n - 1]) hull() {
    neck_slice(fillet_r * i / fillet_n);
    neck_slice(fillet_r * (i + 1) / fillet_n);
}
module neck_channel() hull() {
    translate([0, neck_y, cav_z0]) cylinder(d = chan_d, h = 1);
    pod_place(elev, pod_c) translate([chan_top[0], chan_top[1], pod_back - 3]) cylinder(d = chan_d, h = 4);
}
module cable_run() translate([-run[0] / 2, ch_y1 - 1, cav_z0 - 0.01]) cube([run[0], neck_y - ch_y1 + 1, run[1]]);
module chamber_void() translate([-chamber[0] / 2, ch_y0, -1]) cube([chamber[0], ch_y1 - ch_y0, pocket_h + 1]);

// everything that must NOT become ballast space (walls of 2 mm around voids, solid neck root, screw bosses)
module keepout() {
    translate([-chamber[0] / 2 - 2, ch_y0 - 2, 0]) cube([chamber[0] + 4, ch_y1 - ch_y0 + 4, 20]);
    translate([-run[0] / 2 - 2, ch_y1, 0]) cube([run[0] + 4, neck_y - ch_y1 + chan_d, 20]);
    translate([0, neck_y, 0]) scale([neck_w / neck_dd, 1, 1]) cylinder(d = neck_dd + 6, h = 20);
    for (a = bosses) translate([0, foot_c, 0]) rotate([0, 0, a]) translate([boss_r, 0, 0]) cylinder(d = 9, h = 20);
    // USB slot + tunnel with 2 mm walls (no ballast there)
    translate([-usb_tun[0] / 2 - 2, usb_y0 - 2, 0]) cube([usb_tun[0] + 4, 100, 20]);
}
module ballast_cavity() difference() {
    intersection() {
        translate([0, foot_c, cav_z0 - 0.01]) cylinder(d = foot_d - 2 * foot_wall, h = cav_z1 - cav_z0 + 0.01);
        for (y = [foot_c - foot_d / 2 : slot_w + rib : foot_c + foot_d / 2]) translate([-foot_d / 2, y, 0]) cube([foot_d, slot_w, 30]);
    }
    keepout();
}

module foot() {
    difference() {
        union() { foot_body(); neck(); neck_fillet(); }
        // the bottom plate is a full-diameter disc UNDER the foot: cut the foot flat at plate_tb so the ribs, bosses
        // and neck root all start on the bed (v2 had a plate recess, which left everything inside the rim floating)
        translate([-foot_d, -foot_d, -1]) cube([2 * foot_d, 2 * foot_d, plate_tb + 1]);
        ballast_cavity();
        neck_channel();
        cable_run();
        // sensor chamber (open to the plate's intake slots), board recess in its ceiling, front slots
        chamber_void();
        translate([-sat_w / 2 - 0.15, board_y0 - 0.15, pocket_h - 0.01]) cube([sat_w + 0.3, sat_len + 0.3, sat_t + 0.05]);
        for (x = [-4.5 : 3 : 4.5]) translate([x - 0.9, foot_c - foot_d / 2 - 1, plate_tb + 0.6]) cube([1.8, sens_y - foot_c + foot_d / 2 + 1, 5]);
        // plate screws
        for (a = bosses) translate([0, foot_c, 0]) rotate([0, 0, a]) translate([boss_r, 0, -1]) cylinder(d = screw_hole, h = cav_z1);
        // pad screws (M3 self-tapping, from inside the cap)
        for (p = pad_screws) pod_place(elev, pod_c) translate([p[0], p[1], pod_back - pad[2] + 1]) cylinder(d = screw_hole, h = pad[2]);
        // clearance for a straight USB-C plug overmold (up to 13 x 8 mm, 15 mm out of the cap) at the port position:
        // with usb_angle 30 it would graze the pad's top corner
        pod_place(elev, pod_c) translate([usb_pos[0], usb_pos[1], pod_back - 15]) rotate([0, 0, -usb_angle])
            translate([-7.5, -5, 0]) cube([15, 10, 15 + 0.01]);
        // USB cable: groove down the back of the neck, straight down through a slot in the foot top, then a
        // tunnel along the bottom (closed by the bottom plate) to an opening in the back edge. The foot top
        // stays closed apart from the slot.
        translate([-usb_w / 2, usb_y0, foot_h]) cube([usb_w, 40, 100]);
        // slot: only as wide as the groove where it cuts into the neck (y < neck back), full width behind it, and
        // no higher than the foot top (v3.2 cut 2.4 mm into the neck, leaving its back hanging over the slot =
        // the slicer's "floating cantilever")
        translate([-usb_w / 2, usb_y0, plate_tb]) cube([usb_w, usb_slot[1], foot_h - plate_tb + 0.01]);
        // (the wide part also cuts the neck fillet behind the neck, straight up, so nothing overhangs the slot)
        translate([-usb_slot[0] / 2, neck_y + neck_dd / 2, plate_tb]) cube([usb_slot[0], usb_y0 + usb_slot[1] - neck_y - neck_dd / 2, foot_h - plate_tb + fillet_r + 0.1]);
        translate([-usb_tun[0] / 2, usb_y0, -1]) cube([usb_tun[0], 100, plate_tb + usb_tun[1] + 1]);
    }
}

module bottom_plate() {
    difference() {
        translate([0, foot_c, 0]) cylinder(d = foot_d, h = plate_tb);
        for (a = bosses) translate([0, foot_c, 0]) rotate([0, 0, a]) translate([boss_r, 0, -1]) {
            cylinder(d = 3.4, h = plate_tb + 2);
            cylinder(d1 = 6.6, d2 = 3.2, h = 1 + 1.7);
        }
        for (a = feet_a) translate([0, foot_c, 0]) rotate([0, 0, a]) translate([feet_r, 0, -1]) cylinder(d = 12.5, h = 1 + 1);
        // intake slots under the sensor chamber
        for (x = intake_x) translate([x - 0.8, intake_y[0], -1]) cube([1.6, intake_y[1] - intake_y[0], plate_tb + 2]);
        translate([0, foot_c - 20, -0.5]) linear_extrude(1) mirror([1, 0, 0]) text("OpenQontrol", size = 6, halign = "center", font = "Liberation Sans:style=Bold");
    }
}

module cap_for_pedestal() pod_cap() {
    translate([chan_top[0], chan_top[1], pod_back - 1]) cylinder(d = chan_d, h = cap_t + 4);
    for (p = pad_screws) translate([p[0], p[1], pod_back - 1]) {
        cylinder(d = 3.4, h = cap_t + 4);
        translate([0, 0, 1 + 1.2]) cylinder(d = 6.4, h = cap_t + 4);   // head inside the pod
    }
}

module ghost_ballast() color([0.45, 0.45, 0.48]) intersection() { ballast_cavity(); translate([-100, -100, 0]) cube([200, 200, cav_z1 - 1.5]); }

module assembly(explode = 0) {
    color([0.93, 0.92, 0.88]) foot();
    color([0.8, 0.8, 0.78]) translate([0, 0, -explode * 0.6]) bottom_plate();
    if (ghosts) translate([0, 0, -explode * 0.3]) ghost_ballast();
    pod_place(elev, pod_c) {
        translate([0, 0, explode]) {
            color([0.93, 0.92, 0.88]) pod_front();
            if (ghosts) translate([0, 0, explode * 0.6]) ghost_matouch();
        }
        color([0.8, 0.8, 0.78]) cap_for_pedestal();
        if (ghosts) ghost_usb_socket();
    }
    if (ghosts) translate([sat_w / 2, board_y0, pocket_h - explode * 0.8]) rotate([0, 0, 90]) ghost_satellite();
}

if (part == "foot") color([0.93, 0.92, 0.88]) translate([0, 0, -plate_tb]) foot();   // on the bed
else if (part == "bottom") color([0.8, 0.8, 0.78]) bottom_plate();
else if (part == "ballast") ballast_cavity();
else if (part == "front") rotate([180, 0, 0]) pod_front();
else if (part == "cap") translate([0, 0, -pod_back]) cap_for_pedestal();
else if (part == "exploded") assembly(45);
else if (part == "section") intersection() { assembly(); translate([0, -100, -10]) cube([100, 200, 200]); }
else if (part == "none") { }   // for files that include this one
else assembly();

// tipping estimate (mm, g): push F along the display axis at the knob; tips over the rear edge of the foot
knob   = pod_world([0, 0, ring_gap + 11.3], elev, pod_c);
rear   = foot_c + foot_d / 2;
arm    = (rear - knob[1]) * sin(elev) - knob[2] * cos(elev);   // < 0: tipping lever of the push
echo(str("pedestal v2: foot Ø", foot_d, ", display centre ", pod_c[1], " mm, top ", pod_world([0, pod_d / 2, 0], elev, pod_c)[2],
         " mm; pod ", pod_world([0, -pod_d / 2, -taper_from], elev, pod_c)[2] - foot_h, " mm above the foot; knob push lever ", -arm,
         " mm"));
