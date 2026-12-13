extends Node3D
## Round-2 audit: nodes whose AABB lies fully below the terrain at their position (buried props,
## invisible cost), grouped by source scene, plus frame-time numbers.
## Run: xvfb-run -a godot --path game res://scenes/dev/p1_r2_audit.tscn -- --seeds=58,23,11 [--frames=90]
const LEVEL := preload("res://scenes/levels/floor1_prairie.tscn")
var _seeds: Array[int] = []
var _frames := 90


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			for t in a.get_slice("=", 1).split(","):
				_seeds.append(int(t))
		elif a.begins_with("--frames="):
			_frames = int(a.get_slice("=", 1))
	if _seeds.is_empty():
		_seeds = [58]
	for sd in _seeds:
		await _audit(sd)
	get_tree().quit()


func _src(n: Node) -> String:
	var p: Node = n
	var top: String = ""
	while p != null:
		if p.scene_file_path != "" and p != get_tree().current_scene and not (p.get_parent() == get_tree().current_scene and p.scene_file_path.contains("floor1_prairie")):
			return p.scene_file_path.get_file()
		if p.get_parent() != null and p.get_parent().scene_file_path.contains("floor1_prairie"):
			top = String(p.name).rstrip("0123456789_")
		p = p.get_parent()
	return "(procedural) " + top


func _audit(seed_val: int) -> void:
	var lvl: Node3D = LEVEL.instantiate()
	lvl.set("world_seed", seed_val)
	lvl.set("skip_game_ui", true)
	add_child(lvl)
	await get_tree().process_frame
	if not bool(lvl.get("far_trees_done")):
		await lvl.far_trees_ready
	await get_tree().create_timer(0.5).timeout
	var buried: Dictionary = {}
	var total := 0
	var ent: Vector3 = lvl.get("_entrance_anchor")
	var stack: Array[Node] = [lvl]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var vi := n as GeometryInstance3D
		if vi == null or n.name == "TerrainMesh":
			continue
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		total += 1
		var ab: AABB = mi.global_transform * mi.get_aabb()
		var c: Vector3 = ab.get_center()
		if Vector2(c.x - ent.x, c.z - ent.z).length() < 60.0:
			continue   # the carved entrance hall lives under the surface on purpose
		var h: float = float(lvl.call("get_terrain_height", c.x, c.z))
		if ab.end.y < h - 0.15:
			var k := _src(n)
			buried[k] = int(buried.get(k, 0)) + 1
	print("[r2audit] seed=%d mesh_nodes=%d buried_groups=%s" % [seed_val, total, JSON.stringify(buried)])
	# Frame time: camera at the player's usual spot, N frames.
	var cam := Camera3D.new()
	cam.far = 3000.0
	add_child(cam)
	cam.current = true
	var a2: Vector3 = lvl.get("_entrance_anchor")
	var gy: float = float(lvl.call("get_terrain_height", a2.x + 40.0, a2.z)) + 1.7
	cam.global_position = Vector3(a2.x + 40.0, gy, a2.z)
	cam.look_at(Vector3(0, gy, 0), Vector3.UP)
	for _i in range(20):
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for _i in range(_frames):
		await get_tree().process_frame
	var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0 / float(_frames)
	print("[r2audit] seed=%d frame_ms=%.1f draw_calls=%d primitives=%d objects=%d" % [seed_val, ms,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))])
	cam.queue_free()
	remove_child(lvl)
	lvl.queue_free()
	await get_tree().process_frame
