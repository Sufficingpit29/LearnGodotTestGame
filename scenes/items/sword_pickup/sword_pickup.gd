extends "res://scenes/items/item_pickup.gd"

func _on_picked_up() -> void:
	# Find the player body that triggered the pickup and give them the sword.
	var player := get_tree().get_first_node_in_group("player")
	if player:
		player.equip_sword()
