"""tumba_showcase.py -- STAGE 1 multi-angle showcase. Helper only (renders and measures, never builds
or saves). Reads tumba_wall_stage1.blend.

  xvfb-run -a -s "-screen 0 1920x1080x24" blender -b tumba_wall_stage1.blend --factory-startup \
      --python-exit-code 1 --python tumba_showcase.py

Renders (Cycles CPU, Standard view transform, real shadows, no baked shading):
  tumba_showcase_<theme>_<view>.png      7 canonical orbit views incl. the ungrateful `bajo` and
                                         `cenital` (recetas/views.orbit_capture) with the 1.80 m posts
  tumba_showcase_<theme>_godot_cam.png   Blender camera on the Godot title-screen pose, 1920x1080
  tumba_showcase_<theme>_far_wall_graze / mouth_macro / block_macro
  tumba_showcase_ramp_<A|B>_row.png, tumba_showcase_ramp_<panel>_close.png
Then require_scale_evidence + use_size strip. The ground plane, lights and cameras are render-time only.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Vector

MOTOR = "/home/jouyan/proyectos/motor-blender"
HERE = os.path.dirname(os.path.abspath(__file__))
for p in (MOTOR, HERE):
    if p not in sys.path:
        sys.path.insert(0, p)

import tumba_dims as D  # noqa: E402
from recetas import scale_ref, use_size, views  # noqa: E402

OUT = D.OUT
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 24
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
scene.view_settings.exposure = 0.0
scene.render.image_settings.file_format = "PNG"
if scene.world is None:
    scene.world = bpy.data.worlds.new("tumba_showcase_world")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.045, 0.05, 0.06, 1.0)
scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.0

WRITTEN = []


def sun(name, direction, energy, colour):
    ld = bpy.data.lights.new(name, "SUN")
    ld.energy = energy
    ld.color = colour
    ld.angle = math.radians(2.0)
    o = bpy.data.objects.new(name, ld)
    o.rotation_euler = Vector(direction).normalized().to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(o)
    return o


def point(name, loc, watts, colour):
    ld = bpy.data.lights.new(name, "POINT")
    ld.energy = watts
    ld.color = colour
    ld.shadow_soft_size = 0.15
    o = bpy.data.objects.new(name, ld)
    o.location = loc
    scene.collection.objects.link(o)
    return o


def clear_lights():
    for o in [o for o in bpy.data.objects if o.type == "LIGHT"]:
        d = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.lights.remove(d)


def key_lights():
    """Raking light from the right, ~20 deg above the horizon (the fire's elevation on the wall), plus a
    weak cool fill: judgement lighting, so joint recess and block faces are read by REAL shadow."""
    clear_lights()
    sun("tumba_key", (-0.55, 0.78, -0.28), 4.0, (1.0, 0.93, 0.82))
    sun("tumba_fill", (0.3, 0.9, -0.4), 0.7, (0.75, 0.85, 1.0))


def fire_lights(dx=0.0):
    clear_lights()
    f = D.FIRE
    point("tumba_fire", (f[0] + dx, f[1], f[2]), 900.0, (1.0, 0.55, 0.25))
    sun("tumba_fill", (0.3, 0.9, -0.4), 0.15, (0.75, 0.85, 1.0))


def ground(x0, x1):
    me = bpy.data.meshes.new("tumba_render_ground")
    me.from_pydata([(x0, -12, -0.002), (x1, -12, -0.002), (x1, 4.9, -0.002), (x0, 4.9, -0.002)], [], [(0, 1, 2, 3)])
    ob = bpy.data.objects.new("tumba_render_ground", me)
    scene.collection.objects.link(ob)
    mat = bpy.data.materials.new("tumba_render_ground_mat")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.16, 0.14, 0.12, 1.0)
    mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    me.materials.append(mat)
    return ob


def shot(path, cam_loc, target, lens=35.0, res=(1400, 800), yaw=None, fov_v=None):
    cd = bpy.data.cameras.new("tumba_cam")
    cd.lens = lens
    if fov_v:
        cd.sensor_fit = "VERTICAL"
        cd.angle_y = math.radians(fov_v)
    cam = bpy.data.objects.new("tumba_cam", cd)
    scene.collection.objects.link(cam)
    cam.location = cam_loc
    if yaw is not None:
        cam.rotation_euler = (math.pi / 2.0, 0.0, math.radians(yaw))
    else:
        cam.rotation_euler = (Vector(target) - Vector(cam_loc)).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam, do_unlink=True)
    bpy.data.cameras.remove(cd)
    if not (os.path.isfile(path) and os.path.getsize(path) > 0):
        raise SystemExit("render not written: %s" % path)
    WRITTEN.append(path)
    print("  [shot] %s" % os.path.basename(path))
    return path


def objs(prefix):
    return [o for o in bpy.data.objects if o.name.startswith(prefix)]


def post_objs(dx):
    return [o for o in bpy.data.objects if o.name.startswith(scale_ref.NAME_PREFIX)
            and (dx - 5 < o.location.x < dx + 15 and o.location.y < 3.9) and o.location.x < dx + 20]


def show_only(theme_objs):
    """Hide every wall/post that is not part of this shot (render-time only; the helper never saves)."""
    keep = set(o.name for o in theme_objs)
    for o in bpy.data.objects:
        if o.type == "MESH" and not o.name.startswith("tumba_render_ground"):
            o.hide_render = o.name not in keep


def theme_shots(theme, dx):
    wall = [bpy.data.objects["tumba_wall_%s" % theme]]
    posts = [o for o in bpy.data.objects if o.name.startswith(scale_ref.NAME_PREFIX)
             and (o.name.endswith("_hall%d" % dx) or o.name.endswith("_mouth%d" % dx))]
    show_only(wall + posts)
    key_lights()
    p = os.path.join
    prefix = "tumba_showcase_%s" % theme
    # 7 canonical views, framed on wall + posts (includes bajo and cenital)
    views.orbit_capture(OUT, prefix, wall + posts, res=1100)
    # the opaque render-time ground hides the underside: re-shoot the ungrateful views without it
    g = bpy.data.objects["tumba_render_ground"], bpy.data.objects.get("tumba_render_ground.001")
    for o in g:
        if o:
            o.hide_render = True
    sub = [v for v in views.VIEWS if v[0] in ("perfil", "bajo", "cenital", "tresq_alto")]
    views.orbit_capture(OUT, prefix + "_noground", wall + posts, views=sub, res=1100)
    for o in g:
        if o:
            o.hide_render = False
    WRITTEN.extend(sorted(os.path.join(OUT, f) for f in os.listdir(OUT) if f.startswith(prefix + "_") and f.endswith(".png")))
    shot(p(OUT, prefix + "_far_wall_graze.png"), (dx - 3.5, -4.2, 1.5), (dx - 3.5, 4.0, 1.15), lens=32)
    shot(p(OUT, prefix + "_mouth_macro.png"), (dx + 4.9, -0.6, 1.5), (dx + 7.1, 4.0, 1.2), lens=34)
    shot(p(OUT, prefix + "_block_macro.png"), (dx - 2.6, 2.3, 1.05), (dx - 2.6, 4.0, 0.95), lens=50, res=(1200, 800))
    fire_lights(dx)
    c = D.CAMERA
    shot(p(OUT, prefix + "_godot_cam.png"), (c["pos"][0] + dx, c["pos"][1], c["pos"][2]), None, yaw=c["yaw_deg"],
         fov_v=c["fov_v_deg"], res=(1920, 1080))


def ramp_shots():
    p = os.path.join
    key_lights()
    for row in ("A", "B"):
        panels = [o for o in bpy.data.objects if o.name.startswith("tumba_ramp_%s" % row)]
        posts = [o for o in bpy.data.objects if o.name.startswith(scale_ref.NAME_PREFIX) and o.name.endswith("_ramp" + row)]
        show_only(panels + posts)
        cx = D.RAMP_X0[row] + 4.5
        shot(p(OUT, "tumba_showcase_ramp_%s_row.png" % row), (cx, -7.2, 1.35), (cx, 4.0, 1.15), lens=35, res=(2400, 820))
        for i in range(3):
            name = "tumba_ramp_%s%d" % (row, i + 1)
            x = D.RAMP_X0[row] + i * D.RAMP_PITCH + D.RAMP_W / 2.0
            show_only([bpy.data.objects[name]])
            shot(p(OUT, "tumba_showcase_ramp_%s%d_close.png" % (row, i + 1)), (x - 0.4, 1.9, 1.15), (x, 4.0, 1.1), lens=40, res=(900, 700))


def main():
    # never judge a stale file: clear this helper's own outputs first
    for f in os.listdir(OUT):
        if f.startswith("tumba_showcase_") and f.endswith(".png"):
            os.remove(os.path.join(OUT, f))
    ground(-12.0, 48.0)
    ramp_ground = ground(56.0, 96.0)  # noqa: F841
    for theme, dx in (("default", 0.0), ("jungle", D.JUNGLE_DX)):
        theme_shots(theme, dx)
    ramp_shots()
    rep = scale_ref.require_scale_evidence(WRITTEN)
    gc = os.path.join(OUT, "tumba_showcase_default_godot_cam.png")
    strip = use_size.require_use_size(gc, [960, 480, 240], os.path.join(OUT, "tumba_showcase_default_use_size.png"))
    WRITTEN.append(strip)
    with open(os.path.join(OUT, "tumba_showcase_files.json"), "w") as fh:
        json.dump(sorted(WRITTEN), fh, indent=1)
    print("SHOWCASE DONE: %d files" % len(WRITTEN))


main()
