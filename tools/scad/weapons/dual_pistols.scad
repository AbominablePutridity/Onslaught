// Dual M1911A1 "akimbo" (pair of Colt M1911A1). Two pistols side by side.
// Origin between the pistols, +Y = muzzle, +Z = up.
use <pistol_m1911.scad>

module dual_slides() {
    for (s = [-1, 1]) translate([s * 0.115, 0, 0]) pistol_slide();
}

module dual_frames() {
    for (s = [-1, 1]) translate([s * 0.115, 0, 0]) pistol_frame();
}

module dual_grips() {
    for (s = [-1, 1]) translate([s * 0.115, 0, 0]) pistol_grip();
}
