extends Node3D
## Set probe: terrain + rivers + vegetation only. Reports every placed plant/tree that sits in a
## river channel (nearest-polyline distance < local half-width), grouped by container and species.
## xvfb-run -a godot --path game res://scenes/dev/p1_r2_river_probe.tscn -- --seeds=58,23,11
const LEVEL := preload("res://scenes/levels/floor1_prairie.tscn")


func _ready() -> void:
	var seeds: Array[int] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			for t in a.get_slice("=", 1).split(","):
				seeds.append(int(t))
	if seeds.is_empty():
		seeds = [58]
	for sd in seeds:
		var lvl: Node3D = LEVEL.instantiate()
		lvl.set("world_seed", sd)
		lvl.set("skip_game_ui", true)
		lvl.set("active_layers", {"terrain": true, "pois": true, "vegetation": true, "border": true,
			"crystals": false, "pillars": false, "ceiling": false, "player": false, "enemies": false, "hud": false, "grass": false})
		add_child(lvl)
		await get_tree().process_frame
		await get_tree().process_frame
		var bad: Dictionary = {}
		var total := 0
		var trees_n := 0
		var near1 := 0
		var near3 := 0
		var near_by := {}
		var stack: Array[Node] = [lvl]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			for c in n.get_children():
				stack.append(c)
			var n3 := n as Node3D
			if n3 == null or not (n3.scene_file_path != "" and n3.get_parent() != lvl):
				continue
			if n3.scene_file_path.contains("floor1_prairie") or n3 is CharacterBody3D:
				continue
			total += 1
			var p: Vector3 = n3.global_position
			var q: Array = lvl.call("_dist_sq_to_streams", p.x, p.z)
			var hw: float = float(lvl.call("_stream_hw_at", p.x, p.z))
			var is_tree: bool = n3.scene_file_path.contains("env_tree_")
			if is_tree and int(q[1]) >= 0:
				var mg: float = sqrt(float(q[0])) - hw
				trees_n += 1
				if mg < 1.0: near1 += 1
				if mg < 3.0: near3 += 1
				if mg < 4.0:
					var kk := "%s|%s|m=%.1f" % [n3.get_parent().name, n3.scene_file_path.get_file(), mg]
					near_by[kk] = 1
			if int(q[1]) >= 0 and sqrt(float(q[0])) < hw:
				var key := "%s | %s" % [n3.get_parent().name, n3.scene_file_path.get_file()]
				bad[key] = int(bad.get(key, 0)) + 1
		print("[r2river] seed=%d scene_instances=%d in_channel=%s" % [sd, total, JSON.stringify(bad)])
		print("[r2river] seed=%d trees=%d margin<1m=%d margin<3m=%d by=%s" % [sd, trees_n, near1, near3, JSON.stringify(near_by)])
		remove_child(lvl)
		lvl.queue_free()
		await get_tree().process_frame
	get_tree().quit()
