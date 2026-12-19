// Modules for the Steam Deck modular case: battery cradle and hub bracket.
// They bolt to the case's M3 heat-set insert grid (25 mm pitch; see out/grid_points.txt).
// Coordinates are the Deck's (mm): x+ = right when looking at the screen,
// y+ = top edge, z- = toward the back. Grid boss tops sit at z = -25.
//
// Shared under CC BY-NC-SA 4.0 (the Deck geometry comes from Valve's CAD).
//
// part = "cradle" | "hub_bracket" | "bank_ghost" | "hub_ghost" | "assembly"

part = "assembly";
$fn = 40;
eps = 0.01;

// ---------------- grid ----------------
boss_z  = -25.0;
pitch   = 25.0;
function gp(i, j) = [-87.5 + pitch * i, -37.5 + pitch * j];   // i = 0..7, j = 0..3

// ---------------- battery: INIU B64 ----------------
bank       = [183, 89, 25];   // MEASURE: length (x), height (y), thickness (z)
bank_clear = 0.6;
bank_cy    = 0;               // bank center, y
// Display faces out, so the port end is on the LEFT (-x) and the bank slides out to the right.
c1_y       = 25;              // MEASURE: C1 center from the bank's center (+ = toward the Deck's top edge)
c1_z       = 0;               // MEASURE: C1 center from mid-thickness (+ = toward the display face)
plug_win   = [17, 12];        // window for a right-angle USB-C plug (y, z)

// ---------------- stack heights ----------------
standoff_len = 15;                        // M3 male-female hex standoffs, 15 mm
floor_t      = 2.5;
wall         = 2.4;
lip          = 3.0;                       // over the display face edges
cradle_z0    = boss_z - standoff_len;     // underside of cradle floor (-40: clears the grips at -37.6)
bank_z0      = cradle_z0 - floor_t;       // bank face toward the Deck
bank_z1      = bank_z0 - bank[2];         // display face
cav          = [bank[0] + 2*bank_clear, bank[1] + 2*bank_clear, bank[2] + 2*bank_clear];
cradle_x0    = -cav[0]/2 - wall;          // left end wall (port end)
cradle_x1    =  cav[0]/2 + 1.5;           // open right end
cy0          = bank_cy - cav[1]/2 - wall;
cy1          = bank_cy + cav[1]/2 + wall;
top_z        = bank_z1 - bank_clear - 1.8;   // outer face of the lips

cradle_pts = [gp(1,3), gp(1,0), gp(4,3), gp(4,0), gp(6,3)];   // standoff positions

// ---------------- hub ----------------
hub        = [110, 45, 12];   // MEASURE your hub in its own case: length (x), width (y), thickness (z)
hub_c      = [-30, 0];        // center (x, y). Keep x + length/2 below ~27 so it stays off the intake
hub_plate  = 2.0;
hub_pts    = [gp(1,1), gp(1,2), gp(4,1), gp(4,2)];

// ---------------- helpers ----------------
module zbox(x0, x1, y0, y1, z_lo, z_hi) { translate([x0, y0, z_lo]) cube([x1 - x0, y1 - y0, z_hi - z_lo]); }
module rbox(x0, x1, y0, y1, z_lo, z_hi, r = 3) {
    translate([0, 0, z_lo]) linear_extrude(z_hi - z_lo) offset(r) offset(-r) translate([x0, y0]) square([x1 - x0, y1 - y0]);
}
// M3 countersunk hole; the head sits at z_head, the shank runs toward +z
module m3_csk(p, z_head, depth) {
    translate([p[0], p[1], z_head - eps]) { cylinder(d1 = 6.4, d2 = 3.3, h = 1.7); cylinder(d = 3.3, h = depth + 1); }
}

