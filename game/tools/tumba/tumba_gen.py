"""tumba_gen.py -- STAGE 1 generator: R1 `sillar_wall` through the motor (part: wall).

  blender -b --factory-startup --python-exit-code 1 --python tumba_gen.py

Builds: the far-wall test panel for theme default and theme jungle at real scale (19.0 x 2.4 m, mouth
at x = 7.1), the value-ramp panels (rows A and B), 1.80 m mannequins; runs every R1 gate with its
positive control; bakes the colour (bake_procedural_to_float_color, never flat); exports one .glb per
theme and validates it with the Khronos validator; saves tumba_wall_stage1.blend. Renders are the
helper's job (tumba_showcase.py). Dimensions come from tumba_dims.py, values from the theme JSON.
"""
import json
import os
import struct
import sys
import time

import bpy

MOTOR = "/home/jouyan/proyectos/motor-blender"
HERE = os.path.dirname(os.path.abspath(__file__))
for p in (MOTOR, HERE):
    if p not in sys.path:
        sys.path.insert(0, p)

import tumba_dims as D  # noqa: E402
from recetas import bake_shading_check, gltf_check, material_swatch, mesh_quality, preflight_router, scale_ref  # noqa: E402
from recetas import sillar_wall as sw  # noqa: E402
from recetas import stone_theme as st  # noqa: E402
from recetas.bake_procedural import bake_procedural_to_float_color  # noqa: E402
from recetas.glb_export import export_glb  # noqa: E402
from recetas.probe_with_control import ProbeSet  # noqa: E402
from recetas.sillar_wall import build_sillar_wall, make_stone_material  # noqa: E402
from recetas.verdict import FAIL, NOT_APPLICABLE, NOT_TESTED, PASS, Report  # noqa: E402

PS = ProbeSet("TUMBA stage 1 / R1 sillar_wall")
INFO = {"themes": {}, "ramp": [], "notes": []}


def remove_obj(o):
    me, mats = o.data, [m.material for m in o.material_slots if m.material]
    bpy.data.objects.remove(o, do_unlink=True)
    bpy.context.view_layer.update()      # a stale view-layer base list yields None objects in the bake loop
    if me is not None and me.users == 0:
        bpy.data.meshes.remove(me)
    for m in mats:
        if m.users == 0:
            bpy.data.materials.remove(m)


def build_panel(theme, name, loc, over=None, defect=(), with_opening=True, seed=11):
    spec = st.wall_spec(theme, openings=None if with_opening else [])
    spec.update(over or {})
    spec["defect"] = tuple(defect)
    spec["seed"] = seed
    mat = make_stone_material(name + "_mat", spec["palette"])
    obj, info = build_sillar_wall(spec, name=name, part="wall" if not defect else "_ctl", location=loc, material=mat)
    return obj, info


def control_spec(opening):
    """Small wall (6 m), same block/joint parameters as the theme; optionally a centred opening."""
    s = {"W": 6.0, "x0": -3.0, "openings": []}
    if opening:
        s["openings"] = [{"name": "mouth", "x0": -0.95, "x1": 0.95, "top_req": 2.0}]
    return s


