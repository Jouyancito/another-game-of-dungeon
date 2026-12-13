extends GutTest

# Regression: a drop spawned high (aerial kill: hawk) must fall to the surface, not float.

const GROUND_ITEM := preload("res://scenes/loot/ground_item.tscn")
const GOLD := preload("res://scenes/loot/gold_drop.tscn")

var floor_body: StaticBody3D


func before_each() -> void:
	floor_body = StaticBody3D.new()
	floor_body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	cs.shape = box
	floor_body.add_child(cs)
	add_child_autofree(floor_body)  # top surface at y = 0.5
	await get_tree().physics_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func test_gold_falls_from_15m() -> void:
	var gold = GOLD.instantiate()
	gold.setup(5)
	gold.position = Vector3(0, 15.5, 0)
	add_child_autofree(gold)
	await _wait(2.5)
	assert_almost_eq(gold.global_position.y, 0.5, 0.5, "gold settles on the floor")


func test_ground_item_falls_from_15m() -> void:
	var item = GROUND_ITEM.instantiate()
	item.position = Vector3(2, 15.5, 2)
	add_child_autofree(item)
	await _wait(2.5)
	assert_almost_eq(item.global_position.y, 0.5, 0.5, "item settles on the floor")


func test_grounded_drop_unchanged() -> void:
	var gold = GOLD.instantiate()
	gold.setup(1)
	gold.position = Vector3(0, 0.55, 0)
	add_child_autofree(gold)
	await _wait(0.3)
	assert_almost_eq(gold.global_position.y, 0.55, 0.01, "grounded drop does not move")
