extends Node3D
## Hitch probe for floor 1 (Joan: "a veces se laggea"): spikes, not averages. NO warm-up pass - the
## first sight of every material is exactly what we want to catch. Loads the level the way the game
## does (instantiate + add_child), drops the real player, drives it around the map for --secs and
## logs every frame slower than --thr ms with what the engine reported that frame.
## Real display only (GPU cost): godot --path game res://scenes/dev/p1_hitch_probe.tscn -- --seed=58 --secs=45
## Args: --seed=N --secs=N --thr=ms --out=/abs/file --nowarm (skip the level's own warm-up, for A/B)

var _floor: Node3D
var _player: Node3D
var _secs: float = 45.0
var _thr: float = 25.0
var _out: String = ""
var _freeze_only: String = ""
var _combat: bool = false   # teleport next to mobs and attack / cast skills (first-use VFX, audio, drops, spawns)
var _combat_next: float = 2.0
var _combat_n: int = 0
var _fly: bool = false   # detached camera sweeping the whole map (first sight of every material)
var _cam: Camera3D = null
var _nosep: bool = false
var _freeze: bool = false   # bisect: enemies' process disabled
var _lines: PackedStringArray = []
var _t: float = 0.0
var _frame: int = 0
var _spikes: Array = []
var _prev_nodes: int = 0
var _prev_objs: int = 0
var _prev_tex_mem: float = 0.0


func _log(s: String) -> void:
	print(s)
	_lines.append(s)


func _ready() -> void:
	var seed_val: int = 58
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="): seed_val = int(a.get_slice("=", 1))
		elif a.begins_with("--secs="): _secs = float(a.get_slice("=", 1))
		elif a.begins_with("--thr="): _thr = float(a.get_slice("=", 1))
		elif a.begins_with("--out="): _out = a.get_slice("=", 1)
		elif a == "--fly": _fly = true
		elif a == "--combat": _combat = true
		elif a == "--nosep": _nosep = true
		elif a == "--freeze": _freeze = true
		elif a.begins_with("--freeze="): _freeze = true; _freeze_only = a.get_slice("=", 1)
	var scene: PackedScene = load("res://scenes/levels/floor1_prairie.tscn")
	_floor = scene.instantiate()
	_floor.world_seed = seed_val
	var t0: int = Time.get_ticks_usec()
	add_child(_floor)
	_log("HITCH generate_sync_ms=%.0f" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player == null:
		_log("HITCH no player")
		get_tree().quit()
		return
	var tp := Vector3(-60.0, 0.0, 85.0)
	tp.y = _floor.get_terrain_height(tp.x, tp.z) + 1.5
	_player.global_position = tp
	_log("HITCH adapter=%s display=%s" % [RenderingServer.get_video_adapter_name(), DisplayServer.get_name()])
	if not bool(_floor.get("far_trees_done")):
		await _floor.far_trees_ready
	if _fly:
		_cam = Camera3D.new()
		_cam.far = 3000.0
		add_child(_cam)
		_cam.current = true
	if _nosep:
		for e in get_tree().get_nodes_in_group("enemies"):
			e.set("separation_strength", 0.0)
	if _freeze:
		for e in get_tree().get_nodes_in_group("enemies"):
			if _freeze_only == "" or String(e.scene_file_path).contains(_freeze_only):
				e.process_mode = Node.PROCESS_MODE_DISABLED
	_prev_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var counts: Dictionary = {}
	for e in get_tree().get_nodes_in_group("enemies"):
		var k: String = String(e.scene_file_path).get_file()
		counts[k] = int(counts.get(k, 0)) + 1
	_log("HITCH enemies=%s" % str(counts))
	var elapsed: float = 0.0
	var phys_sum: float = 0.0
	var worst: float = 0.0
	var n: int = 0
	var sum: float = 0.0
	while elapsed < _secs:
		await get_tree().process_frame
		var dt: float = get_process_delta_time()
		elapsed += dt
		_t = elapsed
		_frame += 1
		if _fly:
			_fly_step()
		elif _combat:
			_combat_step()
		else:
			_drive(dt)
		sum += dt
		phys_sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		n += 1
		if dt * 1000.0 > _thr:
			_record(dt)
		worst = maxf(worst, dt)
	_log("HITCH done frames=%d avg_fps=%.1f worst_ms=%.1f avg_phys_ms=%.2f spikes_over_%dms=%d" % [n, n / sum, worst * 1000.0, phys_sum / n * 1000.0, int(_thr), _spikes.size()])
	var buckets: Dictionary = {}
	for s in _spikes:
		var k: String = "t<5s" if s["t"] < 5.0 else ("t5-15s" if s["t"] < 15.0 else "t>15s")
		buckets[k] = int(buckets.get(k, 0)) + 1
	_log("HITCH buckets=%s" % str(buckets))
	if _out != "":
		var f := FileAccess.open(_out, FileAccess.WRITE)
		if f:
			f.store_string("\n".join(_lines) + "\n")
	get_tree().quit()


func _record(dt: float) -> void:
	var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var objs: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME))
	var en: int = get_tree().get_nodes_in_group("enemies").size()
	var awake: int = 0
	var chasing: int = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.process_mode != Node.PROCESS_MODE_DISABLED:
			awake += 1
		if e.get("target") != null:
			chasing += 1
	var s := {"t": _t, "ms": dt * 1000.0}
	_spikes.append(s)
	_log("HITCH spike t=%.2f frame=%d ms=%.1f proc=%.1f phys=%.1f draws=%d objs=%d(d%+d) nodes=%d(d%+d) enemies=%d awake=%d targeting=%d hp=%s dead=%s downed=%s scale=%.2f pos=%s" % [
		_t, _frame, dt * 1000.0,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
		objs, objs - _prev_objs, nodes, nodes - _prev_nodes, en, awake, chasing, str(_player.get("current_health")), str(_player.get("is_dead")), str(_player.get("is_downed")), Engine.time_scale, str(_player.global_position.snapped(Vector3.ONE))])
	_prev_nodes = nodes
	_prev_objs = objs


