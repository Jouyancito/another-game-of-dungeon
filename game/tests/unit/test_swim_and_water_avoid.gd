extends GutTest

# Swimming (BasePlayer) and deep-water avoidance (BaseEnemy) against a stub "p1_water" provider.

class WaterStub extends Node:
	var depth := 2.0
	var min_x := -INF  # water only where x >= min_x
	func water_depth_at(p: Vector3) -> float:
		return depth if p.x >= min_x else 0.0

var water: WaterStub
var player: BasePlayer


func before_each() -> void:
	water = WaterStub.new()
	water.add_to_group("p1_water")
	add_child_autofree(water)
	player = BasePlayer.new()
	player.base_health = 100.0
	add_child_autofree(player)
	player.recalculate_stats()
	player.health = player.max_health


func test_swimming_drains_breath() -> void:
	player._update_swim(1.0)
	assert_true(player.is_swimming)
	assert_almost_eq(player.swim_breath, player.swim_breath_max - player.swim_breath_drain_per_s, 0.01)


func test_breath_regens_when_dry() -> void:
	player.swim_breath = 2.0
	water.depth = 0.0
	player._update_swim(1.0)
	assert_false(player.is_swimming)
	assert_almost_eq(player.swim_breath, 2.0 + player.swim_breath_regen_per_s, 0.01)


func test_drowning_damage_at_zero_breath() -> void:
	player.swim_breath = 0.0
	var hp := player.health
	player._update_swim(1.0)
	assert_almost_eq(player.health, hp - player.max_health * player.swim_drown_damage_per_s, 0.01)


func test_drowning_respects_downed() -> void:
	player.swim_breath = 0.0
	player.is_downed = true
	var hp := player.health
	player._update_swim(1.0)
	assert_eq(player.health, hp)


func test_shallow_is_wading_not_swimming() -> void:
	water.depth = 0.5
	player._update_swim(0.1)
	assert_false(player.is_swimming)
	assert_gt(player.water_depth, 0.0)
	assert_eq(player.swim_breath, player.swim_breath_max)


func test_swim_slows_horizontal_speed() -> void:
	player._update_swim(0.1)
	assert_almost_eq(player._water_adjusted_speed(player.sprint_speed), player.speed * player.swim_speed_mult, 0.001, "no sprint, slowed")


func test_wade_slows_slightly() -> void:
	water.depth = 0.5
	player._update_swim(0.1)
	assert_almost_eq(player._water_adjusted_speed(player.speed), player.speed * player.wade_speed_mult, 0.001)


func test_ground_mob_stops_at_deep_water() -> void:
	var e: BaseEnemy = preload("res://scenes/enemy/enemy_basic.tscn").instantiate()
	add_child_autofree(e)
	e.global_position = Vector3.ZERO
	water.min_x = 0.5  # deep water starts 0.5 m east
	e.velocity = Vector3(3.0, 0, 0)  # probe: 0.75 m ahead -> in water
	e._avoid_deep_water()
	assert_eq(e.velocity.x, 0.0, "blocked toward water")


func test_ground_mob_slides_along_bank() -> void:
	var e: BaseEnemy = preload("res://scenes/enemy/enemy_basic.tscn").instantiate()
	add_child_autofree(e)
	e.global_position = Vector3.ZERO
	water.min_x = 0.5
	e.velocity = Vector3(3.0, 0, 3.0)
	e._avoid_deep_water()
	assert_eq(e.velocity.x, 0.0)
	assert_eq(e.velocity.z, 3.0, "keeps dry axis")


func test_flyer_ignores_water() -> void:
	var e: BaseEnemy = preload("res://scenes/enemy/hawk.tscn").instantiate()
	add_child_autofree(e)
	water.min_x = -INF
	e.velocity = Vector3(3.0, 0, 0)
	e._avoid_deep_water()
	assert_eq(e.velocity.x, 3.0)


func test_breath_changed_signal_emitted_when_breath_moves() -> void:
	watch_signals(player)
	player.swim_breath = 5.0
	water.depth = 0.0
	player._update_swim(0.1)
	assert_signal_emitted(player, "breath_changed")
	assert_gt(player.swim_breath, 5.0)
