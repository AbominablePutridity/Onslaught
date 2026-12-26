// Onslaught - first location: "Dust Outpost" (dust_outpost arena, 48 x 36 m).
// Authoring frame: X east, Y north (+Y = red base side), Z up, meters, origin in the center.
// Blue base: south (Y -17..-12). Red base: north (Y 12..17).
// Modules are grouped by material; spawn points / flags come from _map_data.scad (config.MAP).
include <_map_data.scad>
use <../lib.scad>

GROUND_Y = 0.0;
ROOF_Z = 4.4;      // height of bunker / warehouse / garage roofs and catwalks

// ====================================================================== ground
module map_sand() {
    bx([48.6, 36.6, 0.50], [0, 0, -0.25]);
}

module map_asphalt() {
    // two approach lanes
    bx([2.5, 34.6, 0.04], [-10.55, 0, 0.012]);
    bx([2.5, 34.6, 0.04], [10.55, 0, 0.012]);
    // base aprons
    bx([18.0, 3.4, 0.04], [0, -13.6, 0.012]);
    bx([18.0, 3.4, 0.04], [0, 13.6, 0.012]);
}

// =================================================================== buildings
// Jersey barrier, length L along X, origin at bottom center
module barrier(L) {
    hull() {
        bx([0.58, L, 0.42], [0, 0, 0.21]);
        bx([0.30, L, 0.62], [0, 0, 0.72]);
    }
}

// Corner crate, 1.1 m cube on z = 0
module crate() {
    bx([1.08, 1.08, 1.08], [0, 0, 0.54]);
    for (sx = [-1, 1]) for (sy = [-1, 1])
        bx([0.10, 0.10, 1.12], [sx * 0.50, sy * 0.50, 0.55]);
    // top / bottom battens
    for (sy = [-1, 1]) {
        bx([1.12, 0.10, 0.06], [0, sy * 0.50, 1.10]);
        bx([1.12, 0.10, 0.06], [0, sy * 0.50, 0.02]);
    }
}

module map_concrete() {
    // ---------------- central bunker (walls cut with CSG for doors and windows)
    difference() {
        translate([0, 0.25, 2.20]) cube([12.0, 8.5, 4.4], center = true);
        translate([0, 0.25, 1.75]) cube([11.1, 7.6, 4.1], center = true);
        // doors (2.3 x 2.6 m, south / north; 2.4 m wide east / west)
        translate([-2.15, -4.00, 1.25]) cube([2.30, 1.2, 2.6], center = true);
        translate([2.15, 4.50, 1.25]) cube([2.30, 1.2, 2.6], center = true);
        translate([-6.00, 0.50, 1.25]) cube([1.2, 2.40, 2.6], center = true);
        translate([6.00, 0.50, 1.25]) cube([1.2, 2.40, 2.6], center = true);
        // upper windows (shooting slits)
        translate([-4.55, -4.00, 3.35]) cube([1.3, 1.2, 0.8], center = true);
        translate([0.80, -4.00, 3.35]) cube([1.4, 1.2, 0.8], center = true);
        translate([-4.20, 4.50, 3.35]) cube([1.5, 1.2, 0.8], center = true);
        translate([-0.80, 4.50, 3.35]) cube([1.5, 1.2, 0.8], center = true);
        translate([-6.00, -2.60, 3.35]) cube([1.2, 1.5, 0.8], center = true);
        translate([-6.00, 3.10, 3.35]) cube([1.2, 1.5, 0.8], center = true);
        translate([6.00, -2.80, 3.35]) cube([1.2, 1.5, 0.8], center = true);
        translate([6.00, 3.20, 3.35]) cube([1.2, 1.5, 0.8], center = true);
    }
    // interior columns
    for (sx = [-1, 1]) for (y = [-1.6, 2.6])
        bx([0.50, 0.50, 3.8], [sx * 3.2, y, 1.85]);

    // ---------------- roof access ramp (south side, rises to z = 4.4)
    bx([1.80, 8.70, 0.24], [3.10, -7.75, 2.09], [30.4, 0, 0]);
    // ramp side curb (low kerb to avoid falling off the ramp edge)
    bx([0.12, 8.70, 0.30], [2.18, -7.75, 2.24], [30.4, 0, 0]);
    bx([0.12, 8.70, 0.30], [4.02, -7.75, 2.24], [30.4, 0, 0]);

