extends Area2D

# Sign message — press Enter in the Inspector for line breaks.
# Lines longer than max_bubble_width pixels will wrap automatically.
@export_multiline var message: String = "..."
@export var max_bubble_width: float = 120.0

# y-offset so the arrow tip sits just above the sign sprite
const _BUBBLE_OFFSET_Y := -8.0

var _bubble: SpeechBubble


func _ready() -> void:
	_bubble = SpeechBubble.new()
	add_child(_bubble)
	_bubble.position = Vector2(0.0, _BUBBLE_OFFSET_Y)
	_bubble.wrap_width = max_bubble_width
	_bubble.set_message(message)
	_bubble.visible = false
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_bubble.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_bubble.visible = false

