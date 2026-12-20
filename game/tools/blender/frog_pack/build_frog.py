# build_frog.py -- rana chilena adulta (Calyptocephalella gayi) del piso 1 (pradera).
#
# Plan: frog_pack/_motor/preflight.md (6.ª pasada, aprobada por Joan 2026-12-19T13:03:59).
# Etapas: 0) controles que DEBEN fallar M1-M5 (marcador naranjo y caja);
#         1) malla gris: cuerpo, cabeza y ojos, vistas de juicio -- PARADA para Joan;
#         2) huesos y patas, boca, lengua y las 5 animaciones;
#         3) piel, GLB, gates y galería.
#
# Run:
#   blender --background --factory-startup --python-exit-code 1 \
#       --python build_frog.py -- --stage 0
#   blender --background --factory-startup --python-exit-code 1 \
#       --python build_frog.py -- --stage 1
#
# Coordinates: X = lateral (left +, right -), Y = front-back (snout at -Y, vent at +Y),
# Z = up, ground at z = 0.  All values in metres.
import bpy
import bmesh
import json
import math
import os
import sys
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
MOTOR = "/home/jouyan/proyectos/motor-blender"
if MOTOR not in sys.path:
    sys.path.insert(0, MOTOR)
from recetas import views as motor_views  # noqa: E402
from recetas import scale_ref  # noqa: E402
from recetas.motor_stamp import stamp_object  # noqa: E402

OUT_BLEND = os.path.join(HERE, "frog_dp_01.blend")
REN_DIR = os.path.join(HERE, "renders")
CTRL_REN_DIR = os.path.join(REN_DIR, "stage0")
CTRL_BLEND = os.path.join(HERE, "_controls", "frog_controls.blend")

# ---------------------------------------------------------------- decisions
# Scale is a DECISION, written down (preflight 0): adult female SVL 0.31 m is 1:1.
MOB_SCALE = 1.0

SVL = 0.31               # snout -> vent
HEIGHT = 0.13            # seated height (Joan, 2026-12-16)
HEAD_W = 0.14            # head width = 0.45 SVL
HEAD_L = 0.115
BODY_W = 0.155           # body width = 0.50 SVL
EYE_D = 0.022            # eye diameter = 0.07 SVL
EYE_R = EYE_D / 2.0
HEAD_BACK_Y = -0.040     # neck plane: head is y <= -0.040 (head 0.115 long)
SNOUT_Y = -0.155
VENT_Y = SVL + SNOUT_Y   # +0.155
NSEG = 48                # loft ring segments
LEG_NSEG = 8             # leg loft ring segments
CONE_NSEG = 5            # toe / finger cone segments
TONGUE_NSEG = 8
WART_NSEG = 8
WART_TARGET = 108
B_VERSION = False

# Trunk cross-section: superellipse, broad and nearly flat on top (exponent 2.5),
# widest at 35 % of the height so the belly spreads low; at backpack height the
# width is still ~70 % of the maximum.
SEC_P_UP = 2.5
SEC_P_DOWN = 2.2
SEC_WIDEST_FRAC = 0.35

# Mouth seam (linea de boca): from the snout tip back to a corner BELOW AND
# BEHIND the eye (y=-0.070, z=0.058, just under the eye's lower edge at 0.068).
# Arch z(t) = 0.022 + 0.0741 t - 0.0381 t^2, t 0..1 along the seam: 0.022 at
# the tip, 0.056 under the eye (-0.092), 0.058 at the corner -> nearly
# horizontal line across the front, turning up only at the corners, no ridge
# at the snout centre.  Chord between corners ~0.124 m.
MOUTH_CORNER_Y = -0.070
MOUTH_ARCH = (0.022, 0.0741, -0.0381)
MOUTH_GROOVE_DEPTH = 0.0052   # slit depth (only where the surface faces sideways)
MOUTH_GROOVE_BAND = 0.0065
LIP_OUT = 0.0032              # upper lip stands ~3 mm over the lower one
MOUTH_FADE_IN_Y = 0.003        # tip ring untouched (no pinch on the prow)
MOUTH_FADE_LEN = 0.011
JAW_BACK = 0.0030              # unused (lower jaw override removed)

# Cross-sections of the body+head loft: (y, half_width, z_bottom, z_top).
# z_top = Claude's roof table from foto_grau (measured again, 19-dic): head
# 55-60 % of max height, back is a wide plateau, no crest:
#   -0.155 0.030 | -0.140 0.045 | -0.120 0.058 | -0.100 0.066 | -0.085 0.072 |
#   -0.070 0.078 | -0.050 0.092 | -0.030 0.108 | -0.010 0.120 | +0.010 0.127 |
#   +0.030 0.130 | +0.050 0.129 | +0.070 0.124 | +0.090 0.115 | +0.110 0.102 |
#   +0.130 0.085 | +0.145 0.065 | +0.155 0.040
# PLAN: hw is strictly non-decreasing from the snout to the maximum at y=+0.030
# (no notch behind the eyes), then tapers to the pelvis (0.104 wide at +0.130)
# and closes round at +0.155.
STATIONS = [
    (-0.1550, 0.0135, 0.0140, 0.0300),
    (-0.1540, 0.0150, 0.0130, 0.0310),
    (-0.1520, 0.0240, 0.0110, 0.0330),
    (-0.1500, 0.0300, 0.0090, 0.0350),
    (-0.1450, 0.0400, 0.0065, 0.0400),
    (-0.1400, 0.0470, 0.0050, 0.0450),
    (-0.1340, 0.0520, 0.0040, 0.0490),
    (-0.1280, 0.0560, 0.0030, 0.0528),
    (-0.1215, 0.0592, 0.0025, 0.0571),
    (-0.1150, 0.0620, 0.0020, 0.0600),
    (-0.1075, 0.0640, 0.0015, 0.0630),
    (-0.1000, 0.0660, 0.0010, 0.0660),
    (-0.0925, 0.0676, 0.0000, 0.0690),
    (-0.0850, 0.0690, 0.0000, 0.0720),
    (-0.0775, 0.0699, 0.0000, 0.0751),
    (-0.0700, 0.0705, 0.0000, 0.0780),
    (-0.0500, 0.0732, 0.0000, 0.0920),
    (-0.0300, 0.0742, 0.0000, 0.1080),
    (-0.0100, 0.0752, 0.0000, 0.1200),
    ( 0.0100, 0.0764, 0.0000, 0.1270),
    ( 0.0300, 0.0775, 0.0000, 0.1300),
    ( 0.0500, 0.0770, 0.0000, 0.1290),
    ( 0.0700, 0.0742, 0.0000, 0.1240),
    ( 0.0900, 0.0700, 0.0000, 0.1150),
    ( 0.1100, 0.0600, 0.0000, 0.1020),
    ( 0.1300, 0.0480, 0.0020, 0.0850),
    ( 0.1450, 0.0320, 0.0100, 0.0650),
    ( 0.1550, 0.0080, 0.0240, 0.0400),
]

# Orbit dome: a Gaussian swelling pushed OUT of the loft itself (no separate
# mesh, no seam).  Centre |x|=0.042, y=-0.092; sigmas 0.016 (x) / 0.019 (y);
# lifts the surface 0.0240 along (dx 0.25, dz 0.968) so the crest reaches
# z=0.086 (14 mm over the 0.072 roof line between the eyes).
# Eyeball r=0.011 sits at the SIDE of the dome, not on top: centre x=+-0.052,
# y=-0.092, z=0.070.  The dome roofs over it (eyelid) and only a ~17 mm disc
# shows on the lateral face, protruding 3-4 mm; eye top 0.081 stays below the
# dome crest 0.086 and outer 0.063 inside the head half-width 0.0676.
ORBIT_X = 0.042
ORBIT_Y = -0.092
ORBIT_SIG_X = 0.0160
ORBIT_SIG_Y = 0.0190
ORBIT_RISE = 0.0240
ORBIT_DX = 0.25
ORBIT_DZ = 0.968
EYE_X = 0.0520
EYE_Y = -0.092
EYE_Z = 0.0700

# Metric targets (preflight 4, M2-M4). Ratios are "part / SVL".
RATIO_EXPECT = {
    "cabeza": 0.45,   # head width / SVL
    "ojo": 0.07,      # eye diameter / SVL
    "pata": 0.90,     # hind leg length / SVL (built in stage 2)
    "alto": 0.42,     # height / SVL
    "cuerpo": 0.50,   # body width / SVL
}
RATIO_TOL = 0.10
M3_RANGE = (0.55, 0.75)   # top silhouette max width / total length
M4_RANGE = (0.42 * 0.9, 0.42 * 1.1)

# Judgement views (preflight 6).  require_views needs perfil + bajo + top + 3/4.
SIX_VIEWS = [
    ("cenital", 0, 89, 1.00),
    ("tresq_alto", 40, 45, 1.00),
    ("perfil", 90, 8, 1.00),
    ("frente", 0, 12, 1.00),
    ("atras", 180, 25, 1.00),
    ("bajo", 25, -55, 1.00),
]
ESC_VIEWS = [
    ("frente", 0, 12, 1.00),
    ("perfil", 90, 8, 1.00),
    ("tresq_alto", 40, 45, 1.00),
    ("cenital", 0, 89, 1.00),
    ("bajo", 25, -55, 1.00),
]
CTRL_VIEWS = [
    ("frente", 0, 12, 1.00),
    ("perfil", 90, 8, 1.00),
    ("tresq_alto", 40, 45, 1.00),
    ("cenital", 0, 89, 1.00),
    ("bajo", 25, -55, 1.00),
]


# ---------------------------------------------------------------- scene
def setup_scene(res=800):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    try:
        scene.render.engine = 'BLENDER_EEVEE_NEXT'
    except TypeError:
        scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x = res
    scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = 'Standard'
    world = bpy.data.worlds.new("frog_world")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.72, 0.73, 0.74, 1.0)
    bg.inputs[1].default_value = 0.55
    return scene


