// ==========================================
// Two-Sided Threaded Tape Core Label Plug
// Screw-together halves with an adjustable-width flange
// Defaults fit: 3" (76.2 mm) core x 1" (25.4 mm) wide
// ==========================================

/* [Core & Roll Dimensions] */
core_id = 76.2;          // Inside diameter of the core: 3 inches = 76.2 mm
roll_width = 25.4;       // Width of the roll: 1 inch = 25.4 mm, 1/2 inch = 12.7 mm

/* [Flange] */
flange_overhang = 15.0;  // How far each face extends past the core's inside edge, all around (mm)
face_thickness = 2.0;    // Thickness of each face (mm); try 3 or more for overhangs past ~25 mm

/* [Barrels] */
wall_thickness = 2.0;    // Solid wall behind the threads on both barrels (mm)
core_clearance = 0.15;   // Radial gap between the female barrel and the core (mm)
clamp_gap = 0.8;         // How much shorter the barrels are than the roll, so the faces clamp it (mm)

/* [Thread] */
thread_pitch = 4.0;      // Distance between neighbouring ridges (mm)
thread_starts = 2;       // Number of separate threads; more starts = fewer turns to close
thread_depth = 1.2;      // Ridge height (mm); flanks are 45 degrees so no supports are needed
thread_clearance = 0.4;  // Radial gap between the threads (mm); raise if tight, lower if sloppy

/* [Holes] */
num_holes = 3;           // Holes through each face (0 for none); also useful as finger grips
hole_d = 12.7;           // Hole diameter: 1/2 inch = 12.7 mm
hole_barrel_gap = 1.75;  // Solid face kept between each hole and the male barrel's bore (mm)

/* [Layout] */
part = "both";           // [both, female, male, assembled]
part_spacing = 6.0;      // Gap between the two printed parts on bed (mm)

/* [Resolution] */
$fn = 120;
thread_segments = 120;   // Thread steps around the barrel
thread_layer = 0.4;      // Thread step height (mm); smaller is smoother but slower to render

// ---------- Derived dimensions ----------
face_radius = core_id / 2 + flange_overhang;
barrel_depth = roll_width - clamp_gap;

// Female: smooth outside, threaded inside
female_outer_r = core_id / 2 - core_clearance;
female_root_r = female_outer_r - wall_thickness;   // bottom of the grooves
female_crest_r = female_root_r - thread_depth;     // tips of the ridges

// Male: threaded outside, smooth bore
male_crest_r = female_root_r - thread_clearance;
male_root_r = male_crest_r - thread_depth;
male_inner_r = male_root_r - wall_thickness;

thread_lead = thread_pitch * thread_starts;        // travel per full turn

// Holes are placed from the barrel, not the rim, so widening the flange never moves them
hole_center_r = male_inner_r - hole_barrel_gap - hole_d / 2;

echo(str("Face diameter: ", 2 * face_radius, " mm"));
echo(str("Bed space for both parts: ", 4 * face_radius + part_spacing, " x ", 2 * face_radius, " mm"));
echo(str("Turns to close: about ", barrel_depth / thread_lead));

assert(flange_overhang > 0, "flange_overhang must be above 0 or the plug will slide through the core");
assert(thread_pitch > 2 * thread_depth, "thread_pitch must be more than twice thread_depth");
assert(thread_clearance < thread_depth, "thread_clearance must be less than thread_depth or the threads will not grip");
assert(barrel_depth >= 2 * thread_pitch, "Roll is too narrow for this thread_pitch");
assert(male_inner_r > 0, "Walls and threads are too thick for this core");
assert(num_holes == 0 || (hole_barrel_gap >= 0 && hole_center_r > hole_d / 2),
       "Holes would reach the barrel or the centre");
assert(num_holes < 2 || 2 * hole_center_r * sin(180 / num_holes) > hole_d,
       "Holes would overlap each other");

