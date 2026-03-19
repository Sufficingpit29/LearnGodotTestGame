extends CharacterBody2D

const SPEED = 130.0
const JUMP_VELOCITY = -300.0
const MAX_HEALTH = 4
const INVUL_TIME = 0.8
const INVUL_FLASH_RATE = 0.1
const COYOTE_TIME = 0.12
const SWORD_DAMAGE = 1
const SWORD_KNOCKBACK = 220.0
const BOB_STEP = 0.5
const BOB_HOLD = 0.25

var dead := false
var health := MAX_HEALTH
var invul_timer := 0.0
var coyote_timer := 0.0
var attacking := false
var facing_dir := 1
var has_sword := false
var bob_time := 0.0
var bob_offset := 0.0
var bob_dir := 1
var sword_origin_x := 0.0
var sword_origin_y := 0.0
var sword_area_origin_x := 0.0
var attack_col_origin_x := 0.0

@onready var body_sprite: AnimatedSprite2D = $BodySprite
@onready var sword_sprite: AnimatedSprite2D = $SwordSprite
@onready var sword_area: Area2D = $SwordArea
@onready var attack_area_col: CollisionShape2D = $SwordArea/AttackAreaCollision
@onready var jump_sound: AudioStreamPlayer2D = $JumpSound
@onready var hurt_sound: AudioStreamPlayer2D = $HurtSound
@onready var swipe_miss: AudioStreamPlayer2D = $SwordSwipeMiss
@onready var swipe_rock_hit: AudioStreamPlayer2D = $SwordSwipeRockHit
@onready var swipe_rock_break: AudioStreamPlayer2D = $SwordSwipeRockBreak
@onready var swipe_hit: AudioStreamPlayer2D = $SwordSwipeHit
@onready var swipe_kill: AudioStreamPlayer2D = $SwordSwipeKill

func _ready() -> void:
	sword_origin_x = abs(sword_sprite.position.x)
	sword_origin_y = sword_sprite.position.y
	sword_area_origin_x = sword_area.position.x
	attack_col_origin_x = abs(attack_area_col.position.x)
	# Hide sword until picked up.
	sword_sprite.visible = false
	attack_area_col.disabled = true
	_update_sword_facing()

func _process(delta: float) -> void:
	# Sword idle bob.
	if has_sword and not attacking and not dead:
		bob_time += delta
		if bob_time >= BOB_HOLD:
			bob_time = 0.0
			bob_dir = -bob_dir
			bob_offset = BOB_STEP * bob_dir
		sword_sprite.position.y = sword_origin_y + bob_offset

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
		coyote_timer -= delta
	else:
		coyote_timer = COYOTE_TIME

	if not dead:
		# Handle attack input.
		if has_sword and Input.is_action_just_pressed("attack") and not attacking:
			_start_attack()

		# Handle jump.
		if Input.is_action_just_pressed("jump") and coyote_timer > 0:
			velocity.y = JUMP_VELOCITY
			jump_sound.play()

		# Get the input direction and handle the movement/deceleration.
		var direction := Input.get_axis("move_left", "move_right")

		# Update facing direction.
		if direction != 0:
			facing_dir = int(sign(direction))
			_update_sword_facing()

		# Flip the sprite based on the facing direction.
		body_sprite.flip_h = facing_dir < 0

		# Play the appropriate animation.
		if not is_on_floor():
			body_sprite.play("jump")
		elif direction != 0:
			body_sprite.play("run")
		else:
			body_sprite.play("idle")

		# Move the character.
		if direction:
			velocity.x = direction * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)

		# Invulnerability flash.
		if invul_timer > 0.0:
			invul_timer -= delta
			body_sprite.modulate.a = 0.0 if fmod(invul_timer, INVUL_FLASH_RATE * 2.0) < INVUL_FLASH_RATE else 1.0
		else:
			body_sprite.modulate.a = 1.0

	move_and_slide()


func equip_sword() -> void:
	has_sword = true
	sword_sprite.visible = true
	attack_area_col.disabled = false


