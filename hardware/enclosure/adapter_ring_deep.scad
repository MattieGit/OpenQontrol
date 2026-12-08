// Deep-set wall box variant of adapter_ring.scad: for a flush box that sits deeper than the wall face, so the
// standard back ring lands on the box's screw bosses. Everything the MaTouch touches is unchanged (plate, front,
// bore, grip, stop tabs at the same depth); only behind the stop tabs the adapter is 10 mm longer: the boss slots
// run 10 mm deeper, and the part behind the tabs tapers to a Ø50 back ring that slides into the box easily.
// Measure first: if the bosses stop < 19 mm behind your wall face, use the standard adapter_ring.stl.
// Export like the standard part: openscad --backend=manifold -o adapter_ring_deep.stl adapter_ring_deep.scad
include <adapter_ring.scad>

deep_box_extra = 10;
tail_d         = 50;
