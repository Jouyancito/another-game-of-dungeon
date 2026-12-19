extends GutTest
## Regression gate for Joan's floor-1 playtest of 2026-11-28 (game/docs/p1_playtest_2026-11-28.md).
## Shrubs/trees must never grow in a river bed or the oasis basin; the frog spawns only at the pond (back since 2026-12-19, bespoke model);
## the wall reaches the roof; far trees exist; water_depth_at() is the contract swimming relies on.

const LEVEL := preload("res://scenes/levels/floor1_prairie.tscn")
const SEEDS: Array[int] = [58, 23]

var _level: Node3D


func _make(seed_val: int) -> void:
	_level = LEVEL.instantiate()
	_level.set("world_seed", seed_val)
	_level.set("active_layers", {
		"terrain": true, "pois": true, "vegetation": true, "border": true, "crystals": true,
		"streams": true, "player": false, "enemies": false, "hud": false, "grass": false,
	})
	_level.set("skip_game_ui", true)
	add_child_autofree(_level)
	for _i in range(5):
		await get_tree().process_frame


func test_no_scatter_inside_river_beds_or_oasis() -> void:
	for sd in SEEDS:
		await _make(sd)
		var container: Node = _level.get_node("VegetationScatter")
		assert_gt(container.get_child_count(), 50, "seed %d scatter exists (control probe)" % sd)
		var bad: int = 0
		var checked: int = 0
		for n in container.get_children():
			var n3 := n as Node3D
			if n3 == null or not n3.is_in_group("grounded"):
				continue
			checked += 1
			var p: Vector3 = n3.global_position
			if _level.call("_in_water_zone", p.x, p.z, 0.0):
				bad += 1
		assert_gt(checked, 50, "seed %d checked plants (control)" % sd)
		assert_eq(bad, 0, "seed %d: %d scatter instances sit inside a river bed / the oasis" % [sd, bad])
		_level.queue_free()
		await get_tree().process_frame


func test_water_zone_probe_is_not_blind() -> void:
	# Positive control for the test above: the probe must say TRUE at the oasis centre.
	await _make(58)
	var o: Vector2 = _level.get("_p1")["oasis"]
	assert_true(_level.call("_in_water_zone", o.x, o.y, 0.0), "oasis centre is a water zone")
	assert_gt(float(_level.call("water_depth_at", Vector3(o.x, 0.0, o.y))), 1.0, "oasis centre is deep")
	assert_true(_level.is_in_group("p1_water"), "level provides the water contract group")


func test_frog_spawns_only_at_the_pond() -> void:
	await _make(58)
	var pond_has_frog: bool = false
	for entry in _level.call("_get_poi_spawn_table", "pond"):
		var pond_scene: PackedScene = entry[1]
		if pond_scene != null and pond_scene.resource_path.contains("frog"):
			pond_has_frog = true
	assert_true(pond_has_frog, "pond table has the frog")
	for poi_type in ["camp", "entrance", "ruins", "boss", "giant_tree", "altar", "well", "field"]:
		var table: Array = _level.call("_get_poi_spawn_table", poi_type)
		assert_gt(table.size(), 0, "%s table exists (control)" % poi_type)
		for entry in table:
			var scene: PackedScene = entry[1]
			assert_false(scene != null and scene.resource_path.contains("frog"), "%s table has no frog" % poi_type)


func test_border_wall_reaches_the_roof() -> void:
	await _make(58)
	var checked: int = 0
	for n in _level.get_children():
		if String(n.name).begins_with("BorderWall"):
			var w := n as CSGBox3D
			checked += 1
			assert_gte(w.position.y + w.size.y * 0.5, float(_level.get("CEILING_HEIGHT")) - 0.5, "%s top reaches the roof" % n.name)
	assert_gt(checked, 30, "border wall segments exist (control)")


func test_far_tree_data_is_recorded() -> void:
	# Impostors are baked from the real meshes at runtime and need a renderer (skipped headless);
	# the registry that feeds them must exist either way.
	await _make(58)
	assert_gt((_level.get("_far_trees") as Array).size(), 100, "placed trees are registered for the far LOD")


func test_no_tree_or_shrub_in_the_river_channel() -> void:
	# Round 2: samples EVERY placed scene instance against the river polylines (not only the scatter
	# container): trees must clear the bank band (hw + 4 m), nothing but reeds may sit in the channel.
	for sd in SEEDS:
		await _make(sd)
		var bad_trees: int = 0
		var bad_channel: int = 0
		var trees: int = 0
		var stack: Array[Node] = [_level]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			for c in n.get_children():
				stack.append(c)
			var n3 := n as Node3D
			if n3 == null or n3.scene_file_path == "" or n3.get_parent() == _level:
				continue
			var path: String = n3.scene_file_path
			if not path.contains("/vegetation/"):
				continue
			var p: Vector3 = n3.global_position
			var q: Array = _level.call("_dist_sq_to_streams", p.x, p.z)
			if int(q[1]) < 0:
				continue
			var margin: float = sqrt(float(q[0])) - float(_level.call("_stream_hw_at", p.x, p.z))
			if path.contains("env_tree_"):
				trees += 1
				if margin < 4.0:
					bad_trees += 1
			elif margin < 0.0:
				bad_channel += 1
		assert_gt(trees, 100, "seed %d trees sampled (control)" % sd)
		assert_eq(bad_trees, 0, "seed %d: trees closer than 4 m to a river channel" % sd)
		assert_eq(bad_channel, 0, "seed %d: vegetation inside a channel" % sd)
		_level.queue_free()
		await get_tree().process_frame


func test_no_static_cc0_props_in_the_scene() -> void:
	# The old hand-placed Vegetation / Rocks / Outpost nodes (CC0 packs) sat under the terrain.
	await _make(58)
	for nm in ["Vegetation", "Rocks", "Outpost"]:
		assert_null(_level.get_node_or_null(nm), "%s static prop block is gone" % nm)


func test_pillars_are_irregular_rock() -> void:
	var m: ArrayMesh = P1Pillar.build_mesh(7.0, 60.0, 5)
	var faces: PackedVector3Array = m.get_faces()
	assert_gt(faces.size(), 600, "pillar mesh has faces (control)")
	var rmin: float = 1e9
	var rmax: float = 0.0
	for v in faces:
		if v.y > 20.0 and v.y < 40.0:
			var r: float = Vector2(v.x, v.z).length()
			rmin = minf(rmin, r)
			rmax = maxf(rmax, r)
	assert_gt(rmax - rmin, 1.2, "shaft radius varies (not a clean cylinder)")
