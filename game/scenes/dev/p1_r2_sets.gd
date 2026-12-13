extends Node3D
## Round-2 focused capture sets (one small setup per item, NOT the whole map x 3 seeds).
##   --set=river   terrain + rivers + vegetation only; one river reach, ground level + aerial
##   --set=oasis   same layers; the oasis from the bank and from above
##   --set=ground  same layers; dry zone vs wet zone close views
##   --set=sky     terrain + pillars + crystals + ceiling only; ceiling crystals + a pillar
##   --set=tree    standalone: one tree species, real mesh vs baked impostor at 10/60/110/160 m
##   --set=full    the whole level once (seed given) for the final regression look
## xvfb-run -a godot --path game res://scenes/dev/p1_r2_sets.tscn -- --set=river --seed=58 --out=/abs
const LEVEL := preload("res://scenes/levels/floor1_prairie.tscn")
var _set := "river"
var _seed := 58
var _out := "user://"
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--set="): _set = a.get_slice("=", 1)
		elif a.begins_with("--seed="): _seed = int(a.get_slice("=", 1))
		elif a.begins_with("--out="): _out = a.get_slice("=", 1).rstrip("/") + "/"
	get_window().size = Vector2i(960, 540)
	match _set:
		"tree": await _tree_set()
		"sky": await _level_set({"terrain": true, "pois": false, "vegetation": false, "border": true, "pillars": true, "crystals": true, "grass": false, "player": false, "enemies": false, "hud": false}, "sky")
		"full": await _level_set({}, "full")
		"r3": await _level_set({"terrain": true, "pois": true, "vegetation": true, "border": true, "crystals": true, "pillars": true, "grass": true, "player": false, "enemies": false, "hud": false}, "r3")
		_: await _level_set({"terrain": true, "pois": true, "vegetation": true, "border": true, "crystals": false, "pillars": false, "grass": true, "player": false, "enemies": false, "hud": false}, _set)
	get_tree().quit()


func _snap(name: String) -> void:
	for _i in range(4):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_out + ("p1_r3_%s_%d.jpg" % [name, _seed] if _set == "r3" else "p1_r2_%s_%s_%d.jpg" % [_set, name, _seed]), 0.85)


func _look(from: Vector3, to: Vector3, name: String) -> void:
	_cam.global_position = from
	_cam.look_at(to, Vector3.UP)
	await _snap(name)


