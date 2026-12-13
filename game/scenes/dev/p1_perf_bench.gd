extends Node3D
## Moving perf benchmark for floor 1 on the REAL GPU (not xvfb: software GL hides GPU cost).
## Loads a seed, times generate() per step, then flies a camera along a fixed looping path at ground
## height and, in ONE process, runs the same path once per feature toggle (visibility / material swaps).
## Prints "BENCH" lines. Args: --seed=N --secs=N (per config) --only=a,b --out=/abs/file
##
## Run: godot --path game res://scenes/dev/p1_perf_bench.tscn -- --seed=58

const WALK: float = 5.0
const SPRINT: float = 9.0

var _floor: Node3D
var _cam: Camera3D
var _secs: float = 10.0
var _out_path: String = ""
var _lines: PackedStringArray = []
var _t_path: float = 0.0
var _speed: float = WALK
var _samples: PackedFloat32Array = []
var _sum_proc: float = 0.0
var _sum_phys: float = 0.0
var _sum_draw: float = 0.0
var _sum_prim: float = 0.0
var _sum_obj: float = 0.0
var _sum_gpu: float = 0.0
var _sum_cpu: float = 0.0
var _persec: bool = false
var _sec_acc: float = 0.0
var _sec_n: int = 0
var _n: int = 0
var _running: bool = false
var _hidden: Array = []   # [node, was_visible]
var _restore: Array = []  # Callables
var _drive: bool = false
var _wallshot: String = ""
var _player: Node3D = null


func _log(s: String) -> void:
	print(s)
	_lines.append(s)


func _ready() -> void:
	var seed_val: int = 58
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed_val = int(a.split("=", true, 1)[1])
		elif a.begins_with("--secs="):
			_secs = float(a.split("=", true, 1)[1])
		elif a.begins_with("--only="):
			only = a.split("=", true, 1)[1].split(",")
		elif a.begins_with("--wallshot="):
			_wallshot = a.split("=", true, 1)[1]
		elif a == "--persec":
			_persec = true
		elif a == "--drive":
			_drive = true
		elif a.begins_with("--out="):
			_out_path = a.split("=", true, 1)[1]
	var t0: int = Time.get_ticks_usec()
	var scene: PackedScene = load("res://scenes/levels/floor1_prairie.tscn")
	_floor = scene.instantiate()
	_floor.world_seed = seed_val
	var t1: int = Time.get_ticks_usec()
	add_child(_floor)   # _ready -> generate() runs synchronously here
	var t2: int = Time.get_ticks_usec()
	_log("BENCH load_scene_ms=%.0f generate_sync_ms=%.0f" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0])
	var tl: String = ""
	for e in _floor.gen_timings:
		tl += "  %s=%.0f" % [e[0], e[1]]
	_log("BENCH steps_ms:" + tl)
	# wait for async far-tree bake
	var tw: int = Time.get_ticks_usec()
	if not _floor.far_trees_done:
		await _floor.far_trees_ready
	_log("BENCH far_tree_bake_wait_ms=%.0f" % ((Time.get_ticks_usec() - tw) / 1000.0))
	await get_tree().process_frame
	if _drive:
		_player = get_tree().get_first_node_in_group("player") as Node3D
		_log("BENCH drive=true player=%s" % str(_player))
		var tp := Vector3(-80.0, 0.0, 60.0)
		tp.y = _floor.get_terrain_height(tp.x, tp.z) + 1.5
		_player.global_position = tp
		await get_tree().physics_frame
		await get_tree().physics_frame
		var q := PhysicsRayQueryParameters3D.create(_player.global_position + Vector3.UP * 2.0, _player.global_position + Vector3.DOWN * 6.0, 0xFFFFFFFF)
		var hit := _player.get_world_3d().direct_space_state.intersect_ray(q)
		_log("BENCH ray_down hit=%s floor_y=%s pos=%s layer=%d mask=%d" % [str(hit.get("position")), str(_floor._entrance_floor_y), str(_player.global_position), _player.collision_layer, _player.collision_mask])
	else:
		_disable_cams(get_tree().root)
		_cam = Camera3D.new()
		_cam.far = 400.0
		add_child(_cam)
		_cam.current = true
		_cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_log("BENCH renderer=%s adapter=%s" % [RenderingServer.get_video_adapter_name(), DisplayServer.get_name()])

	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_log("BENCH window=%s msaa3d=%d taa=%s scale3d=%.2f" % [str(get_window().size), get_viewport().msaa_3d, str(get_viewport().use_taa), get_viewport().scaling_3d_scale])
	if _wallshot != "":
		await _wall_shots()
		get_tree().quit()
		return
	_probe_info()
	var configs: Array = _configs()
	# warm-up pass: shaders compile / caches fill outside the measurement
	await _run_path("warmup", 10.0, false)
	for c in configs:
		if only.size() > 0 and not (c[0] in only):
			continue
		_apply(c[0])
		await _run_path(c[0], _secs, true)
		_unapply()
	if _out_path != "":
		var f := FileAccess.open(_out_path, FileAccess.WRITE)
		if f:
			f.store_string("\n".join(_lines) + "\n")
	get_tree().quit()


