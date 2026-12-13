extends Node
## LootStyle — single source of truth para el look de labels en mundo
## (items en suelo, oro, tooltips world-space). Autoload: LootStyle.
##
## Usar desde cualquier drop/UI:
##   LootStyle.style_world_label(label_3d, "Texto\n[owner:Pepe]", Color.WHITE, 2)
##   LootStyle.build_label_bg(parent, label_3d, 2, LootStyle.BG_ITEM_DARK)

# ── Constantes de estilo ──────────────────────────────────────────────
const PIXEL_SIZE: float = 0.0038
const FONT_SIZE: int = 20
const OUTLINE_SIZE: int = 3
const LABEL_WIDTH: float = 400.0
const PAD_X: float = 0.08
const PAD_Y: float = 0.035
const TEXT_WIDTH_CAP_PX: float = 240.0

# Colores de fondo preset
const BG_ITEM_DARK := Color(0.05, 0.05, 0.1, 0.75)     # items genericos
const BG_GOLD_DARK := Color(0.12, 0.09, 0.02, 0.78)    # oro (tinte dorado oscuro)
const BG_QUEST_DARK := Color(0.15, 0.04, 0.04, 0.82)   # quest/bind items (rojizo)


## Configura un Label3D existente con el estilo canonico world-space.
## `color` modula el texto (tipicamente color de rareza).
func style_world_label(label: Label3D, text: String, color: Color, occlude: bool = true) -> void:
	if label == null:
		return
	label.text = text
	label.modulate = color
	label.fixed_size = false
	label.pixel_size = PIXEL_SIZE
	label.font_size = FONT_SIZE
	label.outline_size = OUTLINE_SIZE
	label.no_depth_test = not occlude       # false = ocluible por paredes
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.width = LABEL_WIDTH
	label.render_priority = 1


## Crea un MeshInstance3D con QuadMesh como fondo del label.
## Auto-sizea segun lineas del texto + padding. Devuelve el node
## (invisible por default — llamar .visible = true desde show_label).
func build_label_bg(parent: Node3D, label: Label3D, lines: int, bg_color: Color = BG_ITEM_DARK, occlude: bool = true) -> MeshInstance3D:
	var bg := MeshInstance3D.new()
	bg.name = "LabelBackground"
	var quad := QuadMesh.new()
	quad.size = _bg_size_for_lines(label, lines)
	bg.mesh = quad

	var mat := StandardMaterial3D.new()
	mat.albedo_color = bg_color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = not occlude
	mat.render_priority = 0
	bg.material_override = mat

	bg.position = label.position
	parent.add_child(bg)
	bg.visible = false
	# Guardar ref en meta para show_label/hide_label consumers
	label.set_meta("background_node", bg)
	return bg


## Re-ajusta el QuadMesh del bg cuando el texto cambia de numero de lineas.
func resize_label_bg(bg: MeshInstance3D, label: Label3D, lines: int) -> void:
	if bg == null or label == null:
		return
	var quad := bg.mesh as QuadMesh
	if quad == null:
		return
	quad.size = _bg_size_for_lines(label, lines)


## Conveniencia — muestra label + bg juntos.
func show_label_with_bg(label: Label3D) -> void:
	if label == null:
		return
	label.visible = true
	var bg: Variant = label.get_meta("background_node", null)
	if bg != null and bg is MeshInstance3D:
		(bg as MeshInstance3D).visible = true


func hide_label_with_bg(label: Label3D) -> void:
	if label == null:
		return
	label.visible = false
	var bg: Variant = label.get_meta("background_node", null)
	if bg != null and bg is MeshInstance3D:
		(bg as MeshInstance3D).visible = false


# ── Helpers privados ──────────────────────────────────────────────────

func _bg_size_for_lines(label: Label3D, lines: int) -> Vector2:
	var line_h: float = float(label.font_size) * label.pixel_size
	var text_w: float = min(float(label.width), TEXT_WIDTH_CAP_PX) * label.pixel_size
	return Vector2(maxf(0.45, text_w + PAD_X), line_h * maxi(lines, 1) + PAD_Y)


## Make a drop that was spawned in mid-air fall to the surface below it (layer 1 = World).
## Generic fix for aerial kills (hawk, wasp...): DropController arcs drops to a ground-snapped
## target, but any drop placed high by another path (or whose arc never ran) ends up here.
## Drops already on the ground (<= SETTLE_MIN_DROP above the surface) are left untouched.
const SETTLE_MIN_DROP := 0.3
const SETTLE_RAY_LENGTH := 120.0
const SETTLE_MAX_FALL_TIME := 1.2
const SETTLE_REST_OFFSET := 0.05


static func settle_to_ground(node: Node3D) -> void:
	if node == null or not node.is_inside_tree():
		return
	var tree := node.get_tree()
	# Physics space only knows new bodies after a tick; DropController also positions the
	# node (set_deferred) after _ready, so wait before sampling the position.
	await tree.physics_frame
	await tree.physics_frame
	if not is_instance_valid(node) or not node.is_inside_tree() or node.has_meta("loot_arcing"):
		return
	var from := node.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * SETTLE_RAY_LENGTH)
	q.collision_mask = 1
	var hit: Dictionary = node.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var target_y: float = hit.position.y + SETTLE_REST_OFFSET
	var h: float = from.y - target_y
	if h <= SETTLE_MIN_DROP:
		return
	var g: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	var t: float = clampf(sqrt(2.0 * h / g), 0.15, SETTLE_MAX_FALL_TIME)
	var tween := node.create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(node, "global_position:y", target_y, t)
