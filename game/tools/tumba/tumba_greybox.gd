extends SceneTree
## tumba_greybox.gd -- grey-box block-in of room option A+ (tumba_sala_propuesta.md).
## Grey boxes only, lit by the title-screen campfire at full intensity (same light params as
## scenes/ui/title_screen.gd). Look gate before any detail: do the pilaster shadows frame the
## title bay, or do they eat the title / frieze?
## Run: xvfb-run -a -s "-screen 0 1920x1080x24" godot --path game -s res://tools/tumba/tumba_greybox.gd

const OUT := "res://tools/tumba/out/greybox"
const CAM_POS := Vector3(-0.3, 1.6, 7.4)
const CAM_ROT := Vector3(0.0, -6.0, 0.0)
const FIRE_POS := Vector3(-0.6, 0.5, 0.6)
const TITLE_POS := Vector3(-0.2, 2.3, -2.5)

# Hall (tumba_dims.py FIXED; Godot axes).
const X0 := -8.8
const X1 := 10.2
const Z_FAR := -4.0
const Z_NEAR := 2.0
const SPRING := 2.4
const MOUTH_CX := 7.1
const MOUTH_W := 1.9
const COURSE_RISE := 0.31
const COURSE_STEP := 0.217   # 55 deg
const COURSES := 13
const PILASTERS := [-5.0, 2.6]
const CRACK := Vector3(-6.8, 0.0, -1.0)

var _root: Node3D
var _cam: Camera3D
var _broken: Node3D
var _intact: Node3D
var _near_vault: Node3D
var _crack_light: SpotLight3D


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var vp := root
	vp.size = Vector2i(1920, 1080)
	vp.positional_shadow_atlas_size = 8192
	vp.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4
	_root = Node3D.new()
	root.add_child(_root)
	_build()
	_capture.call_deferred()


