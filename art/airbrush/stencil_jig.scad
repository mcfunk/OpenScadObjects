// Stencil jig for the Crayola Marker Airbrush
// Half-letter paper tray + drop-in clamp frame + custom stencil blank
//
// How it works:
//   1. Lay a half-letter sheet (5.5 x 8.5 in) in the tray. The walls square it up.
//   2. Set the stencil on the paper.
//   3. Drop the frame in. The walls locate the frame, and the shallow pocket
//      on the frame's underside locates the stencil and presses it flat.
//   4. Spray through the window. Lift the frame out by the finger notches.
//
// Print: tray and frame flat side down, 0.2 mm layers, 3-4 walls.
//        Custom stencils on the smooth plate so the paper side is flat.
// All dimensions in mm.

/* [Part to render] */
part = "all"; // [all, tray, frame, stencil]

/* [Stencil - MEASURE WITH CALIPERS] */
stencil_w = 126.5;   // short side ("just under 5 in")
stencil_l = 177.0;   // long side ("just under 7 in")
stencil_t = 1.0;     // thickness
stencil_clear = 0.4; // clearance around stencil in frame pocket

/* [Paper] */
paper_w = 139.7;     // 5.5 in
paper_l = 215.9;     // 8.5 in
paper_clear = 1.0;   // total slop so paper drops in easily

/* [Tray] */
base_t = 2.0;
wall_t = 4.0;
wall_h = 5.0;        // above the floor
notch_r = 12;        // finger notches in the long walls

/* [Frame] */
frame_t = 3.5;
frame_clear = 0.3;   // gap between frame and tray walls, per side
lip = 5;             // how far the frame overlaps the stencil edge
window_chamfer = 2.5;// widens the window toward the top so it doesn't shadow the spray

/* [Custom stencil] */
design_svg = "";     // path to an SVG; leave empty for the demo star
design_scale = 1.0;
custom_t = 1.0;      // keep equal to stencil_t so the frame clamps it

$fn = 64;

// ---------- derived ----------
pocket_w = paper_w + paper_clear;
pocket_l = paper_l + paper_clear;
tray_w = pocket_w + 2*wall_t;
tray_l = pocket_l + 2*wall_t;

frame_w = pocket_w - 2*frame_clear;
frame_l = pocket_l - 2*frame_clear;
spocket_w = stencil_w + stencil_clear;
spocket_l = stencil_l + stencil_clear;
spocket_d = stencil_t * 0.8;   // shallower than the stencil, so the frame presses on it
win_w = stencil_w - 2*lip;
win_l = stencil_l - 2*lip;

// ---------- tray ----------
module tray() {
    difference() {
        cube([tray_w, tray_l, base_t + wall_h]);
        // paper pocket
        translate([wall_t, wall_t, base_t]) cube([pocket_w, pocket_l, wall_h + 1]);
        // finger notches, both long walls
        for (x = [-1, tray_w + 1])
            translate([x, tray_l/2, base_t + wall_h])
                rotate([0, 90, 0]) cylinder(r = notch_r, h = 2*wall_t + 2, center = true);
        // corner reliefs so paper corners sit flat
        for (x = [wall_t, wall_t + pocket_w], y = [wall_t, wall_t + pocket_l])
            translate([x, y, base_t - 0.01]) cylinder(r = 1.5, h = wall_h + 1);
    }
}

// ---------- frame ----------
module chamfered_window() {
    hull() {
        translate([-win_w/2, -win_l/2, -0.01]) cube([win_w, win_l, 0.01]);
        translate([-win_w/2 - window_chamfer, -win_l/2 - window_chamfer, frame_t])
            cube([win_w + 2*window_chamfer, win_l + 2*window_chamfer, 0.02]);
    }
}

module frame() {
    // modeled with the stencil pocket facing down (as used);
    // flipped for printing in the "all"/"frame" layout below
    difference() {
        translate([-frame_w/2, -frame_l/2, 0]) cube([frame_w, frame_l, frame_t]);
        translate([-spocket_w/2, -spocket_l/2, -0.01]) cube([spocket_w, spocket_l, spocket_d + 0.01]);
        chamfered_window();
    }
}

module frame_print() {
    // print pocket-side UP so the pocket needs no supports
    translate([0, 0, frame_t]) rotate([180, 0, 0]) frame();
}

// ---------- custom stencil ----------
module star(r1 = 40, r2 = 17, n = 5) {
    polygon([for (i = [0 : 2*n - 1])
        let(r = (i % 2 == 0) ? r1 : r2, a = 90 + i * 180 / n)
        [r * cos(a), r * sin(a)]]);
}

module design2d() {
    if (design_svg == "") star();
    else scale(design_scale) import(design_svg, center = true);
}

module custom_stencil() {
    difference() {
        translate([-stencil_w/2, -stencil_l/2, 0]) cube([stencil_w, stencil_l, custom_t]);
        translate([0, 0, -1]) linear_extrude(custom_t + 2)
            intersection() {   // anything outside the window can't be sprayed anyway
                design2d();
                square([win_w, win_l], center = true);
            }
    }
}

// ---------- layout ----------
if (part == "tray") tray();
else if (part == "frame") frame_print();
else if (part == "stencil") custom_stencil();
else {
    tray();
    translate([tray_w + 10 + frame_w/2, frame_l/2 + wall_t, 0]) frame_print();
    translate([tray_w + frame_w + 20 + stencil_w/2, stencil_l/2 + wall_t, 0]) custom_stencil();
}

echo(str("Tray footprint: ", tray_w, " x ", tray_l, " mm (P1S bed 256 x 256)"));
echo(str("Spray window: ", win_w, " x ", win_l, " mm"));
