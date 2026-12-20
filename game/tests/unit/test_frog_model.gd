extends GutTest

# Frog wired to the bespoke GLB (frog_dp_01.glb): clip mapping, death variants,
# hop pacing and the shape-key companion merge.

const FrogScene := preload("res://scenes/enemy/frog.tscn")


func _spawn() -> BaseEnemy:
	var frog: BaseEnemy = FrogScene.instantiate()
	add_child_autofree(frog)
	await get_tree().process_frame
	await get_tree().process_frame
	return frog


func _blend_tracks(anim: Animation) -> int:
	var n := 0
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_BLEND_SHAPE:
			n += 1
	return n


func test_every_required_clip_is_in_the_loaded_scene() -> void:
	var frog: BaseEnemy = await _spawn()
	var player: AnimationPlayer = frog._anim.player()
	assert_not_null(player, "frog must find the GLB's AnimationPlayer")
	for clip in FrogAnimator.required_clips():
		assert_true(player.has_animation(clip), "clip %s present" % clip)


func test_clip_mapping_per_state() -> void:
	var frog: BaseEnemy = await _spawn()
	var a: FrogAnimator = frog._anim
	assert_eq(a.current_clip(), &"idle", "spawns idle")
	a.play_jump()
	assert_eq(a.current_clip(), &"hop")
	a.play_attack()
	assert_eq(a.current_clip(), &"eat")
	a.play_hit()
	assert_eq(a.current_clip(), &"hit")
	a.play_death(0.5)
	assert_eq(a.current_clip(), &"death_a")


func test_death_choice_by_roll() -> void:
	var frog: BaseEnemy = await _spawn()
	var a: FrogAnimator = frog._anim
	assert_eq(frog.death_b_chance, 0.10)
	assert_eq(a.pick_death_clip(0.0), &"death_b")
	assert_eq(a.pick_death_clip(0.099), &"death_b")
	assert_eq(a.pick_death_clip(0.10), &"death_a", "the boundary belongs to death_a")
	assert_eq(a.pick_death_clip(0.99), &"death_a")


func test_forced_death_roll_plays_that_clip() -> void:
	var frog: BaseEnemy = await _spawn()
	frog._anim.play_death(0.05)
	assert_eq(frog._anim.current_clip(), &"death_b")
	var frog2: BaseEnemy = await _spawn()
	frog2._anim.play_death(0.5)
	assert_eq(frog2._anim.current_clip(), &"death_a")


func test_hop_interval_is_two_seconds() -> void:
	var frog: BaseEnemy = await _spawn()
	assert_eq(frog.hop_interval, 2.0)


func test_companion_shape_key_tracks_are_merged_into_body_clips() -> void:
	var frog: BaseEnemy = await _spawn()
	var player: AnimationPlayer = frog._anim.player()
	for body: StringName in FrogAnimator.COMPANIONS:
		var comp: Animation = player.get_animation(FrogAnimator.COMPANIONS[body])
		var want := _blend_tracks(comp)
		assert_gt(want, 0, "%s companion carries shape-key tracks" % body)
		assert_eq(_blend_tracks(player.get_animation(body)), want, "%s plays with its companion" % body)
	# A second frog must not merge again (the Animation resources are shared).
	var before := player.get_animation(&"idle").get_track_count()
	var frog2: BaseEnemy = await _spawn()
	assert_eq(frog2._anim.player().get_animation(&"idle").get_track_count(), before)


func test_bone_tracks_of_companions_are_not_copied() -> void:
	var frog: BaseEnemy = await _spawn()
	var player: AnimationPlayer = frog._anim.player()
	# idle has its own 15 bone tracks + the companion's blend-shape tracks only.
	var idle: Animation = player.get_animation(&"idle")
	assert_eq(idle.get_track_count(), 15 + _blend_tracks(player.get_animation(&"idle-loop_garganta")))


func test_model_faces_forward_and_keeps_native_scale() -> void:
	var frog: BaseEnemy = await _spawn()
	assert_eq(frog._model.scale, Vector3.ONE)
	assert_almost_eq(frog._model.rotation_degrees.y, 180.0, 0.01)


func test_tongue_reaches_35_cm_past_the_snout() -> void:
	var frog: BaseEnemy = await _spawn()
	assert_eq(frog.TONGUE_RANGE, 0.35, "tongue reach decided by Joan on 2026-12-19")
	# BaseEnemy compares attack_range origin to origin. The player's origin sits 0.9 m over
	# its feet and the bodies stop at 0.175 + 0.35 m apart, so anything under that contact
	# distance means the frog could never land a hit.
	var contact: float = Vector2(0.175 + 0.35, 0.9).length()
	assert_gt(frog.attack_range, contact, "a player the frog is touching is in reach")
	var tip: float = Vector2(0.155 + 0.35 + 0.35, 0.9).length()
	assert_almost_eq(frog.attack_range, tip, 0.01, "reach ends at the tongue tip")
	# A player in the air over that spot is out of reach.
	assert_gt(Vector2(0.155 + 0.35 + 0.35, 0.9 + 0.6).length(), frog.attack_range, "a jump clears the tongue")


func test_eat_clip_stretches_the_tongue_to_35_cm() -> void:
	var frog: BaseEnemy = await _spawn()
	var eat: Animation = frog._anim.player().get_animation(&"eat")
	assert_not_null(eat, "eat clip present")
	# The tongue is animated by scaling its bone along its own axis from an anchored base.
	var peak: float = 0.0
	for i in eat.get_track_count():
		if eat.track_get_type(i) != Animation.TYPE_SCALE_3D or not str(eat.track_get_path(i)).contains("tongue"):
			continue
		for k in eat.track_get_key_count(i):
			var s: Vector3 = eat.track_get_key_value(i, k)
			peak = maxf(peak, maxf(s.x, maxf(s.y, s.z)))
	assert_gt(peak, 1.0, "the eat clip has a tongue scale track (control)")
	# Reach past the lips = rest length 0.090 m * scale - 0.095 m from the bone head to the snout
	# tip (build_frog.py). It has to agree with TONGUE_RANGE, or the hit lands where no tongue is.
	var reach: float = 0.090 * peak - 0.095
	assert_almost_eq(reach, frog.TONGUE_RANGE, 0.02, "tongue tip in the clip matches the gameplay reach")
