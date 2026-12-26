// Onslaught soldier - army infantryman in gas mask, plate carrier with pouches, helmet.
// Used for both teams (red / blue) - team colors come from the material set in config.py.
// T-pose, facing +Y, Z up, feet on z=0, height ~1.82 m.
// Every module is one bone part + one material (see config.CHAR_PARTS).
use <../lib.scad>

sx = 0.10;      // leg half spacing
az = 1.45;      // arm height in T-pose

// ---------------------------------------------------------------- head / mask
module head_helmet() {
    // helmet dome (cut sphere) + rim + NVG shroud
    intersection() {
        sph(0.118, [0, 0, 1.700], [1.00, 1.08, 0.82], fn = 12);
        translate([0, 0, 1.690 + 0.250]) cube([0.6, 0.6, 0.5], center = true);
    }
    scale([1.00, 1.08, 1.0]) torus(0.112, 0.012, [0, 0, 1.692]);
    bx([0.034, 0.022, 0.036], [0, 0.112, 1.738]);
}

module head_hood() {
    // balaclava covering the head and the neck
    sph(0.100, [0, 0, 1.655], [0.95, 1.00, 1.00], fn = 12);
    cz(0.060, 0.110, [0, 0, 1.525]);
}

module head_rubber() {
    // rubber gas mask facepiece, snout and straps
    hull() {
        bx([0.130, 0.060, 0.110], [0, 0.055, 1.650]);
        bx([0.100, 0.050, 0.070], [0, 0.095, 1.625]);
        bx([0.110, 0.040, 0.070], [0, 0.090, 1.700]);
    }
    // lens rims
    for (s = [-1, 1])
        torus(0.029, 0.005, [s * 0.040, 0.101, 1.692], [90, 0, 0]);
    // head straps
    for (s = [-1, 1]) {
        bx([0.012, 0.215, 0.030], [s * 0.095, 0.008, 1.668]);
        bx([0.014, 0.030, 0.022], [s * 0.090, 0.085, 1.700]);
    }
    bx([0.195, 0.012, 0.032], [0, -0.100, 1.668]);
}

module head_lens() {
    for (s = [-1, 1])
        cy(0.026, 0.018, [s * 0.040, 0.106, 1.692], fn = 12);
}

module head_filter() {
    // front filter canister angled down-forward
    cz(0.036, 0.062, [0, 0.136, 1.600], [-107, 0, 0], fn = 12);
    cz(0.0385, 0.012, [0, 0.150, 1.595], [-107, 0, 0], fn = 12);
    cz(0.020, 0.014, [0, 0.172, 1.588], [-107, 0, 0], fn = 10);
}

// --------------------------------------------------------------------- torso
module torso_uniform() {
    hull() {
        bx([0.330, 0.200, 0.240], [0, 0, 1.150]);
        bx([0.400, 0.235, 0.280], [0, 0, 1.350]);
    }
}

module torso_vest() {
    // front / back plates, cummerbund, shoulder straps, shoulder pads
    bx([0.335, 0.050, 0.350], [0, 0.105, 1.300]);
    bx([0.355, 0.050, 0.370], [0, -0.105, 1.300]);
    for (s = [-1, 1]) {
        bx([0.032, 0.200, 0.220], [s * 0.178, 0, 1.200]);
        bx([0.075, 0.230, 0.036], [s * 0.125, 0, 1.487]);
        bx([0.075, 0.050, 0.070], [s * 0.125, 0.095, 1.462]);
        bx([0.075, 0.050, 0.070], [s * 0.125, -0.095, 1.462]);
        bx([0.090, 0.135, 0.045], [s * 0.238, 0, 1.497]);
    }
}

module torso_pouches() {
    // three magazine pouches + flaps
    for (x = [-0.088, 0, 0.088]) {
        bx([0.078, 0.050, 0.135], [x, 0.150, 1.185]);
        bx([0.082, 0.055, 0.032], [x, 0.153, 1.246]);
    }
    // admin pouch on the chest
    bx([0.140, 0.035, 0.075], [0, 0.144, 1.352]);
    // side radio pouch and back pouch
    bx([0.045, 0.090, 0.120], [-0.205, 0.020, 1.300]);
    bx([0.130, 0.040, 0.110], [0.040, -0.148, 1.190]);
}

