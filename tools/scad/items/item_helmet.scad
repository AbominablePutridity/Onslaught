// Helmet pickup - modern combat helmet (MICH/ACH style) with NVG mount and chin straps.
// Origin at the bottom center, rests on the ground.
use <../lib.scad>

module helmet_shell() {
    // low-poly dome (upper half of a squashed sphere)
    intersection() {
        sph(0.125, [0, 0, 0.055], [0.95, 1.06, 0.92], fn = 14);
        translate([0, 0, 0.045 + 0.300]) cube([1.0, 1.0, 0.600], center = true);
    }
    // shell rim
    scale([0.95, 1.06, 1.0]) torus(0.118, 0.013, [0, 0, 0.049]);
    // NVG shroud base on the front
    bx([0.040, 0.030, 0.050], [0, 0.136, 0.104]);
    // padding blobs so the helmet rests on the ground
    for (s = [-1, 1]) {
        bx([0.060, 0.110, 0.040], [s * 0.098, 0.000, 0.022]);
    }
    bx([0.120, 0.050, 0.030], [0, 0.095, 0.022]);
    bx([0.120, 0.050, 0.030], [0, -0.100, 0.022]);
}

module helmet_gear() {
    // chin straps and chin pad
    for (s = [-1, 1]) {
        bx([0.016, 0.115, 0.012], [s * 0.055, 0.005, 0.014], [0, 0, s * 38]);
        bx([0.014, 0.030, 0.012], [s * 0.100, 0.050, 0.014]);
    }
    bx([0.060, 0.060, 0.022], [0, -0.045, 0.013]);
    // rear retention strap
    bx([0.070, 0.016, 0.012], [0, -0.128, 0.052]);
    // goggle strap around the shell
    scale([0.95, 1.06, 1.0]) torus(0.123, 0.007, [0, 0, 0.075]);
}

module helmet_mount() {
    // NVG mount bracket and side accessory rails
    bx([0.028, 0.024, 0.028], [0, 0.152, 0.116]);
    for (s = [-1, 1]) {
        bx([0.020, 0.120, 0.022], [s * 0.118, 0.005, 0.088]);
        bx([0.012, 0.030, 0.014], [s * 0.126, -0.035, 0.088]);
    }
}
