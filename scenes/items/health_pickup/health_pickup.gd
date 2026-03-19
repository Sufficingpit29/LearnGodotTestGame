extends "res://scenes/items/item_pickup.gd"

func _can_pickup(body: Node2D) -> bool:
	# Only allow pickup if the player's health is below the maximum.
	return body.is_in_group("player") and body.health < body.MAX_HEALTH

func _on_picked_up() -> void:
	# Find the player body that triggered the pickup and heal them.
	var player := get_tree().get_first_node_in_group("player")
	if player:
		player.heal(2)
