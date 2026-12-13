extends GutTest

# Ground mobs must not stay submerged: submerge_rescue relocates them to dry land.

const LAKE_RADIUS := 5.0


class StubWater extends Node:
	func water_depth_at(p: Vector3) -> float:
		return 2.0 if Vector2(p.x, p.z).length() < 5.0 else 0.0


func before_each() -> void:
	var w := StubWater.new()
	w.add_to_group("p1_water")
	add_child_autofree(w)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	cs.shape = box
	floor_body.add_child(cs)
	floor_body.position = Vector3(0, -0.5, 0)
	add_child_autofree(floor_body)


func _spawn(path: String, y: float) -> BaseEnemy:
	var m: BaseEnemy = load(path).instantiate()
	add_child_autofree(m)
	m.global_position = Vector3(0, y, 0)
	return m


func _flat_dist(m: Node3D) -> float:
	return Vector2(m.global_position.x, m.global_position.z).length()


func test_ground_mob_is_moved_out_of_deep_water() -> void:
	var m := _spawn("res://scenes/enemy/slime.tscn", 0.2)
	await wait_frames(90)  # > 0.5 s throttle at 60 fps
	assert_gt(_flat_dist(m), LAKE_RADIUS, "slime should end outside the lake")
	assert_lte(m._water_depth_at(m.global_position), 0.9)


func test_rescue_can_be_disabled() -> void:
	var m: BaseEnemy = load("res://scenes/enemy/slime.tscn").instantiate()
	m.submerge_rescue = false
	add_child_autofree(m)
	m.global_position = Vector3(0, 0.2, 0)
	await wait_frames(90)
	assert_lt(_flat_dist(m), LAKE_RADIUS, "no rescue when disabled")


func test_flyer_is_unaffected() -> void:
	var m := _spawn("res://scenes/enemy/bird.tscn", 3.0)
	await wait_frames(90)
	assert_lt(_flat_dist(m), LAKE_RADIUS, "flyer must not be relocated")
