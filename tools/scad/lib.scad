// Onslaught - common low-poly helpers for OpenSCAD models.
// Authoring frame: X = right, Y = forward, Z = up. Units: meters.
// The build script converts to Godot frame (Y up, -Z forward).

$fn = 10;

// centered box
module bx(sz, pos = [0, 0, 0], rot = [0, 0, 0]) {
    translate(pos) rotate(rot) cube(sz, center = true);
}

// cylinder along Z (centered). r2 is the top radius (cone if different)
module cz(r, h, pos = [0, 0, 0], rot = [0, 0, 0], r2 = 0, fn = 10) {
    rr = (r2 == 0) ? r : r2;
    translate(pos) rotate(rot) cylinder(r1 = r, r2 = rr, h = h, center = true, $fn = fn);
}

// cylinder along Y (centered)
module cy(r, h, pos = [0, 0, 0], roll = 0, r2 = 0, fn = 10) {
    rr = (r2 == 0) ? r : r2;
    translate(pos) rotate([-90, 0, 0]) rotate([0, 0, roll])
        cylinder(r1 = r, r2 = rr, h = h, center = true, $fn = fn);
}

// cylinder along X (centered)
module cx(r, h, pos = [0, 0, 0], roll = 0, r2 = 0, fn = 10) {
    rr = (r2 == 0) ? r : r2;
    translate(pos) rotate([0, 90, 0]) rotate([0, 0, roll])
        cylinder(r1 = r, r2 = rr, h = h, center = true, $fn = fn);
}

// low-poly sphere
module sph(r, pos = [0, 0, 0], sc = [1, 1, 1], fn = 10) {
    translate(pos) scale(sc) sphere(r = r, $fn = fn);
}

// torus lying in XY plane (axis Z), low poly
module torus(R, r, pos = [0, 0, 0], rot = [0, 0, 0]) {
    translate(pos) rotate(rot) rotate_extrude(convexity = 4)
        translate([R, 0, 0]) circle(r = r, $fn = 6);
}

// rounded slab: hull of boxes at two ends (useful for grips, stocks, limbs)
module taper(p1, sz1, r1, p2, sz2, r2) {
    hull() {
        bx(sz1, p1, r1);
        bx(sz2, p2, r2);
    }
}
