#!/usr/bin/env python3
"""
Steam Deck (LCD) modular case generator: PETG body + TPU bumper, printed together.

The case is computed from Valve's official Deck shell (steamdeck_stl_20220202.stl,
CC BY-NC-SA 4.0) as a signed-distance field, so it follows the Deck's real contours:

  * PETG (rigid): back plate, grip backs, the M3 heat-set insert grid, strap lugs and
    the USB-C port guard. Everything that carries load.
  * TPU (flexible): side walls and the front lip. Peel it over the Deck's edges to
    fit, and it takes the knocks on the edges.

Outputs (in out/), all in the Deck's coordinates, so the parts line up in the slicer:
  case_tpu.stl
  case_petg_webbing.stl   PETG with 3/4 in webbing loops
  case_petg_anchor.stl    PETG with anchor-link holes
  case_webbing.3mf        PETG (webbing lugs) + TPU as one multi-part object
  case_anchor.3mf         PETG (anchor lugs) + TPU
  testfit_right_grip.3mf  just the right grip end, for a cheap fit test

Coordinates (mm): x+ = right when looking at the screen, y+ = top edge,
z- = toward the back of the Deck.

Usage:  python3 build_case.py [path/to/steamdeck_stl_20220202.stl]
Needs:  numpy scipy scikit-image trimesh manifold3d fast-simplification
"""
import sys, os, time
import numpy as np
import trimesh
import manifold3d as m3
from scipy import ndimage
from skimage.draw import polygon as draw_polygon
from skimage.measure import marching_cubes
import fast_simplification

HERE = os.path.dirname(os.path.abspath(__file__))
DECK = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "steamdeck_stl_20220202.stl")
OUT = os.path.join(HERE, "out")

# ---------------------------------------------------------------- parameters
P          = 0.4      # voxel size (mm). Smaller = smoother and slower.
GAP        = 0.4      # clearance between the Deck and the case
WALL       = 2.4      # case wall
LIP_W      = 2.5      # how far the TPU lip reaches onto the front face
PETG_Z     = -17.0    # PETG behind this z, TPU in front (must stay behind the Deck's widest point, z ~ -12)
TONGUE_Z   = -12.0    # PETG keeps the inner half of the wall up to here, as a bonding tongue into the TPU
SMOOTH_SIGMA = 1.5    # voxels: blur on the distance field (smooth surfaces)
MIN_CLEAR  = 0.3      # guaranteed clearance to the Deck after mesh simplification
CLOSE_R    = 4        # voxels: fills the Deck's screw holes / button gaps so the case doesn't grow nubs into them
TARGET_TRIS = 300_000 # per part after simplification

# Back plate: flat region thickened for stiffness, plus the insert grid
BACK_Z     = -19.0                       # Deck's flat back
PLATE_OUT  = BACK_Z - GAP - WALL         # -21.8, outer face of the normal wall
DECK_Z     = -23.4                       # outer face of the thickened plate
BOSS_Z     = -25.0                       # module seating plane (insert boss tops)
GRID_PITCH = 25.0
GRID_X     = [-87.5 + GRID_PITCH * i for i in range(8)]
GRID_Y     = [-37.5, -12.5, 12.5, 37.5]
BOSS_D     = 8.0
INSERT_D   = 4.0                         # M3 x 3 heat-set insert (check your inserts' spec)
INSERT_DEPTH = 4.0

# Keep-outs from Valve's drawing / CAD (see ../README.md)
INTAKE     = (29, 87, -39, -12)          # x0, x1, y0, y1
BACK_BTNS  = (96, 125, -38, 19)          # |x| range, y range
# top-edge openings (x ranges): volume + headphone, exhaust, USB-C, power
TOP_OPEN   = [(-90, -44), (-31, 31), (43, 59), (74, 86)]
TRIGGER    = (95, 38)                    # |x| > 95 and y > 38: shoulder buttons/triggers, fully open
SD_SLOT    = (58, 80)                    # bottom edge
USBC_X     = 51.0

# USB-C port guard (hood) over a right-angle adapter. MEASURE your adapter.
ADAPTER    = dict(w=14.0, h=8.0, z_front=-14.0)   # cavity width (x), height (y), front end (z)

# Strap lugs on the outer ends of the grips, upper half
LUG_Y      = (11.0, 37.0)      # stays below the trigger cut-out (y > 38)
LUG_Z      = (-28.0, -15.0)              # stays behind the Deck's widest point so the TPU can still flex