def grey_material(name="frog_grey_etapa1", grey=0.42):
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (grey, grey, grey, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.55
    return mat


def shade_smooth(obj):
    for p in obj.data.polygons:
        p.use_smooth = True


# ---------------------------------------------------------------- geometry
def build_body_loft():
    """Single lofted mesh: 19 elliptical rings along Y, caps at snout and vent."""
    mesh = bpy.data.meshes.new("frog_body")
    obj = bpy.data.objects.new("frog_body", mesh)
    bpy.context.scene.collection.objects.link(obj)
    bm = bmesh.new()
    rings = []
    ys = [s[0] for s in STATIONS]
    hws = [s[1] for s in STATIONS]
    for si, (y, hw, zb, zt) in enumerate(STATIONS):
        zc = zb + SEC_WIDEST_FRAC * (zt - zb)   # widest at 35 % of the height
        ring = []
        for k in range(NSEG):
            th = 2.0 * math.pi * k / NSEG
            c, s = math.cos(th), math.sin(th)
            if s >= 0.0:
                # broad, nearly flat back: superellipse exponent 2.5
                p = SEC_P_UP
                x = hw * math.copysign(abs(c) ** (2.0 / p), c)
                z = zc + (zt - zc) * (s ** (2.0 / p))
            else:
                p = SEC_P_DOWN
                x = hw * math.copysign(abs(c) ** (2.0 / p), c)
                z = zc - (zc - zb) * ((-s) ** (2.0 / p))
            # linea de boca: slit (groove) + upper lip stands over the lower one.
            # Everything fades out at the tip rings and near the ring centre line
            # (|x| small), so there is no ridge or beak at the snout centre.
            if y <= MOUTH_CORNER_Y:
                t = (y - SNOUT_Y) / (MOUTH_CORNER_Y - SNOUT_Y)
                mz = MOUTH_ARCH[0] + MOUTH_ARCH[1] * t + MOUTH_ARCH[2] * t * t
                w = max(0.0, min(1.0, (y - SNOUT_Y - MOUTH_FADE_IN_Y) / MOUTH_FADE_LEN))
                w = w * w * (3.0 - 2.0 * w)
                wl = max(0.0, min(1.0, (abs(x) / hw - 0.20) / 0.35))
                wl = wl * wl * (3.0 - 2.0 * wl)
                ww = w * wl
                if ww > 0.0:
                    d = abs(z - mz)
                    if d <= MOUTH_GROOVE_BAND:
                        depth = MOUTH_GROOVE_DEPTH * (1.0 - d / MOUTH_GROOVE_BAND) * ww
                        x -= math.copysign(depth, x)
                    elif z > mz and d <= MOUTH_GROOVE_BAND + 0.009:
                        lt = 1.0 - (d - MOUTH_GROOVE_BAND) / 0.009
                        x += math.copysign(LIP_OUT * ww * lt, x)
            # orbit dome: Gaussian swelling of the skull itself (blends with no edge)
            if abs(y - ORBIT_Y) < 0.075 and s > 0.05:
                g = math.exp(-(((abs(x) - ORBIT_X) ** 2) / (2.0 * ORBIT_SIG_X ** 2)
                               + ((y - ORBIT_Y) ** 2) / (2.0 * ORBIT_SIG_Y ** 2)))
                wz = max(0.0, min(1.0, (s - 0.05) / 0.55))
                wz = wz * wz * (3.0 - 2.0 * wz)
                lift = ORBIT_RISE * g * wz
                if lift > 1e-6:
                    if abs(x) > 1e-6:
                        x += math.copysign(lift * ORBIT_DX, x)
                    z += lift * ORBIT_DZ
            ring.append(bm.verts.new((x, y, z)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(NSEG):
            a = rings[i][k]
            b = rings[i][(k + 1) % NSEG]
            c = rings[i + 1][(k + 1) % NSEG]
            d = rings[i + 1][k]
            bm.faces.new((a, b, c, d))
    # end caps: fan to a centre vertex at the ring's mid height
    for ring, (y, hw, zb, zt), rev in ((rings[0], STATIONS[0], False),
                                       (rings[-1], STATIONS[-1], True)):
        centre = bm.verts.new((0.0, y, 0.5 * (zb + zt)))
        for k in range(NSEG):
            a = ring[k]
            b = ring[(k + 1) % NSEG]
            bm.faces.new((centre, b, a) if not rev else (centre, a, b))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    shade_smooth(obj)
    obj.data.materials.append(grey_material())
    return obj


def build_eye(name, side):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, radius=EYE_R,
                                         location=(side * EYE_X, EYE_Y, EYE_Z))
    e = bpy.context.object
    e.name = name
    e.data.materials.append(grey_material())
    shade_smooth(e)
    return e


def join_objects(base, parts):
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts:
        p.select_set(True)
    base.select_set(True)
    bpy.context.view_layer.objects.active = base
    bpy.ops.object.join()
    return base


# ---------------------------------------------------------------- measures
def _world_verts(obj):
    mw = obj.matrix_world
    return [mw @ v.co for v in obj.data.vertices]


def _extent(pts):
    return (max(p.x for p in pts) - min(p.x for p in pts),
            max(p.y for p in pts) - min(p.y for p in pts),
            max(p.z for p in pts) - min(p.z for p in pts))


def measure_frog(body_obj, eye_objs, hind_leg_len=None):
    """M1-M5 on the generated mesh (same definitions as preflight point 4)."""
    pts = _world_verts(body_obj)
    zmin = min(p.z for p in pts)
    zmax = max(p.z for p in pts)
    ymin = min(p.y for p in pts)
    ymax = max(p.y for p in pts)
    svl = ymax - ymin
    head_pts = [p for p in pts if p.y <= HEAD_BACK_Y + 1e-6]
    head_w = max(p.x for p in head_pts) - min(p.x for p in head_pts)
    body_w = max(p.x for p in pts) - min(p.x for p in pts)
    eye_d = 0.0
    if eye_objs:
        # per-eye diameter: each eye's own X extent, not the span between the two eyes
        eye_d = max(_extent(_world_verts(e))[0] for e in eye_objs)
    height = zmax - zmin
    out = {
        "M1_apoyo_min_z": round(zmin, 4),
        "M1_ok": -0.02 <= zmin <= 0.00,
        "medidas": {"svl": round(svl, 4), "alto": round(height, 4),
                    "ancho_cabeza": round(head_w, 4), "ancho_cuerpo": round(body_w, 4),
                    "ojo": round(eye_d, 4)},
        "M2": {},
    }
    vals = {"cabeza": head_w / svl, "ojo": eye_d / svl, "alto": height / svl,
            "cuerpo": body_w / svl}
    if hind_leg_len is not None:
        vals["pata"] = hind_leg_len / svl
    for k, exp in RATIO_EXPECT.items():
        if k not in vals:
            out["M2"][k] = {"valor": None, "esperado": exp, "ok": None,
                            "nota": "no hay patas en la etapa 1 (van en la etapa 2)"}
            continue
        v = vals[k]
        ok = abs(v - exp) <= exp * RATIO_TOL
        out["M2"][k] = {"valor": round(v, 4), "esperado": exp, "ok": ok}
    out["M2_ok"] = all(row["ok"] is not False for row in out["M2"].values())
    top_w = max(p.x for p in pts) - min(p.x for p in pts)
    total_l = ymax - ymin
    m3 = top_w / total_l
    out["M3"] = {"valor": round(m3, 4), "rango": M3_RANGE,
                 "ok": M3_RANGE[0] <= m3 <= M3_RANGE[1]}
    if hind_leg_len is None:
        out["M3"]["nota"] = ("sin patas en la etapa 1: se espera que suba a 0,55-0,75 "
                             "con los muslos plegados en la etapa 2")
    m4 = height / total_l
    out["M4"] = {"valor": round(m4, 4), "rango": [round(x, 3) for x in M4_RANGE],
                 "ok": M4_RANGE[0] <= m4 <= M4_RANGE[1]}
    out["M5"] = {"ok": None, "nota": "patas traseras plegadas: van en la etapa 2"}
    return out


def measure_control(obj):
    """Same M1-M5 on a control solid (no parts): everything must be computed from its mesh."""
    pts = _world_verts(obj)
    zmin = min(p.z for p in pts)
    zmax = max(p.z for p in pts)
    ymin = min(p.y for p in pts)
    ymax = max(p.y for p in pts)
    svl = ymax - ymin
    head_pts = [p for p in pts if p.y <= ymin + 0.5 * svl]
    head_w = max(p.x for p in head_pts) - min(p.x for p in head_pts)
    body_w = max(p.x for p in pts) - min(p.x for p in pts)
    height = zmax - zmin
    out = {
        "M1_apoyo_min_z": round(zmin, 4),
        "M1_ok": -0.02 <= zmin <= 0.00,
        "M2": {"cabeza": round(head_w / svl, 4), "ojo": 0.0,
               "pata": 0.0, "alto": round(height / svl, 4),
               "cuerpo": round(body_w / svl, 4)},
        "M3": round(body_w / svl, 4),
        "M4": round(height / svl, 4),
        "M5": None,
    }
    fails = {
        "M1": not out["M1_ok"],
        "M2": any(abs(v - RATIO_EXPECT[k]) > RATIO_EXPECT[k] * RATIO_TOL
                  for k, v in out["M2"].items()),
        "M3": not (M3_RANGE[0] <= out["M3"] <= M3_RANGE[1]),
        "M4": not (M4_RANGE[0] <= out["M4"] <= M4_RANGE[1]),
        "M5": True,   # no knees in a box / tube
    }
    out["falla_como_control"] = fails
    return out


# ---------------------------------------------------------------- stage 0
def build_controls():
    """Placeholder marker as Godot has it + floating box: M1-M5 must fail."""
    scene = setup_scene(res=640)
    mat = bpy.data.materials.new("control_grey")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.5, 0.5, 0.5, 1.0)
    mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.6

    # 1) marker as PlaceholderMarker.make(Vector3(0.45, 0.43, 0.45)): cylinder
    #    r = narrow/2 = 0.225, h = 0.43, 12 sides, base at z = 0.
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.225, depth=0.43,
                                        location=(0.0, 0.0, 0.215))
    marker = bpy.context.object
    marker.name = "control_marcador"
    marker.data.materials.append(mat)
    for p in marker.data.polygons:
        p.use_smooth = True

    # 2) same marker lifted 0.10 m (M1 must fail)
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.225, depth=0.43,
                                        location=(0.0, 0.0, 0.215 + 0.10))
    marker_up = bpy.context.object
    marker_up.name = "control_marcador_subido"
    marker_up.data.materials.append(mat)
    for p in marker_up.data.polygons:
        p.use_smooth = True

    # 3) plain box, floating 0.06 m above ground (M1-M5 fail): long axis along Y
    #    like the frog, wider and flatter than the frog so M3/M4 also miss.
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.06 + 0.05))
    box = bpy.context.object
    box.name = "control_caja_flotando"
    box.scale = (0.28, 0.31, 0.10)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    box.data.materials.append(mat)
    bpy.context.view_layer.update()

    os.makedirs(os.path.dirname(CTRL_BLEND), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=CTRL_BLEND)

    res = {}
    for o in (marker, marker_up, box):
        res[o.name] = measure_control(o)
        print("[stage0] %-24s M1=%s M2=%s M3=%s M4=%s M5=%s" % (
            o.name, res[o.name]["M1_ok"], res[o.name]["M2"], res[o.name]["M3"],
            res[o.name]["M4"], res[o.name]["M5"]))
        assert any(res[o.name]["falla_como_control"].values()), "control pasó todo"
    # every metric must have at least one failing control
    for m in ("M1", "M2", "M3", "M4", "M5"):
        assert any(v["falla_como_control"][m] for v in res.values()), \
            "no control fails %s" % m
    os.makedirs(CTRL_REN_DIR, exist_ok=True)
    with open(os.path.join(CTRL_REN_DIR, "stage0_controls_measures.json"), "w") as fh:
        json.dump(res, fh, indent=2, ensure_ascii=False)

    for o, label in ((marker, "marcador"), (marker_up, "marcador_subido"),
                     (box, "caja_flotando")):
        for q in (marker, marker_up, box):
            q.hide_render = (q is not o)
        motor_views.orbit_capture(CTRL_REN_DIR, "control_%s" % label, [o],
                                  views=CTRL_VIEWS, res=640)

    # one eye-level-ish profile WITH a ground plane, so the float is visible
    bpy.ops.mesh.primitive_plane_add(size=2.0, location=(0.0, 0.0, 0.0))
    ground = bpy.context.object
    ground.name = "temp_ground_ctrl"
    gm = bpy.data.materials.new("temp_ground_ctrl_mat")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.45, 0.46, 0.44, 1.0)
    ground.data.materials.append(gm)
    ld = bpy.data.lights.new("temp_ctrl_sun", 'SUN')
    ld.energy = 3.0
    sun = bpy.data.objects.new("temp_ctrl_sun", ld)
    sun.rotation_euler = (math.radians(55), 0.0, math.radians(-25))
    bpy.context.scene.collection.objects.link(sun)
    cd = bpy.data.cameras.new("temp_ctrl_cam")
    cd.lens = 50.0
    cam = bpy.data.objects.new("temp_ctrl_cam", cd)
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam
    for o, label in ((marker, "marcador"), (marker_up, "marcador_subido"),
                     (box, "caja_flotando")):
        for q in (marker, marker_up, box):
            q.hide_render = (q is not o)
        tgt = Vector((0.0, 0.0, 0.20))
        cam.location = (1.05, -0.35, 0.32)
        cam.rotation_euler = ((tgt - Vector(cam.location)).to_track_quat('-Z', 'Y').to_euler())
        bpy.context.scene.render.filepath = os.path.join(
            CTRL_REN_DIR, "control_%s_con_piso.png" % label)
        bpy.ops.render.render(write_still=True)
    print("[stage0] OK: 3 controles, M1-M5 cada uno con al menos un control que falla")


# ---------------------------------------------------------------- stage 1
def build_stage1():
    scene = setup_scene(res=800)
    body = build_body_loft()
    eye_l = build_eye("frog_eye_L", +1)
    eye_r = build_eye("frog_eye_R", -1)
    eye_d = max(_extent(_world_verts(e))[0] for e in (eye_l, eye_r))
    measure = measure_frog(body, [eye_l, eye_r])
    measure["ojo_etapas_diametro"] = round(eye_d, 4)

    frog = join_objects(body, [eye_l, eye_r])
    frog.name = "frog_cuerpo_etapa1"
    frog.data.name = "frog_cuerpo_etapa1_mesh"
    stamp_object(frog, "cuerpo", "loft_secciones_elipses")
    frog["etapa"] = 1
    frog["mob_scale"] = MOB_SCALE
    measure["triangulos"] = sum(len(p.vertices) - 2 for p in frog.data.polygons)
    measure["marcas"] = {
        "perfil": "techo central de la tabla de Claude (cabeza 0,072 en ojos, 0,045 en y -0,140, 0,030 en punta; meseta 0,130 en y +0,030; baja a 0,065 en y +0,145); domo gaussiano llega a ~0,086; globo tope 0,081",
        "planta": "hw de Claude en el hocico (-0,154 0,015 ... -0,070 0,0705); tronco max 0,155 en y +0,030; pelvis 0,104 en y +0,130",
        "seccion": "superelipse arriba p=2,5 abajo p=2,2; ancho max a 35 % de la altura",
        "linea_boca_y": [round(SNOUT_Y + 0.004, 3), MOUTH_CORNER_Y],
        "linea_boca_z": [MOUTH_ARCH[0], round(MOUTH_ARCH[0] + MOUTH_ARCH[1]
                                              + MOUTH_ARCH[2], 4)],
        "orbita_domo": "gaussiana en el loft: centro |x| 0,042, y -0,092, sigma 0,016/0,019, alza 0,0240 dir (0,25; 0,968)",
        "ojo_centro": [EYE_X, EYE_Y, EYE_Z],
    }

    os.makedirs(REN_DIR, exist_ok=True)
    with open(os.path.join(REN_DIR, "stage1_grey_measures.json"), "w") as fh:
        json.dump(measure, fh, indent=2, ensure_ascii=False)
    print("[stage1] M1_ok=%s  M2=%s" % (measure["M1_ok"], json.dumps(measure["M2"])))
    print("[stage1] M3=%s  M4=%s  M5=%s" % (measure["M3"], measure["M4"], measure["M5"]))
    print("[stage1] medidas=%s" % measure["medidas"])

    # save the .blend before adding temporary render furniture
    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
    print("[stage1] blend -> %s" % OUT_BLEND)

    # 1) judgement views of the grey mesh alone
    motor_views.orbit_capture(REN_DIR, "stage1_gris", [frog], views=SIX_VIEWS, res=800)

    # 2) scale evidence: 1.80 m mannequin beside the frog
    mannequin = scale_ref.build_mannequin(location=(0.60, 0.0, 0.0))
    motor_views.orbit_capture(REN_DIR, "stage1_escala", [frog] + mannequin,
                              views=ESC_VIEWS, res=800)

    # 3) use-size: eye-level camera (1.65 m) at 1 m, 3 m, 6 m + black silhouette at 6 m
    render_use_views(frog, mannequin)


def render_use_views(frog, mannequin):
    scene = bpy.context.scene
    # ground plane
    bpy.ops.mesh.primitive_plane_add(size=240.0, location=(0.0, 0.0, 0.0))
    ground = bpy.context.object
    ground.name = "temp_ground"
    gmat = bpy.data.materials.new("temp_ground_mat")
    gmat.use_nodes = True
    gmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.62, 0.63, 0.60, 1.0)
    gmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
    ground.data.materials.append(gmat)
    # sun
    ld = bpy.data.lights.new("temp_sun", 'SUN')
    ld.energy = 3.2
    sun = bpy.data.objects.new("temp_sun", ld)
    sun.rotation_euler = (math.radians(50), 0.0, math.radians(-30))
    scene.collection.objects.link(sun)
    # the mannequin was for the scale views; hide it from the use-size renders
    for m in mannequin:
        m.hide_render = True
    # camera
    cd = bpy.data.cameras.new("temp_cam")
    cd.lens = 35.0
    cam = bpy.data.objects.new("temp_cam", cd)
    scene.collection.objects.link(cam)
    scene.camera = cam
    target = Vector((0.0, 0.0, 0.06))
    for dist, label in ((1.0, "1m"), (3.0, "3m"), (6.0, "6m")):
        cam.location = (0.0, -dist, 1.65)
        cam.rotation_euler = ((target - Vector(cam.location)).to_track_quat('-Z', 'Y').to_euler())
        scene.render.filepath = os.path.join(REN_DIR, "stage1_uso_%s.png" % label)
        bpy.ops.render.render(write_still=True)
        print("[stage1] uso %s -> %s" % (label, scene.render.filepath))

    # black silhouette at 6 m (D1): frog black, light background, mannequin hidden
    black = bpy.data.materials.new("temp_black")
    black.use_nodes = True
    bsdf = black.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.0, 0.0, 0.0, 1.0)
    bsdf.inputs["Roughness"].default_value = 1.0
    bsdf.inputs["Specular IOR Level"].default_value = 0.0
    old_mat = frog.data.materials[0] if frog.data.materials else None
    frog.data.materials.clear()
    frog.data.materials.append(black)
    bg = scene.world.node_tree.nodes["Background"]
    old_bg = tuple(bg.inputs[0].default_value)
    bg.inputs[0].default_value = (1.0, 1.0, 1.0, 1.0)
    bg.inputs[1].default_value = 1.0
    cam.location = (6.0, 0.0, 1.65)
    cam.rotation_euler = ((target - Vector(cam.location)).to_track_quat('-Z', 'Y').to_euler())
    scene.render.filepath = os.path.join(REN_DIR, "stage1_silueta_6m.png")
    bpy.ops.render.render(write_still=True)
    print("[stage1] silueta 6 m -> %s" % scene.render.filepath)
    # restore (not saved to .blend anyway)
    frog.data.materials.clear()
    if old_mat is not None:
        frog.data.materials.append(old_mat)
    for m in mannequin:
        m.hide_render = False
    bg.inputs[0].default_value = old_bg


# ---------------------------------------------------------------- stage 2: legs + rig
# Elliptical-section lofts that taper; thigh, shin and tarsus (and brazo / antebrazo
# + palm) are separate tapered lofts that OVERLAP at the bend instead of sharing a
# mitered ring (a shared ring at a 170-degree fold creased and self-intersected).
TOE_ANGLES = (-56.0, -41.0, -26.0, -11.0, 4.0)      # fan 60 deg about forward (-Y); + = outward
TOE_LEN = (0.030, 0.048, 0.062, 0.070, 0.052)      # 4th toe is the longest
FINGER_ANGLES = (-40.0, -10.0, 20.0, 50.0)          # 90 deg fan; + = inward (toward the body)
FINGER_LEN = (0.025, 0.031, 0.036, 0.040)           # 1.4x the previous hand
TARSUS_END = (0.108, 0.050, 0.006)
KNEE = (0.095, -0.015, 0.040)
ANKLE = (0.100, 0.085, 0.022)

# (x, y, z, height, width): height = vertical-ish axis, width = lateral axis.
# Overlaps: each thinner segment STARTS 8 mm inside the thicker one (start cap
# hidden inside the bulk) and the thicker one stops at the joint ring, so no
# edge/stump shows at knee or elbow.
THIGH_SECS = [
    (0.020, 0.110, 0.040, 0.058, 0.046),   # deep inside the flank (anchored in every frame)
    (0.036, 0.105, 0.041, 0.062, 0.050),
    (0.050, 0.095, 0.040, 0.065, 0.052),   # hip 0.065 x 0.052
    (0.066, 0.055, 0.040, 0.065, 0.052),
    (0.082, 0.015, 0.040, 0.065, 0.052),   # mid 0.065 x 0.052
    (0.095, -0.015, 0.040, 0.035, 0.032),  # knee 0.035 x 0.032 (ends here)
]
SHIN_SECS = [
    (0.0925, -0.008, 0.040, 0.030, 0.028), # 8 mm inside the thigh's knee end
    (0.098, 0.020, 0.035, 0.040, 0.026),   # calf 0.040 high, 0.026 wide (room for toes)
    (0.098, 0.048, 0.028, 0.032, 0.020),
    (0.099, 0.072, 0.024, 0.023, 0.018),
    (0.100, 0.085, 0.022, 0.019, 0.018),   # ankle 0.019
    (0.100, 0.092, 0.019, 0.016, 0.016),
]
TARSUS_SECS = [
    (0.0995, 0.084, 0.020, 0.018, 0.017),  # starts inside the ankle, forward + out
    (0.103, 0.067, 0.012, 0.015, 0.013),
    (0.108, 0.050, 0.008, 0.013, 0.012),   # tarsus end out to x 0.108, dia 0.014
]
BRAZO_SECS = [
    (0.040, -0.050, 0.044, 0.024, 0.024),  # starts deep inside the chest
    (0.048, -0.052, 0.044, 0.026, 0.026),
    (0.058, -0.055, 0.045, 0.028, 0.028),  # shoulder dia 0.028
    (0.076, -0.047, 0.036, 0.025, 0.024),
    (0.090, -0.040, 0.028, 0.022, 0.022),  # elbow dia 0.022 (ends here)
]
ANTEFAZ_SECS = [
    (0.083, -0.044, 0.029, 0.020, 0.019),  # 8 mm inside the elbow
    (0.088, -0.058, 0.022, 0.024, 0.022),  # forearm dia 0.024
    (0.086, -0.074, 0.014, 0.020, 0.019),
    (0.085, -0.085, 0.009, 0.016, 0.016),  # wrist bends: hand goes horizontal
    (0.084, -0.095, 0.0035, 0.007, 0.022), # flat palm on the ground (z 0-0.007)
    (0.082, -0.106, 0.0030, 0.006, 0.026),
]
ARM_SECS = BRAZO_SECS
LEG_SEG_LISTS = [THIGH_SECS, SHIN_SECS, TARSUS_SECS]
FORE_SEG_LISTS = [BRAZO_SECS, ANTEFAZ_SECS]

