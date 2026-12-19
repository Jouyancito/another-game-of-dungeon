extends BaseEnemy

## Rana de estanque — canon `_floor1_integral_plan.md` TIER 2 §5.
##
## Fills the water_edge niche: it belongs to the pond the way the snake belongs to the
## damp hollows. NEUTRAL like the goat — it sits at the water and only fights if you
## start it. Killing frogs is a choice the player makes, not one the frog makes.
##
## Reuses the slime's hop locomotion (canon says so explicitly) and answers
## with a short tongue lash once it has hopped next to you.

## Reach of the tongue, measured from the snout. 0.35 m (Joan, 2026-12-19): long enough to
## catch flies above it and for the lash to read on screen, short enough that the frog has
## to be next to you. It was 3.0 m while the mob had no real model.
const TONGUE_RANGE: float = 0.35
## Snout tip ahead of the origin (the model is 0.31 m long, centred).
const SNOUT_OFFSET: float = 0.155
## The player's capsule: radius, and height of its origin over its feet. BaseEnemy measures
## attack_range origin to origin, and the two bodies collide, so a bare 0.35 could never land.
const TARGET_RADIUS: float = 0.35
const TARGET_ORIGIN_HEIGHT: float = 0.9

## Bespoke model from the Blender motor (frog_pack, version A). 0.31 m long, 0.13 m
## tall, feet on the origin. MOB_SCALE is 1.0 (a large real female), so the model is
## used at its native size: no scaling here.
const FROG_MODEL := "res://assets/models/frog/frog_dp_01.glb"

## Time left on screen after the death clip ends, before the corpse shrinks away.
const DEATH_LINGER: float = 0.9

@export var hop_force: float = 3.5
## Pause between hops. 2.0 s (Joan, 2026-12-19): the player needs time to aim.
## The hop clip itself lasts 0.8 s; the rest is the game's.
@export var hop_interval: float = 2.0
## Share of deaths that play death_b (jumps backwards, lands on its back).
@export_range(0.0, 1.0) var death_b_chance: float = 0.10

var _hop_timer: float = 0.0
var _is_hopping: bool = false
var _model: Node3D = null


func _on_enemy_ready() -> void:
	enemy_type = "frog"
	display_name = "Rana"
	sub_tier = SubTier.A
	aggression = AggressionType.NEUTRAL
	habitat_type = "water_edge"

	health = 80.0
	damage = 8.0
	speed = 2.4
	mass = 0.6
	knockback_resistance = 0.3
	# Origin-to-origin distance at which the tongue tip touches a player standing on the same
	# ground (about 1.24 m). A player who jumps is farther away and out of reach.
	attack_range = Vector2(SNOUT_OFFSET + TONGUE_RANGE + TARGET_RADIUS, TARGET_ORIGIN_HEIGHT).length()
	detection_range = 8.0
	attack_cooldown = 2.0
	xp_reward = 12.0

	default_color = Color(0.30, 0.55, 0.25)
	_hop_timer = hop_interval

	var glb: PackedScene = load(FROG_MODEL) if ResourceLoader.exists(FROG_MODEL) else null
	if glb != null:
		_model = glb.instantiate()
	else:
		# A missing asset should look wrong, not absent.
		push_warning("frog: %s not found, using a plain box" % FROG_MODEL)
		_model = Node3D.new()
		var box := MeshInstance3D.new()
		var box_mesh := BoxMesh.new()
		box_mesh.size = Vector3(0.13, 0.13, 0.31)
		box.mesh = box_mesh
		box.position.y = 0.065
		_model.add_child(box)
	_model.name = "Model"
	# Motor GLBs face +Z (the frog's snout is at +Z: jaw bone z = +0.07) while
	# look_at points -Z, so the visual root turns 180 degrees; the gameplay node
	# is left alone.
	_model.rotation_degrees.y = 180.0
	add_child(_model)


## The GLB carries the AnimationPlayer. FrogAnimator drives it (see its header);
## BaseEnemy only ever sees the duck-typed `_anim`.
func _get_anim_model_root() -> Node3D:
	return _model


func _setup_anim() -> void:
	if _model == null:
		return
	var animator := FrogAnimator.new(_model, death_b_chance)
	if animator.is_valid():
		_anim = animator


## Damage reaction: "hit" clip (with its eyelid track merged in). The base class
## has no hit animation of its own.
func take_damage(amount: float, hit_direction := Vector3.ZERO, knockback_force := 0.0, attacker_str := 0, attacker: Node = null, element: String = "physical", is_crit: bool = false) -> void:
	super.take_damage(amount, hit_direction, knockback_force, attacker_str, attacker, element, is_crit)
	if _anim != null and not is_dead:
		_anim.play_hit()


## Lets the death clip play out and the corpse rest a moment before the shrink.
func _death_anim_hold() -> float:
	if _anim != null and _anim.is_valid():
		return _anim.current_length() + DEATH_LINGER
	return super._death_anim_hold()


## Hop locomotion, per canon "patrón hop de slime reutilizable".
func _move_toward_target(delta: float) -> void:
	_hop_timer -= delta

	if _hop_timer <= 0.0 and is_on_floor():
		_hop_timer = hop_interval
		_is_hopping = true
		if _anim != null:
			_anim.play_jump()

		var direction: Vector3 = (target.global_position - global_position).normalized()
		direction.y = 0.0
		velocity.x = direction.x * speed * 1.5
		velocity.z = direction.z * speed * 1.5
		velocity.y = hop_force

	# Grounded between hops: bleed off speed so it settles instead of skating.
	if is_on_floor() and not _is_hopping:
		velocity.x = move_toward(velocity.x, 0.0, speed * delta * 5.0)
		velocity.z = move_toward(velocity.z, 0.0, speed * delta * 5.0)
	elif not is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, speed * delta * 1.5)
		velocity.z = move_toward(velocity.z, 0.0, speed * delta * 1.5)

	if _is_hopping and is_on_floor() and velocity.y <= 0.0:
		_is_hopping = false


## Sits still at the water's edge. It is not hunting anyone.
func _idle_behavior(_delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0


## Tongue lash — reaches TONGUE_RANGE past the snout, so the frog has to hop next to its target.
func perform_attack() -> void:
	if has_status(&"stun"):
		return  # canon _status_effects.md §2.2
	can_attack = false
	if _anim != null:
		_anim.play_attack()  # "eat": the root stays still, the body does not lunge

	if is_instance_valid(target):
		target.take_damage(damage * outgoing_damage_mult())

	await get_tree().create_timer(attack_cooldown).timeout
	if not is_instance_valid(self):
		return
	if not is_dead:
		can_attack = true
