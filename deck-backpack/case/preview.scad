// Preview of the whole system (needs ../steamdeck_stl_20220202.stl). strap = "webbing" | "anchor"
strap = "webbing"; deck = true; modules = true;
if (deck) color([0.25,0.27,0.3,0.45]) import("../steamdeck_stl_20220202.stl");
color([0.94,0.48,0.1]) import(str("out/case_petg_", strap, ".stl"));
color([0.14,0.16,0.18]) import("out/case_tpu.stl");
if (modules) {
  color([0.91,0.15,0.1]) import("out/hub_bracket.stl");
  color([0.55,0.58,0.61]) import("out/hub_ghost.stl");
  color([0.79,0.64,0.15]) import("out/standoffs.stl");
  color([0.18,0.56,0.51]) import("out/cradle.stl");
  color([0.17,0.35,0.76,0.7]) import("out/bank_ghost.stl");
}
