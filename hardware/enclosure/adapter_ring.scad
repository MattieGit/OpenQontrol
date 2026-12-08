// Wall adapter for the MaTouch ESP32-S3 Rotary 2.1" on a 60 mm flush box,
// with a vented ledge for the SHT45 satellite board below the display.
// Export with OpenSCAD >= 2025 snapshot, --backend=manifold (2021.01 STLs trip Bambu Studio).
// Parametric; all dimensions in mm. Print wall side down (collar on the bed)
// with supports under the plate, so the room face is clean. PETG, 0.2 mm.
//
// Side view (wall on the left; MaTouch per the Makerfabs drawing, wiki 2023-10-26):
//
//        wall box (collar)            | plate | gap |  Ø79 front (screen + ring)
//  stop]grip]===[clearance bore........|=======|     |===========
//   fixed back |  Ø50 moving neck  ---------------->|<- turns + pushes 2 mm toward the wall
//                                     |====ledge====]  satellite flat inside, under the front ring
//                                      vents underneath  (front face 14 mm off the wall, screen at 17.3)
//
// The whole Ø50 body sinks into the box, so only the front ring stands proud of the plate,
// ring_gap in front of it. The fixed back rests on the stop tabs at the end of the collar, so
// pressing the screen cannot shove the device into the wall. Only the last grip_len mm of the
// fixed back are centred by a close (rib-free) bore; everything in front of that is a clearance
// bore, so the moving neck turns and presses freely.
//
// Sensor ledge: a slim shelf just under the ring. The 10 x 18 mm satellite lies flat
// (parallel to the floor), parts facing down over vent slots in the underside; room air rises
// past the SHT45 and leaves through a slot in the front face. It slides in from the wall side
// (open back) before the adapter is screwed on: its front edge goes into a groove in the front
// wall, its far end rests on a rail, the connector end hangs free with room for the plug.
// The Adafruit SHT45 breakout (25.4 x 17.8) does NOT fit: it needs a ~20 mm deep ledge.
//   matouch_front_d : Ø of the front ring (79 ±0.3 per drawing)
//   matouch_back_d  : Ø of the housing behind the ring, fixed and moving part (50 ±0.3 per drawing)
//   matouch_neck_len: housing length behind the front ring (26 ±0.5 per drawing)
//   back_insert     : length of the fixed back, up to the moving part (13 measured 2026-10-30)
//   knob_gap        : radial: the plate stays this much inside the front ring outline

/* [MaTouch] */
matouch_front_d = 79;    // Makerfabs drawing (2023-10-26), ±0.3
matouch_back_d  = 50;    // Makerfabs drawing, ±0.3 (must be < box_d)
matouch_neck_len = 26;   // Makerfabs drawing, ±0.5: back of the front ring to the back of the housing
back_insert     = 13;    // measured 2026-10-30
switch_travel   = 2;     // Makerfabs drawing: the front moves 2 mm toward the wall when pressed
ring_gap        = switch_travel + 1;   // plate face to the back of the front ring, at rest
knob_gap        = 1.0;

/* [Wall box] */
box_d          = 60;     // Dutch flush box, inner diameter
screw_spacing  = 60;     // box screw lugs, centre to centre (horizontal)
screw_d        = 3.6;    // slot width for the box screws
screw_head_d   = 7;
screw_slot_len = 6;      // vertical slots: small height adjustment
lug_count      = 4;      // plastic bosses around the box's screw inserts stick out of the box wall
lug_angle      = 0;      // first boss at 3 o'clock; the others every 360/lug_count (12, 9, 6 o'clock)
lug_slot_w     = 10;     // slot width through the collar (2026-12-02: the bosses hit the collar)
lug_reach      = 4.5;    // how far a boss sticks out of the box wall; > (box_d - matouch_back_d) / 2 hits the MaTouch itself
lug_depth      = 19;     // how deep the bosses run from the wall face; the slots stop here and a closed ring
                         // ties the collar fingers together below it (v2.3, 2026-12-02: the open fingers splayed
                         // and the display sat loose). Set >= collar depth + stop_t for slots open at the end (no ring).
