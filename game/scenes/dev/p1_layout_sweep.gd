extends Node
## Evaluates the p1_generacion.md acceptance rules against the REAL Godot layout, N seeds in ONE
## process (no relaunch per seed). Terrain layer on (the entrance anchor snaps to a terrain
## vertex), everything else off, so a seed costs ~1 s.
## Run: xvfb-run -a godot --path game scenes/dev/p1_layout_sweep.tscn -- --from=1 --to=60
## Prints one line per seed and a total; writes user://p1_layout_sweep.json (landmark positions).

const LEVEL := preload("res://scenes/levels/floor1_prairie.tscn")


func _ready() -> void:
	var from_seed := 1
	var to_seed := 60
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from_seed = int(a.get_slice("=", 1))
		elif a.begins_with("--to="):
			to_seed = int(a.get_slice("=", 1))
	var layers := {}
	for k in ["ceiling", "crystals", "pillars", "border", "pois", "vegetation", "grass", "player", "enemies", "hud"]:
		layers[k] = false
	layers["terrain"] = true
	var out := {}
	var fails := {}
	var seeds_failed := 0
	for sd in range(from_seed, to_seed + 1):
		var lvl: Node3D = LEVEL.instantiate()
		lvl.set("world_seed", sd)
		lvl.set("active_layers", layers)
		lvl.set("skip_game_ui", true)
		add_child(lvl)
		var p1: Dictionary = lvl.get("_p1")
		var anchor: Vector3 = lvl.get("_entrance_anchor")
		var m := {"king": p1["king"], "entry": Vector2(anchor.x, anchor.z), "oasis": p1["oasis"],
			"bear": p1.get("bear"), "golem": p1.get("golem"), "bandits": p1.get("bandits")}
		var rep: Dictionary = POISystem.check(m)
		var rr: Dictionary = lvl.call("p1_rule_report")
		rep["ríos llegan al oasis"] = rr["ríos llegan al oasis"]
		# independent biome / terrain checks (not by construction: re-measured here)
		var oasis: Vector2 = m["oasis"]
		var h_oasis: float = lvl.call("get_terrain_height", oasis.x, oasis.y)
		var low := true
		for i in range(12):
			var t := TAU * float(i) / 12.0
			low = low and float(lvl.call("get_terrain_height", oasis.x + 70.0 * cos(t), oasis.y + 70.0 * sin(t))) > h_oasis
		rep["oasis = punto bajo (anillo 70 m)"] = low
		rep["rey y entrada mas altos que oasis"] = float(lvl.call("get_terrain_height", m["king"].x, m["king"].y)) > h_oasis \
			and float(lvl.call("get_terrain_height", m["entry"].x, m["entry"].y)) > h_oasis
		if m["bear"] != null:
			rep["oso en bosque y >=200 m entrada"] = lvl.call("_forest_at", m["bear"].x, m["bear"].y) and m["bear"].distance_to(m["entry"]) >= 200.0
		if m["golem"] != null:
			var clear: bool = not lvl.call("_forest_at", m["golem"].x, m["golem"].y)
			for i in range(16):
				var t := TAU * float(i) / 16.0
				clear = clear and not lvl.call("_forest_at", m["golem"].x + 30.0 * cos(t), m["golem"].y + 30.0 * sin(t))
			rep["golem en claro (30 m)"] = clear
		if m["bandits"] != null:
			var dr: float = sqrt(float(lvl.call("_dist_sq_to_streams", m["bandits"].x, m["bandits"].y)[0]))
			rep["bandidos <=40 m de un rio"] = dr <= 40.0
		var bad: Array = []
		for k in rep:
			if not rep[k]:
				bad.append(k)
				fails[k] = int(fails.get(k, 0)) + 1
		if not bad.is_empty():
			seeds_failed += 1
		print("[p1sweep] seed %d: %s%s" % [sd, "OK" if bad.is_empty() else "FALLA ", ", ".join(PackedStringArray(bad))])
		out[str(sd)] = {"king": [m["king"].x, m["king"].y], "entry": [m["entry"].x, m["entry"].y],
			"oasis": [oasis.x, oasis.y], "bad": bad}
		remove_child(lvl)
		lvl.free()
	print("[p1sweep] TOTAL seeds=%d failed=%d per-rule-failures=%s" % [to_seed - from_seed + 1, seeds_failed, fails])
	var f := FileAccess.open("user://p1_layout_sweep.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("[p1sweep] saved: ", ProjectSettings.globalize_path("user://p1_layout_sweep.json"))
	get_tree().quit()
