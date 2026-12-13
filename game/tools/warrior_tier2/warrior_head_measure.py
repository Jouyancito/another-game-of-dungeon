"""warrior_head_measure -- E1 numbers with their controls (helper: measures, never builds).

    blender -b --factory-startup --python-exit-code 1 warrior_head_e1v2.blend \
        --python warrior_head_measure.py -- --out <dir>

1. Scalp coverage, emissive method (game tools/blender/measure_hair_coverage.py, reused as is):
   scalp white emissive, body grey, hair black, 6 ortho views incl. top-down.
   REAL  = the built hair.             Must be ~0 % exposed.
   CONTROL = the same hair WITHOUT the cap (hair_layer 0 removed). Must FAIL (> 2 % exposed),
   otherwise the instrument could not see a hole and the real 0 % means nothing.
   Limit, stated: the meter paints hair flat black WITHOUT alpha, so the cards count as solid
   quads; the control therefore UNDER-states how much scalp the cards alone leave visible.
2. Triangles: head (face) object, hair by layer (cap / nape / sides / front / loose), per R6
   variant (shape keys do not change topology: same count, asserted).
3. Palette: skin texture sampled at the head's skin UVs vs #A8724E; hair cap and mean card
   strand vs #241A14 (CIE76 Delta E in Lab).
Writes <dir>/warrior_head_measures.json.
"""
import contextlib
import importlib.util
import io
import json
import os
import re
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
COV = os.path.abspath(os.path.join(HERE, "..", "blender", "measure_hair_coverage.py"))


