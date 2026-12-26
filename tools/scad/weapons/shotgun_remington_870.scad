// Remington Model 870 pump-action shotgun (real prototype: Remington 870 Express, 12 gauge, USA).
// Origin at the trigger area, +Y = muzzle, +Z = up. Length ~1.0 m.
use <../lib.scad>

module shotgun_metal() {
    // receiver with rounded top
    bx([0.042, 0.175, 0.050], [0, -0.015, 0.056]);
    cy(0.020, 0.175, [0, -0.015, 0.068]);
    // ejection port (right side)
    bx([0.004, 0.055, 0.018], [0.020, 0.002, 0.070]);
    // barrel
    cy(0.0115, 0.52, [0, 0.330, 0.072]);
    // bead sight
    sph(0.004, [0, 0.588, 0.085]);
    // magazine tube and cap
    cy(0.0115, 0.44, [0, 0.290, 0.042]);
    cz(0.013, 0.018, [0, 0.510, 0.042], [90, 0, 0]);
    // barrel bands
    bx([0.030, 0.014, 0.060], [0, 0.500, 0.058]);
    // trigger guard and trigger
    bx([0.020, 0.007, 0.030], [0, 0.035, 0.022]);
    bx([0.020, 0.062, 0.006], [0, 0.008, 0.010]);
    bx([0.007, 0.006, 0.018], [0, 0.008, 0.024], [15, 0, 0]);
}

module shotgun_wood() {
    // ribbed pump fore-end
    cy(0.0245, 0.170, [0, 0.325, 0.045]);
    for (i = [0:5]) cy(0.0265, 0.011, [0, 0.262 + i * 0.026, 0.045]);
    // stock wrist and buttstock
    hull() {
        bx([0.038, 0.060, 0.046], [0, -0.085, 0.040]);
        bx([0.036, 0.060, 0.050], [0, -0.120, 0.036]);
    }
    hull() {
        bx([0.038, 0.040, 0.058], [0, -0.110, 0.048], [-6, 0, 0]);
        bx([0.038, 0.040, 0.108], [0, -0.382, 0.010], [-4, 0, 0]);
    }
}

module shotgun_rubber() {
    // recoil pad
    bx([0.041, 0.018, 0.116], [0, -0.404, 0.006], [-4, 0, 0]);
}
