// Medkit pickup - military medical bag with red cross (IFAK style).
// Origin at the bottom center, sits on the floor.
use <../lib.scad>

module medkit_body() {
    hull() {
        bx([0.270, 0.160, 0.050], [0, 0, 0.035]);
        bx([0.250, 0.140, 0.070], [0, 0, 0.085]);
    }
    bx([0.255, 0.145, 0.028], [0, 0, 0.118]);
}

module medkit_cross() {
    // red cross on the lid
    bx([0.140, 0.042, 0.010], [0, 0, 0.135]);
    bx([0.042, 0.120, 0.010], [0, 0, 0.135]);
    // red cross patch on the front
    bx([0.120, 0.008, 0.038], [0, -0.084, 0.070]);
    bx([0.038, 0.008, 0.100], [0, -0.084, 0.070]);
}

module medkit_gear() {
    // carry handle
    bx([0.140, 0.018, 0.014], [0, 0, 0.152]);
    bx([0.014, 0.018, 0.030], [-0.062, 0, 0.140]);
    bx([0.014, 0.018, 0.030], [0.062, 0, 0.140]);
    // compression straps over the bag
    for (s = [-1, 1]) {
        bx([0.022, 0.168, 0.010], [s * 0.075, 0, 0.136]);
        bx([0.022, 0.012, 0.076], [s * 0.075, 0.084, 0.072]);
        bx([0.022, 0.012, 0.076], [s * 0.075, -0.084, 0.072]);
    }
}

module medkit_buckle() {
    for (s = [-1, 1]) {
        bx([0.032, 0.016, 0.022], [s * 0.075, -0.090, 0.100]);
        bx([0.032, 0.016, 0.022], [s * 0.075, 0.090, 0.100]);
    }
}