func _update_sword_facing() -> void:
	sword_sprite.position.x = sword_origin_x * facing_dir
	sword_area.position.x = sword_area_origin_x * facing_dir
	sword_sprite.flip_h = facing_dir < 0
	sword_sprite.z_index = 6 if facing_dir > 0 else 4
	attack_area_col.position.x = attack_col_origin_x * facing_dir


func _start_attack() -> void:
	attacking = true
	sword_sprite.position.y = sword_origin_y
	sword_sprite.play("attack")
	await get_tree().physics_frame
	if dead:
		sword_sprite.play("idle")
		attacking = false
		return
	_resolve_attack_hits()


func _resolve_attack_hits() -> void:
	# Direct shape query — reliable one-shot hit detection, no monitoring timing issues.
	var space := get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = attack_area_col.shape
	query.transform = attack_area_col.global_transform
	query.collision_mask = sword_area.collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.exclude = [get_rid()]
	var results := space.intersect_shape(query)

	var hit_count := 0
	var kill_count := 0

	for result in results:
		var collider: Object = result["collider"]
		var parent: Node = collider.get_parent()
		if not is_instance_valid(parent) or not parent.has_method("take_damage"):
			continue
		var h = parent.get("health")
		var knockback: Vector2 = (parent.global_position - global_position).normalized() * SWORD_KNOCKBACK
		parent.take_damage(SWORD_DAMAGE, knockback)
		if h != null and h - SWORD_DAMAGE <= 0:
			kill_count += 1
		else:
			hit_count += 1

	# Check for cave rock tile hits.
	var rock_hit := false
	var cave_rocks: Node = get_tree().get_first_node_in_group("cave_rocks")
	if cave_rocks:
		var rock_query := PhysicsShapeQueryParameters2D.new()
		rock_query.shape = attack_area_col.shape
		rock_query.transform = attack_area_col.global_transform
		rock_query.collision_mask = 1
		rock_query.collide_with_areas = false
		rock_query.collide_with_bodies = true
		rock_query.exclude = [get_rid()]
		for rresult in space.intersect_shape(rock_query):
			var c: Node = rresult["collider"] as Node
			if c == null:
				continue
			# Collider could be the TileMapLayer itself or an internal body child.
			var rock_node: Node = null
			if c.is_in_group("cave_rocks"):
				rock_node = c
			elif is_instance_valid(c.get_parent()) and c.get_parent().is_in_group("cave_rocks"):
				rock_node = c.get_parent()
			if rock_node == null:
				continue
			rock_node.damage_at_world_pos(attack_area_col.global_position)
			rock_hit = true
			break

	if kill_count > 0:
		swipe_kill.play()
	elif hit_count > 0:
		swipe_hit.play()
	elif not rock_hit:
		swipe_miss.play()

	await sword_sprite.animation_finished
	if dead:
		sword_sprite.play("idle")
		attacking = false
		return
	sword_sprite.play("return")
	await sword_sprite.animation_finished
	sword_sprite.play("idle")
	attacking = false


signal health_change(new_health: int, damage_amount: int)

func heal(amount: int) -> void:
	if health >= MAX_HEALTH or dead:
		return
	health += amount
	if health > MAX_HEALTH:
		health = MAX_HEALTH
	health_change.emit(health, -amount)

func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO) -> void:
	if invul_timer > 0.0 or dead:
		return
	hurt_sound.play()
	health -= amount
	health_change.emit(health, amount)
	if health <= 0:
		die()
		return
	velocity += knockback
	invul_timer = INVUL_TIME


func die() -> void:
	if dead:
		return
	dead = true
	Engine.time_scale = 0.5
	get_node("BodyCollision").queue_free()
	velocity = Vector2(-100, -400)
	var tween := create_tween()
	tween.tween_property(self, "rotation_degrees", -360.0, 0.8)
	await get_tree().create_timer(1.2, true, false, true).timeout
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()
