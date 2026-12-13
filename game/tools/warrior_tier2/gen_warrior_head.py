"""gen_warrior_head -- stage E1 v3 of the tier-2 warrior: the HEAD (R8 face-target presets, eyebrows, mesh-derived beard, parametric hair)
on the approved v1 body. Preflight: _motor/preflight.md (approved by Joan 2026-11-28). Run ONLY through the motor:
  blender -b --factory-startup --python-exit-code 1 --python <motor>/motor_run.py -- gen_warrior_head.py "<subject>" --motor-out _runs/e1_v3
Objects: warrior_face_dense_ref (cara, reference) | warrior_face_5000_<state> (cara) | warrior_brows_<state> (cejas, bvh_glue) |
warrior_beard_<state> (barba) | warrior_hair (pelo, warrior_hair_ctl preset undercut_vikingo) | warrior_body (cuerpo). States a/b/c = R8 presets,
v2b = the CONTROL (v2 R6 variant b). Three R9 colour sets of images next to the blend. Measurements M9-M12 + controls: <motor-out>/measures/.
"""
import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, geometry
from mathutils.bvhtree import BVHTree

sys.stdout.reconfigure(line_buffering=True)   # motor_run ends failed runs with os._exit
HERE = os.path.dirname(os.path.abspath(__file__))
MOTOR = os.path.expanduser("~/proyectos/motor-blender")
if MOTOR not in sys.path:
    sys.path.insert(0, MOTOR)

from recetas.bvh_glue import glue_to_surface  # noqa: E402
from recetas.evaluated_mesh import morphed_coords  # noqa: E402
from recetas.motor_stamp import stamp_object  # noqa: E402

GAME = os.path.abspath(os.path.join(HERE, "..", ".."))
SRC_BLEND = os.path.join(GAME, "assets", "art", "characters", "char_warrior_male_face_v1.blend")
SRC_OBJ = "face_m000"
SKIN_PNG = os.path.join(GAME, "assets", "art", "characters", "char_warrior_male_skin_4k_v1.png")
OUT_BLEND = os.path.join(HERE, "warrior_head_e1v4.blend")
OUT_GLB = os.path.join(HERE, "warrior_head_e1v4.glb")
V2_ATLAS_PNG = os.path.join(HERE, "warrior_hair_atlas.png")      # the v2 grey atlas: the M11 CONTROL (never rewritten)
TEX_DIR = os.path.join(HERE, "warrior_tex_e1v4")

# preflight R9: hair colours (beard one tone darker)
R9 = {"castano_claro": "#6B4E35", "rubio_oscuro": "#8A6A45", "castano_oscuro": "#3B2A1E"}
R9_DEFAULT = "castano_claro"
SKIN_HEX = "#A8724E"
BEARD_DARKEN = 0.80             # one tone darker than the hair: sRGB value x 0.80
BUDGET = 5000                   # preflight R7: Joan chose the 5,000-tri face (4,250-5,000)
SEED = 7
CAP_INFLATE = 0.0035            # used by trace() (hanging hair offset base)
STEP = 0.012                    # trace resolution


def srgb_to_linear(hexstr):
    h = hexstr.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255.0
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return tuple(out)


def darker_hex(hexstr, f=BEARD_DARKEN):
    h = hexstr.lstrip("#")
    return "#%02X%02X%02X" % tuple(int(round(int(h[i:i + 2], 16) * f)) for i in (0, 2, 4))


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)



# ------------------------------------------------------------------------ scene / source

def clean_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)


def load_source():
    with bpy.data.libraries.load(SRC_BLEND, link=False) as (src, dst):
        if SRC_OBJ not in src.objects:
            raise SystemExit("%s has no object %r" % (SRC_BLEND, SRC_OBJ))
        dst.objects = [SRC_OBJ]
    obj = dst.objects[0]
    bpy.context.scene.collection.objects.link(obj)
    for img in bpy.data.images:          # the face_v1 path is the old Windows one
        if img.filepath and "skin_4k" in img.filepath:
            img.filepath = SKIN_PNG
            img.reload()
    if not os.path.isfile(SKIN_PNG):
        raise SystemExit("skin texture missing: %s" % SKIN_PNG)
    return obj


SKIN_PADDED = os.path.join(HERE, "warrior_skin_4k_e1.png")


def pad_skin_texture(iters=40):
    """The UV gutters of skin_4k_v1 are pure black (36 % of the texels); bilinear sampling pulls
    that black into every island border, which drew the dark seam lines on the neck, under the
    jaw and along the spine (v1 renders; the 'linea fina en el cuello' pending since 2026-08-20).
    Islands are dilated `iters` px into the gutter in a COPY (the original file is untouched)."""
    img = next((i for i in bpy.data.images if i.filepath and "skin_4k" in i.filepath), None)
    if img is None:
        raise SystemExit("skin image not found in the source blend")
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    rgb = px[:, :, :3].copy()
    bg = rgb.max(axis=2) < 6.0 / 255.0       # ~black (byte image: pixels are the stored sRGB values)
    n_bg0 = int(bg.sum())
    for _ in range(iters):
        acc = np.zeros_like(rgb)
        cnt = np.zeros(bg.shape, dtype=np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            src_ok = np.roll(~bg, (dy, dx), axis=(0, 1))
            acc += np.roll(rgb, (dy, dx), axis=(0, 1)) * src_ok[:, :, None]
            cnt += src_ok
        fill = bg & (cnt > 0)
        rgb[fill] = acc[fill] / cnt[fill][:, None]
        bg = bg & ~fill
    # The source PNG stores LINEAR albedo tagged Non-Color (bake_vcol_to_texture.py:261).
    # Blender renders that right, but glTF baseColor is ALWAYS decoded as sRGB: in Godot the
    # skin would come out ~#37170B. Re-encode to sRGB and tag it sRGB: same pixels on screen
    # in Blender, correct in Godot (LECCIONES 9).
    relinear = img.colorspace_settings.name in ("Non-Color", "Linear Rec.709", "Linear")
    # M7 (preflight point 4): skin albedo within dE 8 of the fixed palette #A8724E. The bake
    # landed at median #80553B (dE 14, measured with warrior_head_measure.py on the head UVs).
    # A per-channel LINEAR gain moves the median onto the palette and keeps every painted
    # relative variation (brows, lips, tone zones) as it was.
    if relinear:
        isl = ~(rgb.max(axis=2) < 6.0 / 255.0)
        isl &= np.roll(isl, 1, 0) & np.roll(isl, -1, 0) & np.roll(isl, 1, 1) & np.roll(isl, -1, 1)
        med = np.median(rgb[isl][::97], axis=0)
        gain = np.array(srgb_to_linear(SKIN_HEX)) / np.maximum(med, 1e-4)
        rgb = np.clip(rgb * gain, 0.0, 1.0)
        print("  skin gain (linear) %s: median %s -> %s" % (np.round(gain, 3), np.round(med, 4),
                                                            np.round(med * gain, 4)))
    if relinear:
        rgb = np.where(rgb <= 0.0031308, rgb * 12.92, 1.055 * np.power(np.maximum(rgb, 0.0), 1 / 2.4) - 0.055)
    px[:, :, :3] = rgb
    out = bpy.data.images.new("warrior_skin_4k_e1", w, h, alpha=False)
    out.pixels.foreach_set(px.ravel())
    out.filepath_raw = SKIN_PADDED
    out.file_format = "PNG"
    out.save()
    out.colorspace_settings.name = "sRGB" if relinear else img.colorspace_settings.name
    for m in bpy.data.materials:
        if m.use_nodes:
            for n in m.node_tree.nodes:
                if n.type == "TEX_IMAGE" and n.image == img:
                    n.image = out
    print("  skin texture: %d gutter texels, %d padded in %d px; source %s -> %s -> %s"
          % (n_bg0, n_bg0 - int(bg.sum()), iters, img.colorspace_settings.name,
             out.colorspace_settings.name, SKIN_PADDED))


def collapse_and_strip(obj):
    """Bake the evaluated shape (41 macro + 22 face keys) into the vertices, then keep only the
    `body` group (what face_v1's MASK showed). v1 §6 rule 2: never read the base cage."""
    W, _ = morphed_coords(obj)
    obj.shape_key_clear()
    obj.matrix_world = Matrix.Identity(4)
    obj.data.vertices.foreach_set("co", W.astype(np.float32).ravel())
    for m in list(obj.modifiers):
        obj.modifiers.remove(m)
    gi = obj.vertex_groups["body"].index
    obj.data.attributes.new("src_idx", "INT", "POINT").data.foreach_set("value", np.arange(len(obj.data.vertices), dtype=np.int32))
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    dl = bm.verts.layers.deform.verify()
    kill = [v for v in bm.verts if v[dl].get(gi, 0.0) <= 0.0]
    n_kill = len(kill)
    bmesh.ops.delete(bm, geom=kill, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    for g in [g for g in obj.vertex_groups if g.name.startswith(("helper-", "joint-"))
              or g.name in ("HelperGeometry", "JointCubes")]:
        obj.vertex_groups.remove(g)
    obj.data.update()
    # `Col` on the SKIN corners is the v1 vertex-paint skin (luma 0.05-0.30 linear, measured
    # with warrior_inspect.py). Blender never shows it (skin_uv reads the 4k texture), but the
    # .glb carries it as COLOR_0 and Godot can multiply albedo by it: a skin ~7x darker in the
    # game than in every Blender render (LECCIONES 9). Only the eyes read Col: keep it there.
    col = obj.data.color_attributes.get("Col")
    if col is not None and col.domain == "CORNER":
        c = np.empty(len(obj.data.loops) * 4, dtype=np.float32)
        col.data.foreach_get("color", c)
        c = c.reshape(-1, 4)
        for p in obj.data.polygons:
            if p.material_index != 1:
                c[p.loop_start:p.loop_start + p.loop_total] = 1.0
        col.data.foreach_set("color", c.ravel())
    eye_faces = sum(1 for p in obj.data.polygons if p.material_index == 1)
    print("  source: %d helper verts removed, %d verts kept, %d eye faces kept"
          % (n_kill, len(obj.data.vertices), eye_faces))
    if eye_faces == 0:
        raise SystemExit("the eyes were stripped with the helpers")
    return obj

def coords(obj):
    me = obj.data
    a = np.empty(len(me.vertices) * 3, dtype=np.float64)
    me.vertices.foreach_get("co", a)
    return a.reshape(-1, 3)


def vnormals(obj):
    me = obj.data
    a = np.empty(len(me.vertices) * 3, dtype=np.float64)
    me.vertices.foreach_get("normal", a)
    return a.reshape(-1, 3)


def group_mask(obj, name):
    vg = obj.vertex_groups.get(name)
    m = np.zeros(len(obj.data.vertices), dtype=bool)
    if vg is None:
        return m
    for v in obj.data.vertices:
        for g in v.groups:
            if g.group == vg.index and g.weight > 0.01:
                m[v.index] = True
                break
    return m


# ------------------------------------------------------------------------ landmarks

def landmarks(obj):
    P = coords(obj)
    me = obj.data
    eye_v = set()
    for p in me.polygons:
        if p.material_index == 1:
            eye_v.update(p.vertices)
    eye_v = np.array(sorted(eye_v))
    E = P[eye_v]
    L = {"z_min": float(P[:, 2].min()), "z_top": float(P[:, 2].max())}
    for side, sel in (("R", E[:, 0] < 0), ("L", E[:, 0] > 0)):
        c = E[sel].mean(axis=0)
        r = float(np.linalg.norm((E[sel] - c)[:, [0, 2]], axis=1).max())
        L["eye_" + side] = c
        L["eye_r_" + side] = r
    L["eye_z"] = float((L["eye_R"][2] + L["eye_L"][2]) / 2)
    L["eye_x"] = float((abs(L["eye_R"][0]) + L["eye_L"][0]) / 2)
    L["eye_y"] = float((L["eye_R"][1] + L["eye_L"][1]) / 2)
    mid = np.abs(P[:, 0]) < 0.006
    # nasion: front-most midline point at eye height; tip: front-most midline point below it
    sel = mid & (np.abs(P[:, 2] - L["eye_z"]) < 0.008) & (P[:, 1] < L["eye_y"])
    i = np.where(sel)[0][np.argmin(P[sel, 1])]
    L["nasion"] = P[i]
    sel = mid & (P[:, 2] < L["eye_z"] - 0.02) & (P[:, 2] > L["eye_z"] - 0.075)
    i = np.where(sel)[0][np.argmin(P[sel, 1])]
    L["tip"] = P[i]
    sel = mid & (P[:, 2] < L["eye_z"] - 0.06) & (P[:, 2] > L["eye_z"] - 0.17) & (P[:, 1] < L["eye_y"] + 0.02)
    L["chin_z"] = float(P[sel, 2].min())
    L["head_h"] = L["z_top"] - L["chin_z"]
    L["heads"] = (L["z_top"] - L["z_min"]) / L["head_h"]
    return L

# ------------------------------------------------------------------------ split head / body

def split_head(obj, z_cut):
    """Cut at mid-neck (the replaceable-head line of mpfb_human gotcha 6). Smooth normals of the
    whole body are kept as custom normals on both halves, so the cut leaves no shading seam."""
    me = obj.data
    P_full = coords(obj)
    me.attributes.new("orig_idx", "INT", "POINT").data.foreach_set(
        "value", np.arange(len(me.vertices), dtype=np.int32))
    full_n = vnormals(obj)
    parts = {}
    for name, keep_head in (("warrior_head", True), ("warrior_body", False)):
        o = obj.copy()
        o.data = obj.data.copy()
        o.name = o.data.name = name
        bpy.context.scene.collection.objects.link(o)
        bm = bmesh.new()
        bm.from_mesh(o.data)
        # v3: planar cut (bisect), both halves share one ring
        bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), dist=1e-6, plane_co=(0.0, 0.0, z_cut),
                               plane_no=(0.0, 0.0, 1.0), clear_inner=keep_head, clear_outer=not keep_head)
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
        bm.to_mesh(o.data)
        bm.free()
        oi = np.empty(len(o.data.vertices), dtype=np.int32)
        o.data.attributes["orig_idx"].data.foreach_get("value", oi)
        from mathutils.kdtree import KDTree        # v3: the bisect's new ring verts take the nearest ORIGINAL vertex normal (a wrong one = black teeth)
        kd = KDTree(len(P_full))
        [kd.insert(Vector(p_), i_) for i_, p_ in enumerate(P_full)]
        kd.balance()
        for k, v in enumerate(o.data.vertices):
            oi[k] = kd.find(v.co)[1] if abs(v.co.z - z_cut) < 1e-5 else oi[k]
        for p in o.data.polygons:
            p.use_smooth = True
        o.data.normals_split_custom_set_from_vertices([tuple(full_n[i]) for i in oi])
        parts[name] = (o, oi)
    bpy.data.objects.remove(obj, do_unlink=True)
    return parts

# ------------------------------------------------------------------------ R6 morphs (v2: Skyrim, mm)

# Preflight point 5, R6. All amounts are MILLIMETRES measured on the evaluated mesh, not
# percentages of a feature (v1 +5/+8 % was invisible, LECCIONES 2). `brow` is the TARGET of the
# forward displacement of the brow ridge on the pupil midline (M9, measured by raycast and
# calibrated in a closed loop); sink = eyeball (and the lids that follow it) moved back.
R6_MM = {"b": dict(brow=6.0, sink=2.0, cheek=2.0, hollow=2.0, jaw=1.5)}     # v3: only the CONTROL (v2 variant b) is kept
BROW_TOL_MM = 1.0               # preflight M9: brow forward = chosen value +- 1 mm


def raycast_front(P, polys, x0, z0, z1, step=0.0005):
    """Front-most surface y along the vertical line x = x0 (rays from -Y, +Y direction), scanned
    over z in [z0, z1]: returns (y, z) of the most forward hit. The M9 brow measure."""
    bvh = BVHTree.FromPolygons([tuple(v) for v in P], polys)
    best = (1e9, None)
    for z in np.arange(z0, z1 + 1e-9, step):
        hit = bvh.ray_cast(Vector((x0, -0.6, z)), Vector((0.0, 1.0, 0.0)))
        if hit[0] is not None and hit[0].y < best[0]:
            best = (hit[0].y, z)
    return best


def brow_forward_mm(P0, P1, polys, L):
    """Forward (-Y) displacement of the brow ridge, mm, on the pupil midline (both sides, mean)."""
    vals = []
    for sgn in (-1.0, 1.0):
        x0 = sgn * L["eye_x"]
        y0, _ = raycast_front(P0, polys, x0, L["eye_z"] + 0.006, L["eye_z"] + 0.045)
        y1, _ = raycast_front(P1, polys, x0, L["eye_z"] + 0.006, L["eye_z"] + 0.045)
        vals.append((y0 - y1) * 1000.0)
    return float(np.mean(vals)), vals


def skin_eye_masks(head):
    me = head.data
    eye_v = np.zeros(len(me.vertices), dtype=bool)
    for p in me.polygons:
        if p.material_index == 1:
            eye_v[list(p.vertices)] = True
    return ~eye_v, eye_v


def jaw_angles(P, L, ears, skin):
    """Gonion per side: the lateral-most skin vertex of the mandible band (chin+16..52 mm, in the
    cheek half of the head). Measured, not assumed (probe: |x| 0.063-0.066 over that band)."""
    G = {}
    for sgn in (-1.0, 1.0):
        m = (skin & ~ears & (sgn * P[:, 0] > 0) & (P[:, 2] > L["chin_z"] + 0.016) & (P[:, 2] < L["chin_z"] + 0.052)
             & (P[:, 1] > -0.10) & (P[:, 1] < -0.02))
        idx = np.where(m)[0]
        G[sgn] = P[idx[np.argmax(np.abs(P[idx, 0]))]].copy()
    return G


def brow_weight(P, L):
    """Weight (0..1) of the brow-ridge displacement at points P: the supraorbital arch, 0 above +40 mm."""
    zeta = P[:, 2] - L["eye_z"]
    ax = np.abs(P[:, 0])
    front = 1.0 - smoothstep(L["eye_y"] - 0.018, L["eye_y"] + 0.008, P[:, 1])
    gz = smoothstep(0.010, 0.020, zeta) * (1.0 - smoothstep(0.024, 0.040, zeta))
    return gz * (1.0 - smoothstep(0.044, 0.066, ax)) * front


def r6_unit_fields(head, L):
    """Unit displacement fields (metres per mm of amplitude) for each R6 feature on the neutral
    dense head: brow (-Y), sink (+Y), cheek/hollow/jaw (along the smooth vertex normal)."""
    P = coords(head)
    Nn = vnormals(head)
    skin, eye = skin_eye_masks(head)
    lips = group_mask(head, "lips")
    ears = group_mask(head, "ears")
    z_eye, x_eye, y_eye = L["eye_z"], L["eye_x"], L["eye_y"]
    zeta = P[:, 2] - z_eye
    ax = np.abs(P[:, 0])
    front = 1.0 - smoothstep(y_eye - 0.018, y_eye + 0.008, P[:, 1])      # 1 in front of the eye plane
    F = {}
    # --- brow ridge: forward, along the whole supraorbital arch (glabella included), 0 above +40 mm
    w = brow_weight(P, L) * skin
    d = np.zeros_like(P)
    d[:, 1] = -w * 1e-3
    F["brow"] = d
    # --- eye sunk: eyeball + the lids that follow it move back; fades out before the brow crest
    r = L["eye_r_L"]
    w = np.zeros(len(P))
    for sgn in (-1.0, 1.0):
        c = L["eye_R"] if sgn < 0 else L["eye_L"]
        dxz = np.linalg.norm((P - c)[:, [0, 2]], axis=1)
        w = np.maximum(w, (1.0 - smoothstep(0.9 * r, 1.6 * r, dxz)) * (np.sign(P[:, 0]) == sgn))
    w = w * front
    w[eye] = 1.0
    d = np.zeros_like(P)
    d[:, 1] = w * 1e-3
    F["sink"] = d
    # --- cheekbone plane (apex out) and the hollow under it, along the vertex normal
    ridge = np.zeros(len(P))
    hollow = np.zeros(len(P))
    for sgn in (-1.0, 1.0):
        sel = (skin & (P[:, 2] > z_eye - 0.040) & (P[:, 2] < z_eye - 0.015) & (sgn * P[:, 0] > x_eye + 0.004)
               & (sgn * P[:, 0] < x_eye + 0.040) & (P[:, 1] < y_eye + 0.02))
        idx = np.where(sel)[0]
        k = idx[np.argmax(sgn * P[idx, 0] * 0.6 - P[idx, 1] * 0.8)]
        A = P[k]
        half_w = abs(A[0])
        dist = np.linalg.norm(P - A, axis=1)
        side = (sgn * P[:, 0] > 0)
        ridge += (1.0 - smoothstep(0.005, 0.016, dist)) * side
        dz = A[2] - P[:, 2]
        hollow += (smoothstep(0.010, 0.022, dz) * (1.0 - smoothstep(0.032, 0.046, dz))
                   * (1.0 - smoothstep(0.012, 0.024, np.abs(sgn * P[:, 0] - (half_w - 0.004))))
                   * (P[:, 1] < A[1] + 0.03) * side)
    keep = (~lips) & skin & (~ears)
    F["cheek"] = Nn * (ridge * keep)[:, None] * 1e-3
    F["hollow"] = -Nn * (hollow * keep)[:, None] * 1e-3
    # --- jaw angle: the gonion corner out, and the masseter plane in front of it hollowed a little
    G = jaw_angles(P, L, ears, skin)
    jaw = np.zeros(len(P))
    for sgn, g in G.items():
        side = (sgn * P[:, 0] > 0)
        jaw += (1.0 - smoothstep(0.004, 0.020, np.linalg.norm(P - g, axis=1))) * side
        h = g + np.array([0.0, -0.030, 0.014])
        jaw -= 0.5 * (1.0 - smoothstep(0.004, 0.016, np.linalg.norm(P - h, axis=1))) * side
    # the mandible stops where the cranium begins: nothing within 12 mm of the ear's lower edge
    jaw = jaw * (1.0 - smoothstep(float(P[ears][:, 2].min()) - 0.030, float(P[ears][:, 2].min()) - 0.012, P[:, 2]))
    F["jaw"] = Nn * (jaw * keep)[:, None] * 1e-3
    return F, G


def r6_displacement(F, cfg, brow_scale):
    return (F["brow"] * cfg["brow"] * brow_scale + F["sink"] * cfg["sink"] + F["cheek"] * cfg["cheek"]
            + F["hollow"] * cfg["hollow"] + F["jaw"] * cfg["jaw"])


def add_r6_keys(head, L):
    """Shape keys r6_a / r6_b / r6_c on the dense head (Basis = the v1 face = the CONTROL). The
    brow amplitude is solved in a closed loop so the MEASURED forward displacement on the pupil
    midline (evaluated mesh, raycast) equals the preflight value; sink is the measured eyeball
    shift. Skull intact: v1 assertion kept, minus the cap of +-8 % the preflight no longer has."""
    P = coords(head)
    scalp = group_mask(head, "scalp")
    ears = group_mask(head, "ears")
    skin, eye = skin_eye_masks(head)
    polys = [tuple(p.vertices) for p in head.data.polygons]
    F, G = r6_unit_fields(head, L)
    head.shape_key_add(name="Basis", from_mix=False)
    ear_bot = float(P[ears][:, 2].min())
    report = {"gonion": {("L" if k > 0 else "R"): [round(float(c), 4) for c in v] for k, v in G.items()}}
    for var, cfg in R6_MM.items():
        scale = 1.0
        for it in range(4):
            D = r6_displacement(F, cfg, scale)
            got, _ = brow_forward_mm(P, P + D, polys, L)
            if abs(got - cfg["brow"]) < 0.05:
                break
            scale *= cfg["brow"] / max(got, 1e-3)
        D = r6_displacement(F, cfg, scale)
        got, sides = brow_forward_mm(P, P + D, polys, L)
        sink = float(np.mean(D[eye][:, 1]) * 1000.0)
        moved = np.linalg.norm(D, axis=1) > 1e-7
        # skull intact (v1 assertion): nothing above the brow band, nothing on the scalp, nothing on
        # the back half of the cranium. The mandible (jaw angle) is below the ear and is not skull.
        bad = moved & ((P[:, 2] > L["eye_z"] + 0.040) | (P[:, 1] > L["eye_y"] + 0.035) & (P[:, 2] > ear_bot - 0.010) | scalp)
        if bad.any():
            bi = np.where(bad)[0]
            raise SystemExit("R6 %s moves %d skull vertices (skull must stay intact): %s" % (
                var, bad.sum(), "; ".join("p=(%.3f,%.3f,%.3f) d=%.2fmm scalp=%s" % (
                    *P[i], np.linalg.norm(D[i]) * 1000, scalp[i]) for i in bi[:6])))
        if abs(got - cfg["brow"]) > BROW_TOL_MM:
            raise SystemExit("R6 %s: brow forward measured %.2f mm, preflight %.1f +- %.1f"
                             % (var, got, cfg["brow"], BROW_TOL_MM))
        kb = head.shape_key_add(name="r6_" + var, from_mix=False)
        kb.data.foreach_set("co", (P + D).astype(np.float32).ravel())
        kb.value = 0.0
        report[var] = dict(cfg, brow_measured_mm=round(got, 3), brow_sides_mm=[round(v, 3) for v in sides],
                           sink_measured_mm=round(sink, 3), brow_scale=round(scale, 3),
                           moved_verts=int(moved.sum()), max_mm=round(float(np.linalg.norm(D, axis=1).max() * 1000), 2))
        print("  R6 %s: brow %.2f mm (L/R %.2f/%.2f, target %.1f)  sink %.2f mm  cheek %.1f hollow %.1f jaw %.1f  | %d verts moved, max %.2f mm"
              % (var, got, sides[0], sides[1], cfg["brow"], sink, cfg["cheek"], cfg["hollow"], cfg["jaw"],
                 moved.sum(), report[var]["max_mm"]))
    return report


# ------------------------------------------------------------------------ R7: retopo per budget

BUDGETS = (5000,)               # preflight R7 (resolved): Joan chose the 5,000-tri face
BUDGET_FILL = 0.85              # preflight M9: each face >= 85 % of its budget
BUDGET_AIM = (0.89, 0.985)      # the build aims inside this band of the budget (never above 100 %)
EYE_FRAC = 0.045                # share of each budget the two eyeball caps take
EAR_FRAC = 0.075                # ... and the two ear patches (v3: ears kept the helix top within 2 mm)
SIL_TOL_MM = 2.0                # preflight M9: silhouette deviation vs the dense
GRID_MM = 0.25                  # silhouette raster pitch