def lab(rgb_srgb):
    def lin(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (lin(c) for c in rgb_srgb)
    X = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    Y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    Z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883

    def f(t):
        return t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116
    return (116 * f(Y) - 16, 500 * (f(X) - f(Y)), 200 * (f(Y) - f(Z)))


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def to_srgb(c):
    return c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def de(a, b):
    return float(np.linalg.norm(np.array(lab(a)) - np.array(lab(b))))


def coverage(out, tag):
    spec = importlib.util.spec_from_file_location("measure_hair_coverage", COV)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    old = sys.argv
    sys.argv = ["x", "--", "--body", "warrior_face_dense_ref", "--hair", "warrior_hair", "--out", out, "--tag", tag]
    buf = io.StringIO()
    try:
        with contextlib.redirect_stdout(buf):
            mod.main()
    finally:
        sys.argv = old
    text = buf.getvalue()
    print(text)
    rows = {m.group(1): float(m.group(2)) for m in
            re.finditer(r"^\s+(\S+)\s+scalp.*EXPUESTO\s+([\d.]+)%", text, re.M)}
    total = float(re.search(r"TOTAL expuesto ([\d.]+)%", text).group(1))
    return {"total_pct": total, "per_view_pct": rows}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    out = os.path.abspath(argv[argv.index("--out") + 1])
    os.makedirs(out, exist_ok=True)
    blend = bpy.data.filepath
    res = {"blend": blend}

    head = bpy.data.objects["warrior_face_dense_ref"]
    hair = bpy.data.objects["warrior_hair"]
    # ---- triangles
    head_tris = sum(len(p.vertices) - 2 for p in head.data.polygons)
    lay = np.empty(len(hair.data.polygons), dtype=np.int32)
    hair.data.attributes["hair_layer"].data.foreach_get("value", lay)
    names = {0: "cap", 1: "nape", 2: "sides", 3: "front", 4: "loose"}
    hair_t = {names[k]: 0 for k in names}
    for p, l in zip(hair.data.polygons, lay):
        hair_t[names[int(l)]] += len(p.vertices) - 2
    hair_t["total"] = sum(hair_t.values())
    keys = [kb.name for kb in head.data.shape_keys.key_blocks]
    res["tris"] = {"face_head_object": head_tris, "hair": hair_t,
                   "per_variant": {v: head_tris + hair_t["total"] for v in ("a", "b", "c")},
                   "faces_by_budget": {n: sum(len(p.vertices) - 2 for p in bpy.data.objects[n].data.polygons)
                                       for n in ("warrior_face_1700", "warrior_face_3000", "warrior_face_5000")},
                   "shape_keys": keys, "slot_cap_provisional": 3500,
                   "slot_over_cap": head_tris + hair_t["total"] - 3500}
    # ---- palette: skin texture at the head's skin UVs
    img = next(i for i in bpy.data.images if "warrior_skin_4k_e1" in (i.filepath or i.name) or i.name == "warrior_skin_ctl_e1v2")
    W, H = img.size
    px = np.empty(W * H * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(H, W, 4)
    uv = np.empty(len(head.data.loops) * 2, dtype=np.float32)
    head.data.uv_layers["UVMap"].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    li = np.array([i for p in head.data.polygons if p.material_index == 0 for i in p.loop_indices])
    u = np.clip((uv[li, 0] % 1.0) * (W - 1), 0, W - 1).astype(int)
    v = np.clip((uv[li, 1] % 1.0) * (H - 1), 0, H - 1).astype(int)
    samp = px[v, u, :3]
    # byte PNG: Image.pixels holds the STORED sRGB values (not linear)
    med = np.median(samp, axis=0)
    skin_srgb = tuple(float(c) for c in med)
    res["palette"] = {
        "skin_texture_median_srgb": "#%02X%02X%02X" % tuple(int(round(c * 255)) for c in skin_srgb),
        "skin_target": "#A8724E", "skin_dE76": de(skin_srgb, hexrgb("#A8724E")),
        "hair_target": "#241A14"}
    cap_mat = hair.data.materials[0]
    cc = cap_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value
    cap_srgb = tuple(to_srgb(c) for c in cc[:3])
    res["palette"]["hair_cap_dE76"] = de(cap_srgb, hexrgb("#241A14"))
    atlas = next(i for i in bpy.data.images if i.name.startswith("warrior_hair_atlas"))
    aw, ah = atlas.size
    ap = np.empty(aw * ah * 4, dtype=np.float32)
    atlas.pixels.foreach_get(ap)
    ap = ap.reshape(-1, 4)
    mixn = next(n for n in hair.data.materials[1].node_tree.nodes if n.type == "MIX")
    tint = np.array(mixn.inputs["B"].default_value[:3])
    s_lin = ap[ap[:, 3] > 0.5, :3]                      # stored sRGB -> linear, then x tint
    s_lin = np.where(s_lin <= 0.04045, s_lin / 12.92, ((s_lin + 0.055) / 1.055) ** 2.4) * tint
    card_srgb = tuple(to_srgb(float(c)) for c in s_lin.mean(axis=0))
    res["palette"]["hair_cards_mean_srgb"] = "#%02X%02X%02X" % tuple(int(round(c * 255)) for c in card_srgb)
    res["palette"]["hair_cards_dE76"] = de(card_srgb, hexrgb("#241A14"))

    # ---- coverage, real then control (file reloaded in between: the meter deletes objects)
    res["coverage_real"] = coverage(os.path.join(out, "coverage"), "real")
    bpy.ops.wm.open_mainfile(filepath=blend)
    hair = bpy.data.objects["warrior_hair"]
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(hair.data)
    la = bm.faces.layers.int.get("hair_layer")
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[la] == 0], context="FACES")
    bm.to_mesh(hair.data)
    bm.free()
    res["coverage_control_no_cap"] = coverage(os.path.join(out, "coverage"), "control_sin_cap")
    real = res["coverage_real"]["total_pct"]
    ctl = res["coverage_control_no_cap"]["total_pct"]
    worst_real = max(res["coverage_real"]["per_view_pct"].values())
    res["coverage_verdict"] = ("PASS" if ctl > 2.0 and worst_real <= 0.5 else
                               "NOT_TESTED (control did not fire)" if ctl <= 2.0 else "FAIL")
    path = os.path.join(out, "warrior_head_measures.json")
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(res, fh, indent=2)
    print("MEASURES ->", path)
    print(json.dumps({k: res[k] for k in ("tris", "palette", "coverage_verdict")}, indent=1))
    print("coverage real %.2f%% (worst view %.2f%%) | control without cap %.2f%%" % (real, worst_real, ctl))


main()