    // ---------------- west warehouse (X -21..-12, Y -3..9)
    difference() {
        translate([-16.5, 3.0, 2.20]) cube([9.0, 12.0, 4.4], center = true);
        translate([-16.5, 3.0, 1.75]) cube([8.1, 11.1, 4.1], center = true);
        // east doorway (wide, facing the courtyard)
        translate([-12.0, 2.25, 1.40]) cube([1.2, 3.50, 2.9], center = true);
        // south doorway
        translate([-17.0, -3.0, 1.25]) cube([2.0, 1.2, 2.6], center = true);
        // windows
        translate([-12.0, -1.4, 3.35]) cube([1.2, 1.8, 0.8], center = true);
        translate([-12.0, 6.6, 3.35]) cube([1.2, 2.0, 0.8], center = true);
        translate([-21.0, 4.5, 3.35]) cube([1.2, 2.2, 0.8], center = true);
        translate([-16.5, 9.0, 3.35]) cube([1.6, 1.2, 0.8], center = true);
    }

    // ---------------- east garage (X 12..21, Y -9..3), brick body
    difference() {
        translate([16.5, -3.0, 2.20]) cube([9.0, 12.0, 4.4], center = true);
        translate([16.5, -3.0, 1.85]) cube([8.1, 11.1, 4.1], center = true);
        // wide open front facing west
        translate([12.0, -5.0, 1.50]) cube([1.2, 5.0, 3.0], center = true);
        // windows
        translate([21.0, -3.5, 3.30]) cube([1.2, 2.4, 0.9], center = true);
        translate([16.5, 3.0, 3.35]) cube([2.0, 1.2, 0.8], center = true);
        translate([16.5, -9.0, 3.35]) cube([2.0, 1.2, 0.8], center = true);
    }

    // ---------------- low walls in front of the team bases (gap in the middle)
    for (s = [-1, 1]) {
        bx([5.80, 0.45, 1.60], [-6.10, s * 11.5, 0.80]);
        bx([5.80, 0.45, 1.60], [6.10, s * 11.5, 0.80]);
    }

    // ---------------- jersey barriers
    translate([-4.2, -10.0, 0]) barrier(2.4);
    translate([6.4, -10.3, 0]) rotate([0, 0, 15]) barrier(2.4);
    translate([-6.8, 9.6, 0]) rotate([0, 0, 8]) barrier(2.4);
    translate([6.3, 6.4, 0]) rotate([0, 0, -12]) barrier(2.4);
    translate([-8.2, 4.2, 0]) rotate([0, 0, 82]) barrier(2.4);
    translate([8.75, 1.6, 0]) rotate([0, 0, 4]) barrier(2.4);
}

// concrete trim: parapets, wall copings
module map_trim() {
    // perimeter wall copings
    bx([50.0, 1.30, 0.25], [0, 18.0, 4.62]);
    bx([50.0, 1.30, 0.25], [0, -18.0, 4.62]);
    bx([1.30, 36.0, 0.25], [-24.0, 0, 4.62]);
    bx([1.30, 36.0, 0.25], [24.0, 0, 4.62]);

    // central bunker roof parapet (gap at the ramp on the south edge)
    bx([12.50, 0.25, 0.55], [0, 4.375, 4.675]);
    bx([0.25, 8.50, 0.55], [-5.875, 0.25, 4.675]);
    bx([0.25, 8.50, 0.55], [5.875, 0.25, 4.675]);
    bx([8.35, 0.25, 0.55], [-2.075, -3.875, 4.675]);
    bx([2.15, 0.25, 0.55], [5.175, -3.875, 4.675]);

    // west warehouse roof parapet (gap at catwalk A on the east edge)
    bx([0.25, 12.25, 0.60], [-20.875, 3.0, 4.70]);
    bx([9.25, 0.25, 0.60], [-16.375, -2.875, 4.70]);
    bx([9.25, 0.25, 0.60], [-16.375, 8.875, 4.70]);
    bx([0.25, 3.50, 0.60], [-11.875, -1.25, 4.70]);
    bx([0.25, 6.50, 0.60], [-11.875, 5.75, 4.70]);

    // east garage roof parapet (gap at catwalk B on the west edge)
    bx([0.25, 12.25, 0.60], [20.875, -3.0, 4.70]);
    bx([9.25, 0.25, 0.60], [16.375, -8.875, 4.70]);
    bx([9.25, 0.25, 0.60], [16.375, 2.875, 4.70]);
    bx([0.25, 4.50, 0.60], [11.875, -6.75, 4.70]);
    bx([0.25, 5.50, 0.60], [11.875, 0.25, 4.70]);

