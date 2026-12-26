// Colt Python revolver, 6" barrel (real prototype: Colt Python .357 Magnum, USA).
// Origin at the trigger area, +Y = muzzle, +Z = up. Length ~0.30 m.
use <../lib.scad>

module python_steel() {
    // frame and top strap
    bx([0.028, 0.160, 0.050], [0, -0.025, 0.058]);
    bx([0.026, 0.085, 0.014], [0, 0.018, 0.093]);
    bx([0.024, 0.030, 0.010], [0, -0.082, 0.094]);
    // barrel with ventilated rib and full underlug
    bx([0.024, 0.170, 0.022], [0, 0.145, 0.066]);
    bx([0.012, 0.170, 0.006], [0, 0.145, 0.081]);
    for (i = [0:3]) bx([0.014, 0.012, 0.004], [0, 0.085 + i * 0.040, 0.085]);
    bx([0.022, 0.165, 0.026], [0, 0.142, 0.042]);
    // fluted cylinder
    cy(0.027, 0.072, [0, 0.012, 0.058]);
    cy(0.0235, 0.008, [0, 0.050, 0.058]);
    // trigger guard and grip frame
    bx([0.018, 0.008, 0.028], [0, 0.045, 0.016]);
    bx([0.018, 0.070, 0.006], [0, 0.010, 0.006]);
    bx([0.030, 0.050, 0.108], [0, -0.128, 0.005], [-22, 0, 0]);
}

module python_bright() {
    // hammer, trigger, cylinder latch, front sight insert, muzzle crown
    bx([0.008, 0.010, 0.024], [0, -0.097, 0.092], [-30, 0, 0]);
    bx([0.008, 0.006, 0.020], [0, 0.018, 0.020], [18, 0, 0]);
    bx([0.004, 0.022, 0.008], [0.0155, -0.040, 0.075]);
    bx([0.003, 0.020, 0.007], [0, 0.236, 0.096]);
    cy(0.007, 0.012, [0, 0.232, 0.066]);
}

module python_grip() {
    // walnut target grips with medallion
    bx([0.038, 0.056, 0.102], [0, -0.128, 0.004], [-22, 0, 0]);
    cx(0.0035, 0.040, [0, -0.130, 0.004]);
}
