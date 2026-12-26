// Ammo pickup - military steel ammo can (M2A1 style) with loose 5.56 rounds.
// Origin at the bottom center, sits on the floor.
use <../lib.scad>

module ammo_body() {
    // can with a slightly overhanging lid
    bx([0.300, 0.160, 0.170], [0, 0, 0.085]);
    bx([0.312, 0.172, 0.032], [0, 0, 0.186]);
    // stamped side ribs
    for (s = [-1, 1]) {
        bx([0.010, 0.130, 0.012], [s * 0.150, 0, 0.060]);
        bx([0.010, 0.130, 0.012], [s * 0.150, 0, 0.125]);
    }
}

module ammo_metal() {
    // hinge at the back
    bx([0.240, 0.014, 0.014], [0, -0.086, 0.178]);
    // front latch
    bx([0.050, 0.016, 0.046], [0, -0.086, 0.170]);
    bx([0.032, 0.016, 0.050], [0, -0.098, 0.148], [-10, 0, 0]);
    // folding carry handle on the lid
    bx([0.130, 0.022, 0.012], [0, 0.045, 0.216]);
    bx([0.014, 0.024, 0.028], [-0.060, 0.045, 0.206]);
    bx([0.014, 0.024, 0.028], [0.060, 0.045, 0.206]);
    // corner reinforcement
    for (sx = [-1, 1]) for (sy = [-1, 1])
        bx([0.020, 0.020, 0.160], [sx * 0.146, sy * 0.076, 0.085]);
}

module ammo_mark() {
    // yellow stencil stripe (front, back and lid)
    bx([0.230, 0.004, 0.036], [0, -0.081, 0.088]);
    bx([0.230, 0.004, 0.036], [0, 0.081, 0.088]);
    bx([0.230, 0.020, 0.004], [0, 0.000, 0.204]);
    // small yellow caliber block on the lid
    bx([0.070, 0.030, 0.004], [-0.090, 0.000, 0.204]);
}

module ammo_rounds() {
    // three 5.56x45 cartridges lying on the lid
    for (i = [-1, 0, 1]) {
        x = -0.020 + i * 0.005;
        y = -0.052 + i * 0.0;
        // lying parallel to X near the front edge of the lid
        cx(0.0065, 0.038, [i * 0.045 - 0.045, -0.050, 0.208]);
        cx(0.0065, 0.018, [i * 0.045 - 0.045 + 0.028, -0.050, 0.208], r2 = 0.002);
    }
}