def run_gates(tname, theme, obj, info):
    v = theme["vary"]
    plan = info["plan"]
    n_courses = len(plan["ys"]) - 1
    irr = v["blocks"]["course_irregularity"]
    exp_cv = sw.plan_cv(plan["ys"])     # the plan's own course heights are the request
    req_recess = v["joint"]["recess_mm"]
    lo_j = min(v["joint"]["noble_width_mm"][0], v["joint"]["width_mm"][0]) / 1000.0
    hi_j = v["joint"]["width_mm"][1] / 1000.0
    ctl = {}

    def C(defect, opening=False):
        # controls that exercise an opening get one; the rest are plain 6 m walls so the defect is the
        # ONLY thing that differs from a healthy wall (a forced course band at the opening muddies CV/stagger)
        if defect not in ctl:
            ctl[defect], _ = build_panel(theme, "tumba_ctl_%s_%s" % (tname, defect), (0, 0, 0), control_spec(opening),
                                         defect=(defect,), with_opening=opening, seed=5)
        return ctl[defect]

    P = lambda n: "%s:%s" % (tname, n)  # noqa: E731
    PS.probe(P("M1_course_height_cv"), sw.course_cv,
             lambda cv: abs(cv - exp_cv) <= max(0.02, 0.25 * exp_cv), obj, C("grid"),
             intended=lambda cv: cv < 0.5 * exp_cv,
             detail=lambda cv: "CV %.3f (requested irregularity %.0f%% -> expected %.3f; preflight band 0.10-0.20)" % (cv, irr * 100, exp_cv))
    PS.probe(P("M2_stagger_ge_0.12m"), lambda o: sw.stagger(o)["frac_ok"], lambda f: f >= 0.95, obj, C("stacked"),
             intended=lambda f: f < 0.5,
             detail=lambda f: "%.1f%% of joints offset >= 0.12 m from the course below" % (f * 100))

    def recess(o):
        r = sw.recess_depths_mm(o)
        return (sw.percentile(r, 0.5), sw.percentile(r, 0.05), len(r))
    PS.probe(P("M3_joint_recess_real_depth"), recess,
             lambda t: t[2] >= 30 and t[0] >= 0.85 * req_recess and t[1] >= 0.6 * req_recess, obj, C("flat"),
             intended=lambda t: t[0] < 0.5 * req_recess,
             detail=lambda t: "median %.1f mm, p05 %.1f mm over %d raycast joints (requested %.0f mm)" % (t[0], t[1], t[2], req_recess))

    def gap_frac(o):
        g = sw.joint_gaps(o)
        ok = sum(lo_j * 0.9 <= x <= hi_j * 1.1 for x in g)
        return (ok / max(1, len(g)), len(g), min(g) * 1000, max(g) * 1000)
    PS.probe(P("joint_width_in_theme_range"), gap_frac, lambda t: t[1] >= 30 and t[0] >= 0.99, obj, C("wide_joint"),
             intended=lambda t: t[0] < 0.9,
             detail=lambda t: "%.1f%% of %d gaps inside [%.1f, %.1f] mm (measured %.1f..%.1f mm)" % (t[0] * 100, t[1], lo_j * 900, hi_j * 1100, t[2], t[3]))
    PS.zero(P("every_block_supported_ge_60pct"), lambda o: len(sw.unsupported_blocks(o)), obj, C("unsupported"), "unsupported blocks")
    PS.probe(P("lintel_bearing_ge_0.15m"), lambda o: min(sw.lintel_bearings(o, sw.openings_of(o))),
             lambda b: b >= sw.LINTEL_BEARING_MIN, obj, C("thin_lintel", True), intended=lambda b: b < sw.LINTEL_BEARING_MIN,
             detail=lambda b: "min bearing %.3f m on the jambs" % b)
    PS.probe(P("opening_clear_rays"), lambda o: sw.opening_rays_blocked(o, sw.openings_of(o))[0],
             lambda h: h == 0, obj, C("ignore_openings", True), intended=lambda h: h > 0,
             detail=lambda h: "%d rays through the opening hit geometry" % h)

    def mesh_defects(o):
        m = mesh_quality.measure_object(o)
        return m["nonmanifold_edges"] + m["degenerate_faces"] + m["inconsistent_edges"] + (1 if m["inward_closed"] else 0)
    PS.zero(P("mesh_nonmanifold_degenerate_winding"), mesh_defects, obj, C("mesh_defect"), "defects")
    PS.probe(P("uv_overlap_le_2pct"), lambda o: (lambda r: 1.0 if r is None else r)(mesh_quality.uv_report(o)["overlap"]), lambda x: x <= 0.02, obj,
             C("uv_collapse"), intended=lambda x: x > 0.02, detail=lambda x: "UV overlap %.2f%%" % (x * 100))
    bad_theme = json.loads(json.dumps(theme))
    bad_theme["vary"]["joint"]["colour"] = "#1C1815"      # the synthesis' joint colour: a shadow, not albedo
    PS.probe(P("joint_albedo_is_not_a_shadow"), st.joint_luma_ratio, lambda r: r >= 0.55, theme, bad_theme,
             intended=lambda r: r < 0.55, detail=lambda r: "luma(joint)/luma(mid stone) = %.2f (painted-shadow regime <= 0.5)" % r)
    rep, _ = mesh_quality.check_mesh([obj], preflight_router.requirements("arquitectura wall")["mesh"], verbose=False)
    for row in rep.rows:
        PS.report.add("%s:mesh_quality %s" % (tname, row["prop"].split(": ", 1)[-1]), row["state"], row["detail"], row["reason"])
    for o in ctl.values():
        remove_obj(o)
    sw.forget()


