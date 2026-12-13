extends Node3D
## Top-down "maquette" screenshots of floor1_prairie, several seeds in ONE Godot process.
##
## Run (always background, never a visible window):
##   xvfb-run -a godot --path game scenes/dev/_topdown_capture.tscn -- --seeds=11,23,37 --out=/abs/dir
##   add --ground to also shoot, per seed, from the end of the entrance trench toward the king.
## No --seeds: one random seed (the old behaviour). No --out: user://.
## Per seed writes topdown_<seed>.png (+ ground_<seed>.png) and layout_<seed>.json with the
## landmark positions (m, x east / z south) so a sheet can overlay them.

const LEVEL := preload("res://scenes/levels/floor1_prairie.tscn")

var _seeds: Array[int] = []
var _out: String = "user://"
var _ground: bool = false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			for t in a.get_slice("=", 1).split(","):
				_seeds.append(int(t))
		elif a.begins_with("--out="):
			_out = a.get_slice("=", 1).rstrip("/") + "/"
		elif a == "--ground":
			_ground = true
	if _seeds.is_empty():
		randomize()
		_seeds.append(randi() % 999999)
	for sd in _seeds:
		await _shoot(sd)
	get_tree().quit()


func _shoot(seed_val: int) -> void:
	print("[topdown] seed=", seed_val)
	var lvl: Node3D = LEVEL.instantiate()
	lvl.set("world_seed", seed_val)
	add_child(lvl)
	# generate() runs synchronously in the floor's _ready; wait for meshes and a real frame.
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	# The floor spawns a player with its own camera: disable every camera, then ours wins.
	_disable_other_cameras(get_tree().root)

	var p1: Dictionary = lvl.get("_p1")
	var anchor: Vector3 = lvl.get("_entrance_anchor")
	var layout := {"seed": seed_val, "entry": [anchor.x, anchor.z]}
	for k in ["king", "oasis", "golem", "bear", "bandits"]:
		if p1.get(k) != null:
			layout[k] = [p1[k].x, p1[k].y]
	var rivers: Array = []
	for poly in lvl.get("_stream_polylines"):
		var pts: Array = []
		for v in poly:
			pts.append([v.x, v.y])
		rivers.append(pts)
	layout["rivers"] = rivers
	layout["rules"] = lvl.call("p1_rule_report")
	# Forest mask (the level's own _forest_at) + how many scattered trees really sit in it.
	var half: float = float(lvl.get("proc_bounds").x) * 0.5
	const MASK_N := 130
	var mask := Image.create(MASK_N, MASK_N, false, Image.FORMAT_RGBA8)
	var forest_cells := 0
	for j in range(MASK_N):
		for i in range(MASK_N):
			var wx: float = -half + (float(i) + 0.5) / MASK_N * half * 2.0
			var wz: float = -half + (float(j) + 0.5) / MASK_N * half * 2.0
			var inside: bool = lvl.call("_forest_at", wx, wz)
			forest_cells += int(inside)
			mask.set_pixel(i, j, Color(0.0, 0.35, 0.0, 0.55) if inside else Color(0, 0, 0, 0))
	mask.save_png(_out + "forest_mask_%d.png" % seed_val)
	var trees_in := 0
	var trees: Array = lvl.get("_tree_positions")
	for tp in trees:
		trees_in += int(lvl.call("_forest_at", tp.x, tp.z))
	layout["trees"] = trees.size()
	layout["trees_in_forest"] = trees_in
	layout["forest_cells"] = forest_cells
	var f := FileAccess.open(_out + "layout_%d.json" % seed_val, FileAccess.WRITE)
	f.store_string(JSON.stringify(layout))
	f.close()

	var bounds: Vector2 = lvl.get("proc_bounds")
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = bounds.x + 20.0
	cam.far = 200.0
	cam.near = 0.1
	add_child(cam)
	# Ceiling rock roof sits at y=68; stay just under it (we look at the cave's INTERIOR).
	cam.global_position = Vector3(0.0, 64.0, 0.0)
	cam.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	cam.current = true
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(_out + "topdown_%d.png" % seed_val)

	if _ground:
		# From where the player steps out of the trench, looking at the king.
		var mouth_x: float = anchor.x + float(lvl.get("ENTRANCE_HALL_LEN")) * 0.5
		var gx: float = mouth_x + float(lvl.get("ENTRANCE_TRENCH_RUN")) + 4.0
		var gy: float = float(lvl.call("get_terrain_height", gx, anchor.z)) + 1.7
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = 75.0
		cam.far = 2000.0
		cam.global_position = Vector3(gx, gy, anchor.z)
		var target := Vector3(p1["king"].x, gy, p1["king"].y)
		cam.look_at(target, Vector3.UP)
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(_out + "ground_%d.png" % seed_val)

		# Close views: the bear's forest and the king's arena, from 30 / 70 m toward the centre.
		for k in ["bear", "king"]:
			if p1.get(k) == null:
				continue
			var tgt: Vector2 = p1[k]
			var dist: float = 30.0 if k == "bear" else 70.0
			var from2: Vector2 = tgt - tgt.normalized() * dist
			var fy: float = float(lvl.call("get_terrain_height", from2.x, from2.y)) + 1.7
			cam.global_position = Vector3(from2.x, fy, from2.y)
			cam.look_at(Vector3(tgt.x, fy + (1.0 if k == "bear" else 4.0), tgt.y), Vector3.UP)
			await get_tree().process_frame
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(_out + "%s_%d.png" % [k, seed_val])

	cam.queue_free()
	remove_child(lvl)
	lvl.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _disable_other_cameras(node: Node) -> void:
	if node is Camera3D:
		(node as Camera3D).current = false
	for child in node.get_children():
		_disable_other_cameras(child)
