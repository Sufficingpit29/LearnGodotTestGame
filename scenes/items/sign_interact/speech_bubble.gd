class_name SpeechBubble
extends Node2D

# Pixel font path
const _FONT_PATH  := "res://assets/fonts/PixelOperator8.ttf"
const _FONT_SIZE  := 8

# Layout
const _PAD        := Vector2(10.0, 7.0)  # inner padding around text
const _LINE_GAP   := 2                  # extra pixels between wrapped lines
const _CORNER_R   := 5                  # rounded corner radius (px)
const _ARROW_H    := 8.0                # height of the arrow tail
const _ARROW_W    := 12.0               # half-width of the arrow base
const _BORDER_W   := 2                  # border thickness

# Colours
const _COL_BG     := Color(0.07, 0.06, 0.12, 0.94)
const _COL_BORDER := Color(0.91, 0.87, 0.60, 1.00)
const _COL_TEXT   := Color(1.00, 0.97, 0.84, 1.00)
const _COL_SHADOW := Color(0.00, 0.00, 0.00, 0.45)

# Maximum text width in pixels before lines wrap (0 = unlimited).
var wrap_width: float = 0.0

# Runtime state
var _font    : FontFile
var _lines   : PackedStringArray = []
var _bsize   := Vector2.ZERO   # bubble body size (not including arrow)
var _ascent  := 0.0
var _line_h  := 0.0


func _ready() -> void:
	z_index = 10
	_load_resources()


func _load_resources() -> void:
	_font = load(_FONT_PATH) as FontFile


func set_message(msg: String) -> void:
	if _font == null:
		_load_resources()
	var raw_lines := msg.split("\n") if msg.length() > 0 else PackedStringArray([""])
	_lines = _word_wrap(raw_lines)
	_measure()
	queue_redraw()


# Splits each raw line into wrapped sub-lines that fit within wrap_width.
func _word_wrap(raw: PackedStringArray) -> PackedStringArray:
	if _font == null or wrap_width <= 0.0:
		return raw
	var result: PackedStringArray = []
	for line in raw:
		var words := line.split(" ")
		var current := ""
		for word in words:
			var candidate := (current + " " + word).strip_edges() if current != "" else word
			var w := _font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, _FONT_SIZE).x
			if w > wrap_width and current != "":
				result.append(current)
				current = word
			else:
				current = candidate
		result.append(current)
	return result


func _measure() -> void:
	if _font == null:
		return
	_ascent = _font.get_ascent(_FONT_SIZE)
	_line_h = _font.get_height(_FONT_SIZE)

	var max_w := 0.0
	for ln in _lines:
		var w := _font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, _FONT_SIZE).x
		if w > max_w:
			max_w = w

	var total_h: float = _line_h * _lines.size() + float(_LINE_GAP) * maxi(_lines.size() - 1, 0)
	_bsize = Vector2(max_w + _PAD.x * 2.0, total_h + _PAD.y * 2.0)


func _draw() -> void:
	if _bsize == Vector2.ZERO or _font == null:
		return

	var bw   := _bsize.x
	var bh   := _bsize.y
	var r    := float(_CORNER_R)
	var aw   := _ARROW_W * 0.5
	var bot  := -_ARROW_H          # y of bubble bottom edge
	var top  := bot - bh            # y of bubble top edge
	var left := -bw * 0.5
	var rght := bw * 0.5

	# Single closed polygon: arrow tip → around bubble with chamfered corners
	var pts := PackedVector2Array([
		Vector2(0.0,       0.0),       # arrow tip
		Vector2( aw,       bot),       # arrow base right
		Vector2(rght - r,  bot),       # → bottom-right chamfer start
		Vector2(rght,      bot - r),   # ↑ bottom-right chamfer end
		Vector2(rght,      top + r),   # ↑ top-right chamfer start
		Vector2(rght - r,  top),       # ← top-right chamfer end
		Vector2(left + r,  top),       # ← top-left chamfer start
		Vector2(left,      top + r),   # ↓ top-left chamfer end
		Vector2(left,      bot - r),   # ↓ bottom-left chamfer start
		Vector2(left + r,  bot),       # → bottom-left chamfer end
		Vector2(-aw,       bot),       # arrow base left
	])

	# Shadow: same shape shifted right 1 px, down 2 px
	var shadow_pts := PackedVector2Array()
	for p in pts:
		shadow_pts.append(p + Vector2(1.0, 2.0))
	draw_colored_polygon(shadow_pts, _COL_SHADOW)

	# Fill
	draw_colored_polygon(pts, _COL_BG)

	# Border — close the loop by appending first point
	var border_pts := PackedVector2Array(pts)
	border_pts.append(pts[0])
	draw_polyline(border_pts, _COL_BORDER, float(_BORDER_W), false)

	# Text lines, horizontally centred
	var ty := top + _PAD.y + _ascent
	for ln in _lines:
		var lw := _font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, _FONT_SIZE).x
		draw_string(_font, Vector2(-lw * 0.5, ty), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, _FONT_SIZE, _COL_TEXT)
		ty += _line_h + float(_LINE_GAP)