func _probe_info() -> void:
	var counts: Dictionary = {}
	var en: Array = get_tree().get_nodes_in_group("enemies")
	for e in en:
		var k: String = String(e.scene_file_path).get_file()
		counts[k] = int(counts.get(k, 0)) + 1
	_log("BENCH enemies=%d %s" % [en.size(), str(counts)])
	for pass_i in range(2):
		var t: int = Time.get_ticks_usec()
		var acc: float = 0.0
		for i in range(2000):
			acc += _floor.water_depth_at(Vector3(-100.0 + float(i) * 0.1, 0.0, 50.0))
		_log("BENCH water_depth_at pass%d us=%.1f" % [pass_i, (Time.get_ticks_usec() - t) / 2000.0])


func _wall_shots() -> void:
	# Free camera near the border wall at eye height, looking at it from several distances/angles.
	for e in [[40.0, 12.0, 0.0], [130.0, 4.0, 0.0], [220.0, 25.0, 8.0], [300.0, 6.0, 0.0]]:
		var ang: float = e[0]
		var dist: float = e[1]
		var up: float = e[2]
		var r: float = _floor._get_border_radius_at_angle(ang)
		var rad: float = deg_to_rad(ang)
		var pos := Vector3(cos(rad) * (r - dist), 0.0, sin(rad) * (r - dist))
		pos.y = _floor.get_terrain_height(pos.x, pos.z) + 1.7 + up
		_cam.global_position = pos
		var target := Vector3(cos(rad) * (r + 5.0), pos.y + 2.0, sin(rad) * (r + 5.0))
		_cam.look_at(target, Vector3.UP)
		for _i in range(8):
			await get_tree().process_frame
		var img: Image = get_viewport().get_texture().get_image()
		img.save_png("%s/wall_%d_%d.png" % [_wallshot, int(ang), int(dist)])
		print("WALLSHOT ang=%d dist=%d r=%.0f pos=%s" % [ang, dist, r, str(pos.snapped(Vector3.ONE))])


func _disable_cams(n: Node) -> void:
	if n is Camera3D:
		(n as Camera3D).current = false
	for c in n.get_children():
		_disable_cams(c)


func _configs() -> Array:
	return [
		["baseline"], ["baseline2"], ["no_far_trees"], ["no_ceiling_crystals"], ["no_crystal_ceiling"], ["no_pillars"],
		["no_border"], ["no_grass"], ["no_veg"], ["no_streams"], ["std_terrain_mat"], ["no_enemies"],
		["no_shadows"], ["no_fog"], ["no_hud"], ["no_player"],
		["no_far_trees_no_ceil_crystals"], ["enemies_frozen"], ["enemies_hidden"], ["enemies_no_water_probe"],
	]


func _find_prefix(prefix: String) -> Array:
	var out: Array = []
	for n in _floor.find_children(prefix + "*", "Node3D", true, false):
		out.append(n)
	return out


func _hide(nodes: Array) -> void:
	for n in nodes:
		if n is Node3D or n is CanvasItem or n is CanvasLayer:
			_hidden.append([n, n.visible])
			n.visible = false