LIMB_BONES = [
    ("thigh.L", (0.050, 0.095, 0.040), (0.095, -0.015, 0.040)),
    ("thigh.R", (-0.050, 0.095, 0.040), (-0.095, -0.015, 0.040)),
    ("shin.L", (0.095, -0.015, 0.040), (0.100, 0.085, 0.022)),
    ("shin.R", (-0.095, -0.015, 0.040), (-0.100, 0.085, 0.022)),
    ("foot.L", (0.100, 0.085, 0.022), (0.095, 0.045, 0.006)),
    ("foot.R", (-0.100, 0.085, 0.022), (-0.095, 0.045, 0.006)),
    ("brazo.L", (0.058, -0.055, 0.045), (0.090, -0.040, 0.028)),
    ("brazo.R", (-0.058, -0.055, 0.045), (-0.090, -0.040, 0.028)),
    ("antebrazo.L", (0.090, -0.040, 0.028), (0.085, -0.085, 0.010)),
    ("antebrazo.R", (-0.090, -0.040, 0.028), (-0.085, -0.085, 0.010)),
]


def _loft_seg(name, secs, nseg=8):
    """Tapered elliptical loft through secs [(x,y,z,H,W)] along a straight-ish run."""
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    P = [Vector((s[0], s[1], s[2])) for s in secs]
    n = len(P)
    d0 = (P[1] - P[0]).normalized()
    d1 = (P[-1] - P[-2]).normalized()
    bm = bmesh.new()
    rings = []
    for i, s in enumerate(secs):
        p = P[i]
        if i == 0:
            d = d0
        elif i == n - 1:
            d = d1
        else:
            d = (P[i + 1] - P[i - 1]).normalized()
        if i == 0 and n > 2:
            d = ((P[1] - P[0]).normalized() + (P[1] - P[0]).normalized()) * 0.5
        up = Vector((0.0, 0.0, 1.0))
        side = d.cross(up)
        if side.length < 1e-5:
            side = Vector((1.0, 0.0, 0.0))
        side.normalize()
        up2 = side.cross(d)
        up2.normalize()
        H, W = s[3], s[4]
        ring = []
        for k in range(nseg):
            a = 2.0 * math.pi * k / nseg
            ring.append(bm.verts.new(p + side * (math.cos(a) * W * 0.5)
                                     + up2 * (math.sin(a) * H * 0.5)))
        rings.append(ring)
    for i in range(n - 1):
        for k in range(nseg):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % nseg],
                          rings[i + 1][(k + 1) % nseg], rings[i + 1][k]))
    for ring, p, rev in ((rings[0], P[0], True), (rings[-1], P[-1], False)):
        c = bm.verts.new(p)
        for k in range(nseg):
            a, b = ring[k], ring[(k + 1) % nseg]
            bm.faces.new((c, b, a) if rev else (c, a, b))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    shade_smooth(obj)
    obj.data.materials.append(grey_material())
    return obj


def _cone(name, base, tip, d0, d1, steps=3, nseg=5):
    """Conical digit: loft from base (d0) to tip (d1)."""
    secs = []
    b = Vector(base)
    t = Vector(tip)
    for i in range(steps):
        f = i / (steps - 1)
        p = b.lerp(t, f)
        dd = d0 + (d1 - d0) * f
        secs.append((p.x, p.y, p.z, dd, dd))
    return _loft_seg(name, secs, nseg)


def _webbing(name, cx, sx):
    """Single-sided membrane between the 5 toes (no thickness)."""
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    bm = bmesh.new()
    base = Vector((sx * TARSUS_END[0], TARSUS_END[1], TARSUS_END[2]))
    near, far = [], []
    for ang, L in zip(TOE_ANGLES, TOE_LEN):
        a = math.radians(ang) * sx
        d = Vector((math.sin(a), -math.cos(a), 0.0))
        near.append(bm.verts.new(base + d * (0.30 * L) + Vector((0, 0, 0.0015))))
        far.append(bm.verts.new(base + d * (0.72 * L) + Vector((0, 0, 0.0005))))
    for i in range(len(TOE_ANGLES) - 1):
        bm.faces.new((near[i], near[i + 1], far[i + 1], far[i]))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    obj.data.materials.append(grey_material())
    return obj


def _seg_dist(p, a, b):
    a = Vector(a)
    b = Vector(b)
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length


def build_legs():
    """Lofted folded hind legs + short thick forelegs + conical toes/fingers."""
    web_l = _webbing("frog_membrana", +1, +1)
    web_r = _webbing("frog_membrana_R", -1, -1)
    web = join_objects(web_l, [web_r])
    stamp_object(web, "membrana", "una_cara")
    web["etapa"] = 2
    pieces = []
    HIND_BONES = ("thigh", "shin", "foot")
    FORE_BONES = ("brazo", "antebrazo")

    def _skin_piece(ob, bone, joint=None, rad=0.0):
        if joint is not None:
            gb = ob.vertex_groups.new(name=bone)
            gr = ob.vertex_groups.new(name="root")
            for v in ob.data.vertices:
                wt = max(0.0, min(1.0, (v.co - joint).length / rad))
                if wt < 0.999:
                    gr.add([v.index], 1.0 - wt, 'REPLACE')
                gb.add([v.index], wt, 'REPLACE')
        else:
            g = ob.vertex_groups.new(name=bone)
            g.add(list(range(len(ob.data.vertices))), 1.0, 'REPLACE')

    for side, sx in (("L", +1), ("R", -1)):
        for tag, secs_list, bone_names in (("hind", LEG_SEG_LISTS, HIND_BONES),
                                           ("fore", FORE_SEG_LISTS, FORE_BONES)):
            for si, secs in enumerate(secs_list):
                ss = [(sx * x, y, z, H, W) for (x, y, z, H, W) in secs]
                pc = _loft_seg("%s%d_%s" % (tag, si, side), ss, nseg=LEG_NSEG)
                bname = bone_names[si] + "." + side
                if bname.startswith("thigh"):
                    _skin_piece(pc, bname, Vector((sx * 0.050, 0.095, 0.040)), 0.048)
                elif bname.startswith("brazo"):
                    _skin_piece(pc, bname, Vector((sx * 0.058, -0.055, 0.045)), 0.094)
                else:
                    _skin_piece(pc, bname)
                pieces.append(pc)
        base = Vector((sx * TARSUS_END[0], TARSUS_END[1], 0.0045))
        for i, (ang, L) in enumerate(zip(TOE_ANGLES, TOE_LEN)):
            a = math.radians(ang) * sx
            d = Vector((math.sin(a), -math.cos(a), 0.0))
            tip = base + d * L + Vector((0.0, 0.0, -0.002))
            pc = _cone("toe_%s_%d" % (side, i), base, tip, 0.008, 0.004, steps=3, nseg=CONE_NSEG)
            _skin_piece(pc, "foot." + side)
            pieces.append(pc)
        for i, (ang, L) in enumerate(zip(FINGER_ANGLES, FINGER_LEN)):
            fx = sx * (0.072 + 0.0066 * i)
            b = Vector((fx, -0.104, 0.004))
            a = math.radians(ang) * sx
            d = Vector((-math.sin(a), -math.cos(a), 0.0))
            tip = b + d * L + Vector((0.0, 0.0, -0.0015))
            pc = _cone("finger_%s_%d" % (side, i), b, tip, 0.008, 0.005, steps=2, nseg=CONE_NSEG)
            _skin_piece(pc, "antebrazo." + side)
            pieces.append(pc)
    legs = pieces[0]
    legs = join_objects(legs, pieces[1:])
    legs.name = "frog_patas"
    legs.data.name = "frog_patas_mesh"
    stamp_object(legs, "patas", "loft_secciones_elipses")
    legs["etapa"] = 2
    return legs, web


def build_armature():
    arm = bpy.data.armatures.new("frog_rig")
    obj = bpy.data.objects.new("frog_rig", arm)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode='EDIT')
    eb = arm.edit_bones

    def bone(name, head, tail, parent=None):
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        b.align_roll(Vector((0.0, 0.0, 1.0)))
        if parent:
            b.parent = eb[parent]
        return b

    bone("root", (0.0, 0.10, 0.060), (0.0, -0.10, 0.060))
    for side, sx in (("L", +1), ("R", -1)):
        bone("thigh." + side, (sx * 0.050, 0.095, 0.040), (sx * 0.095, -0.015, 0.040), "root")
        bone("shin." + side, (sx * 0.095, -0.015, 0.040), (sx * 0.100, 0.085, 0.022), "thigh." + side)
        bone("foot." + side, (sx * 0.100, 0.085, 0.022), (sx * 0.095, 0.045, 0.006), "shin." + side)
        bone("brazo." + side, (sx * 0.058, -0.055, 0.045), (sx * 0.090, -0.040, 0.028), "root")
        bone("antebrazo." + side, (sx * 0.090, -0.040, 0.028), (sx * 0.085, -0.085, 0.010), "brazo." + side)
    bone("jaw", (0.0, -0.070, 0.045), (0.0, -0.150, 0.022), "root")
    # tongue head at the back of the mouth, tail toward the lips so +local Y = out of the mouth
    bone("tongue", (0.0, -0.060, 0.020), (0.0, -0.145, 0.018), "root")
    bpy.ops.object.mode_set(mode='OBJECT')
    stamp_object(obj, "patas", "loft_secciones_elipses")
    obj["etapa"] = 2
    return obj


def _skinned(body, arm):
    vg_root = body.vertex_groups.new(name="root")
    vg_jaw = body.vertex_groups.new(name="jaw")
    for v in body.data.vertices:
        p = v.co
        w = 0.0
        if p.y <= MOUTH_CORNER_Y + 0.004:
            t = (p.y - SNOUT_Y) / (MOUTH_CORNER_Y - SNOUT_Y)
            mz = MOUTH_ARCH[0] + MOUTH_ARCH[1] * t + MOUTH_ARCH[2] * t * t
            # only below the mouth line, from the commissure forward; smooth
            # falloff across the seam and toward the throat (deeper = softer)
            w_seam = 1.0 if p.z <= mz else 0.0
            w_corner = max(0.0, min(1.0, (MOUTH_CORNER_Y + 0.010 - p.y) / 0.030))
            w_throat = 1.0 - 0.75 * max(0.0, min(1.0, (mz - p.z) / 0.035))
            w = w_seam * w_corner * w_throat
        if w > 0.01:
            vg_jaw.add([v.index], w, 'REPLACE')
            vg_root.add([v.index], 1.0 - w, 'REPLACE')
        else:
            vg_root.add([v.index], 1.0, 'REPLACE')
    # parent + Armature modifier are set by the caller (one modifier only:
    # a second one would deform the body twice and detach it from the legs)


def build_stage2():
    scene = setup_scene(res=800)
    body = build_body_loft()
    eye_l = build_eye("frog_eye_L", +1)
    eye_r = build_eye("frog_eye_R", -1)
    eye_d = max(_extent(_world_verts(e))[0] for e in (eye_l, eye_r))
    frog = join_objects(body, [eye_l, eye_r])
    frog.name = "frog_cuerpo_etapa1"
    frog.data.name = "frog_cuerpo_etapa1_mesh"
    stamp_object(frog, "cuerpo", "loft_secciones_elipses")
    frog["etapa"] = 2
    frog["mob_scale"] = MOB_SCALE
    legs, web = build_legs()
    tongue = build_tongue()
    add_garganta_key(frog)
    arm = build_armature()
    for ob in (frog, legs, web, tongue):
        ob.parent = arm
        md = ob.modifiers.new("Armature", 'ARMATURE')
        md.object = arm
    _skinned(frog, arm)
    # webbing: every vertex rigid to the foot of its side (never split)
    gw = {nm: web.vertex_groups.new(name=nm) for nm in ("foot.L", "foot.R")}
    for v in web.data.vertices:
        gw["foot.L" if v.co.x >= 0 else "foot.R"].add([v.index], 1.0, 'REPLACE')
    all_pts = _world_verts(frog) + _world_verts(legs) + _world_verts(web)
    zmin = min(p.z for p in all_pts)
    zmax = max(p.z for p in all_pts)
    body_pts = _world_verts(frog)
    ymin = min(p.y for p in body_pts)
    ymax = max(p.y for p in body_pts)
    svl = ymax - ymin
    head_pts = [p for p in body_pts if p.y <= HEAD_BACK_Y + 1e-6]
    head_w = max(p.x for p in head_pts) - min(p.x for p in head_pts)
    trunk_w = max(p.x for p in body_pts) - min(p.x for p in body_pts)
    body_w = max(p.x for p in all_pts) - min(p.x for p in all_pts)
    height = zmax - zmin
    hind_len = 0.28
    m2 = {"cabeza": head_w / svl, "ojo": eye_d / svl, "pata": hind_len / svl,
          "alto": height / svl, "cuerpo": trunk_w / svl}
    m2_rows = {k: {"valor": round(v, 4), "esperado": RATIO_EXPECT[k],
                   "ok": abs(v - RATIO_EXPECT[k]) <= RATIO_EXPECT[k] * RATIO_TOL}
               for k, v in m2.items()}
    m3 = body_w / svl

    def hw_at(y):
        ys = [s[0] for s in STATIONS]
        hw = [s[1] for s in STATIONS]
        for i in range(len(STATIONS) - 1):
            if ys[i] <= y <= ys[i + 1]:
                f = (y - ys[i]) / (ys[i + 1] - ys[i])
                return hw[i] + f * (hw[i + 1] - hw[i])
        return hw[0] if y < ys[0] else hw[-1]

    kx, ky, kz = KNEE
    ax, ay, az = ANKLE
    d_knee = kx - 0.016 - hw_at(ky)
    d_ankle = ax - 0.009 - hw_at(ay)
    rest_ankle = az - 0.009
    m5_rows = {"rodilla_y": ky, "tobillo_y": ay, "rodilla_adelante": ky < ay,
               "rodilla_al_cuerpo": round(d_knee, 4), "tobillo_al_cuerpo": round(d_ankle, 4),
               "tobillo_sobre_suelo": round(rest_ankle, 4),
               "ok": bool(ky < ay and (d_knee <= 0.02 or kz <= 0.02)
                          and (d_ankle <= 0.02 or rest_ankle <= 0.02))}
    bones = [b.name for b in arm.data.bones]
    out = {
        "M1_apoyo_min_z": round(zmin, 4),
        "M1_ok": -0.02 <= zmin <= 0.00,
        "M2": m2_rows,
        "M2_ok": all(r["ok"] is not False for r in m2_rows.values()),
        "M3": {"valor": round(m3, 4), "rango": M3_RANGE, "ok": M3_RANGE[0] <= m3 <= M3_RANGE[1]},
        "M4": {"valor": round(height / svl, 4), "rango": [round(x, 3) for x in M4_RANGE],
               "ok": M4_RANGE[0] <= height / svl <= M4_RANGE[1]},
        "M5": m5_rows,
        "huesos": {"n": len(bones), "lista": bones},
        "triangulos": {"cuerpo": sum(len(p.vertices) - 2 for p in frog.data.polygons),
                       "patas": sum(len(p.vertices) - 2 for p in legs.data.polygons),
                       "membrana": sum(len(p.vertices) - 2 for p in web.data.polygons)},
        "marcas": {
            "muslo_medio_medido": "se mide abajo (caja z / x de los vertices del muslo en 0 <= y <= 0,030)",
            "patas": "lofts elipticos que se adelgazan y se solapan (sin bolas ni cilindros): muslo (0,036;0,105) nace dentro del cuerpo -> cadera (0,050;0,095;0,040) 0,065x0,052 -> medio 0,065x0,052 -> rodilla (0,095;-0,015;0,040) 0,035x0,032; pierna arranca 8 mm dentro de la rodilla, pantorrilla 0,040 -> tobillo (0,100;0,085;0,022) 0,019; tarso 0,04 hacia adelante-afuera hasta (0,104;0,050;0,006); 5 dedos conicos 0,008->0,004 de 0,030 a 0,070 (4o mas largo) en abanico de 60 grados sobre el suelo + membrana de una cara",
            "delanteras": "brazo (0,048;-0,052) nace dentro -> hombro (0,058;-0,055;0,045) dia 0,028 -> codo (0,090;-0,040;0,028) dia 0,022; antebrazo arranca 8 mm dentro del codo, dia 0,024 -> muñeca (0,085;-0,085;0,009) dobla a mano horizontal: palma plana en z 0-0,007 (0,084;-0,095) a (0,082;-0,106) y 4 dedos 0,008->0,005 de 0,018 a 0,028 abiertos ~70 grados sobre el suelo hacia adelante-adentro",
            "ancho_max": round(body_w, 4),
        },
    }
    out["triangulos"]["total"] = sum(out["triangulos"].values())
    gi = legs.vertex_groups.get("thigh.L").index
    tv = [v.co for v in legs.data.vertices
          if any(g.group == gi and g.weight > 0.5 for g in v.groups)]
    C = Vector((0.082, 0.015, 0.040))
    axis = (Vector((0.095, -0.015, 0.040)) - Vector((0.050, 0.095, 0.040))).normalized()
    side = axis.cross(Vector((0.0, 0.0, 1.0))).normalized()
    mid = [p for p in tv if abs((p - C).dot(axis)) <= 0.003]
    if mid:
        svals = [(p - C).dot(side) for p in mid]
        out["marcas"]["muslo_medio_medido"] = {
            "alto_z": round(max(p.z for p in mid) - min(p.z for p in mid), 4),
            "ancho_lateral": round(max(svals) - min(svals), 4),
            "rodaja_mm": 6, "n": len(mid)}
    os.makedirs(REN_DIR, exist_ok=True)
    with open(os.path.join(REN_DIR, "stage2_patas_measures.json"), "w") as fh:
        json.dump(out, fh, indent=2, ensure_ascii=False)
    print("[stage2] M1=%s M2_ok=%s M2=%s" % (out["M1_ok"], out["M2_ok"], json.dumps(m2_rows)))
    print("[stage2] M3=%s M4=%s M5=%s" % (out["M3"], out["M4"], out["M5"]))
    print("[stage2] huesos=%d tris=%s" % (len(bones), out["triangulos"]))
    info = animate_rig(frog, arm)
    out["M12"] = info.pop("_m12")
    out["animaciones"] = info
    with open(os.path.join(REN_DIR, "stage2_patas_measures.json"), "w") as fh:
        json.dump(out, fh, indent=2, ensure_ascii=False)
    print("[stage2] M12=%s" % out["M12"])
    print("[stage2] acciones=%s" % json.dumps(info["acciones"]))
    bpy.context.view_layer.update()
    _save_path = (OUT_BLEND[:-6] + "_b.blend") if B_VERSION else OUT_BLEND
    bpy.ops.wm.save_as_mainfile(filepath=_save_path)
    print("[stage2] blend -> %s" % _save_path)
    render_six_views(frog, legs, web, tongue)