func _mat(c: Color, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


func _box(parent: Node, a: Vector3, b: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = (b - a).abs()
	mi.mesh = bm
	mi.position = (a + b) * 0.5
	mi.material_override = m
	parent.add_child(mi)
	return mi


func _cyl(parent: Node, pos: Vector3, r_top: float, r_bot: float, h: float, m: Material, rot := Vector3.ZERO, seg := 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = seg
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot
	mi.material_override = m
	parent.add_child(mi)
	return mi


func _pilaster(parent: Node, x: float, top: float, m: Material) -> void:
	_box(parent, Vector3(x - 0.225, 0, Z_FAR), Vector3(x + 0.225, 0.25, Z_FAR + 0.45), m)       # footing
	_box(parent, Vector3(x - 0.20, 0.25, Z_FAR), Vector3(x + 0.20, top, Z_FAR + 0.35), m)        # shaft
	if top >= 2.1:
		_box(parent, Vector3(x - 0.275, 2.1, Z_FAR), Vector3(x + 0.275, 2.25, Z_FAR + 0.45), m)  # capital 1
		_box(parent, Vector3(x - 0.35, 2.25, Z_FAR), Vector3(x + 0.35, SPRING, Z_FAR + 0.55), m) # capital 2


func _build() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#120d0b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.40, 0.50)
	env.ambient_light_energy = 0.05
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.018
	env.volumetric_fog_albedo = Color(0.8, 0.65, 0.5)
	var we := WorldEnvironment.new()
	we.environment = env
	_root.add_child(we)

	var wall := _mat(Color(0.46, 0.45, 0.43))
	var vault := _mat(Color(0.40, 0.39, 0.37))
	var pil := _mat(Color(0.58, 0.57, 0.54))
	var bench := _mat(Color(0.52, 0.50, 0.46))
	var soil := _mat(Color(0.42, 0.34, 0.25))
	var root_m := _mat(Color(0.16, 0.12, 0.09))
	var pot := _mat(Color(0.55, 0.36, 0.24))
	var title := _mat(Color(0.80, 0.74, 0.60))
	var frieze := _mat(Color(0.52, 0.48, 0.42))

	# Floor.
	_box(_root, Vector3(X0, -0.1, Z_FAR), Vector3(X1, 0, Z_NEAR + 3.0), wall)
	# Far wall with the mouth gap (lintel 2.0-2.4 above it).
	var m0 := MOUTH_CX - MOUTH_W * 0.5
	var m1 := MOUTH_CX + MOUTH_W * 0.5
	_box(_root, Vector3(X0, 0, Z_FAR - 0.9), Vector3(m0, SPRING, Z_FAR), wall)
	_box(_root, Vector3(m1, 0, Z_FAR - 0.9), Vector3(X1, SPRING, Z_FAR), wall)
	_box(_root, Vector3(m0, 2.0, Z_FAR - 0.9), Vector3(m1, SPRING, Z_FAR), wall)
	# Corridor running north from the mouth (flat slab roof, Chavín style).
	_box(_root, Vector3(m0 - 0.4, 0, Z_FAR - 9.0), Vector3(MOUTH_CX - 0.65, 2.6, Z_FAR - 0.9), wall)
	_box(_root, Vector3(MOUTH_CX + 0.65, 0, Z_FAR - 9.0), Vector3(m1 + 0.4, 2.6, Z_FAR - 0.9), wall)
	_box(_root, Vector3(m0 - 0.4, 2.0, Z_FAR - 9.0), Vector3(m1 + 0.4, 2.6, Z_FAR - 0.9), wall)
	# End walls.
	_box(_root, Vector3(X0 - 0.9, 0, Z_FAR - 0.9), Vector3(X0, SPRING, Z_NEAR), wall)
	_box(_root, Vector3(X1, 0, Z_FAR - 0.9), Vector3(X1 + 0.9, SPRING, Z_NEAR), wall)
	# Frieze band on the lit far wall (y 1.9-2.4), stops before the mouth bay.
	_box(_root, Vector3(X0, 1.9, Z_FAR), Vector3(m0 - 0.6, SPRING, Z_FAR + 0.04), frieze)

	_near_vault = Node3D.new()
	_root.add_child(_near_vault)
	# Corbel vault: 13 courses step in from both long walls, capstone closes the apex.
	for i in COURSES:
		var y0 := SPRING + i * COURSE_RISE
		var inner_far := Z_FAR + (i + 1) * COURSE_STEP
		var inner_near := Z_NEAR - (i + 1) * COURSE_STEP
		_box(_root, Vector3(X0, y0, Z_FAR - 0.9), Vector3(X1, y0 + COURSE_RISE, inner_far), vault)
		_box(_near_vault, Vector3(X0, y0, inner_near), Vector3(X1, y0 + COURSE_RISE, Z_NEAR + 0.6), vault)
	var apex := SPRING + COURSES * COURSE_RISE
	# Capstone row with the crack (0.6 x 1.2 gap) above the root curtain.
	_box(_root, Vector3(X0, apex, Z_FAR), Vector3(CRACK.x - 0.3, apex + 0.3, Z_NEAR), vault)
	_box(_root, Vector3(CRACK.x + 0.3, apex, Z_FAR), Vector3(X1, apex + 0.3, Z_NEAR), vault)
	_box(_root, Vector3(CRACK.x - 0.3, apex, Z_FAR), Vector3(CRACK.x + 0.3, apex + 0.3, CRACK.z - 0.6), vault)
	_box(_root, Vector3(CRACK.x - 0.3, apex, CRACK.z + 0.6), Vector3(CRACK.x + 0.3, apex + 0.3, Z_NEAR), vault)

	# Pilasters: two variants toggled per shot (both intact / left one broken at 1.4 m).
	_intact = Node3D.new()
	_root.add_child(_intact)
	_broken = Node3D.new()
	_root.add_child(_broken)
	_pilaster(_intact, PILASTERS[0], 2.1, pil)
	_pilaster(_broken, PILASTERS[0], 1.4, pil)
	_cyl(_broken, Vector3(PILASTERS[0] + 0.7, 0.2, Z_FAR + 1.1), 0.2, 0.2, 0.7, pil, Vector3(0, 30, 90), 6)
	_box(_broken, Vector3(PILASTERS[0] - 0.4, 0, Z_FAR + 1.5), Vector3(PILASTERS[0] + 0.1, 0.15, Z_FAR + 1.9), pil)
	_pilaster(_root, PILASTERS[1], 2.1, pil)

	# Bay 1: bench (slab on two end blocks), pottery, sediment cone under the crack, corner drift.
	_box(_root, Vector3(-8.5, 0, Z_FAR), Vector3(-8.1, 0.33, Z_FAR + 0.6), bench)
	_box(_root, Vector3(-6.0, 0, Z_FAR), Vector3(-5.6, 0.33, Z_FAR + 0.6), bench)
	_box(_root, Vector3(-8.6, 0.33, Z_FAR), Vector3(-5.5, 0.45, Z_FAR + 0.6), bench)
	_cyl(_root, Vector3(-7.9, 0.6, Z_FAR + 0.3), 0.10, 0.13, 0.3, pot)
	_cyl(_root, Vector3(-7.3, 0.52, Z_FAR + 0.32), 0.11, 0.06, 0.14, pot)
	_cyl(_root, Vector3(CRACK.x, 0.45, CRACK.z), 0.05, 1.4, 0.9, soil, Vector3.ZERO, 16)   # ~33 deg
	_cyl(_root, Vector3(X0 + 0.25, 0.25, Z_FAR + 0.25), 0.02, 0.5, 0.5, soil, Vector3.ZERO, 10)
	# Root curtain from the crack (tube strands, thinning down).
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 9:
		var len := rng.randf_range(1.6, 3.2)
		var p := Vector3(CRACK.x + rng.randf_range(-0.28, 0.28), apex - len * 0.5, CRACK.z + rng.randf_range(-0.5, 0.5))
		_cyl(_root, p, 0.035, 0.01, len, root_m, Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)), 5)
	# A few fallen blocks (seated on the floor, no floaters).
	for b in [[-3.6, 0.8, 0.5], [4.2, -2.6, 0.4], [8.9, -2.9, 0.55]]:
		_box(_root, Vector3(b[0], 0, b[1]), Vector3(b[0] + b[2], b[2] * 0.6, b[1] + b[2] * 0.8), wall)

	# Title placeholder (what the pilaster shadows must not eat) + eyes in the mouth.
	_box(_root, TITLE_POS - Vector3(2.1, 0.45, 0.08), TITLE_POS + Vector3(2.1, 0.45, 0.08), title)
	var eye := _mat(Color(1.0, 0.85, 0.4), 6.0)
	for ex in [-0.09, 0.09]:
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.025
		sm.height = 0.05
		s.mesh = sm
		s.material_override = eye
		s.position = Vector3(MOUTH_CX + ex, 1.55, Z_FAR - 3.0)
		_root.add_child(s)
	# 1.80 m mannequin (scale ref).
	_cyl(_root, Vector3(0.9, 0.9, 1.9), 0.18, 0.18, 1.8, _mat(Color(0.2, 0.5, 0.9)), Vector3.ZERO, 8)

	# Campfire at full: same params as title_screen.gd after the intro.
	_cyl(_root, FIRE_POS + Vector3(0, -0.2, 0), 0.02, 0.18, 0.4, _mat(Color(1.0, 0.6, 0.25), 4.0))
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.72, 0.46)
	fire.light_energy = 2.0
	fire.omni_range = 7.5
	fire.omni_attenuation = 1.2
	fire.shadow_enabled = true
	fire.shadow_bias = 0.05
	fire.shadow_blur = 0.08
	fire.position = FIRE_POS
	_root.add_child(fire)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.50, 0.68, 0.85)
	fill.light_energy = 0.6
	fill.omni_range = 16.0
	fill.omni_attenuation = 0.8
	fill.position = Vector3(-1.5, 2.8, 6.0)
	_root.add_child(fill)

	# Light through the capstone crack: the same gap that lets the dust and roots in.
	_crack_light = SpotLight3D.new()
	_crack_light.light_color = Color(0.62, 0.74, 0.90)
	_crack_light.light_energy = 6.0
	_crack_light.spot_range = 9.0
	_crack_light.spot_angle = 14.0
	_crack_light.shadow_enabled = true
	_crack_light.light_volumetric_fog_energy = 4.0
	_crack_light.position = Vector3(CRACK.x, SPRING + COURSES * COURSE_RISE + 1.0, CRACK.z)
	_crack_light.rotation_degrees = Vector3(-90, 0, 0)
	_root.add_child(_crack_light)

	_cam = Camera3D.new()
	_cam.fov = 58.0
	_cam.far = 80.0
	_root.add_child(_cam)