func _apply(cfg: String) -> void:
	match cfg:
		"no_far_trees": _hide(_find_prefix("FarTrees"))
		"no_ceiling_crystals": _hide(_find_prefix("CeilingCrystals"))
		"no_crystal_ceiling": _hide(_find_prefix("CrystalCeiling"))
		"no_pillars": _hide(_find_prefix("LandmarkPillar"))
		"no_border": _hide(_find_prefix("BorderWall"))
		"no_grass": _hide(_find_prefix("GrassCarpet"))
		"no_veg": _hide(_find_prefix("VegetationScatter"))
		"no_streams":
			_hide(_find_prefix("StreamRibbons")); _hide(_find_prefix("StreamBeds"))
			_hide(_find_prefix("StreamBankProfiles")); _hide(_find_prefix("RiparianBanks"))
		"std_terrain_mat":
			var tm := _floor.find_child("TerrainMesh", true, false) as MeshInstance3D
			if tm:
				var old: Material = tm.material_override
				var old_surf: Material = tm.get_surface_override_material(0) if tm.mesh and tm.mesh.get_surface_count() > 0 else null
				var sm := StandardMaterial3D.new()
				sm.albedo_color = Color(0.3, 0.45, 0.2)
				tm.material_override = sm
				_restore.append(func(): tm.material_override = old)
				_restore.append(func(): if old_surf: tm.set_surface_override_material(0, old_surf))
		"no_enemies":
			for e in get_tree().get_nodes_in_group("enemies"):
				_hidden.append([e, e.visible]); e.visible = false
				var pm: int = e.process_mode
				e.process_mode = Node.PROCESS_MODE_DISABLED
				_restore.append(func(): if is_instance_valid(e): e.process_mode = pm)
		"no_shadows":
			for l in _floor.find_children("*", "DirectionalLight3D", true, false):
				var ll := l as DirectionalLight3D
				var was: bool = ll.shadow_enabled
				ll.shadow_enabled = false
				_restore.append(func(): ll.shadow_enabled = was)
		"no_fog":
			for w in _floor.find_children("*", "WorldEnvironment", true, false):
				var env: Environment = (w as WorldEnvironment).environment
				if env:
					var was2: bool = env.fog_enabled
					var wasv: bool = env.volumetric_fog_enabled
					env.fog_enabled = false
					env.volumetric_fog_enabled = false
					_restore.append(func(): env.fog_enabled = was2; env.volumetric_fog_enabled = wasv)
		"no_hud":
			for h in _floor.find_children("*", "CanvasLayer", true, false):
				_hidden.append([h, h.visible]); h.visible = false
		"no_player":
			for p in get_tree().get_nodes_in_group("player"):
				var pm2: int = p.process_mode
				p.process_mode = Node.PROCESS_MODE_DISABLED
				_restore.append(func(): if is_instance_valid(p): p.process_mode = pm2)
		"enemies_frozen":
			for e in get_tree().get_nodes_in_group("enemies"):
				var pm3: int = e.process_mode
				e.process_mode = Node.PROCESS_MODE_DISABLED
				_restore.append(func(): if is_instance_valid(e): e.process_mode = pm3)
		"enemies_hidden":
			for e in get_tree().get_nodes_in_group("enemies"):
				_hidden.append([e, e.visible]); e.visible = false
		"enemies_no_water_probe":
			for e in get_tree().get_nodes_in_group("enemies"):
				if "submerge_rescue" in e:
					var wasr: bool = e.submerge_rescue
					e.submerge_rescue = false
					_restore.append(func(): if is_instance_valid(e): e.submerge_rescue = wasr)
				e.set_meta("_nowater", true)
		"no_far_trees_no_ceil_crystals":
			_hide(_find_prefix("FarTrees")); _hide(_find_prefix("CeilingCrystals"))


func _unapply() -> void:
	for h in _hidden:
		if is_instance_valid(h[0]):
			h[0].visible = h[1]
	_hidden.clear()
	for r in _restore:
		r.call()
	_restore.clear()


func _drive_player(dt: float) -> void:
	# Real player, real input: hold forward (+sprint in the 2nd half), steer toward a waypoint that
	# first leads out of the entrance hall (east) and then orbits the map at r=90 m.
	Input.action_press("move_forward")
	if _speed == SPRINT:
		Input.action_press("sprint")
	else:
		Input.action_release("sprint")
	var wp: Vector3
	if _t_path < 1.0:
		wp = Vector3(-60.0, 0.0, 85.0)
	else:
		var a: float = _t_path * 0.06
		wp = Vector3(cos(a) * 90.0, 0.0, sin(a) * 90.0)
	var d: Vector3 = wp - _player.global_position
	var want: float = atan2(-d.x, -d.z)
	_player.rotation.y = lerp_angle(_player.rotation.y, want, clampf(dt * 2.0, 0.0, 1.0))