# ---------------------------------------------------------------- grid
X0, Y0, Z0 = -166.0, -68.0, -48.0
NX, NY, NZ = int(332 / P), int(150 / P), int(70 / P)
xs = (X0 + (np.arange(NX) + 0.5) * P).astype(np.float32)
ys = (Y0 + (np.arange(NY) + 0.5) * P).astype(np.float32)
zs = (Z0 + (np.arange(NZ) + 0.5) * P).astype(np.float32)


def idx(v, arr):
    return int(np.clip(np.searchsorted(arr, v), 0, len(arr)))


def region(x0, x1, y0, y1, z0, z1, m=3):
    """slices covering a box, with a margin in voxels"""
    sx = slice(max(idx(x0, xs) - m, 0), min(idx(x1, xs) + m, NX))
    sy = slice(max(idx(y0, ys) - m, 0), min(idx(y1, ys) + m, NY))
    sz = slice(max(idx(z0, zs) - m, 0), min(idx(z1, zs) + m, NZ))
    return sx, sy, sz


def box_sdf(sl, x0, x1, y0, y1, z0, z1):
    X = xs[sl[0]][:, None, None]; Y = ys[sl[1]][None, :, None]; Z = zs[sl[2]][None, None, :]
    return np.maximum(np.maximum(np.maximum(x0 - X, X - x1), np.maximum(y0 - Y, Y - y1)),
                      np.maximum(z0 - Z, Z - z1))


def cyl_z_sdf(sl, cx, cy, r, z0, z1):
    X = xs[sl[0]][:, None, None]; Y = ys[sl[1]][None, :, None]; Z = zs[sl[2]][None, None, :]
    return np.maximum(np.sqrt((X - cx) ** 2 + (Y - cy) ** 2) - r, np.maximum(z0 - Z, Z - z1))


def cyl_x_sdf(sl, cy, cz, r, x0, x1):
    X = xs[sl[0]][:, None, None]; Y = ys[sl[1]][None, :, None]; Z = zs[sl[2]][None, None, :]
    return np.maximum(np.sqrt((Y - cy) ** 2 + (Z - cz) ** 2) - r, np.maximum(x0 - X, X - x1))


def voxelize(path):
    d = trimesh.load(path)
    man = m3.Manifold(m3.Mesh(vert_properties=np.asarray(d.vertices, np.float32),
                              tri_verts=np.asarray(d.faces, np.uint32)))
    inside = np.zeros((NX, NY, NZ), bool)
    for k, z in enumerate(zs):
        for poly in man.slice(float(z)).to_polygons():
            poly = np.asarray(poly)
            rr, cc = draw_polygon((poly[:, 0] - X0) / P - 0.5, (poly[:, 1] - Y0) / P - 0.5, (NX, NY))
            inside[rr, cc, k] ^= True
    return inside


def to_mesh(field, min_area=40.0):
    """field -> watertight mesh: marching cubes, drop crumbs, simplify, repair each body"""
    import pymeshfix
    f = np.pad(field, 1, constant_values=10.0)
    v, faces, _, _ = marching_cubes(f, level=0.0, spacing=(P, P, P), allow_degenerate=False)
    v += np.array([X0 - P * 0.5, Y0 - P * 0.5, Z0 - P * 0.5])
    whole = trimesh.Trimesh(v, faces, process=True)
    bodies = [b for b in whole.split(only_watertight=False) if b.area >= min_area]   # drop crumbs (area: volume is unreliable before repair)
    total = sum(len(b.faces) for b in bodies)
    out = []
    for b in bodies:
        ref = abs(b.volume) if b.is_watertight else None
        bv, bf = np.asarray(b.vertices, np.float32), np.asarray(b.faces, np.int64)
        target = max(2000, int(TARGET_TRIS * len(bf) / total))
        if len(bf) > target:
            bv, bf = fast_simplification.simplify(bv, bf, 1 - target / len(bf))
        cand = trimesh.Trimesh(bv, bf, process=True)
        if not cand.is_watertight:
            # repair is a fallback only: it can delete large parts of a good mesh
            mf = pymeshfix.MeshFix(np.asarray(cand.vertices, np.float64), np.asarray(cand.faces, np.int32))
            mf.repair(joincomp=False, remove_smallest_components=False)
            cand = trimesh.Trimesh(mf.points, mf.faces, process=True)
        trimesh.repair.fix_normals(cand)
        ok = cand.is_watertight and (ref is None or abs(abs(cand.volume) - ref) < 0.03 * ref)
        if not ok:
            print(f"  simplify/repair failed for a body ({len(b.faces)} tris); keeping it unsimplified")
            cand = b.copy()
            trimesh.repair.fix_normals(cand)
        if cand.volume < 0:
            cand.invert()
        out.append(cand)
    return trimesh.util.concatenate(out)