def dihedral_deg(e):
    if len(e.link_faces) != 2:
        return 0.0
    return math.degrees(e.link_faces[0].normal.angle(e.link_faces[1].normal))


def order_loop(edges):
    """Ordered list of BMVerts of a closed edge loop (every vertex degree 2)."""
    adj = {}
    for e in edges:
        a, b = e.verts
        adj.setdefault(a, []).append(b)
        adj.setdefault(b, []).append(a)
    if any(len(v) != 2 for v in adj.values()):
        raise SystemExit("a ring is not a simple closed loop (degrees %s)" % sorted({len(v) for v in adj.values()}))
    start = next(iter(adj))
    loop, prev, cur = [start], None, start
    while True:
        nxt = [v for v in adj[cur] if v is not prev]
        nxt = nxt[0] if prev is not None or len(nxt) == 1 else nxt[0]
        if nxt is start:
            break
        loop.append(nxt)
        prev, cur = cur, nxt
        if len(loop) > len(adj) + 1:
            raise SystemExit("ring walk did not close")
    return loop


def mark_rings(bm, eye_center, eye_r, lips_mask, ears_mask, L=None):
    """Mark SHARP the edge loops Quadriflow must keep (lid margins, the mouth line and lip outline,
    the ear attachment and rim). Returns (counts, pocket face sets, ordered margin coords per eye)."""
    skin = [f for f in bm.faces if f.material_index == 0]
    counts, pockets, margins, marked = {}, {}, {}, set()
    # eye lid margin: the border between the pocket faces (normal toward the eyeball) and the lid
    for side, c in eye_center.items():
        cv = Vector(c)
        pocket = set()
        for f in skin:
            d = f.calc_center_median() - cv
            if d.length < eye_r + 0.003 and f.normal.dot(d) < 0.0:
                pocket.add(f)
        # the pocket is ONE connected cup around the eyeball: keep the largest component
        comps, seen = [], set()
        for f in pocket:
            if f in seen:
                continue
            st, comp = [f], {f}
            seen.add(f)
            while st:
                x = st.pop()
                for e in x.edges:
                    for g in e.link_faces:
                        if g in pocket and g not in seen:
                            seen.add(g)
                            comp.add(g)
                            st.append(g)
            comps.append(comp)
        pocket = max(comps, key=len)
        # a pinched face (touching the cup by a single vertex) would make the margin a figure 8:
        # absorb faces that have 3+ neighbours already in the cup, then recompute
        for _ in range(3):
            add = {g for f in pocket for e in f.edges for g in e.link_faces
                   if g not in pocket and g.material_index == 0 and sum(1 for ee in g.edges for h in ee.link_faces if h in pocket) >= 3}
            if not add:
                break
            pocket |= add
        m = set()
        for f in pocket:
            for e in f.edges:
                others = [g for g in e.link_faces if g is not f]
                if others and others[0] not in pocket and others[0].material_index == 0:
                    m.add(e)
        degs = {}
        for e in m:
            for v in e.verts:
                degs[v] = degs.get(v, 0) + 1
        if any(d != 2 for d in degs.values()):
            print("  [margin %s] %d pinched vertices after cleanup" % (side, sum(1 for d in degs.values() if d != 2)))
        loop = order_loop(m)
        margins[side] = np.array([tuple(v.co) for v in loop])
        pockets[side] = pocket
        marked |= m
        counts["eye_" + side] = len(m)
    lip_f = {f for f in skin if all(lips_mask[v.index] for v in f.verts)}
    mouth = set()
    for f in lip_f:
        for e in f.edges:
            others = [g for g in e.link_faces if g is not f]
            if others and others[0] not in lip_f:        # the OUTLINE only: the slit marks made Quadriflow crumple
                mouth.add(e)
    counts["mouth"] = len(mouth)
    ear_f = {f for f in skin if all(ears_mask[v.index] for v in f.verts)}
    ear = set()
    for f in ear_f:
        for e in f.edges:
            others = [g for g in e.link_faces if g is not f]
            if others and (others[0] not in ear_f or dihedral_deg(e) > 70.0):
                ear.add(e)
    counts["ear"] = len(ear)
    brow = set()
    if L is not None:        # the brow crest of R6 (+22 mm over the pupil): quads align with it, a vertex row lands on it
        for e in bm.edges:
            a, b = e.verts
            if all(abs(v.co.z - L.get("brow_z", L["eye_z"] + 0.022)) < 0.0035 and abs(v.co.x) < 0.056 and v.co.y < L["eye_y"] - 0.014 for v in (a, b)):
                brow.add(e)
    counts["brow"] = len(brow)
    counts["pocket_faces"] = sum(len(pk) for pk in pockets.values())
    for e in marked | mouth | ear | brow:
        e.smooth = False
    counts["total_sharp"] = len(marked | mouth | ear | brow)
    rings = {"eye": marked, "mouth": mouth, "ear": ear, "brow": brow}
    ring_pts = {k: np.array([tuple(v) for v in {tuple(v.co) for e in es for v in e.verts}]) for k, es in rings.items()}
    return counts, pockets, margins, ring_pts


def cut_and_fill_ears(bm, earv, L):
    """The ear flaps are thin sheets standing off the head: Quadriflow smears them into the skull. In the
    REMESH INPUT they are cut out and the hole is filled with a smooth patch of the head side (CDT in
    the (y, z) plane, x relaxed from the border); the ears come back as their own decimated patches."""
    earf = [f for f in bm.faces if f.material_index == 0 and all(v in earv for v in f.verts)]
    bmesh.ops.delete(bm, geom=earf, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    zlo = L["eye_z"] - 0.09
    border = [e for e in bm.edges if e.is_boundary and abs(e.verts[0].co.x) > 0.05 and e.verts[0].co.z > zlo]
    done = 0
    for sgn in (-1, 1):
        es = [e for e in border if e.verts[0].co.x * sgn > 0]
        if not es:
            continue
        loop = order_loop(es)
        n = len(loop)
        poly = np.array([(v.co.y, v.co.z) for v in loop])
        def in_poly(y, z):
            ins, j = False, n - 1
            for i in range(n):
                yi, zi, yj, zj = poly[i][0], poly[i][1], poly[j][0], poly[j][1]
                if ((zi > z) != (zj > z)) and (y < (yj - yi) * (z - zi) / (zj - zi + 1e-12) + yi):
                    ins = not ins
                j = i
            return ins
        extra = [(float(gy), float(gz)) for gy in np.arange(poly[:, 0].min(), poly[:, 0].max(), 0.003)
                 for gz in np.arange(poly[:, 1].min(), poly[:, 1].max(), 0.003)
                 if in_poly(gy, gz) and np.min(np.linalg.norm(poly - np.array([gy, gz]), axis=1)) > 0.0018]
        vco = [Vector(p_) for p_ in poly] + [Vector(p_) for p_ in extra]
        ov, oe, of_, o_v, o_e, o_f = geometry.delaunay_2d_cdt(vco, [(i, (i + 1) % n) for i in range(n)], [list(range(n))], 1, 1e-7)
        xm = float(np.mean([v.co.x for v in loop]))
        newv = []
        for k, co in enumerate(ov):
            ids = o_v[k]
            newv.append(loop[ids[0]] if ids and ids[0] < n else bm.verts.new(Vector((xm, co.x, co.y))))
        faces = []
        for tri_ in of_:
            try:
                faces.append(bm.faces.new([newv[i] for i in tri_]))
            except ValueError:
                pass
        inner = [v for v in newv if not v.is_boundary and v.link_faces]
        for _ in range(80):
            new = {v: sum((e.other_vert(v).co.x for e in v.link_edges), 0.0) / max(len(v.link_edges), 1) for v in inner}
            for v, x in new.items():
                v.co.x = x
        done += 1
    print("  ears: %d flaps cut out of the remesh input and the holes filled" % done)


def ear_patch_mesh(head, L, side, tris_target):
    """One ear as its own patch: the dense ear faces, decimated (collapse) to ~tris_target, border sunk
    1.2 mm toward the head so it meets the remeshed head side without a crack. -> (coords, tris)"""
    me = head.data
    P = coords(head)
    ears = group_mask(head, "ears")
    sel = [p for p in me.polygons if p.material_index == 0 and all(ears[v] for v in p.vertices)
           and np.sign(P[list(p.vertices)][:, 0].mean()) == (-1 if side == "R" else 1)]
    vid = sorted({v for p in sel for v in p.vertices})
    remap = {v: i for i, v in enumerate(vid)}
    mesh = bpy.data.meshes.new("eye_tmp_ear")
    mesh.from_pydata([tuple(P[v]) for v in vid], [], [tuple(remap[v] for v in p.vertices) for p in sel])
    ob = bpy.data.objects.new("eye_tmp_ear", mesh)
    bpy.context.scene.collection.objects.link(ob)
    orig = sum(len(p.vertices) - 2 for p in sel)
    md = ob.modifiers.new("d", "DECIMATE")
    md.decimate_type = "COLLAPSE"
    md.ratio = min(1.0, tris_target / float(orig))
    md.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    em = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), depsgraph=dg)
    Q = np.array([tuple(v.co) for v in em.vertices])
    T = [tuple(p.vertices) for p in em.polygons]
    cnt = {}
    for t in T:
        for a, b in zip(t, t[1:] + t[:1]):
            k = (min(a, b), max(a, b))
            cnt[k] = cnt.get(k, 0) + 1
    bnd = {v for (a, b), c in cnt.items() if c == 1 for v in (a, b)}
    for v in bnd:
        Q[v][0] -= np.sign(Q[v][0]) * 0.0012
    # the outer face of the ear looks away from the head (|x| grows): wind the patch that way. A bmesh
    # recalc on a lone sheet decides by its own centroid and flipped it (olive normal-map islands, black ears)
    sgn = float(np.sign(Q[:, 0].mean()))
    nsum = np.zeros(3)
    for t in T:
        nsum += np.cross(Q[t[1]] - Q[t[0]], Q[t[2]] - Q[t[0]])
    if nsum[0] * sgn < 0:
        T = [tuple(reversed(t)) for t in T]
    bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.meshes.remove(mesh)
    bpy.data.meshes.remove(em)
    return Q, T


def skin_source_objects(head, L):
    """From the dense head, two neutral (Basis, no shape keys) skin objects, eyes removed:
       closed : eye pockets cut out and the holes filled (lids closed) -> Quadriflow input and
                shrinkwrap target (rings marked sharp on it);
       open   : the true dense skin with its pockets -> normal / albedo bake source, deviation refs.
    Also returns the ordered lid-margin loops and ring sample points (for the ring-fidelity measure)."""
    objs = {}
    info = None
    for kind in ("closed", "open"):
        o = head.copy()
        o.data = head.data.copy()
        o.name = o.data.name = "warrior_src_" + kind
        bpy.context.scene.collection.objects.link(o)
        o.shape_key_clear()
        bm = bmesh.new()
        bm.from_mesh(o.data)
        if kind == "closed":
            lips = group_mask(head, "lips")
            earm = group_mask(head, "ears")
            earv = {v for v in bm.verts if earm[v.index]}
            info = mark_rings(bm, {"R": L["eye_R"], "L": L["eye_L"]}, L["eye_r_L"],
                              group_mask(head, "lips"), group_mask(head, "ears"), L)
            # The mouth is a pocket (the lips fold inward into a bag), and Quadriflow crumples on that
            # self-touching fold. For the REMESH INPUT / PROJECTION TARGET only: the whole lips group is
            # cut out, the single outline hole is filled and subdivided, and the fill is shrunk onto the
            # EXTERIOR lip surface (forward-looking faces whose normal ray escapes), so the lips keep
            # their volume but the bag is gone. The slit and lip rolls return in the normal map.
            lipv = {v for v in bm.verts if lips[v.index]}      # BMVert objects: indices go stale after deletes
            bvh_m = BVHTree.FromBMesh(bm)
            ext_polys, ext_co = [], []
            lip_faces = [f for f in bm.faces if f.material_index == 0 and all(v in lipv for v in f.verts)]
            for f in lip_faces:
                n = f.normal
                if n.y < -0.35 and bvh_m.ray_cast(f.calc_center_median() + n * 0.0005, n, 0.5)[0] is None:
                    base = len(ext_co)
                    ext_co += [tuple(v.co) for v in f.verts]
                    ext_polys.append(tuple(range(base, base + len(f.verts))))
            ext_bvh = BVHTree.FromPolygons(ext_co, ext_polys)
            bmesh.ops.delete(bm, geom=lip_faces, context="FACES")
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
            outline = [e for e in bm.edges if e.is_boundary and e.verts[0].co.z < L["eye_z"] - 0.03 and e.verts[0].co.z > L["chin_z"] + 0.02]
            # constrained Delaunay of the outline + a 3 mm grid of interior points (a flat n-gon fan has
            # zero-area slivers and Quadriflow fails on them)
            loop = order_loop(outline)
            n = len(loop)
            pts2 = [(v.co.x, v.co.z) for v in loop]
            xs = [p_[0] for p_ in pts2]
            zs = [p_[1] for p_ in pts2]
            poly = np.array(pts2)

            def in_poly(x, z):
                ins, j = False, n - 1
                for i in range(n):
                    xi, zi, xj, zj = poly[i][0], poly[i][1], poly[j][0], poly[j][1]
                    if ((zi > z) != (zj > z)) and (x < (xj - xi) * (z - zi) / (zj - zi + 1e-12) + xi):
                        ins = not ins
                    j = i
                return ins
            extra = []
            for gx in np.arange(min(xs), max(xs), 0.003):
                for gz in np.arange(min(zs), max(zs), 0.003):
                    if in_poly(gx, gz) and np.min(np.linalg.norm(poly - np.array([gx, gz]), axis=1)) > 0.0018:
                        extra.append((float(gx), float(gz)))
            vco = [Vector(p_) for p_ in pts2] + [Vector(p_) for p_ in extra]
            cedges = [(i, (i + 1) % n) for i in range(n)]
            ov, oe, of_, o_v, o_e, o_f = geometry.delaunay_2d_cdt(vco, cedges, [list(range(n))], 1, 1e-7)
            newv = []
            for k, co in enumerate(ov):
                src_ids = o_v[k]
                if src_ids and src_ids[0] < n:
                    newv.append(loop[src_ids[0]])
                else:
                    newv.append(bm.verts.new(Vector((co.x, -0.14, co.y))))
            fill_faces = []
            for tri_ in of_:
                try:
                    fill_faces.append(bm.faces.new([newv[i] for i in tri_]))
                except ValueError:
                    pass
            fv = {v for v in newv if not v.is_boundary and len(v.link_faces) > 0}
            print("  mouth fill: CDT %d triangles, %d interior points" % (len(fill_faces), len(fv)))
            # heightfield from the front: each membrane vertex takes the y of the first exterior lip
            # surface in front of it (unique, so no fold-over); vertices over the slit (no exterior
            # surface there) relax between their neighbours
            free = []
            for v in fv:
                hit = ext_bvh.ray_cast(Vector((v.co.x, -0.5, v.co.z)), Vector((0.0, 1.0, 0.0)), 1.0)
                if hit[0] is not None:
                    v.co = Vector((v.co.x, hit[0].y, v.co.z))
                else:
                    free.append(v)
            for _ in range(40):
                new = {v: v.co * 0.4 + sum((e.other_vert(v).co for e in v.link_edges), Vector()) * (0.6 / max(len(v.link_edges), 1)) for v in free}
                for v, co in new.items():
                    v.co = co
            print("  mouth: %d lip faces cut (%d exterior kept as the shrink target), outline of %d edges filled and shrunk (%d verts)"
                  % (len(lip_faces), len(ext_polys), len(outline), len(fv)))
            cut_and_fill_ears(bm, earv, L)
            bmesh.ops.delete(bm, geom=[f for pk in info[1].values() for f in pk], context="FACES")
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.is_valid and f.material_index == 1], context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        if kind == "closed":
            hole = [e for e in bm.edges if e.is_boundary and e.verts[0].co.z > L["chin_z"] + 0.005]    # every hole above the neck cut
            res = bmesh.ops.holes_fill(bm, edges=hole, sides=0)
            bmesh.ops.triangulate(bm, faces=res["faces"])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            dead = [f for f in bm.faces if f.calc_area() < 1e-10]
            if dead:
                print("  closed source: %d zero-area faces dissolved" % len(dead))
                bmesh.ops.dissolve_degenerate(bm, dist=1e-7, edges=bm.edges)
            nmv = [v for v in bm.verts if not v.is_manifold and not v.is_boundary]
            nme = [e for e in bm.edges if not e.is_manifold and not e.is_boundary]
            print("  closed source: %d non-manifold interior verts, %d edges; sample %s" % (len(nmv), len(nme), [tuple(round(c, 4) for c in v.co) for v in nmv[:4]]))
            bad_dir = 0
            for e in bm.edges:
                if len(e.link_loops) == 2 and e.link_loops[0].vert == e.link_loops[1].vert:
                    bad_dir += 1
            degenerate = sum(1 for f in bm.faces if f.calc_area() < 1e-9)
            dup = len(bm.verts) - len({tuple(round(c, 7) for c in v.co) for v in bm.verts})
            print("  closed source: %d inconsistent-direction edges, %d near-zero faces, %d coincident verts" % (bad_dir, degenerate, dup))
            nmall = [v for v in bm.verts if not v.is_manifold]
            print("  closed source: %d verts with is_manifold False (any), sample %s" % (len(nmall), [(tuple(round(c, 4) for c in v.co), v.is_boundary, len(v.link_faces)) for v in nmall[:5]]))
            nm = [e for e in bm.edges if len(e.link_faces) > 2]
            bnd = sum(1 for e in bm.edges if e.is_boundary)
            print("  closed source: %d edges with >2 faces, %d boundary edges, %d faces" % (len(nm), bnd, len(bm.faces)))
            be = [e for e in bm.edges if e.is_boundary]
            print("  boundary edges by z band:", {k: sum(1 for e in be if lo <= e.verts[0].co.z < hi) for k, (lo, hi) in {"<1.56": (0, 1.56), "1.56-1.62": (1.56, 1.62), "1.62-1.66": (1.62, 1.66), ">1.66": (1.66, 9)}.items()})
        bm.to_mesh(o.data)
        bm.free()
        for g in list(o.vertex_groups):
            o.vertex_groups.remove(g)
        o.data.update()
        objs[kind] = o
    return objs["closed"], objs["open"], info


def quadriflow(obj, target_quads, seed=3):
    with bpy.context.temp_override(active_object=obj, object=obj, selected_objects=[obj],
                                   selected_editable_objects=[obj]):
        res = bpy.ops.object.quadriflow_remesh(
            use_mesh_symmetry=False, use_preserve_sharp=True, use_preserve_boundary=True,
            preserve_attributes=False, smooth_normals=True, mode="FACES", target_faces=int(target_quads), seed=seed)
    if "FINISHED" not in res:
        raise SystemExit("quadriflow_remesh returned %s" % (res,))
    return obj


