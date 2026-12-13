"""warrior_inspect -- read-only inventory of a .blend (objects, tris, shape keys, groups).

    blender -b <file.blend> --python warrior_inspect.py
"""
import bpy

for o in bpy.data.objects:
    d = o.data
    info = ""
    if o.type == "MESH":
        sk = len(d.shape_keys.key_blocks) if d.shape_keys else 0
        tris = sum(len(p.vertices) - 2 for p in d.polygons)
        info = "v=%d tris=%d sk=%d uv=%s mods=%s mats=%s loc=%s" % (
            len(d.vertices), tris, sk, [u.name for u in d.uv_layers],
            [(m.type, m.name, getattr(m, "vertex_group", "")) for m in o.modifiers],
            [m.name if m else None for m in d.materials], tuple(round(x, 3) for x in o.location))
    print("OBJ", o.name, o.type, info)
for im in bpy.data.images:
    print("IMG", im.name, im.filepath, tuple(im.size), im.colorspace_settings.name,
          "float" if im.is_float else "byte", "packed" if im.packed_file else "")
for m in bpy.data.materials:
    if m.use_nodes:
        print("MAT", m.name, [(n.type, getattr(getattr(n, "image", None), "name", "")) for n in m.node_tree.nodes])
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
if meshes:
    b = max(meshes, key=lambda o: len(o.data.vertices))
    names = [g.name for g in b.vertex_groups if not g.name.startswith(("joint-", "helper-"))]
    print("GROUPS", b.name, len(b.vertex_groups), names)
    if b.data.shape_keys:
        print("SK", [(k.name, round(k.value, 3)) for k in b.data.shape_keys.key_blocks])
        print("SK_EXTRA", [(k.name, round(k.value, 3)) for k in b.data.shape_keys.key_blocks][41:])
    import collections
    print("MATIDX", collections.Counter(p.material_index for p in b.data.polygons))
    print("ATTR", [(a.name, a.domain, a.data_type) for a in b.data.attributes if not a.name.startswith(".")])
    col = b.data.color_attributes.get("Col")
    if col is not None and col.domain == "CORNER":
        import numpy as np
        c = np.empty(len(b.data.loops) * 4, dtype=np.float32)
        col.data.foreach_get("color", c)
        c = c.reshape(-1, 4)
        luma = c[:, :3] @ np.array([0.2126, 0.7152, 0.0722])
        for mi in sorted({p.material_index for p in b.data.polygons}):
            li = [li for p in b.data.polygons if p.material_index == mi for li in p.loop_indices]
            lv = luma[li]
            print("COL mat %d: loops %d luma min %.3f mean %.3f max %.3f sd %.3f" % (
                mi, len(li), lv.min(), lv.mean(), lv.max(), lv.std()))
    for g in ("scalp", "ears", "lips", "body"):
        vg = b.vertex_groups.get(g)
        if vg:
            n = sum(1 for v in b.data.vertices if any(e.group == vg.index and e.weight > 0.01 for e in v.groups))
            print("GROUPN", g, n)

# ---- v2: island / material / group inventory of every mesh (read-only)
if "--detail" in __import__("sys").argv:
    import bmesh
    import numpy as np
    for o in meshes:
        me = o.data
        print("DETAIL", o.name, "mats", [m.name if m else None for m in me.materials])
        for mi in range(len(me.materials)):
            print("  mat", mi, "tris", sum(len(p.vertices) - 2 for p in me.polygons if p.material_index == mi))
        bm = bmesh.new()
        bm.from_mesh(me)
        seen = set()
        for f in bm.faces:
            if f.index in seen:
                continue
            st, comp = [f], []
            seen.add(f.index)
            while st:
                x = st.pop()
                comp.append(x)
                for e in x.edges:
                    for g in e.link_faces:
                        if g.index not in seen:
                            seen.add(g.index)
                            st.append(g)
            a = np.array([tuple(v.co) for ff in comp for v in ff.verts])
            print("  island faces", len(comp), "mats", sorted(set(ff.material_index for ff in comp)),
                  "bbox", a.min(0).round(3), a.max(0).round(3))
        bm.free()
        for g in o.vertex_groups:
            n = sum(1 for v in me.vertices if any(x.group == g.index and x.weight > 0.01 for x in v.groups))
            if not g.name.startswith(("joint-", "helper-")):
                print("  grp", g.name, n)
        print("  attrs", [(a.name, a.domain) for a in me.attributes])