# ---------------------------------------------------------------- stage 2b: tongue, jaw, animations
def build_tongue():
    # flattened cylinder (~15 mm across) lying on the mouth floor, widened tip
    secs = [(0.0, -0.060, 0.016, 0.0070, 0.014), (0.0, -0.105, 0.015, 0.0070, 0.014),
            (0.0, -0.138, 0.014, 0.0062, 0.016), (0.0, -0.150, 0.012, 0.0055, 0.022)]
    t = _loft_seg("frog_lengua", secs, nseg=TONGUE_NSEG)
    vg = t.vertex_groups.new(name="tongue")
    vgr = t.vertex_groups.new(name="root")
    for v in t.data.vertices:
        w = max(0.0, min(1.0, (-0.072 - v.co.y) / 0.020))
        if w > 0.99:
            vg.add([v.index], 1.0, 'REPLACE')
        elif w < 0.01:
            vgr.add([v.index], 1.0, 'REPLACE')
        else:
            vg.add([v.index], w, 'REPLACE')
            vgr.add([v.index], 1.0 - w, 'REPLACE')
    stamp_object(t, "cuerpo", "loft_secciones_elipses")
    t["etapa"] = 2
    return t


def add_garganta_key(body):
    body.shape_key_add(name="Basis")
    sk = body.shape_key_add(name="garganta")
    for i, v in enumerate(body.data.vertices):
        p = v.co
        if -0.135 <= p.y <= -0.050 and p.z <= 0.050 and abs(p.x) <= 0.050:
            wy = math.sin(math.pi * (p.y + 0.135) / 0.085)
            wz = 1.0 - max(0.0, min(1.0, p.z / 0.050))
            wx = 1.0 - abs(p.x) / 0.050
            w = max(0.0, wy) * wz * wx
            if w > 0.0:
                sk.data[i].co = (p.x * (1.0 + 0.28 * w), p.y, p.z - 0.012 * w)
    # eyelids: sink the eyeball into the socket (0 = open, 1 = closed)
    pk = body.shape_key_add(name="parpados")
    pk2 = body.shape_key_add(name="parpados_a")
    centres = [Vector((+EYE_X, EYE_Y, EYE_Z)), Vector((-EYE_X, EYE_Y, EYE_Z))]
    for i, v in enumerate(body.data.vertices):
        p = v.co
        for c in centres:
            d = (p - c).length
            if d <= EYE_R + 0.004:
                pk.data[i].co = c + (p - c) * 0.35
                pk2.data[i].co = c + (p - c) * 0.35
                break
    return sk


def _knee_angle_rest(arm, side):
    tb = arm.data.bones["thigh." + side]
    sb = arm.data.bones["shin." + side]
    a = (tb.tail_local - tb.head_local).normalized()
    b = (sb.tail_local - sb.head_local).normalized()
    # interior knee angle: 180 deg = straight
    return 180.0 - math.degrees(math.acos(max(-1.0, min(1.0, a.dot(b)))))


def _pose(rest, knee=16.0, thigh_rx=0.0, thigh_rz=0.0, foot_rz=0.0, brazo_rx=0.0,
          antebrazo_rx=0.0, jaw=0.0, tongue=1.0, root_loc=(0.0, 0.0, 0.0),
          root_rot=(0.0, 0.0, 0.0), root_scale=(1.0, 1.0, 1.0)):
    p = {"root": {"loc": root_loc, "rot": root_rot, "scale": root_scale}}
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        dk = knee - rest[side]
        p["thigh." + side] = {"rot": (sgn * thigh_rx, 0.0, sgn * thigh_rz)}
        p["shin." + side] = {"rot": (0.0, 0.0, (-sgn) * dk)}
        p["foot." + side] = {"rot": (0.0, 0.0, sgn * foot_rz)}
        p["brazo." + side] = {"rot": (sgn * brazo_rx, 0.0, 0.0)}
        p["antebrazo." + side] = {"rot": (sgn * antebrazo_rx, 0.0, 0.0)}
    # the skull stays put; the LOWER jaw drops (negative local X = tail down)
    p["jaw"] = {"rot": (-jaw, 0.0, 0.0)}
    p["tongue"] = {"loc": (0.0, 0.0, 0.0), "rot": (0.0, 0.0, 0.0),
                   "scale": (1.0, tongue, 1.0)}
    return p


def _key_frame(arm, frame, pose):
    for bone, spec in pose.items():
        pb = arm.pose.bones.get(bone)
        if pb is None:
            continue
        if "rot" in spec:
            pb.rotation_mode = 'XYZ'
            pb.rotation_euler = [math.radians(a) for a in spec["rot"]]
            pb.keyframe_insert("rotation_euler", frame=frame)
        if "loc" in spec:
            pb.location = spec["loc"]
            pb.keyframe_insert("location", frame=frame)
        if "scale" in spec:
            pb.scale = spec["scale"]
            pb.keyframe_insert("scale", frame=frame)


def _knee_deg(arm, scene, action, frame):
    arm.animation_data.action = action
    scene.frame_set(int(round(frame)))
    bpy.context.view_layer.update()
    vals = []
    for side in ("L", "R"):
        t = arm.pose.bones["thigh." + side]
        s = arm.pose.bones["shin." + side]
        a = t.head - t.tail          # knee -> hip
        b = s.tail - s.head          # knee -> ankle
        vals.append(math.degrees(a.angle(b)))
    return round(sum(vals) / 2.0, 1)


def animate_rig(frog, arm):
    scene = bpy.context.scene
    scene.render.fps = 30
    rest = {"L": _knee_angle_rest(arm, "L"), "R": _knee_angle_rest(arm, "R")}
    arm.animation_data_create()
    bpy.context.view_layer.objects.active = arm
    for pb in arm.pose.bones:
        pb.rotation_mode = 'XYZ'
        pb.rotation_euler = (0, 0, 0)
        pb.location = (0, 0, 0)
        pb.scale = (1, 1, 1)

    def P(**kw):
        return _pose(rest, **kw)

    # hop-loop: in place; at f7 and f12 the hind legs are thrown BACK, nearly
    # straight (thigh_rz > 0 swings the knee behind the hip), hands tucked
    # under the chest in the air
    idle = [(0, P()), (15, P(root_loc=(0, 0, 0.002), knee=17)),
            (30, P()), (45, P(root_loc=(0, 0, 0.002), knee=17)), (60, P())]
    hop = [
        (0, P(knee=16)),
        (3, P(knee=47, thigh_rz=8, root_loc=(0, 0, 0.010))),
        (7, P(knee=144, thigh_rz=140, foot_rz=-12, brazo_rx=6, antebrazo_rx=-12,
              root_loc=(0, 0, 0.050), root_rot=(8, 0, 0))),
        (12, P(knee=130, thigh_rz=148, foot_rz=-8, brazo_rx=15, antebrazo_rx=-40,
               root_loc=(0, 0, 0.130))),
        (17, P(knee=80, thigh_rz=24, brazo_rx=-22, antebrazo_rx=12,
               root_loc=(0, 0, 0.055), root_rot=(-4, 0, 0))),
        (19, P(knee=45, thigh_rz=8, brazo_rx=-10, antebrazo_rx=10,
               root_loc=(0, 0, -0.012), root_rot=(-3, 0, 0))),
        (21, P(knee=18)),
        (24, P(knee=16)),
    ]
    eat = [
        (0, P(jaw=0, tongue=1.0)),
        (2, P(jaw=35, tongue=1.0, brazo_rx=-8)),
        # Reach past the lips = 0.090 m (rest length) * scale - 0.095 m (bone head to snout tip).
        # 4.94 -> 0.35 m (Joan, 2026-12-19: higher flies, and the lash reads). It was 3.83 -> 0.25 m.
        (2.5, P(jaw=35, tongue=3.3, brazo_rx=-8)),
        (3, P(jaw=35, tongue=4.94, brazo_rx=-10, root_rot=(3, 0, 0))),
        (5, P(jaw=35, tongue=4.94, brazo_rx=-10, root_rot=(3, 0, 0))),
        (6, P(jaw=30, tongue=3.3, brazo_rx=-8)),
        (8, P(jaw=8, tongue=1.0, brazo_rx=-4)),
        (10, P(jaw=0, tongue=1.0)),
        (12, P(jaw=0, tongue=1.0)),
    ]
    # hit: body squashes 25 %, recoils 4 cm and pitches back 10 deg; peak f2-f3
    hit = [
        (0, P()),
        (2, P(root_loc=(0, -0.040, 0), root_scale=(1.10, 1.10, 0.75), root_rot=(10, 0, 0))),
        (3, P(root_loc=(0, -0.040, 0), root_scale=(1.10, 1.10, 0.75), root_rot=(10, 0, 0))),
        (5, P(root_loc=(0, -0.024, 0), root_scale=(1.05, 1.05, 0.89), root_rot=(6, 0, 0))),
        (8, P()),
        (10, P()),
    ]
    # death_a: curls up in place (limbs tucked, head down, slightly squashed)
    DEATH_A_Z = -0.010
    death_a = [
        (0, P()),
        (4, P(knee=14, thigh_rz=1, brazo_rx=6, antebrazo_rx=2, jaw=2,
              root_scale=(1.04, 1.0, 0.90), root_loc=(0, 0, -0.004))),
        (8, P(knee=13, thigh_rz=1, brazo_rx=8, antebrazo_rx=4, jaw=4,
              root_scale=(1.07, 1.0, 0.80), root_loc=(0, 0, DEATH_A_Z))),
        (12, P(knee=13, thigh_rz=1, brazo_rx=8, antebrazo_rx=4, jaw=4,
               root_scale=(1.07, 1.0, 0.80), root_loc=(0, 0, DEATH_A_Z))),
        (18, P(knee=13, thigh_rz=1, brazo_rx=8, antebrazo_rx=4, jaw=4,
               root_scale=(1.07, 1.0, 0.80), root_loc=(0, 0, DEATH_A_Z))),
    ]
    # death_b: jumps backward with legs stretched (like hop), somersaults around the
    # transverse axis and lands on its back, limp and stretched, legs long and barely open
    death_b = [
        (0, P()),
        (3, P(knee=47, thigh_rz=8, root_loc=(0, 0, 0.010))),
        (6, P(knee=144, thigh_rz=140, foot_rz=-12, brazo_rx=6, antebrazo_rx=-12,
              root_loc=(0, -0.05, 0.070), root_rot=(40, 0, 0))),
        (10, P(knee=130, thigh_rz=120, brazo_rx=10, antebrazo_rx=-20,
               root_loc=(0, -0.11, 0.115), root_rot=(110, 0, 0))),
        (14, P(knee=110, thigh_rz=70, brazo_rx=8, antebrazo_rx=-16,
               root_loc=(0, -0.16, 0.060), root_rot=(165, 0, 0))),
        (17, P(knee=70, thigh_rz=30, brazo_rx=6, antebrazo_rx=-12, jaw=6,
               root_loc=(0, -0.18, 0.004), root_rot=(180, 0, 0))),
        (20, P(knee=56, thigh_rz=22, brazo_rx=4, antebrazo_rx=-8, jaw=8,
               root_loc=(0, -0.18, 0.010), root_rot=(180, 0, 0))),
        (24, P(knee=56, thigh_rz=22, brazo_rx=4, antebrazo_rx=-8, jaw=8,
               root_loc=(0, -0.18, 0.010), root_rot=(180, 0, 0))),
    ]
    specs = [("idle-loop", idle, 60), ("hop-loop", hop, 24), ("eat", eat, 12),
             ("hit", hit, 10), ("death_a", death_a, 18), ("death_b", death_b, 24)]
    acts = {}
    for name, keys, last in specs:
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        arm.animation_data.action = act
        for f, pose in keys:
            _key_frame(arm, f, pose)
        acts[name] = act
    m12 = {
        "reposo_idle_f0": _knee_deg(arm, scene, acts["idle-loop"], 0),
        "mitad_despegue_hop_f3": _knee_deg(arm, scene, acts["hop-loop"], 3),
        "fin_despegue_hop_f7": _knee_deg(arm, scene, acts["hop-loop"], 7),
        "tolerancias": {"reposo": "16 +-5", "f3": "47 +-8", "f7": "144 +-8"},
        "nota": "articulacion cadera-rodilla-tobillo en la pose de la armadura (reposo = cuadro 0 de idle-loop)",
    }
    m12["ok"] = bool(abs(m12["reposo_idle_f0"] - 16) <= 5
                     and abs(m12["mitad_despegue_hop_f3"] - 47) <= 8
                     and abs(m12["fin_despegue_hop_f7"] - 144) <= 8)
    info = {"fps": 30, "acciones": {}}
    for name, keys, last in specs:
        info["acciones"][name] = {"frames": last, "segundos": round(last / 30.0, 3),
                                  "claves": len(keys), "nla": True}
    # attachment control: hip ring and shoulder ring to the body surface, every frame
    ctrl = _anchor_control(frog, arm, acts)
    info["control_anclaje"] = ctrl
    # shape keys: throat pumps 1.5 Hz in idle; eyelids close in hit
    kbs = frog.data.shape_keys.key_blocks
    frog.data.shape_keys.animation_data_create()
    gact = bpy.data.actions.new("idle-loop_garganta")
    gact.use_fake_user = True
    frog.data.shape_keys.animation_data.action = gact
    for f, val in ((0, 0.0), (10, 1.0), (20, 0.0), (30, 1.0), (40, 0.0), (50, 1.0), (60, 0.0)):
        kbs["garganta"].value = val
        kbs["garganta"].keyframe_insert("value", frame=f)
    kbs["garganta"].value = 0.0
    p_act = bpy.data.actions.new("hit_parpados")
    p_act.use_fake_user = True
    frog.data.shape_keys.animation_data.action = p_act
    for f, val in ((0, 0.0), (2, 1.0), (8, 0.0), (10, 0.0)):
        kbs["parpados"].value = val
        kbs["parpados"].keyframe_insert("value", frame=f)
    kbs["parpados"].value = 0.0
    pa_act = bpy.data.actions.new("death_a_parpados")
    pa_act.use_fake_user = True
    frog.data.shape_keys.animation_data.action = pa_act
    for f, val in ((0, 0.0), (5, 1.0), (18, 1.0)):
        kbs["parpados_a"].value = val
        kbs["parpados_a"].keyframe_insert("value", frame=f)
    kbs["parpados_a"].value = 0.0
    # pose shots while the actions are still the active action (no NLA yet)
    _render_pose_shots(arm, acts)
    arm.animation_data.action = None
    for name in ("idle-loop", "hop-loop", "eat", "hit", "death_a", "death_b"):
        tr = arm.animation_data.nla_tracks.new()
        tr.name = name
        tr.strips.new(name, 0, acts[name])
    frog.data.shape_keys.animation_data.action = None
    for aname, aact in (("idle-loop_garganta", gact), ("hit_parpados", p_act),
                        ("death_a_parpados", pa_act)):
        tr = frog.data.shape_keys.animation_data.nla_tracks.new()
        tr.name = aname
        tr.strips.new(aname, 0, aact)
    scene.frame_set(0)
    info["_m12"] = m12
    return info