deep_box_extra = 0;      // box set deeper than the wall face (not flush): the back ring and the slot ends move this much
                         // deeper, the stop tabs stay where they are (adapter_ring_deep.scad: 10). 0 = standard flush box
tail_d         = 50;     // deep variant only: the part behind the stop tabs tapers from the collar Ø to this Ø at the
                         // back ring, so it slides into the box more easily

/* [Plate] */
plate_t        = 3;      // part of back_insert: the housing passes through the plate
fit_clearance  = 0.2;    // radial clearance around the back housing in the grip zone (crush ribs made it too tight, 2026-11-02;
                         // 0.3 until v2.3: the back could turn freely, one layer of washi tape (~0.1 mm) made it tight)
free_clearance = 1.0;    // radial clearance around the turning/pressing part (plate hole + front of the collar)
grip_len       = 11;     // only this last part of the fixed back is held (6 until v2.3). The close bore ends lead_in
                         // below grip_top; the moving part comes down to back_insert - switch_travel = 11 when pressed
lead_in        = 1.0;    // chamfer from the clearance bore into the grip zone
collar_t       = 3.0;    // collar wall inside the box: Ø58 in the 60 mm box (1.6 until v2.1, 2.0 in v2.2)
stop_count     = 4;      // stop tabs at the inner end of the collar: the fixed back rests on them
stop_w         = 14;     // 5 until v2.1, 8 in v2.2
stop_r         = 2;      // how far a tab reaches inward over the back edge
stop_t         = 3.5;    // 1.2 until v2.1, 2.4 in v2.2: the tabs bent when the display was pressed in; stiffness ~ t^3
stop_angle     = 45;     // tabs between the cardinal points: the USB-C plug fits a gap in all four display rotations

/* [Sensor ledge] */
sat_w          = 18;     // satellite board along the ledge (connector end at +x)
sat_d          = 10;     // satellite board depth (toward the room)
sat_t          = 1.6;
sat_parts      = 2.9;    // tallest part under the board: side-entry JST-SH (SM04B-SRSS-TB)
plug_len       = 7;      // plug + cable bend past the connector end of the board
ledge_w        = 30;     // visible width
ledge_depth    = 14;     // from the wall; keep < plate_t + ring_gap + 11.3 (screen face)
ledge_gap      = 1;      // radial gap between the ring outline and the top of the ledge
ledge_wall     = 1.2;
front_wall     = 2.0;    // thicker: holds the board-edge groove
ledge_r        = 3;      // rounded ledge corners (front view)
sat_fit        = 0.4;    // clearance around the board
under_air      = 0.4;    // air between the parts and the floor
groove_in      = 1.0;    // how far the board's front edge sits in the front-wall groove
rail_w         = 1.5;    // rail under the far (non-connector) end of the board
vent_w         = 1.6;
vent_pitch     = 3.2;
front_slot_w   = 20;
front_slot_h   = 1.4;
cable_groove_w = 5.5;    // JST-SH cable from the plug end to the collar (wall side), then down the outside of the collar
cable_groove_d = 2.2;    // 2026-12-02: 4 x 1.6 pinched the cable between the box rim and the plate; 0.8 mm skin left
collar_chan_d  = 1.6;    // channel in the outside of the collar for the same cable (0.8 until v2.2; the thicker
                         // collar leaves only 1 mm to the box wall, so the channel is deeper)
web_w          = 20;     // web between the plate and the ledge (behind the ring)
web_fillet     = 3;

/* [Export] */
export_outline = false;          // true: 2D outline only (front_view.py reads it as SVG)

$fn = 128;