// ---------- Thread ----------
// Ridge height (0 to thread_depth) at angle a and height z: a right-handed
// trapezoid with 45 degree flanks, centred on a crest at a = 0, z = 0.
function ridge(a, z) =
    let (turns = z / thread_pitch - thread_starts * a / 360,
         dist = abs(turns - round(turns)) * thread_pitch,
         half_crest = (thread_pitch / 2 - thread_depth) / 2)
    max(0, min(thread_depth, thread_depth + half_crest - dist));

// Male surface: 45 degree lead-in narrows the tip to just below the thread root
function male_r(a, z) =
    min(male_root_r + ridge(a, z), male_root_r - 0.4 + max(0, barrel_depth - z));

// Female surface: 45 degree lead-in opens the mouth to just past the groove bottom
function female_r(a, z) =
    max(female_crest_r + ridge(a, z), female_root_r + 0.4 - max(0, barrel_depth - z));

// Solid rod from z0 to z1 whose surface follows male_r or female_r
module threaded_rod(z0, z1, female) {
    n = thread_segments;
    layers = ceil((z1 - z0) / thread_layer);
    points = concat(
        [for (j = [0 : layers], i = [0 : n - 1])
            let (a = 360 * i / n,
                 z = z0 + (z1 - z0) * j / layers,
                 r = female ? female_r(a, z) : male_r(a, z))
            [r * cos(a), r * sin(a), z]],
        [[0, 0, z0], [0, 0, z1]]);
    bottom = n * (layers + 1);
    top = bottom + 1;
    faces = concat(
        [for (j = [0 : layers - 1], i = [0 : n - 1])
            [j * n + i, (j + 1) * n + i, (j + 1) * n + (i + 1) % n]],
        [for (j = [0 : layers - 1], i = [0 : n - 1])
            [j * n + i, (j + 1) * n + (i + 1) % n, j * n + (i + 1) % n]],
        [for (i = [0 : n - 1]) [bottom, i, (i + 1) % n]],
        [for (i = [0 : n - 1]) [top, layers * n + (i + 1) % n, layers * n + i]]);
    polyhedron(points = points, faces = faces, convexity = 10);
}

// ---------- Parts ----------
module label_face() {
    difference() {
        cylinder(h = face_thickness, r = face_radius);
        if (num_holes > 0)
            for (i = [0 : num_holes - 1])
                rotate([0, 0, 30 + i * 360 / num_holes])
                    translate([hole_center_r, 0, -0.1])
                        cylinder(h = face_thickness + 0.2, d = hole_d, $fn = 64);
    }
}

module female_cap() {
    label_face();
    translate([0, 0, face_thickness])
        difference() {
            cylinder(h = barrel_depth, r = female_outer_r);
            threaded_rod(-0.1, barrel_depth + 0.1, true);
        }
}

module male_cap() {
    label_face();
    translate([0, 0, face_thickness])
        difference() {
            threaded_rod(0, barrel_depth, false);
            translate([0, 0, -0.1])
                cylinder(h = barrel_depth + 0.2, r = male_inner_r);
        }
}

// Male half flipped and screwed fully home onto a female half sitting at the origin
module male_in_place() {
    translate([0, 0, 2 * face_thickness + roll_width])
        rotate([0, 0, 360 * roll_width / thread_lead])
            rotate([180, 0, 0])
                male_cap();
}

if (part == "female") {
    female_cap();
} else if (part == "male") {
    male_cap();
} else if (part == "assembled") {
    // Cutaway preview for checking the fit - not for printing
    difference() {
        union() {
            color("SteelBlue") female_cap();
            color("Orange") male_in_place();
        }
        translate([0, -2 * face_radius, -1])
            cube([2 * face_radius, 2 * face_radius, roll_width + 2 * face_thickness + 2]);
    }
} else if (part == "both") {
    // Place both parts side-by-side for printing
    translate([-(face_radius + part_spacing / 2), 0, 0])
        female_cap();
    translate([face_radius + part_spacing / 2, 0, 0])
        male_cap();
}