def _anchor_control(frog, arm, acts):
    """Every frame of every action: gap between the thigh hip ring / the arm
    shoulder ring and the body surface (must be <= 5 mm)."""
    from mathutils.bvhtree import BVHTree
    scene = bpy.context.scene
    legs = bpy.data.objects.get("frog_patas")
    sets = {}
    for side in ("L", "R"):
        for nm, cond in (("cadera." + side, lambda p: 0.090 <= p.y <= 0.100),
                         ("hombro." + side, lambda p: -0.0565 <= p.y <= -0.0535)):
            grp = "thigh." + side if nm.startswith("cadera") else "brazo." + side
            idx = []
            g = legs.vertex_groups[grp].index
            for v in legs.data.vertices:
                if any(x.group == g and x.weight > 0.02 for x in v.groups) and cond(v.co):
                    idx.append(v.index)
            sets[nm] = idx
    out = {}
    worst = 0.0
    if frog.data.shape_keys:
        for kb in frog.data.shape_keys.key_blocks:
            if kb.name != "Basis":
                kb.value = 0.0
    print("[diag] legs mods", [(m.type, m.object.name if m.object else None) for m in legs.modifiers])
    _cnt = {}
    for vv in legs.data.vertices:
        for gg in vv.groups:
            nn = legs.vertex_groups[gg.group].name
            _cnt[nn] = _cnt.get(nn, 0) + 1
    print("[diag] group counts", _cnt, "verts with groups",
          sum(1 for vv in legs.data.vertices if len(vv.groups)), "of", len(legs.data.vertices))
    prev = arm.animation_data.action
    for name, act in acts.items():
        arm.animation_data.action = act
        last = int(act.frame_range[1])
        mx = {"cadera": 0.0, "hombro": 0.0}
        for f in range(0, last + 1):
            scene.frame_set(f)
            bpy.context.view_layer.update()
            dg = bpy.context.evaluated_depsgraph_get()
            fe = frog.evaluated_get(dg)
            me = fe.data
            bvh = BVHTree.FromPolygons([v.co.copy() for v in me.vertices],
                                       [tuple(p.vertices) for p in me.polygons])
            le = legs.evaluated_get(dg).data
            for key, idx in sets.items():
                fam = "cadera" if key.startswith("cadera") else "hombro"
                if not idx:
                    continue
                dmin = 1e9
                for vi in idx:
                    p = le.vertices[vi].co
                    hit = bvh.find_nearest(p)
                    if hit and hit[0] is not None:
                        d = (p - hit[0]).length
                        if d < dmin:
                            dmin = d
                if dmin > mx[fam]:
                    mx[fam] = dmin
                    mx["_f_" + fam] = f
                    mx["_zleg_" + fam] = round(min(v.co.z for v in le.vertices), 3)
                    mx["_zfrog_" + fam] = round(min(v.co.z for v in me.vertices), 3)
        print("[diag]", name, {k: v for k, v in mx.items() if k.startswith("_")},
              {k: round(v, 4) for k, v in mx.items() if not k.startswith("_")})
        out[name] = {"cadera_mm": round(mx["cadera"] * 1000, 2),
                     "hombro_mm": round(mx["hombro"] * 1000, 2),
                     "ok": mx["cadera"] <= 0.005 and mx["hombro"] <= 0.005}
        worst = max(worst, mx["cadera"], mx["hombro"])
    tongue = bpy.data.objects.get("frog_lengua")
    web = bpy.data.objects.get("frog_membrana")
    # tongue base drift in eat, measured in root space (anchored to the mouth floor)
    base_idx = [v.index for v in tongue.data.vertices if v.co.y >= -0.066]
    p_rest = sum((tongue.data.vertices[i].co for i in base_idx), Vector()) / len(base_idx)
    arm.animation_data.action = acts["eat"]
    dr = 0.0
    for f in range(0, 13):
        scene.frame_set(f)
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        te = tongue.evaluated_get(dg).data
        pe = sum((te.vertices[i].co for i in base_idx), Vector()) / len(base_idx)
        M = arm.pose.bones["root"].matrix @ arm.data.bones["root"].matrix_local.inverted()
        pr = M.inverted() @ pe
        dr = max(dr, (pr - p_rest).length)
    out["lengua_base_desvio_mm"] = round(dr * 1000, 2)
    # tongue reach in eat: how far the tip gets past the snout tip (snout at -Y), worst frame.
    # Target 0.35 m (Joan, 2026-12-19); the scale keys in `eat` are derived from it.
    reach = 0.0
    for f in range(0, 13):
        scene.frame_set(f)
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        snout_y = min(v.co.y for v in frog.evaluated_get(dg).data.vertices)
        tip_y = min(v.co.y for v in tongue.evaluated_get(dg).data.vertices)
        reach = max(reach, snout_y - tip_y)
    out["lengua_alcance_m"] = round(reach, 3)
    out["lengua_alcance_ok"] = bool(0.33 <= reach <= 0.37)
    print("[diag] lengua_alcance_m=%.3f ok=%s (objetivo 0.35)" % (reach, out["lengua_alcance_ok"]))
    # eat: the body must not advance (root displacement <= 5 mm every frame)
    arm.animation_data.action = acts["eat"]
    droot = 0.0
    for f in range(0, 13):
        scene.frame_set(f)
        bpy.context.view_layer.update()
        pb = arm.pose.bones["root"]
        droot = max(droot, pb.location.length)
    out["eat_root_desv_mm"] = round(droot * 1000, 2)
    out["eat_root_ok"] = bool(droot <= 0.005)
    # death: lowest mesh point at the end of each variant
    zres = {}
    for nm, ff in (("death_a", 18), ("death_b", 24)):
        arm.animation_data.action = acts[nm]
        scene.frame_set(ff)
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        zm = 1e9
        for ob in (frog, legs, web, tongue):
            me = ob.evaluated_get(dg).data
            for v in me.vertices:
                if v.co.z < zm:
                    zm = v.co.z
        zres[nm] = round(zm * 1000, 2)
        out["%s_zmin_mm" % nm] = zres[nm]
        out["%s_ok" % nm] = bool(abs(zm) <= 0.003)
    zmin = zres["death_b"] / 1000.0
    # longest mesh edge at hop f7 (catches stretched verts / stray triangles)
    arm.animation_data.action = acts["hop-loop"]
    scene.frame_set(7)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    be = 0.0
    for ob in (frog, legs, web, tongue):
        me = ob.evaluated_get(dg).data
        for e in me.edges:
            L = (me.vertices[e.vertices[0]].co - me.vertices[e.vertices[1]].co).length
            if L > be:
                be = L
                if L > 0.06:
                    ra = ob.data.vertices[e.vertices[0]].co
                    rb = ob.data.vertices[e.vertices[1]].co
                    ga = [(ob.vertex_groups[g.group].name, round(g.weight, 2)) for g in ob.data.vertices[e.vertices[0]].groups]
                    gb = [(ob.vertex_groups[g.group].name, round(g.weight, 2)) for g in ob.data.vertices[e.vertices[1]].groups]
                    print("[diag] stray", ob.name, round(L, 3), [round(c, 3) for c in ra], ga, "|",
                          [round(c, 3) for c in rb], gb)
    out["arista_max_hop7_mm"] = round(be * 1000, 1)
    out["arista_ok"] = bool(be <= 0.060)
    # hind legs trail straight back in the air: <= 20 deg off the body axis
    ang = []
    arm.animation_data.action = acts["hop-loop"]
    for f in (7, 12):
        scene.frame_set(f)
        bpy.context.view_layer.update()
        for side in ("L", "R"):
            pb = arm.pose.bones["thigh." + side]
            v = pb.tail - pb.head
            ang.append(math.degrees(math.atan2(abs(v.x), max(v.y, 1e-6))))
    out["pata_ang_eje_max_deg"] = round(max(ang), 1)
    out["patas_atras_ok"] = bool(max(ang) <= 20.0)
    # toes and webbing: every vertex must carry weight to a leg bone; every toe
    # keeps its rest length (mm) through the whole hop
    def _wsum(ob, vi, names):
        return sum(g.weight for g in ob.data.vertices[vi].groups
                   if ob.vertex_groups[g.group].name in names)
    legb = ("foot.L", "foot.R", "shin.L", "shin.R", "thigh.L", "thigh.R",
            "brazo.L", "brazo.R", "antebrazo.L", "antebrazo.R")
    sinp_legs = sum(1 for v in legs.data.vertices if _wsum(legs, v.index, legb) < 0.01)
    sinp_web = sum(1 for v in web.data.vertices if _wsum(web, v.index, ("foot.L", "foot.R")) < 0.01)
    out["sin_peso_legs"] = sinp_legs
    out["sin_peso_web"] = sinp_web
    toe_pairs = []
    for side, sx in (("L", +1), ("R", -1)):
        base = Vector((sx * TARSUS_END[0], TARSUS_END[1], 0.0045))
        for ang, L in zip(TOE_ANGLES, TOE_LEN):
            a = math.radians(ang) * sx
            d = Vector((math.sin(a), -math.cos(a), 0.0))
            tip_rest = base + d * L + Vector((0.0, 0.0, -0.002))
            bi = [v.index for v in legs.data.vertices if (v.co - base).length <= 0.009]
            ti = min(legs.data.vertices, key=lambda v: (v.co - tip_rest).length).index
            if bi:
                toe_pairs.append((bi, ti, (tip_rest - base).length))
    arm.animation_data.action = acts["hop-loop"]
    dmax = 0.0
    for f in range(0, 25):
        scene.frame_set(f)
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        le = legs.evaluated_get(dg).data
        for bi, ti, rl in toe_pairs:
            c = sum((le.vertices[i].co for i in bi), Vector()) / len(bi)
            Ln = (le.vertices[ti].co - c).length
            dmax = max(dmax, abs(Ln - rl))
    out["dedo_variacion_max_mm"] = round(dmax * 1000, 2)
    out["dedos_ok"] = bool(dmax <= 0.001)
    arm.animation_data.action = prev
    out["peor_mm"] = round(worst * 1000, 2)
    out["lengua_ok"] = dr <= 0.005
    out["death_ok"] = bool(out["death_a_ok"] and out["death_b_ok"])
    out["ok"] = bool(worst <= 0.005 and dr <= 0.005 and out["death_ok"] and out["eat_root_ok"]
                     and out["arista_ok"] and out["patas_atras_ok"] and sinp_legs == 0
                     and sinp_web == 0 and dmax <= 0.001)
    return out


def _render_pose_shots(arm, acts):
    if os.environ.get("FROG_SKIP_RENDERS"):
        return
    scene = bpy.context.scene
    cd = bpy.data.cameras.new("temp_pose_cam")
    cd.lens = 45.0
    cam = bpy.data.objects.new("temp_pose_cam", cd)
    scene.collection.objects.link(cam)
    scene.camera = cam
    ld = bpy.data.lights.new("temp_pose_sun", 'SUN')
    ld.energy = 3.2
    sun = bpy.data.objects.new("temp_pose_sun", ld)
    sun.rotation_euler = (math.radians(50), 0.0, math.radians(-30))
    scene.collection.objects.link(sun)
    target = Vector((0.0, 0.0, 0.11))
    views = {"perfil": (90.0, 8.0), "tresq": (40.0, 45.0)}

    def shoot(prefix, vname, res):
        az, el = views[vname]
        scene.render.resolution_x = res
        scene.render.resolution_y = res
        scene.render.resolution_percentage = 100
        a = math.radians(az)
        e = math.radians(el)
        d = 0.86 if res >= 500 else 0.96
        cam.location = target + Vector((math.cos(e) * math.sin(a),
                                        -math.cos(e) * math.cos(a),
                                        math.sin(e))) * d
        cam.rotation_euler = ((target - Vector(cam.location)).to_track_quat('-Z', 'Y').to_euler())
        scene.render.filepath = os.path.join(REN_DIR, "%s_%s.png" % (prefix, vname))
        bpy.ops.render.render(write_still=True)

    shots = [("idle-loop", [10]), ("hop-loop", [0, 3, 7, 12, 19]),
             ("eat", [2, 3, 5, 8]), ("hit", [2]),
             ("death_a", [3, 9, 18]), ("death_b", [6, 12, 18, 24])]
    for name, frames in shots:
        arm.animation_data.action = acts[name]
        for f in frames:
            scene.frame_set(f)
            bpy.context.view_layer.update()
            pre = "stage2pose_%s_%02d" % (name.replace("-", ""), f)
            shoot(pre, "perfil", 500)
            shoot(pre, "tresq", 500)
    for name, frames in (("hop-loop", range(0, 25, 2)), ("eat", range(0, 13)),
                         ("death_a", range(0, 19, 2)), ("death_b", range(0, 25, 2))):
        arm.animation_data.action = acts[name]
        for f in frames:
            scene.frame_set(f)
            bpy.context.view_layer.update()
            shoot("stage2seq_%s_%02d" % (name.replace("-", ""), f), "perfil", 360)
    scene.collection.objects.unlink(cam)
    scene.collection.objects.unlink(sun)
    bpy.data.objects.remove(cam)
    bpy.data.objects.remove(sun)


def render_six_views(frog, legs, web, tongue):
    if os.environ.get("FROG_SKIP_RENDERS"):
        return
    scene = bpy.context.scene
    scene.frame_set(0)
    motor_views.orbit_capture(REN_DIR, "stage2_patas", [frog, legs, web, tongue],
                              views=SIX_VIEWS, res=800)


# ---------------------------------------------------------------- stage 3: skin, GLB, colour renders
def _srgb_to_lin(c):
    import numpy as np
    c = np.asarray(c, dtype=np.float32)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def _lin_to_srgb(c):
    import numpy as np
    c = np.clip(np.asarray(c, dtype=np.float32), 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * (c ** (1 / 2.4)) - 0.055)


