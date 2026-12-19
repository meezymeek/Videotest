# Steam Deck battery backpack (LCD) — v0.1

> **Current direction: the modular case in [`case/`](case/README.md).** It's a
> printed PETG + TPU case with an M3 insert grid, a slide-out battery cradle
> and a hub bracket. The bolt-on sled below is kept as plan B.

A sled that bolts onto the back of a Steam Deck LCD. It carries a hot-swappable
INIU B64 power bank (140 W, 27,000 mAh) plus a stripped USB-C hub with an M.2
NVMe slot, and an optional fan. One USB-C link goes to the Deck. A matching
station charges the spare bank.

**Status:** v0.1 is a fit and layout prototype. The Deck geometry comes from
Valve's CAD. The bank, cable and hub numbers are placeholders until measured
(see "Measure these").

![Back view](renders/back_34.png)

## How it fits together

```
Deck back ─┬─ FRAME (bolted on with the Deck's own 4 back-shell screws)
           │    utility layer, 0.7 in deep, sits between the grips:
           │    • left: hub board + M.2 SSD
           │    • right: open air path + optional 40 mm fan over the Deck's intake
           │    • top wall: pass-through for a U-adapter into the Deck's USB-C
           └─ TRAY (screws onto the frame)
                battery bay above grip height, so the bank slides out sideways
                • the bank slides in from the RIGHT, display facing out
                • its C1 port docks onto a floating USB-C plug on the LEFT
                • spring latch at the right end
```

Power and data path: bank C1 → floating plug → short 100 W cable → hub PD-in
→ hub → U-adapter → Deck. The Deck gets up to 45 W; the hub, SSD and fan take
their share.

### Numbers from Valve's CAD (Deck coordinates, mm)
| Feature | Value |
|---|---|
| Flat back panel | z = -19.0, usable x ±95, y -54…55 (7.5 × 4.3 in) |
| Back buttons | start at \|x\| = 99 |
| Grips | stick out 18.6 mm (0.73 in) behind the flat back |
| Intake keep-out | 57.5 × 27, centered at (58, -25.5): lower back, right side when looking at the screen |
| Exhaust | top edge, x -28…28. Stays clear. |
| USB-C | top edge, x = +51 (upper right when looking at the screen) |
| Back-shell screws | M1.6 × 5 machine screws at (±27, 39.5) and (±28.25, -52.5) |

### Result
- The pack sticks out 49.6 mm (2.0 in) from the flat back, about 1.2 in past the grips.
- Total thickness with the Deck is about 3.2 in (stock: 2.0 in).
- A boolean check finds no overlap between the frame or tray and Valve's Deck shell.

## Files
| File | What it is |
|---|---|
| `sled.scad` | Parametric model. `part` = `assembly`, `frame`, `tray` or `dock`. |
| `station.scad` | Two-bay charging station (gravity dock). |
| `stl/*.stl` | Current exports of frame, tray, dock and station. |
| `renders/` | Preview images. |
| `get_deck_cad.sh` | Downloads Valve's Deck STL so the assembly shows the Deck. |

Re-export after changing parameters:
```
openscad -D 'part="frame"' -o stl/frame.stl sled.scad
openscad -D 'part="tray"'  -o stl/tray.stl  sled.scad
openscad -D 'part="dock"'  -o stl/dock.stl  sled.scad
openscad -o stl/station.stl station.scad
```

## Measure these before printing for real
1. **Bank**: exact length, height and thickness → `bank`.
2. **Bank C1 port**: center position, measured from the bank's center → `c1_y`, `c1_z`.
   The bank sits display-out, so its port end is on the Deck's left.
3. **Dock cable**: overmold length, width and thickness of the short USB-C cable → `plug_body`.
4. **Hub donor**: board size and port positions. Its pocket gets added in v0.2.
5. **Deck screw**: unscrew one back-shell screw and confirm it's 5 mm long.

## Parts list
| Part | Notes |
|---|---|
| 2× INIU B64 | already owned |
| Hub donor | USB-C hub with an M.2 NVMe slot and PD-in. Pick one that **keeps the SSD connected when PD-in is pulled** (test before tearing down). |
| USB-C 180° U-adapter, male-to-female | rated 10 Gbps / 100 W |
| Short USB-C to USB-C cable, 100 W e-marked | about 6 in, slim overmold; its plug goes in the dock carrier |
| 4× M1.6 × 7 machine screws | replace the Deck's 4 back-shell screws. Use 7 mm, not 8, so they don't go deeper than stock. |
| 4× M2.5 × 6 countersunk + 4× M2.5 heat-set inserts | tray to frame |
| Optional: 5 V 4010 fan + small switch | powered from a hub port |
| PETG or ASA filament | not PLA: it softens near a warm battery and Deck |
| Station: 2-port USB-C charger + 2 short cables | each port should cover the bank's rated input |

## Print notes
- **Frame:** plate side down. No supports needed.
- **Tray:** floor side down. The 3 mm lips bridge without supports.
- **Dock:** any orientation.
- Use 4 walls and 30 % infill for the frame and tray. The pack is heavy.

## Next steps (v0.2)
- Pocket and standoffs for the chosen hub board, plus routing for its SSD and cables
- Replace the guessed bank and port numbers with real measurements
- Possibly a bottom-edge hook, so the screws aren't carrying all the weight on a drop
- Station: tilt the slots back 10° and add a weighted base

## License
The Deck geometry comes from Valve's Steam Deck CAD (© Valve Corporation,
CC BY-NC-SA 4.0). This design is shared under the same license: attribution,
non-commercial, share-alike. It is not affiliated with or endorsed by Valve.