plate_d = matouch_front_d - 2 * knob_gap;   // hidden behind the front ring
hole_d  = matouch_back_d + 2 * fit_clearance;    // grip zone
free_d  = matouch_back_d + 2 * free_clearance;   // plate hole + front of the collar
collar_d = free_d + 2 * collar_t;
collar_depth = matouch_neck_len - ring_gap - plate_t;   // the back of the housing ends flush with the collar
grip_top = -collar_depth + grip_len;                     // z where the grip zone starts (wall face = 0)
neck_pressed = -collar_depth + back_insert - switch_travel;   // lowest point of the moving part
collar_fits = collar_d <= (box_d - 1);
back_depth = collar_depth + stop_t + deep_box_extra;    // wall face to the far end of the adapter
lug_depth_eff = lug_depth + deep_box_extra;             // where the boss slots stop
ring_h = back_depth - lug_depth_eff;                    // height of the closed back ring below the slots
ledge_top = -(matouch_front_d / 2 + ledge_gap);                // y of the ledge top (y up, centre = 0)
ledge_h   = 2 * ledge_wall + under_air + sat_parts + sat_t + sat_fit;
ledge_bot = ledge_top - ledge_h;
floor_top = ledge_bot + ledge_wall;
board_y   = floor_top + under_air + sat_parts;                   // underside of the board
sat_x0    = -(sat_w + plug_len) / 2;                             // board + plug centred in the ledge
pocket_x0 = sat_x0 - sat_fit;
pocket_x1 = sat_x0 + sat_w + plug_len;
pocket_z  = ledge_depth - front_wall;                            // inner front face
cable_x   = sat_x0 + sat_w + plug_len / 2;

module ledge_2d() {
    translate([0, (ledge_top + ledge_bot) / 2])
        offset(r = ledge_r) square([ledge_w - 2 * ledge_r, ledge_h - 2 * ledge_r], center = true);
}

// plate + web + ledge footprint; the inner corners are filleted (offset in, offset out)
module outline_2d() {
    offset(r = -web_fillet) offset(delta = web_fillet)
        union() {
            circle(d = plate_d);
            translate([-web_w / 2, ledge_top - 1]) square([web_w, plate_d / 2 + ledge_top + 7]);
            ledge_2d();
        }
}

module screw_slots() {
    for (s = [-1, 1])
        translate([s * screw_spacing / 2, 0, -1]) {
            hull() for (a = [-1, 1])
                translate([0, a * screw_slot_len / 2, 0]) cylinder(d = screw_d, h = plate_t + 2);
            // counterbore on the room side for the screw heads
            translate([0, 0, plate_t - 1.2 + 1])
                hull() for (a = [-1, 1]) translate([0, a * screw_slot_len / 2, 0])
                    cylinder(d = screw_head_d, h = 2);
        }
}

// full-length slots through the collar for the box's screw-insert bosses, open at the wall end
module lug_slots() {
    for (i = [0 : lug_count - 1])
        rotate([0, 0, lug_angle + i * 360 / lug_count])
            translate([0, -lug_slot_w / 2, -min(lug_depth_eff, back_depth + 1)])
                cube([collar_d / 2 + 1, lug_slot_w, min(lug_depth_eff, back_depth + 1)]);
}

// round notches for the box screws below the boss slots: a screw that pokes out of its boss
// must not hit the closed ring (the Ø58 collar reaches 0.8 mm past the screw line)
module screw_clearance() {
    for (s = [-1, 1])
        translate([s * screw_spacing / 2, 0, -back_depth - 1])
            cylinder(d = screw_d + 1, h = back_depth + 1);
}

module bore() {
    // clearance bore for the moving part, through the plate down to the grip zone
    translate([0, 0, grip_top]) cylinder(d = free_d, h = plate_t - grip_top + 1);
    // lead-in chamfer, then the close-fitting grip zone
    translate([0, 0, grip_top - lead_in]) cylinder(d1 = hole_d, d2 = free_d, h = lead_in + 0.01);
    translate([0, 0, -collar_depth - 1]) cylinder(d = hole_d, h = grip_len + 1.01);
}

