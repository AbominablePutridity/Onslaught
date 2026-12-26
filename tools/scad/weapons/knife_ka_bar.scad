// KA-BAR USMC fighting knife (real prototype: KA-BAR USMC 1217, US Marine Corps).
// Blade along +Y, edge down, Z up. Overall length ~0.31 m, blade 0.18 m.
use <../lib.scad>

// Clip point blade with flat grind
module knife_blade() {
    t = 0.0026;
    // profile points (y, z) for the right side (x = +t)
    R = [[0.034, -0.013], [0.150, -0.013], [0.172, -0.002], [0.182, 0.008],
         [0.148, 0.0195], [0.034, 0.0195]];
    ptsR = [for (p = R) [t, p[0], p[1]]];
    ptsL = [for (p = R) [-t, p[0], p[1]]];
    pts = concat(ptsL, ptsR);            // 0..5 left, 6..11 right
    faces = concat(
        [[for (i = [0:5]) i]],           // left side
        [[for (i = [11:-1:6]) i]],       // right side
        [for (i = [0:5]) let (j = (i + 1) % 6) [i, j, j + 6, i + 6]]
    );
    polyhedron(points = pts, faces = faces, convexity = 4);
}

// Steel cross guard and pommel
module knife_fittings() {
    bx([0.020, 0.013, 0.066], [0, 0.028, 0.003]);
    bx([0.019, 0.012, 0.032], [0, -0.131, -0.003]);
    // lanyard hole loop at the pommel
    torus(0.006, 0.002, [0, -0.139, -0.011], [90, 0, 0]);
}

// Stacked leather washer handle with palm swell
module knife_grip() {
    for (i = [0:6]) {
        y = -0.118 + i * 0.0205;
        swell = 1.0 - abs(i - 3) * 0.03;
        cy(0.0162 * swell, 0.0195, [0, y, -0.003], fn = 10);
    }
}