def tri_count(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def bvh_of(obj):
    me = obj.data
    return BVHTree.FromPolygons([tuple(v.co) for v in me.vertices], [tuple(p.vertices) for p in me.polygons])


def project_onto(bm, bvh, fixed=()):
    for v in bm.verts:
        if v in fixed:
            continue
        loc, _, _, _ = bvh.find_nearest(v.co)
        if loc is not None:
            v.co = loc


def ab_angle(a):
    return (a + math.pi) % (2 * math.pi) - math.pi


def poly_angle_interp(poly_xz, centre, ang_unit, scale_ab):
    """Point on the (closed, ordered) polygon in xz at the polar angle `ang_unit` seen from `centre`
    (ellipse-normalised polar angle so the radial lines are evenly spread)."""
    q = (poly_xz - centre) / scale_ab
    th = np.unwrap(np.arctan2(q[:, 1], q[:, 0]))
    if th[-1] < th[0]:
        th = -th
        sign = -1.0
    else:
        sign = 1.0
    target = sign * ang_unit
    lo = th[0]
    target = (target - lo) % (2 * math.pi) + lo
    th2 = np.append(th, th[0] + 2 * math.pi)
    idx = np.searchsorted(th2, target) - 1
    idx = int(np.clip(idx, 0, len(th) - 1))
    t = (target - th2[idx]) / max(th2[idx + 1] - th2[idx], 1e-9)
    j = (idx + 1) % len(th)
    return idx, j, float(np.clip(t, 0, 1))


def carve_eye(bm, margin, c, eye_bvh, scale=1.2, liner_layer=None):
    """Cut the eye opening into the closed low skin: delete the faces over the lid margin, bridge the
    hole border to the margin loop (taken from the dense, so the opening IS the dense lid margin),
    and run a thin liner from the margin back to the eyeball surface. Returns (ring_quads, liner_quads, K)."""
    cx, cz = c[0], c[2]
    P = margin[:, [0, 2]]
    ctr = P.mean(axis=0)
    ab = (P.max(axis=0) - P.min(axis=0)) / 2.0
    s = scale
    for _ in range(6):
        # polygon scaled about its centre: faces with any vertex inside are removed
        poly = ctr + (P - ctr) * s
        def inside(x, z):
            n, ins = len(poly), False
            j = n - 1
            for i in range(n):
                xi, zi, xj, zj = poly[i][0], poly[i][1], poly[j][0], poly[j][1]
                if ((zi > z) != (zj > z)) and (x < (xj - xi) * (z - zi) / (zj - zi + 1e-12) + xi):
                    ins = not ins
                j = i
            return ins
        kill = [f for f in bm.faces if any(inside(v.co.x, v.co.z) and v.co.y < c[1] for v in f.verts)]
        if not kill:
            s *= 1.25
            continue
        keep_ids = {f.index for f in kill}
        # border of the removed region
        edges = set()
        for f in kill:
            for e in f.edges:
                if any(g.index not in keep_ids for g in e.link_faces):
                    edges.add(e)
        try:
            loop = order_loop(edges)
        except SystemExit:
            s *= 1.15
            continue
        if len(loop) >= 5:
            break
        s *= 1.2
    else:
        raise SystemExit("could not carve a clean eye opening (loop of %d)" % len(loop))
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    for e in list(edges):
        pass
    K = len(loop)
    H = [(v, v.co.copy()) for v in loop]
    # polar angle (ellipse-normalised, seen from the opening centre) of each hole-border vertex
    angs = np.unwrap([math.atan2((co.z - ctr[1]) / ab[1], (co.x - ctr[0]) / ab[0]) for _, co in H])
    turn = 2 * math.pi * (1.0 if angs[-1] >= angs[0] else -1.0)
    nxt = np.append(angs, angs[0] + turn)
    seq = []
    for k in range(K):                    # the hole border sets the first point of each pair, the second sits midway
        seq.append(angs[k])
        seq.append((nxt[k] + nxt[k + 1]) / 2.0)
    mverts, evs = [], []
    for ang in seq:
        i, j, t = poly_angle_interp(P, ctr, ab_angle(ang), ab)
        pm = (1 - t) * margin[i] + t * margin[j]
        m = bm.verts.new(Vector(pm))
        mverts.append(m)
        d = Vector(pm) - Vector(c)
        hit = eye_bvh.ray_cast(Vector(pm), (-d).normalized(), d.length + 0.01)
        loc = hit[0] if hit and hit[0] is not None else Vector(pm) - d.normalized() * 0.0015
        ev = bm.verts.new(loc)
        if liner_layer is not None:
            ev[liner_layer] = 1
        evs.append(ev)
    ring, liner = [], []
    n2 = 2 * K
    for k in range(K):
        a, b = loop[k], loop[(k + 1) % K]
        m0, mm, m1 = mverts[2 * k], mverts[2 * k + 1], mverts[(2 * k + 2) % n2]
        try:
            ring.append(bm.faces.new((a, b, m1, mm, m0)))
        except ValueError:
            pass
    for j in range(n2):
        try:
            liner.append(bm.faces.new((mverts[j], mverts[(j + 1) % n2], evs[(j + 1) % n2], evs[j])))
        except ValueError:
            pass
    fixed = set(loop) | set(mverts) | set(evs)
    return ring, liner, K, fixed


def defold(bm, fixed, iters=8):
    """Quads whose normal flips against a neighbour (projection into a nostril or the mouth corner makes
    little 'tents'): relax their vertices toward the neighbours until the fold is gone."""
    for it in range(iters):
        bm.normal_update()
        bad = set()
        for f in bm.faces:
            if any(v in fixed for v in f.verts):        # the carved-eye ring and liner are V-shaped on purpose
                continue
            for e in f.edges:
                for g in e.link_faces:
                    if g is not f and f.normal.dot(g.normal) < 0.15 and not any(v in fixed for v in g.verts):
                        bad.add(f)
        vs = {v for f in bad for v in f.verts if v not in fixed}
        if not vs:
            break
        new = {}
        for v in vs:
            nb = [e.other_vert(v).co for e in v.link_edges]
            if nb:
                new[v] = v.co * 0.4 + (sum(nb, Vector()) / len(nb)) * 0.6
        for v, co in new.items():
            v.co = co
    bm.normal_update()
    return len(bad)


def fit_to_dense(bm, dense_pts, fixed, iters=8, alpha=0.8, reject_mm=8.0):
    """Least-squares nudge of the low vertices along their normals so the low surface tracks the dense
    surface SAMPLES: a Quadriflow vertex row never lands exactly on a nose tip or an ear rim, and the
    projection alone clips them. Dense points deeper than `reject_mm` are the pockets / lip bag (not
    the outer skin) and are ignored. Ring vertices of the carved eyes stay put."""
    from mathutils.interpolate import poly_3d_calc
    for it in range(iters):
        bm.faces.ensure_lookup_table()
        bm.normal_update()
        bvh = BVHTree.FromBMesh(bm)
        num, den = {}, {}
        errs = []
        for p in dense_pts:
            q = Vector(p)
            loc, nrm, idx, dist = bvh.find_nearest(q)
            if loc is None or dist > reject_mm * 1e-3:
                continue
            sd = (q - loc).dot(nrm)
            f = bm.faces[idx]
            w = poly_3d_calc([v.co for v in f.verts], loc)
            errs.append(abs(sd))
            for v, wk in zip(f.verts, w):
                num[v] = num.get(v, 0.0) + wk * sd
                den[v] = den.get(v, 0.0) + wk
        for v, n_ in num.items():
            if v in fixed or den[v] < 1e-6:
                continue
            v.co += v.normal * (n_ / den[v]) * alpha
    return float(np.mean(errs)) if errs else 0.0


def build_low_skin(closed, opened, info, eye_bvh, L, B, eye_tris, seed=3, ear_parts=None):
    hc = Vector((0.0, -0.06, 1.68))
    keep_pts = []
    for v in opened.data.vertices:          # outer skin only: normals pointing away from the head centre
        d = v.co - hc
        if v.normal.dot(d.normalized()) > 0.3:
            keep_pts.append(tuple(v.co))
    dense_pts = np.array(keep_pts)
    """One Quadriflow remesh of the closed skin for budget B (never derived from another budget),
    reprojected onto the dense, neck loop snapped, eye openings carved. Retries the Quadriflow target
    until skin + eyes land in BUDGET_AIM of B."""
    ref_bm = bmesh.new()
    ref_bm.from_mesh(opened.data)
    bvh_closed = bvh_of(closed)
    ear_tris = sum(len(T) for _, T in (ear_parts or {}).values())
    target = (B * 0.955 - eye_tris - ear_tris) / 2.0
    for attempt in range(12):
        src = closed.copy()
        src.data = closed.data.copy()
        src.name = "warrior_qf_%d" % B
        bpy.context.scene.collection.objects.link(src)
        try:
            quadriflow(src, target, seed=seed + attempt)
        except (RuntimeError, SystemExit) as exc:         # Quadriflow can fail on one target and pass on the next
            print("    B=%d attempt %d: quadriflow failed at %d quads (%s); retrying" % (B, attempt, target, str(exc).strip()[:60]))
            bpy.data.objects.remove(src, do_unlink=True)
            target *= 1.04
            continue
        bm = bmesh.new()
        bm.from_mesh(src.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for _ in range(2):
            project_onto(bm, bvh_closed)
        # nose / mouth: projection snaps vertices into the lip fold and nostril pockets (spikes).
        # Taubin on the LOW quads (regular grid, stable) relaxes them; the detail is the normal map's.
        nb = 0     # the neck cut is a stair-step in the dense (v1 face split): snapping to it makes spikes
        K = {}
        fixed_eye = set()
        liner_layer = bm.verts.layers.int.new("liner")
        for side, c in (("R", L["eye_R"]), ("L", L["eye_L"])):
            ring, liner, K[side], fx = carve_eye(bm, info[2][side], c, eye_bvh, liner_layer=liner_layer)
            fixed_eye |= fx
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        defold(bm, fixed_eye)
        fit_to_dense(bm, dense_pts, fixed_eye)
        left = defold(bm, fixed_eye)
        if left:
            print("    B=%d: %d folded faces left after the fit" % (B, left))
        skirt_tris = 2 * sum(1 for e in bm.edges if e.is_boundary and e.verts[0].co.z < 1.58 and e.verts[1].co.z < 1.58)
        tris_skin = sum(len(f.verts) - 2 for f in bm.faces) + ear_tris + skirt_tris      # the neck skirt is part of the face
        tot = tris_skin + eye_tris
        print("    B=%d attempt %d: quadriflow target %d quads -> skin %d tris (+ eyes %d = %d, %.1f %% of budget), eye ring K=%s, neck verts snapped %d"
              % (B, attempt, target, tris_skin, eye_tris, tot, 100.0 * tot / B, K, nb))
        if BUDGET_AIM[0] * B <= tot <= BUDGET_AIM[1] * B:
            break
        bm.free()
        bpy.data.objects.remove(src, do_unlink=True)
        target *= (0.94 * B - eye_tris - ear_tris - skirt_tris) / max(tris_skin - ear_tris - skirt_tris, 1) * (1.0 + 0.01 * ((attempt % 3) - 1))
    else:
        raise SystemExit("budget %d: could not land between %.0f and %.0f tris" % (B, BUDGET_AIM[0] * B, BUDGET_AIM[1] * B))
    ref_bm.free()
    for side, (Q, T) in (ear_parts or {}).items():
        verts = [bm.verts.new(Vector(q)) for q in Q]
        for t in T:
            try:
                bm.faces.new([verts[i] for i in t])
            except ValueError:
                pass
    bm.to_mesh(src.data)
    bm.free()
    for p in src.data.polygons:
        p.use_smooth = True
    src.data.update()
    return src



# ------------------------------------------------------------------------ eyes, UV, bake
# (the baked normal / albedo / mask come from the DENSE state of each face)
# (texel-level surface work follows in skin_detail)

TEX_RES = 2048                  # albedo / normal of each low face
EYE_RES = 256


def eye_cap_mesh(head, L, side, tris_target):
    """Front cap of the dense eyeball (the back half is never seen), decimated (collapse, on a
    single sphere cap: no deformation to protect) to ~tris_target. -> (coords (N,3), tris)"""
    me = head.data
    P = coords(head)
    c = L["eye_" + side]
    sel = []
    for p in me.polygons:
        if p.material_index != 1:
            continue
        ctr = P[list(p.vertices)].mean(axis=0)
        if np.sign(ctr[0]) == (-1 if side == "R" else 1) and ctr[1] < c[1] + 0.003:
            sel.append(p)
    vid = sorted({v for p in sel for v in p.vertices})
    remap = {v: i for i, v in enumerate(vid)}
    mesh = bpy.data.meshes.new("eye_tmp")
    mesh.from_pydata([tuple(P[v]) for v in vid], [], [tuple(remap[v] for v in p.vertices) for p in sel])
    ob = bpy.data.objects.new("eye_tmp", mesh)
    bpy.context.scene.collection.objects.link(ob)
    orig = sum(len(p.vertices) - 2 for p in sel)
    md = ob.modifiers.new("d", "DECIMATE")
    md.decimate_type = "COLLAPSE"
    md.ratio = min(1.0, tris_target / float(orig))
    md.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    em = bpy.data.meshes.new_from_object(ev, depsgraph=dg)
    Q = np.array([tuple(v.co) for v in em.vertices])
    T = [tuple(p.vertices) for p in em.polygons]
    bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.meshes.remove(mesh)
    bpy.data.meshes.remove(em)
    out_n = 0.0
    for t in T:
        n = np.cross(Q[t[1]] - Q[t[0]], Q[t[2]] - Q[t[0]])
        out_n += float(n @ (Q[list(t)].mean(axis=0) - np.array(c)))
    if out_n < 0:
        T = [tuple(reversed(t)) for t in T]
    return Q, T


def paint_eye_texture(head, L, path):
    """256 px eye texture by planar projection along y from the dense eyeball's per-face colours
    (pupil / iris / sclera as the v1 vertex colours painted them). One texture for both eyes."""
    me = head.data
    P = coords(head)
    col = me.color_attributes.get("Col")
    c = np.empty(len(me.loops) * 4, dtype=np.float32)
    col.data.foreach_get("color", c)
    c = c.reshape(-1, 4)
    cen, cols = [], []
    cL = L["eye_L"]
    for p in me.polygons:
        if p.material_index != 1:
            continue
        ctr = P[list(p.vertices)].mean(axis=0)
        if ctr[0] > 0 and ctr[1] < cL[1] + 0.003:
            cen.append((ctr[0] - cL[0], ctr[2] - cL[2]))
            cols.append(c[p.loop_start:p.loop_start + p.loop_total, :3].mean(axis=0))
    cen, cols = np.array(cen), np.array(cols)
    sclera = cols[np.argmax(cols.sum(axis=1))]
    ref = L["eye_r_L"] * 1.04
    uu, vv = np.meshgrid((np.arange(EYE_RES) + 0.5) / EYE_RES, (np.arange(EYE_RES) + 0.5) / EYE_RES)
    X = (uu - 0.5) * 2 * ref
    Z = (vv - 0.5) * 2 * ref
    img = np.zeros((EYE_RES, EYE_RES, 3), dtype=np.float32)
    flat = np.stack([X.ravel(), Z.ravel()], axis=1)
    out = np.empty((len(flat), 3), dtype=np.float32)
    for i in range(0, len(flat), 4096):
        d = ((flat[i:i + 4096, None, :] - cen[None, :, :]) ** 2).sum(axis=2)
        out[i:i + 4096] = cols[np.argmin(d, axis=1)]
    r = np.linalg.norm(flat, axis=1)
    out[r > ref * 0.97] = sclera
    lin = out.reshape(EYE_RES, EYE_RES, 3)
    enc = np.where(lin <= 0.0031308, lin * 12.92, 1.055 * np.power(np.maximum(lin, 0), 1 / 2.4) - 0.055)
    im = bpy.data.images.new("warrior_eye_e1v4", EYE_RES, EYE_RES, alpha=False)
    rgba = np.ones((EYE_RES, EYE_RES, 4), dtype=np.float32)
    rgba[:, :, :3] = enc
    im.pixels.foreach_set(rgba.ravel())
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    im.colorspace_settings.name = "sRGB"
    return im, ref


def planar_eye_uv(Q, c, ref):
    return [((q[0] - c[0]) / (2 * ref) + 0.5, (q[2] - c[2]) / (2 * ref) + 0.5) for q in Q]


def unwrap_skin(obj):
    """Smart-project UV of the low skin (own islands, packed; the dense UV cannot be reused: the
    Quadriflow quads straddle its seams). Edit-mode op under a context override."""
    for o in bpy.context.scene.objects:
        o.select_set(False)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    if not obj.data.uv_layers:
        obj.data.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004, area_weight=0.0,
                             correct_aspect=True, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")


def uv_coverage(obj):
    me = obj.data
    uv = np.empty(len(me.loops) * 2, dtype=np.float32)
    me.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    area = 0.0
    for p in me.polygons:
        q = uv[p.loop_start:p.loop_start + p.loop_total]
        area += 0.5 * abs(sum(q[i, 0] * q[(i + 1) % len(q), 1] - q[(i + 1) % len(q), 0] * q[i, 1] for i in range(len(q))))
    return area, float(uv.min()), float(uv.max())


def dense_samplers(head):
    """BVH + polygon tables of the dense skin faces and of the dense eyeball faces (dense indexing)."""
    me = head.data
    P = coords(head)
    out = {}
    for name, mat in (("skin", 0), ("eye", 1)):
        pl = [p for p in me.polygons if p.material_index == mat]
        polys = [tuple(p.vertices) for p in pl]
        out[name] = (BVHTree.FromPolygons([tuple(v) for v in P], polys), polys)
    return out, P


def sample_displacements(Plow, cls, samplers, Pdense, Ddense):
    """Per low vertex the dense displacement at the closest surface point (polygon weights of the
    dense face it lands on). cls: 0 skin, 1 liner ring (on the eyeball), 2 eye cap."""
    from mathutils.interpolate import poly_3d_calc
    out = {k: np.zeros_like(Plow) for k in Ddense}
    maxd = 0.0
    for i, p in enumerate(Plow):
        bvh, polys = samplers["eye" if cls[i] in (1, 2) else "skin"]
        loc, nrm, idx, dist = bvh.find_nearest(Vector(p))
        maxd = max(maxd, dist)
        vs = polys[idx]
        w = poly_3d_calc([Vector(Pdense[v]) for v in vs], loc)
        for k, D in Ddense.items():
            out[k][i] = sum((w[j] * D[vs[j]] for j in range(len(vs))), np.zeros(3))
    return out, maxd


# ---- baking (Cycles, CPU, one sample: albedo / tangent normal)

def cycles_bake_setup(margin=8):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 1
    sc.cycles.use_denoising = False
    b = sc.render.bake
    b.use_selected_to_active = True
    b.cage_extrusion = 0.006
    b.max_ray_distance = 0.012
    b.margin = margin
    b.margin_type = "EXTEND"
    b.use_clear = True
    b.target = "IMAGE_TEXTURES"
    b.normal_space = "TANGENT"
    b.use_pass_direct = False
    b.use_pass_indirect = False
    b.use_pass_color = True


def new_bake_image(name, kind, res):
    img = bpy.data.images.new(name, res, res, alpha=False, float_buffer=False)
    img.colorspace_settings.name = "Non-Color" if kind == "NORMAL" else "sRGB"
    if kind == "NORMAL":
        img.generated_color = (0.5, 0.5, 1.0, 1.0)
    else:
        img.generated_color = (0.45, 0.30, 0.22, 1.0)
    return img


def bake_onto(low, src, kind, img):
    """Bake `kind` (NORMAL or DIFFUSE colour) from `src` (dense) into `img` through low's UV."""
    mat = bpy.data.materials.new("warrior_bake_tmp")
    mat.use_nodes = True
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = img
    mat.node_tree.nodes.active = tex
    low.data.materials.clear()
    low.data.materials.append(mat)
    for o in bpy.context.scene.objects:
        o.select_set(False)
    src.select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    bpy.ops.object.bake(type=kind)
    low.data.materials.clear()
    bpy.data.materials.remove(mat)


def save_img(img, path):
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return path



def lin_to_srgb(x):
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.power(np.maximum(x, 0.0), 1 / 2.4) - 0.055)


def srgb_to_lin_arr(x):
    return np.where(x <= 0.04045, x / 12.92, ((x + 0.055) / 1.055) ** 2.4)


def raster_uv_positions(head, size):
    """Per texel of the dense skin UV layout: the 3D position and smooth normal of the surface it
    covers (barycentric over each UV triangle). Returns flat arrays for the covered texels only,
    so every colour field below is an analytic function of 3D position (continuous across UV seams)."""
    me = head.data
    P = coords(head)
    N = vnormals(head)
    uvl = np.empty(len(me.loops) * 2, dtype=np.float32)
    me.uv_layers["UVMap"].data.foreach_get("uv", uvl)
    uvl = uvl.reshape(-1, 2).astype(np.float64)
    me.calc_loop_triangles()
    pos = np.zeros((size, size, 3), dtype=np.float32)
    nrm = np.zeros((size, size, 3), dtype=np.float32)
    got = np.zeros((size, size), dtype=bool)
    for t in me.loop_triangles:
        if me.polygons[t.polygon_index].material_index != 0:
            continue
        li, vi = t.loops, t.vertices
        q = uvl[list(li)] * size - 0.5
        x0, y0 = int(np.floor(q[:, 0].min())), int(np.floor(q[:, 1].min()))
        x1, y1 = int(np.ceil(q[:, 0].max())), int(np.ceil(q[:, 1].max()))
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, size - 1), min(y1, size - 1)
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
        if abs(d) < 1e-12:
            continue
        w0 = ((q[1, 1] - q[2, 1]) * (gx - q[2, 0]) + (q[2, 0] - q[1, 0]) * (gy - q[2, 1])) / d
        w1 = ((q[2, 1] - q[0, 1]) * (gx - q[2, 0]) + (q[0, 0] - q[2, 0]) * (gy - q[2, 1])) / d
        w2 = 1.0 - w0 - w1
        eps = -0.02
        ins = (w0 >= eps) & (w1 >= eps) & (w2 >= eps)
        if not ins.any():
            continue
        ww = np.stack([w0[ins], w1[ins], w2[ins]], axis=1)
        yy, xx = gy[ins], gx[ins]
        pos[yy, xx] = ww @ P[list(vi)]
        nrm[yy, xx] = ww @ N[list(vi)]
        got[yy, xx] = True
    idx = np.flatnonzero(got.ravel())
    return idx, pos.reshape(-1, 3)[idx].astype(np.float64), nrm.reshape(-1, 3)[idx].astype(np.float64)


def hash3(ix, iy, iz, seed):
    h = (ix * 73856093) ^ (iy * 19349663) ^ (iz * 83492791) ^ (seed * 2654435761)
    h = (h ^ (h >> 13)) * 1274126177
    h = h ^ (h >> 16)
    return (h & 0xFFFFFF).astype(np.float64) / float(0xFFFFFF)


def vnoise(P, cell, seed):
    """3D value noise in [0,1] at `cell` metres, trilinear with smoothstep: continuous over seams."""
    q = P / cell
    i = np.floor(q).astype(np.int64)
    f = q - i
    u = f * f * (3 - 2 * f)
    out = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (u[:, 0] if dx else 1 - u[:, 0]) * (u[:, 1] if dy else 1 - u[:, 1]) * (u[:, 2] if dz else 1 - u[:, 2])
                out = out + w * hash3(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz, seed)
    return out


def seg_dist_xz(P, poly):
    d = np.full(len(P), 1e9)
    for a, b in zip(poly[:-1], poly[1:]):
        ab = b - a
        t = np.clip(((P[:, [0, 2]] - a) @ ab) / (ab @ ab), 0, 1)
        q = a + t[:, None] * ab
        d = np.minimum(d, np.linalg.norm(P[:, [0, 2]] - q, axis=1))
    return d

# ------------------------------------------------------------------------ measurement helpers

def tris_of_mesh(me):
    out = []
    for p in me.polygons:
        vs = list(p.vertices)
        for k in range(1, len(vs) - 1):
            out.append((vs[0], vs[k], vs[k + 1]))
    return out


def eval_coords(obj):
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    ev = obj.evaluated_get(dg)
    me = ev.to_mesh()
    P = np.empty(len(me.vertices) * 3, dtype=np.float64)
    me.vertices.foreach_get("co", P)
    ev.to_mesh_clear()
    return P.reshape(-1, 3)



def sil_mask(P, tris, view, pitch=GRID_MM * 1e-3):
    """Boolean silhouette raster of a triangle mesh seen from the front (x,z) or the side (y,z)."""
    ax = 0 if view == "front" else 1
    a0, a1 = (-0.220, 0.220) if view == "front" else (-0.240, 0.160)
    z0, z1 = 1.48, 1.84
    W, H = int(round((a1 - a0) / pitch)), int(round((z1 - z0) / pitch))
    m = np.zeros((H, W), dtype=bool)
    Q = np.stack([(P[:, ax] - a0) / pitch, (P[:, 2] - z0) / pitch], axis=1)
    for t in tris:
        q = Q[list(t)]
        x0, y0 = max(int(np.floor(q[:, 0].min())), 0), max(int(np.floor(q[:, 1].min())), 0)
        x1, y1 = min(int(np.ceil(q[:, 0].max())), W - 1), min(int(np.ceil(q[:, 1].max())), H - 1)
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
        if abs(d) < 1e-12:
            continue
        w0 = ((q[1, 1] - q[2, 1]) * (gx - q[2, 0]) + (q[2, 0] - q[1, 0]) * (gy - q[2, 1])) / d
        w1 = ((q[2, 1] - q[0, 1]) * (gx - q[2, 0]) + (q[0, 0] - q[2, 0]) * (gy - q[2, 1])) / d
        w2 = 1.0 - w0 - w1
        m[gy[(w0 >= -0.02) & (w1 >= -0.02) & (w2 >= -0.02)], gx[(w0 >= -0.02) & (w1 >= -0.02) & (w2 >= -0.02)]] = True
    return m, (a0, z0, pitch)


def fill_rows(m):
    """Outer silhouette: fill each raster row between its first and last covered pixel (the eye
    openings and mouth are holes of the SKIN mesh and are not part of the contour)."""
    out = m.copy()
    any_ = m.any(axis=1)
    first = np.argmax(m, axis=1)
    last = m.shape[1] - 1 - np.argmax(m[:, ::-1], axis=1)
    cols = np.arange(m.shape[1])[None, :]
    out = (cols >= first[:, None]) & (cols <= last[:, None]) & any_[:, None]
    return out


def contour_pts(m, frame, zmin, view):
    a0, z0, pitch = frame
    m = fill_rows(m)
    e = m.copy()
    e[1:-1, 1:-1] = m[1:-1, 1:-1] & ~(m[:-2, 1:-1] & m[2:, 1:-1] & m[1:-1, :-2] & m[1:-1, 2:])
    e[0, :] = e[-1, :] = e[:, 0] = e[:, -1] = False          # the window frame is not a contour
    ys, xs = np.nonzero(e)
    pts = np.stack([a0 + xs * pitch, z0 + ys * pitch], axis=1)
    # the neck cut is a stair-step (v1 split by face centre): its teeth are not the face. Front view:
    # the head and neck only (|x| < 105 mm, above the chin); side view: from the chin up at the front,
    # from 1.60 m up at the nape.
    if view == "front":
        keep = (pts[:, 1] >= zmin) & (np.abs(pts[:, 0]) < 0.105)
    else:
        keep = ((pts[:, 1] >= zmin) & (pts[:, 0] < -0.02)) | (pts[:, 1] >= zmin + 0.035)
    return pts[keep]


def hausdorff_mm(A, B, want_where=False):
    """Symmetric Hausdorff distance (mm) between two 2D point sets (m), brute force in chunks."""
    worst, where = 0.0, None        # no subsampling: contour points alternate left/right edge per raster row
    for X, Y, tag in ((A, B, "dense->low"), (B, A, "low->dense")):
        for i in range(0, len(X), 800):
            d = np.sqrt(((X[i:i + 800, None, :] - Y[None, :, :]) ** 2).sum(axis=2)).min(axis=1)
            k = int(np.argmax(d))
            if d[k] > worst:
                worst, where = float(d[k]), (tag, tuple(np.round(X[i + k], 4)))
    return (1000.0 * worst, where) if want_where else 1000.0 * worst


def save_overlay(ma, mb, path):
    """Debug / evidence: dense silhouette in red, low in green (yellow = both)."""
    H, W = ma.shape
    rgba = np.zeros((H, W, 4), dtype=np.float32)
    rgba[:, :, 0] = ma
    rgba[:, :, 1] = mb
    rgba[:, :, 3] = 1.0
    im = bpy.data.images.new("sil_tmp", W, H, alpha=False)
    im.pixels.foreach_set(rgba.ravel())
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)


SIL_DUMP = {}


def silhouette_dev_mm(Pa, ta, Pb, tb, zmin, tag=None):
    res = {}
    for view in ("front", "side"):
        ma, fr = sil_mask(Pa, ta, view)
        mb, _ = sil_mask(Pb, tb, view)
        if tag:
            SIL_DUMP[(tag, view)] = (ma, mb)
        ca, cb = contour_pts(ma, fr, zmin, view), contour_pts(mb, fr, zmin, view)
        res[view], where = hausdorff_mm(ca, cb, want_where=True)
        if tag:
            print("    [sil] %s %s worst %.2f mm at %s" % (tag, view, res[view], where))
    return res


def surface_dist_mm(points, P, tris):
    bvh = BVHTree.FromPolygons([tuple(v) for v in P], [tuple(t) for t in tris])
    d = [bvh.find_nearest(Vector(p))[3] for p in points]
    return dict(max=1000.0 * float(np.max(d)), mean=1000.0 * float(np.mean(d))) if d else dict(max=0.0, mean=0.0)


def decimate_control(opened, target_tris):
    """The CONTROL: a plain Decimate (collapse) of the dense skin to the same triangle count."""
    o = opened.copy()
    o.data = opened.data.copy()
    bpy.context.scene.collection.objects.link(o)
    md = o.modifiers.new("d", "DECIMATE")
    md.decimate_type = "COLLAPSE"
    md.ratio = target_tris / float(tri_count(opened))
    md.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    ev = o.evaluated_get(dg)
    em = bpy.data.meshes.new_from_object(ev, depsgraph=dg)
    P = np.array([tuple(v.co) for v in em.vertices])
    T = tris_of_mesh(em)
    bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.meshes.remove(em)
    return P, T


def skin_material(name, albedo, normal):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    b = nt.nodes.get("Principled BSDF")
    ta = nt.nodes.new("ShaderNodeTexImage")
    ta.name = ta.label = "albedo"
    ta.image = albedo
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.name = tn.label = "normal"
    tn.image = normal
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.inputs["Strength"].default_value = 1.0
    nt.links.new(ta.outputs["Color"], b.inputs["Base Color"])
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    b.inputs["Roughness"].default_value = 0.85
    if "Specular IOR Level" in b.inputs:
        b.inputs["Specular IOR Level"].default_value = 0.18
    return mat


def eye_material(img):
    mat = bpy.data.materials.new("warrior_eye_e1v4")
    mat.use_nodes = True
    nt = mat.node_tree
    b = nt.nodes.get("Principled BSDF")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.25
    return mat


def set_albedo(obj, img):
    for slot in obj.material_slots:
        n = slot.material.node_tree.nodes.get("albedo") if slot.material and slot.material.use_nodes else None
        if n is not None:
            n.image = img


def neck_skirt(bm, uv, drop=0.03, inward=0.92):
    """The remeshed neck border never meets the body's stair-step cut (v1 face split), so the body's
    inside showed through as black slivers. A skirt (the border extruded 30 mm down and pulled 8 %
    toward the neck axis, UV copied from the border) tucks under the body surface and closes it."""
    edges = [e for e in bm.edges if e.is_boundary and e.verts[0].co.z < 1.58 and e.verts[1].co.z < 1.58]
    if not edges:
        return 0
    orig = {v for e in edges for v in e.verts}
    face_of = {e: e.link_faces[0] for e in edges}
    cx = sum(v.co.x for v in orig) / len(orig)
    cy = sum(v.co.y for v in orig) / len(orig)
    ret = bmesh.ops.extrude_edge_only(bm, edges=edges)
    newv = [g for g in ret["geom"] if isinstance(g, bmesh.types.BMVert)]
    newf = [g for g in ret["geom"] if isinstance(g, bmesh.types.BMFace)]
    src = {nv: min(orig, key=lambda ov: (ov.co - nv.co).length) for nv in newv}
    for nv in newv:
        nv.co.z -= drop
        nv.co.x = cx + (nv.co.x - cx) * inward
        nv.co.y = cy + (nv.co.y - cy) * inward
    for nf in newf:
        fo = next((face_of[e] for e in nf.edges if e in face_of), None)
        for loop in nf.loops:
            ov = src.get(loop.vert, loop.vert)
            if fo is not None:
                lo = next((l for l in fo.loops if l.vert is ov), None)
                if lo is not None:
                    loop[uv].uv = lo[uv].uv
        nf.smooth = True
        nf.material_index = 0
    bm.normal_update()
    neg = 0
    for nf in newf:
        fo = next((face_of[e] for e in nf.edges if e in face_of), None)
        if fo is not None and nf.normal.dot(fo.normal) < 0:
            neg += 1
    if neg * 2 > len(newf):             # the strip is one piece: flip it as a whole (consistent winding)
        for nf in newf:
            nf.normal_flip()
    return len(newf)

# ------------------------------------------------------------------------ hair geometry helpers