func _drive(dt: float) -> void:
	# Real input: forward + sprint half of the time, steering toward a waypoint that leaves the
	# entrance hall and then orbits the map at r=90 m (same route as p1_perf_bench --drive).
	Input.action_press("move_forward")
	if int(_t / 6.0) % 2 == 1:
		Input.action_press("sprint")
	else:
		Input.action_release("sprint")
	var wp: Vector3
	if _t < 1.0:
		wp = Vector3(-60.0, 0.0, 85.0)
	else:
		var a: float = _t * 0.06
		wp = Vector3(cos(a) * 90.0, 0.0, sin(a) * 90.0)
	var d: Vector3 = wp - _player.global_position
	var want: float = atan2(-d.x, -d.z)
	_player.rotation.y = lerp_angle(_player.rotation.y, want, clampf(dt * 2.0, 0.0, 1.0))


## Spiral from the centre to the wall at ~30 m/s while the view sweeps ground -> horizon -> ceiling,
## so every material (terrain, grass, trees, water, wall, pillars, crystals) is first seen mid-run.
func _fly_step() -> void:
	var u: float = clampf(_t / _secs, 0.0, 1.0)
	var r: float = 25.0 + u * 190.0
	var ang: float = _t * 0.16
	var x: float = cos(ang) * r
	var z: float = sin(ang) * r
	var gy: float = _floor.get_terrain_height(x, z)
	_cam.global_position = Vector3(x, gy + 6.0, z)
	var pitch: float = -0.1 + 0.9 * (0.5 + 0.5 * sin(_t * 0.45))
	_cam.rotation = Vector3(pitch, -ang - PI * 0.5 + sin(_t * 0.3) * 1.2, 0.0)
	# Keep the real player under the camera so mob AI/sleep behave as in play.
	_player.global_position = Vector3(x, gy + 1.5, z)


func _combat_step() -> void:
	if _t < _combat_next:
		return
	_combat_next = _t + 0.6
	_combat_n += 1
	var best: Node3D = null
	var best_d: float = INF
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Node3D
		if en == null or e.get("is_dead") == true or e.process_mode == Node.PROCESS_MODE_DISABLED and _combat_n % 5 != 0:
			continue
		var d: float = en.global_position.distance_squared_to(_player.global_position)
		if d < best_d and d > 0.01:
			best_d = d
			best = en
	if best == null:
		return
	if best_d > 36.0:
		# Walk-in: put the player 2 m from it, looking at it.
		var dirv: Vector3 = (_player.global_position - best.global_position)
		dirv.y = 0.0
		dirv = dirv.normalized() if dirv.length() > 0.01 else Vector3.RIGHT
		_player.global_position = best.global_position + dirv * 2.0 + Vector3.UP * 0.5
	var look: Vector3 = best.global_position
	look.y = _player.global_position.y
	if look.distance_squared_to(_player.global_position) > 0.01:
		_player.look_at(look)
	if _player.has_method("_on_attack_pressed"):
		_player.call("_on_attack_pressed")
	var sk: Variant = _player.get("skills")
	if sk != null and _combat_n % 2 == 0:
		sk.cast_slot((_combat_n / 2) % 4)
