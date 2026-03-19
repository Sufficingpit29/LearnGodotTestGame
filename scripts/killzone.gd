extends Area2D

## How much damage this zone deals per touch. Ignored when instakill is true.
@export var damage := 1
## If true, kills the player instantly regardless of health.
@export var instakill := false
## Force applied away from this zone on a non-lethal hit.
@export var knockback_force := 300.0

func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("take_damage"):
		return

	var knockback_dir := (body.global_position - global_position).normalized()
	if instakill:
		body.take_damage(body.health, knockback_dir * knockback_force)
	else:
		body.take_damage(damage, knockback_dir * knockback_force)

func _on_timer_timeout() -> void:
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()
