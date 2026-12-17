// Battery charging station v0.1: two INIU B64 bays, gravity docking.
// Each bank stands port-end-down and drops onto the same floating USB-C plug
// carrier the sled uses (dock.stl), so the banks dock the same way in both places.
// Feed both plugs from a two-port USB-C charger (cables run out the back).
//
// Shared under CC BY-NC-SA 4.0, like sled.scad.

part      = "station";   // "station" | "assembly"
$fn = 40;

bank       = [183, 89, 25];  // keep in sync with sled.scad
bank_clear = 0.8;            // a little looser than the sled, so it drops in easily
c1_y       = 25;             // MEASURE: same values as sled.scad
c1_z       = 0;
bays       = 2;
gap        = 14;             // between bays
wall       = 3;
guide_h    = 70;             // how tall the guide walls are
base_h     = 22;             // room under the bank for the plug carrier and cable
dock_len   = 14;

cav  = [bank[1] + 2*bank_clear, bank[2] + 2*bank_clear];   // slot cross-section (width, depth)
pitch = cav[1] + 2*wall + gap;
W = cav[0] + 2*wall + 20;
D = bays * pitch - gap + 2*wall + 10;

module station() {
    difference() {
        union() {
            // base, tilted back 10 degrees inside the guides via a wedge would be nicer; v0.1 is upright
            translate([-W/2, -D/2, 0]) cube([W, D, base_h]);
            for (i = [0 : bays - 1]) translate([0, -D/2 + 5 + wall + cav[1]/2 + i*pitch, base_h])
                difference() {
                    translate([-cav[0]/2 - wall, -cav[1]/2 - wall, 0]) cube([cav[0] + 2*wall, cav[1] + 2*wall, guide_h]);
                    translate([-cav[0]/2, -cav[1]/2, -1]) cube([cav[0], cav[1], guide_h + 2]);
                    // front window so you can read the bank's display
                    translate([-cav[0]/2 + 8, -cav[1]/2 - wall - 1, 18]) cube([cav[0] - 16, wall + 2, guide_h]);
                    // lead-in funnel at the top
                    translate([0, 0, guide_h - 6]) linear_extrude(6.01, scale = [(cav[0] + 4)/cav[0], (cav[1] + 4)/cav[1]])
                        square([cav[0], cav[1]], center = true);
                }
        }
        for (i = [0 : bays - 1]) {
            cy = -D/2 + 5 + wall + cav[1]/2 + i*pitch;
            // floating plug carrier pocket (same size as in the sled tray)
            translate([c1_y, cy + c1_z, base_h - dock_len/2 + 1]) cube([15.5, 9.5, dock_len + 2], center = true);
            // cable channel from the pocket out the back
            translate([c1_y - 5, cy - 4, 3]) cube([10, D, 8]);
            translate([c1_y - 3, cy - 2.5, 3]) cube([6, 5, base_h]);
        }
    }
}

module bank_ghost() {
    for (i = [0 : bays - 1]) {
        cy = -D/2 + 5 + wall + cav[1]/2 + i*pitch;
        color([0.15, 0.35, 0.75, 0.6]) translate([-bank[1]/2, cy - bank[2]/2, base_h]) cube([bank[1], bank[2], bank[0]]);
    }
}

station();
if (part == "assembly") bank_ghost();
echo(str("Station footprint: ", W, " x ", D, " mm"));
