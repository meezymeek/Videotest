// Steam Deck (LCD) battery backpack — sled v0.1 (fit / layout prototype)
//
// Coordinates are Valve's Steam Deck CAD coordinates, in millimeters:
//   x+ = right side when looking at the screen
//   y+ = top edge (USB-C / exhaust side)
//   z- = toward the back of the Deck (the pack grows in -z)
// Deck geometry numbers below were measured from Valve's reference CAD
// (steamdeck_stl_20220202.stl, CC BY-NC-SA 4.0, Valve Corporation).
// This file is a derivative and is shared under the same license:
// non-commercial, attribution, share-alike.
//
// Parts (set `part`):
//   "assembly" : everything, with the Deck and the battery as ghosts
//   "frame"    : bolts to the Deck; holds the hub, SSD, fan and air path
//   "tray"     : battery cartridge bay; screws onto the frame
//   "dock"     : floating USB-C plug carrier that sits in the tray's end wall

part       = "assembly";
show_deck  = true;    // needs steamdeck_stl_20220202.stl next to this file
show_bank  = true;
show_fan   = true;

$fn = 40;
eps = 0.01;

// ---------------- Deck reference (from Valve CAD) ----------------
deck_back_z  = -19.0;   // flat back panel plane
grip_max_z   = -37.6;   // deepest point of the grips
flat_x       = 95;      // usable flat half-width (back buttons start at |x| = 99)
flat_y0      = -54;     // flat panel bottom
flat_y1      = 55;      // flat panel top
inlet        = [29, 87, -39, -12];   // x0, x1, y0, y1: Valve's 57.5 x 27 intake keep-out, plus margin
deck_usbc_x  = 51;      // USB-C port on the top edge
exhaust_x    = [-28, 28];            // top-edge exhaust slots (must stay open)
// Four back-shell machine screws (M1.6 x 5 from the factory).
// Replace them with M1.6 x (5 + base_t) screws to bolt the frame on.
screws       = [[-27, 39.5], [27, 39.5], [-28.25, -52.5], [28.25, -52.5]];

// ---------------- Battery: INIU B64 (140 W, 27,000 mAh) ----------------
// Listed size 183 x 89 x 25 mm. MEASURE YOUR BANK and update these.
bank         = [183, 89, 25];   // length (x), height (y), thickness (z)
bank_clear   = 0.6;             // slide clearance per side
// The display faces OUT (away from the Deck) so you can read the charge.
// With the display facing out, the bank's port end lands on the Deck's
// LEFT (-x) side, so the dock is on the left and the bank slides in from the right.
c1_y         = 25;    // MEASURE: C1 center, from bank center along its height (+ = toward Deck top)
c1_z         = 0;     // MEASURE: C1 center, from bank mid-thickness (+ = toward the display face)

// ---------------- Pack layout ----------------
base_t       = 2.5;                         // plate that sits on the Deck's back
wall         = 2.4;
frame_x      = flat_x;                      // frame half-width
frame_y      = [flat_y0, flat_y1];
utility_top_z = grip_max_z - 2.4;           // battery bay floor sits above the grips so the bank slides out sideways
tray_floor_t = 2.5;
lip          = 3.0;                         // rail lip over the bank's face edges
dock_len     = 14;                          // end block holding the USB-C plug
bank_cy      = 2;                           // bank center, y

// Derived
base_z0  = deck_back_z - 0.2;               // 0.2 mm clearance off the Deck back
base_z1  = deck_back_z - base_t;
util_z1  = utility_top_z;                   // top of the utility layer (frame top)
tray_z0  = util_z1;                         // tray floor underside
bank_z0  = tray_z0 - tray_floor_t;          // bank face toward the Deck
bank_z1  = bank_z0 - bank[2];               // bank display face
tray_z1  = bank_z1 - 1.6;                   // top of the rail lips
cav      = [bank[0] + 2*bank_clear, bank[1] + 2*bank_clear, bank[2] + 2*bank_clear];
tray_x0  = -cav[0]/2 - dock_len;            // dock end (-x)
tray_x1  =  cav[0]/2 + 1.5;                 // open end (+x), latch side
tray_y0  = bank_cy - cav[1]/2 - wall;
tray_y1  = bank_cy + cav[1]/2 + wall;

fan          = [40, 40, 10];                // optional 5 V 4010 fan, blowing into the intake
fan_c        = [(inlet[0] + inlet[1]) / 2, (inlet[2] + inlet[3]) / 2];

// M2.5 countersunk screws through the tray floor (under the bank) into
// heat-set inserts in the frame posts. Pull the bank to reach them.
join_pts     = [[-88, 38], [-88, -36], [60, 38], [25, -36]];