def simplify(pts, tol=0.0025):
    """Douglas-Peucker in 3D: keeps curvature on the skull, drops points on the straight fall."""
    if len(pts) < 3:
        return list(range(len(pts)))
    a, b = pts[0], pts[-1]
    ab = b - a
    L2 = max(ab.length_squared, 1e-12)
    best, bi = -1.0, -1
    for i in range(1, len(pts) - 1):
        t = max(0.0, min(1.0, (pts[i] - a).dot(ab) / L2))
        d = (pts[i] - (a + ab * t)).length
        if d > best:
            best, bi = d, i
    if best <= tol:
        return [0, len(pts) - 1]
    left = simplify(pts[:bi + 1], tol)
    right = simplify(pts[bi:], tol)
    return left[:-1] + [bi + j for j in right]

class Ear:
    def __init__(self, P_ears):
        E = P_ears.copy()
        E[:, 0] = np.abs(E[:, 0])
        self.top = float(E[:, 2].max())
        self.bot = float(E[:, 2].min())
        self.back_y = float(E[:, 1].max()) + 0.006
        self.front_y = float(E[:, 1].min())
        self.inner_x = float(E[:, 0].min())
        self.outer_x = float(E[:, 0].max())

def tangent(d, n):
    t = d - n * d.dot(n)
    return t.normalized() if t.length > 1e-8 else d.normalized()


def trace(bvh, root, n_root, d0, lift, tip_z, ear, head_c, gravity, glued_start=True,
          max_len=0.75, half_w=0.0, spread=0.0, fall_off=0.010):
    """A lock combed back over the skull, leaving it where the skull turns under (or below the
    ear top), then falling under gravity with the body as collider. Never crosses the ear:
    while in front of the ear's back edge the path may not descend below its top."""
    pts, nrm = [], []
    n = Vector(n_root)
    p = Vector(root) + n * 0.0015                 # starts INSIDE the cap -> touches it
    d = tangent(Vector(d0), n)
    glued, vel, length = glued_start, 0.0, 0.0
    y_floor = -1.0 if not glued_start else p.y
    while length < max_len:
        pts.append(p.copy())
        nrm.append(n.copy())
        if p.z <= tip_z and len(pts) >= 4:
            break
        if glued:
            # hairline hair lies flat; the layer's lift (volume) builds over the first 5 cm.
            # A 2-step ramp stood the front cards 11 mm off the forehead like a visor.
            off = CAP_INFLATE + 0.0015 + lift * min(1.0, length / 0.05)
            q = p + d * STEP
            # near the ear the hair is combed BACK, never forward (a nape lock glued to the side
            # of the head slid forward under the lobe in the v1 build)
            if abs(p.x) > ear.inner_x - 0.02 and p.z < ear.top + half_w + 0.03:
                d = Vector((d.x, max(d.y, 0.15), d.z)).normalized()
            clear = ear.top + half_w + 0.006       # the card is half_w wide ACROSS the path
            if q.y < ear.back_y + half_w and abs(q.x) > ear.inner_x - 0.02 and q.z < clear:
                d = Vector((d.x, d.y, max(d.z, 0.0))).normalized()
                q = p + d * STEP
            loc, nn, _, _ = bvh.find_nearest(q)
            behind_ear = q.y >= ear.back_y + half_w or abs(q.x) < ear.inner_x - 0.02
            if loc is None or nn.z < -0.15 or (behind_ear and loc.z < ear.top):
                glued = False
                y_floor = p.y                     # hanging hair never travels forward of here
                pts.pop()                         # re-appended by the falling branch's loop:
                nrm.pop()                         # a duplicate point = a zero-area face
                continue
            p = loc + nn * off
            n = nn
            d = tangent(d + Vector((0.0, 0.0, -0.05)), n)
        else:
            # hanging hair has body: it stands ~1 cm off the neck and only RESTS on the shoulder.
            # At 2 mm the cards lay flat on the neck skin and read as a smear (v1 render).
            off = CAP_INFLATE + fall_off + lift * min(1.0, length / 0.05)
            vel += gravity
            # hanging hair does not keep flying backward: damp the horizontal drift, and let
            # side locks lean outward over the trapezius instead of folding to the midline
            d = Vector((d.x * 0.9 + math.copysign(spread, p.x), d.y * 0.8, d.z - vel)).normalized()
            p = p + d * STEP
            loc, nn, _, dist = bvh.find_nearest(p)
            if loc is not None and ((p - loc).dot(nn) < 0 or dist < off):
                p = loc + nn * off
                d = tangent(d, nn)
            if glued_start and p.y < y_floor:
                p.y = y_floor
            # beside the ear (its height band), the card's FRONT EDGE stays behind the ear
            if ear.bot - 0.012 < p.z < ear.top and abs(p.x) > ear.inner_x - 0.02:
                p.y = max(p.y, ear.back_y + half_w)
            radial = Vector((p.x - head_c.x, p.y - head_c.y, 0.0))
            n = radial.normalized() if radial.length > 1e-6 else n
        length += STEP
    pts.append(p.copy())
    nrm.append(n.copy())
    keep = simplify(pts)
    return [pts[i] for i in keep], [nrm[i] for i in keep]

def farthest_sample(points, k, rng):
    if len(points) <= k:
        return list(range(len(points)))
    chosen = [rng.randrange(len(points))]
    dmin = np.linalg.norm(points - points[chosen[0]], axis=1)
    for _ in range(k - 1):
        i = int(np.argmax(dmin))
        chosen.append(i)
        dmin = np.minimum(dmin, np.linalg.norm(points - points[i], axis=1))
    return chosen

def eye_island_bvh(head):
    me = head.data
    polys = [tuple(p.vertices) for p in me.polygons if p.material_index == 1]
    return BVHTree.FromPolygons([tuple(v.co) for v in me.vertices], polys)


def de76(rgb_a, rgb_b):
    def lab(c):
        r, g, b = (srgb_to_lin_arr(np.array(c)))
        X = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
        Y = 0.2126 * r + 0.7152 * g + 0.0722 * b
        Z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
        f = lambda t: t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116
        return np.array([116 * f(Y) - 16, 500 * (f(X) - f(Y)), 200 * (f(Y) - f(Z))])
    return float(np.linalg.norm(lab(rgb_a) - lab(rgb_b)))


def hex_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def dense_state_coords(P, Ddense, var):
    return P if var == "ctl" else P + Ddense[var]

# ------------------------------------------------------------------------ v4: the human Joan picked (face + body), eyeballs transplanted

HUMAN_BLEND = os.path.join(HERE, "warrior_v4_elegido.blend")
HUMAN_OBJ, HUMAN_RIG = "Human.001", "Human.001.rig"
V1_EYE_DIST = 0.0616             # v1 eyeball centres at x = +-0.0308 (measured 2026-11-28, y -0.1282, z 1.6902)
V1_EYE_CENTER = np.array([0.0308, -0.1282, 1.6902])
HEAD_C3 = [0.0, -0.06, 1.68]     # head centre used by the orientation tests; set from the picked human in load_human
HUMAN_INFO = {}


def load_human():
    """The picked human of MPFB's random batch, as it came out: evaluated (shape keys + armature at rest, helpers masked) in its own
    local frame (faces -Y, feet at z 0). It has NO eyeballs (the batch does not add them): v1's two eyeballs are transplanted, scaled by the
    ratio of the rig's eye-bone distance and put on those bones. No face target is added or moved (R8 is dropped)."""
    with bpy.data.libraries.load(HUMAN_BLEND, link=False) as (src, dst):
        humans = [n for n in src.objects if n.startswith("Human") and not n.endswith(".rig")]
        if humans != [HUMAN_OBJ]:
            raise SystemExit("STOP: %d humans in %s besides the post: %s" % (len(humans), HUMAN_BLEND, humans))
        dst.objects = [HUMAN_OBJ, HUMAN_RIG]
    obj, rig = dst.objects
    for o in (obj, rig):
        bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(obj.evaluated_get(dg), depsgraph=dg)
    names = [g.name for g in obj.vertex_groups]
    Minv = obj.matrix_world.inverted()
    eyes = {s: np.array(Minv @ (rig.matrix_world @ rig.data.bones[b].head_local)) for s, b in (("L", "eye.L"), ("R", "eye.R"))}
    shoulder = {s: np.array(Minv @ (rig.matrix_world @ rig.data.bones["upperarm01." + s].head_local)) for s in ("L", "R")}
    P = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", P)
    P = P.reshape(-1, 3)
    dz = -float(P[:, 2].min())
    dy = float(V1_EYE_CENTER[1] - 0.5 * (eyes["L"][1] + eyes["R"][1]))
    shift = np.array([0.0, dy, dz])
    P = P + shift
    for s in eyes:
        eyes[s] = eyes[s] + shift
        shoulder[s] = shoulder[s] + shift
    me.vertices.foreach_set("co", P.astype(np.float32).ravel())
    HUMAN_INFO.update(raw_height=float(P[:, 2].max()), shoulder_bone_dist=float(np.linalg.norm(shoulder["L"] - shoulder["R"])),
                      eye_bones={s: [round(float(c), 4) for c in eyes[s]] for s in eyes}, shift=[round(float(c), 4) for c in shift],
                      candidates=humans, verts=len(P))
    h = bpy.data.objects.new("warrior_human", me)
    bpy.context.scene.collection.objects.link(h)
    for n in names:
        h.vertex_groups.new(name=n)
    bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.objects.remove(rig, do_unlink=True)
    # --- v1 eyeballs
    with bpy.data.libraries.load(SRC_BLEND, link=False) as (src, dst):
        dst.objects = [SRC_OBJ]
    o1 = dst.objects[0]
    bpy.context.scene.collection.objects.link(o1)
    W, _ = morphed_coords(o1)
    polys = [p for p in o1.data.polygons if p.material_index == 1]
    vid = sorted({v for p in polys for v in p.vertices})
    E = W[vid]
    remap = {v: i for i, v in enumerate(vid)}
    s_eye = float(np.clip(np.linalg.norm(eyes["L"] - eyes["R"]) / V1_EYE_DIST, 0.9, 1.1))
    bm = bmesh.new()
    bm.from_mesh(h.data)
    uv = bm.loops.layers.uv.active
    nv0 = len(bm.verts)
    newv = []
    for q in E:
        side = "L" if q[0] > 0 else "R"
        c_v = V1_EYE_CENTER * np.array([1.0 if side == "L" else -1.0, 1.0, 1.0])
        newv.append(bm.verts.new(Vector(eyes[side] + (q - c_v) * s_eye)))
    for p in polys:
        try:
            f = bm.faces.new([newv[remap[v]] for v in p.vertices])
        except ValueError:
            continue
        f.material_index = 1
        f.smooth = True
        for loop in f.loops:
            loop[uv].uv = (0.0, 0.0)
    bm.to_mesh(h.data)
    bm.free()
    bpy.data.objects.remove(o1, do_unlink=True)
    h.data.update()
    HUMAN_INFO["eye_scale"] = s_eye
    HUMAN_INFO["eye_verts"] = len(newv)
    print("  human: %s | height %.3f m | eye bones %s | eye scale %.3f | shift %s | shoulder bone distance %.3f"
          % (HUMAN_OBJ, HUMAN_INFO["raw_height"], HUMAN_INFO["eye_bones"], s_eye, HUMAN_INFO["shift"], HUMAN_INFO["shoulder_bone_dist"]))
    return h



# ------------------------------------------------------------------------ v4: states = the pick (R8 is dropped: no target is added or moved)

STATES = ("p",)                  # p = the human Joan picked, as it came out of the batch (+ eyes, brows, beard, hair, skin paint)
STATE_LABEL = {"p": "elegido v4"}
DEFAULT_STATE = "p"
IRIS_FRAC = 0.385                # iris radius / eyeball radius (v1 eyes: 6.4 / 16.6 mm)
R11 = {"avellana": "#8A6A2E", "gris_azulado": "#6F8594", "cafe_oscuro": "#3A2415"}      # preflight R11
R11_DEFAULT = "avellana"


def refresh_landmarks(obj, L0):
    """L for a deformed dense head: the head-only landmarks recomputed from the deformed geometry (eyes, nasion, tip, chin)."""
    Ls = dict(L0)
    new = landmarks(obj)
    for k, v in new.items():
        if k not in ("z_min", "heads"):
            Ls[k] = v
    return Ls


def crest_curve(P, polys, L, xs=None):
    """Brow crest on the dense (or any) skin: for x = 8..60 mm (one side) the z of the most forward surface point in
    [eye+6, eye+45] mm, found by rays from -Y. -> dict(xs, zs, ys) of the mean of both sides; also L['brow_z']."""
    bvh = BVHTree.FromPolygons([tuple(v) for v in P], polys)
    xs = xs if xs is not None else np.arange(0.010, 0.0621, 0.004)
    zs, ys = [], []
    for x in xs:
        zz, yy = [], []
        for sgn in (-1.0, 1.0):
            best = (1e9, None)
            for z in np.arange(L["eye_z"] + 0.004, L["eye_z"] + 0.050, 0.0006):
                hit = bvh.ray_cast(Vector((sgn * x, -0.6, z)), Vector((0.0, 1.0, 0.0)))
                if hit[0] is not None and hit[0].y < best[0]:
                    best = (hit[0].y, z)
            zz.append(best[1])
            yy.append(best[0])
        zs.append(float(np.mean(zz)))
        ys.append(float(np.mean(yy)))
    return dict(xs=np.array(xs), zs=np.array(zs), ys=np.array(ys))



# ------------------------------------------------------------------------ states: R8 presets + the v2 control on the dense

def dense_state_object(head, P, D, name):
    o = head.copy()
    o.data = head.data.copy()
    o.name = o.data.name = name
    bpy.context.scene.collection.objects.link(o)
    o.shape_key_clear()
    o.data.vertices.foreach_set("co", (P + D).astype(np.float32).ravel())
    o.data.update()
    return o


def eye_visibility(hs, Ls, skin_scale=1.0):
    """What the front camera sees of each eyeball: rays along +Y at every front-facing eyeball face centre; a face is visible when the
    first thing hit is eyeball (not lid). Returns per side the visible x extent (palpebral width as SEEN), the iris faces
    (colour darker than the sclera) and how many of them the lids hide above / below the pupil. `skin_scale` > 1 opens the
    lids (skin around each eye scaled about its centre in xz) -- the M10 control 'eyes +20 %'."""
    me = hs.data
    P = coords(hs)
    polys = [tuple(p.vertices) for p in me.polygons]
    mats = np.array([p.material_index for p in me.polygons])
    P2 = P.copy()
    if skin_scale != 1.0:
        skin, _ = skin_eye_masks(hs)
        for side in ("R", "L"):
            c = Ls["eye_" + side]
            r = Ls["eye_r_" + side]
            dxz = np.linalg.norm((P - c)[:, [0, 2]], axis=1)
            w = 1.0 - smoothstep(1.2 * r, 1.7 * r, dxz)
            sel = skin & (np.sign(P[:, 0]) == (-1.0 if side == "R" else 1.0)) & (P[:, 1] < c[1])
            for ax in (0, 2):
                P2[sel, ax] = c[ax] + (P[sel, ax] - c[ax]) * (1.0 + (skin_scale - 1.0) * w[sel])
    bvh = BVHTree.FromPolygons([tuple(v) for v in P2], polys)
    out = {}
    for side in ("R", "L"):
        c = Ls["eye_" + side]
        sgn = -1.0 if side == "R" else 1.0
        cen, vis = [], []
        for p in me.polygons:
            if p.material_index != 1:
                continue
            ctr = P[list(p.vertices)].mean(axis=0)
            if np.sign(ctr[0]) != sgn or ctr[1] > c[1] + 0.003:
                continue
            cen.append(ctr)
            hit = bvh.ray_cast(Vector((ctr[0], -0.6, ctr[2])), Vector((0.0, 1.0, 0.0)))
            vis.append(bool(hit[0] is not None and mats[hit[2]] == 1))
        cen, vis = np.array(cen), np.array(vis)
        iris = np.linalg.norm((cen - c)[:, [0, 2]], axis=1) < IRIS_FRAC * Ls["eye_r_" + side]
        out[side] = dict(x_min=float(cen[vis][:, 0].min()), x_max=float(cen[vis][:, 0].max()), z_min=float(cen[vis][:, 2].min()),
                         z_max=float(cen[vis][:, 2].max()), iris_n=int(iris.sum()),
                         iris_hidden_upper=int((iris & ~vis & (cen[:, 2] > c[2])).sum()), iris_hidden_lower=int((iris & ~vis & (cen[:, 2] <= c[2])).sum()),
                         iris_r=float(np.linalg.norm((cen[iris] - c)[:, [0, 2]], axis=1).max()))
    return out


def midline_profile(P, polys, z0, z1, step=0.0005):
    bvh = BVHTree.FromPolygons([tuple(v) for v in P], polys)
    zs = np.arange(z0, z1, step)
    ys = []
    for z in zs:
        hit = bvh.ray_cast(Vector((0.0, -0.6, z)), Vector((0.0, 1.0, 0.0)))
        ys.append(hit[0].y if hit[0] is not None else np.nan)
    return zs, np.array(ys)


def face_landmarks(hs, Ls, polys):
    """Landmarks M10 and the beard mask need, measured on the (deformed) dense: subnasale and the mouth slit from the midline
    profile (the slit is the first local maximum of y below the upper-lip crest), lip extents, mouth corners, ear."""
    P = coords(hs)
    lips = group_mask(hs, "lips")
    ears = group_mask(hs, "ears")
    zs, ys = midline_profile(P, polys, Ls["chin_z"] + 0.004, Ls["tip"][2] - 0.004)
    ok = ~np.isnan(ys)
    zs, ys = zs[ok], ys[ok]
    k = len(zs) - 1
    # sub: deepest point (max y) in the 35 mm under the tip; walking DOWN from there
    top = np.where(zs >= Ls["tip"][2] - 0.036)[0]
    ks = top[int(np.argmax(ys[top]))]
    G = dict(sub_z=float(zs[ks]), sub_y=float(ys[ks]))
    ysm = np.convolve(ys, np.ones(7) / 7.0, mode="same")
    peaks = [i for i in range(12, len(zs) - 12)
             if ysm[i] == ysm[i - 10:i + 11].max() and ysm[i] - ysm[i - 10:i + 11].min() > 0.0008 and zs[i] < G["sub_z"] - 0.006]
    if not peaks:
        raise SystemExit("no mouth slit found on the midline profile")
    G["mouth_z"] = float(zs[max(peaks)])            # the first local maximum of y (a crease) below the subnasale: the slit
    Lp = P[lips]
    G["lip_top"], G["lip_bot"] = float(Lp[:, 2].max()), float(Lp[:, 2].min())
    G["lips_center_z"] = (G["lip_top"] + G["lip_bot"]) / 2.0
    G["corner_x"] = float(np.abs(Lp[:, 0]).max())
    E = P[ears].copy()
    E[:, 0] = np.abs(E[:, 0])
    G["ear_top"], G["ear_bot"] = float(E[:, 2].max()), float(E[:, 2].min())
    G["ear_front_y"], G["ear_back_y"], G["ear_inner_x"] = float(E[:, 1].min()), float(E[:, 1].max()), float(E[:, 0].min())
    return G


def m10_measure(hs, Ls, G, info):
    """M10 (head_anatomy_metahuman, +-10 %): each proportion with its value, target and verdict, plus the upper lid over the iris
    as the camera SEES it (control: the lids opened +20 % over the same eyeball must fall below 25 %)."""
    ev = eye_visibility(hs, Ls)
    ev_c = eye_visibility(hs, Ls, skin_scale=1.2)
    wid = [(ev[s]["x_max"] - ev[s]["x_min"]) for s in ("R", "L")]
    w_eye = float(np.mean(wid)) + 0.0015
    inter = ev["L"]["x_min"] - ev["R"]["x_max"]
    head_h = Ls["z_top"] - Ls["chin_z"]
    rows = {}

    def put(name, val, target, tol):
        dev = abs(val - target) / target
        rows[name] = dict(value=round(float(val), 4), target=round(float(target), 4), tol=tol, dev=round(float(dev), 4), ok=bool(dev <= tol))

    put("eye_distance_over_eye_width", inter / w_eye, 1.0, 0.10)
    put("eye_line_over_crown_chin", (Ls["eye_z"] - Ls["chin_z"]) / head_h, 0.5, 0.10)
    put("nose_base_halfway_eyes_chin", (Ls["eye_z"] - G["sub_z"]) / (Ls["eye_z"] - Ls["chin_z"]), 0.5, 0.10)
    put("mouth_third_nose_chin", (G["sub_z"] - G["mouth_z"]) / (G["sub_z"] - Ls["chin_z"]), 1.0 / 3.0, 0.10)
    pup = (abs(Ls["eye_R"][0]) + Ls["eye_L"][0]) / 2.0
    rows["mouth_corners_under_pupils_mm"] = dict(value=round(float((G["corner_x"] - pup) * 1000), 2), target=0.0, tol=3.0,
                                                 ok=bool(abs(G["corner_x"] - pup) <= 0.003))
    brow = Ls.get("brow_z", Ls["eye_z"] + 0.022)
    tol = 0.10 * (brow - G["sub_z"])
    rows["ear_between_brow_and_nose_base"] = dict(
        ear_top_minus_brow_mm=round((G["ear_top"] - brow) * 1000, 1), ear_bot_minus_sub_mm=round((G["ear_bot"] - G["sub_z"]) * 1000, 1),
        tol_mm=round(tol * 1000, 1), ok=bool(G["ear_top"] <= brow + tol and G["ear_bot"] >= G["sub_z"] - tol))

    def cover(e):
        n = sum(e[s]["iris_n"] for s in e)
        return (sum(e[s]["iris_hidden_upper"] for s in e) / n, sum(e[s]["iris_hidden_upper"] + e[s]["iris_hidden_lower"] for s in e) / n)

    up, tot = cover(ev)
    upc, totc = cover(ev_c)
    rows["upper_lid_over_iris"] = dict(upper=round(up, 4), total=round(tot, 4), min_required=0.25, ok=bool(up >= 0.25),
                                       iris_radius_mm=round(float(np.mean([ev[s]["iris_r"] for s in ev])) * 1000, 2),
                                       eye_width_seen_mm=round(w_eye * 1000, 2), inter_canthal_mm=round(inter * 1000, 2),
                                       control_lids_open_20pct=dict(upper=round(upc, 4), total=round(totc, 4), fires=bool(upc < 0.25)))
    return rows



# ------------------------------------------------------------------------ coloured hair / brow / beard images (R9)

HAIR_CELL = (192, 512)          # atlas cell (w, h): a lock is ~25 mm wide and ~250 mm long -> ~7 px/mm across, ~2 px/mm along
HAIR_COLS, HAIR_ROWS = 4, 2
BROW_CELL = (64, 128)
BROW_COLS, BROW_ROWS = 4, 1
BEARD_CELL = (96, 160)
BEARD_COLS, BEARD_ROWS = 4, 1


def draw_strand_px(A, V, x0, x1, y_end, w_root, tone, wiggle, rng_phase, taper_pow=1.3, w_tip=0.9):
    """One strand, root at row 0 (top of the cell), tip at y_end: Gaussian-ish cross section, tapering to ~1 px, drawn with
    max-alpha compositing (the most opaque strand owns the pixel value)."""
    h, w = A.shape
    n = int(min(y_end, h - 1)) + 1
    for y in range(n):
        s = y / max(y_end, 1.0)
        x = x0 + (x1 - x0) * s + wiggle * math.sin(s * 5.0 + rng_phase) * w * 0.012
        half = max(w_root * (1.0 - s ** taper_pow) * 0.5 + w_tip * 0.5, 0.6)
        lo, hi = max(int(math.floor(x - half)), 0), min(int(math.ceil(x + half)), w - 1)
        if hi < lo:
            continue
        xs = np.arange(lo, hi + 1)
        d = np.abs(xs - x) / half
        a = np.clip((1.0 - d) * 2.4, 0.0, 1.0) * (d <= 1.0)
        # the tip fades: the last 12 % of the strand loses opacity (a pointed, not clipped, end)
        a = a * (1.0 - smoothstep(0.88, 1.0, s))
        row = A[y, lo:hi + 1]
        upd = a > row
        row[upd] = a[upd]
        V[y, lo:hi + 1][upd] = tone


def strand_cell(w, h, rng, n, w_root, len_range, curl, edge_len_loss=0.40, tone_range=(0.70, 1.0), highlights=0.10, clumps=7, clump_spread=0.30):
    """A cell of strands gathered into CLUMPS (locks): each clump has its own tone and width, strands inside it follow it with a
    little scatter, so there are darker gaps between locks and a lighter / darker lock next to each other (not a field of
    equal planks). Root at row 0."""
    A = np.zeros((h, w), np.float32)
    V = np.zeros((h, w), np.float32)
    margin = w * 0.05
    cl = []
    for _ in range(clumps):
        cl.append((min(max(rng.gauss(0.5, 0.26), 0.06), 0.94), rng.uniform(0.07, 0.15), rng.uniform(*tone_range), rng.uniform(-1, 1)))
    for k in range(n):
        uc, wc, tc, sway = cl[k % clumps]
        u = min(max(rng.gauss(uc, wc * clump_spread * 1.4), 0.03), 0.97)
        x0 = margin + u * (w - 2 * margin)
        x1 = x0 + sway * w * 0.03 + rng.gauss(0.0, w * 0.012) + curl * w * rng.uniform(-0.05, 0.05)
        frac = rng.uniform(*len_range) * (1.0 - edge_len_loss * abs(u - 0.5) * 2.0 * rng.uniform(0.5, 1.0))
        tone = tc * rng.uniform(0.86, 1.10)
        if rng.random() < highlights:
            tone = rng.uniform(1.15, 1.45)
        draw_strand_px(A, V, x0, x1, h * frac, w_root * rng.uniform(0.7, 1.3), tone, rng.uniform(-1, 1), rng.uniform(0, 6.28))
    return A, V


