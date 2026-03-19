extends "res://scenes/creatures/creature.gd"

var direction := 1

@onready var raycast_left: RayCast2D = $RayCastLeft
@onready var raycast_right: RayCast2D = $RayCastRight
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

func _on_physics(_delta: float) -> void:
	# Reverse direction when hitting a wall.
	if raycast_left.is_colliding():
		direction = 1
		animated_sprite.flip_h = false
	elif raycast_right.is_colliding():
		direction = -1
		animated_sprite.flip_h = true

	# Walk horizontally (knockback_velocity is blended in by the base class).
	velocity.x = direction * move_speed