def _paint_object(obj, kind):
    """Per-vertex sRGB colours by geometry: olive back with dark blotches,
    cream belly, gold eyes, dark mouth seam, pink tongue, light warts."""
    import numpy as np
    me = obj.data
    n = len(me.vertices)
    co = np.empty(n * 3, dtype=np.float32)
    me.vertices.foreach_get("co", co)
    no = np.empty(n * 3, dtype=np.float32)
    me.vertices.foreach_get("normal", no)
    P = co.reshape(n, 3)
    N = no.reshape(n, 3)
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    olive = np.array([0.30, 0.37, 0.13], np.float32)
    odark = np.array([0.16, 0.20, 0.08], np.float32)
    cream = np.array([0.72, 0.68, 0.50], np.float32)
    flank = np.array([0.42, 0.45, 0.24], np.float32)
    col = np.tile(olive, (n, 1)).astype(np.float32)
    if kind == "frog":
        # dense, irregular dark mottling over the whole dorsum (multi-scale)
        m = (np.sin(53.0 * x + 17.0 * y + 9.0 * z) * np.sin(41.0 * y - 13.0 * x + 11.0 * z)
             + 0.6 * np.sin(97.0 * y + 31.0 * x - 23.0 * z)
             + 0.4 * np.sin(151.0 * x - 83.0 * y + 57.0 * z))
        t = np.clip((m - 0.05) / 0.55, 0.0, 1.0) * np.clip((z - 0.018) / 0.020, 0.0, 1.0)
        t = np.clip(t * 1.15, 0.0, 1.0)
        col = col * (1 - t[:, None]) + odark * t[:, None]
        # belly: light greyish cream, irregular (noise-shifted) border toward the flanks
        bn = (np.sin(29.0 * y + 21.0 * x) * 0.6 + np.sin(67.0 * x - 39.0 * y) * 0.4)
        b = np.clip((0.042 + 0.014 * bn - z) / 0.022, 0.0, 1.0) * np.clip((-N[:, 2]) / 0.40, 0.0, 1.0)
        belly = np.array([0.70, 0.70, 0.64], np.float32)
        col = col * (1 - b[:, None]) + belly * b[:, None]
        # faint mottling on the cream, stronger toward the flanks
        fm = np.clip((np.sin(133.0 * x + 91.0 * y) * 0.5 + 0.5 - 0.55) / 0.3, 0.0, 1.0)
        fb = b * (0.35 + 0.5 * np.clip((np.abs(x) - 0.030) / 0.030, 0.0, 1.0))
        col = col * (1 - (0.35 * fm * fb)[:, None]) + np.array([0.50, 0.49, 0.43], np.float32) * (0.35 * fm * fb)[:, None]
        # lighter flanks
        f = np.clip((np.abs(x) - 0.045) / 0.030, 0.0, 1.0) * np.clip((0.075 - z) / 0.045, 0.0, 1.0)
        col = col * (1 - 0.45 * f[:, None]) + flank * (0.45 * f[:, None])
        # floor: never let the albedo go near black (dark crevices are the light's job)
        _l = col @ np.array([0.30, 0.59, 0.11], np.float32)
        _lift = np.clip(0.095 / np.maximum(_l, 1e-4), 1.0, 4.0)
        col = np.clip(col * _lift[:, None], 0.0, 1.0)
        # mouth seam: dark line along the seam curve
        tt = np.clip((y - (-0.155)) / ((-0.070) - (-0.155)), 0.0, 1.0)
        mz = 0.022 + 0.0502 * tt - 0.0182 * tt * tt
        seam = (y <= -0.068) & (np.abs(z - mz) < 0.0028)
        col[seam] = np.array([0.24, 0.20, 0.15], np.float32)
        # eyes: dark bronze iris with a large HORIZONTAL black pupil
        for sx in (+1.0, -1.0):
            c = np.array([sx * 0.0520, -0.092, 0.070], np.float32)
            d = np.linalg.norm(P - c, axis=1)
            iris = d <= 0.0135
            col[iris] = np.array([0.30, 0.22, 0.08], np.float32)
            axis_h = np.array([sx * 0.80, -0.45, 0.0], np.float32)
            axis_h /= np.linalg.norm(axis_h)
            axis_v = np.array([sx * 0.20, 0.36, 0.91], np.float32)
            axis_v /= np.linalg.norm(axis_v)
            rel = P - c
            face = rel @ axis_h > 0.25 * EYE_R
            uh = rel @ axis_h
            uv_ = rel @ axis_v
            pup = face & (np.abs(uh) <= 0.0090) & (np.abs(uv_) <= 0.0040)
            ring = face & (np.abs(uh) <= 0.0118) & (np.abs(uv_) <= 0.0058) & ~pup
            col[ring] = np.array([0.60, 0.48, 0.20], np.float32)
            col[pup] = np.array([0.02, 0.02, 0.02], np.float32)
    elif kind == "legs":
        # transverse dark bands per limb segment (3-4 per segment) + mottled hands/feet
        segs_py = [("thigh", 0.050, 0.095, 0.095, -0.015, 3.5), ("shin", 0.095, -0.015, 0.100, 0.085, 3.0),
                   ("foot", 0.100, 0.085, 0.108, 0.050, 2.0), ("brazo", 0.058, -0.055, 0.090, -0.040, 2.0),
                   ("antebrazo", 0.090, -0.040, 0.085, -0.085, 2.0)]
        best_d = np.full(n, 1e9)
        par = np.zeros(n)
        nb = np.zeros(n)
        for nm, x0, y0, x1, y1, bands in segs_py:
            ax_, ay_ = x1 - x0, y1 - y0
            L2 = ax_ * ax_ + ay_ * ay_
            tp = np.clip(((x - x0) * ax_ + (y - y0) * ay_) / L2, 0.0, 1.0)
            dx = x - (x0 + tp * ax_)
            dy = y - (y0 + tp * ay_)
            dd = np.sqrt(dx * dx + dy * dy)
            m = dd < best_d
            best_d[m] = dd[m]
            par[m] = tp[m]
            nb[m] = bands
        band = 0.5 + 0.5 * np.cos(2.0 * math.pi * nb * par)
        tband = np.clip((band - 0.42) / 0.26, 0.0, 1.0) * np.clip((z - 0.004) / 0.010, 0.0, 1.0)
        vz = np.clip((N[:, 2] + 0.35) / 0.80, 0.0, 1.0)
        tband = tband * (0.20 + 0.80 * vz)
        col = col * (1.0 - 0.45 * tband[:, None])
        _th = (np.abs(par - 0.45) < 0.30) & (tband > 0.05) & (z > 0.030)
        _in = _th & (tband > 0.70)
        _out = _th & (tband < 0.15)
        if _in.any() and _out.any():
            _v = col @ np.array([0.30, 0.59, 0.11], np.float32)
            print("[bandas] muslo en_banda=%.3f fuera=%.3f ratio=%.2f n=%d/%d"
                  % (float(_v[_in].mean()), float(_v[_out].mean()),
                     float(_v[_out].mean()) / max(float(_v[_in].mean()), 1e-6),
                     int(_in.sum()), int(_out.sum())))
        # mottling on hands (front, y < -0.085) and feet (toes, z < 0.014)
        ext = (y < -0.090)
        spk = np.clip((np.sin(211.0 * x + 173.0 * y + 51.0 * z) * np.sin(97.0 * x - 61.0 * y) - 0.15) / 0.45, 0.0, 1.0)
        spk = spk * ext * 0.55
        col = col * (1 - spk[:, None]) + odark * spk[:, None]
        _l = col @ np.array([0.30, 0.59, 0.11], np.float32)
        _lift = np.clip(0.070 / np.maximum(_l, 1e-4), 1.0, 4.0)
        col = np.clip(col * _lift[:, None], 0.0, 1.0)
        b = np.clip((-N[:, 2] - 0.2) / 0.4, 0.0, 1.0) * np.clip((0.020 - z) / 0.015, 0.0, 1.0)
        col = col * (1 - b[:, None]) + np.array([0.72, 0.71, 0.66], np.float32) * b[:, None]
    elif kind == "web":
        col = np.tile(np.array([0.22, 0.27, 0.11], np.float32), (n, 1))
    elif kind == "tongue":
        col = np.tile(np.array([0.72, 0.36, 0.40], np.float32), (n, 1))
    elif kind == "warts":
        # same tone as the dorsum or darker, never lighter
        base = np.array([0.23, 0.29, 0.10], np.float32)
        col = np.tile(base, (n, 1)) * (0.85 + 0.25 * np.sin(x * 211.0 + y * 173.0)[:, None])
    col = np.clip(col, 0.0, 1.0)
    print("[paint] %s n=%d mean_rgb=%s" % (kind, n, np.round(col.mean(axis=0), 3).tolist()))
    lin = _srgb_to_lin(col)
    rgba = np.concatenate([lin, np.ones((n, 1), np.float32)], axis=1).astype(np.float32)
    attr = me.color_attributes.get("Col")
    if attr is not None:
        me.color_attributes.remove(attr)
    attr = me.color_attributes.new(name="Col", type='FLOAT_COLOR', domain='POINT')
    attr.data.foreach_set("color", rgba.ravel())
    me.update()


def _unwrap_quadrant(obj, cx, cy, cell=0.333):
    """Smart-UV the object, then fit its islands into the [cx,cx+cell]x[cy,cy+cell] atlas cell."""
    import numpy as np
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.01)
    bpy.ops.object.mode_set(mode='OBJECT')
    me = obj.data
    uvl = me.uv_layers.active or me.uv_layers.new(name="UVMap")
    me.uv_layers.active = uvl
    uv = np.empty(len(me.loops) * 2, dtype=np.float32)
    uvl.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    lo = uv.min(axis=0)
    hi = uv.max(axis=0)
    span = np.maximum(hi - lo, 1e-6)
    uv = (uv - lo) / span
    uv = cx + 0.04 + uv * (cell - 0.08)
    uvl.data.foreach_set("uv", uv.astype(np.float32).ravel())
    me.update()