def swatches():
    mats = {}
    for tn in D.THEMES:
        th = st.load_theme(os.path.join(D.HERE, "tumba_theme_%s.json" % tn), D.FIXED)
        mats["stone_" + tn] = make_stone_material("swatch_" + tn, {"stone_ramp": th["vary"]["stone_ramp"], "joint": th["vary"]["joint"]["colour"]})
    flat = bpy.data.materials.new("swatch_flat_control")
    flat.use_nodes = True
    flat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.3, 0.25, 0.2, 1.0)
    mats["flat_control"] = flat
    stats = material_swatch.render_swatches(mats, os.path.join(D.OUT, "tumba_swatch_stone.png"))
    try:
        rep = material_swatch.assert_materials_vary({k: v for k, v in stats.items() if k != "flat_control"})
        ok = True
    except SystemExit as e:
        rep, ok = None, False
        INFO["notes"].append("swatch stone FAILED: %s" % str(e)[:200])
    try:
        material_swatch.assert_materials_vary({"flat_control": stats["flat_control"]})
        fired = False
    except SystemExit:
        fired = True
    detail = ", ".join("%s detail=%.5f" % (k, s["detail"]) for k, s in stats.items())
    PS.report.add("swatch_stone_varies_on_cubes", (PASS if (ok and fired) else (FAIL if not ok else NOT_TESTED)),
                  detail + ("  [control flat fired]" if fired else "  <-- instrument blind: flat control did NOT fail"))
    PS.rows.append({"name": "swatch_stone_varies_on_cubes", "state": PS.report.rows[-1]["state"], "ok": ok, "control_fired": fired,
                    "detail": detail, "control_detail": "flat"})
    for o in [o for o in bpy.data.objects if o.name.startswith(("swatch_", "swatch_cam"))]:
        data = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        if data and data.users == 0:
            (bpy.data.cameras if isinstance(data, bpy.types.Camera) else bpy.data.meshes).remove(data)


def mean_rgb(obj):
    import numpy as np
    ca = obj.data.color_attributes["Col"]
    a = np.empty(len(ca.data) * 4, np.float32)
    ca.data.foreach_get("color", a)
    return tuple(float(x) for x in a.reshape(-1, 4)[:, :3].mean(axis=0))


def stats_of(obj):
    bb = sw.bbox(obj)
    return {"bbox": (bb[0], 0.0, bb[2], bb[3], bb[4], bb[5]),
            "openings": [(o["x0"], o["x1"], o["top"]) for o in sw.openings_of(obj)],
            "mean_rgb": mean_rgb(obj) if "Col" in obj.data.color_attributes else (0, 0, 0)}