func _level_set(layers: Dictionary, kind: String) -> void:
	var lvl: Node3D = LEVEL.instantiate()
	lvl.set("world_seed", _seed)
	lvl.set("skip_game_ui", true)
	if not layers.is_empty():
		lvl.set("active_layers", layers)
	add_child(lvl)
	await get_tree().process_frame
	await get_tree().process_frame
	if not bool(lvl.get("far_trees_done")):
		await lvl.far_trees_ready   # impostor bakes
	await get_tree().create_timer(0.5).timeout
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.far = 3000.0
	add_child(_cam)
	_cam.current = true
	var hz := func(x: float, z: float) -> float: return float(lvl.call("get_terrain_height", x, z))
	var p1: Dictionary = lvl.get("_p1")
	match kind:
		"river":
			var polys: Array = lvl.get("_stream_polylines")
			var poly: Array = polys[0]
			var m: Vector2 = poly[int(poly.size() * 0.5)]
			var m2: Vector2 = poly[int(poly.size() * 0.5) + 1]
			var d: Vector2 = (m2 - m).normalized()
			var perp := Vector2(-d.y, d.x)
			var b: Vector2 = m + perp * 11.0 - d * 4.0
			await _look(Vector3(b.x, hz.call(b.x, b.y) + 1.7, b.y), Vector3(m.x, hz.call(m.x, m.y), m.y), "bank")
			var c: Vector2 = m + perp * 3.0
			await _look(Vector3(c.x, hz.call(c.x, c.y) + 2.2, c.y), Vector3(m.x + d.x * 6.0, hz.call(m.x, m.y), m.y + d.y * 6.0), "edge")
			await _look(Vector3(m.x, hz.call(m.x, m.y) + 22.0, m.y + 14.0), Vector3(m.x, hz.call(m.x, m.y), m.y), "aerial")
		"oasis":
			var o: Vector2 = p1["oasis"]
			var f: Vector2 = o - o.normalized() * 24.0
			await _look(Vector3(f.x, hz.call(f.x, f.y) + 2.0, f.y), Vector3(o.x, 2.0, o.y), "shore")
			await _look(Vector3(o.x, hz.call(o.x, o.y) + 48.0, o.y + 0.5), Vector3(o.x, 2.0, o.y), "top")
		"ground":
			var dry := Vector2.ZERO
			var wet := Vector2.ZERO
			var best_d := -1.0
			var best_w := -1.0
			for k in range(400):
				var x: float = randf_range(-200, 200)
				var z: float = randf_range(-200, 200)
				if not bool(lvl.call("_is_inside_border", Vector3(x, 0, z))):
					continue
				var dd: float = float(lvl.call("_dryness_at", x, z))
				var ww: float = float(lvl.call("_wetness_at", x, z))
				if dd > best_d: best_d = dd; dry = Vector2(x, z)
				if ww > best_w and float(lvl.call("water_depth_at", Vector3(x, 0, z))) == 0.0: best_w = ww; wet = Vector2(x, z)
			print("[r2sets] dry=%s (%.2f) wet=%s (%.2f)" % [dry, best_d, wet, best_w])
			await _look(Vector3(dry.x, hz.call(dry.x, dry.y) + 1.7, dry.y), Vector3(dry.x + 15, hz.call(dry.x + 15, dry.y) + 0.5, dry.y + 6), "dry")
			await _look(Vector3(wet.x, hz.call(wet.x, wet.y) + 1.7, wet.y), Vector3(wet.x + 15, hz.call(wet.x + 15, wet.y) + 0.5, wet.y + 6), "wet")
			await _look(Vector3(dry.x, hz.call(dry.x, dry.y) + 25.0, dry.y), Vector3(dry.x + 20, hz.call(dry.x + 20, dry.y + 20), dry.y + 20), "dryhigh")
		"sky":
			var cy: float = hz.call(0.0, 0.0) + 1.7
			await _look(Vector3(0, cy, 0), Vector3(50, cy + 40, 30), "up")
			await _look(Vector3(0, cy, 0), Vector3(120, cy + 22, 0), "mid")
			var ps: Array = []
			for n in lvl.get_children():
				if String(n.name).begins_with("LandmarkPillar"): ps.append(n)
			if not ps.is_empty():
				var pp: Vector3 = (ps[0] as Node3D).global_position
				var off := Vector3(pp.x, 0, pp.z).normalized() * -28.0
				await _look(Vector3(pp.x + off.x, pp.y + 2.0, pp.z + off.z), Vector3(pp.x, pp.y + 14.0, pp.z), "pillar")
				await _look(Vector3(pp.x + off.x, pp.y + 2.0, pp.z + off.z), Vector3(pp.x, pp.y + 44.0, pp.z), "pillar_top")
		"r3":
			var cy3: float = hz.call(0.0, 0.0) + 1.7
			await _look(Vector3(0, cy3, 0), Vector3(0.01, cy3 + 60.0, 0.0), "zenith")
			await _look(Vector3(0, cy3, 0), Vector3(50, cy3 + 40, 30), "up")
			var a3: Vector3 = lvl.get("_entrance_anchor")
			var ang3: float = atan2(a3.z, a3.x)
			var wr3: float = float(lvl.call("_wall_radius_at", ang3))
			var wx3: float = cos(ang3) * (wr3 - 70.0)
			var wz3: float = sin(ang3) * (wr3 - 70.0)
			await _look(Vector3(wx3, hz.call(wx3, wz3) + 1.7, wz3), Vector3(cos(ang3) * wr3, hz.call(wx3, wz3) + 30.0, sin(ang3) * wr3), "wall")
			var gb: Node = lvl.get_node_or_null("GroundCrystalBodies")
			if gb != null and gb.get_child_count() > 0:
				var gp: Vector3 = (gb.get_child(0) as Node3D).position
				var back := Vector3(gp.x, 0, gp.z).normalized()
				var cp := Vector3(gp.x + back.x * 22.0, 0, gp.z + back.z * 22.0)
				cp.y = hz.call(cp.x, cp.z) + 1.7
				await _look(cp, gp + Vector3(0, 2.0, 0), "cluster")
			var hold: Node = lvl.get_node_or_null("CeilingCrystals")
			if hold != null:
				var mmi: MultiMeshInstance3D = hold.get_child(0) as MultiMeshInstance3D
				var tp: Vector3 = mmi.multimesh.get_instance_transform(0).origin
				var fp := Vector3(tp.x - 22.0, hz.call(tp.x - 22.0, tp.z) + 1.7, tp.z)
				await _look(fp, tp, "formation")
			await _look(Vector3(0, cy3, 0), Vector3(120, cy3 + 14, 20), "prairie")
		"full":
			var a: Vector3 = lvl.get("_entrance_anchor")
			var ang: float = atan2(a.z, a.x)
			var wr: float = float(lvl.call("_wall_radius_at", ang))
			var wx: float = cos(ang) * (wr - 70.0)
			var wz: float = sin(ang) * (wr - 70.0)
			await _look(Vector3(wx, hz.call(wx, wz) + 1.7, wz), Vector3(cos(ang) * wr, hz.call(wx, wz) + 5.0, sin(ang) * wr), "wall")
			await _look(Vector3(wx, hz.call(wx, wz) + 1.7, wz), Vector3(-cos(ang) * 200.0, hz.call(wx, wz) + 3.0, -sin(ang) * 200.0), "horizon")
			await _look(Vector3(0, hz.call(0, 0) + 1.7, 0), Vector3(60, hz.call(0, 0) + 45.0, 40), "up")
	lvl.queue_free()