// ---------------- helpers ----------------
module box(p0, p1) { translate(p0) cube([p1[0]-p0[0], p1[1]-p0[1], p1[2]-p0[2]]); }
// box from z_hi (closer to Deck, larger z) down to z_lo
module zbox(x0, x1, y0, y1, z_lo, z_hi) { box([x0, y0, z_lo], [x1, y1, z_hi]); }
module rbox(x0, x1, y0, y1, z_lo, z_hi, r = 4) {
    translate([0, 0, z_lo]) linear_extrude(z_hi - z_lo)
        offset(r) offset(-r) translate([x0, y0]) square([x1 - x0, y1 - y0]);
}

// ---------------- FRAME ----------------
module frame() {
    difference() {
        union() {
            // base plate
            rbox(-frame_x, frame_x, frame_y[0], frame_y[1], base_z1, base_z0, 5);
            // perimeter walls of the utility layer
            difference() {
                rbox(-frame_x, frame_x, frame_y[0], frame_y[1], util_z1, base_z1 + eps, 5);
                rbox(-frame_x + wall, frame_x - wall, frame_y[0] + wall, frame_y[1] - wall,
                     util_z1 - 1, base_z1 + 1, 3);
            }
            // posts for the tray screws
            for (p = join_pts) translate([p[0], p[1], util_z1]) cylinder(d = 8, h = base_z1 - util_z1);
            // fan mount ring around the intake
            if (true) translate([fan_c[0], fan_c[1], base_z1 - 4]) difference() {
                translate([-fan[0]/2 - 2, -fan[1]/2 - 2, 0]) cube([fan[0] + 4, fan[1] + 4, 4]);
                translate([-fan[0]/2, -fan[1]/2, -1]) cube([fan[0], fan[1], 6]);
            }
        }
        // screw holes for the Deck's back-shell screws (M1.6 clearance, head on top)
        for (s = screws) translate([s[0], s[1], util_z1 - 1]) {
            cylinder(d = 1.9, h = 50);
            cylinder(d = 3.6, h = (base_z1 - util_z1) + 1);   // head/driver access through the layer
        }
        // intake window: keep Valve's keep-out fully open
        rbox(inlet[0], inlet[1], inlet[2], inlet[3], base_z1 - 5, base_z0 + 1, 3);
        // lightening / heat windows in the plate (let the back panel breathe)
        for (wx = [[-82, -40], [-25, 20]]) for (wy = [[-42, -8], [5, 30]])
            rbox(wx[0], wx[1], wy[0], wy[1], base_z1 - 1, base_z0 + 1, 4);
        // air vents into the utility layer: right wall and bottom wall near the intake
        for (vy = [-46 : 9 : 10]) zbox(frame_x - wall - 1, frame_x + 1, vy, vy + 6, util_z1 + 3, base_z1 - 3);
        for (vx = [10 : 9 : 85]) zbox(vx, vx + 6, frame_y[0] - 1, frame_y[0] + wall + 1, util_z1 + 3, base_z1 - 3);
        // cable pass-through in the top wall for the U-adapter to the Deck's USB-C
        zbox(deck_usbc_x - 10, deck_usbc_x + 10, frame_y[1] - wall - 1, frame_y[1] + 1, util_z1 - 1, base_z1 - 1);
        // pass-through in the frame top for the dock's PD cable (left end)
        rbox(-frame_x + 4, -frame_x + 24, -20, 20, util_z1 - 1, util_z1 + 4, 3);
        // M2.5 heat-set insert holes in the posts
        for (p = join_pts) translate([p[0], p[1], util_z1 - 1]) cylinder(d = 3.6, h = 6);
    }
}

