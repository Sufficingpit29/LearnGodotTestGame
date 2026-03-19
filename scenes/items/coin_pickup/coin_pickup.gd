extends "res://scenes/items/item_pickup.gd"

@onready var game_manager: Node = %GameManager

func _on_picked_up() -> void:
	print("Coin collected!")
	game_manager.add_score(1)
