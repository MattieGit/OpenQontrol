// Desk stand, concept A "pedestal" (Nest-style), v4 (2026-12-14): built to stay put when the knob is pressed.
// v4: the power cable runs INSIDE the stand: a 15 cm flat USB-C extension (90° male in the MaTouch, female socket
// clamped in a pocket at the back edge of the foot) goes through the cap and down a channel in the neck, together
// with the satellite cable. No cable opening in the cap, no groove behind the neck; plug any USB-C cable into the
// socket at the back of the foot. Reprint foot + cap (the front and the bottom plate are unchanged).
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
//            6 walls, top surface monotonic line 0.38 mm at 60 mm/s (concentric looked uneven), no ironing (the top is a slope): Bambu Studio presets (X2D, PETG) in bambu_presets/.
//   bottom : bottom plate, full Ø120 disc under the foot, printed flat; 4x M3x8 countersunk into inserts in the foot; intake
//            slots under the sensor
//   front  : pod front, printed face down     cap: pod back, printed flat
// Assembly: (1) foot upside down: fill the ballast channels with steel shot (4.5 mm BBs; 71 cm3, ~330 g), level it off,
//   screw the bottom plate on. (2) satellite cable (PicoBlade 4p <-> JST-SH 4p, 1:1) in through the sensor
//   chamber and up the neck; satellite pressed into the chamber ceiling (parts down, socket towards the neck), cable
//   pressed into the run along the bottom, before the plate goes on.
//   USB extension, also BEFORE the plate goes on: from inside the cap, push its female end through the cap's
//   cable slot and down the neck channel (the satellite cable shares it), out at the open bottom of the foot; lay
//   the ribbon flat in the tunnel and press the female socket into the pocket at the back edge, opening outwards
//   (a drop of hot glue keeps it from moving when a cable is pulled out). The bottom plate then clamps it.
//   Heat-set inserts first (M3, Ø4.6 x 5.7 mm, e.g. ruthex RX-M3x5.7; soldering iron ~230 °C for PETG, press
//   straight and flush): 4 in the foot's plate bosses, 2 in the neck pad, 3 in the pod front's cap bosses.
//   All screws M3x8 (inserts = false in matouch_pod.scad gives the old self-tapping holes).
//   (3) cap onto the neck pad: 2x M3x8 pan or socket head from inside the cap (1.2 mm floor under the head;
//   the 7.2 mm hole in the pad takes the tip).
//   (5) satellite cable and the extension's angled plug into the MaTouch: USB-C port at 4 o'clock seen from the
//   front, the plug's ribbon pointing at the centre of the back (the spare ribbon folds behind the MaTouch); pod
//   front onto the cap: 3x M3x8 countersunk from the back. (6) MaTouch in, port at 4 o'clock (firmware
//   display_rotation "0").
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
pad      = [33, 30, 8];   // x, y (along the cap), thickness behind the cap (v4: wider, screws moved out for the channel + inserts)
pad_y0   = -22;
pad_screws = [[-11.5, -14], [11.5, -14]];   // v4: the cable channel passes between them (≥ 2 mm walls round the inserts)
chan     = [14, 9];       // cable channel up the neck (x, y): the extension's female end (11 x 5.5) and the
                          // satellite's PicoBlade/JST-SH plugs pass through
chan_top = [0, -4];       // where it comes out in the cap (pod frame), just inside the angled plug's ribbon end
sock     = [11.4, 6.7, 24.5];   // pocket for the extension's female end (w, h, length; floor = bottom plate);
                                // h 6.7 = the 5.5 mm socket + 1.2 (v4.1: +1 mm at the top, the real socket was tight)
sock_out = [14, 10];      // recess around the socket opening in the back edge (room for a cable's plug overmold);
                          // v4.1: +1 mm at the top only (its bottom stays where it was, it is centred on the pocket)
rib_tun  = [10, 3.5];     // ribbon tunnel from the neck to the pocket (w, h); narrower than the socket = push stop
sock_y1  = foot_c + foot_d / 2 - 0.6;  // socket face, just inside the back edge (x = 0)
sock_y0  = sock_y1 - sock[2];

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
module chan_slot(h, grow = 0) linear_extrude(h) offset(r = 2 + grow) square([chan[0] - 4, chan[1] - 4], center = true);
module neck_channel() hull() {
    translate([0, neck_y, cav_z0]) chan_slot(1);
    pod_place(elev, pod_c) translate([chan_top[0], chan_top[1], pod_back - 3]) chan_slot(4);
}
// USB extension in the base: ribbon tunnel from the neck channel to the socket pocket, pocket, opening recess
module usb_base() {
    translate([-rib_tun[0] / 2, neck_y, cav_z0 - 0.01]) cube([rib_tun[0], sock_y0 - neck_y + 0.01, rib_tun[1]]);
    translate([-sock[0] / 2, sock_y0, cav_z0 - 0.01]) cube([sock[0], sock[2] + 5, sock[1]]);
    translate([-sock_out[0] / 2, sock_y1, cav_z0 + sock[1] / 2 - sock_out[1] / 2]) cube([sock_out[0], 10, sock_out[1]]);
}
module cable_run() translate([-run[0] / 2, ch_y1 - 1, cav_z0 - 0.01]) cube([run[0], neck_y - ch_y1 + 1, run[1]]);
module chamber_void() translate([-chamber[0] / 2, ch_y0, -1]) cube([chamber[0], ch_y1 - ch_y0, pocket_h + 1]);

// everything that must NOT become ballast space (walls of 2 mm around voids, solid neck root, screw bosses)
module keepout() {
    translate([-chamber[0] / 2 - 2, ch_y0 - 2, 0]) cube([chamber[0] + 4, ch_y1 - ch_y0 + 4, 20]);
    translate([-run[0] / 2 - 2, ch_y1, 0]) cube([run[0] + 4, neck_y - ch_y1 + chan[1], 20]);
    translate([0, neck_y, 0]) scale([neck_w / neck_dd, 1, 1]) cylinder(d = neck_dd + 6, h = 20);
    for (a = bosses) translate([0, foot_c, 0]) rotate([0, 0, a]) translate([boss_r, 0, 0]) cylinder(d = 9, h = 20);
    // USB ribbon tunnel + socket pocket with 2 mm walls (no ballast there)
    translate([-sock_out[0] / 2 - 2, neck_y, 0]) cube([sock_out[0] + 4, 100, 20]);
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
        for (a = bosses) translate([0, foot_c, 0]) rotate([0, 0, a]) translate([boss_r, 0, plate_tb]) m3_hole(9);
        // pad screws (M3 self-tapping, from inside the cap)
        // (into the pad from the cap face: the hole points away from the cap, -z in the pod frame)
        for (p = pad_screws) pod_place(elev, pod_c) translate([p[0], p[1], pod_back]) mirror([0, 0, 1]) m3_hole(7.2);
        usb_base();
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
    translate([chan_top[0], chan_top[1], pod_back - 1]) chan_slot(cap_t + 4, 0.2);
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
echo(str("pedestal v4: foot Ø", foot_d, ", display centre ", pod_c[1], " mm, top ", pod_world([0, pod_d / 2, 0], elev, pod_c)[2],
         " mm; pod ", pod_world([0, -pod_d / 2, -taper_from], elev, pod_c)[2] - foot_h, " mm above the foot; knob push lever ", -arm,
         " mm"));
