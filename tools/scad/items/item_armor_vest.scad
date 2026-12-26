// Body armor pickup - tactical plate carrier with magazines and pouches.
// Origin at the bottom center, stands upright (pickup rotates in game).
use <../lib.scad>

module vest_shell() {
    // front and back plates with a taper
    hull() {
        bx([0.340, 0.050, 0.300], [0, 0.095, 0.230]);
        bx([0.400, 0.055, 0.220], [0, 0.085, 0.400]);
    }
    hull() {
        bx([0.350, 0.050, 0.300], [0, -0.095, 0.230]);
        bx([0.400, 0.055, 0.220], [0, -0.085, 0.400]);
    }
    // side cummerbund panels
    for (s = [-1, 1]) {
        bx([0.035, 0.190, 0.220], [s * 0.195, 0, 0.240]);
        bx([0.035, 0.190, 0.090], [s * 0.195, 0, 0.130]);
    }
    // shoulder straps
    for (s = [-1, 1]) {
        bx([0.078, 0.210, 0.036], [s * 0.130, 0, 0.505]);
        bx([0.078, 0.050, 0.070], [s * 0.130, 0.075, 0.480]);
        bx([0.078, 0.050, 0.070], [s * 0.130, -0.075, 0.480]);
    }
}

module vest_pouches() {
    // three magazine pouches on the front
    for (x = [-0.095, 0, 0.095]) {
        bx([0.082, 0.055, 0.150], [x, 0.145, 0.235]);
        bx([0.086, 0.060, 0.036], [x, 0.148, 0.305]);
    }
    // admin pouch on the chest
    bx([0.150, 0.040, 0.085], [0, 0.128, 0.420]);
    // radio pouch on the side and a dump pouch at the back
    bx([0.050, 0.100, 0.130], [-0.208, 0.020, 0.300]);
    bx([0.140, 0.045, 0.120], [0.050, -0.140, 0.220]);
}

module vest_gear() {
    // webbing straps on the front and back, shoulder pads, waist straps, drag handle
    for (s = [-1, 1]) {
        bx([0.030, 0.014, 0.430], [s * 0.155, 0.124, 0.290]);
        bx([0.030, 0.014, 0.430], [s * 0.155, -0.124, 0.290]);
        bx([0.090, 0.220, 0.020], [s * 0.130, 0, 0.527]);
        bx([0.020, 0.210, 0.050], [s * 0.216, 0, 0.180]);
        bx([0.030, 0.020, 0.028], [s * 0.216, 0.0, 0.180]);
    }
    bx([0.120, 0.016, 0.022], [0, -0.122, 0.505]);
    // bottom hem reinforcement
    bx([0.340, 0.190, 0.022], [0, 0, 0.092]);
}