# ---- v2 debug: re-run the silhouette Hausdorff on a saved overlay PNG (R = dense, G = low)
if "--sil" in __import__("sys").argv:
    import sys
    import numpy as np
    path = sys.argv[sys.argv.index("--sil") + 1]
    im = bpy.data.images.load(path)
    W, H = im.size
    px = np.empty(W * H * 4, dtype=np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(H, W, 4)
    ma, mb = px[:, :, 0] > 0.5, px[:, :, 1] > 0.5
    print("SIL mask sizes", W, H, ma.sum(), mb.sum())
    def fill_rows(m):
        any_ = m.any(axis=1)
        first = np.argmax(m, axis=1)
        last = m.shape[1] - 1 - np.argmax(m[:, ::-1], axis=1)
        cols = np.arange(m.shape[1])[None, :]
        return (cols >= first[:, None]) & (cols <= last[:, None]) & any_[:, None]
    def contour(m):
        m = fill_rows(m)
        e = m.copy()
        e[1:-1, 1:-1] = m[1:-1, 1:-1] & ~(m[:-2, 1:-1] & m[2:, 1:-1] & m[1:-1, :-2] & m[1:-1, 2:])
        e[0, :] = e[-1, :] = e[:, 0] = e[:, -1] = False
        ys, xs = np.nonzero(e)
        return np.stack([xs, ys], axis=1).astype(float)
    A, B = contour(ma), contour(mb)
    print("SIL contour pts", len(A), len(B))
    for X, Y, nm in ((A, B, "dense->low"), (B, A, "low->dense")):
        worst = 0
        for i in range(0, len(X), 500):
            d = np.sqrt(((X[i:i + 500, None, :] - Y[None, :, :]) ** 2).sum(axis=2)).min(axis=1)
            k = int(np.argmax(d))
            if d[k] > worst:
                worst, wp = d[k], X[i + k]
        print("SIL", nm, "worst px", worst, "at", wp, "= mm", worst * 0.25)


# ---- E1 v3: MPFB target calibration probe (read-only): python warrior_inspect.py -- --targets
if "--targets" in __import__("sys").argv:
    import gzip
    import os
    import numpy as np
    tdir = os.path.expanduser("~/.config/blender/5.1/extensions/user_default/mpfb/data/targets")
    o = bpy.data.objects.get("face_m000") or max(meshes, key=lambda x: len(x.data.vertices))
    kb = o.data.shape_keys.key_blocks
    print("PROBE obj", o.name, "verts", len(o.data.vertices), "scale", tuple(o.scale), "keys", len(kb))
    print("PROBE nonzero", [(k.name, round(k.value, 3)) for k in kb if abs(k.value) > 1e-6][:80])
    print("PROBE names", [k.name for k in kb][:140])
    base = np.array([tuple(d.co) for d in kb[0].data])
    found = {}
    for r, ds, fs in os.walk(tdir):
        for f in fs:
            if f.endswith(".target.gz"):
                found[f[:-10]] = os.path.join(r, f)
    print("PROBE targets found", len(found))
    for k in kb[1:]:
        stem = k.name.replace("_", "-")
        path = found.get(k.name) or found.get(stem)
        if path is None:
            for t in found:
                if t in k.name or k.name in t:
                    path = found[t]
                    break
        if path is None:
            continue
        T = []
        for line in gzip.open(path, "rt"):
            p = line.split()
            if len(p) == 4 and not line.startswith("#"):
                T.append((int(p[0]), float(p[1]), float(p[2]), float(p[3])))
        T = np.array(T)
        idx = T[:, 0].astype(int)
        cur = np.array([tuple(d.co) for d in k.data])
        D = (cur - base)[idx] / max(abs(k.value), 1e-9)
        # fit D = A @ t for the best axis permutation / sign / scale
        best = None
        import itertools
        for perm in itertools.permutations(range(3)):
            for sg in itertools.product((-1, 1), repeat=3):
                M = T[:, 1:4][:, list(perm)] * np.array(sg)
                s_ = float((M * D).sum() / max((M * M).sum(), 1e-12))
                err = float(np.abs(D - M * s_).max())
                if best is None or err < best[0]:
                    best = (err, perm, sg, s_)
        print("PROBE key", k.name, "val", round(k.value, 3), "n", len(T), "best fit err %.6f perm %s sign %s scale %.5f" % best, "|D|max %.5f" % np.abs(D).max(), path.split("targets/")[1])

# ---- E1 v3: hair object probe (read-only): python warrior_inspect.py -- --hair
if "--hair" in __import__("sys").argv:
    import numpy as np
    h = bpy.data.objects["warrior_hair"]
    me = h.data
    lay = np.empty(len(me.polygons), dtype=np.int32)
    me.attributes["hair_layer"].data.foreach_get("value", lay)
    P = np.array([tuple(v.co) for v in me.vertices])
    print("HAIR mats", [(m.name, [(n.name, getattr(n.image, "name", None) if hasattr(n, "image") else None) for n in m.node_tree.nodes if n.type == "TEX_IMAGE"]) for m in me.materials])
    for l in sorted(set(lay.tolist())):
        vs = sorted({v for p, ll in zip(me.polygons, lay) if ll == l for v in p.vertices})
        Q = P[vs]
        mi = sorted({p.material_index for p, ll in zip(me.polygons, lay) if ll == l})
        print("HAIR layer", l, "polys", int((lay == l).sum()), "mat", mi, "bbox min", np.round(Q.min(axis=0), 3), "max", np.round(Q.max(axis=0), 3))
    img = bpy.data.images.get("warrior_hair_cap_e1v3_castano_claro")
    if img is not None:
        px = np.empty(img.size[0] * img.size[1] * 4, dtype=np.float32)
        img.pixels.foreach_get(px)
        a = px.reshape(-1, 4)[:, 3]
        print("HAIR cap image", img.size[:], "alpha>0.5 fraction", float((a > 0.5).mean()), "alpha_mode", img.alpha_mode, "colorspace", img.colorspace_settings.name)
    uv = np.empty(len(me.loops) * 2, dtype=np.float32)
    me.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    li = [i for p, ll in zip(me.polygons, lay) if ll == 0 for i in p.loop_indices]
    print("HAIR cap uv range", uv[li].min(axis=0), uv[li].max(axis=0))

if "--hair" in __import__("sys").argv:
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    d = bpy.data.objects["warrior_face_dense_ref"]
    Pd = np.array([tuple(v.co) for v in d.data.vertices])
    bvh = BVHTree.FromPolygons([tuple(v) for v in Pd], [tuple(p.vertices) for p in d.data.polygons])
    vs = sorted({v for p, ll in zip(me.polygons, lay) if ll == 0 for v in p.vertices})
    sg, dist = [], []
    for v in vs:
        loc, nn, _, dd = bvh.find_nearest(Vector(P[v]))
        sg.append(float((Vector(P[v]) - loc).dot(nn)))
        dist.append(dd)
    sg = np.array(sg)
    print("HAIR cap vs dense: signed offset along the dense face normal mm: min %.1f mean %.1f max %.1f; verts below surface: %d of %d" % (sg.min() * 1000, sg.mean() * 1000, sg.max() * 1000, int((sg < 0).sum()), len(sg)))
    f = next((o for o in bpy.data.objects if o.name == "warrior_face_5000_b"), None)
    if f is None:
        raise SystemExit(0)
    Pf = np.array([tuple(v.co) for v in f.data.vertices])
    bf = BVHTree.FromPolygons([tuple(v) for v in Pf], [tuple(p.vertices) for p in f.data.polygons if p.material_index == 0])
    sg2 = []
    for v in vs:
        loc, nn, _, dd = bf.find_nearest(Vector(P[v]))
        sg2.append(float((Vector(P[v]) - loc).dot(nn)))
    sg2 = np.array(sg2)
    print("HAIR cap vs low face b: signed offset mm: min %.1f mean %.1f max %.1f; below: %d" % (sg2.min() * 1000, sg2.mean() * 1000, sg2.max() * 1000, int((sg2 < 0).sum())))

if "--hair" in __import__("sys").argv:
    c = Vector((0.0, -0.06, 1.68))
    rad = []
    for v in vs:
        loc, nn, _, dd = bvh.find_nearest(Vector(P[v]))
        rad.append(((Vector(P[v]) - c).length - (loc - c).length) * 1000)
    rad = np.array(rad)
    print("HAIR cap radial offset vs dense (mm, + = farther from head centre = OUTSIDE): min %.1f mean %.1f max %.1f; inside count %d of %d" % (rad.min(), rad.mean(), rad.max(), int((rad < -0.2).sum()), len(rad)))
    top = [v for v in vs if P[v][2] > 1.78]
    print("HAIR cap top verts (z>1.78): %d, radial offsets %s" % (len(top), np.round(np.array([((Vector(P[v]) - c).length - (bvh.find_nearest(Vector(P[v]))[0] - c).length) * 1000 for v in top]), 1)[:20]))

# ---- E1 v4: candidate listing (read-only): python warrior_inspect.py -- --candidates
if "--candidates" in __import__("sys").argv:
    import numpy as np
    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        W = np.array([tuple(o.matrix_world @ v.co) for v in o.data.vertices])
        sk = len(o.data.shape_keys.key_blocks) if o.data.shape_keys else 0
        print("CAND", o.name, "parent", o.parent.name if o.parent else None, "loc", tuple(round(x, 3) for x in o.location), "scale", tuple(round(x, 3) for x in o.scale),
              "verts", len(o.data.vertices), "sk", sk, "bbox min", np.round(W.min(axis=0), 3), "max", np.round(W.max(axis=0), 3), "height %.3f" % (W[:, 2].max() - W[:, 2].min()),
              "vis", not o.hide_viewport, not o.hide_render, "groups", len(o.vertex_groups))
    print("CAND collections", [(c.name, [x.name for x in c.objects]) for c in bpy.data.collections])

if "--human" in __import__("sys").argv:
    import numpy as np, collections
    o = bpy.data.objects["Human.001"]
    print("HUM mods", [(m.type, m.name, getattr(m, "object", None) and m.object.name) for m in o.modifiers])
    print("HUM matrix_world", [tuple(round(x, 3) for x in r) for r in o.matrix_world])
    rig = bpy.data.objects.get("Human.001.rig")
    if rig:
        print("HUM rig loc", tuple(rig.location), "rot", tuple(rig.rotation_euler), "scale", tuple(rig.scale), "bones", len(rig.data.bones),
              "posed bones", sum(1 for b in rig.pose.bones if any(abs(x) > 1e-5 for x in (*b.location, *(b.rotation_quaternion[i] - (1 if i == 0 else 0) for i in range(4)), *(b.scale[i] - 1 for i in range(3))))),
              "pose_position", rig.data.pose_position)
    kb = o.data.shape_keys.key_blocks
    print("HUM nonzero keys", [(k.name, round(k.value, 3)) for k in kb if abs(k.value) > 1e-6][:90])
    print("HUM groups", [g.name for g in o.vertex_groups if not g.name.startswith(("helper-", "joint-"))][:60])
    print("HUM mats", [(m.name if m else None) for m in o.data.materials], collections.Counter(p.material_index for p in o.data.polygons))
    print("HUM images", [(i.name, i.filepath, tuple(i.size), i.colorspace_settings.name, bool(i.packed_file)) for i in bpy.data.images])
    print("HUM uv", [u.name for u in o.data.uv_layers], "attrs", [(a.name, a.domain, a.data_type) for a in o.data.attributes if not a.name.startswith(".")])
    dg = bpy.context.evaluated_depsgraph_get()
    ev = o.evaluated_get(dg)
    me = ev.to_mesh()
    P = np.array([tuple(o.matrix_world @ v.co) for v in me.vertices])
    gi = o.vertex_groups.get("body")
    print("HUM evaluated verts", len(P), "bbox min", np.round(P.min(axis=0), 3), "max", np.round(P.max(axis=0), 3))
    if gi:
        sel = [v.index for v in o.data.vertices if any(g.group == gi.index and g.weight > 0 for g in v.groups)]
        Q = P[sel]
        print("HUM body group verts", len(sel), "height %.3f" % (Q[:, 2].max() - Q[:, 2].min()), "z", round(Q[:, 2].min(), 3), round(Q[:, 2].max(), 3), "x range", round(Q[:, 0].min(), 3), round(Q[:, 0].max(), 3))
    ev.to_mesh_clear()

if "--human2" in __import__("sys").argv:
    import numpy as np
    o = bpy.data.objects["Human.001"]
    rig = bpy.data.objects["Human.001.rig"]
    bones = {b.name for b in rig.data.bones}
    gs = [g for g in o.vertex_groups if g.name not in bones]
    cnt = {g.name: 0 for g in gs}
    for v in o.data.vertices:
        for e in v.groups:
            n = o.vertex_groups[e.group].name
            if n in cnt and e.weight > 0.01:
                cnt[n] += 1
    print("HUM2 nonbone groups", cnt)
    print("HUM2 eye-ish bones", [b for b in bones if "eye" in b.lower() or "head" in b.lower()][:12])
    print("HUM2 other objects", [(x.name, x.type) for x in bpy.data.objects])
    # eyeball candidates: verts in group 'body' near head z 1.6-1.7 whose normals ... just list head-region vertex count by group membership
    dg = bpy.context.evaluated_depsgraph_get()
    ev = o.evaluated_get(dg); me = ev.to_mesh()
    P = np.array([tuple(v.co) for v in me.vertices])      # object-local evaluated (armature applied)
    print("HUM2 local evaluated bbox", np.round(P.min(axis=0), 3), np.round(P.max(axis=0), 3), "n", len(P))
    ev.to_mesh_clear()
    # same on the base (shape keys only, no armature)
    base = np.array([tuple(d.co) for d in o.data.vertices])
    print("HUM2 raw vertices bbox", np.round(base.min(axis=0), 3), np.round(base.max(axis=0), 3))

if "--eyes" in __import__("sys").argv:
    import numpy as np
    o = bpy.data.objects.get("face_m000") or bpy.data.objects["Human.001"]
    dg = bpy.context.evaluated_depsgraph_get()
    ev = o.evaluated_get(dg); me = ev.to_mesh()
    P = np.array([tuple(o.matrix_world @ v.co) for v in me.vertices])
    def grp(name):
        g = o.vertex_groups.get(name)
        if g is None: return None
        idx = [v.index for v in o.data.vertices if any(e.group == g.index and e.weight > 0.01 for e in v.groups)]
        return P[idx] if len(P) == len(o.data.vertices) else None
    for n in ("joint-l-eye", "joint-r-eye", "helper-l-eye", "helper-r-eye", "joint-head", "joint-jaw"):
        Q = grp(n)
        print("EYES", o.name, n, None if Q is None else np.round(Q.mean(axis=0), 4), None if Q is None else len(Q))
    eye = sorted({v for p in me.polygons if p.material_index == 1 for v in p.vertices})
    if eye:
        E = P[eye]; print("EYES v1 eyeball verts", len(E), "L", np.round(E[E[:, 0] > 0].mean(axis=0), 4), "R", np.round(E[E[:, 0] < 0].mean(axis=0), 4))
    print("EYES evaluated vs data verts", len(P), len(o.data.vertices))
    ev.to_mesh_clear()
