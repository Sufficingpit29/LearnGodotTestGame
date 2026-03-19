extends Node

var score := 0
@onready var score_label: Label = $HUD/ScoreLabel

func add_score(points: int) -> void:
	score += points
	print("Score: %d" % score)
	score_label.text = "Score: %d" % score
	
@onready var hpsprite: AnimatedSprite2D = $HUD/HPSprite

func _ready() -> void:
	var player = get_tree().get_first_node_in_group("player")
	player.health_change.connect(update_health_display)

	# Start with the health display showing the player's initial health
	update_health_display(player.health, 0)

func update_health_display(current_health: int, _damage_amount: int) -> void:
	print("Health changed: %d" % current_health)
	hpsprite.frame = current_health