func _shot(file: String, pos: Vector3, rot: Vector3, broken: bool, near := true, crack := false) -> void:
	_near_vault.visible = near
	_crack_light.visible = crack
	_cam.position = pos
	_cam.rotation_degrees = rot
	_broken.visible = broken
	_intact.visible = not broken
	for i in 12:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + "/" + file))
	print("GREYBOX ", file)


func _capture() -> void:
	await _shot("tumba_greybox_A_intact.png", CAM_POS, CAM_ROT, false)
	await _shot("tumba_greybox_B_broken.png", CAM_POS, CAM_ROT, true)
	# Cutaway: the camera-side half of the vault hidden (game convention), to see the far half.
	await _shot("tumba_greybox_C_cutaway.png", CAM_POS, CAM_ROT, true, false)
	await _shot("tumba_greybox_D_cutaway_cracklight.png", CAM_POS, CAM_ROT, true, false, true)
	# Orbit checks from inside the hall: from the right looking left at bay 1, and up at the vault.
	await _shot("tumba_greybox_orbit_bay1.png", Vector3(1.5, 1.7, 1.5), Vector3(5, 60, 0), true, false, true)
	await _shot("tumba_greybox_orbit_vault.png", Vector3(-3.0, 1.2, 1.2), Vector3(35, -30, 0), true, false, true)
	quit()
