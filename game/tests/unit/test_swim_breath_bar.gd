extends GutTest

# Swim-breath bar: hidden at full breath, shown while it is below max, hidden after recovery.

var hud_scene: PackedScene = preload("res://scenes/hud/hud.tscn")


func _create_hud() -> CanvasLayer:
	var h = hud_scene.instantiate()
	add_child_autofree(h)
	await get_tree().process_frame
	return h


func test_hidden_at_full_breath() -> void:
	var h = await _create_hud()
	h._on_breath_changed(12.0, 12.0)
	assert_false(h.breath_bar.visible)


func test_shown_when_breath_drops_and_hidden_after_recovery() -> void:
	var h = await _create_hud()
	h._on_breath_changed(8.0, 12.0)
	assert_true(h.breath_bar.visible)
	assert_eq(h.breath_bar.value, 8.0)
	assert_eq(h.breath_bar.max_value, 12.0)
	h._on_breath_changed(12.0, 12.0)
	assert_false(h.breath_bar.visible)