module sensor_pocket() {
    // open towards the wall: the board slides in flat from behind
    translate([pocket_x0, floor_top, -1]) cube([pocket_x1 - pocket_x0, ledge_top - ledge_wall - floor_top, pocket_z + 1]);
    // groove in the front wall for the board's front edge
    translate([pocket_x0, board_y - 0.2, pocket_z - 1]) cube([sat_w + 2 * sat_fit, sat_t + 0.4, 1 + groove_in + 0.2]);
    // floor vents under the board (not under the rail), running front to back
    for (x = [sat_x0 + rail_w + 2 : vent_pitch : sat_x0 + sat_w - 1.5])
        translate([x - vent_w / 2, ledge_bot - 1, 2]) cube([vent_w, ledge_wall + 2, pocket_z - 3]);
    // front slot at the height of the air space under the board
    translate([-front_slot_w / 2, floor_top + (board_y - floor_top) / 2 - front_slot_h / 2, pocket_z - 1])
        cube([front_slot_w, front_slot_h, front_wall + 2]);
    // cable groove on the wall side, open towards the wall: plug end -> collar. It stops at the
    // collar, so nothing has to be threaded: the cable drops into the box through the gap
    // between the collar and the box wall ((box_d - collar_d) / 2, ~2.4 mm)
    translate([cable_x - cable_groove_w / 2, floor_top, -1])
        cube([cable_groove_w, -floor_top - collar_out_y + collar_chan_d, cable_groove_d + 1]);
}

// the cable continues down the outside of the collar in a shallow channel, so it is not pinched
// against the box rim; a 45° ramp joins the plate groove and the channel
collar_out_y = sqrt(pow(collar_d / 2, 2) - pow(cable_x, 2));   // |y| of the collar's outside at the cable
module collar_channel() {
    x0 = cable_x - cable_groove_w / 2;
    translate([x0, -collar_out_y - 2, -back_depth - 1])
        cube([cable_groove_w, 2 + collar_chan_d, back_depth + 1]);
    hull() {
        translate([x0, -collar_out_y - cable_groove_d, -0.01]) cube([cable_groove_w, cable_groove_d + collar_chan_d, cable_groove_d]);
        translate([x0, -collar_out_y - 0.01, -cable_groove_d]) cube([cable_groove_w, collar_chan_d + 0.01, cable_groove_d]);
    }
}

module board_rail() {
    translate([pocket_x0 - 0.5, floor_top - 0.5, 0]) cube([rail_w + sat_fit + 0.5, board_y - floor_top + 0.5, pocket_z + 0.5]);
}

module adapter() {
    difference() {
        union() {
            linear_extrude(plate_t) outline_2d();
            // sensor ledge under the ring, cut from the same outline so the corners match the plate
            linear_extrude(ledge_depth) intersection() {
                outline_2d();
                translate([-ledge_w, ledge_bot - 1]) square([2 * ledge_w, ledge_h + 1]);
            }
            // collar into the box (wall side = negative z), with stop tabs at its end
            if (collar_fits && collar_depth > 0) {
                translate([0, 0, -collar_depth]) cylinder(d = collar_d, h = collar_depth);
                // closed ring at the level of the stop tabs, outside the housing footprint (deep variant: the
                // boss slots run through it, so it is just the collar carrying the tabs)
                if (lug_depth_eff < back_depth)
                    translate([0, 0, -collar_depth - stop_t])
                        difference() {
                            cylinder(d = collar_d, h = stop_t);
                            translate([0, 0, -1]) cylinder(d = hole_d, h = stop_t + 2);
                        }
                // deep variant: a tapered tail behind the stop tabs (nothing of the MaTouch is there), ending in a
                // smaller closed ring below the slots; the inside narrows with it (still clear for the cables)
                if (deep_box_extra > 0) {
                    cone_h = deep_box_extra - ring_h;   // from the back of the tabs to the top of the ring
                    translate([0, 0, -back_depth])
                        difference() {
                            union() {
                                cylinder(d = tail_d, h = ring_h);
                                translate([0, 0, ring_h]) cylinder(d1 = tail_d, d2 = collar_d, h = cone_h);
                            }
                            translate([0, 0, -1]) cylinder(d = tail_d - 2 * collar_t, h = ring_h + 1.01);
                            translate([0, 0, ring_h]) cylinder(d1 = tail_d - 2 * collar_t, d2 = hole_d, h = cone_h + 0.01);
                        }
                }
                for (i = [0 : stop_count - 1])
                    rotate([0, 0, stop_angle + i * 360 / stop_count])
                        translate([hole_d / 2 - stop_r, -stop_w / 2, -collar_depth - stop_t])
                            cube([collar_d / 2 - hole_d / 2 + stop_r, stop_w, stop_t]);
            }
        }
        bore();
        lug_slots();
        screw_clearance();
        collar_channel();
        screw_slots();
        sensor_pocket();
    }
    board_rail();
}