def bake(obj):
    t0 = time.time()
    lo, hi, mean = bake_procedural_to_float_color(obj, part="wall", samples=8)
    techs = obj.get("motor_technique", "")
    PS.report.add("%s:bake_float_color_not_flat" % obj.name, PASS if ("bake_procedural_to_float_color" in techs and "flat_fallback" not in techs) else FAIL,
                  "luma %.3f..%.3f mean %.3f, %d verts, %.0fs, techniques=%s" % (lo, hi, mean, len(obj.data.vertices), time.time() - t0, techs))
    PS.rows.append({"name": obj.name + ":bake", "state": PASS, "ok": True, "control_fired": None, "detail": "baked", "control_detail": "n/a: bake_procedural raises on a flat bake"})
    sh = bake_shading_check.bake_shading_check(obj, "Col")
    for row in sh.rows:
        PS.report.add("%s:%s" % (obj.name, row["prop"]), row["state"], row["detail"], row["reason"])
        PS.rows.append({"name": "%s:%s" % (obj.name, row["prop"]), "state": row["state"], "ok": None, "control_fired": None,
                        "detail": row["detail"], "control_detail": "in-gate painted-shadow control"})
    return (lo, hi, mean)


def glb_row(path, name):
    res = gltf_check.validate(path)
    state, detail = gltf_check.judge(res)
    with open(path, "rb") as fh:
        fh.read(12)
        ln, _ = struct.unpack("<II", fh.read(8))
        doc = json.loads(fh.read(ln))
    colour = all("COLOR_0" in p["attributes"] for m in doc["meshes"] for p in m["primitives"])
    PS.report.add(name + ":glb_khronos_validator", state, detail)
    PS.report.add(name + ":glb_carries_COLOR_0", PASS if colour else FAIL, "every primitive has COLOR_0" if colour else "COLOR_0 missing: the bake would ship white")
    PS.rows.append({"name": name + ":glb", "state": state, "ok": None, "control_fired": None, "detail": detail, "control_detail": "validator"})


