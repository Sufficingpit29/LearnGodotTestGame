extends Area2D

## A generic item pickup script that can be used for various collectible items in the game. It handles the visual and audio feedback when an item is collected, as well as interaction with the player character.

# This function can be overridden in the editor to add custom behavior when the item is picked up.
func _on_picked_up():
	pass

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var pickup_sound: AudioStreamPlayer2D = $PickupSound

# Checks if the player should be able to pick up the item, for custom pickup conditions (e.g. only if the player has a certain item or is in a certain state). By default, it allows all pickups.
func _can_pickup(_body: Node2D) -> bool:
	return true

# Default behavior when the item is picked up: disable the collision shape, play the pickup animation and sound, then remove the item from the scene.
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and _can_pickup(body):
		# Disable the item's visual and collision components to prevent further interactions.
		animated_sprite.visible = false
		$CollisionShape2D.set_deferred("disabled", true)

		# Call the custom pickup behavior defined in the editor.
		_on_picked_up()

		# Play the pickup sound effect and wait for it to finish before freeing the item.
		pickup_sound.play()
		await pickup_sound.finished
		queue_free()