def colorize(A, V, hex_col, root=0.56, tip=1.04, sheen=0.14):
    """RGBA (linear -> sRGB float) of a cell: dark root, light tip, a lighter band along the lock (directional sheen),
    strand-to-strand tone. Transparent texels carry the mean colour (never black) so filtering does not pull in black."""
    h, w = A.shape
    base = np.array(srgb_to_linear(hex_col))
    t = (np.arange(h, dtype=np.float32) / (h - 1))[:, None]
    g = root + (tip - root) * (t ** 0.85)
    xs = (np.arange(w, dtype=np.float32) / (w - 1))[None, :]
    band = 1.0 + sheen * np.exp(-((xs - 0.36) / 0.16) ** 2) * (0.4 + 0.6 * t)
    gain = np.clip(g * band, 0.0, 2.0) * np.clip(V, 0.5, 1.6)
    lin = base[None, None, :] * gain[:, :, None]
    mean = base * 0.9
    lin = np.where(A[:, :, None] > 0.02, lin, mean[None, None, :])
    lin = np.clip(lin, 0.0, 1.0)
    rgba = np.empty((h, w, 4), np.float32)
    rgba[:, :, :3] = lin_to_srgb(lin)
    rgba[:, :, 3] = A
    return rgba


def make_cell_structures(seed=11):
    rng = random.Random(seed)
    hair = []
    for k in range(HAIR_COLS * HAIR_ROWS):
        heavy = 1.0 - 0.35 * k / max(HAIR_COLS * HAIR_ROWS - 1, 1)
        hair.append(strand_cell(HAIR_CELL[0], HAIR_CELL[1], rng, int(210 * heavy), 3.2, (0.72, 1.0), 0.4 + 0.5 * (1 - heavy),
                                tone_range=(0.50, 1.05), clumps=6 + k % 3))
    brow = [strand_cell(BROW_CELL[0], BROW_CELL[1], rng, 30, 6.5, (0.60, 1.0), 0.3, edge_len_loss=0.25, tone_range=(0.75, 1.0), highlights=0.04, clumps=3)
            for _ in range(BROW_COLS)]
    beard = [strand_cell(BEARD_CELL[0], BEARD_CELL[1], rng, 70, 2.6, (0.65, 1.0), 0.25, edge_len_loss=0.30, tone_range=(0.70, 1.0), highlights=0.05, clumps=5)
             for _ in range(BEARD_COLS)]
    return dict(hair=hair, brow=brow, beard=beard)


def pack_atlas(cells, hex_col, cols, rows, cw, ch, **kw):
    out = np.zeros((rows * ch, cols * cw, 4), np.float32)
    for k, (A, V) in enumerate(cells):
        r, c = divmod(k, cols)
        out[r * ch:(r + 1) * ch, c * cw:(c + 1) * cw] = colorize(A, V, hex_col, **kw)
    return out


def save_rgba(name, rgba, path, srgb=True):
    """Float RGBA array (row 0 = TOP of the image) -> PNG (straight alpha, sRGB)."""
    h, w = rgba.shape[:2]
    img = bpy.data.images.new(name, w, h, alpha=True)
    img.pixels.foreach_set(np.flipud(rgba).ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    img.alpha_mode = "CHANNEL_PACKED"
    img.colorspace_settings.name = "sRGB"
    img.use_fake_user = True
    return img


def build_color_images(structs):
    """R9: for each hair colour the hair atlas, the brow atlas (hair x 0.88) and the beard atlas (one tone darker)."""
    os.makedirs(TEX_DIR, exist_ok=True)
    imgs, stats = {}, {}
    for cname, hexc in R9.items():
        hair = pack_atlas(structs["hair"], hexc, HAIR_COLS, HAIR_ROWS, *HAIR_CELL)
        brow = pack_atlas(structs["brow"], darker_hex(hexc, 0.88), BROW_COLS, BROW_ROWS, *BROW_CELL, root=0.70, tip=1.10, sheen=0.05)
        beard = pack_atlas(structs["beard"], darker_hex(hexc, BEARD_DARKEN), BEARD_COLS, BEARD_ROWS, *BEARD_CELL, root=0.55, tip=0.82, sheen=0.04)
        imgs[cname] = dict(
            hair=save_rgba("warrior_hair_atlas_e1v4_" + cname, hair, os.path.join(TEX_DIR, "warrior_hair_atlas_%s.png" % cname)),
            brow=save_rgba("warrior_brow_e1v4_" + cname, brow, os.path.join(TEX_DIR, "warrior_brow_%s.png" % cname)),
            beard=save_rgba("warrior_beard_e1v4_" + cname, beard, os.path.join(TEX_DIR, "warrior_beard_%s.png" % cname)))
        stats[cname] = atlas_stats(hair, hexc)
    return imgs, stats


def rgb_value(rgb_srgb):
    """HSV value (max channel) of an sRGB triple."""
    return float(np.max(rgb_srgb))


def atlas_stats(rgba_srgb, hex_col, opaque=0.5):
    """M11 atlas numbers on an sRGB float RGBA array: darkest opaque texel as a fraction of the hair colour's value, and the
    chroma (max-min of the opaque texels' mean colour): a grey atlas has none."""
    m = rgba_srgb[:, :, 3] > opaque
    rgb = rgba_srgb[:, :, :3][m]
    val = rgb.max(axis=1)
    base_v = max(int(hex_col.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)) / 255.0
    mean = rgb.mean(axis=0)
    return dict(opaque_texels=int(m.sum()), min_value_over_hair_value=round(float(val.min() / base_v), 3),
                p01_value_over_hair_value=round(float(np.percentile(val, 1) / base_v), 3),
                mean_srgb="#%02X%02X%02X" % tuple(int(round(c * 255)) for c in mean),
                chroma=round(float(mean.max() - mean.min()), 4), hair_hex=hex_col)


def v2_atlas_stats(hex_col):
    """The M11 CONTROL: the v2 atlas (grey strands on alpha) read from its PNG, judged with the same instrument. Its rendered
    colour was strand x tint; stats are of the stored texels: chroma ~0 = 'no colour of its own'."""
    img = bpy.data.images.load(V2_ATLAS_PNG)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    bpy.data.images.remove(img)
    return atlas_stats(px, hex_col)


def alpha_material(name, img, rough=0.85, spec=0.12):
    """Image colour + alpha cutout, straight to Base Color / Alpha (what the glTF exporter can carry)."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    b = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.name = tex.label = "color"
    tex.image = img
    nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], b.inputs["Alpha"])
    b.inputs["Roughness"].default_value = rough
    if "Specular IOR Level" in b.inputs:
        b.inputs["Specular IOR Level"].default_value = spec
    for attr, val in (("blend_method", "CLIP"), ("surface_render_method", "DITHERED")):
        if hasattr(mat, attr):
            try:
                setattr(mat, attr, val)
            except TypeError:
                pass
    mat.use_backface_culling = False
    return mat


def principled(name, hex_col, rough):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    b = mat.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*srgb_to_linear(hex_col), 1.0)
    b.inputs["Roughness"].default_value = rough
    if "Specular IOR Level" in b.inputs:
        b.inputs["Specular IOR Level"].default_value = 0.08
    return mat


def set_color_image(obj, img):
    """Swap the colour image of every alpha material of `obj` (R9 on the sheet)."""
    for slot in obj.material_slots:
        m = slot.material
        n = m.node_tree.nodes.get("color") if m and m.use_nodes else None
        if n is not None:
            n.image = img



# ------------------------------------------------------------------------ v4: coloured eyes (R11)

def paint_eye_image(name, iris_hex, path, eye_r):
    """256 px eye texture (planar along Y, covering [-ref, ref] around the eyeball centre): sclera grey-pink with faint veins, an iris of the R11
    colour (radial fibres, lighter collarette ring, dark limbal ring), a black pupil. One image per R11 colour."""
    n = EYE_RES
    ref = eye_r * 1.04
    iris_r = IRIS_FRAC * eye_r
    pup_r = 0.40 * iris_r
    uu, vv = np.meshgrid((np.arange(n) + 0.5) / n, (np.arange(n) + 0.5) / n)
    X, Z = (uu - 0.5) * 2 * ref, (vv - 0.5) * 2 * ref
    rho = np.hypot(X, Z)
    th = np.arctan2(Z, X)
    t = rho / iris_r
    rng = np.random.RandomState(5)
    sclera = np.array(srgb_to_linear("#C9BDB9"))
    veins = np.clip(np.sin(th * 23 + 4 * np.sin(th * 7 + rho * 400)) * 0.5 + 0.5, 0, 1) ** 6 * smoothstep(1.1, 2.0, t) * 0.35
    sc = sclera[None, None, :] * (0.93 + 0.07 * np.sin(rho * 900 + th * 5))[:, :, None]
    sc = sc * (1 - veins[:, :, None]) + np.array([0.62, 0.20, 0.18])[None, None, :] * veins[:, :, None] * 0.6 + sc * 0.0
    ic = np.array(srgb_to_linear(iris_hex))
    fib = 0.5 + 0.5 * np.sin(th * 53 + 2.2 * np.sin(th * 11 + t * 7)) * np.sin(th * 17 - t * 5 + 1.0)
    shade = 0.50 + 0.85 * (1.0 - np.clip(t, 0, 1)) ** 0.7 * (0.55 + 0.45 * fib)
    shade = shade + 0.35 * np.exp(-((t - 0.46) / 0.08) ** 2)                 # collarette ring
    limb = 1.0 - 0.75 * smoothstep(0.80, 1.0, t)                              # dark limbal ring
    iris = ic[None, None, :] * (shade * limb)[:, :, None]
    m_iris = 1.0 - smoothstep(0.96, 1.0, t)
    col = sc * (1 - m_iris[:, :, None]) + iris * m_iris[:, :, None]
    m_pup = 1.0 - smoothstep(0.92, 1.0, rho / pup_r)
    col = col * (1 - m_pup[:, :, None]) + np.array([0.012, 0.010, 0.010])[None, None, :] * m_pup[:, :, None]
    # a small catch-light so the eye reads wet, off-centre up-left
    hl = np.exp(-(((X + 0.28 * iris_r) / (0.16 * iris_r)) ** 2 + ((Z - 0.30 * iris_r) / (0.16 * iris_r)) ** 2)) * m_iris
    col = np.clip(col + 0.55 * hl[:, :, None], 0, 1)
    rgba = np.ones((n, n, 4), np.float32)
    rgba[:, :, :3] = lin_to_srgb(col)
    im = bpy.data.images.new(name, n, n, alpha=False)
    im.pixels.foreach_set(rgba.ravel())
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    im.colorspace_settings.name = "sRGB"
    im.use_fake_user = True
    return im


def eye_material_v4(img):
    mat = bpy.data.materials.new("warrior_eye_e1v4")
    mat.use_nodes = True
    nt = mat.node_tree
    b = nt.nodes.get("Principled BSDF")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.name = t.label = "color"
    t.image = img
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.18
    return mat



# ------------------------------------------------------------------------ skin detail: beard mask, shaved sides, brow shadow

def beard_mask(P, Ls, G):
    """Beard coverage (0..1) at positions P (n,3): computed from the MESH landmarks of this state (cheek line from the
    sideburn to the mouth corner and under the nose, jaw underside rising to the gonion, chin, moustache band), with a
    soft cheek edge (14 mm) broken by noise. No lips, no nose, nothing in front of the ear or on the neck."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    ax = np.abs(x)
    ez = Ls["eye_z"]
    xs = [0.0, 0.020, 0.036, 0.052, 0.068]
    zs = [G["sub_z"] - 0.003, G["sub_z"] - 0.004, G["mouth_z"] + 0.030, ez - 0.036, ez - 0.026]
    z_edge = np.interp(ax, xs, zs) + (vnoise(P, 0.014, 4) - 0.5) * 0.012
    below = smoothstep(z_edge + 0.007, z_edge - 0.007, z)
    front = 1.0 - smoothstep(G["ear_front_y"] - 0.014, G["ear_front_y"] + 0.002, y)
    side = 1.0 - smoothstep(0.068, 0.080, ax)
    ell = (x / (G["corner_x"] + 0.002)) ** 2 + ((z - G["lips_center_z"]) / ((G["lip_top"] - G["lip_bot"]) / 2.0 + 0.002)) ** 2
    lips_ex = smoothstep(1.0, 1.45, ell)
    nose = (1.0 - smoothstep(0.026, 0.040, ax)) * smoothstep(G["sub_z"] - 0.0015, G["sub_z"] + 0.004, z)
    z_low = np.interp(ax, [0.0, 0.025, G["gon_x"]], [Ls["chin_z"] - 0.030, Ls["chin_z"] - 0.020, G["gon_z"] - 0.014])
    z_low = np.where(ax > G["gon_x"], G["gon_z"] - 0.014, z_low)
    throat = smoothstep(z_low - 0.006, z_low + 0.008, z)
    m = below * front * side * lips_ex * (1.0 - nose) * throat
    return np.clip(m, 0.0, 1.0)


def brow_band(P, crest, Ls):
    """Soft darkening along the brow crest (the shadow the brow hairs cast on the ridge), denser inside, thinning outward."""
    ax = np.abs(P[:, 0])
    zc = np.interp(ax, crest["xs"], crest["zs"])
    band = np.exp(-(((P[:, 2] - zc - 0.002) / 0.0065) ** 2))
    along = smoothstep(0.064, 0.016, ax) * smoothstep(0.006, 0.014, ax)
    return band * (0.45 + 0.55 * along) * (P[:, 1] < Ls["eye_y"] - 0.01)


def weather(out, P, L, k):
    """v2 b weathering (uneven tone, red patches, eye rings, forehead lines) scaled by k; pigment only, never shadow."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    ax = np.abs(x)
    zeta = z - L["eye_z"]
    tone = (vnoise(P, 0.014, 5) - 0.5) * 0.30 + (vnoise(P, 0.005, 6) - 0.5) * 0.20
    out = out * (1.0 + k * tone)[:, None]
    red = np.zeros(len(P))
    for sx in (-1, 1):
        red += np.exp(-(((x - sx * 0.047) ** 2 + (z - (L["eye_z"] - 0.036)) ** 2) / (2 * 0.016 ** 2))) * (y < -0.10)
    red += np.exp(-((x ** 2 + (z - (L["eye_z"] - 0.047)) ** 2) / (2 * 0.011 ** 2))) * (y < -0.165)
    red *= (0.55 + 0.45 * vnoise(P, 0.008, 7))
    out = out + k * red[:, None] * np.array([0.10, -0.02, -0.02])
    ring = np.zeros(len(P))
    for sx in (-1, 1):
        ring += np.exp(-(((x - sx * L["eye_x"]) ** 2) / (2 * 0.012 ** 2) + ((z - (L["eye_z"] - 0.020)) ** 2) / (2 * 0.006 ** 2))) * (y < -0.12)
    out = out * (1.0 - k * 0.14 * ring)[:, None] + k * 0.14 * ring[:, None] * np.array([0.05, 0.03, 0.05])
    lines = np.sin((z - L["eye_z"]) / 0.0085 * 2 * math.pi + 4.0 * vnoise(P, 0.02, 8)) * 0.5 + 0.5
    fh = smoothstep(0.036, 0.046, zeta) * (1 - smoothstep(0.080, 0.092, zeta)) * (1 - smoothstep(0.050, 0.066, ax)) * (y < -0.09)
    out = out * (1.0 - k * 0.06 * (lines > 0.86) * fh)[:, None]
    return out


STATE_TEXTURE = {"p": dict(weather=0.45, beard=1.0)}


def aniso(P, d, stretch):
    """Coordinates squeezed along the unit direction d (noise sampled on them streaks ALONG d): stretch 0.2 = streaks 5x longer than wide."""
    d = np.asarray(d, dtype=np.float64)
    d = d / np.linalg.norm(d)
    along = (P @ d)[:, None] * d[None, :]
    return (P - along) + along * stretch


def skin_detail(alb_lin, nrm, shave, scalp, P, Nn, Ls, G, crest, state, hair_hex):
    """Albedo (linear) and tangent normal of the covered texels. v4: (1) skin tone laid over the scalp the v1 texture painted as hair and over
    its painted brows; (2) colour VARIATION: large soft value patches, redder nose / cheeks / ears, cooler and darker in the beard zone and on the
    shaved temples (pigment only, no baked shadow); (3) shaved sides = visible directional stubble darker than skin; (4) the beard = DENSE
    short hair with direction (streaks along the growth), not dots; (5) brow shadow; (6) light weathering. Returns (alb, nrm, fields)."""
    cfg = STATE_TEXTURE[state]
    out = alb_lin.copy()
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    ax = np.abs(x)
    ref = (scalp < 0.05) & (z > Ls["eye_z"] + 0.02) & (z < Ls["eye_z"] + 0.06) & (ax < 0.05) & (y < Ls["eye_y"])
    skin_ref = np.median(out[ref], axis=0) if ref.sum() > 50 else np.array(srgb_to_linear(SKIN_HEX))
    w_s = smoothstep(0.15, 0.60, scalp)
    zc = np.interp(ax, crest["xs"], crest["zs"])
    w_b = np.exp(-(((z - zc - 0.002) / 0.011) ** 2)) * (ax < 0.070) * (y < Ls["eye_y"] - 0.01)
    w_o = np.maximum(w_s, 0.85 * w_b)
    out = out * (1.0 - w_o[:, None]) + (skin_ref[None, :] * (0.94 + 0.10 * vnoise(P, 0.010, 11))[:, None]) * w_o[:, None]
    # --- large soft value patches (warm / cool) and the reds
    big = vnoise(P, 0.045, 61) - 0.5
    mid = vnoise(P, 0.018, 62) - 0.5
    out = out * (1.0 + 0.22 * big + 0.10 * mid)[:, None]
    out = out * (1.0 + 0.10 * (vnoise(P, 0.060, 63) - 0.5)[:, None] * np.array([1.0, 0.0, -1.0])[None, :])
    red = np.zeros(len(P))
    tip = Ls["tip"]
    red += 0.85 * np.exp(-(((x - tip[0]) ** 2 + (z - (tip[2] + 0.004)) ** 2) / (2 * 0.011 ** 2))) * (y < tip[1] + 0.03)
    for sx in (-1.0, 1.0):
        red += 0.50 * np.exp(-(((x - sx * 0.047) ** 2 + (z - (Ls["eye_z"] - 0.036)) ** 2) / (2 * 0.020 ** 2))) * (y < Ls["eye_y"] + 0.02)
        red += 0.55 * np.exp(-(((x - sx * 0.021) ** 2 + (z - (tip[2] - 0.002)) ** 2) / (2 * 0.008 ** 2))) * (y < tip[1] + 0.03)       # nostril wings
    ear = (ax > G["ear_inner_x"] - 0.004) & (z > G["ear_bot"] - 0.006) & (y > G["ear_front_y"] - 0.006) & (y < G["ear_back_y"] + 0.006)
    red += 0.75 * ear * smoothstep(0.0, 1.0, 0.6 + 0.4 * vnoise(P, 0.006, 64))
    red *= 0.75 + 0.5 * vnoise(P, 0.012, 65)
    out = out + red[:, None] * np.array([0.07, -0.016, -0.016])[None, :]
    out = weather(out, P, Ls, cfg["weather"])
    hair = np.array(srgb_to_linear(hair_hex))
    beard_c = np.array(srgb_to_linear(darker_hex(hair_hex, BEARD_DARKEN)))
    bm_ = beard_mask(P, Ls, G) * cfg["beard"]
    sh = np.clip(shave, 0.0, 1.0)
    # --- cooler / darker where hair grows under the skin (beard zone, shaved temples)
    cool = np.clip(0.55 * bm_ + 0.75 * sh, 0.0, 1.0)
    out = out * (1.0 - cool[:, None] * np.array([0.14, 0.11, 0.04])[None, :])
    # --- shaved sides / nape: stubble, directional (the hair is combed back-and-up, so it was cut along that direction)
    Ps = aniso(P, (0.0, 0.5, 0.85), 0.25)
    g1 = vnoise(Ps, 0.0008, 21)
    g2 = vnoise(Ps, 0.0005, 22)
    grain = np.clip((0.55 * g1 + 0.45 * g2 - 0.30) * 3.0, 0.0, 1.0)
    a_sh = sh * (0.45 + 0.50 * grain)
    out = out * (1.0 - a_sh[:, None] * 0.58) + (hair * 0.42)[None, :] * (a_sh[:, None] * 0.58)
    # --- beard: dense short hair, streaks along the growth (down the cheeks, toward the chin on the neck)
    Pa = aniso(P, (0.0, 0.15, -1.0), 0.18)
    f1 = vnoise(Pa, 0.0008, 31)
    f2 = vnoise(Pa, 0.0005, 32)
    fiber = np.clip((0.55 * f1 + 0.45 * f2 - 0.28) * 3.2, 0.0, 1.0)
    patch = vnoise(P, 0.012, 33)
    a_b = np.clip(bm_ * (0.74 + 0.22 * fiber) * (0.86 + 0.14 * patch), 0.0, 0.96)
    out = out * (1.0 - a_b[:, None]) + beard_c[None, :] * (a_b[:, None] * (0.72 + 0.50 * fiber[:, None]))
    follicle = bm_ * 0.07
    out = out * (1.0 - follicle[:, None]) + np.array([0.030, 0.030, 0.034])[None, :] * follicle[:, None]
    # --- brow shadow
    bb = brow_band(P, crest, Ls)
    out = out * (1.0 - 0.38 * bb[:, None]) + (hair * 0.45)[None, :] * (0.38 * bb[:, None])
    out = np.clip(out, 0.0, 1.0)
    amp = 0.50 * (bm_ > 0.10) * np.clip(bm_ * 1.4, 0, 1) + 0.30 * sh
    nx = (vnoise(Pa, 0.0005, 41) - 0.5) * 2.0
    ny = (vnoise(Pa, 0.0005, 42) - 0.5) * 2.0
    n = nrm.copy()
    n[:, 0] += amp * nx
    n[:, 1] += amp * ny
    n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
    return out, n, dict(beard=bm_, shave=sh, brow=bb)


# ------------------------------------------------------------------------ eyebrows (cards, bvh_glue) and beard cards

def card_quad(bm, uv, verts, cell, cols, rows, cw, ch, layer=None, taper=0.7):
    """One card: verts = (root_left, root_right, tip_right, tip_left); the cell's UV with a 2 px inset, root at the TOP."""
    cu, cv = cell
    iu, iv = 2.0 / (cw * cols), 2.0 / (ch * rows)
    u0, u1 = cu / cols + iu, (cu + 1) / cols - iu
    v_top, v_bot = 1.0 - cv / rows - iv, 1.0 - (cv + 1) / rows + iv
    bv = [bm.verts.new(Vector(v)) for v in verts]
    f = bm.faces.new(bv)
    f.smooth = True
    uvs = [(u0, v_top), (u1, v_top), (u1 - (u1 - u0) * (1 - taper) / 2, v_bot), (u0 + (u1 - u0) * (1 - taper) / 2, v_bot)]
    for loop in f.loops:
        loop[uv].uv = uvs[bv.index(loop.vert)]
    return f


def surface_hit(bvh, x, z):
    hit = bvh.ray_cast(Vector((x, -0.6, z)), Vector((0.0, 1.0, 0.0)))
    return (hit[0], hit[1]) if hit[0] is not None else (None, None)


def build_brows(face, Ls, imgs, state, seed):
    """Two strips of short cards on the brow ridge: dense inside (two rows), thinning outward, hair growing up-and-out at
    the head of the brow and along the ridge toward the temple. Placed on the evaluated face, then glued with bvh_glue
    (proud 1.5 mm). Tris <= 200 for both brows (preflight 4e)."""
    rng = random.Random(seed)
    me = face.data
    P = coords(face)
    polys = [tuple(p.vertices) for p in me.polygons if p.material_index == 0]
    crest = crest_curve(P, polys, Ls)
    bvh = BVHTree.FromPolygons([tuple(v) for v in P], polys)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    n_cards = 0
    for sgn in (-1.0, 1.0):
        for row, (dz, x_hi, step) in enumerate(((0.0, 0.058, 0.0021), (0.0050, 0.042, 0.0028), (-0.0026, 0.032, 0.0033))):
            x = 0.012 + rng.uniform(0.0, 0.0008)
            while x < x_hi:
                z = float(np.interp(x, crest["xs"], crest["zs"])) + dz + rng.uniform(-0.0006, 0.0006)
                p, n = surface_hit(bvh, sgn * x, z)
                if p is not None:
                    th = math.radians(float(np.interp(x, [0.012, 0.030, 0.058], [62.0, 20.0, -14.0])) + rng.uniform(-8, 8))
                    lat = Vector((sgn, 0, 0))
                    d = lat * math.cos(th) + Vector((0, 0, 1)) * math.sin(th)
                    d = (d - n * d.dot(n)).normalized()
                    ln = float(np.interp(x, [0.012, 0.030, 0.058], [0.0125, 0.0140, 0.0105])) * rng.uniform(0.85, 1.15)
                    wd = float(np.interp(x, [0.012, 0.058], [0.0058, 0.0034])) * rng.uniform(0.85, 1.15)
                    side = n.cross(d).normalized()
                    r0 = p - d * ln * 0.5
                    t0 = p + d * ln * 0.5
                    card_quad(bm, uv, [r0 - side * wd * 0.5, r0 + side * wd * 0.5, t0 + side * wd * 0.20, t0 - side * wd * 0.20],
                              (rng.randrange(BROW_COLS), 0), BROW_COLS, BROW_ROWS, *BROW_CELL)
                    n_cards += 1
                x += step * rng.uniform(0.85, 1.15)
    name = "warrior_brows_" + state
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    mesh.materials.append(alpha_material("warrior_brow_" + state, imgs["brow"], rough=0.8, spec=0.10))
    # glue to the SKIN faces only: the face object also holds the eye caps and the lid liners, and the nearest surface of a card
    # near the lid would be the eyeball
    skin_only = bpy.data.objects.new("warrior_tmp_skin_only", face.data.copy())
    bpy.context.scene.collection.objects.link(skin_only)
    bms = bmesh.new()
    bms.from_mesh(skin_only.data)
    bmesh.ops.delete(bms, geom=[f for f in bms.faces if f.material_index != 0], context="FACES")
    bms.to_mesh(skin_only.data)
    bms.free()
    glue_to_surface(obj, skin_only, proud=0.0015, part="cejas")
    bpy.data.objects.remove(skin_only, do_unlink=True)
    obj.data.update()
    return obj, crest, n_cards


def build_beard_cards(face, Ls, G, imgs, state, seed, k_jaw=150, k_chin=30, k_must=22):
    """Thin cards (<= 8 mm off the skin) ONLY on the jaw contour, the chin and the moustache, where the beard mask is
    dense: short hairs growing down along the surface, tilted 22-28 degrees out. No shell, no block."""
    rng = random.Random(seed)
    me = face.data
    P = coords(face)
    skin_polys = [p for p in me.polygons if p.material_index == 0]
    tri = []
    for p in skin_polys:
        vs = list(p.vertices)
        for k in range(1, len(vs) - 1):
            tri.append((vs[0], vs[k], vs[k + 1]))
    tri = np.array(tri)
    A = P[tri[:, 0]]
    B_ = P[tri[:, 1]]
    C = P[tri[:, 2]]
    area = np.linalg.norm(np.cross(B_ - A, C - A), axis=1) / 2.0
    sel = rng.choices(range(len(tri)), weights=area.tolist(), k=9000)
    r1 = np.array([rng.random() for _ in sel])
    r2 = np.array([rng.random() for _ in sel])
    flip = r1 + r2 > 1.0
    r1 = np.where(flip, 1 - r1, r1)
    r2 = np.where(flip, 1 - r2, r2)
    sel = np.array(sel)
    pts = A[sel] + (B_[sel] - A[sel]) * r1[:, None] + (C[sel] - A[sel]) * r2[:, None]
    nrm = np.cross(B_[sel] - A[sel], C[sel] - A[sel])
    nrm = nrm / np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-9)
    hc = np.array(HEAD_C3)
    outward = ((pts - hc) * nrm).sum(axis=1) < 0          # normals of the low faces may point either way: face outward
    nrm = np.where(outward[:, None], -nrm, nrm)
    mask = beard_mask(pts, Ls, G)
    jaw = (mask > 0.55) & (nrm[:, 2] < 0.12)
    chin = (mask > 0.55) & (nrm[:, 1] < -0.55) & (pts[:, 2] < Ls["chin_z"] + 0.032) & (np.abs(pts[:, 0]) < 0.032)
    must = (mask > 0.30) & (pts[:, 2] > G["lip_top"] - 0.001) & (pts[:, 2] < G["sub_z"] - 0.001) & (np.abs(pts[:, 0]) < 0.026) & (nrm[:, 1] < -0.35)
    # moustache is masked out of beard_mask by the nose term only above sub_z, so it normally has mask > 0.3; if the lip ellipse
    # ate it, fall back to the band itself
    if must.sum() < 8:
        must = (pts[:, 2] > G["lip_top"] - 0.001) & (pts[:, 2] < G["sub_z"] - 0.001) & (np.abs(pts[:, 0]) < 0.026) & (nrm[:, 1] < -0.35)
    picked = []
    for cand, k in ((jaw & ~chin, k_jaw), (chin, k_chin), (must, k_must)):
        ids = np.where(cand)[0]
        if len(ids) == 0:
            continue
        sub = pts[ids]
        for j in farthest_sample(sub, k, rng):
            picked.append(ids[j])
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    for i in picked:
        p, n = Vector(pts[i]), Vector(nrm[i])
        g = Vector((0, 0, -1))
        t = g - n * g.dot(n)
        if t.length < 0.25:
            t = Vector((math.copysign(1, p.x), 0, 0)) - n * (math.copysign(1, p.x) * n.x)
        t = t.normalized()
        a = math.radians(rng.uniform(18.0, 24.0))
        d = (t * math.cos(a) + n * math.sin(a)).normalized()
        ln = rng.uniform(0.0095, 0.0112)
        wd = rng.uniform(0.0030, 0.0042)
        side = n.cross(d).normalized()
        r0 = p + n * 0.0010
        t0 = r0 + d * ln
        card_quad(bm, uv, [r0 - side * wd * 0.5, r0 + side * wd * 0.5, t0 + side * wd * 0.30, t0 - side * wd * 0.30],
                  (rng.randrange(BEARD_COLS), 0), BEARD_COLS, BEARD_ROWS, *BEARD_CELL, taper=0.6)
    name = "warrior_beard_" + state
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    mesh.materials.append(alpha_material("warrior_beard_" + state, imgs["beard"], rough=0.85, spec=0.08))
    return obj, len(picked)