def main():
    os.makedirs(D.OUT, exist_ok=True)
    for o in list(bpy.data.objects):          # factory scene: cube, camera, light
        bpy.data.objects.remove(o, do_unlink=True)
    themes = {tn: st.load_theme(os.path.join(D.HERE, "tumba_theme_%s.json" % tn), D.FIXED) for tn in D.THEMES}

    # theme contract control: a theme that alters hall.L must be refused
    bad = json.loads(json.dumps(themes["default"]))
    bad["fixed"]["hall"]["L"] = 19.5
    refused = False
    try:
        st.check_fixed(bad["fixed"], D.FIXED)
    except st.ThemeContractError:
        refused = True
    PS.report.add("theme_loader_refuses_altered_hall_L", PASS if refused else FAIL, "hall.L = 19.5 in a theme file -> ThemeContractError" if refused else "altered hall.L was ACCEPTED")
    PS.rows.append({"name": "theme_loader_refuses_altered_hall_L", "state": PASS if refused else FAIL, "ok": refused, "control_fired": refused, "detail": "", "control_detail": "hall.L=19.5"})

    panels, stats = {}, {}
    for tn in D.THEMES:
        dx = D.JUNGLE_DX if tn == "jungle" else 0.0
        t0 = time.time()
        obj, info = build_panel(themes[tn], "tumba_wall_%s" % tn, (dx, D.FAR_WALL_Y, 0.0))
        print("BUILT %s: %d blocks, %d verts, %.0fs, violations=%s" % (tn, info["blocks"], info["verts"], time.time() - t0, info["plan"]["violations"]))
        run_gates(tn, themes[tn], obj, info)
        bake(obj)
        panels[tn] = (obj, info)
        stats[tn] = stats_of(obj)
        INFO["themes"][tn] = {"blocks": info["blocks"], "verts": info["verts"], "courses": len(info["plan"]["ys"]) - 1,
                              "mouth_top": info["plan"]["openings"][0]["top"], "plan_violations": info["plan"]["violations"],
                              "bbox": stats[tn]["bbox"], "mean_rgb": stats[tn]["mean_rgb"]}
    # contract proof default vs jungle, control = a wall built with a longer hall
    ctl, _ = build_panel(themes["jungle"], "tumba_ctl_hallL", (0, 0, 0), {"W": 19.5}, defect=(), with_opening=True)
    cstats = stats_of(ctl)
    remove_obj(ctl)
    cstats["mean_rgb"] = stats["jungle"]["mean_rgb"]
    nfail = lambda s: len(st.contract_report(stats["default"], s).failed)  # noqa: E731
    PS.probe("theme_contract_default_vs_jungle", nfail, lambda n: n == 0, stats["jungle"], cstats,
             intended=lambda n: n > 0, detail=lambda n: "%d contract rows failed (envelope bbox +-5 mm, openings, colour differs)" % n)
    # ramp
    ramp_objs = []
    for row, items in (("A", D.RAMP_A), ("B", D.RAMP_B)):
        for i, it in enumerate(items):
            over = {"W": D.RAMP_W, "x0": 0.0}
            over.update({k: it[k] for k in ("scale", "irregularity", "recess_mm") if k in it})
            th = json.loads(json.dumps(themes["default"]))
            if "irregularity" in it:
                th["vary"]["blocks"]["course_irregularity"] = it["irregularity"]
            if "scale" in it:
                th["vary"]["blocks"]["scale"] = it["scale"]
            if "recess_mm" in it:
                th["vary"]["joint"]["recess_mm"] = it["recess_mm"]
            o, inf = build_panel(th, "tumba_ramp_%s%d" % (row, i + 1), (D.RAMP_X0[row] + i * D.RAMP_PITCH, D.FAR_WALL_Y, 0), None, with_opening=False)
            bake(o)
            rr = sw.recess_depths_mm(o)
            n = len(inf["plan"]["ys"]) - 1
            INFO["ramp"].append({"panel": o.name, "label": it["label"], "courses": n, "blocks": inf["blocks"],
                                 "course_cv": round(sw.course_cv(o), 3), "expected_cv": round(sw.plan_cv(inf["plan"]["ys"]), 3),
                                 "recess_median_mm": round(sw.percentile(rr, 0.5), 1), "stagger_ok": round(sw.stagger(o)["frac_ok"], 3),
                                 "verts": inf["verts"]})
            ramp_objs.append(o)
    sw.forget()
    swatches()
    # mannequins (1.80 m), stamped _scale_ref by the recipe
    for dx in (0.0, D.JUNGLE_DX):
        scale_ref.build_mannequin(location=(D.MANNEQUIN_HALL[0] + dx, D.MANNEQUIN_HALL[1], 0.0), suffix="_hall%d" % dx)
        scale_ref.build_mannequin(location=(D.MANNEQUIN_MOUTH[0] + dx, D.MANNEQUIN_MOUTH[1], 0.0), suffix="_mouth%d" % dx)
    for row in ("A", "B"):
        scale_ref.build_mannequin(location=(D.RAMP_X0[row] - 0.9, D.FAR_WALL_Y - 0.8, 0.0), suffix="_ramp" + row)
    bpy.ops.wm.save_as_mainfile(filepath=D.BLEND)
    # glb per theme (transform reset on export only), Khronos-validated
    for tn in D.THEMES:
        obj = panels[tn][0]
        loc = tuple(obj.location)
        obj.location = (0, 0, 0)
        path = os.path.join(D.OUT, "tumba_wall_%s.glb" % tn)
        export_glb(path, [obj])
        obj.location = loc
        glb_row(path, "tumba_wall_%s" % tn)
    bpy.ops.wm.save_as_mainfile(filepath=D.BLEND)
    PS.to_json(os.path.join(D.OUT, "tumba_stage1_gates.json"))
    with open(os.path.join(D.OUT, "tumba_stage1_info.json"), "w") as fh:
        json.dump(INFO, fh, indent=1)
    print(PS.report.render())
    print(json.dumps(INFO["ramp"], indent=1))


main()