// ---------------- TRAY (battery bay) ----------------
module tray() {
    difference() {
        union() {
            // floor
            rbox(tray_x0, tray_x1, tray_y0, tray_y1, tray_z0 - tray_floor_t, tray_z0, 3);
            // long side walls with lips (a U-channel the bank slides along)
            for (side = [0, 1]) {
                y0 = side == 0 ? tray_y0 : tray_y1 - wall;
                zbox(tray_x0, tray_x1, y0, y0 + wall, tray_z1, tray_z0);
                ly0 = side == 0 ? tray_y0 : tray_y1 - wall - lip;
                zbox(tray_x0, tray_x1, ly0, ly0 + wall + lip, tray_z1, tray_z1 + 1.6);
            }
            // dock end block
            zbox(tray_x0, -cav[0]/2, tray_y0, tray_y1, tray_z1, tray_z0);
        }
        // bank cavity (open at +x)
        zbox(-cav[0]/2, tray_x1 + 1, bank_cy - cav[1]/2, bank_cy + cav[1]/2,
             bank_z1 - bank_clear, bank_z0 + bank_clear);
        // lead-in chamfer at the open end
        translate([tray_x1, bank_cy, (bank_z0 + bank_z1)/2]) rotate([0, 90, 0])
            linear_extrude(4, center = true, scale = 1.0) square([cav[2] + 2, cav[1] + 2], center = true);
        // dock pocket for the floating plug carrier
        translate([-cav[0]/2 - dock_len/2, bank_cy + c1_y, (bank_z0 + bank_z1)/2 + c1_z])
            cube([dock_len + 2, 15.5, 9.5], center = true);
        // cable exit from the dock pocket down into the frame
        translate([-cav[0]/2 - dock_len/2 - 2, bank_cy + c1_y, tray_z0]) cube([8, 10, 40], center = true);
        // latch: cantilever spring tab cut out of the floor at the open end
        translate([tray_x1 - 34, bank_cy - 6, tray_z0 - tray_floor_t - 1])
            difference() { cube([34 + 1, 12, tray_floor_t + 2]); translate([0, 1.2, -1]) cube([33, 9.6, tray_floor_t + 4]); }
        // M2.5 countersunk screw holes to the frame (heads sit flush under the bank)
        for (p = join_pts) translate([p[0], p[1], tray_z0 - tray_floor_t]) {
            translate([0, 0, -1]) cylinder(d = 2.9, h = tray_floor_t + 2);
            translate([0, 0, -eps]) cylinder(d1 = 5.4, d2 = 2.9, h = 1.3);
        }
        // weight / airflow windows in the floor (away from the latch)
        for (wx = [-75, -35, 5]) rbox(wx, wx + 30, bank_cy - 25, bank_cy + 25, tray_z0 - tray_floor_t - 1, tray_z0 + 1, 4);
    }
    // latch bump on the spring tab: clicks behind the bank's end
    translate([cav[0]/2 + 0.2, bank_cy - 4.8, tray_z0 - eps])
        rotate([90, 0, 0]) translate([0, 0, -9.6]) linear_extrude(9.6)
            polygon([[0, 0], [1.3, 0], [1.3, -1.8], [-0.2, -1.8]]);
}

// ---------------- DOCK (floating USB-C plug carrier) ----------------
// Holds the overmold of a short USB-C cable, plug facing +x.
// MEASURE your cable's overmold and update plug_body.
plug_body   = [16, 11.0, 6.0];   // overmold: length, width, thickness
module dock() {
    difference() {
        cube([dock_len, 14.6, 8.6], center = true);            // 0.45 mm float per side in the pocket
        translate([1, 0, 0]) cube([dock_len, plug_body[1], plug_body[2]], center = true);
        cube([dock_len + 2, 5, 3.5], center = true);           // cable exit
    }
}

// ---------------- ghosts ----------------
module deck_ghost() { color([0.25, 0.25, 0.28, 0.35]) import("steamdeck_stl_20220202.stl"); }
module bank_ghost() {
    color([0.15, 0.35, 0.75, 0.6]) zbox(-bank[0]/2, bank[0]/2, bank_cy - bank[1]/2, bank_cy + bank[1]/2, bank_z1, bank_z0);
    color("orange") translate([-bank[0]/2 - 3, bank_cy + c1_y, (bank_z0 + bank_z1)/2 + c1_z]) cube([6, 8.4, 2.6], center = true);
}
module fan_ghost() {
    color([0.9, 0.9, 0.9, 0.7]) translate([fan_c[0] - fan[0]/2, fan_c[1] - fan[1]/2, base_z1 - fan[2]]) cube(fan);
}

// ---------------- output ----------------
if (part == "frame") frame();
else if (part == "tray") tray();
else if (part == "dock") dock();
else {
    color([0.85, 0.45, 0.1]) frame();
    color([0.2, 0.7, 0.4]) tray();
    color("red") translate([-cav[0]/2 - dock_len/2, bank_cy + c1_y, (bank_z0 + bank_z1)/2 + c1_z]) dock();
    if (show_deck) deck_ghost();
    if (show_bank) bank_ghost();
    if (show_fan)  fan_ghost();
}

// Fit report (printed to the console)
echo(str("Pack depth behind the flat back: ", deck_back_z - tray_z1, " mm"));
echo(str("Total thickness with the Deck: ", 12.16 - tray_z1, " mm"));
echo(str("Tray x span: ", tray_x0, " .. ", tray_x1, " mm"));
