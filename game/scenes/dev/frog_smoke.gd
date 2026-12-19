extends Node
## Headless smoke for the frog mob: instantiates frog.tscn in a tree and drives it
## through its real code paths (hop / attack / hit / death), printing the current clip.
##   godot --headless --path game res://scenes/dev/frog_smoke.tscn

const STUB_SRC := "extends CharacterBody3D\nvar hp := 100.0\nfunc take_damage(a, _b = null, _c = null, _d = null, _e = null) -> void:\n\thp -= a\n\tprint('   [target hurt] hp=', hp)\n"


func _clip(frog: Node) -> String:
	return "%s (playing=%s, anim_len=%.2f)" % [frog._anim.current_clip(), frog._anim.player().is_playing(), frog._anim.current_length()]


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _make_frog(world: Node, target: Node3D, force_roll: float):
	var frog = load("res://scenes/enemy/frog.tscn").instantiate()
	frog.position = Vector3(0, 0.05, 0)
	world.add_child(frog)
	await get_tree().process_frame
	await get_tree().process_frame
	frog.target = target
	return frog


func _ready() -> void:
	var world := Node3D.new()
	add_child(world)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(20, 0.4, 20)
	cs.shape = bs
	cs.position.y = -0.2
	floor_body.add_child(cs)
	world.add_child(floor_body)

	var stub_script := GDScript.new()
	stub_script.source_code = STUB_SRC
	stub_script.reload()
	var target := CharacterBody3D.new()
	target.set_script(stub_script)
	target.position = Vector3(0, 0, -4)   # straight ahead along -Z
	world.add_child(target)

	var frog = await _make_frog(world, target, 1.0)
	await _frames(5)
	print("hop_interval=", frog.hop_interval, "  model scale=", frog._model.scale, "  frog scale=", frog.scale)
	print("after spawn            : ", _clip(frog))
	# Facing: jaw bone world position must lie toward the target (-Z), i.e. in front of the root.
	var skel: Skeleton3D = frog._model.find_children("*", "Skeleton3D", true, false)[0]
	var jaw_g: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("jaw")).origin
	var root_g: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("root")).origin
	print("facing: jaw.z - root.z = %.3f (negative = snout toward -Z = look_at forward)" % (jaw_g.z - root_g.z))
	# AABB of all meshes in frog-local space (feet on the ground?)
	var lo := 1e9
	var hi := -1e9
	for mi: MeshInstance3D in frog._model.find_children("*", "MeshInstance3D", true, false):
		var bb: AABB = mi.global_transform * mi.get_aabb()
		lo = min(lo, bb.position.y - frog.global_position.y)
		hi = max(hi, bb.end.y - frog.global_position.y)
	print("model local y range: %.3f .. %.3f" % [lo, hi])

	# --- hop: provoke so it chases; the hop timer starts at hop_interval (2.0 s)
	frog.is_provoked = true
	frog.aggression = frog.AggressionType.AGGRESSIVE
	frog._hop_timer = 0.0
	await _frames(3)
	print("hop triggered          : ", _clip(frog), " vel=", frog.velocity)
	await _frames(70)
	print("hop clip finished      : ", _clip(frog))

	# --- attack: through the real perform_attack
	frog.can_attack = true
	frog.perform_attack()
	await _frames(2)
	print("perform_attack         : ", _clip(frog))
	await _frames(40)
	print("after eat              : ", _clip(frog))

	# --- hit through the real take_damage
	frog.take_damage(5.0)
	await _frames(2)
	print("take_damage (hit)      : ", _clip(frog))
	var tracks_hit := 0
	for i in frog._anim.player().get_animation("hit").get_track_count():
		if frog._anim.player().get_animation("hit").track_get_type(i) == Animation.TYPE_BLEND_SHAPE:
			tracks_hit += 1
	print("   blend-shape tracks merged into hit: ", tracks_hit)
	await _frames(30)
	print("after hit              : ", _clip(frog))

	# --- death: both variants through die() (forced rolls via the animator's chance)
	for variant in [["death_a (chance 0.0)", 0.0], ["death_b (chance 1.0)", 1.0]]:
		var f2 = await _make_frog(world, target, 1.0)
		f2._anim.death_b_chance = variant[1]
		f2.health = 1.0
		f2.take_damage(50.0)
		await _frames(3)
		print("kill -> ", variant[0], ": ", _clip(f2), " is_dead=", f2.is_dead, " hold=", f2._death_anim_hold())
		await _frames(50)
		print("   still:   ", _clip(f2))
		f2.queue_free()
	get_tree().quit()