    // caps on the base walls
    for (s = [-1, 1]) {
        bx([5.90, 0.55, 0.12], [-6.10, s * 11.5, 1.64]);
        bx([5.90, 0.55, 0.12], [6.10, s * 11.5, 1.64]);
    }
}

module map_plaster() {
    // perimeter walls: 1 m thick, 4.5 m high
    bx([49.6, 1.0, 4.5], [0, 18.0, 2.25]);
    bx([49.6, 1.0, 4.5], [0, -18.0, 2.25]);
    bx([1.0, 36.0, 4.5], [-24.0, 0, 2.25]);
    bx([1.0, 36.0, 4.5], [24.0, 0, 2.25]);
    // pilasters on the inner side
    for (x = [-16, -8, 0, 8, 16]) {
        bx([0.80, 0.20, 4.5], [x, 17.42, 2.25]);
        bx([0.80, 0.20, 4.5], [x, -17.42, 2.25]);
    }
    for (y = [-12, -4, 4, 12]) {
        bx([0.20, 0.80, 4.5], [-23.42, y, 2.25]);
        bx([0.20, 0.80, 4.5], [23.42, y, 2.25]);
    }
}

module map_brick() {
    // brick wing walls / garage accent: buttresses and a chimney on the garage roof
    for (y = [-8.0, -3.0, 2.0]) {
        bx([0.35, 0.70, 3.8], [12.18, y, 1.9]);
        bx([0.35, 0.70, 3.8], [20.82, y, 1.9]);
    }
    bx([0.90, 0.90, 1.40], [19.2, -8.0, 5.10]);
    // brick corner pilasters of the central bunker
    for (sx = [-1, 1]) for (sy = [-1, 1])
        bx([0.55, 0.55, 4.4], [sx * 5.78, 0.25 + sy * 3.98, 2.20]);
}

module map_wood() {
    // crates: [x, y, z, rotation_deg]
    crates = [
        // inside the central bunker
        [-2.6, 2.2, 0.0, 0], [2.8, -1.8, 0.0, 5], [3.4, 3.0, 0.0, 8], [3.4, 3.0, 1.1, 12],
        // courtyard west stack
        [-9.6, -6.6, 0.0, 0], [-8.45, -6.9, 0.0, 6], [-9.05, -6.75, 1.1, 15],
        // courtyard east stack
        [8.6, 6.2, 0.0, 0], [9.75, 6.4, 0.0, -8], [9.2, 6.3, 1.1, 10],
        // near the rusty container
        [-16.0, -6.4, 0.0, 0],
        // north plaza
        [5.85, 9.2, 0.0, 0], [7.0, 9.0, 0.0, 10],
        // roofs
        [-3.6, 3.1, 4.4, 0], [4.2, 3.2, 4.4, 20],
        [-19.6, 7.4, 4.4, 12], [19.6, 0.8, 4.4, -6],
    ];
    for (c = crates) translate([c[0], c[1], c[2]]) rotate([0, 0, c[3]]) crate();

    // simple wooden stall awnings near the south plaza edges
    for (s = [-1, 1]) {
        translate([s * 9.6, -8.9, 0]) rotate([0, 0, s * 6]) {
            bx([2.6, 0.10, 0.10], [0, 0.9, 2.25]);
            bx([2.6, 0.10, 0.10], [0, -0.9, 2.25]);
            bx([2.7, 2.1, 0.08], [0, 0, 2.36]);
            for (sx = [-1, 1]) for (sy = [-1, 1])
                bx([0.10, 0.10, 2.2], [sx * 1.25, sy * 0.9, 1.1]);
            // counter
            bx([2.4, 0.55, 0.08], [0, 0.55, 0.95]);
            bx([2.4, 0.08, 0.90], [0, 0.26, 0.45]);
        }
    }
}

// steel catwalk with railings, x0..x1 / y0..y1, deck top at ROOF_Z
module catwalk(x0, x1, y0, y1) {
    cx = (x0 + x1) / 2;
    cy_ = (y0 + y1) / 2;
    len = x1 - x0;
    bx([len, y1 - y0, 0.15], [cx, cy_, ROOF_Z - 0.075]);
    for (y = [y0 + 0.06, y1 - 0.06]) {
        bx([len, 0.06, 0.06], [cx, y, ROOF_Z + 0.98]);
        bx([len, 0.04, 0.04], [cx, y, ROOF_Z + 0.50]);
        for (i = [0:4]) {
            px = x0 + 0.08 + i * (len - 0.16) / 4;
            bx([0.07, 0.07, 1.00], [px, y, ROOF_Z + 0.50]);
        }
    }
    // support beams under the deck
    for (x = [x0 + 0.15, x1 - 0.15])
        bx([0.22, y1 - y0, 0.25], [x, cy_, ROOF_Z - 0.25]);
}