// ---------------- battery cradle ----------------
module cradle() {
    difference() {
        union() {
            rbox(cradle_x0, cradle_x1, cy0, cy1, cradle_z0 - floor_t, cradle_z0, 3);          // floor
            for (y0 = [cy0, cy1 - wall]) zbox(cradle_x0, cradle_x1, y0, y0 + wall, top_z, cradle_z0);  // side walls
            zbox(cradle_x0, cradle_x0 + wall + eps, cy0, cy1, top_z, cradle_z0);             // left end wall
            // lips over the display face (U-channel the bank slides along)
            zbox(cradle_x0, cradle_x1, cy0, cy0 + wall + lip, top_z, top_z + 1.8);
            zbox(cradle_x0, cradle_x1, cy1 - wall - lip, cy1, top_z, top_z + 1.8);
            zbox(cradle_x0, cradle_x0 + wall + lip, cy0, cy1, top_z, top_z + 1.8);
            // zip-tie anchor on the left end for the battery-to-hub cable
            translate([cradle_x0 - 6, bank_cy - 25, cradle_z0 - 8]) difference() {
                cube([6 + eps, 10, 8]); translate([-1, 3.5, 2]) cube([5, 3, 10]);
            }
        }
        // bank cavity, open at the right end
        zbox(-cav[0]/2, cradle_x1 + 1, bank_cy - cav[1]/2, bank_cy + cav[1]/2, bank_z1 - bank_clear, bank_z0 + eps);
        // display window between the lips
        zbox(cradle_x0 + wall + lip, cradle_x1 + 1, cy0 + wall + lip, cy1 - wall - lip, top_z - 1, bank_z1);
        // plug window in the left end wall at C1
        translate([cradle_x0 - 1, bank_cy + c1_y - plug_win[0]/2, (bank_z0 + bank_z1)/2 + c1_z - plug_win[1]/2])
            cube([wall + 2, plug_win[0], plug_win[1]]);
        // standoff screws (heads flush under the bank)
        for (p = cradle_pts) m3_csk(p, cradle_z0 - floor_t, floor_t);
        // lightening / airflow windows in the floor
        for (wx = [-72, -32, 8]) rbox(wx, wx + 30, bank_cy - 22, bank_cy + 22, cradle_z0 - floor_t - 1, cradle_z0 + 1, 4);
        // latch: cantilever spring tab cut into the floor at the open end
        translate([cradle_x1 - 36, bank_cy - 6, cradle_z0 - floor_t - 1])
            difference() { cube([36 + 1, 12, floor_t + 2]); translate([0, 1.2, -1]) cube([35, 9.6, floor_t + 4]); }
    }
    // latch bump: clicks behind the bank's right end. Push the tab toward the Deck to release.
    translate([cav[0]/2 + 0.2, bank_cy - 4.8, cradle_z0 - floor_t + eps]) rotate([90, 0, 0]) translate([0, 0, -9.6])
        linear_extrude(9.6) polygon([[0, 0], [1.3, 0], [1.3, -1.8], [-0.4, -1.8]]);
    // finger pull at the tab end
    translate([cradle_x1 - 1.5, bank_cy - 4.8, cradle_z0 - floor_t]) cube([5, 9.6, floor_t]);
}

// ---------------- hub bracket ----------------
module hub_bracket() {
    x0 = hub_c[0] - hub[0]/2; x1 = hub_c[0] + hub[0]/2;
    y0 = hub_c[1] - hub[1]/2 - 0.4; y1 = hub_c[1] + hub[1]/2 + 0.4;
    difference() {
        union() {
            rbox(x0 - 4, x1 + 4, min(y0 - 2.4, -15.5), max(y1 + 2.4, 15.5), boss_z - hub_plate, boss_z, 3);   // plate on the bosses
            for (yy = [[y0 - 2.4, y0], [y1, y1 + 2.4]]) {                                  // side rails
                zbox(x0, x1, yy[0], yy[1], boss_z - hub_plate - 8, boss_z - hub_plate + eps);
            }
        }
        for (p = hub_pts) m3_csk(p, boss_z - hub_plate, hub_plate);
        // two strap slots across the hub (zip tie or hook-and-loop strap, up to 12 mm wide)
        for (sx = [x0 + hub[0]*0.22, x1 - hub[0]*0.22 - 13])
            for (yy = [y0 - 2.4 - 1, y1 - 1]) zbox(sx, sx + 13, yy, yy + 3.4 + 1, boss_z - hub_plate - 5, boss_z - hub_plate - 2);
        // vent windows
        for (vx = [x0 + 12 : 22 : x1 - 18]) rbox(vx, vx + 14, hub_c[1] - 12, hub_c[1] + 12, boss_z - hub_plate - 1, boss_z + 1, 3);
    }
}

module bank_ghost() {
    zbox(-bank[0]/2, bank[0]/2, bank_cy - bank[1]/2, bank_cy + bank[1]/2, bank_z1, bank_z0);
}
module hub_ghost() {
    zbox(hub_c[0] - hub[0]/2, hub_c[0] + hub[0]/2, hub_c[1] - hub[1]/2, hub_c[1] + hub[1]/2,
         boss_z - hub_plate - hub[2], boss_z - hub_plate);
}
module standoffs() {
    for (p = cradle_pts) translate([p[0], p[1], cradle_z0]) cylinder(d = 5.5, h = standoff_len, $fn = 6);
}

if (part == "cradle") cradle();
else if (part == "hub_bracket") hub_bracket();
else if (part == "bank_ghost") bank_ghost();
else if (part == "hub_ghost") hub_ghost();
else if (part == "standoffs") standoffs();
else {
    color([0.2, 0.7, 0.4]) cradle();
    color([0.85, 0.45, 0.1]) hub_bracket();
    color([0.15, 0.35, 0.75, 0.5]) bank_ghost();
    color([0.6, 0.6, 0.6, 0.6]) hub_ghost();
    color("gold") standoffs();
}

echo(str("Hub space between the bosses and the cradle floor: ", boss_z - hub_plate - cradle_z0, " mm (hub is ", hub[2], ")"));
echo(str("Pack depth behind the Deck's flat back (z = -19): ", -19 - top_z, " mm"));
echo(str("Cradle x span ", cradle_x0, " .. ", cradle_x1));
