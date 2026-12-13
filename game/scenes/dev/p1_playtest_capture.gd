extends Node3D
## Ground-level review shots of floor1_prairie for several seeds in ONE Godot process.
## Run: xvfb-run -a godot --path game res://scenes/dev/p1_playtest_capture.tscn -- --seeds=58,23,11 --out=/abs/dir --tag=after
## Per seed: wall (looking at the border wall), horizon (looking inward/along), up (ceiling),
## water (looking at the oasis from the bank), tree (trees at distance).

const LEVEL := preload("res://scenes/levels/floor1_prairie.tscn")
const W := 960
const H := 540

var _seeds: Array[int] = []
var _out: String = "user://"
var _tag: String = "shot"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			for t in a.get_slice("=", 1).split(","):
				_seeds.append(int(t))
		elif a.begins_with("--out="):
			_out = a.get_slice("=", 1).rstrip("/") + "/"
		elif a.begins_with("--tag="):
			_tag = a.get_slice("=", 1)
	if _seeds.is_empty():
		_seeds.append(58)
	get_window().size = Vector2i(W, H)
	for sd in _seeds:
		await _shoot(sd)
	get_tree().quit()


func _snap(cam: Camera3D, name: String, seed_val: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_jpg(_out + "p1_playtest_fix_%s_%s_%d.jpg" % [_tag, name, seed_val], 0.85)


func _shoot(seed_val: int) -> void:
	print("[p1cap] seed=", seed_val)
	var lvl: Node3D = LEVEL.instantiate()
	lvl.set("world_seed", seed_val)
	add_child(lvl)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	_disable_cams(get_tree().root)
	var p1: Dictionary = lvl.get("_p1")
	var anchor: Vector3 = lvl.get("_entrance_anchor")
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 3000.0
	cam.near = 0.1
	add_child(cam)
	cam.current = true

	# Wall: stand at ~80 m from the wall along the entrance bearing, look outward.
	var ang: float = atan2(anchor.z, anchor.x)
	var wr: float = float(lvl.call("_wall_radius_at", ang))
	var d_wall := wr - 60.0
	var wx := cos(ang) * d_wall
	var wz := sin(ang) * d_wall
	var wy: float = float(lvl.call("get_terrain_height", wx, wz)) + 1.7
	cam.global_position = Vector3(wx, wy, wz)
	cam.look_at(Vector3(cos(ang) * wr, wy + 6.0, sin(ang) * wr), Vector3.UP)
	await _snap(cam, "wall", seed_val)

	# Wall very close (30 m): reads as a wall?
	d_wall = wr - 25.0
	wx = cos(ang) * d_wall
	wz = sin(ang) * d_wall
	wy = float(lvl.call("get_terrain_height", wx, wz)) + 1.7
	cam.global_position = Vector3(wx, wy, wz)
	cam.look_at(Vector3(cos(ang) * wr, wy + 8.0, sin(ang) * wr), Vector3.UP)
	await _snap(cam, "wallclose", seed_val)

	# Horizon: same spot, looking back inward and slightly across.
	cam.look_at(Vector3(-cos(ang) * 200.0, wy + 2.0, -sin(ang) * 200.0), Vector3.UP)
	await _snap(cam, "horizon", seed_val)

	# Up: ceiling from the map centre.
	var cy: float = float(lvl.call("get_terrain_height", 0.0, 0.0)) + 1.7
	cam.global_position = Vector3(0, cy, 0)
	cam.look_at(Vector3(40.0, cy + 60.0, 30.0), Vector3.UP)
	await _snap(cam, "up", seed_val)

	# Pillars + crystal ceiling: horizontal view from near a pillar if any.
	cam.global_position = Vector3(0, cy, 0)
	cam.look_at(Vector3(120.0, cy + 25.0, 0.0), Vector3.UP)
	await _snap(cam, "mid", seed_val)

	# Oasis from the bank.
	if p1.get("oasis") != null:
		var o: Vector2 = p1["oasis"]
		var from2: Vector2 = o - o.normalized() * 45.0
		var fy: float = float(lvl.call("get_terrain_height", from2.x, from2.y)) + 1.7
		cam.global_position = Vector3(from2.x, fy, from2.y)
		cam.look_at(Vector3(o.x, fy - 1.5, o.y), Vector3.UP)
		await _snap(cam, "oasis", seed_val)
		var oy: float = float(lvl.call("get_terrain_height", o.x, o.y))
		cam.global_position = Vector3(o.x, oy + 48.0, o.y + 0.5)
		cam.look_at(Vector3(o.x, oy, o.y), Vector3.UP)
		var pw: Node = lvl.get_node_or_null("PondWater")
		print("[p1cap] PondWater=", pw, " aabb=", (pw as MeshInstance3D).get_aabb() if pw is MeshInstance3D else "n/a", " pos=", (pw as Node3D).global_position if pw is Node3D else "", " oasis=", o)
		print("[p1cap] oasis depth@centre=", lvl.call("water_depth_at", Vector3(o.x, 0, o.y)), " depth@12m=", lvl.call("water_depth_at", Vector3(o.x + 12.0, 0, o.y)))
		await _snap(cam, "oasishigh", seed_val)
		# Ground close-up looking down at grass/ground
		var g2: Vector2 = o + Vector2(70.0, 30.0)
		var gy: float = float(lvl.call("get_terrain_height", g2.x, g2.y)) + 1.7
		cam.global_position = Vector3(g2.x, gy, g2.y)
		cam.look_at(Vector3(g2.x + 20.0, gy - 1.2, g2.y + 10.0), Vector3.UP)
		await _snap(cam, "ground", seed_val)

	cam.queue_free()
	remove_child(lvl)
	lvl.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _disable_cams(node: Node) -> void:
	if node is Camera3D:
		(node as Camera3D).current = false
	for child in node.get_children():
		_disable_cams(child)