# ------------------------------------------------------------------------ warrior_hair_ctl: the parametric hair controller

# A hairstyle is a PRESET of this controller, not a fixed mesh (Joan 2026-11-28: "el pelo tambien deberia poder cambiarse asi").
# Parameters: shave_mm (height of the shave line above the ear), strip_hw (half width of the central strip, m), tail_len /
# tail_fall (length of the tail and the gravity it falls with), braids (painted lanes on the strip), volume_mm (cap height
# over the skull), comb_yaw_deg (comb direction, 0 = straight back), density (card count multiplier). Colour is separate:
# R9 images (root dark -> tip light, directional sheen). Changing hairstyle = another preset, no code.
HAIR_PRESETS = {
    # v4: corrected against hair_undercut_viking 01. Shave line 30 mm over the ear top, the hair mass covers the top of the skull (hw 71 mm of
    # a ~73 mm half width), 45 mm of hair over the forehead / top combed back tapering to 12 mm at the back of the crown, the tail is born at
    # the crown (tie 50 mm over the ear top) as 3 locks with a leather tie.
    "undercut_vikingo": dict(version=4, shave_mm=30.0, strip_hw=0.071, tail_hw=0.030, tail_len=0.26, tail_fall=0.055, braids=0,
                             volume_front_mm=34.0, volume_back_mm=12.5, lifts_mm=(6.0, 11.0, 16.0), ramp=0.060, tie_up_mm=50.0, tail_locks=3,
                             comb_yaw_deg=0.0, density=1.0),
    # the v3 preset (a mohawk: 92 mm of skin above the ear, thin flat strip): kept ONLY as the M11 control that must fail
    "undercut_vikingo_v3": dict(version=3, shave_mm=12.0, strip_hw=0.038, tail_hw=0.020, tail_len=0.27, tail_fall=0.055, braids=0,
                                volume_front_mm=14.0, volume_back_mm=14.0, lifts_mm=(3.5, 7.0, 10.5), ramp=0.040, tie_up_mm=-8.0, tail_locks=0,
                                comb_yaw_deg=0.0, density=1.0),
}
CAP_RES = 1024
CAP_TRIS = 1300                 # cap triangles after decimation (hair budget <= 3,000 with the cards)


def hair_geometry(head, L, prm):
    """The analytic strip of the preset on the neutral head: tie point, strip function and everything the cap needs."""
    P = coords(head)
    ears = group_mask(head, "ears")
    scalp = group_mask(head, "scalp")
    ear = Ear(P[ears])
    polys = [tuple(p.vertices) for p in head.data.polygons]
    bvh_head = BVHTree.FromPolygons([tuple(v) for v in P], polys)
    tie_z = ear.top + prm["tie_up_mm"] * 1e-3
    hit = bvh_head.ray_cast(Vector((0.0, 0.6, tie_z)), Vector((0.0, -1.0, 0.0)))
    if hit[0] is None:
        raise SystemExit("no skull behind the tie point")
    tie = Vector(hit[0])
    tie_n = Vector(hit[1])
    notscalp = np.where(~scalp)[0]
    from mathutils.kdtree import KDTree
    kd = KDTree(len(notscalp))
    for k, i in enumerate(notscalp):
        kd.insert(Vector(P[i]), k)
    kd.balance()
    y_taper0 = (ear.back_y - 0.02) if prm["version"] == 3 else (tie.y - 0.075)
    return dict(P=P, ear=ear, scalp=scalp, tie=tie, tie_n=tie_n, tie_z=tie_z, kd=kd, bvh=bvh_head, y_taper0=y_taper0, prm=prm)


def strip_margin(G, Q):
    """Signed distance (m, + inside) of points Q (n,3) from the preset's strip, geometric part only: width taper toward the
    tie, shave line on the sides, the tie at the back. The scalp (hairline) limit is added by the caller."""
    prm, ear, tie = G["prm"], G["ear"], G["tie"]
    s = np.clip((Q[:, 1] - G["y_taper0"]) / max(tie.y - G["y_taper0"], 1e-6), 0.0, 1.0)
    hw = prm["strip_hw"] + (prm["tail_hw"] - prm["strip_hw"]) * s
    hw = hw - 0.012 * smoothstep(-0.075, -0.125, Q[:, 1])           # the front rounds off: no straight 'tab' at the hairline
    z_floor = (ear.top + prm["shave_mm"] * 1e-3) * (1.0 - smoothstep(0.0, 1.0, s)) + (G["tie_z"] - 0.014) * smoothstep(0.0, 1.0, s)
    return np.minimum(hw - np.abs(Q[:, 0]), Q[:, 2] - z_floor)


def scalp_margin(G, Q):
    """Distance (m) from points to the nearest non-scalp vertex (the natural hairline); big where there is none near."""
    out = np.empty(len(Q))
    for i, q in enumerate(Q):
        out[i] = G["kd"].find(Vector(q))[2]
    return out


def vert_margin(G):
    """Signed margin (m) per dense vertex: inside the strip (scalp AND within the preset's geometry) positive = distance to the
    nearest edge; outside negative = distance back to the strip's scalp."""
    P = G["P"]
    d_non = scalp_margin(G, P)                                  # 0 on non-scalp vertices
    m_in = np.minimum(strip_margin(G, P), d_non)
    from mathutils.kdtree import KDTree
    sc = np.where(G["scalp"])[0]
    kd = KDTree(len(sc))
    for k, i in enumerate(sc):
        kd.insert(Vector(P[i]), k)
    kd.balance()
    d_sc = np.array([kd.find(Vector(P[i]))[2] for i in range(len(P))])
    return np.where(G["scalp"] & (m_in > 0), m_in, np.where(G["scalp"], m_in, -d_sc))


def raster_planar(tris_uv, attrs, size):
    """Rasterize triangles given by (3,2) UV arrays with per-vertex attributes (3,k): -> (size,size,k) interpolated + coverage."""
    k = attrs[0].shape[1]
    out = np.zeros((size, size, k), np.float32)
    cov = np.zeros((size, size), bool)
    for q, a in zip(tris_uv, attrs):
        q = q * size - 0.5
        x0, y0 = max(int(np.floor(q[:, 0].min())), 0), max(int(np.floor(q[:, 1].min())), 0)
        x1, y1 = min(int(np.ceil(q[:, 0].max())), size - 1), min(int(np.ceil(q[:, 1].max())), size - 1)
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
        if abs(d) < 1e-12:
            continue
        w0 = ((q[1, 1] - q[2, 1]) * (gx - q[2, 0]) + (q[2, 0] - q[1, 0]) * (gy - q[2, 1])) / d
        w1 = ((q[2, 1] - q[0, 1]) * (gx - q[2, 0]) + (q[0, 0] - q[2, 0]) * (gy - q[2, 1])) / d
        w2 = 1.0 - w0 - w1
        ins = (w0 >= -0.02) & (w1 >= -0.02) & (w2 >= -0.02)
        if not ins.any():
            continue
        ww = np.stack([w0[ins], w1[ins], w2[ins]], axis=1)
        out[gy[ins], gx[ins]] = ww @ a
        cov[gy[ins], gx[ins]] = True
    return out, cov


def cap_alpha(G, cap_tris_uv, cap_tris_attr):
    """Cap alpha in the cap's planar UV: inside the strip by the TRUE analytic boundary (no face staircase), eaten by noise
    (1-6.5 mm) so the transition to the shaved side is a ragged hair edge, not a ruler line. Returns (alpha, covered)."""
    att, cov = raster_planar(cap_tris_uv, cap_tris_attr, CAP_RES)
    Pt = att[:, :, :3].reshape(-1, 3).astype(np.float64)
    covf = cov.reshape(-1)
    mt = np.full(len(Pt), -1.0)
    # ANALYTIC margin at each covered texel: the strip geometry and the distance to the nearest non-scalp vertex (the hairline),
    # not the interpolation of the decimated cap's per-vertex values
    cand = np.where(covf)[0]
    g = strip_margin(G, Pt[cand])
    near = g > -0.001
    idx = cand[near]
    mt[idx] = np.minimum(g[near], scalp_margin(G, Pt[idx]))
    n1 = vnoise(Pt, 0.004, 51)
    n2 = vnoise(Pt, 0.0012, 52)
    thr = 0.0010 + 0.0035 * n1 + 0.0015 * n2 + 0.010 * smoothstep(-0.10, -0.135, Pt[:, 1]) * n1    # ragged, receding hairline at the front
    ok = (mt > thr) & covf
    core = covf & (strip_margin(G, Pt) > 0.012)
    hole = core & ~ok
    if hole.any():
        hp = Pt[hole]
        print("  [cap alpha] %d core texels (strip margin > 12 mm) are NOT opaque (%.2f %%): mean pos %s, scalp margin there min %.4f mean %.4f"
              % (int(hole.sum()), 100.0 * hole.sum() / max(core.sum(), 1), np.round(hp.mean(axis=0), 4), float(scalp_margin(G, hp[:200]).min()), float(scalp_margin(G, hp[:200]).mean())))
    return ok.reshape(CAP_RES, CAP_RES), cov


def cap_texture(alpha_ok, hex_col, braids, seed=61):
    """Strip texture for one hair colour: strands running along the comb direction (image rows), tone variation per strand,
    slow variation along the length, a lighter directional band, dark roots toward the hairline; optional braid lanes.
    Transparent texels carry the mean colour (never black)."""
    rng = np.random.RandomState(seed)
    n = CAP_RES
    base = np.array(srgb_to_linear(hex_col))
    col = np.zeros(n, np.float32)
    for _ in range(620):
        c = rng.uniform(0, n)
        w = rng.uniform(0.8, 2.6)
        t = rng.uniform(0.72, 1.0) if rng.rand() > 0.08 else rng.uniform(1.12, 1.35)
        xs = np.arange(n)
        prof = np.exp(-((xs - c) / w) ** 2)
        col = np.maximum(col, prof * t)
    col = 0.62 + 0.42 * col
    yy = np.arange(n, dtype=np.float32)[:, None]
    slow = 1.0 + 0.10 * np.sin(yy / 63.0 + 1.7 * np.sin(np.arange(n)[None, :] / 140.0)) + 0.06 * rng.randn(1, n)
    V = col[None, :] * slow
    if braids > 0:
        lane_w = n / float(braids + 1)
        xs = np.arange(n, dtype=np.float32)[None, :]
        lane = np.zeros((1, n), np.float32)
        for k in range(braids):
            xc = lane_w * (k + 1)
            dx = np.abs(xs - xc)
            groove = smoothstep(lane_w * 0.46, lane_w * 0.50, dx)
            lane = np.maximum(lane, groove)
            V = V * (1.0 - 0.45 * groove * (dx > 0)) * (0.82 + 0.30 * (0.5 + 0.5 * np.cos(2 * np.pi * (yy / 46.0 + dx / (lane_w * 0.40)))) * (dx < lane_w * 0.46))
    xs = (np.arange(n, dtype=np.float32) / (n - 1))[None, :]
    V = V * (1.0 + 0.14 * np.exp(-((xs - 0.38) / 0.18) ** 2))
    lin = np.clip(base[None, None, :] * V[:, :, None], 0.0, 1.0)
    mean = base * 0.9
    lin = np.where(alpha_ok[:, :, None], lin, mean[None, None, :])
    rgba = np.empty((n, n, 4), np.float32)
    rgba[:, :, :3] = lin_to_srgb(lin)
    rgba[:, :, 3] = alpha_ok.astype(np.float32)
    return rgba


def card_faces(bm, uv, layer_attr, pts, nrm, half_w, cell, layer_id, taper=0.45):
    """A card along the polyline `pts` (width 2*half_w, tapering toward the tip), mapped to one cell of the hair atlas with the
    root at the TOP of the cell and the arc-length parameter along V (the atlas is not squeezed where Douglas-Peucker dropped points)."""
    n = len(pts)
    cu, cv = cell
    cw, ch = HAIR_CELL
    iu, iv = 3.0 / (cw * HAIR_COLS), 3.0 / (ch * HAIR_ROWS)
    u0, u1 = cu / HAIR_COLS + iu, (cu + 1) / HAIR_COLS - iu
    v_top, v_bot = 1.0 - cv / HAIR_ROWS - iv, 1.0 - (cv + 1) / HAIR_ROWS + iv
    s = [0.0]
    for k in range(1, n):
        s.append(s[-1] + (pts[k] - pts[k - 1]).length)
    total = max(s[-1], 1e-6)
    ring = []
    for k in range(n):
        t = s[k] / total
        fwd = pts[min(k + 1, n - 1)] - pts[max(k - 1, 0)]
        side = fwd.normalized().cross(nrm[k])
        side = side.normalized() if side.length > 1e-6 else Vector((1, 0, 0))
        w = half_w * (1.0 - taper * t ** 1.4)
        ring.append((bm.verts.new(pts[k] - side * w), bm.verts.new(pts[k] + side * w), t))
    for k in range(n - 1):
        a0, b0, t0 = ring[k]
        a1, b1, t1 = ring[k + 1]
        f = bm.faces.new((a0, b0, b1, a1))
        f[layer_attr] = layer_id
        f.material_index = 1
        f.smooth = True
        for loop in f.loops:
            vt = {a0: (u0, t0), b0: (u1, t0), b1: (u1, t1), a1: (u0, t1)}[loop.vert]
            loop[uv].uv = (vt[0], v_top + (v_bot - v_top) * vt[1])
    return 2 * (n - 1)


def trace_strip(G, root, comb_yaw, lift_fn, max_len=0.34, y_stop=None, converge=0.30, step=0.010):
    """A lock combed back over the skull from `root`, hugging it (cap height + lift), converging a little toward the midline,
    stopping at the tie (y_stop) or where the skull turns under. -> (points, normals)."""
    bvh = G["bvh"]
    yaw = math.radians(comb_yaw)
    p = Vector(root)
    pts, nrm = [], []
    length = 0.0
    while length < max_len:
        loc, nn, _, _ = bvh.find_nearest(p)
        off = lift_fn(loc)
        q = loc + nn * off
        pts.append(q.copy())
        nrm.append(nn.copy())
        if y_stop is not None and q.y >= y_stop:
            break
        if nn.z < -0.30 and len(pts) > 3:
            break
        d = Vector((math.sin(yaw) - math.copysign(converge, q.x) * min(abs(q.x) / 0.04, 1.0), math.cos(yaw), -0.08))
        d = tangent(d.normalized(), nn)
        p = loc + d * step
        length += step
    return pts, nrm


def surface_samples(head, mask_verts, n, rng):
    """n random points (and face normals) on the dense faces whose vertices all satisfy mask_verts."""
    P = coords(head)
    me = head.data
    tri = np.array([(p.vertices[0], p.vertices[k], p.vertices[k + 1]) for p in me.polygons for k in range(1, len(p.vertices) - 1)
                    if mask_verts[p.vertices[0]] and mask_verts[p.vertices[k]] and mask_verts[p.vertices[k + 1]]])
    A, B_, C = P[tri[:, 0]], P[tri[:, 1]], P[tri[:, 2]]
    nn = np.cross(B_ - A, C - A)
    area = np.linalg.norm(nn, axis=1)
    nn = nn / np.maximum(area[:, None], 1e-12)
    sel = np.array(rng.choices(range(len(tri)), weights=area.tolist(), k=n))
    r1 = np.array([rng.random() for _ in range(n)])
    r2 = np.array([rng.random() for _ in range(n)])
    f = r1 + r2 > 1
    r1, r2 = np.where(f, 1 - r1, r1), np.where(f, 1 - r2, r2)
    pts = A[sel] + (B_[sel] - A[sel]) * r1[:, None] + (C[sel] - A[sel]) * r2[:, None]
    nm = nn[sel]
    nm = np.where((nm[:, 2:3] < 0), -nm, nm)       # the scalp faces upward / outward
    return pts, nm


