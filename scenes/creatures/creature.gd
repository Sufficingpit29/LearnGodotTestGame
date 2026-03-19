extends CharacterBody2D

@export var max_health: int = 2
@export var move_speed: float = 60.0

const KNOCKBACK_DURATION = 0.18
const FLASH_DURATION = 0.08

var health: int
var dead := false
var knockback_timer := 0.0

func _ready() -> void:
	health = max_health
	_on_ready()

# Override in subclass for extra setup.
func _on_ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	# Apply gravity even when dead so knockback arc plays out.
	if not is_on_floor():
		velocity += get_gravity() * delta

	if dead:
		# Decelerate and slide until queue_free fires.
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
		move_and_slide()
		return

	# During knockback, skip AI movement so it can't override the impulse.
	if knockback_timer > 0.0:
		knockback_timer -= delta
		# Decelerate horizontal knockback quickly.
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	else:
		_on_physics(delta)

	move_and_slide()

# Override in subclass for movement logic.
func _on_physics(_delta: float) -> void:
	pass

func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO) -> void:
	if dead:
		return
	health -= amount
	velocity = knockback
	knockback_timer = KNOCKBACK_DURATION
	_flash_damage()
	if health <= 0:
		die()

func _flash_damage() -> void:
	modulate = Color(1.5, 0.2, 0.2)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, FLASH_DURATION)

func die() -> void:
	if dead:
		return
	dead = true
	_on_die()
	# Wait long enough for the flash and knockback arc to be visible.
	await get_tree().create_timer(0.25).timeout
	queue_free()

# Override in subclass for death effects.
func _on_die() -> void:
	pass