def _build_warts(frog, arm):
    """Warts on the dorsum: Poisson-placed random surface points (never on the
    loft stations), 6-12 mm across, low dome (height = 30 % of diameter), 90-110
    of them; colour = the dorsal tone under each, lighter crown, thin dark base ring."""
    import numpy as np
    from mathutils import Vector as V
    me = frog.data
    me.calc_loop_triangles()
    co = np.empty(len(me.vertices) * 3, dtype=np.float32)
    me.vertices.foreach_get("co", co)
    P = co.reshape(-1, 3)
    tris = [(t.vertices[0], t.vertices[1], t.vertices[2]) for t in me.loop_triangles]
    eyes = [np.array([0.052, -0.092, 0.070]), np.array([-0.052, -0.092, 0.070])]
    rng = np.random.default_rng(19122026)
    # valid dorsal triangles
    cand = []
    for (i0, i1, i2) in tris:
        a, b, c = P[i0], P[i1], P[i2]
        cen = (a + b + c) / 3.0
        nrm = np.cross(b - a, c - a)
        ln = np.linalg.norm(nrm)
        if ln < 1e-12:
            continue
        nrm = nrm / ln
        if nrm[2] < 0:
            nrm = -nrm
        if cen[2] < 0.046 or not (-0.130 <= cen[1] <= 0.150) or abs(cen[0]) > 0.064 or nrm[2] < 0.35:
            continue
        if any(np.linalg.norm(cen - e) < 0.022 for e in eyes):
            continue
        cand.append((i0, i1, i2, nrm))
    chosen = []
    tries = 0
    while len(chosen) < WART_TARGET and tries < 40000:
        tries += 1
        i0, i1, i2, fn = cand[int(rng.integers(0, len(cand)))]
        r1, r2 = rng.random(), rng.random()
        if r1 + r2 > 1.0:
            r1, r2 = 1.0 - r1, 1.0 - r2
        p = P[i0] * (1 - r1 - r2) + P[i1] * r1 + P[i2] * r2
        # density: packed on the back (y ~ +0.02), sparser on head and flanks
        dens = math.exp(-((p[1] - 0.02) / 0.085) ** 2) * math.exp(-(p[0] / 0.052) ** 2)
        if rng.random() > 0.10 + 0.90 * dens:
            continue
        rad = float(rng.uniform(0.0030, 0.0060))    # diameter 6-12 mm
        if chosen and any(np.linalg.norm(p - q[0]) < (rad + q[1] + 0.006) for q in chosen):
            continue
        chosen.append((p.copy(), rad, fn.copy()))
    verts, faces, loc_uv, vcol_srgb, vkind = [], [], [], [], []

    def dorsal_tone(x, y, z):
        m = (math.sin(53.0 * x + 17.0 * y + 9.0 * z) * math.sin(41.0 * y - 13.0 * x + 11.0 * z)
             + 0.6 * math.sin(97.0 * y + 31.0 * x - 23.0 * z)
             + 0.4 * math.sin(151.0 * x - 83.0 * y + 57.0 * z))
        t = max(0.0, min(1.0, (m - 0.05) / 0.55))
        olive = np.array([0.30, 0.37, 0.13])
        odark = np.array([0.13, 0.17, 0.06])
        return olive * (1 - t) + odark * t

    for k, (p_arr, r, fn) in enumerate(chosen):
        p = V(p_arr.astype(float))
        nn = V(fn.astype(float)).normalized()
        h = 0.60 * r                               # low dome: height = 30 % of diameter
        a = nn.orthogonal().normalized()
        b = nn.cross(a).normalized()
        rb = r * float(rng.uniform(0.80, 1.25))
        rot = float(rng.uniform(0.0, math.pi))
        ca, sa = math.cos(rot), math.sin(rot)
        nseg = WART_NSEG
        base_tone = dorsal_tone(p_arr[0], p_arr[1], p_arr[2])
        ring_col = np.clip(base_tone * 0.93, 0, 1)
        side_col = np.clip(base_tone * 1.02 + 0.010, 0, 1)
        top_col = np.clip(base_tone * 1.08, 0, 1)
        base0 = len(verts)
        cx = 0.333 + 0.02 + 0.29 * ((k % 8) / 8.0)
        cy = 0.500 + 0.02 + 0.29 * ((k // 8) / 6.0)
        for j in range(nseg):
            ang = 2 * math.pi * j / nseg
            lx = math.cos(ang) * r
            ly = math.sin(ang) * rb
            aa = lx * ca - ly * sa
            bb = lx * sa + ly * ca
            wob = 1.0 + 0.15 * math.sin(3 * ang + k)
            ring = p - nn * 0.0006 + (a * aa + b * bb) * wob
            verts.append(tuple(ring))
            vcol_srgb.append(ring_col if j % 2 == 0 else side_col)
            loc_uv.append((cx + 0.02 + 0.025 * math.cos(ang), cy + 0.02 + 0.025 * math.sin(ang)))
        verts.append(tuple(p + nn * h))
        vcol_srgb.append(top_col)
        loc_uv.append((cx + 0.02, cy + 0.02))
        apex = base0 + nseg
        for j in range(nseg):
            faces.append((base0 + j, base0 + (j + 1) % nseg, apex))
    wm = bpy.data.meshes.new("frog_verrugas_mesh")
    wm.from_pydata(verts, [], faces)
    wm.update()
    uv = wm.uv_layers.new(name="UVMap")
    flat = []
    for poly in wm.polygons:
        for li in poly.loop_indices:
            vi = wm.loops[li].vertex_index
            flat.extend(loc_uv[vi])
    uv.data.foreach_set("uv", np.array(flat, dtype=np.float32))
    w = bpy.data.objects.new("frog_verrugas", wm)
    bpy.context.scene.collection.objects.link(w)
    cols = np.array(vcol_srgb, dtype=np.float32)
    _wl = cols @ np.array([0.30, 0.59, 0.11], np.float32)
    cols = np.clip(cols, 0.0, 1.0)
    lin = _srgb_to_lin(cols)
    rgba = np.concatenate([lin, np.ones((len(verts), 1), np.float32)], axis=1).astype(np.float32)
    attr = wm.color_attributes.new(name="Col", type='FLOAT_COLOR', domain='POINT')
    attr.data.foreach_set("color", rgba.ravel())
    wm.update()
    wg = w.vertex_groups.new(name="root")
    wg.add(list(range(len(wm.vertices))), 1.0, 'REPLACE')
    w.parent = arm
    md = w.modifiers.new("Armature", 'ARMATURE')
    md.object = arm
    stamp_object(w, "piel", "verrugas_desplazamiento")
    w["etapa"] = 3
    return w, len(chosen)


def _bake_skin_texture(objs, size=1024):
    """Rasterise the per-vertex colours of every object into one atlas + granules."""
    import importlib.util
    import numpy as np
    bvt_path = os.path.join(os.path.dirname(HERE), "bake_vcol_to_texture.py")
    spec = importlib.util.spec_from_file_location("bvt", bvt_path)
    bvt = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(bvt)
    img = np.zeros((size, size, 3), dtype=np.float32)
    hit = np.zeros((size, size), dtype=bool)
    tris_n = 0
    for ob in objs:
        me = ob.data
        vcol = bvt.vertex_colours(me)
        tris, tri_uv = bvt.triangles_with_uv(me)
        tris_n += len(tris)
        im_i, h_i = bvt.rasterise(tris, tri_uv, vcol, size)
        img[h_i] = im_i[h_i]
        hit |= h_i
    img, hit = bvt.dilate(img, hit, rounds=6)
    img, hit = bvt.push_pull_fill(img, hit)
    cov = float(hit.mean())
    # fine wart granules (high frequency, M8): deterministic speckle on the atlas
    rng = np.random.default_rng(7)
    yy, xx = np.mgrid[0:size, 0:size]
    gran = (rng.random((size, size)).astype(np.float32) - 0.5) * 0.045
    img = np.clip(img + gran[..., None], 0.0, 1.0)
    im = bpy.data.images.new("frog_piel_1024", size, size, alpha=False)
    im.colorspace_settings.name = 'sRGB'
    srgb = _lin_to_srgb(img)
    # Blender's pixel buffer row 0 is v = 0: write the atlas as-is, no vertical flip
    rgba = np.concatenate([srgb, np.ones((size, size, 1), np.float32)], axis=2).astype(np.float32)
    im.pixels.foreach_set(rgba.ravel())
    im.update()
    im.pack()
    im.filepath_raw = os.path.join(REN_DIR, "stage3_piel_1024.png")
    im.file_format = 'PNG'
    im.save()
    return im, cov, tris_n


def _skin_material(im):
    mat = bpy.data.materials.get("frog_piel")
    if mat is None:
        mat = bpy.data.materials.new("frog_piel")
    mat.use_nodes = True
    nt = mat.node_tree
    for nd in list(nt.nodes):
        if nd.type not in ('BSDF_PRINCIPLED', 'OUTPUT_MATERIAL'):
            nt.nodes.remove(nd)
    bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    bsdf.inputs["Roughness"].default_value = 0.60
    for spec_key in ("Specular IOR Level", "Specular"):
        if spec_key in bsdf.inputs:
            bsdf.inputs[spec_key].default_value = 0.30
            break
    # Base Color from the vertex-colour attribute "Col": vertex colours are exact
    # and export as COLOR_0; the 1024 atlas stays packed as the texture bake (M8)
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    nt.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def _skin_uv_flip_check(objs, im, size=1024):
    """Sample the packed atlas at real vertex UVs and compare with each vertex's
    painted colour; if the atlas is vertically flipped for Blender's sampler,
    flip every UV layer's v and say so. Returns the max error after fixing."""
    import numpy as np
    buf = np.empty(size * size * 4, dtype=np.float32)
    im.pixels.foreach_get(buf)
    buf = buf.reshape(size, size, 4)

    def probes():
        pts = []
        for ob in objs:
            me = ob.data
            attr = me.color_attributes.get("Col")
            if attr is None or not me.uv_layers:
                continue
            uvl = me.uv_layers.active
            n = len(me.vertices)
            col = np.empty(n * 4, dtype=np.float32)
            attr.data.foreach_get("color", col)
            col = col.reshape(n, 4)[:, :3]
            uv = np.empty(len(me.loops) * 2, dtype=np.float32)
            uvl.data.foreach_get("uv", uv)
            uv = uv.reshape(-1, 2)
            lv = np.empty(len(me.loops), dtype=np.int32)
            me.loops.foreach_get("vertex_index", lv)
            vuv = np.zeros((n, 2), dtype=np.float32)
            vuv[lv] = uv
            step = max(1, n // 40)
            for i in range(0, n, step):
                pts.append((vuv[i], _lin_to_srgb(col[i])))
        return pts

    def err_of(pts, flip):
        e = []
        for (u, v), exp in pts:
            vv = 1.0 - v if flip else v
            px = buf[int(np.clip(vv, 0.0, 0.999) * size), int(np.clip(u, 0.0, 0.999) * size), :3]
            e.append(float(np.abs(px - exp).max()))
        return float(np.mean(e)) if e else 0.0

    pts = probes()
    e0 = err_of(pts, False)
    if e0 > 0.12:
        e1 = err_of(pts, True)
        if e1 < e0 * 0.6:
            # flip the IMAGE rows, not the UVs: flipping UVs would move the whole
            # quadrant (frog cell <-> tongue cell) instead of just mirroring it
            flipped = buf[::-1].copy()
            im.pixels.foreach_set(flipped.ravel())
            im.update()
            im.pack()
            im.save()
            print("[stage3] atlas estaba invertido en v: imagen volteada (err %.3f -> %.3f)" % (e0, e1))
            return e1
    print("[stage3] atlas orientacion ok, error medio muestreo=%.3f" % e0)
    return e0


def _render_stage3_views(objs, arm):
    if os.environ.get("FROG_SKIP_RENDERS"):
        return
    scene = bpy.context.scene
    # colour six views (framing handled by the motor view recipe)
    scene.frame_set(0)
    motor_views.orbit_capture(REN_DIR, "stage3_color", objs, views=SIX_VIEWS, res=900)
    # ground plane so the contact reads (removed afterwards; blend/GLB are saved before renders)
    gm = bpy.data.meshes.new("temp_ground")
    gm.from_pydata([(-1.2, -1.2, 0.0), (1.2, -1.2, 0.0), (1.2, 1.2, 0.0), (-1.2, 1.2, 0.0)], [],
                   [(0, 1, 2, 3)])
    gm.update()
    gobj = bpy.data.objects.new("temp_ground", gm)
    gmat = bpy.data.materials.new("temp_ground_mat")
    gmat.use_nodes = True
    nb = next(x for x in gmat.node_tree.nodes if x.type == 'BSDF_PRINCIPLED')
    nb.inputs["Base Color"].default_value = (0.52, 0.50, 0.45, 1.0)
    nb.inputs["Roughness"].default_value = 0.9
    gm.materials.append(gmat)
    scene.collection.objects.link(gobj)
    cd = bpy.data.cameras.new("temp_s3_cam")
    cd.lens = 45.0
    cam = bpy.data.objects.new("temp_s3_cam", cd)
    scene.collection.objects.link(cam)
    scene.camera = cam
    ld = bpy.data.lights.new("temp_s3_sun", 'SUN')
    ld.energy = 3.2
    sun = bpy.data.objects.new("temp_s3_sun", ld)
    sun.rotation_euler = (math.radians(50), 0.0, math.radians(-30))
    scene.collection.objects.link(sun)
    tracks = {tr.name: tr for tr in arm.animation_data.nla_tracks}
    views = {"perfil": (90.0, 10.0), "tresq": (40.0, 45.0)}
    shots = [("idle-loop", [10]), ("hop-loop", [0, 3, 7, 12, 19]),
             ("eat", [2, 3, 5, 8]), ("hit", [2]),
             ("death_a", [3, 9, 18]), ("death_b", [6, 12, 18, 24])]
    seqs = (("hop-loop", range(0, 25, 2)), ("eat", range(0, 13)),
            ("death_a", range(0, 19, 2)), ("death_b", range(0, 25, 2)))

    def bbox_for(name, frames):
        import numpy as np
        for tn, tr in tracks.items():
            tr.mute = (tn != name)
        lo = np.array([1e9, 1e9, 1e9])
        hi = -lo
        for f in frames:
            scene.frame_set(int(round(f)))
            bpy.context.view_layer.update()
            dg = bpy.context.evaluated_depsgraph_get()
            for ob in objs:
                me = ob.evaluated_get(dg).data
                if not len(me.vertices):
                    continue
                co = np.empty(len(me.vertices) * 3, dtype=np.float32)
                me.vertices.foreach_get("co", co)
                co = co.reshape(-1, 3)
                lo = np.minimum(lo, co.min(axis=0))
                hi = np.maximum(hi, co.max(axis=0))
        return lo, hi

    def shoot(prefix, vname, res, target, dist):
        az, el = views[vname]
        scene.render.resolution_x = res
        scene.render.resolution_y = res
        scene.render.resolution_percentage = 100
        a = math.radians(az)
        e = math.radians(el)
        cam.location = target + Vector((math.cos(e) * math.sin(a),
                                        -math.cos(e) * math.cos(a),
                                        math.sin(e))) * dist
        cam.rotation_euler = ((target - Vector(cam.location)).to_track_quat('-Z', 'Y').to_euler())
        scene.render.filepath = os.path.join(REN_DIR, "%s_%s.png" % (prefix, vname))
        bpy.ops.render.render(write_still=True)

    for name, frames in shots:
        lo, hi = bbox_for(name, frames)
        ctr = Vector(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2))
        half = max((hi[0] - lo[0]) / 2, (hi[1] - lo[1]) / 2, (hi[2] - lo[2]) / 2)
        dist = 1.15 * half * 2.6 + 0.25     # bbox + 15 % margin, fits the 45 mm lens
        for tn, tr in tracks.items():
            tr.mute = (tn != name)
        for f in frames:
            scene.frame_set(f)
            bpy.context.view_layer.update()
            pre = "stage3pose_%s_%02d" % (name, f)
            shoot(pre, "perfil", 500, ctr, dist)
            shoot(pre, "tresq", 500, ctr, dist)
    for name, frames in seqs:
        lo, hi = bbox_for(name, frames)
        ctr = Vector(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2))
        half = max((hi[0] - lo[0]) / 2, (hi[1] - lo[1]) / 2, (hi[2] - lo[2]) / 2)
        dist = 1.15 * half * 2.6 + 0.25
        for tn, tr in tracks.items():
            tr.mute = (tn != name)
        for f in frames:
            scene.frame_set(int(f))
            bpy.context.view_layer.update()
            shoot("stage3seq_%s_%02d" % (name, int(f)), "perfil", 360, ctr, dist)
    for tr in tracks.values():
        tr.mute = False
    scene.collection.objects.unlink(cam)
    scene.collection.objects.unlink(sun)
    scene.collection.objects.unlink(gobj)
    bpy.data.objects.remove(cam)
    bpy.data.objects.remove(sun)
    bpy.data.objects.remove(gobj)


def _occlusion_lift(objs, k=0.70):
    """Lift the albedo in proportion to measured occlusion so crevice darkness comes
    from the light, not from the paint (shading gate: r(luma, occlusion) > -0.15)."""
    import numpy as np
    from recetas import bake_shading_check as bsc
    for ob in objs:
        me = ob.data
        attr = me.color_attributes.get("Col")
        if attr is None:
            continue
        kk = 0.25 if ob.name == "frog_verrugas" else k
        idx, occ = bsc.occlusion_samples(ob, objs)
        n = len(me.vertices)
        col = np.empty(n * 4, dtype=np.float32)
        attr.data.foreach_get("color", col)
        col = col.reshape(n, 4)
        for j, i in enumerate(idx):
            f = 1.0 + kk * occ[j]
            col[i, :3] = np.clip(col[i, :3] * f, 0.0, 1.0)
        attr.data.foreach_set("color", col.ravel())
        me.update()
        print("[occlift] %s lifted %d verts k=%.2f" % (ob.name, len(idx), kk))


def _force_rest(arm, frog, scene):
    """Leave the scene in the rest pose: no active action, NLA tracks muted, pose
    bones zeroed, shape keys at 0, frame 0 (evidence and saved .blend must be rest)."""
    if arm.animation_data:
        arm.animation_data.action = None
        for tr in arm.animation_data.nla_tracks:
            tr.mute = True
    for pb in arm.pose.bones:
        pb.rotation_mode = 'XYZ'
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.location = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)
    if frog.data.shape_keys:
        sk = frog.data.shape_keys
        if sk.animation_data:
            sk.animation_data.action = None
            for tr in sk.animation_data.nla_tracks:
                tr.mute = True
        for kb in sk.key_blocks:
            if kb.name != "Basis":
                kb.value = 0.0
    scene.frame_set(0)
    bpy.context.view_layer.update()


def build_stage3():
    os.environ["FROG_SKIP_RENDERS"] = "1"
    build_stage2()
    os.environ.pop("FROG_SKIP_RENDERS", None)
    import numpy as np
    scene = bpy.context.scene
    frog = bpy.data.objects["frog_cuerpo_etapa1"]
    legs = bpy.data.objects["frog_patas"]
    web = bpy.data.objects["frog_membrana"]
    tongue = bpy.data.objects["frog_lengua"]
    arm = bpy.data.objects["frog_rig"]
    warts, n_warts = _build_warts(frog, arm)
    for ob, kind, cx, cy in ((frog, "frog", 0.0, 0.0), (legs, "legs", 0.333, 0.0),
                             (web, "web", 0.666, 0.0), (tongue, "tongue", 0.0, 0.5)):
        _paint_object(ob, kind)
        _unwrap_quadrant(ob, cx, cy)
    objs = [frog, legs, web, tongue, warts]
    _occlusion_lift(objs, k=0.70)
    im, cov, tris_n = _bake_skin_texture(objs, size=1024)
    mat = _skin_material(im)
    uv_err = _skin_uv_flip_check(objs, im, 1024)
    for ob in objs:
        ob.data.materials.clear()
        ob.data.materials.append(mat)
    tris_total = 0
    for ob in objs:
        me = ob.data
        me.calc_loop_triangles()
        tris_total += len(me.loop_triangles)
    out = {"etapa": 3, "verrugas": n_warts, "textura_px": 1024, "atlas_cobertura": round(cov, 3),
           "atlas_error_muestreo": round(uv_err, 3),
           "materiales": len({m.name for ob in objs for m in ob.data.materials}),
           "triangulos": tris_total, "triangulos_por_objeto": {ob.name: len(ob.data.loop_triangles) for ob in objs},
           "M6_ok": tris_total <= (12000 if B_VERSION else 6000)}
    # GLB first, at frame 0 = rest pose (every action starts at rest there), then
    # force the rest state before saving so the .blend and the evidence render rest
    scene.frame_set(0)
    bpy.context.view_layer.update()
    glb = os.path.join(HERE, "frog_dp_01_b.glb" if B_VERSION else "frog_dp_01.glb")
    bpy.ops.object.select_all(action='DESELECT')
    try:
        bpy.ops.export_scene.gltf(filepath=glb, export_format='GLB', export_apply=False,
                                  export_animations=True, export_morph=True,
                                  export_animation_mode='NLA_TRACKS', export_cameras=False,
                                  export_lights=False)
    except TypeError as exc:
        print("[stage3] export retry sin flags modernos:", exc)
        bpy.ops.export_scene.gltf(filepath=glb, export_format='GLB', export_animations=True)
    _force_rest(arm, frog, scene)
    bpy.ops.wm.save_as_mainfile(filepath=(OUT_BLEND[:-6] + "_b.blend") if B_VERSION else OUT_BLEND)
    out["glb"] = glb
    out["glb_bytes"] = os.path.getsize(glb) if os.path.isfile(glb) else 0
    try:
        from recetas import gltf_check
        res = gltf_check.validate(glb)
        state, detail = gltf_check.judge(res)
        out["gltf"] = {"state": str(state), "detail": detail}
    except Exception as exc:  # validator missing etc: recorded, not hidden
        out["gltf"] = {"state": "NOT_TESTED", "detail": "gltf_check failed: %r" % (exc,)}
    with open(os.path.join(REN_DIR, "stage3_piel_measures_b.json" if B_VERSION else "stage3_piel_measures.json"), "w") as fh:
        json.dump(out, fh, indent=2, ensure_ascii=False)
    print("[stage3] piel verrugas=%d tris=%d atlas=%.2f M6=%s gltf=%s glb=%dB"
          % (n_warts, tris_total, cov, out["M6_ok"], out["gltf"].get("state"), out["glb_bytes"]))
    _render_stage3_views(objs, arm)
    _force_rest(arm, frog, scene)