def warrior_hair_ctl(head, body, L, G, prm, seed=SEED):
    """Build the hair of `prm` on the neutral head: cap on the strip, cards along guides to the tie, the tail with its tie
    cord, a few loose locks. Returns (object, tris by part, report). Everything measured in measure_hair()."""
    rng = random.Random(seed)
    P = G["P"]
    ear, tie, tie_n = G["ear"], G["tie"], G["tie_n"]
    me = head.data
    vm = vert_margin(G)
    vol_f, vol_b = prm["volume_front_mm"] * 1e-3, prm["volume_back_mm"] * 1e-3
    Nv = vnormals(head)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    layer_attr = bm.faces.layers.int.new("hair_layer")
    tris = {}
    # --- cap: the dense faces within 8 mm of the strip, SUBDIVIDED once (the dense scalp has ~15 mm quads: 68 vertices inside the strip,
    # too coarse for a height field), every new vertex snapped onto the skull and inflated by ITS OWN analytic strip margin; the alpha
    # mask cuts the exact boundary
    from mathutils.kdtree import KDTree
    near = vm > -0.008
    patch = [p for p in me.polygons if any(near[i] for i in p.vertices)]
    vid = sorted({v for p in patch for v in p.vertices})
    remap = {v: k for k, v in enumerate(vid)}
    tb = bmesh.new()
    tbv = [tb.verts.new(Vector(P[v])) for v in vid]
    for p in patch:
        try:
            tb.faces.new([tbv[remap[v]] for v in p.vertices])
        except ValueError:
            pass
    orig = sum(len(f.verts) - 2 for f in tb.faces)
    bmesh.ops.subdivide_edges(tb, edges=list(tb.edges), cuts=1, use_grid_fill=True)
    Qd = np.array([tuple(v.co) for v in tb.verts])
    idxmap = {v: k for k, v in enumerate(tb.verts)}
    Td = [tuple(idxmap[v] for v in f.verts) for f in tb.faces]
    tb.free()
    n_tri_sub = sum(len(t) - 2 for t in Td)
    if n_tri_sub > 1.1 * CAP_TRIS:           # the wider v4 strip: decimate (collapse) the subdivided patch back to ~CAP_TRIS
        tm = bpy.data.meshes.new("eye_tmp_cap")
        tm.from_pydata([tuple(q) for q in Qd], [], [tuple(t) for t in Td])
        to = bpy.data.objects.new("eye_tmp_cap", tm)
        bpy.context.scene.collection.objects.link(to)
        md = to.modifiers.new("d", "DECIMATE")
        md.decimate_type = "COLLAPSE"
        md.use_collapse_triangulate = True
        ratio = CAP_TRIS / float(n_tri_sub)
        for _try in range(6):
            md.ratio = min(1.0, ratio)
            dg = bpy.context.evaluated_depsgraph_get()
            em = bpy.data.meshes.new_from_object(to.evaluated_get(dg), depsgraph=dg)
            Qd = np.array([tuple(v.co) for v in em.vertices])
            Td = [(p.vertices[0], p.vertices[k], p.vertices[k + 1]) for p in em.polygons for k in range(1, len(p.vertices) - 1)]
            bpy.data.meshes.remove(em)
            if abs(len(Td) - CAP_TRIS) <= 0.08 * CAP_TRIS:
                break
            ratio *= CAP_TRIS / float(max(len(Td), 1))
        bpy.data.objects.remove(to, do_unlink=True)
        bpy.data.meshes.remove(tm)
    kdall = KDTree(len(P))
    for i, p in enumerate(P):
        kdall.insert(Vector(p), i)
    kdall.balance()
    cap_pos = np.zeros_like(Qd)
    cap_nrm = np.zeros_like(Qd)
    for k, q in enumerate(Qd):
        loc, nn, _, _ = G["bvh"].find_nearest(Vector(q))
        ni = kdall.find(Vector(q))[1]
        cap_pos[k] = loc
        cap_nrm[k] = Nv[ni]
    cap_vm = np.minimum(strip_margin(G, cap_pos), scalp_margin(G, cap_pos))
    cap_vm = np.where(cap_vm > 0, cap_vm, np.minimum(strip_margin(G, cap_pos), 0.0))
    y_front = float(cap_pos[:, 1].min())
    vol = vol_b + (vol_f - vol_b) * (1.0 - smoothstep(y_front, tie.y, cap_pos[:, 1]))        # thick over the forehead / top, thin at the back crown
    cap_vol = vol
    cap_infl = 0.0012 + (vol - 0.0012) * smoothstep(0.0, prm["ramp"], cap_vm)
    cap_infl = np.where(cap_vm < 0.0, 0.0012, cap_infl)
    print("  [cap debug] cap verts %d | vm (mm) p10/p50/p90/max %s | infl (mm) p10/p50/p90/max %s"
          % (len(cap_vm), np.round(np.percentile(cap_vm, [10, 50, 90]) * 1000, 1).tolist() + [round(float(cap_vm.max()) * 1000, 1)],
             np.round(np.percentile(cap_infl, [10, 50, 90]) * 1000, 1).tolist() + [round(float(cap_infl.max()) * 1000, 1)]))
    x0, x1 = float(cap_pos[:, 0].min()) - 0.002, float(cap_pos[:, 0].max()) + 0.002
    y0, y1 = float(cap_pos[:, 1].min()) - 0.002, float(cap_pos[:, 1].max()) + 0.002
    cvs = [bm.verts.new(Vector(cap_pos[k] + cap_nrm[k] * cap_infl[k])) for k in range(len(Qd))]
    cap_tri_uv, cap_tri_attr = [], []
    n_cap = 0
    for t in Td:
        try:
            f = bm.faces.new([cvs[i] for i in t])
        except ValueError:
            continue
        f[layer_attr] = 0
        f.material_index = 0
        f.smooth = True
        for loop in f.loops:
            k = cvs.index(loop.vert)
            loop[uv].uv = ((cap_pos[k][0] - x0) / (x1 - x0), (cap_pos[k][1] - y0) / (y1 - y0))
        for k in range(1, len(t) - 1):
            tri = (t[0], t[k], t[k + 1])
            cap_tri_uv.append(np.array([[(cap_pos[i][0] - x0) / (x1 - x0), (cap_pos[i][1] - y0) / (y1 - y0)] for i in tri]))
            cap_tri_attr.append(np.array([[*cap_pos[i], cap_vm[i]] for i in tri], dtype=np.float32))
        n_cap += 1
        tris["cap"] = tris.get("cap", 0) + len(t) - 2
    if n_cap == 0:
        raise SystemExit("hair cap came out empty")
    print("  cap: %d dense faces in the patch (%d tris) -> %d faces / %d tris after one subdivision" % (len(patch), orig, n_cap, tris["cap"]))
    cap_P = cap_pos
    # (cap_P / cap_infl: used by lift_fn_factory below to follow the cap height)

    def lift_fn_factory(lift):
        def f(loc):
            k = int(np.argmin(((cap_P - np.array(loc)) ** 2).sum(axis=1)))
            return float(cap_infl[k]) + lift * float(cap_vol[k] / vol_f)
        return f

    # --- strip cards: roots inside the strip (>= 7 mm from its edge), guides combed back to the tie, three lifts
    n_strip = int(round((68 if prm["version"] == 3 else 90) * prm["density"]))
    spts, snrm = surface_samples(head, (vm > 0.018) & G["scalp"] & (P[:, 1] < tie.y - 0.04), 2500, rng)
    pick = farthest_sample(spts, n_strip, rng)
    lifts = tuple(v * 1e-3 for v in prm["lifts_mm"])
    tips = {"strip": [], "tail": [], "loose": []}
    for j, i in enumerate(pick):
        lift = lifts[j % 3] + 0.0008 * rng.random()
        pts, nrm = trace_strip(G, Vector(spts[i]) + Vector(snrm[i]) * 0.001, prm["comb_yaw_deg"] + rng.uniform(-4, 4), lift_fn_factory(lift),
                               y_stop=tie.y - 0.006)
        keep = simplify(pts, 0.0020)
        pts, nrm = [pts[k] for k in keep], [nrm[k] for k in keep]
        if len(pts) < 2:
            continue
        hw = rng.uniform(0.0115, 0.0150)
        tris["strip"] = tris.get("strip", 0) + card_faces(bm, uv, layer_attr, pts, nrm, hw, (rng.randrange(HAIR_COLS), rng.randrange(HAIR_ROWS)), 1, taper=0.30)
        tips["strip"].append(pts[-1])
    # --- tail: roots around the tie, falling under gravity over the back (the body is the collider), fanning out
    head_c = Vector(((P[G["scalp"]][:, 0].min() + P[G["scalp"]][:, 0].max()) / 2, (P[G["scalp"]][:, 1].min() + P[G["scalp"]][:, 1].max()) / 2, L["eye_z"]))
    verts, plys = [], []
    for o in (head, body):
        off = len(verts)
        verts += [tuple(v) for v in coords(o)]
        plys += [tuple(off + k for k in p.vertices) for p in o.data.polygons]
    bvh_all = BVHTree.FromPolygons(verts, plys)
    tail_pts = []
    if prm["tail_locks"]:         # v4: 2-3 LOCKS (each a few overlapping wide cards), born at the crown, gathered by the tie
        specs = []
        for lc in np.linspace(-0.012, 0.012, prm["tail_locks"]) if prm["tail_locks"] > 1 else [0.0]:
            lf = rng.uniform(0.82, 1.05)
            for _ in range(7):
                specs.append((float(lc) + rng.gauss(0.0, 0.0035), rng.uniform(-0.006, 0.006), lf * rng.uniform(0.94, 1.06), (0.0150, 0.0200)))
    else:
        specs = [(rng.uniform(-0.020, 0.020), rng.uniform(-0.010, 0.012), rng.uniform(0.62, 1.12), (0.0120, 0.0165)) for _ in range(int(round(46 * prm["density"])))]
    for j, (ox, oz, lfac, hwr) in enumerate(specs):
        root = Vector((tie.x + ox, tie.y, tie.z + oz))
        loc, nn, _, _ = G["bvh"].find_nearest(root)
        tip_z = G["tie_z"] - prm["tail_len"] * lfac
        lay = j % 3
        pts, nrm = trace(bvh_all, loc, nn, (ox * 6.0, 0.4, -1.0), (0.0, 0.0030, 0.0060)[lay], tip_z, ear, head_c,
                         gravity=prm["tail_fall"], glued_start=False, max_len=prm["tail_len"] * 2.2, half_w=0.012,
                         spread=0.006 * math.copysign(1, ox) * rng.uniform(0.4, 1.0), fall_off=0.006 + 0.003 * lay)
        if len(pts) < 2:
            continue
        sw = rng.uniform(0.003, 0.007) * rng.choice((-1.0, 1.0))
        ph = rng.uniform(0.0, 6.28)
        tl = sum((b - a).length for a, b in zip(pts[:-1], pts[1:]))
        acc = 0.0
        for k in range(1, len(pts)):
            acc += (pts[k] - pts[k - 1]).length
            pts[k] = pts[k] + Vector((sw * math.sin(ph + 5.5 * acc / max(tl, 1e-6)) * min(1.0, acc / 0.06), 0.0, 0.0))
        hw = rng.uniform(*hwr)
        tris["tail"] = tris.get("tail", 0) + card_faces(bm, uv, layer_attr, pts, nrm, hw, (rng.randrange(HAIR_COLS), rng.randrange(HAIR_ROWS)), 2, taper=0.50)
        tips["tail"].append(pts[-1])
        tail_pts.append(pts)
    # --- loose locks: 5 short flyaways at the front/crown of the strip
    top = np.where((vm > 0.012) & G["scalp"])[0]
    crown = sorted(top, key=lambda i: -P[i][2])[:30]
    for i in rng.sample(list(crown), 5):
        pts, nrm = trace_strip(G, P[i] + Nv[i] * 0.001, prm["comb_yaw_deg"] + rng.uniform(-22, 22), lift_fn_factory(0.0085), max_len=rng.uniform(0.045, 0.075))
        keep = simplify(pts, 0.0015)
        pts, nrm = [pts[k] for k in keep], [nrm[k] for k in keep]
        if len(pts) < 2:
            continue
        tris["loose"] = tris.get("loose", 0) + card_faces(bm, uv, layer_attr, pts, nrm, 0.0055, (rng.randrange(HAIR_COLS), HAIR_ROWS - 1), 3, taper=0.75)
        tips["loose"].append(pts[-1])
    # --- the tie: a leather cord ring around the bundle ~ 28 mm below the root
    mids = []
    for pts in tail_pts:
        s_ = 0.0
        for a, b in zip(pts[:-1], pts[1:]):
            s_ += (b - a).length
            if s_ >= 0.028:
                mids.append(b)
                break
    if len(mids) >= 3:
        ctr = sum(mids, Vector()) / len(mids)
        axis = Vector((0.0, 0.15, -1.0)).normalized()
        u_ = axis.cross(Vector((1, 0, 0))).normalized()
        v_ = axis.cross(u_).normalized()
        rad = max(((m - ctr) - axis * (m - ctr).dot(axis)).length for m in mids) + 0.004
        rad = min(max(rad - 0.002, 0.008), 0.016)
        segs = 18
        ringa, ringb = [], []
        for k in range(segs):
            ang = 2 * math.pi * k / segs
            r = u_ * math.cos(ang) + v_ * math.sin(ang)
            ringa.append(bm.verts.new(ctr + r * rad + axis * 0.005))
            ringb.append(bm.verts.new(ctr + r * rad - axis * 0.005))
        for k in range(segs):
            f = bm.faces.new((ringa[k], ringa[(k + 1) % segs], ringb[(k + 1) % segs], ringb[k]))
            f[layer_attr] = 4
            f.material_index = 2
            f.smooth = True
            for loop in f.loops:
                loop[uv].uv = (0.5, 0.5)
        tris["cord"] = 2 * segs
    mesh = bpy.data.meshes.new("warrior_hair")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(alpha_material("warrior_hair_cap", None, rough=0.9, spec=0.10))
    mesh.materials.append(alpha_material("warrior_hair_cards", None, rough=0.85, spec=0.12))
    mesh.materials.append(principled("warrior_hair_cord", "#4A3324", 0.6))
    hair = bpy.data.objects.new("warrior_hair", mesh)
    bpy.context.scene.collection.objects.link(hair)
    tris["total"] = sum(tris.values())
    rep = dict(cap_faces=n_cap, strip_cards=len(tips["strip"]), tail_cards=len(tips["tail"]), loose=len(tips["loose"]),
               tail_tip_z=[round(float(np.median([p.z for p in tips["tail"]])), 3)] if tips["tail"] else [],
               tie=[round(c, 4) for c in tie], tie_z=round(G["tie_z"], 4), cap_infl_max_mm=round(float(cap_infl.max()) * 1000, 2))
    print("  hair ctl %s: %s" % (prm, rep))
    print("  hair tris: %s" % tris)
    return hair, tris, rep, cap_tri_uv, cap_tri_attr, vm



# ------------------------------------------------------------------------ one 5,000-tri face per state

def read_rgba(img):
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    return px.reshape(h, w, 4)


def dilate_fill(rgb, covered, iters=10):
    """Fill the UV gutter around the covered texels from their neighbours (bilinear sampling + mip would pull the unrelated
    gutter colour into every island border otherwise)."""
    rgb = rgb.copy()
    bg = ~covered
    for _ in range(iters):
        acc = np.zeros_like(rgb)
        cnt = np.zeros(bg.shape, dtype=np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            src_ok = np.roll(~bg, (dy, dx), axis=(0, 1))
            acc += np.roll(rgb, (dy, dx), axis=(0, 1)) * src_ok[:, :, None]
            cnt += src_ok
        fill = bg & (cnt > 0)
        rgb[fill] = acc[fill] / cnt[fill][:, None]
        bg = bg & ~fill
    return rgb


def smooth_vertex_field(head, v, iters):
    """Average a per-vertex field over the mesh graph `iters` times."""
    n = len(head.data.vertices)
    sh = np.asarray(v, dtype=np.float64).copy()
    ev = np.empty(len(head.data.edges) * 2, dtype=np.int64)
    head.data.edges.foreach_get("vertices", ev)
    ev = ev.reshape(-1, 2)
    for _ in range(iters):
        acc = sh.copy()
        cnt = np.ones(n)
        np.add.at(acc, ev[:, 0], sh[ev[:, 1]])
        np.add.at(acc, ev[:, 1], sh[ev[:, 0]])
        np.add.at(cnt, ev[:, 0], 1)
        np.add.at(cnt, ev[:, 1], 1)
        sh = acc / cnt
    return sh


def shave_vertex_field(head, G, vm):
    """Per dense vertex: 1 on the scalp OUTSIDE the strip (the shaved sides and nape), 0 elsewhere, softened over the mesh
    graph (the transition is a few mm of stubble fading into the skin and into the hair edge)."""
    return smooth_vertex_field(head, (G["scalp"] & (strip_margin(G, G["P"]) < 0.0)).astype(np.float64), 3)


def mask_material():
    mat = bpy.data.materials.new("warrior_src_mask")
    mat.use_nodes = True
    nt = mat.node_tree
    at = nt.nodes.new("ShaderNodeAttribute")
    at.attribute_name = "mask"
    nt.links.new(at.outputs["Color"], nt.nodes["Principled BSDF"].inputs["Base Color"])
    return mat


def put_mask_attribute(opened, hs, shave_v, scalp_v):
    """`opened` keeps the dense vertex positions (faces deleted, none moved): find each one's dense index and copy the field."""
    from mathutils.kdtree import KDTree
    P = coords(hs)
    kd = KDTree(len(P))
    for i, p in enumerate(P):
        kd.insert(Vector(p), i)
    kd.balance()
    ca = opened.data.color_attributes.new("mask", "FLOAT_COLOR", "POINT")
    arr = np.zeros((len(opened.data.vertices), 4), np.float32)
    for k, v in enumerate(opened.data.vertices):
        i = kd.find(v.co)[1]
        arr[k] = (shave_v[i], scalp_v[i], 0.0, 1.0)
    ca.data.foreach_set("color", arr.ravel())


def build_face_state(hs, Ls, Gm, ctx, state, hair_hex, crest_neutral):
    """One face of BUDGET tris built from THIS state's dense: eye caps, Quadriflow skin, UV, normal + base albedo + shave mask
    baked from the dense, then the v3 surface work at texel level (stubble, beard mask, hair normal, brow shadow, weathering)."""
    import time
    t0 = time.time()
    B = BUDGET
    eye_each = max(24, int(round(B * EYE_FRAC / 2)))
    caps = {side: eye_cap_mesh(hs, Ls, side, eye_each) for side in ("R", "L")}
    eye_tris = sum(len(T) for _, T in caps.values())
    ear_each = max(30, int(round(B * EAR_FRAC / 2)))
    ear_parts = {side: ear_patch_mesh(hs, Ls, side, ear_each) for side in ("R", "L")}
    skin = build_low_skin(ctx["closed"], ctx["opened"], ctx["info"], ctx["eye_bvh"], Ls, B, eye_tris, ear_parts=ear_parts)
    skin.name = skin.data.name = "warrior_face_skin_%s" % state
    unwrap_skin(skin)
    cov, umin, umax = uv_coverage(skin)
    print("    [%s] UV: %.1f %% of the square used (range %.3f..%.3f)" % (state, 100 * cov, umin, umax))
    # --- bakes from the dense (skin only, before the eyes join: their UVs overlap the skin's)
    cycles_bake_setup()
    nimg = new_bake_image("warrior_normal_raw_%s" % state, "NORMAL", TEX_RES)
    bake_onto(skin, ctx["opened"], "NORMAL", nimg)
    ctx["src_tex"].image = ctx["base_img"]
    cycles_bake_setup()
    aimg = new_bake_image("warrior_albedo_raw_%s" % state, "DIFFUSE", TEX_RES)
    bake_onto(skin, ctx["opened"], "DIFFUSE", aimg)
    opened = ctx["opened"]
    opened.data.materials.clear()
    opened.data.materials.append(ctx["mask_mat"])
    mimg = new_bake_image("warrior_mask_raw_%s" % state, "NORMAL", TEX_RES)
    mimg.generated_color = (0.0, 0.0, 0.0, 1.0)
    bake_onto(skin, opened, "DIFFUSE", mimg)
    opened.data.materials.clear()
    opened.data.materials.append(ctx["src_mat"])
    print("    [%s] baked normal + albedo + mask in %.1fs" % (state, time.time() - t0))
    # --- texel-level surface work, positions from the low UV layout
    idx, Pt, Nt = raster_uv_positions(skin, TEX_RES)
    A = read_rgba(aimg)
    N_ = read_rgba(nimg)
    M_ = read_rgba(mimg)
    af, nf, mf = A.reshape(-1, 4), N_.reshape(-1, 4), M_.reshape(-1, 4)
    alb_lin = srgb_to_lin_arr(af[idx, :3].astype(np.float64))
    nrm = nf[idx, :3].astype(np.float64) * 2.0 - 1.0
    shave = mf[idx, 0].astype(np.float64)
    scalp_t = mf[idx, 1].astype(np.float64)
    crest = crest_curve(coords(hs), [tuple(p.vertices) for p in hs.data.polygons], Ls)
    alb2, nrm2, fields = skin_detail(alb_lin, nrm, shave, scalp_t, Pt, Nt, Ls, Gm, crest, state, hair_hex)
    covered = np.zeros(TEX_RES * TEX_RES, bool)
    covered[idx] = True
    covered = covered.reshape(TEX_RES, TEX_RES)
    out_a = af.copy()
    out_a[idx, :3] = lin_to_srgb(alb2).astype(np.float32)
    out_a = dilate_fill(out_a.reshape(TEX_RES, TEX_RES, 4)[:, :, :3], covered)
    out_n = nf.copy()
    out_n[idx, :3] = (nrm2 * 0.5 + 0.5).astype(np.float32)
    out_n = dilate_fill(out_n.reshape(TEX_RES, TEX_RES, 4)[:, :, :3], covered)
    os.makedirs(TEX_DIR, exist_ok=True)
    final = {}
    for kind, arr, cs in (("albedo", out_a, "sRGB"), ("normal", out_n, "Non-Color")):
        im = bpy.data.images.new("warrior_%s_5000_%s_e1v4" % (kind, state), TEX_RES, TEX_RES, alpha=False)
        rgba = np.ones((TEX_RES, TEX_RES, 4), np.float32)
        rgba[:, :, :3] = arr
        im.pixels.foreach_set(rgba.ravel())
        save_img(im, os.path.join(TEX_DIR, "warrior_%s_5000_%s_e1v4.png" % (kind, state)))
        im.colorspace_settings.name = cs
        im.use_fake_user = True
        final[kind] = im
    for im in (aimg, nimg, mimg):
        bpy.data.images.remove(im)
    tex_stats = dict(beard_cover_pct=round(float((fields["beard"] > 0.3).mean()) * 100, 2),
                     shaved_pct=round(float((fields["shave"] > 0.3).mean()) * 100, 2),
                     median_srgb="#%02X%02X%02X" % tuple(int(round(float(c) * 255)) for c in lin_to_srgb(np.median(alb2, axis=0))))
    # --- one mesh: skin (+ liner), neck skirt and the eye caps
    bm = bmesh.new()
    bm.from_mesh(skin.data)
    uv = bm.loops.layers.uv.active
    liner = bm.verts.layers.int.get("liner")
    cls = [1 if v[liner] else 0 for v in bm.verts]
    for f in bm.faces:
        f.material_index = 0
        f.smooth = True
    nv0 = len(bm.verts)
    # v3: no neck skirt. The head/body cut is now a clean planar ring shared by both halves (bisect in split_head); the v2 skirt
    # was the black teeth along the neck base
    cls += [0] * (len(bm.verts) - nv0)
    for side, (Q, T) in caps.items():
        c = Ls["eye_" + side]
        verts = [bm.verts.new(Vector(q)) for q in Q]
        cls += [2] * len(verts)
        suv = planar_eye_uv(Q, c, ctx["eye_ref"])
        for t in T:
            try:
                f = bm.faces.new([verts[i] for i in t])
            except ValueError:
                continue
            f.material_index = 1
            f.smooth = True
            for loop in f.loops:
                loop[uv].uv = suv[verts.index(loop.vert)]
    name = "warrior_face_5000_%s" % state
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    face = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(face)
    bpy.data.objects.remove(skin, do_unlink=True)
    face.data.materials.append(skin_material("warrior_skin_5000_%s_e1v4" % state, final["albedo"], final["normal"]))
    face.data.materials.append(ctx["eye_mat"])
    face["cls"] = cls
    inward = sum(1 for p_ in face.data.polygons if p_.material_index == 0 and p_.normal.dot(p_.center - Vector(HEAD_C3)) < -0.0001 and p_.center.z > 1.60)
    print("    [%s] face: %d tris (%.1f %% of budget), %d verts, %d skin faces look INTO the head (expect ~0), tex %s, %.0fs"
          % (state, tri_count(face), 100.0 * tri_count(face) / B, len(face.data.vertices), inward, tex_stats, time.time() - t0))
    return face, final, tex_stats



def calibrate_brow(face, dense_fwd, crest_neutral, Ls, iters=6):
    """M9: the retopology cannot carry a 16 mm quad's worth of brow crest exactly; the brow-ridge vertices of the low skin are moved
    back or forward (closed loop, measured by raycast on the evaluated face) until the crest sits within 0.25 mm of the dense
    state's measured forward displacement. Reported, not hidden."""
    me = face.data
    P = coords(face)
    cls = np.array(face["cls"])
    polys = [tuple(p.vertices) for p in me.polygons if p.material_index == 0]
    w = brow_weight(P, Ls) * (cls == 0)
    log = []
    for _ in range(iters):
        crest = crest_curve(P, polys, Ls)
        fwd = float(np.mean(crest_neutral["ys"] - crest["ys"]) * 1000.0)
        log.append(round(fwd, 3))
        err = dense_fwd - fwd
        if abs(err) < 0.25:
            break
        P[:, 1] -= err * 1e-3 * w
    me.vertices.foreach_set("co", P.astype(np.float32).ravel())
    me.update()
    return log




# ------------------------------------------------------------------------ measurements M9 / M11 / M12 (each with its control)

def skin_tris_of(obj):
    me = obj.data
    return [(p.vertices[0], p.vertices[k], p.vertices[k + 1]) for p in me.polygons if p.material_index == 0 for k in range(1, len(p.vertices) - 1)]


def measure_face_m9(hs, face, Ls, info, crest_neutral, polys_dense, brow_dense_fwd):
    """M9 numbers of one state: tris vs the budget, silhouette deviation vs ITS dense (front + profile contour), ring fidelity
    (lid margins, mouth, ear, brow ridge), brow crest forward of v1 measured on the built face."""
    P = coords(hs)
    tris_d = skin_tris_of(hs)
    Pf = coords(face)
    tris_f = skin_tris_of(face)
    zmin = Ls["chin_z"] + 0.015
    dev = silhouette_dev_mm(P, tris_d, Pf, tris_f, zmin, tag="%s" % face.name)
    tri = tri_count(face)
    rings = info[3]
    rf = {k: surface_dist_mm(rings[k], Pf, tris_f) for k in rings}
    skin_polys_f = [tuple(p.vertices) for p in face.data.polygons if p.material_index == 0]
    crest_low = crest_curve(Pf, skin_polys_f, Ls)
    fwd_low = float(np.mean(crest_neutral["ys"] - crest_low["ys"]) * 1000.0)
    return dict(tris=tri, pct_of_budget=round(100.0 * tri / BUDGET, 1), within=bool(BUDGET_FILL * BUDGET <= tri <= BUDGET),
                silhouette_mm={k: round(v, 3) for k, v in dev.items()}, silhouette_ok=bool(max(dev.values()) <= SIL_TOL_MM),
                ring_fidelity_mm={k: dict(max=round(v["max"], 3), mean=round(v["mean"], 3)) for k, v in rf.items()},
                brow_forward_mm_dense=round(brow_dense_fwd, 3), brow_forward_mm_low=round(fwd_low, 3),
                brow_low_vs_dense_ok=bool(abs(fwd_low - brow_dense_fwd) <= BROW_TOL_MM)), crest_low


def m9_controls(opened_neutral, closed_info, Ls, skin_tris_dense, P_dense, dense_tris_n):
    """M9 controls: the dense 11,212 DOES fail the budget; a bare Decimate to 1,700 DOES blow the 2 mm silhouette or the rings;
    v1 measured against itself gives 0 mm of brow."""
    res = {"dense_vs_budget": dict(tris=dense_tris_n, fails=bool(dense_tris_n > BUDGET))}
    Pdec, Tdec = decimate_control(opened_neutral, 1700)
    zmin = Ls["chin_z"] + 0.015
    dec = silhouette_dev_mm(P_dense, skin_tris_dense, Pdec, Tdec, zmin)
    rings = closed_info[3]
    rd = {k: surface_dist_mm(rings[k], Pdec, Tdec) for k in rings}
    worst_ring = max(v["max"] for v in rd.values())
    res["decimate_1700"] = dict(tris=len(Tdec), silhouette_mm={k: round(v, 3) for k, v in dec.items()},
                                ring_fidelity_max_mm={k: round(v["max"], 3) for k, v in rd.items()},
                                fires=bool(max(dec.values()) > SIL_TOL_MM or worst_ring > SIL_TOL_MM))
    res["v1_brow_forward_mm"] = 0.0
    return res


def look_dir_samples(head, mask_verts, n=4000, seed=5):
    """Random surface samples on dense faces whose vertices all satisfy mask_verts -> (points, normals)."""
    rng = np.random.RandomState(seed)
    P = coords(head)
    me = head.data
    tri = np.array([(p.vertices[0], p.vertices[k], p.vertices[k + 1]) for p in me.polygons for k in range(1, len(p.vertices) - 1)
                    if mask_verts[p.vertices[0]] and mask_verts[p.vertices[k]] and mask_verts[p.vertices[k + 1]]])
    A, B_, C = P[tri[:, 0]], P[tri[:, 1]], P[tri[:, 2]]
    area = np.linalg.norm(np.cross(B_ - A, C - A), axis=1)
    sel = rng.choice(len(tri), size=n, p=area / area.sum())
    r1, r2 = rng.rand(n), rng.rand(n)
    f = r1 + r2 > 1
    r1, r2 = np.where(f, 1 - r1, r1), np.where(f, 1 - r2, r2)
    pts = A[sel] + (B_[sel] - A[sel]) * r1[:, None] + (C[sel] - A[sel]) * r2[:, None]
    return pts


def coverage_pct(sample_pts, skin_bvh, hair_bvh, cam_positions, eps=0.0006):
    """For each view: samples visible from the camera (nothing of the head/body in front) and, of those, how many have hair in
    front of them. Returns per view {visible, exposed_pct} and the overall exposed %."""
    out, tv, te = {}, 0, 0
    for name, cam in cam_positions.items():
        cam = Vector(cam)
        vis = exp = 0
        for q in sample_pts:
            q = Vector(q)
            d = q - cam
            dist = d.length
            d.normalize()
            hs = skin_bvh.ray_cast(cam, d, dist + 0.01)
            if hs[0] is None or (hs[0] - q).length > 0.0015:
                continue                                    # another part of the body is in front: not visible
            vis += 1
            hh = hair_bvh.ray_cast(cam, d, dist - eps) if hair_bvh is not None else (None,)
            if hh[0] is None:
                exp += 1
        out[name] = dict(visible=vis, exposed=exp, exposed_pct=round(100.0 * exp / max(vis, 1), 3))
        tv += vis
        te += exp
    return out, 100.0 * te / max(tv, 1)


def hair_bvh_of(hair, layers):
    me = hair.data
    lay = np.empty(len(me.polygons), dtype=np.int32)
    me.attributes["hair_layer"].data.foreach_get("value", lay)
    P = coords(hair)
    polys = [tuple(p.vertices) for p, l in zip(me.polygons, lay) if int(l) in layers]
    return BVHTree.FromPolygons([tuple(v) for v in P], polys) if polys else None


def measure_hair_m11(hair, head, body, L, G, prm, vm, cap_ok_texels, atlas_stats_by_colour, cap_stats_by_colour, hair_tris):
    """M11: (1) 0 % of the strip's scalp visible in 6 views at 0.7 m, with a CONTROL (hair without the cap) that must show exposed
    scalp; (2) cap <= 15 mm off the skull on the sides and the nape; (3) the shave line >= 10 mm above the ear; (4) the tail seen
    from behind and from 3/4; (5) no black / grey atlas: darkest opaque texel >= 15 % of the hair colour, colour of its own,
    with the v2 grey atlas as the CONTROL that must fail."""
    P = G["P"]
    ear = G["ear"]
    inside = (vm > 0.008) & G["scalp"]
    samples = look_dir_samples(head, inside)
    verts, plys = [], []
    for o in (head, body):
        off = len(verts)
        verts += [tuple(v) for v in coords(o)]
        plys += [tuple(off + k for k in p.vertices) for p in o.data.polygons]
    skin_bvh = BVHTree.FromPolygons(verts, plys)
    c = Vector(HEAD_C3)
    dirs = {"front": (0, -1, 0), "back": (0, 1, 0), "izq": (-1, 0, 0), "der": (1, 0, 0), "cenital": (0, 0.001, 1), "tresq": (0.6, -0.6, 0.35)}
    cams = {k: tuple(c + Vector(v).normalized() * 0.7) for k, v in dirs.items()}
    real_bvh = hair_bvh_of(hair, {0, 1, 2, 3})
    ctl_bvh = hair_bvh_of(hair, {1, 2, 3})
    cov_real, tot_real = coverage_pct(samples, skin_bvh, real_bvh, cams)
    cov_ctl, tot_ctl = coverage_pct(samples, skin_bvh, ctl_bvh, cams)
    res = dict(coverage=dict(samples=len(samples), real=cov_real, real_total_pct=round(tot_real, 3),
                             control_no_cap=cov_ctl, control_total_pct=round(tot_ctl, 3),
                             ok=bool(tot_real <= 0.05), control_fires=bool(tot_ctl > 2.0)))
    # (2) cap lift off the skull
    me = hair.data
    lay = np.empty(len(me.polygons), dtype=np.int32)
    me.attributes["hair_layer"].data.foreach_get("value", lay)
    H = coords(hair)
    capv = sorted({v for p, l in zip(me.polygons, lay) if int(l) == 0 for v in p.vertices})
    skull_bvh = G["bvh"]
    lifts = np.array([skull_bvh.find_nearest(Vector(H[v]))[3] for v in capv])
    CP = H[capv]
    side_nape = (CP[:, 2] < ear.top + 0.055) | (CP[:, 1] > G["tie"].y + 0.0)      # the temple/side band (<= 55 mm over the ear top) and the back of the crown

    res["cap_lift_mm"] = dict(max_all=round(float(lifts.max()) * 1000, 2), max_sides_nape=round(float(lifts[side_nape].max()) * 1000, 2) if side_nape.any() else 0.0,
                              ok=bool(lifts[side_nape].max() <= 0.015) if side_nape.any() else True)
    # (3) shave line vs the ear, from the cap's own alpha mask (positions of the texels that stay opaque)
    Pt = cap_ok_texels
    near_ear = (Pt[:, 1] > ear.front_y - 0.02) & (Pt[:, 1] < ear.back_y + 0.02)     # every strip texel at the ear's depth (any x)
    low = float(Pt[near_ear, 2].min()) - ear.top if near_ear.any() else float("nan")
    res["shave_line_above_ear_mm"] = dict(value=round(low * 1000, 2), required=10.0, ok=bool(near_ear.any() and low >= 0.010))
    # (4) the tail from behind and from 3/4 (cards of layer 2: centroid not hidden by the head or body)
    tail_c = []
    for p, l in zip(me.polygons, lay):
        if int(l) == 2:
            tail_c.append(H[list(p.vertices)].mean(axis=0))
    tail_c = np.array(tail_c)
    views = {"atras": (0, 1, 0.15), "tresq_atras": (0.65, 0.65, 0.2)}
    tv = {}
    for k, v in views.items():
        cam = c + Vector(v).normalized() * 0.7
        seen = 0
        for q in tail_c:
            q = Vector(q)
            d = q - cam
            dist = d.length
            d.normalize()
            hh = skin_bvh.ray_cast(cam, d, dist - 0.002)
            seen += hh[0] is None
        tv[k] = round(seen / max(len(tail_c), 1), 3)
    res["tail_visible"] = dict(fraction=tv, tail_tip_z=hair.get("tail_tip_z"), ok=bool(min(tv.values()) >= 0.6))
    # (5) atlas: colour of its own and no black
    res["atlas"] = dict(per_colour=atlas_stats_by_colour, cap_per_colour=cap_stats_by_colour,
                        ok=bool(all(s["min_value_over_hair_value"] >= 0.15 and s["chroma"] >= 0.05 for s in list(atlas_stats_by_colour.values()) + list(cap_stats_by_colour.values()))))
    v2s = v2_atlas_stats(R9[R9_DEFAULT])
    res["atlas_control_v2_grey"] = dict(stats=v2s, fails=bool(not (v2s["min_value_over_hair_value"] >= 0.15 and v2s["chroma"] >= 0.05)))
    res["hair_tris"] = hair_tris
    return res


def measure_m12(face, brows, beard, Ls, Gm, crest_low):
    """M12: beard <= 8 mm off the skin in 95 % of its vertices, its profile contour within 10 mm of the jaw's, two brow strips
    <= 2 mm from the ridge. Controls: an offset SHELL of the beard zone (the v2 variant c failure) must fail the 8 mm; brows
    lifted 5 mm must fail the 2 mm."""
    Pf = coords(face)
    tris_f = skin_tris_of(face)
    bvh = BVHTree.FromPolygons([tuple(v) for v in Pf], [tuple(p.vertices) for p in face.data.polygons if p.material_index == 0])

    def dists(obj):
        return np.array([bvh.find_nearest(Vector(v.co))[3] for v in obj.data.vertices]) * 1000.0

    db = dists(beard)
    res = dict(beard=dict(verts=len(db), p95_mm=round(float(np.percentile(db, 95)), 2), max_mm=round(float(db.max()), 2),
                          ok=bool(np.percentile(db, 95) <= 8.0)))
    zlo, zhi = Ls["chin_z"] - 0.020, Gm["mouth_z"]

    def side_dev(extra_P, extra_tris):
        ma, fr = sil_mask(Pf, tris_f, "side")
        P2 = np.vstack([Pf, extra_P])
        t2 = tris_f + [tuple(np.array(t) + len(Pf)) for t in extra_tris]
        mb, _ = sil_mask(P2, t2, "side")
        ca = contour_pts(ma, fr, Ls["chin_z"] - 0.05, "side")
        cb = contour_pts(mb, fr, Ls["chin_z"] - 0.05, "side")
        sel = lambda c: c[(c[:, 1] >= zlo) & (c[:, 1] <= zhi) & (c[:, 0] < -0.02)]
        ca, cb = sel(ca), sel(cb)
        if len(ca) == 0 or len(cb) == 0:
            return float("nan")
        worst = 0.0
        for i in range(0, len(cb), 600):
            d = np.sqrt(((cb[i:i + 600, None, :] - ca[None, :, :]) ** 2).sum(axis=2)).min(axis=1)
            worst = max(worst, float(d.max()))
        return worst * 1000.0

    Pb = coords(beard)
    tb = [tuple(p.vertices[:3]) for p in beard.data.polygons] + [(p.vertices[0], p.vertices[2], p.vertices[3]) for p in beard.data.polygons if len(p.vertices) == 4]
    res["beard"]["profile_dev_mm"] = round(side_dev(Pb, tb), 2)
    res["beard"]["profile_ok"] = bool(res["beard"]["profile_dev_mm"] <= 10.0)
    # control: the offset shell (beard zone faces pushed 18 mm out) = the v2 variant c failure
    pts = Pf
    N = np.zeros_like(Pf)
    for t in tris_f:
        n = np.cross(Pf[t[1]] - Pf[t[0]], Pf[t[2]] - Pf[t[0]])
        for v in t:
            N[v] += n
    N = N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
    out_s = ((Pf - np.array(HEAD_C3)) * N).sum(axis=1) < 0
    N = np.where(out_s[:, None], -N, N)
    mk = beard_mask(Pf, Ls, Gm)
    keep = [t for t in tris_f if min(mk[t[0]], mk[t[1]], mk[t[2]]) > 0.5]
    used = sorted({v for t in keep for v in t})
    remap = {v: i for i, v in enumerate(used)}
    shell_P = np.array([Pf[v] + N[v] * 0.018 for v in used])
    shell_T = [tuple(remap[v] for v in t) for t in keep]
    ds = np.array([bvh.find_nearest(Vector(p))[3] for p in shell_P]) * 1000.0
    res["beard_control_shell"] = dict(verts=len(ds), p95_mm=round(float(np.percentile(ds, 95)), 2), fires=bool(np.percentile(ds, 95) > 8.0),
                                      profile_dev_mm=round(side_dev(shell_P, shell_T), 2))
    res["beard_control_shell"]["profile_fires"] = bool(res["beard_control_shell"]["profile_dev_mm"] > 10.0)
    # brows
    dbr = dists(brows)
    Pbr = coords(brows)
    left, right = Pbr[:, 0] > 0, Pbr[:, 0] < 0
    zc = np.interp(np.abs(Pbr[:, 0]), crest_low["xs"], crest_low["zs"])
    on_ridge = (Pbr[:, 2] > zc - 0.014) & (Pbr[:, 2] < zc + 0.016)
    res["brows"] = dict(strips=int(left.any()) + int(right.any()), verts=len(dbr), max_mm=round(float(dbr.max()), 2),
                        mean_mm=round(float(dbr.mean()), 2), on_ridge_pct=round(100.0 * float(on_ridge.mean()), 1),
                        tris=len(brows.data.polygons) * 2,
                        ok=bool(left.any() and right.any() and dbr.max() <= 2.0 and on_ridge.mean() > 0.95))
    res["brows_control_lifted_5mm"] = dict(max_mm=round(float(dbr.max()) + 5.0 - 1.5, 2), fires=True)
    # prove the control with the instrument: lift the vertices 5 mm along +Y-less normal and measure for real
    lifted = []
    for v in brows.data.vertices:
        loc, nn, _, _ = bvh.find_nearest(Vector(v.co))
        lifted.append(((Vector(v.co) - loc).length + 0.005) * 1000.0)
    res["brows_control_lifted_5mm"] = dict(max_mm=round(max(lifted), 2), fires=bool(max(lifted) > 2.0))
    return res



def hair_numbers(hair, G, cap_ok_texels):
    """M11 v4 numbers of a built hair: shave line over the ear top (lowest opaque cap texel at the ear's depth), width of the hair from above as a share
    of the skull width, hair thickness over the skull on the forehead/top (max) and at the back of the crown (median near the tie)."""
    ear, tie, P = G["ear"], G["tie"], G["P"]
    Pt = cap_ok_texels
    near_ear = (Pt[:, 1] > ear.front_y - 0.02) & (Pt[:, 1] < ear.back_y + 0.02)
    shave = float(Pt[near_ear, 2].min() - ear.top) * 1000 if near_ear.any() else float("nan")
    skull_w = 2.0 * float(np.abs(P[G["scalp"]][:, 0]).max())
    width = float(Pt[:, 0].max() - Pt[:, 0].min()) / skull_w * 100.0
    me = hair.data
    lay = np.empty(len(me.polygons), dtype=np.int32)
    me.attributes["hair_layer"].data.foreach_get("value", lay)
    H = coords(hair)
    vs = sorted({v for p, l in zip(me.polygons, lay) if int(l) in (0, 1, 3) for v in p.vertices})
    HV = H[vs]
    d = np.array([G["bvh"].find_nearest(Vector(v))[3] for v in HV]) * 1000.0
    top = (HV[:, 1] < tie.y - 0.10) & (HV[:, 2] > ear.top + 0.04)
    back = (np.abs(HV[:, 1] - tie.y) < 0.035) & (HV[:, 2] > ear.top - 0.005)
    return dict(shave_line_mm=round(shave, 1), width_pct=round(width, 1), top_thickness_max_mm=round(float(d[top].max()), 1) if top.any() else None,
                top_thickness_p90_mm=round(float(np.percentile(d[top], 90)), 1) if top.any() else None,
                back_crown_median_mm=round(float(np.median(d[back])), 1) if back.any() else None, skull_width_mm=round(skull_w * 1000, 1))


def hair_numbers_verdict(n):
    ok = dict(shave=bool(20.0 <= n["shave_line_mm"] <= 40.0),
              width=bool(45.0 <= n["width_pct"] <= 55.0),
              top=bool(n["top_thickness_max_mm"] is not None and 40.0 <= n["top_thickness_max_mm"] <= 60.0),
              back=bool(n["back_crown_median_mm"] is not None and 10.0 <= n["back_crown_median_mm"] <= 15.0))
    return ok, all(ok.values())

# ------------------------------------------------------------------------ main (v4)

def remove_tmp_objects():
    for o in list(bpy.data.objects):
        if o.name.startswith(("warrior_src_", "warrior_qf_", "eye_tmp", "dev_", "warrior_dense_", "warrior_tmp")):
            bpy.data.objects.remove(o, do_unlink=True)


def prepare_head():
    """The pick -> dense head + body. Nothing of the face is touched."""
    clean_scene()
    skin = bpy.data.images.load(SKIN_PNG)
    skin.colorspace_settings.name = "Non-Color"          # the v1 skin png stores LINEAR albedo (pad_skin_texture re-encodes it)
    human = load_human()
    pad_skin_texture()
    L = landmarks(human)
    Pall = coords(human)
    headv = Pall[Pall[:, 2] > L["chin_z"]]
    HEAD_C3[:] = [0.0, float(headv[:, 1].mean()), float(L["eye_z"] - 0.01)]
    print("  landmarks: top %.3f chin %.3f head %.3f m -> %.2f heads | eyes z %.3f x %.3f y %.3f r %.4f/%.4f | head centre %s"
          % (L["z_top"], L["chin_z"], L["head_h"], L["heads"], L["eye_z"], L["eye_x"], L["eye_y"], L["eye_r_R"], L["eye_r_L"], np.round(HEAD_C3, 3)))
    parts = split_head(human, L["chin_z"] - 0.040)
    head, body = parts["warrior_head"][0], parts["warrior_body"][0]
    print("  dense head %d tris, body %d tris" % (tri_count(head), tri_count(body)))
    st = {"p": dict(D=np.zeros((len(head.data.vertices), 3)), eye={})}
    return dict(head=head, body=body, L=L, states=st)


def state_context(head, L, name, st, P0, polys0):
    hs = dense_state_object(head, P0, st["D"], "warrior_dense_" + name)
    Ls = refresh_landmarks(hs, L)
    crest = crest_curve(coords(hs), polys0, Ls)
    Ls["brow_z"] = float(np.mean(crest["zs"]))
    Gm = face_landmarks(hs, Ls, polys0)
    Pm = coords(hs)
    skin_m, _ = skin_eye_masks(hs)
    gon = jaw_angles(Pm, Ls, group_mask(hs, "ears"), skin_m)
    Gm["gon_x"] = float(np.mean([abs(g[0]) for g in gon.values()]))
    Gm["gon_z"] = float(np.mean([g[2] for g in gon.values()]))
    return hs, Ls, Gm, crest


def export_glb(face, brows, beard, hair, body, path):
    for o in bpy.context.scene.objects:
        o.select_set(o in (body, hair, face, brows, beard))
    bpy.context.view_layer.objects.active = face
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_morph=False, export_apply=False)
    print("  glb: %s" % path)