func _tree_set() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.72, 0.8, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.66, 0.77)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.74, 0.8, 0.84)
	env.fog_depth_begin = 45.0
	env.fog_depth_end = 300.0
	env.fog_depth_curve = 1.5
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.9
	sun.light_color = Color(0.99, 0.93, 0.81)
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(800, 800)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.33, 0.45, 0.17)
	ground.material_override = gm
	add_child(ground)
	var scene: PackedScene = load("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_mature_02.glb")
	var baked: Dictionary = await P1TreeImpostor.bake(self, scene)
	print("[r2sets] baked=", not baked.is_empty())
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scenes/levels/p1_far_tree.gdshader") as Shader
	mat.set_shader_parameter("tex", baked.get("tex"))
	for dist in [10.0, 60.0, 105.0, 125.0, 170.0]:
		var real := scene.instantiate() as Node3D
		real.position = Vector3(-7.0 * (dist / 40.0 + 0.6), 0, dist)
		for n in real.find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).visibility_range_end = 140.0
			(n as MeshInstance3D).visibility_range_end_margin = 14.0
			(n as MeshInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(real)
		var bb := MeshInstance3D.new()
		bb.mesh = quad
		bb.material_override = mat
		var sz: float = baked["size"]
		bb.transform = Transform3D(Basis.IDENTITY.scaled(Vector3(sz, sz, sz)), Vector3(7.0 * (dist / 40.0 + 0.6), baked["yoff"], dist))
		add_child(bb)
	_cam = Camera3D.new()
	_cam.fov = 55.0
	_cam.far = 1000.0
	add_child(_cam)
	_cam.current = true
	await _look(Vector3(0, 1.7, 0), Vector3(0, 6, 60), "line")
	await _look(Vector3(0, 1.7, 0), Vector3(0, 6, 110), "mid")
	await _look(Vector3(0, 1.7, 80), Vector3(0, 6, 140), "far")
	_cam.global_position = Vector3(0, 1.7, 0)
	_cam.fov = 20.0
	await _look(Vector3(0, 1.7, 0), Vector3(0, 8, 115), "zoom115")
