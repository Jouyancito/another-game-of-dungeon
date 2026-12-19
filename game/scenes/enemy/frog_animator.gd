class_name FrogAnimator
extends RefCounted
## Animation driver for the bespoke frog GLB (frog_dp_01.glb).
##
## It exposes the same duck-typed surface BaseEnemy calls on its `_anim`
## (play_state / play_idle / play_attack / play_jump / play_death / is_valid), so
## the base class needs no change. EnemyAnimator is NOT reused because the frog's
## clip set does not follow the generic contract: attack is "eat", there are two
## death variants, and three clips are shape-key companions of a body clip.
##
## Companion clips: the GLB ships the shape-key tracks (throat, eyelids) as separate
## clips because they were exported separately. An AnimationPlayer plays ONE clip
## at a time, so at construction the companion's blend-shape tracks are copied into
## its body clip (idle + throat, hit + eyelids, death_a + eyelids). One player, one
## clip, nothing to keep in sync, and it works with any speed_scale or seek.
## Only blend-shape tracks are copied: the companion also carries a copy of the
## bone tracks, which would fight the body clip.

const CLIP_IDLE := &"idle"
const CLIP_HOP := &"hop"
const CLIP_EAT := &"eat"
const CLIP_HIT := &"hit"
const CLIP_DEATH_A := &"death_a"
const CLIP_DEATH_B := &"death_b"

## Body clip -> companion clip whose shape-key tracks are merged into it.
const COMPANIONS := {
	&"idle": &"idle-loop_garganta",
	&"hit": &"hit_parpados",
	&"death_a": &"death_a_parpados",
}

## Share of deaths that use death_b (jumps backwards, lands on its back).
const DEFAULT_DEATH_B_CHANCE := 0.10

const _MERGED_META := &"frog_companion_merged"

var death_b_chance: float = DEFAULT_DEATH_B_CHANCE

var _player: AnimationPlayer = null
var _oneshot_active := false
var _dead := false
var _current: StringName = &""
var _rng := RandomNumberGenerator.new()


func _init(model_root: Node, chance: float = DEFAULT_DEATH_B_CHANCE) -> void:
	death_b_chance = chance
	_rng.randomize()
	if model_root == null:
		return
	_player = _find_player(model_root)
	if _player == null:
		return
	merge_companions(_player)
	_set_loop_modes()
	_player.animation_finished.connect(_on_animation_finished)
	_play(CLIP_IDLE, true)


## Clips the frog needs to find in the GLB (body clips and their companions).
static func required_clips() -> Array[StringName]:
	var out: Array[StringName] = [CLIP_IDLE, CLIP_HOP, CLIP_EAT, CLIP_HIT, CLIP_DEATH_A, CLIP_DEATH_B]
	for body: StringName in COMPANIONS:
		out.append(COMPANIONS[body])
	return out


## Copies the blend-shape tracks of each companion clip into its body clip.
## Idempotent: the Animation resources are shared by every instance of the GLB, so
## a meta flag on the body clip stops a second frog from merging again.
static func merge_companions(player: AnimationPlayer) -> void:
	for body_name: StringName in COMPANIONS:
		var comp_name: StringName = COMPANIONS[body_name]
		if not player.has_animation(body_name) or not player.has_animation(comp_name):
			push_warning("FrogAnimator: missing clip %s or %s" % [body_name, comp_name])
			continue
		var body: Animation = player.get_animation(body_name)
		if body.has_meta(_MERGED_META):
			continue
		var comp: Animation = player.get_animation(comp_name)
		for i in range(comp.get_track_count()):
			if comp.track_get_type(i) == Animation.TYPE_BLEND_SHAPE:
				comp.copy_track(i, body)
		body.set_meta(_MERGED_META, true)


## Which death clip a roll in [0, 1) selects. A roll below the chance is death_b.
func pick_death_clip(roll: float) -> StringName:
	return CLIP_DEATH_B if roll < death_b_chance else CLIP_DEATH_A


func is_valid() -> bool:
	return _player != null and is_instance_valid(_player)


func current_clip() -> StringName:
	return _current


func player() -> AnimationPlayer:
	return _player


## Length of the clip currently playing (0 when nothing valid is playing).
func current_length() -> float:
	if not is_valid() or not _player.has_animation(_current):
		return 0.0
	return _player.get_animation(_current).length


# --- BaseEnemy-facing API -------------------------------------------------------

## Called every physics frame by BaseEnemy. The frog only has idle as a resting
## state (hops are started explicitly), so this just returns to idle once any
## one-shot has finished.
func play_state(_horizontal_speed: float) -> void:
	if not is_valid() or _dead or _oneshot_active:
		return
	_play(CLIP_IDLE, true)


func play_idle() -> void:
	if not is_valid() or _dead:
		return
	_play(CLIP_IDLE, true)


func play_jump() -> void:
	if not is_valid() or _dead:
		return
	_play(CLIP_HOP, false)


## Tongue strike. The clip keeps the root still: the body does not lunge.
func play_attack() -> void:
	if not is_valid() or _dead:
		return
	_play(CLIP_EAT, false)


func play_hit() -> void:
	if not is_valid() or _dead:
		return
	_play(CLIP_HIT, false)


## Plays the death clip. `roll` < 0 draws a random one; pass a value in [0, 1) to
## force the outcome (tests, replays).
func play_death(roll: float = -1.0) -> void:
	if not is_valid() or _dead:
		return
	if roll < 0.0:
		roll = _rng.randf()
	_dead = true
	_play(pick_death_clip(roll), false)


# --- Internals ------------------------------------------------------------------

func _set_loop_modes() -> void:
	for clip in required_clips():
		if _player.has_animation(clip):
			_player.get_animation(clip).loop_mode = \
					Animation.LOOP_LINEAR if clip == CLIP_IDLE else Animation.LOOP_NONE


func _play(clip: StringName, looping: bool) -> void:
	if not _player.has_animation(clip):
		return
	if looping and _current == clip and _player.is_playing():
		return
	_current = clip
	_oneshot_active = not looping
	_player.play(clip)


func _on_animation_finished(_clip: StringName) -> void:
	_oneshot_active = false
	if not _dead:
		_play(CLIP_IDLE, true)


static func _find_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found := _find_player(child)
		if found != null:
			return found
	return null