if (grip_top - lead_in < neck_pressed - back_insert + switch_travel)
    echo("WARNING: grip_len longer than the fixed back");
// the close bore ends at grip_top - lead_in (the chamfer above it widens to free_d)
if (grip_top - lead_in + 0.5 > neck_pressed) echo("WARNING: grip zone reaches the moving part");
if (!collar_fits) echo("WARNING: collar skipped: housing + collar wall does not fit the box, so no depth stop");
if (screw_spacing / 2 - (screw_d + 1) / 2 - hole_d / 2 < 2) echo("WARNING: the screw notches leave < 2 mm of the back ring");
if (screw_spacing / 2 - screw_head_d / 2 < free_d / 2)
    echo("WARNING: box screw heads overlap the housing hole: use countersunk screws below the housing, or a smaller matouch_back_d");
if (lug_reach > (box_d - matouch_back_d) / 2) echo("WARNING: the box's screw bosses reach the MaTouch housing itself; slots do not help");
if (abs(atan2(cable_x, collar_out_y)) - asin((cable_groove_w / 2) / (collar_d / 2)) < asin((lug_slot_w / 2) / (collar_d / 2)) + 2)
    echo("WARNING: the collar cable channel runs into the 6 o'clock lug slot");
if (collar_out_y - collar_chan_d - sqrt(pow(free_d / 2, 2) - pow(cable_x, 2)) < 0.6) echo("WARNING: collar cable channel leaves < 0.6 mm wall");
if (plate_t - cable_groove_d < 0.6) echo("WARNING: plate cable groove leaves < 0.6 mm skin");
if (lug_slot_w / 2 > collar_d / 2 * sin(stop_angle) - stop_w / 2) echo("WARNING: lug slots cut into the stop tabs");
if (lug_depth_eff < back_depth && ring_h < 3) echo("WARNING: back ring lower than 3 mm");
if (deep_box_extra > 0 && deep_box_extra - ring_h < 1) echo("WARNING: deep variant: no room for the taper (ring_h too high)");
if (deep_box_extra > 0 && tail_d > collar_d) echo("WARNING: tail_d larger than the collar");
if ((box_d - collar_d) / 2 < 0.8) echo("WARNING: less than 0.8 mm between the collar and the box wall");
if (ledge_depth > plate_t + ring_gap + 11.3) echo("WARNING: the ledge sticks out past the screen");
if (pocket_z + groove_in - sat_d < 0) echo("WARNING: satellite deeper than the ledge pocket");
if (groove_in + 0.2 > front_wall - 0.6) echo("WARNING: board groove leaves less than 0.6 mm front skin");
if (pocket_x1 > ledge_w / 2 - ledge_wall || pocket_x0 < -ledge_w / 2 + ledge_wall)
    echo("WARNING: satellite + plug wider than the ledge");
echo(str("plate Ø ", plate_d, " mm, bore Ø ", free_d, " / grip Ø ", hole_d, " mm; ledge ", ledge_w, " x ", ledge_h,
         " mm, ", ledge_gap + ledge_h, " mm below the ring, ", ledge_depth, " mm off the wall; ",
         pocket_z + groove_in - sat_d, " mm free behind the board"));
echo(str("back ring ", lug_depth_eff < back_depth ? ring_h : 0, " mm high below the boss slots (", lug_depth_eff,
         " mm deep), adapter ", back_depth, " mm into the box",
         deep_box_extra > 0 ? str(", tapering to Ø", tail_d, " behind the stop tabs") : "", "; collar Ø", collar_d, " in the Ø", box_d, " box"));
echo(str("housing back ", collar_depth, " mm into the box on the stop tabs (collar ", collar_depth + stop_t,
         " mm deep), held over the last ", grip_len, " mm; front ring ", ring_gap, " mm in front of the plate (", ring_gap - switch_travel,
         " mm when pressed), ", plate_t + ring_gap + 11.3, " mm from the wall to the screen"));

if (export_outline) outline_2d(); else adapter();
