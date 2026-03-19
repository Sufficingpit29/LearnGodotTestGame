extends TileMapLayer

@export var tile_hp: int = 3

var _health: Dictionary = {}
var _sound_hit: AudioStreamPlayer2D
var _sound_break: AudioStreamPlayer2D


func _ready() -> void:
	add_to_group("cave_rocks")
	_setup_sounds()


func _setup_sounds() -> void:
	var rng_hit := AudioStreamRandomizer.new()
	for i in range(1, 5):
		rng_hit.add_stream(i - 1, load("res://assets/sounds/hitrock%d.mp3" % i))
	_sound_hit = AudioStreamPlayer2D.new()
	_sound_hit.name = "SwordSwipeRockHit"
	_sound_hit.stream = rng_hit
	add_child(_sound_hit)

	var rng_break := AudioStreamRandomizer.new()
	for i in range(1, 3):
		rng_break.add_stream(i - 1, load("res://assets/sounds/rockbreak%d.mp3" % i))
	_sound_break = AudioStreamPlayer2D.new()
	_sound_break.name = "SwordSwipeRockBreak"
	_sound_break.stream = rng_break
	add_child(_sound_break)


func damage_at_world_pos(world_pos: Vector2) -> void:
	var coords := local_to_map(to_local(world_pos))
	if get_cell_source_id(coords) == -1:
		return
	if not _health.has(coords):
		_health[coords] = tile_hp
	_health[coords] -= 1
	if _health[coords] <= 0:
		_health.erase(coords)
		set_cell(coords, -1)
		_sound_break.play()
		_spawn_break_particles(coords, null)
	else:
		_sound_hit.play()


func _spawn_break_particles(coords: Vector2i, _tex: Texture2D) -> void:
	var tile_world_pos := to_global(map_to_local(coords))
	var p := CPUParticles2D.new()
	get_parent().add_child(p)
	p.global_position = tile_world_pos
	p.z_index = 5
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 18
	p.lifetime = 0.6
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.gravity = Vector2(0, 600.0)
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 110.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.0
	# Vary between dusty grey and warm stone colours.
	p.color = Color(0.62, 0.52, 0.40)
	p.color_ramp = _make_fade_gradient()
	await get_tree().create_timer(p.lifetime + 0.5).timeout
	if is_instance_valid(p):
		p.queue_free()


func _make_fade_gradient() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(0.75, 0.65, 0.50, 1.0))
	g.add_point(0.6, Color(0.55, 0.45, 0.35, 0.6))
	g.add_point(1.0, Color(0.40, 0.35, 0.28, 0.0))
	return g