// -------------------------------------------------------------------- pelvis
module pelvis_uniform() {
    hull() {
        bx([0.330, 0.210, 0.160], [0, 0, 0.990]);
        bx([0.300, 0.190, 0.100], [0, 0, 0.930]);
    }
}

module pelvis_gear() {
    // belt and buckle
    bx([0.365, 0.248, 0.055], [0, 0, 1.036]);
    bx([0.060, 0.022, 0.052], [0, 0.130, 1.036]);
    // drop-leg holster on the RIGHT hip (+X)
    bx([0.020, 0.150, 0.030], [0.192, 0, 0.900]);
    bx([0.052, 0.110, 0.200], [0.200, 0.005, 0.790]);
    bx([0.056, 0.116, 0.050], [0.200, 0.005, 0.862]);
    // pouch on the left hip
    bx([0.050, 0.110, 0.110], [-0.195, 0.010, 0.930]);
}

// ---------------------------------------------------------------------- arms
module upperarm(s) {
    hull() {
        bx([0.110, 0.120, 0.120], [s * 0.255, 0, az]);
        bx([0.100, 0.105, 0.105], [s * 0.470, 0, az]);
    }
}

module forearm(s) {
    hull() {
        bx([0.100, 0.100, 0.100], [s * 0.555, 0, az]);
        bx([0.100, 0.086, 0.088], [s * 0.760, 0, az]);
    }
    // glove cuff of the sleeve
    bx([0.045, 0.104, 0.100], [s * 0.782, 0, az]);
}

module hand(s) {
    hull() {
        bx([0.090, 0.100, 0.096], [s * 0.835, 0.000, az]);
        bx([0.058, 0.090, 0.082], [s * 0.886, 0.008, az]);
    }
    // thumb
    bx([0.038, 0.070, 0.042], [s * 0.830, 0.070, az + 0.015], [0, 0, -s * 14]);
}

module upperarm_l() { upperarm(-1); }
module upperarm_r() { upperarm(1); }
module forearm_l() { forearm(-1); }
module forearm_r() { forearm(1); }
module hand_l() { hand(-1); }
module hand_r() { hand(1); }

// ---------------------------------------------------------------------- legs
module thigh(s) {
    hull() {
        bx([0.170, 0.205, 0.200], [s * sx, 0, 0.860]);
        bx([0.145, 0.160, 0.200], [s * sx, 0, 0.600]);
    }
    // cargo pocket on the outer thigh
    bx([0.030, 0.120, 0.130], [s * 0.185, 0.010, 0.700]);
}

module shin(s) {
    hull() {
        bx([0.140, 0.155, 0.160], [s * sx, 0, 0.460]);
        bx([0.125, 0.140, 0.160], [s * sx, 0.000, 0.160]);
    }
}

module shin_pad(s) {
    // knee pad with straps
    hull() {
        bx([0.130, 0.055, 0.100], [s * sx, 0.078, 0.525]);
        bx([0.115, 0.045, 0.070], [s * sx, 0.068, 0.455]);
    }
    bx([0.150, 0.160, 0.020], [s * sx, 0.005, 0.445]);
}

module foot(s) {
    // combat boot: shaft, foot, toe and sole
    hull() {
        bx([0.115, 0.145, 0.170], [s * sx, -0.010, 0.165]);
        bx([0.118, 0.270, 0.095], [s * sx, 0.055, 0.056]);
    }
    hull() {
        bx([0.112, 0.070, 0.075], [s * sx, 0.170, 0.050]);
        bx([0.118, 0.080, 0.085], [s * sx, 0.140, 0.060]);
    }
    bx([0.126, 0.292, 0.026], [s * sx, 0.058, 0.014]);
    // ankle strap
    bx([0.122, 0.152, 0.022], [s * sx, -0.008, 0.190]);
}

module thigh_l() { thigh(-1); }
module thigh_r() { thigh(1); }
module shin_l() { shin(-1); }
module shin_r() { shin(1); }
module shin_pad_l() { shin_pad(-1); }
module shin_pad_r() { shin_pad(1); }
module foot_l() { foot(-1); }
module foot_r() { foot(1); }
