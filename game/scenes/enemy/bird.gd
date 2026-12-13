extends BaseEnemy

## Ave — mob neutral
## Vuela y deambula pacíficamente. Solo ataca si la provocan.
## Ataque en picada: baja, pega, sube de vuelta.

# Vuelo
@export var fly_altitude := 3.0  # altura RELATIVA al suelo local (no Y absoluto)
@export var wander_radius := 8.0
@export var wander_interval := 3.0
@export var dive_speed := 8.0
@export var circle_radius := 4.0
@export var circle_speed := 2.0

# Estados de ataque
enum BirdState { IDLE, CIRCLING, DIVING, RETREATING }
var state := BirdState.IDLE

var wander_timer := 0.0
var wander_target := Vector3.ZERO
var spawn_position := Vector3.ZERO
var circle_angle := 0.0
var dive_cooldown := 0.0

# Y absoluto al que debe apuntar el ave en vuelo (calculado por raycast al suelo)
var _current_fly_y := 0.0


func _on_enemy_ready() -> void:
	enemy_type = "bird"
	default_color = Color(0.6, 0.45, 0.25)
	spawn_position = global_position
	_update_fly_y_at(global_position)
	spawn_position.y = _current_fly_y
	global_position.y = _current_fly_y
	_pick_wander_target()


## Raycast hacia abajo para calcular a qué Y absoluto debe volar el ave
## sobre el terreno en `pos` (fly_altitude metros arriba del piso local).
func _update_fly_y_at(pos: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	if space == null:
		_current_fly_y = pos.y + fly_altitude
		return
	var ray_from := Vector3(pos.x, pos.y + 100.0, pos.z)
	var ray_to := Vector3(pos.x, pos.y - 100.0, pos.z)
	var query := PhysicsRayQueryParameters3D.create(ray_from, ray_to)
	query.collision_mask = 1  # Layer World
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		_current_fly_y = pos.y + fly_altitude
	else:
		_current_fly_y = hit.position.y + fly_altitude


func _avoids_deep_water() -> bool:
	return false  # flyer


func _apply_gravity(_delta: float) -> void:
	# Solo mantener altura en idle y circling
	if state == BirdState.IDLE or state == BirdState.CIRCLING:
		velocity.y = (_current_fly_y - global_position.y) * 3.0
	elif state == BirdState.RETREATING:
		# Subida simétrica al dive. Bird usa dive_speed=8 sin multiplier en y, así
		# que descenso ~6 m/s. Lift debe estar en mismo orden de magnitud.
		velocity.y = (_current_fly_y - global_position.y) * 0.6


func _should_pursue(distance: float) -> bool:
	# Cuando está en retreat, no perseguir — dejar que suba
	if state == BirdState.RETREATING:
		return false
	return super._should_pursue(distance)


func _idle_behavior(delta: float) -> void:
	if state == BirdState.RETREATING:
		# Subiendo después de un picotazo — volver a circling cuando llega arriba
		if global_position.y >= _current_fly_y - 0.3:
			state = BirdState.CIRCLING if is_provoked else BirdState.IDLE
		velocity.x = move_toward(velocity.x, 0.0, speed * delta * 3.0)
		velocity.z = move_toward(velocity.z, 0.0, speed * delta * 3.0)
		return

	# Deambular pacíficamente
	wander_timer -= delta

	if wander_timer <= 0.0:
		_pick_wander_target()
		wander_timer = wander_interval

	var distance_to_wander = global_position.distance_to(wander_target)
	if distance_to_wander > 0.5:
		var direction = (wander_target - global_position).normalized()
		direction.y = 0
		velocity.x = direction.x * speed * 0.5
		velocity.z = direction.z * speed * 0.5
		var look_pos = wander_target
		look_pos.y = global_position.y
		look_at(look_pos)
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * delta * 3.0)
		velocity.z = move_toward(velocity.z, 0.0, speed * delta * 3.0)

	dive_cooldown -= delta


func _move_toward_target(delta: float) -> void:
	dive_cooldown -= delta

	var distance_to_target = global_position.distance_to(target.global_position)

	match state:
		BirdState.IDLE:
			# Recién provocado — empezar a circular
			state = BirdState.CIRCLING
			circle_angle = atan2(
				global_position.z - target.global_position.z,
				global_position.x - target.global_position.x
			)

		BirdState.CIRCLING:
			# Circular alrededor del jugador a altura sobre el suelo local
			circle_angle += circle_speed * delta
			var target_pos = target.global_position + Vector3(
				cos(circle_angle) * circle_radius,
				0,
				sin(circle_angle) * circle_radius
			)
			_update_fly_y_at(target_pos)
			target_pos.y = _current_fly_y

			var direction = (target_pos - global_position).normalized()
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed

			_look_at_target()

			# Lanzar picada si el cooldown terminó
			if dive_cooldown <= 0.0:
				state = BirdState.DIVING

		BirdState.DIVING:
			# Picada directa hacia el jugador
			var direction = (target.global_position - global_position).normalized()
			velocity.x = direction.x * dive_speed
			velocity.z = direction.z * dive_speed
			velocity.y = direction.y * dive_speed

			_look_at_target()

			# Si llegó al rango de ataque o tocó el suelo, atacar.
			# El push-back / state→RETREATING / teleport están en _on_post_attack_hit
			# (hook canon BaseEnemy 2026-05-08). NO repetir inline acá: causaría
			# doble teleport (y+=2.4) y velocity en direcciones que se pelean.
			if distance_to_target <= attack_range or global_position.y <= 0.5:
				if can_attack and target.has_method("take_damage"):
					perform_attack()

		BirdState.RETREATING:
			# Subiendo — no perseguir, _idle_behavior maneja la subida
			pass


## DRY-fix 2026-05-08: el daño + cooldown loop vive en BaseEnemy.perform_attack.
## Bird solo necesita el push-back post-hit — _on_post_attack_hit es el hook canon.
## Sin esto, base_enemy._physics_process ponía velocity=0 antes de perform_attack
## y dejaba al ave pegada al player.
func _on_post_attack_hit() -> void:
	_retreat_push()


func _retreat_push() -> void:
	# Continuar dirección del vuelo (forward), no invertir hacia atrás.
	# Las aves atraviesan la presa y siguen el arco — más natural.
	state = BirdState.RETREATING
	dive_cooldown = 2.5
	var forward: Vector3 = -global_transform.basis.z
	forward.y = 0
	if forward.length() < 0.1:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	velocity.x = forward.x * dive_speed * 0.8
	velocity.z = forward.z * dive_speed * 0.8
	velocity.y = 2.5  # Impulso vertical menor — _apply_gravity hace el lift
	global_position.y += 1.2  # Romper collision con player CharacterBody3D


func _pick_wander_target() -> void:
	var angle = randf() * TAU
	var dist = randf_range(2.0, wander_radius)
	wander_target = spawn_position + Vector3(cos(angle) * dist, 0, sin(angle) * dist)
	# Recalcular el fly Y para el NUEVO target según el suelo de esa posición
	# (así el ave no queda enterrada si el terreno cambia de altura)
	_update_fly_y_at(wander_target)
	wander_target.y = _current_fly_y


func _on_death() -> void:
	velocity.y = -10.0