module container() {
    // 6.0 x 2.44 x 2.6 m shipping container, origin at bottom center
    bx([6.0, 2.44, 2.60], [0, 0, 1.30]);
    for (sx = [-1, 1]) for (sy = [-1, 1])
        bx([0.14, 0.14, 2.60], [sx * 2.95, sy * 1.17, 1.30]);
    for (i = [-3:3]) {
        bx([0.10, 0.04, 2.30], [i * 0.80, 1.235, 1.30]);
        bx([0.10, 0.04, 2.30], [i * 0.80, -1.235, 1.30]);
    }
    // door lock rods on one end
    for (x = [-0.9, -0.3, 0.3, 0.9])
        bx([0.06, 0.06, 2.35], [x, 1.27, 1.30]);
}

module barrel() {
    cz(0.30, 0.90, [0, 0, 0.45], fn = 12);
    cz(0.315, 0.035, [0, 0, 0.82], fn = 12);
    cz(0.315, 0.035, [0, 0, 0.08], fn = 12);
}

module lamp_post(x, y) {
    // pole + arm + head; the arm points toward the arena center (X = 0)
    s = (x > 0) ? -1 : 1;
    cz(0.09, 5.2, [x, y, 2.6], fn = 8);
    cz(0.16, 0.18, [x, y, 0.09], fn = 8);
    bx([1.00, 0.09, 0.09], [x + s * 0.45, y, 5.15]);
    bx([0.48, 0.32, 0.14], [x + s * 0.90, y, 5.07]);
}

module map_metal_rust() {
    // steel catwalks
    catwalk(-12, -6, 0.5, 2.5);
    catwalk(6, 12, -4.5, -2.5);
    // rusty container (south-west)
    translate([-18.0, -10.28, 0]) container();
    // barrels
    for (p = [[-12.8, -6.0], [-13.5, -6.35], [-14.5, -4.2], [8.5, -6.8], [13.6, 5.1], [-22.2, -2.0]])
        translate([p[0], p[1], 0]) barrel();
    // lamp posts
    for (p = [[-8.2, -10.5], [8.2, -10.5], [-8.2, 10.5], [8.2, 10.5]])
        lamp_post(p[0], p[1]);
    // flag poles on the base walls
    blue_flag_poles();
    red_flag_poles();
}

module map_metal_olive() {
    // olive container (north-east), rotated 90 degrees
    translate([16.22, 8.5, 0]) rotate([0, 0, 90]) container();
    // barrels
    for (p = [[-12.8, -6.75], [-15.25, -4.15], [8.5, -6.1], [9.2, 4.2], [13.6, 5.75]])
        translate([p[0], p[1], 0]) barrel();
    // roof AC units: [x, y, z, max size]
    acs = [[-14.2, -1.3, 4.4], [16.5, -6.8, 4.4]];
    for (a = acs) {
        translate([a[0], a[1], a[2]]) {
            bx([1.30, 0.90, 0.75], [0, 0, 0.375]);
            bx([1.10, 0.72, 0.05], [0, 0, 0.77]);
        }
    }
}

module map_lamp_glass() {
    for (p = [[-8.2, -10.5], [8.2, -10.5], [-8.2, 10.5], [8.2, 10.5]]) {
        s = (p[0] > 0) ? -1 : 1;
        bx([0.36, 0.24, 0.03], [p[0] + s * 0.90, p[1], 4.99]);
    }
}

module sandbag_wall() {
    // 2.4 m wall, 2 layers of bags, origin at bottom center along X
    for (i = [-3, -1, 1, 3]) {
        bx([0.56, 0.32, 0.20], [i * 0.30, 0, 0.10], [0, 0, (i == -1 || i == 3) ? 2 : -2]);
    }
    for (i = [-2, 0, 2]) {
        bx([0.56, 0.32, 0.20], [i * 0.30, 0, 0.295], [0, 0, (i == 0) ? 3 : -3]);
    }
}

module map_sandbag() {
    translate([-1.2, -8.6, 0]) sandbag_wall();
    translate([1.2, 9.0, 0]) sandbag_wall();
    translate([13.6, 7.8, 0]) rotate([0, 0, 90]) sandbag_wall();
}

module map_paint_blue() {
    blue_pad_boxes();
    blue_flag_cloth();
}

module map_paint_red() {
    red_pad_boxes();
    red_flag_cloth();
}