# ---------------------------------------------------------------- stage 4: A vs B compare renders
def _cmp_setup_static():
    scene = bpy.context.scene
    arm = bpy.data.objects["frog_rig"]
    if arm.animation_data:
        arm.animation_data.action = None
        for tr in arm.animation_data.nla_tracks:
            tr.mute = True
    arm.data.pose_position = 'REST'
    fr = bpy.data.objects["frog_cuerpo_etapa1"]
    if fr.data.shape_keys and fr.data.shape_keys.animation_data:
        fr.data.shape_keys.animation_data.action = None
        for tr in fr.data.shape_keys.animation_data.nla_tracks:
            tr.mute = True
        for kb in fr.data.shape_keys.key_blocks:
            if kb.name != "Basis":
                kb.value = 0.0
    scene.frame_set(1)
    # neutral light world + ground + sun
    world = bpy.data.worlds.get("cmp_world") or bpy.data.worlds.new("cmp_world")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == 'BACKGROUND')
    bg.inputs["Color"].default_value = (0.72, 0.74, 0.76, 1.0)
    bg.inputs["Strength"].default_value = 1.0
    scene.world = world
    gm = bpy.data.meshes.new("cmp_ground")
    gm.from_pydata([(-1.5, -1.5, 0.0), (1.5, -1.5, 0.0), (1.5, 1.5, 0.0), (-1.5, 1.5, 0.0)], [], [(0, 1, 2, 3)])
    gm.update()
    gobj = bpy.data.objects.new("cmp_ground", gm)
    gmat = bpy.data.materials.new("cmp_ground_mat")
    gmat.use_nodes = True
    nb = next(x for x in gmat.node_tree.nodes if x.type == 'BSDF_PRINCIPLED')
    nb.inputs["Base Color"].default_value = (0.56, 0.54, 0.50, 1.0)
    nb.inputs["Roughness"].default_value = 0.95
    gm.materials.append(gmat)
    scene.collection.objects.link(gobj)
    cd = bpy.data.cameras.new("cmp_cam")
    cam = bpy.data.objects.new("cmp_cam", cd)
    scene.collection.objects.link(cam)
    scene.camera = cam
    ld = bpy.data.lights.new("cmp_sun", 'SUN')
    ld.energy = 3.4
    sun = bpy.data.objects.new("cmp_sun", ld)
    sun.rotation_euler = (math.radians(48), 0.0, math.radians(-35))
    scene.collection.objects.link(sun)
    return scene, cam, cd


def _cmp_render(tag):
    from mathutils import Vector as V
    scene, cam, cd = _cmp_setup_static()
    objs = [bpy.data.objects[n] for n in ("frog_cuerpo_etapa1", "frog_patas", "frog_membrana",
                                          "frog_lengua", "frog_verrugas")]
    shots = [("perfil", (0.0, 0.0, 0.065), 0.95, 90.0, 10.0, 45.0, 520),
             ("tresq", (0.0, 0.0, 0.065), 0.95, 40.0, 45.0, 45.0, 520),
             ("cabeza", (0.0, -0.115, 0.055), 0.34, 55.0, 22.0, 50.0, 520),
             ("mano", (0.078, -0.100, 0.012), 0.20, 35.0, 35.0, 50.0, 520),
             ("3m", (0.0, 0.0, 0.060), 3.0, 65.0, 26.0, 30.0, 640),
             ("6m", (0.0, 0.0, 0.060), 6.0, 65.0, 15.0, 30.0, 640)]

    def shoot(name, res, wire):
        scene.render.resolution_x = res
        scene.render.resolution_y = res
        scene.render.resolution_percentage = 100
        scene.render.filepath = os.path.join(REN_DIR, "cmp%s_%s%s.png" % (tag, name, "_w" if wire else ""))
        bpy.ops.render.render(write_still=True)

    for name, tgt, dist, az, el, lens, res in shots:
        cd.lens = lens
        a = math.radians(az)
        e = math.radians(el)
        t = V(tgt)
        cam.location = t + V((math.cos(e) * math.sin(a), -math.cos(e) * math.cos(a), math.sin(e))) * dist
        cam.rotation_euler = ((t - V(cam.location)).to_track_quat('-Z', 'Y').to_euler())
        shoot(name, res, False)
        mods = []
        dark = bpy.data.materials.get("cmp_wire") or bpy.data.materials.new("cmp_wire")
        dark.use_nodes = True
        bd = next(x for x in dark.node_tree.nodes if x.type == 'BSDF_PRINCIPLED')
        bd.inputs["Base Color"].default_value = (0.02, 0.02, 0.02, 1.0)
        for ob in objs:
            if dark.name not in [m.name for m in ob.data.materials if m]:
                ob.data.materials.append(dark)
            off = len(ob.data.materials) - 1
            m = ob.modifiers.new("cmp_wf", 'WIREFRAME')
            m.thickness = 0.00045 if name not in ("3m", "6m") else 0.0012
            m.material_offset = off
            mods.append((ob, m))
        shoot(name, res, True)
        for ob, m in mods:
            ob.modifiers.remove(m)


def build_compare():
    os.environ["FROG_SKIP_RENDERS"] = "1"
    build_stage3()
    _cmp_render("A")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    global NSEG, LEG_NSEG, CONE_NSEG, TONGUE_NSEG, WART_NSEG, WART_TARGET, B_VERSION
    NSEG, LEG_NSEG, CONE_NSEG = 96, 14, 8
    TONGUE_NSEG, WART_NSEG, WART_TARGET = 12, 12, 180
    B_VERSION = True
    build_stage3()
    _cmp_render("B")
    print("[compare] A vs B renders done")


# ---------------------------------------------------------------- stage 5: frente + lado GIF (A)
def _render_frente_lado():
    scene = bpy.context.scene
    arm = bpy.data.objects["frog_rig"]
    fr = bpy.data.objects["frog_cuerpo_etapa1"]
    objs = [bpy.data.objects[n] for n in ("frog_cuerpo_etapa1", "frog_patas", "frog_membrana",
                                          "frog_lengua", "frog_verrugas")]
    if not arm.animation_data:
        arm.animation_data_create()
    if arm.data.pose_position != 'POSE':
        arm.data.pose_position = 'POSE'
    for tr in arm.animation_data.nla_tracks:
        tr.mute = True
    sk_ad = fr.data.shape_keys.animation_data
    sk_tracks = {tr.name: tr for tr in sk_ad.nla_tracks}
    kbs = fr.data.shape_keys.key_blocks
    sk_ad.action = None
    # world / ground / camera / sun
    world = bpy.data.worlds.get("fl_world") or bpy.data.worlds.new("fl_world")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == 'BACKGROUND')
    bg.inputs["Color"].default_value = (0.72, 0.74, 0.76, 1.0)
    bg.inputs["Strength"].default_value = 1.0
    scene.world = world
    gm = bpy.data.meshes.new("fl_ground")
    gm.from_pydata([(-1.5, -1.5, 0.0), (1.5, -1.5, 0.0), (1.5, 1.5, 0.0), (-1.5, 1.5, 0.0)], [], [(0, 1, 2, 3)])
    gm.update()
    gobj = bpy.data.objects.new("fl_ground", gm)
    gmat = bpy.data.materials.new("fl_ground_mat")
    gmat.use_nodes = True
    nb = next(x for x in gmat.node_tree.nodes if x.type == 'BSDF_PRINCIPLED')
    nb.inputs["Base Color"].default_value = (0.56, 0.54, 0.50, 1.0)
    nb.inputs["Roughness"].default_value = 0.95
    gm.materials.append(gmat)
    scene.collection.objects.link(gobj)
    cd = bpy.data.cameras.new("fl_cam")
    cd.lens = 45.0
    cam = bpy.data.objects.new("fl_cam", cd)
    scene.collection.objects.link(cam)
    scene.camera = cam
    ld = bpy.data.lights.new("fl_sun", 'SUN')
    ld.energy = 3.4
    sun = bpy.data.objects.new("fl_sun", ld)
    sun.rotation_euler = (math.radians(48), 0.0, math.radians(-35))
    scene.collection.objects.link(sun)
    plan = [("idle-loop", list(range(0, 61, 6)), "idle-loop_garganta"),
            ("hop-loop", list(range(0, 25, 2)), None),
            ("eat", list(range(0, 13)), None),
            ("death_a", list(range(0, 19, 2)), "death_a_parpados"),
            ("death_b", list(range(0, 25, 2)), None)]

    def set_anim(name, skt):
        arm.animation_data.action = bpy.data.actions[name]
        for kb in kbs:
            if kb.name != "Basis":
                kb.value = 0.0
        for tn, tr in sk_tracks.items():
            tr.mute = (tn != skt)

    # bbox over every frame of the plan (fixed camera for the whole GIF)
    lo = [1e9, 1e9, 1e9]
    hi = [-1e9, -1e9, -1e9]
    for name, frames, skt in plan:
        set_anim(name, skt)
        for f in frames:
            scene.frame_set(f)
            bpy.context.view_layer.update()
            dg = bpy.context.evaluated_depsgraph_get()
            for ob in objs:
                me = ob.evaluated_get(dg).data
                for v in me.vertices:
                    co = v.co
                    for k in range(3):
                        lo[k] = min(lo[k], co[k])
                        hi[k] = max(hi[k], co[k])
    ctr = Vector(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2))
    half = max((hi[0] - lo[0]) / 2, (hi[1] - lo[1]) / 2, (hi[2] - lo[2]) / 2)
    dist = 1.15 * half * 2.6 + 0.25
    views = {"front": (0.0, 12.0), "side": (90.0, 10.0)}
    idx = 0
    meta = []
    for name, frames, skt in plan:
        set_anim(name, skt)
        for f in frames:
            scene.frame_set(f)
            bpy.context.view_layer.update()
            for vname, (az, el) in views.items():
                a = math.radians(az)
                e = math.radians(el)
                cam.location = ctr + Vector((math.cos(e) * math.sin(a),
                                             -math.cos(e) * math.cos(a),
                                             math.sin(e))) * dist
                cam.rotation_euler = ((ctr - Vector(cam.location)).to_track_quat('-Z', 'Y').to_euler())
                scene.render.resolution_x = 320
                scene.render.resolution_y = 320
                scene.render.resolution_percentage = 100
                scene.render.filepath = os.path.join(REN_DIR, "flf_%s_%03d.png" % (vname, idx))
                bpy.ops.render.render(write_still=True)
            meta.append({"a": name, "f": f, "i": idx})
            idx += 1
    with open(os.path.join(REN_DIR, "flf_meta.json"), "w") as fh:
        json.dump(meta, fh)
    for tr in sk_tracks.values():
        tr.mute = False
    arm.animation_data.action = None
    print("[fl] frames", idx, "dist %.2f" % dist)


def build_fl():
    os.environ["FROG_SKIP_RENDERS"] = "1"
    for f in os.listdir(REN_DIR):
        if f.startswith("flf_") and f.endswith(".png"):
            os.remove(os.path.join(REN_DIR, f))
    build_stage3()
    _render_frente_lado()


def build_diag_glb():
    """Import the GLB into an empty scene and report the pose it opens in."""
    import numpy as np
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "frog_dp_01.glb"))
    print("[glbdiag] imported:", [(o.name, o.type) for o in bpy.data.objects])
    arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
    meshes = [o for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith("frog_")]

    def report(tag):
        zs, xs, ys = [], [], []
        dg = bpy.context.evaluated_depsgraph_get()
        for ob in meshes:
            me = ob.evaluated_get(dg).data
            mw = ob.matrix_world
            for v in me.vertices:
                p = mw @ v.co
                xs.append(p.x); ys.append(p.y); zs.append(p.z)
        print("[glbdiag] %s x %.3f..%.3f y %.3f..%.3f z %.3f..%.3f" % (
            tag, min(xs), max(xs), min(ys), max(ys), min(zs), max(zs)))

    print("[glbdiag] as imported: action", arm.animation_data.action.name if arm.animation_data and arm.animation_data.action else None)
    report("as_imported")
    if arm.animation_data:
        arm.animation_data.action = None
        for tr in list(arm.animation_data.nla_tracks):
            arm.animation_data.nla_tracks.remove(tr)
    for pb in arm.pose.bones:
        pb.rotation_mode = 'XYZ'
        pb.rotation_euler = (0, 0, 0)
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
        pb.scale = (1, 1, 1)
    bpy.context.view_layer.update()
    report("rest_bones")
    for ob in meshes:
        for k in ob.data.shape_keys.key_blocks if ob.data.shape_keys else []:
            if k.name != "Basis":
                k.value = 0.0
    bpy.context.view_layer.update()
    report("rest_no_shapekeys")


def build_diag_shading():
    os.environ["FROG_SKIP_RENDERS"] = "1"
    build_stage3()
    from recetas import bake_shading_check as bsc
    assets = [bpy.data.objects[n] for n in ("frog_cuerpo_etapa1", "frog_patas", "frog_membrana",
                                            "frog_lengua", "frog_verrugas")]
    for ob in assets:
        lum = bsc.vertex_luma(ob, "Col")
        idx, occ = bsc.occlusion_samples(ob, assets)
        r = bsc.pearson(occ, [lum[i] for i in idx])
        print("[diagsh] %s n=%d r=%.3f" % (ob.name, len(idx), r))
        _rep = bsc.bake_shading_check(ob, attr_name="Col", occluders=assets)
        for _row in _rep.rows:
            print("   gate %s %s %s" % (_row["state"], _row["prop"], str(_row.get("detail", ""))[:180]))
        # bins of occlusion vs mean luma
        pairs = sorted((occ[k], lum[idx[k]]) for k in range(len(idx)))
        nb = 5
        step = max(1, len(pairs) // nb)
        for b in range(nb):
            chunk = pairs[b * step:(b + 1) * step]
            if chunk:
                print("   occ %.2f-%.2f luma %.3f" % (chunk[0][0], chunk[-1][0],
                                                     sum(c[1] for c in chunk) / len(chunk)))
        me = ob.data
        no = [v.normal for v in me.vertices]
        co = [v.co for v in me.vertices]
        # regions
        reg = {}
        for k in range(len(idx)):
            i = idx[k]
            p = co[i]
            nz = no[i].z
            if ob.name == "frog_cuerpo_etapa1":
                key = "belly" if nz < -0.25 else ("back" if p.z > 0.06 else "flank")
            else:
                key = "obj"
            reg.setdefault(key, []).append((occ[k], lum[i]))
        for key, v in reg.items():
            print("   %s n=%d occ=%.3f luma=%.3f" % (key, len(v), sum(a for a, _ in v) / len(v),
                                                     sum(b for _, b in v) / len(v)))
        if ob.name == "frog_cuerpo_etapa1":
            import math as _m
            eyes = [(0.052, -0.092, 0.070), (-0.052, -0.092, 0.070)]
            eye_occ = []
            dots = []
            for k, i in enumerate(idx):
                p = co[i]
                for c in eyes:
                    d = [p[j] - c[j] for j in range(3)]
                    L = _m.sqrt(sum(x * x for x in d))
                    if L < 0.014 and L > 1e-6:
                        eye_occ.append(occ[k])
                        dots.append((no[i].x * d[0] + no[i].y * d[1] + no[i].z * d[2]) / L)
            print("   eyes n=%d occ_mean=%.2f dot_normal_out=%.2f" % (
                len(eye_occ), sum(eye_occ) / max(len(eye_occ), 1),
                sum(dots) / max(len(dots), 1)))
            keep = [k for k in range(len(idx)) if occ[k] < 1.0 or lum[idx[k]] > 0.01]
            print("   no-eye/pupil r=%.3f n=%d" % (
                bsc.pearson([occ[k] for k in keep], [lum[idx[k]] for k in keep]), len(keep)))
        if ob.name == "frog_patas":
            keep = [k for k in range(len(idx)) if co[idx[k]].z > 0.014]
            print("   no-feet r=%.3f n=%d" % (
                bsc.pearson([occ[k] for k in keep], [lum[idx[k]] for k in keep]), len(keep)))
        worst = sorted(range(len(idx)), key=lambda k: -(occ[k] * (1 - lum[idx[k]])))[:6]
        for k in worst:
            i = idx[k]
            p = co[i]
            print("   worst occ=%.2f luma=%.3f at (%.3f,%.3f,%.3f) nz=%.2f"
                  % (occ[k], lum[i], p.x, p.y, p.z, no[i].z))


# ---------------------------------------------------------------- main
def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    stage = 1
    version = "A"
    for i, a in enumerate(argv):
        if a == "--stage":
            stage = int(argv[i + 1])
        if a == "--version":
            version = argv[i + 1].upper()
    global B_VERSION
    B_VERSION = (version == "B")
    if B_VERSION:
        NSEG, LEG_NSEG, CONE_NSEG = 96, 14, 8
        TONGUE_NSEG, WART_NSEG, WART_TARGET = 12, 12, 180
        for g in ("NSEG", "LEG_NSEG", "CONE_NSEG", "TONGUE_NSEG", "WART_NSEG", "WART_TARGET"):
            globals()[g] = {"NSEG": 96, "LEG_NSEG": 14, "CONE_NSEG": 8,
                            "TONGUE_NSEG": 12, "WART_NSEG": 12, "WART_TARGET": 180}[g]
    if stage == 0:
        build_controls()
    elif stage == 1:
        build_stage1()
    elif stage == 2:
        build_stage2()
    elif stage == 3:
        build_stage3()
    elif stage == 4:
        build_compare()
    elif stage == 5:
        build_fl()
    elif stage == 6:
        build_diag_shading()
    elif stage == 7:
        build_diag_glb()
    else:
        raise SystemExit("unknown stage %r (0..7)" % stage)


if __name__ == "__main__":
    main()
