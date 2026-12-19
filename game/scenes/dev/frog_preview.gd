extends Node3D
## Interactive viewer for the Chilean frog GLB (frog_pack, version A).
## Open scenes/dev/frog_preview.tscn and press F6, or run:
##   godot --path game res://scenes/dev/frog_preview.tscn
##
##   Left-drag = orbit      Mouse wheel = zoom      Right-drag = pan up/down
##   1..9 = play that animation     Space = pause/resume     R = rest pose
##   L = toggle loop of the current clip     -/+ = slower/faster

const MODEL_PATH := "res://assets/models/frog/frog_dp_01.glb"
const POST_HEIGHT := 1.8

var _target := Vector3(0.0, 0.08, 0.0)
var _yaw := 0.9
var _pitch := 0.35
var _dist := 1.1
var _cam: Camera3D
var _orbiting := false
var _panning := false
var _player: AnimationPlayer
var _clips: PackedStringArray = []
var _current := ""
var _label: Label


func _ready() -> void:
	_add_lights()
	_add_ground()
	_add_scale_post()

	var scene := load(MODEL_PATH) as PackedScene
	if scene == null:
		push_error("frog_preview: cannot load %s" % MODEL_PATH)
		return
	var frog := scene.instantiate()
	add_child(frog)
	_player = _find_player(frog)
	if _player != null:
		_clips = _player.get_animation_list()
		_player.speed_scale = 1.0

	_cam = Camera3D.new()
	_cam.near = 0.01
	_cam.fov = 45.0
	add_child(_cam)
	_cam.current = true

	_add_hud()
	_update_camera()
	_update_label()


func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_player(child)
		if found != null:
			return found
	return null


func _add_lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.66, 0.70)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.80)
	e.ambient_light_energy = 0.6
	env.environment = e
	add_child(env)


func _add_ground() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6.0, 6.0)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.46, 0.36)
	mat.roughness = 1.0
	ground.material_override = mat
	add_child(ground)


func _add_scale_post() -> void:
	# 1.8 m player-height post, so the frog's real size can be judged.
	var post := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.06, POST_HEIGHT, 0.06)
	post.mesh = box
	post.position = Vector3(0.6, POST_HEIGHT * 0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.45, 0.40)
	post.material_override = mat
	add_child(post)


func _add_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(16.0, 12.0)
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color(0.08, 0.08, 0.08))
	layer.add_child(_label)


func _update_label() -> void:
	if _label == null:
		return
	var lines: PackedStringArray = []
	lines.append("Drag: orbit   Wheel: zoom   Right-drag: up/down")
	lines.append("Space: pause   R: rest pose   L: loop on/off   -/+: speed")
	for i in range(_clips.size()):
		var mark := "  <" if _clips[i] == _current else ""
		lines.append("%d  %s%s" % [i + 1, _clips[i], mark])
	if _player != null:
		var loop_txt := "-"
		if _current != "":
			var mode := _player.get_animation(_current).loop_mode
			loop_txt = "on" if mode != Animation.LOOP_NONE else "off"
		lines.append("speed x%.2f   loop %s" % [_player.speed_scale, loop_txt])
	else:
		lines.append("(no AnimationPlayer found in the GLB)")
	_label.text = "\n".join(lines)


func _play(index: int) -> void:
	if _player == null or index < 0 or index >= _clips.size():
		return
	_current = _clips[index]
	_player.stop()
	_player.play(_current)
	_update_label()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_panning = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist = max(0.15, _dist * 0.9)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist = min(8.0, _dist * 1.1)
		_update_camera()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _orbiting:
			_yaw -= mm.relative.x * 0.008
			_pitch = clamp(_pitch + mm.relative.y * 0.008, -0.2, 1.5)
			_update_camera()
		elif _panning:
			_target.y = clamp(_target.y + mm.relative.y * 0.002, 0.0, 2.0)
			_update_camera()
	elif event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key >= KEY_1 and key <= KEY_9:
			_play(key - KEY_1)
		elif key == KEY_SPACE and _player != null:
			if _player.is_playing():
				_player.pause()
			else:
				_player.play()
		elif key == KEY_R and _player != null:
			_player.stop()
			_current = ""
			if _player.has_animation("RESET"):
				_player.play("RESET")
			_update_label()
		elif key == KEY_L and _player != null and _current != "":
			var anim := _player.get_animation(_current)
			anim.loop_mode = (Animation.LOOP_NONE
					if anim.loop_mode != Animation.LOOP_NONE else Animation.LOOP_LINEAR)
			_update_label()
		elif (key == KEY_MINUS or key == KEY_KP_SUBTRACT) and _player != null:
			_player.speed_scale = max(0.1, _player.speed_scale * 0.5)
			_update_label()
		elif (key == KEY_PLUS or key == KEY_EQUAL or key == KEY_KP_ADD) and _player != null:
			_player.speed_scale = min(4.0, _player.speed_scale * 2.0)
			_update_label()


func _update_camera() -> void:
	if _cam == null:
		return
	var offset := Vector3(
			sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * _dist
	_cam.position = _target + offset
	_cam.look_at(_target, Vector3.UP)