func _path_pos(t: float) -> Array:
	# Loop radius 120 m around the map centre; heading = tangent + slow sweep. Returns [pos, yaw].
	var r: float = 120.0
	var ang: float = t * (_speed / r)
	var x: float = cos(ang) * r
	var z: float = sin(ang) * r
	var yaw: float = -ang - PI * 0.5 + sin(t * 0.7) * 0.8
	return [Vector3(x, 0.0, z), yaw]


func _run_path(label: String, secs: float, record: bool) -> void:
	_t_path = 0.0
	_samples = PackedFloat32Array()
	_sum_gpu = 0.0; _sum_cpu = 0.0; _sum_proc = 0.0; _sum_phys = 0.0; _sum_draw = 0.0; _sum_prim = 0.0; _sum_obj = 0.0; _n = 0
	var elapsed: float = 0.0
	var vp_rid: RID = get_viewport().get_viewport_rid()
	while elapsed < secs:
		await get_tree().process_frame
		var dt: float = get_process_delta_time()
		elapsed += dt
		# first half walk, second half sprint
		_speed = WALK if elapsed < secs * 0.5 else SPRINT
		_t_path += dt
		if _drive:
			_drive_player(dt)
		else:
			var pp: Array = _path_pos(_t_path)
			var p: Vector3 = pp[0]
			var gy: float = _floor.get_terrain_height(p.x, p.z)
			_cam.global_position = Vector3(p.x, gy + 1.7, p.z)
			_cam.rotation = Vector3(-0.05, pp[1], 0.0)
		if record and elapsed > 0.5:
			_samples.append(dt)
			_sum_proc += Performance.get_monitor(Performance.TIME_PROCESS)
			_sum_phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
			_sum_draw += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			_sum_prim += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			_sum_obj += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
			_n += 1
			_sum_gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp_rid)
			_sum_cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp_rid)
			if _persec:
				_sec_acc += dt; _sec_n += 1
				if _sec_acc >= 1.0:
					var near: int = 0
					for e in get_tree().get_nodes_in_group("enemies"):
						if is_instance_valid(e) and _player != null and e.global_position.distance_to(_player.global_position) < 30.0:
							near += 1
					print("SEC %s t=%.0f fps=%.0f pos=%s phys=%.1f near_mobs=%d dbg=%s" % [label, elapsed, float(_sec_n) / _sec_acc, str((_player.global_position if _player else _cam.global_position).snapped(Vector3.ONE)), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, near, (str([_player.velocity, _player.is_dead, _player.is_downed, _player.is_on_floor(), Input.is_action_pressed("move_forward"), _player.is_stunned()]) if _player else "")])
					_sec_acc = 0.0; _sec_n = 0
	if _drive:
		Input.action_release("move_forward")
		Input.action_release("sprint")
	if record and _n > 0:
		var sorted: Array = Array(_samples)
		sorted.sort()
		var total: float = 0.0
		for d in _samples:
			total += d
		var avg_fps: float = float(_n) / total
		var worst1: float = sorted[maxi(int(floor(sorted.size() * 0.99)) - 1, 0)]
		var hitches: int = 0
		for d in _samples:
			if d > 0.033:
				hitches += 1
		_log("BENCH %-30s hitches>33ms=%d fps=%5.1f  p1low_fps=%5.1f  maxdt_ms=%6.1f  gpu_ms=%5.2f rcpu_ms=%5.2f process_ms=%5.2f physics_ms=%5.2f  draws=%5.0f prims=%8.0f objs=%5.0f" % [
			label, hitches, avg_fps, 1.0 / worst1, sorted[sorted.size() - 1] * 1000.0,
			_sum_gpu / _n, _sum_cpu / _n, _sum_proc / _n * 1000.0, _sum_phys / _n * 1000.0, _sum_draw / _n, _sum_prim / _n, _sum_obj / _n])
