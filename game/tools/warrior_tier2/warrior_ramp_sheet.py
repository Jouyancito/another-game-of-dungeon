"""warrior_ramp_sheet -- judgment sheet for stage E1 v4 (helper: renders, never builds).

v4: the picked MPFB human (face + body) at 5,000 tris; grid R9 (3 hair colours) x R11 (3 eye colours) in the 0.7 m front / 3/4 sheets, R9 only (hazel
eyes) elsewhere, plus the CONTROL = the pick bare, as it came out of the batch. File names raw_<setup>_<r9>_<r11>.png and raw_<setup>_control.png.

(v3 text follows.)

Preflight R8 x R9 + point 6: grid R8 (a curtido / b veterano duro / c nordico + CONTROL v2 5000 b) x R9 (three hair colours)
on the 5,000-tri face, front / 3/4 / profile / back at 0.7 m and 2 m with the player camera (fov 75 deg vertical, eye
1.65 m), and the title camera (7 m, fov 58) with the fire fully lit (range 7.5 m in the game), the reference images beside
(hair_undercut_viking 01, head_anatomy_metahuman 01).

Two modes, same file:
  1. Blender (renders raw frames of every cell):
       blender -b --factory-startup --python-exit-code 1 warrior_head_e1v3.blend \
           --python warrior_ramp_sheet.py -- --out <dir> [--only setup ...] [--states a b] [--colors castano_claro]
     Studio views carry two lights (warm key + cold rim, v1 section 6 rule 3) and the 1.80 m post beside the head.
     Title view: warm fire low and in front of the face at full energy, cold fill from the camera side, cold rim behind.
  2. System python (composes, PIL only -- no numpy there):
       python3 warrior_ramp_sheet.py --compose <dir>
     -> <dir>/warrior_sheet_<setup>.png, every cell labelled (state, colour, distance), reference images on the right.
Dense-state preview (dev): --dense <blend> renders the four dense states (front / profile) without hair.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
POST_BANDS = (1.47, 1.56, 1.80)
R11 = {"avellana": "#8A6A2E", "gris_azulado": "#6F8594", "cafe_oscuro": "#3A2415"}
R11_FULL_SETUPS = ("0.7m_frente", "0.7m_34")
R9 = {"castano_claro": "#6B4E35", "rubio_oscuro": "#8A6A45", "castano_oscuro": "#3B2A1E"}
HEAD_C = (0.0, -0.06, 1.69)          # head centre the cameras aim at
# setup -> (distance m, vertical fov deg, view, crop px on the 1080x1080 frame, label)
SETUPS = {}
for _v, _vl in (("front", "frente"), ("tresq", "3/4"), ("side", "perfil"), ("back", "atras")):
    SETUPS["0.7m_%s" % _vl.replace("/", "")] = (0.7, 75.0, _v, 500, "0,7 m %s (camara jugador fov 75)" % _vl)
    SETUPS["2m_%s" % _vl.replace("/", "")] = (2.0, 75.0, _v, 260, "2 m %s (camara jugador fov 75)" % _vl)
SETUPS["macro_cuello"] = (0.45, 50.0, "front", 700, "macro cuello / mandibula (frente)", (0.0, -0.05, 1.56))
SETUPS["macro_ojos"] = (0.40, 40.0, "front", 700, "macro cejas y ojos (frente)", (0.0, -0.10, 1.70))
SETUPS["macro_nuca"] = (0.50, 50.0, "back", 700, "macro nuca / cola / amarre (atras)", (0.0, 0.05, 1.62))
SETUPS["titulo"] = (7.0, 58.0, "side", 130, "camara del titulo (7 m, fov 58) + fuego encendido al maximo")
SETUPS["titulo_tresq"] = (7.0, 58.0, "tresq", 130, "camara del titulo 3/4 + fuego encendido al maximo")


# =============================================================== Blender side
def blender_main(out, only=None, states=None, colors=tuple(R9), dense_prefix=None, views_override=None):
    import bpy
    from mathutils import Vector

    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = 1080
    sc.render.resolution_percentage = 100
    sc.view_settings.view_transform = "Standard"
    sc.render.film_transparent = False
    world = bpy.data.worlds.new("warrior_w")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.045, 0.047, 0.055, 1)
    bg.inputs[1].default_value = 1.0
    sc.world = world
    os.makedirs(out, exist_ok=True)

    def look(obj, target):
        d = Vector(target) - obj.location
        obj.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()

    lights = {}
    for name, kind, col, energy, size in (("key", "AREA", (1.0, 0.80, 0.62), 38.0, 0.6), ("rim", "AREA", (0.62, 0.74, 1.0), 40.0, 0.4),
                                          ("fire", "POINT", (1.0, 0.72, 0.46), 0.0, 0.12), ("cool", "POINT", (0.50, 0.68, 0.85), 0.0, 0.5)):
        ld = bpy.data.lights.new("warrior_" + name, kind)
        ld.energy, ld.color = energy, col
        if kind == "AREA":
            ld.size = size
        else:
            ld.shadow_soft_size = size
        lo = bpy.data.objects.new("warrior_" + name, ld)
        sc.collection.objects.link(lo)
        lights[name] = (lo, ld)

    def set_lights(mode, view):
        for n, (lo, ld) in lights.items():
            ld.energy = 0.0
        if mode == "studio":
            lights["key"][0].location = (-0.75, -0.95, 2.05) if view in ("front", "tresq") else (0.6, -1.0, 2.0) if view == "side" else (0.7, 0.95, 2.05)
            lights["rim"][0].location = (0.65, 0.85, 1.95) if view in ("front", "tresq") else (-0.4, 0.9, 1.95) if view == "side" else (-0.65, -0.85, 1.95)
            look(lights["key"][0], HEAD_C)
            look(lights["rim"][0], HEAD_C)
            lights["key"][1].energy = 38.0
            lights["rim"][1].energy = 40.0
        else:
            # Title (title_screen.gd): the fire sits 1.6 m in FRONT of the face and 0.68 m below the head (fire (-0.6, 0.5, 0.6),
            # warrior (1.0, 1.18, 0.6), he looks -x); at T_FIRE_END + 0.5 the range is 7.5 m and the energy is full, so it lights
            # the warrior and the camera side. Godot (x, y, z) -> Blender (z, x, y). Fill: cold omni at (-1.5, 2.8, 6.0).
            lights["fire"][0].location = (HEAD_C[0], HEAD_C[1] - 1.6, 1.01)
            lights["fire"][1].energy = 460.0
            lights["cool"][0].location = (5.4, HEAD_C[1] - 2.5, 3.3)
            lights["cool"][1].energy = 90.0
            lights["rim"][0].location = (-0.5, 0.9, 1.95)
            look(lights["rim"][0], HEAD_C)
            lights["rim"][1].energy = 22.0

    post_mat = bpy.data.materials.new("warrior_post")
    post_mat.use_nodes = True
    post_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.55, 0.55, 0.52, 1)
    band_mat = bpy.data.materials.new("warrior_post_band")
    band_mat.use_nodes = True
    band_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.6, 0.05, 0.03, 1)
    bpy.ops.mesh.primitive_cylinder_add(radius=0.010, depth=1.80, location=(0, 0, 0.90), vertices=16)
    post = bpy.context.active_object
    post.name = "ref_post_180"
    post.data.materials.append(post_mat)
    for z in POST_BANDS:
        bpy.ops.mesh.primitive_cylinder_add(radius=0.016, depth=0.006, location=(0, 0, z - 0.003), vertices=16)
        b = bpy.context.active_object
        b.name = "ref_post_band_%d" % int(z * 100)
        b.data.materials.append(band_mat)
        b.parent = post
        b.location = (0, 0, z - 0.003 - 0.90)

    cam_d = bpy.data.cameras.new("warrior_cam")
    cam_d.sensor_fit = "VERTICAL"
    cam_d.sensor_height = 36.0
    cam_d.clip_start, cam_d.clip_end = 0.05, 60.0
    cam = bpy.data.objects.new("warrior_cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam

    O = bpy.data.objects
    tex_dir = os.path.join(os.path.dirname(bpy.data.filepath), "warrior_tex_e1v4")

    def image(name, fn):
        img = bpy.data.images.get(name)
        if img is None:
            path = os.path.join(tex_dir, fn)
            if not os.path.isfile(path):
                raise SystemExit("image %s missing (%s)" % (name, path))
            img = bpy.data.images.load(path)
            img.name = name
            img.colorspace_settings.name = "sRGB"
            img.alpha_mode = "CHANNEL_PACKED"
        return img

    def set_node(obj, slot, img):
        m = obj.material_slots[slot].material
        n = m.node_tree.nodes.get("color") if m and m.use_nodes else None
        if n is None:
            raise SystemExit("%s slot %d has no 'color' node" % (obj.name, slot))
        n.image = img

    def swap_ground_truth_hair():
        pass

    body = O["warrior_body"]
    hair = O["warrior_hair"]
    face, brow, beard = O["warrior_face_5000_p"], O["warrior_brows_p"], O["warrior_beard_p"]
    bare = [O["warrior_bare_head"], O["warrior_bare_body"]]
    for o in O:
        if o.name == "warrior_face_dense_ref":
            o.hide_render = True
    eye_mat = face.material_slots[1].material

    def show(r9, r11):
        control = r9 == "control"
        for o in (body, hair, face, brow, beard):
            o.hide_render = o.hide_viewport = control
        for o in bare:
            o.hide_render = o.hide_viewport = not control
        if control:
            return
        set_node(hair, 0, image("warrior_hair_cap_e1v4_" + r9, "warrior_hair_cap_%s.png" % r9))
        set_node(hair, 1, image("warrior_hair_atlas_e1v4_" + r9, "warrior_hair_atlas_%s.png" % r9))
        set_node(brow, 0, image("warrior_brow_e1v4_" + r9, "warrior_brow_%s.png" % r9))
        set_node(beard, 0, image("warrior_beard_e1v4_" + r9, "warrior_beard_%s.png" % r9))
        n = eye_mat.node_tree.nodes["color"]
        n.image = image("warrior_eye_e1v4_" + r11, "warrior_eye_%s.png" % r11)
        n.image.colorspace_settings.name = "sRGB"

    for setup, spec in SETUPS.items():
        dist, fov, view, crop, label = spec[:5]
        if only and setup not in only:
            continue
        cam_d.lens = 18.0 / math.tan(math.radians(fov) / 2.0)
        hc = Vector(spec[5] if len(spec) > 5 else HEAD_C)
        az = {"front": 0.0, "tresq": 40.0, "side": 90.0, "back": 180.0}[view]
        # azimuth 0 = in front of the face (-Y), 90 = the character's left (+X), 180 = behind
        loc = Vector((hc.x + dist * math.sin(math.radians(az)), hc.y - dist * math.cos(math.radians(az)), 1.65 if setup.startswith(("0.7", "2m")) else hc.z))
        look_t = Vector(spec[5] if len(spec) > 5 else HEAD_C)
        cam.location = loc
        look(cam, look_t)
        fwd = (hc - loc)
        fwd.z = 0.0
        fwd.normalize()
        right = fwd.cross(Vector((0, 0, 1))).normalized()
        p = Vector((hc.x, hc.y, 0.0)) + right * 0.19 + fwd * 0.10
        post.location = (p.x, p.y, 0.90)
        set_lights("title" if setup.startswith("titulo") else "studio", view)
        combos = [(c, e) for c in colors for e in R11] if setup in R11_FULL_SETUPS else [(c, "avellana") for c in colors]
        combos.append(("control", "avellana"))
        for cname, ename in combos:
            show(cname, ename)
            path = os.path.join(out, "raw_%s_control.png" % setup if cname == "control" else "raw_%s_%s_%s.png" % (setup, cname, ename))
            sc.render.filepath = path
            bpy.ops.render.render(write_still=True)
            if not (os.path.isfile(path) and os.path.getsize(path) > 0):
                raise SystemExit("render not written: %s" % path)
        print("  [setup] %s done" % setup)


def wire_view(out, names):
    """Dev probe: workbench render of the named meshes (one at a time) WITH the wireframe, front / eye close-up / mouth / side / ear,
    to check that the retopo loops follow eyes, mouth and ears."""
    import bpy
    from mathutils import Vector
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x = sc.render.resolution_y = 900
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "TEXTURE" if "--tex" in sys.argv else "SINGLE"
    sc.display.shading.single_color = (0.8, 0.7, 0.62)
    sc.display.render_aa = "8"
    cam_d = bpy.data.cameras.new("c")
    cam = bpy.data.objects.new("c", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    for o in bpy.data.objects:
        if o.type == "MESH":
            o.hide_render = True
    for n in names:
        group = [bpy.data.objects[k] for k in n.split("+")]
        o = group[0]
        for g in group:
            g.hide_render = False
        if "--tex" not in sys.argv:
            m = o.modifiers.new("w", "WIREFRAME")
            m.thickness, m.use_replace = 0.00035, False
        for nm, loc, tgt, ortho in (("front", (0, -2, 1.66), (0, 0, 1.66), 0.30),
                                    ("neck_s", (2, 0, 1.55), (0, 0.0, 1.55), 0.22),
                                    ("nose", (0, -2, 1.64), (0, 0, 1.64), 0.10),
                                    ("eye", (0, -2, 1.69), (0.03, 0, 1.69), 0.10),
                                    ("mouth", (0, -2, 1.60), (0, 0, 1.60), 0.12),
                                    ("mouthq", (1.2, -1.7, 1.66), (0, -0.15, 1.61), 0.10),
                                    ("side", (2, 0, 1.66), (0, -0.03, 1.66), 0.30),
                                    ("ear", (2, 0, 1.67), (0, -0.05, 1.67), 0.12)):
            cam.location = loc
            cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
            cam_d.type, cam_d.ortho_scale = "ORTHO", ortho
            sc.render.filepath = os.path.join(out, "wv_%s_%s.png" % (n, nm))
            bpy.ops.render.render(write_still=True)
        for g in group:
            g.hide_render = True


# =============================================================== compose side (PIL)
def compose(d):
    from PIL import Image, ImageDraw, ImageFont
    import json
    try:
        small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 13)
        big = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 19)
        mid = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 15)
    except OSError:
        small = big = mid = ImageFont.load_default()
    refs_dir = os.path.abspath(os.path.join(HERE, "..", "..", "docs", "art", "_references"))
    ref_files = [("hair_undercut_viking 01", os.path.join(refs_dir, "hair_undercut_viking", "01_undercut_tied_back_profile.png")),
                 ("head_anatomy_metahuman 01", os.path.join(refs_dir, "head_anatomy_metahuman", "head_anatomy_metahuman_01_front_34.jpg"))]
    T = 300
    colors = tuple(R9)
    out = []
    for setup, spec in SETUPS.items():
        dist, fov, view, crop, label = spec[:5]
        if not os.path.isfile(os.path.join(d, "raw_%s_control.png" % setup)):
            continue
        full = setup in R11_FULL_SETUPS
        rows = list(R11) if full else ["avellana"]
        head_h = 66
        ref_w = 250
        W = max(len(colors) + 1, 4) * T + ref_w if not full else (len(colors) + 1) * T + ref_w
        H = head_h + len(rows) * T
        sheet = Image.new("RGB", (W, H), (24, 24, 28))
        dr = ImageDraw.Draw(sheet)
        dr.text((10, 6), "warrior_ E1 v4 - " + label, fill=(240, 232, 220), font=big)
        dr.text((10, 34), ("filas R11 ojos: " + " / ".join(R11) + " | " if full else "ojos avellana | ") + "columnas R9: " + " / ".join(R9) + " | ultima columna: CONTROL = el elegido pelado | cara 5.000 tris, poste 1,80 m", fill=(180, 180, 185), font=small)
        for ri, e in enumerate(rows):
            for ci, c in enumerate(list(colors) + ["control"]):
                p = os.path.join(d, "raw_%s_control.png" % setup if c == "control" else "raw_%s_%s_%s.png" % (setup, c, e))
                if not os.path.isfile(p):
                    continue
                if c == "control" and ri > 0:
                    continue
                im = Image.open(p).convert("RGB")
                w, h = im.size
                box = (w // 2 - crop // 2, h // 2 - crop // 2, w // 2 + crop // 2, h // 2 + crop // 2)
                tile = im.crop(box).resize((T, T), Image.LANCZOS)
                x, y = ci * T, head_h + ri * T
                sheet.paste(tile, (x, y))
                dr.rectangle((x, y + T - 22, x + T, y + T), fill=(0, 0, 0))
                dr.text((x + 6, y + T - 20), "CONTROL: el elegido pelado" if c == "control" else "%s | ojos %s" % (c, e), fill=(255, 255, 255), font=small)
        y = head_h
        rx = (len(colors) + 1) * T + 7 if (full or True) else 0
        for name, path in ref_files:
            if os.path.isfile(path):
                im = Image.open(path).convert("RGB")
                im.thumbnail((ref_w - 14, 330 if full else 140))
                sheet.paste(im, (rx, y))
                dr.text((rx, y + im.size[1] + 2), "REF " + name, fill=(220, 220, 150), font=small)
                y += im.size[1] + 22
        p = os.path.join(d, "warrior_sheet_%s.png" % setup)
        sheet.save(p)
        out.append(p)
        print(p)
    return out


if __name__ == "__main__":
    try:
        import bpy  # noqa: F401
        argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
        if "--wire-view" in argv:
            i = argv.index("--wire-view")
            wire_view(os.path.abspath(argv[i + 1]), [n for n in argv[i + 2:] if not n.startswith("--")])
            raise SystemExit(0)
        if "--out" not in argv:
            raise SystemExit("usage: ... --python warrior_ramp_sheet.py -- --out <dir> [--only setup ...] [--states a b] [--colors c ...] [--dense]")

        def opt(name):
            if name not in argv:
                return None
            i = argv.index(name) + 1
            vals = []
            while i < len(argv) and not argv[i].startswith("--"):
                vals.append(argv[i])
                i += 1
            return vals

        blender_main(os.path.abspath(argv[argv.index("--out") + 1]), opt("--only"), None,
                     tuple(opt("--colors") or R9),
                     dense_prefix=(opt("--prefix") or ["warrior_dense_"])[0] if ("--dense" in argv or "--prefix" in argv) else None)
    except ImportError:
        if "--compose" not in sys.argv:
            raise SystemExit("usage: python3 warrior_ramp_sheet.py --compose <dir>")
        compose(os.path.abspath(sys.argv[sys.argv.index("--compose") + 1]))