def keepout_manifold(sd, clearance):
    """the Deck grown by `clearance`, as a Manifold, for subtracting from simplified parts"""
    f = np.pad(sd - clearance, 1, constant_values=10.0)
    v, faces, _, _ = marching_cubes(f, level=0.0, spacing=(P, P, P), allow_degenerate=False)
    v += np.array([X0 - P * 0.5, Y0 - P * 0.5, Z0 - P * 0.5])
    k = trimesh.Trimesh(v, faces, process=True)
    trimesh.repair.fix_normals(k)
    return m3.Manifold(m3.Mesh(vert_properties=np.asarray(k.vertices, np.float32),
                               tri_verts=np.asarray(k.faces, np.uint32)))


def clear_of_deck(mesh, keep):
    """subtract the keep-out solid, so simplification can't push a surface into the Deck"""
    m = m3.Manifold(m3.Mesh(vert_properties=np.asarray(mesh.vertices, np.float32),
                            tri_verts=np.asarray(mesh.faces, np.uint32))) - keep
    out = m.to_mesh()
    t = trimesh.Trimesh(np.asarray(out.vert_properties)[:, :3], np.asarray(out.tri_verts), process=True)
    bodies = [b for b in t.split(only_watertight=False) if abs(b.volume) >= 5.0]   # drop slivers the subtraction leaves
    return trimesh.util.concatenate(bodies)


