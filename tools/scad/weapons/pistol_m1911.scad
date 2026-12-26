// M1911A1 semi-automatic pistol (real prototype: Colt M1911A1, .45 ACP, USA).
// Origin at the trigger area, +Y = muzzle, +Z = up. Length 0.216 m.
use <../lib.scad>

// Slide, barrel, sights, hammer, controls
module pistol_slide() {
    // slide body
    bx([0.0245, 0.190, 0.026], [0, 0.017, 0.058]);
    // rounded top of the slide
    cy(0.0115, 0.190, [0, 0.017, 0.064]);
    // rear cocking serrations
    for (i = [0:4])
        bx([0.026, 0.003, 0.022], [0, -0.066 + i * 0.007, 0.059]);
    // ejection port (dark recess plate on the right side)
    bx([0.0255, 0.028, 0.010], [0, 0.040, 0.063]);
    // sights
    bx([0.004, 0.009, 0.006], [0, 0.100, 0.073]);
    bx([0.006, 0.005, 0.007], [-0.007, -0.070, 0.074]);
    bx([0.006, 0.005, 0.007], [0.007, -0.070, 0.074]);
    // barrel muzzle and bushing
    cy(0.0075, 0.014, [0, 0.113, 0.052]);
    cy(0.0115, 0.008, [0, 0.108, 0.054]);
    // hammer
    bx([0.007, 0.010, 0.018], [0, -0.083, 0.068], [-28, 0, 0]);
    // slide stop lever (left side) and safety
    bx([0.004, 0.045, 0.007], [0.0145, -0.010, 0.048]);
    bx([0.004, 0.012, 0.010], [-0.0145, -0.058, 0.060]);
}

// Frame: dust cover, trigger guard, trigger, grip frame
module pistol_frame() {
    // dust cover / rail
    bx([0.022, 0.085, 0.019], [0, 0.062, 0.036]);
    // receiver
    bx([0.0235, 0.115, 0.026], [0, -0.024, 0.034]);
    // trigger guard
    bx([0.016, 0.006, 0.030], [0, 0.032, 0.012]);
    bx([0.016, 0.058, 0.006], [0, 0.005, 0.002]);
    // trigger
    bx([0.008, 0.006, 0.020], [0, 0.004, 0.018], [18, 0, 0]);
    // grip frame core (wood panels are modelled over it)
    bx([0.027, 0.046, 0.100], [0, -0.050, -0.028], [-16, 0, 0]);
    // mainspring housing (steel, visible at the back of the grip)
    bx([0.024, 0.022, 0.075], [0, -0.071, -0.032], [-16, 0, 0]);
    // magazine base plate
    bx([0.033, 0.050, 0.008], [0, -0.065, -0.084], [-16, 0, 0]);
}

// Checkered walnut grip panels
module pistol_grip() {
    bx([0.035, 0.047, 0.086], [0, -0.050, -0.027], [-16, 0, 0]);
    // grip screw (both sides)
    cx(0.004, 0.040, [0, -0.050, -0.027]);
}
