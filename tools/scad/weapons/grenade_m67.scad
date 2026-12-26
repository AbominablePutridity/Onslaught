// M67 fragmentation grenade (real prototype: M67 FRAG, US Army).
// Origin at the bottom center, +Z = up. Body diameter 64 mm.
use <../lib.scad>

module grenade_body() {
    sph(0.032, [0, 0, 0.036], [1, 1, 1.04], fn = 12);
}

module grenade_fuze() {
    // threaded neck and fuze body
    cz(0.013, 0.014, [0, 0, 0.073]);
    cz(0.0135, 0.030, [0, 0, 0.092]);
    cz(0.0105, 0.010, [0, 0, 0.111]);
    // safety lever (spoon) wrapped around the body
    R = 0.0365;
    for (i = [0:4]) {
        a = 8 + i * 17;
        translate([0, -R * sin(a), 0.036 + R * cos(a)]) rotate([a, 0, 0])
            bx([0.015, 0.034, 0.004]);
    }
    // top of the lever
    bx([0.015, 0.030, 0.004], [0, -0.010, 0.108], [70, 0, 0]);
    // pull ring
    torus(0.012, 0.0022, [0.024, -0.012, 0.094], [90, 0, 20]);
}
