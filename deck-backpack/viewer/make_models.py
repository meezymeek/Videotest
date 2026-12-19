#!/usr/bin/env python3
"""Makes lightweight JSON copies of the STLs for the web viewer (viewer/models/).
Each file is {"v": base64 float32 xyz, "f": base64 uint32 triangle indices}."""
import os, sys, json, base64
import numpy as np, trimesh, fast_simplification

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "models")
CASE = os.path.join(HERE, "..", "case", "out")
DECK = os.path.join(HERE, "..", "steamdeck_stl_20220202.stl")
os.makedirs(OUT, exist_ok=True)

jobs = {
    "deck": (DECK, 60_000),
    "case_petg_webbing": (os.path.join(CASE, "case_petg_webbing.stl"), 90_000),
    "case_petg_anchor": (os.path.join(CASE, "case_petg_anchor.stl"), 90_000),
    "case_tpu": (os.path.join(CASE, "case_tpu.stl"), 50_000),
}
for name in ["cradle", "hub_bracket", "hub_ghost", "bank_ghost", "standoffs"]:
    jobs[name] = (os.path.join(CASE, name + ".stl"), 30_000)

for name, (src, target) in jobs.items():
    m = trimesh.load(src)
    v, f = np.asarray(m.vertices, np.float32), np.asarray(m.faces, np.int64)
    if len(f) > target:
        v, f = fast_simplification.simplify(v, f, 1 - target / len(f))
    t = trimesh.Trimesh(v, f, process=True)
    path = os.path.join(OUT, name + ".json")
    with open(path, "w") as fh:
        json.dump({"v": base64.b64encode(np.asarray(t.vertices, np.float32).tobytes()).decode(),
                   "f": base64.b64encode(np.asarray(t.faces, np.uint32).tobytes()).decode()}, fh)
    print(f"{name}: {len(t.faces)} tris, {os.path.getsize(path) / 1e6:.1f} MB")
