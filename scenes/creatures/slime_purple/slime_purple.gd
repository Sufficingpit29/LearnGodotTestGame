extends "res://scenes/creatures/creature.gd"

# How close the player must be before the slime wakes up.
const DETECTION_RANGE := 120.0
# Upward impulse applied when jumping over an obstacle.
const JUMP_VELOCITY := -220.0
# How far ahead (in pixels) to cast the wall-detection ray.
const WALL_LOOK_DIST := 14.0
# Minimum time between jumps so the slime doesn't spam-jump.
const JUMP_COOLDOWN := 0.65

enum State { WAIT, POPUP, CHASE }

var state := State.WAIT
var jump_timer := 0.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

func _on_ready() -> void:
	animated_sprite.animation_finished.connect(_on_animation_finished)
	animated_sprite.play("waiting")

func _on_animation_finished() -> void:
	# Popup is a one-shot animation; once it ends, start chasing.
	if state == State.POPUP:
		state = State.CHASE

func _on_physics(delta: float) -> void:
	jump_timer = max(jump_timer - delta, 0.0)

	match state:
		State.WAIT:
			_state_wait()
			# Halt any residual horizontal movement.
			velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		State.POPUP:
			# Stay still while the popup animation plays.
			velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		State.CHASE:
			_state_chase()

func _state_wait() -> void:
	var player := _get_player()
	if player == null:
		return
	if global_position.distance_to(player.global_position) <= DETECTION_RANGE:
		state = State.POPUP
		animated_sprite.play("popup")

func _state_chase() -> void:
	var player := _get_player()
	if player == null:
		return

	var dir: float = sign(player.global_position.x - global_position.x)
	animated_sprite.flip_h = dir < 0
	velocity.x = dir * move_speed

	# Jump to clear a wall obstacle when safely on the floor.
	if is_on_floor() and jump_timer <= 0.0 and _wall_ahead(dir):
		velocity.y = JUMP_VELOCITY
		jump_timer = JUMP_COOLDOWN

	# Drive animation based on whether we're airborne.
	if not is_on_floor():
		animated_sprite.play("jump")
	else:
		animated_sprite.play("idle")

# Cast a horizontal ray in the movement direction to detect walls/obstacles.
func _wall_ahead(dir: float) -> bool:
	var space_state := get_world_2d().direct_space_state
	# Cast from slightly above centre so we don't clip the floor itself.
	var origin := global_position + Vector2(0.0, -4.0)
	var target := origin + Vector2(dir * WALL_LOOK_DIST, 0.0)
	var query := PhysicsRayQueryParameters2D.create(origin, target)
	query.exclude = [get_rid()]
	# Layer 1 is world geometry / tilemaps.
	query.collision_mask = 1
	return not space_state.intersect_ray(query).is_empty()

func _get_player() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null
	return players[0] as Node2D
