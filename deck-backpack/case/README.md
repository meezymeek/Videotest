# Steam Deck modular case (LCD) — v0.1

A 3D-printed case for the Steam Deck LCD, with a mounting grid on the back.
Modules bolt onto the grid: a slide-out cradle for the INIU B64 power bank and
a bracket for a USB-C hub. Short cables join them, so the Deck stays stock.

**3D viewer:** the "Deck modular case" artifact (orbit, explode, switch strap styles).

![Case with modules](../renders/case_back.png)

## The system

| Layer | Part | Material | Attaches with |
|---|---|---|---|
| Case | Back, grip backs, insert grid, strap lugs, USB-C guard | PETG or ASA | — |
| Case | Side walls and front lip (peel it over the Deck's edges) | TPU 95A | printed together with the PETG |
| Hub | `hub_bracket.stl` holds the hub in its own case | PETG | 4 × M3 countersunk into the grid |
| Battery | `cradle.stl`: U-channel, bank slides out to the right, spring latch | PETG | 5 × M3 × 15 mm standoffs |

Cables:
- **Bank C1 → hub PD-in:** short (4–6 in) 100 W e-marked USB-C cable with
  right-angle ends. Zip-tie it to the anchor on the cradle's left end.
- **Hub → Deck:** the hub's cable goes into a right-angle USB-C adapter in the
  Deck's port. The printed guard on the case's top edge holds the adapter, so
  bumps don't lever on the Deck's port.

Swapping the battery: unplug the cable at the bank, push the latch tab, slide
the bank out to the right, slide the spare in until it clicks, plug in. If your
hub drops the SSD when it loses PD-in, put the Deck to sleep before you swap.

## Numbers
| | |
|---|---|
| Deck alone | 49.8 mm (2.0 in) |
| Deck in the case | about 52 mm (2.1 in) |
| With cradle and bank | about 82 mm (3.2 in) |
| Insert grid | 26 × M3, 25 mm (about 1 in) pitch, boss tops at z = -25 (list: `out/grid_points.txt`) |
| Clearance to the Deck | 0.4 mm design, never under 0.3 mm (checked against Valve's CAD) |
| Print weight (estimate) | PETG about 110 g, TPU about 21 g |

Strap lugs, at the upper outer end of each grip:
- **Webbing:** a 20.5 × 3.6 mm slot for 3/4 in webbing.
- **Anchor:** a 4.5 mm hole for anchor-link cords (Peak Design style).

Both versions are in `out/` and in the viewer.

## Files
| File | What it is |
|---|---|
| `build_case.py` | Generates the case from Valve's Deck STL. Parameters at the top. About 2 min. |
| `modules.scad` | Cradle, hub bracket, plus placeholder blocks for the bank, hub and standoffs. |
| `preview.scad` | Everything together in OpenSCAD. |
| `out/case_webbing.3mf`, `out/case_anchor.3mf` | PETG + TPU as one two-part object: assign a filament to each part. |
| `out/case_petg_*.stl`, `out/case_tpu.stl` | Same parts as separate STLs (they share coordinates, so they line up). |
| `out/testfit_right_grip.3mf` | Just the right grip end, to test fit and TPU flex first. |
| `out/cradle.stl`, `out/hub_bracket.stl` | Modules. |

Rebuild:
```
../get_deck_cad.sh                      # once: downloads Valve's Deck CAD
python3 build_case.py                   # needs numpy scipy scikit-image trimesh manifold3d fast-simplification pymeshfix
openscad -D 'part="cradle"' -o out/cradle.stl modules.scad
openscad -D 'part="hub_bracket"' -o out/hub_bracket.stl modules.scad
```

## Printing
1. **Print `testfit_right_grip.3mf` first.** Check that the Deck's grip seats
   fully, the back buttons and triggers are free, and the TPU lip snaps over
   without too much force. If it's too tight or too loose, change `GAP` in
   `build_case.py` (0.1 mm steps) and rebuild.
2. **Case:** open side up, back down. It needs supports under the back plate and
   grips; tree supports in PETG work. Keep supports off the TPU.
   - PETG: 4 walls. TPU 95A: 3 walls, slow.
   - If your slicer has an interlocking option for multi-material joints, turn
     it on. The PETG also has a 5 mm tongue running up inside the TPU wall
     for bonding.
3. **Inserts:** press 26 M3 heat-set inserts into the bosses. The holes are
   4.0 mm diameter and 4.0 mm deep, for short M3 × 3 inserts. Check your
   inserts' spec and change `INSERT_D` if needed. There's 1.6 mm of plastic
   behind each one, so don't push them past flush.
4. **Cradle:** floor down; the lips bridge. **Hub bracket:** plate down.

## Parts list
| Qty | Part |
|---|---|
| 26 | M3 × 3 heat-set inserts (short) |
| 5 | M3 × 15 mm male-female hex standoffs |
| 5 | M3 × 6 countersunk screws (cradle floor into the standoffs) |
| 4 | M3 × 5 countersunk screws (hub bracket into the grid) |
| 1 | Right-angle USB-C adapter (the guard's cavity is 14 × 8 mm; measure yours) |
| 1 | Short 100 W e-marked USB-C cable, right-angle ends |
| 1 | Hook-and-loop strap or 2 zip ties (hub) |
| 1 | 3/4 in webbing strap with buckles, or 2 anchor links |

## Measure these (placeholders in `modules.scad` until then)
- **Bank:** exact size, and where its C1 port sits (`bank`, `c1_y`, `c1_z`).
- **Hub:** size in its own case (`hub`). The bay under the cradle is 13 mm deep;
  a thicker hub needs taller standoffs (`standoff_len`).
- **USB-C adapter:** body size (`ADAPTER` in `build_case.py`).

## Known limits of v0.1
- No physical test yet: install force and how well the TPU lip holds are both unverified.
- The top corners of the grips are left open for the triggers, so the lip holds
  the top edge only between the top-edge ports.
- The strap lugs sit where your palms rest near the triggers. Check comfort on
  the test-fit piece.

## License
The Deck geometry comes from Valve's Steam Deck CAD (© Valve Corporation,
CC BY-NC-SA 4.0). This design is shared under the same license: attribution,
non-commercial, share-alike. It is not affiliated with or endorsed by Valve.