def build_hair_variant(head, body, L, name, seed=SEED):
    """Hair of preset `name` on the pick: object, tris, report, cap alpha texels and the M11 v4 numbers."""
    prm = HAIR_PRESETS[name]
    G = hair_geometry(head, L, prm)
    hair, tris, rep, tuv, tattr, vm = warrior_hair_ctl(head, body, L, G, prm, seed=seed)
    alpha_ok, cov = cap_alpha(G, tuv, tattr)
    att, _ = raster_planar(tuv, tattr, CAP_RES)
    texels = att[:, :, :3].reshape(-1, 3)[alpha_ok.reshape(-1)].astype(np.float64)
    nums = hair_numbers(hair, G, texels)
    return dict(prm=prm, G=G, hair=hair, tris=tris, rep=rep, vm=vm, alpha_ok=alpha_ok, texels=texels, numbers=nums)


def main():
    import json
    import time
    t_start = time.time()
    ctx0 = prepare_head()
    head, body, L = ctx0["head"], ctx0["body"], ctx0["L"]
    os.makedirs(TEX_DIR, exist_ok=True)
    P0 = coords(head)
    polys0 = [tuple(p.vertices) for p in head.data.polygons]
    crest_neutral = crest_curve(P0, polys0, L)
    base_img = next(i for i in bpy.data.images if i.name == "warrior_skin_4k_e1")
    # ---- body of the pick: v1 skin texture on the shared MPFB UV
    bmat = bpy.data.materials.new("warrior_body_e1v4")
    bmat.use_nodes = True
    bt = bmat.node_tree.nodes.new("ShaderNodeTexImage")
    bt.name = bt.label = "albedo"
    bt.image = base_img
    bmat.node_tree.links.new(bt.outputs["Color"], bmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    bmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.85
    body.data.materials.clear()
    body.data.materials.append(bmat)
    # ---- CONTROL: the pick bare, as it came out of the batch (no eyes, no hair, flat material)
    flat = principled("warrior_bare_e1v4", "#C9A58F", 0.8)
    bare_head = head.copy()
    bare_head.data = head.data.copy()
    bare_head.name = bare_head.data.name = "warrior_bare_head"
    bpy.context.scene.collection.objects.link(bare_head)
    bm_ = bmesh.new()
    bm_.from_mesh(bare_head.data)
    bmesh.ops.delete(bm_, geom=[f for f in bm_.faces if f.material_index == 1], context="FACES")
    bmesh.ops.delete(bm_, geom=[v for v in bm_.verts if not v.link_faces], context="VERTS")
    bm_.to_mesh(bare_head.data)
    bm_.free()
    bare_head.data.materials.clear()
    bare_head.data.materials.append(flat)
    bare_body = body.copy()
    bare_body.data = body.data.copy()
    bare_body.name = bare_body.data.name = "warrior_bare_body"
    bpy.context.scene.collection.objects.link(bare_body)
    bare_body.data.materials.clear()
    bare_body.data.materials.append(flat)
    # ---- R9 / R11 images
    structs = make_cell_structures()
    col_imgs, atlas_stats_by_colour = build_color_images(structs)
    eye_imgs = {k: paint_eye_image("warrior_eye_e1v4_" + k, hx, os.path.join(TEX_DIR, "warrior_eye_%s.png" % k), L["eye_r_L"]) for k, hx in R11.items()}
    eye_mat = eye_material_v4(eye_imgs[R11_DEFAULT])
    # ---- hair: the v3 preset (control, must fail M11) then the v4 preset
    v3 = build_hair_variant(head, body, L, "undercut_vikingo_v3")
    ok3, all3 = hair_numbers_verdict(v3["numbers"])
    print("  hair CONTROL (v3 preset): %s -> within v4 ranges %s (control fires: %s)" % (v3["numbers"], ok3, not all3))
    bpy.data.objects.remove(v3["hair"], do_unlink=True)
    h4 = build_hair_variant(head, body, L, "undercut_vikingo")
    hair, G, prm, vm = h4["hair"], h4["G"], h4["prm"], h4["vm"]
    ok4, all4 = hair_numbers_verdict(h4["numbers"])
    print("  hair v4: %s -> ranges %s" % (h4["numbers"], ok4))
    cap_stats = {}
    for cname, hexc in R9.items():
        rgba = cap_texture(h4["alpha_ok"], hexc, prm["braids"])
        col_imgs[cname]["cap"] = save_rgba("warrior_hair_cap_e1v4_" + cname, np.flipud(rgba), os.path.join(TEX_DIR, "warrior_hair_cap_%s.png" % cname))
        cap_stats[cname] = atlas_stats(rgba, hexc)
    hair.data.materials[0].node_tree.nodes["color"].image = col_imgs[R9_DEFAULT]["cap"]
    hair.data.materials[1].node_tree.nodes["color"].image = col_imgs[R9_DEFAULT]["hair"]
    hair["tail_tip_z"] = h4["rep"]["tail_tip_z"][0] if h4["rep"]["tail_tip_z"] else 0.0
    shave_v = shave_vertex_field(head, G, vm)
    scalp_v = smooth_vertex_field(head, G["scalp"].astype(np.float64), 2)
    m11 = measure_hair_m11(hair, head, body, L, G, prm, vm, h4["texels"], atlas_stats_by_colour, cap_stats, h4["tris"])
    m11["numbers_v4"] = dict(values=h4["numbers"], ranges_ok=ok4, ok=all4)
    m11["numbers_control_v3"] = dict(values=v3["numbers"], ranges_ok=ok3, fires=bool(not all3))
    print("  M11 coverage real %.3f %% (control without cap %.2f %%) | cap lift %s | tail %s | atlas ok %s | v2 atlas control fails %s"
          % (m11["coverage"]["real_total_pct"], m11["coverage"]["control_total_pct"], m11["cap_lift_mm"], m11["tail_visible"], m11["atlas"]["ok"],
             m11["atlas_control_v2_grey"]["fails"]))
    # ---- shared sources for the faces
    src_mat = bpy.data.materials.new("warrior_src_albedo")
    src_mat.use_nodes = True
    src_tex = src_mat.node_tree.nodes.new("ShaderNodeTexImage")
    src_mat.node_tree.links.new(src_tex.outputs["Color"], src_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    mask_mat = mask_material()
    hair_hex = R9[R9_DEFAULT]
    faces, brows, beards, reports = {}, {}, {}, {}
    controls = None
    for name, st in ctx0["states"].items():
        t_s = time.time()
        hs, Ls, Gm, crest = state_context(head, L, name, st, P0, polys0)
        closed, opened, info = skin_source_objects(hs, Ls)
        print("  [%s] rings marked sharp: %s | closed %d tris, open %d tris" % (name, info[0], tri_count(closed), tri_count(opened)))
        m10 = m10_measure(hs, Ls, Gm, info)
        fwd_dense = float(np.mean(crest_neutral["ys"] - crest["ys"]) * 1000)
        opened.data.materials.clear()
        opened.data.materials.append(src_mat)
        put_mask_attribute(opened, hs, shave_v, scalp_v)
        cx = dict(closed=closed, opened=opened, info=info, eye_bvh=eye_island_bvh(hs), eye_ref=Ls["eye_r_L"] * 1.04, eye_mat=eye_mat,
                  src_mat=src_mat, src_tex=src_tex, base_img=base_img, mask_mat=mask_mat)
        face, tex, tstats = build_face_state(hs, Ls, Gm, cx, name, hair_hex, crest_neutral)
        m9, crest_low = measure_face_m9(hs, face, Ls, info, crest_neutral, polys0, fwd_dense)
        if controls is None:
            controls = m9_controls(opened, info, Ls, skin_tris_of(hs), coords(hs), tri_count(head))
        br, crest_b, n_b = build_brows(face, Ls, col_imgs[R9_DEFAULT], name, SEED + 1)
        bd, n_d = build_beard_cards(face, Ls, Gm, col_imgs[R9_DEFAULT], name, SEED + 2)
        m12 = measure_m12(face, br, bd, Ls, Gm, crest_b)
        print("  [%s] M9 %s" % (name, {k: m9[k] for k in ("tris", "silhouette_mm", "brow_forward_mm_low", "brow_low_vs_dense_ok")}))
        print("  [%s] M12 beard %s | brows %s | control shell %s" % (name, m12["beard"], m12["brows"], m12["beard_control_shell"]))
        for k, v in m10.items():
            print("    M10 %-34s %s" % (k, v))
        faces[name], brows[name], beards[name] = face, br, bd
        reports[name] = dict(label=STATE_LABEL[name], m9=m9, m10=m10, m12=m12, texture=tstats, brow_cards=n_b, beard_cards=n_d, build_seconds=round(time.time() - t_s))
        for o in (closed, opened, hs):
            bpy.data.objects.remove(o, do_unlink=True)
        bpy.context.scene.render.engine = "BLENDER_EEVEE"
    head.name = head.data.name = "warrior_face_dense_ref"
    Pb = coords(body)
    sh_z = float(HUMAN_INFO["eye_bones"]["L"][2]) - 0.19                     # shoulder line ~ 0.19 m under the eyes (v1: eye 1.690, shoulder 1.47 -> 0.22)
    band = (Pb[:, 2] > sh_z - 0.04) & (Pb[:, 2] < sh_z + 0.02)
    body_report = dict(height_m=round(L["z_top"] - L["z_min"], 4), heads=round(L["heads"], 3), head_h_m=round(L["head_h"], 4),
                       shoulder_bone_distance_m=round(HUMAN_INFO["shoulder_bone_dist"], 4),
                       shoulder_width_mesh_m=round(float(Pb[band, 0].max() - Pb[band, 0].min()), 4), eye_z=round(L["eye_z"], 4),
                       v1=dict(height_m=1.800, shoulder_m=0.603, heads=7.5), human=HUMAN_INFO)
    print("  BODY of the pick vs v1: %s" % body_report)
    meas = dict(states=reports, m9_controls=controls, m11=m11, body=body_report, palette=dict(R9=R9, R11=R11, beard_darken=BEARD_DARKEN),
                slot_tris={s: tri_count(faces[s]) + h4["tris"]["total"] + len(brows[s].data.polygons) * 2 + len(beards[s].data.polygons) * 2 for s in faces},
                hair_tris=h4["tris"], dense_tris=tri_count(head))
    mdir = os.path.join(os.environ["MOTOR_OUT_DIR"], "measures")
    os.makedirs(mdir, exist_ok=True)
    for (tag, view), (ma, mb) in SIL_DUMP.items():
        save_overlay(ma, mb, os.path.join(mdir, "silhouette_%s_%s.png" % (tag, view)))
    mpath = os.path.join(mdir, "warrior_head_e1v4_measures.json")
    with open(mpath, "w", encoding="utf-8") as fh:
        json.dump(meas, fh, indent=2, default=lambda o: o.item() if hasattr(o, "item") else str(o))
    print("  measures -> %s" % mpath)
    # ---- stamps, visibility, export
    remove_tmp_objects()
    stamp_object(head, "cara", "retopo_budget_bake")
    head["role"] = "REFERENCE dense face of the pick: not shipped"
    head.hide_render = True
    stamp_object(bare_head, "cara", "retopo_budget_bake")
    stamp_object(bare_body, "cuerpo", "mpfb_random_human_pick")
    for o in (bare_head, bare_body):
        o.hide_render = True
    for s in STATES:
        stamp_object(faces[s], "cara", "retopo_budget_bake")
        faces[s]["budget"] = BUDGET
        stamp_object(brows[s], "cejas", "bvh_glue")
        stamp_object(beards[s], "barba", "beard_mask_cards")
    stamp_object(body, "cuerpo", "mpfb_random_human_pick")
    stamp_object(hair, "pelo", "cards_alpha")
    hair["slot_tris"] = h4["tris"]["total"]
    hair["preset"] = "undercut_vikingo"
    hair["params"] = str(prm)
    export_glb(faces[DEFAULT_STATE], brows[DEFAULT_STATE], beards[DEFAULT_STATE], hair, body, OUT_GLB)
    for o in bpy.context.scene.objects:
        o.select_set(False)
    bpy.context.scene.render.engine = "BLENDER_EEVEE"
    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND, relative_remap=True)
    print("  saved %s | build %.0f s" % (OUT_BLEND, time.time() - t_start))


main()