def main():
    t = time.time()
    os.makedirs(OUT, exist_ok=True)
    inside = voxelize(DECK)
    print(f"voxelized {time.time()-t:.0f}s")

    # fill small recesses (screw holes, button gaps, grille slots)
    ball = np.zeros((2 * CLOSE_R + 1,) * 3, bool)
    g = np.indices(ball.shape) - CLOSE_R
    ball[(g ** 2).sum(0) <= CLOSE_R ** 2] = True
    solid = ndimage.binary_closing(inside, structure=ball)
    print(f"closed {time.time()-t:.0f}s")

    sd = (ndimage.distance_transform_edt(~solid) - ndimage.distance_transform_edt(solid)).astype(np.float32) * P
    sd_true = sd
    # distances from a voxel mask come in steps; a light blur removes the terracing they leave on curved faces
    sd = ndimage.gaussian_filter(sd, SMOOTH_SIGMA)
    print(f"sdf {time.time()-t:.0f}s")

    # shell between GAP and GAP+WALL outside the Deck
    shell = np.abs(sd - (GAP + WALL / 2)) - WALL / 2

    # open the front: keep only a lip of LIP_W around the outline
    proj = inside.any(axis=2)
    d2d = ((ndimage.distance_transform_edt(proj) - ndimage.distance_transform_edt(~proj)) * P).astype(np.float32)
    has = proj
    zmin = np.where(has, zs[np.argmax(inside, axis=2)], 0)
    zmax = np.where(has, zs[NZ - 1 - np.argmax(inside[:, :, ::-1], axis=2)], 0)
    zmid = np.where(has, (zmin + zmax) / 2, -9.5).astype(np.float32)
    front = zs[None, None, :] > zmid[:, :, None]
    lipcut = (d2d - LIP_W)[:, :, None]
    shell = np.where(front, np.maximum(shell, lipcut), shell)
    del front

    # material split: h < 0 is PETG
    Z = zs[None, None, :]
    h = np.minimum(Z - PETG_Z, np.maximum(sd - (GAP + WALL / 2), Z - TONGUE_Z)).astype(np.float32)

    petg = np.maximum(shell, h)
    tpu = np.maximum(shell, -h)
    del h

    def add_petg(sl, s):            # union into PETG, and keep TPU out of it
        petg[sl] = np.minimum(petg[sl], s)
        tpu[sl] = np.maximum(tpu[sl], -s)

    def cut(sl, s, which=("petg", "tpu")):
        if "petg" in which: petg[sl] = np.maximum(petg[sl], -s)
        if "tpu" in which: tpu[sl] = np.maximum(tpu[sl], -s)

    # ---- thickened back plate (flat region), minus the intake
    sl = region(-95, 95, -52, 53, DECK_Z, PLATE_OUT + 0.6)
    add_petg(sl, box_sdf(sl, -95, 95, -52, 53, DECK_Z, PLATE_OUT + 0.6))

    # ---- insert bosses
    grid = [(gx, gy) for gx in GRID_X for gy in GRID_Y
            if not (INTAKE[0] - BOSS_D / 2 - 2 < gx < INTAKE[1] + BOSS_D / 2 + 2 and
                    INTAKE[2] - BOSS_D / 2 - 2 < gy < INTAKE[3] + BOSS_D / 2 + 2)]
    for gx, gy in grid:
        sl = region(gx - 5, gx + 5, gy - 5, gy + 5, BOSS_Z, DECK_Z + 0.6)
        add_petg(sl, cyl_z_sdf(sl, gx, gy, BOSS_D / 2, BOSS_Z, DECK_Z + 0.6))

    # ---- USB-C port guard (hood) on the top edge
    hx0, hx1 = USBC_X - ADAPTER["w"] / 2 - 2.4, USBC_X + ADAPTER["w"] / 2 + 2.4
    hy0, hy1 = 57.0, 61.0 + ADAPTER["h"] + 2.4
    hz0, hz1 = -32.0, ADAPTER["z_front"] + 2.4
    sl = region(hx0, hx1, hy0, hy1, hz0, hz1)
    add_petg(sl, box_sdf(sl, hx0, hx1, hy0, hy1, hz0, hz1))
    # tie the hood down onto the back plate
    sl = region(hx0, hx1, 50, 60, hz0, PLATE_OUT + 0.6)
    add_petg(sl, box_sdf(sl, hx0, hx1, 50, 60, hz0, PLATE_OUT + 0.6))

    # ---- strap lugs (webbing and anchor variants share a base)
    petg_base = petg.copy()
    variants = {}
    for style in ("webbing", "anchor"):
        petg[...] = petg_base
        for sgn in (-1, 1):
            if style == "webbing":
                xa, xb = 146.0, 160.0                       # lug block
                sl = region(min(sgn*xa, sgn*xb), max(sgn*xa, sgn*xb), *LUG_Y, *LUG_Z)
                add_petg(sl, box_sdf(sl, min(sgn*xa, sgn*xb), max(sgn*xa, sgn*xb), *LUG_Y, *LUG_Z))
                # slot for 3/4 in (19 mm) webbing: 20.5 x 3.6 mm, through z
                sxa, sxb = 151.4, 155.0
                sl = region(min(sgn*sxa, sgn*sxb), max(sgn*sxa, sgn*sxb), 13.75, 34.25, LUG_Z[0] - 1, LUG_Z[1] + 1)
                cut(sl, box_sdf(sl, min(sgn*sxa, sgn*sxb), max(sgn*sxa, sgn*sxb), 13.75, 34.25, LUG_Z[0] - 1, LUG_Z[1] + 1), ("petg",))
            else:
                xa, xb = 146.0, 158.0
                ya, yb = 19.0, 31.0
                sl = region(min(sgn*xa, sgn*xb), max(sgn*xa, sgn*xb), ya, yb, *LUG_Z)
                add_petg(sl, box_sdf(sl, min(sgn*xa, sgn*xb), max(sgn*xa, sgn*xb), ya, yb, *LUG_Z))
                # 4.5 mm hole through z, for the anchor's cord loop
                sl = region(sgn*153.6 - 3, sgn*153.6 + 3, 22, 28, LUG_Z[0] - 1, LUG_Z[1] + 1)
                cut(sl, cyl_z_sdf(sl, sgn*153.6, 25.0, 2.25, LUG_Z[0] - 1, LUG_Z[1] + 1), ("petg",))
        variants[style] = petg.copy()
    del petg_base

    # ---- cutouts, applied to every variant and to the TPU
    cuts = []
    # intake (through the back)
    cuts.append((INTAKE[0], INTAKE[1], INTAKE[2], INTAKE[3], -48, -14))
    # back buttons, both grips
    for sgn in (-1, 1):
        cuts.append((min(sgn*BACK_BTNS[0], sgn*BACK_BTNS[1]), max(sgn*BACK_BTNS[0], sgn*BACK_BTNS[1]),
                     BACK_BTNS[2], BACK_BTNS[3], -48, -12))
    # top-edge openings
    for xa, xb in TOP_OPEN:
        cuts.append((xa, xb, 50, 80, -18.5, -1.5))   # stops below the front lip so the TPU ring stays whole
    # USB-C: through the hood too, for the adapter cavity (open at the back end)
    cuts.append((USBC_X - ADAPTER["w"]/2, USBC_X + ADAPTER["w"]/2, 50, 61 + ADAPTER["h"], -40, 20))
    # shoulder buttons / triggers
    for sgn in (-1, 1):
        cuts.append((min(sgn*TRIGGER[0], sgn*170), max(sgn*TRIGGER[0], sgn*170), TRIGGER[1], 80, -48, 20))
    # SD card slot, bottom edge
    cuts.append((SD_SLOT[0], SD_SLOT[1], -80, -50, -18.5, -1.5))

    insert_holes = []
    for gx, gy in grid:
        insert_holes.append((gx, gy))

    def apply_cuts(field):
        np.maximum(field, GAP - sd_true, out=field)  # nothing added may come closer than GAP to the Deck
        for c in cuts:
            sl = region(*c)
            field[sl] = np.maximum(field[sl], -box_sdf(sl, *c))
        for gx, gy in insert_holes:
            sl = region(gx - 3, gx + 3, gy - 3, gy + 3, BOSS_Z - 1, BOSS_Z + INSERT_DEPTH)
            field[sl] = np.maximum(field[sl], -cyl_z_sdf(sl, gx, gy, INSERT_D / 2, BOSS_Z - 1, BOSS_Z + INSERT_DEPTH))
        return field

    apply_cuts(tpu)
    for style in variants: apply_cuts(variants[style])
    if os.environ.get("SAVE_FIELDS"):
        np.savez(os.environ["SAVE_FIELDS"], tpu=tpu, **{f"petg_{k}": v for k, v in variants.items()})
        print("fields saved"); return
    keep = keepout_manifold(sd_true, MIN_CLEAR)
    meshes = {}
    for style, field in variants.items():
        m = clear_of_deck(to_mesh(field), keep)
        m.export(os.path.join(OUT, f"case_petg_{style}.stl"))
        meshes[style] = m
        print(f"petg {style}: {len(m.faces)} tris, bodies={len(m.split(only_watertight=False))}, watertight={m.is_watertight}, vol={m.volume/1000:.1f} cm3")

    # TPU also gives way to the PETG, so the two materials never overlap in the slicer
    as_man = lambda t: m3.Manifold(m3.Mesh(vert_properties=np.asarray(t.vertices, np.float32),
                                           tri_verts=np.asarray(t.faces, np.uint32)))
    keep_tpu = keep
    for m in meshes.values():
        keep_tpu = keep_tpu + as_man(m)
    tpu_m = clear_of_deck(to_mesh(tpu), keep_tpu)
    tpu_m.export(os.path.join(OUT, "case_tpu.stl"))
    print(f"tpu: {len(tpu_m.faces)} tris, bodies={len(tpu_m.split(only_watertight=False))}, watertight={tpu_m.is_watertight}, vol={tpu_m.volume/1000:.1f} cm3")

    for style, m in meshes.items():
        scene = trimesh.Scene()
        scene.add_geometry(m, node_name="PETG_body", geom_name="PETG_body")
        scene.add_geometry(tpu_m, node_name="TPU_bumper", geom_name="TPU_bumper")
        scene.export(os.path.join(OUT, f"case_{style}.3mf"))

    # test-fit piece: the right grip end only (x > 90), to check fit and TPU flex cheaply
    box = m3.Manifold.cube([80, 200, 100]).translate([90, -100, -60])
    scene = trimesh.Scene()
    for name, m in (("PETG_body", meshes["webbing"]), ("TPU_bumper", tpu_m)):
        r = (as_man(m) ^ box).to_mesh()
        scene.add_geometry(trimesh.Trimesh(np.asarray(r.vert_properties)[:, :3], np.asarray(r.tri_verts)),
                           node_name=name, geom_name=name)
    scene.export(os.path.join(OUT, "testfit_right_grip.3mf"))

    with open(os.path.join(OUT, "grid_points.txt"), "w") as fh:
        fh.write("# M3 insert grid (x, y) in Deck coordinates, mm. Boss tops at z = %.1f\n" % BOSS_Z)
        for gx, gy in grid:
            fh.write(f"{gx:.1f}, {gy:.1f}\n")
    print(f"done {time.time()-t:.0f}s, {len(grid)} grid points")


if __name__ == "__main__":
    main()
