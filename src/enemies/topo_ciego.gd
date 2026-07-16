## Topo Ciego — Enemigo de las Minas Superficiales.
## Pequeña criatura ciega que excava bloques de tierra hacia el jugador.
class_name TopoCiego
extends CharacterBody2D

const SPEED: float = 45.0
const GRAVITY: float = 820.0
const DETECTION_RANGE: float = 160.0
const ATTACK_RANGE: float = 30.0
const ATTACK_COOLDOWN: float = 1.5
const ATTACK_DAMAGE: int = 6
const PATROL_TIME: float = 2.5
const KNOCKBACK_FORCE: float = 160.0
const DIG_COOLDOWN: float = 0.8   # tiempo entre golpes de excavación

enum State { PATROL, CHASE, DIG, ATTACK, HURT, DEAD }
var current_state: State = State.PATROL

var hp: int = 22
var max_hp: int = 22
var is_dead: bool = false

var player: CharacterBody2D = null
var world: WorldMap = null
var patrol_dir: float = 1.0
var patrol_timer: float = 0.0
var attack_timer: float = 0.0
var hurt_timer: float = 0.0
var dig_timer: float = 0.0

var sprite: Sprite2D


func _ready() -> void:
	_build_sprite()
	_build_collision()
	collision_layer = 4
	collision_mask  = 1 | 8
	patrol_timer = PATROL_TIME
	patrol_dir = [-1.0, 1.0].pick_random()


func _build_sprite() -> void:
	var img := Image.create(22, 18, false, Image.FORMAT_RGBA8)
	# Cuerpo marrón oscuro robusto (forma de topo)
	for x in range(2, 20):
		for y in range(4, 16):
			img.set_pixel(x, y, Color(0.32, 0.20, 0.10))
	# Hocico / morro más oscuro
	for x in range(16, 22):
		for y in range(6, 12):
			img.set_pixel(x, y, Color(0.22, 0.13, 0.06))
	# Garras excavadoras (color gris)
	for x in range(18, 22):
		for y in range(2, 7):
			img.set_pixel(x, y, Color(0.60, 0.58, 0.55))
	for x in range(18, 22):
		for y in range(11, 16):
			img.set_pixel(x, y, Color(0.60, 0.58, 0.55))
	# Sin ojos (ciego) — solo una cicatriz
	img.set_pixel(15, 8, Color(0.55, 0.20, 0.15))
	img.set_pixel(16, 8, Color(0.55, 0.20, 0.15))
	img.set_pixel(15, 9, Color(0.55, 0.20, 0.15))
	# Pelaje texturizado
	for x in range(2, 16):
		for y in range(5, 15):
			if randi() % 5 == 0:
				img.set_pixel(x, y, Color(0.40, 0.26, 0.13))

	sprite = Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)


func _build_collision() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 14)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 1)
	add_child(col)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 600.0)

	attack_timer = maxf(0.0, attack_timer - delta)
	hurt_timer   = maxf(0.0, hurt_timer - delta)
	dig_timer    = maxf(0.0, dig_timer - delta)

	_update_state()
	_execute_state(delta)
	move_and_slide()
	queue_redraw()


func _update_state() -> void:
	if current_state == State.DEAD: return
	if current_state == State.HURT and hurt_timer > 0.0: return

	if not player or not is_instance_valid(player):
		current_state = State.PATROL
		return

	var dist: float = global_position.distance_to(player.global_position)
	if dist <= ATTACK_RANGE:
		current_state = State.ATTACK
	elif dist <= DETECTION_RANGE:
		# Si hay un bloque en el camino, excavar
		if _is_block_ahead():
			current_state = State.DIG
		else:
			current_state = State.CHASE
	else:
		current_state = State.PATROL


func _is_block_ahead() -> bool:
	if not world or not player:
		return false
	var dir: float = signf(player.global_position.x - global_position.x)
	var check_pos := global_position + Vector2(dir * 20, 0)
	var tp := world.world_to_tile(check_pos)
	var block := world.get_block_at(tp)
	return block in [WorldMap.BlockType.DIRT, WorldMap.BlockType.STONE, WorldMap.BlockType.COAL]


func _execute_state(delta: float) -> void:
	match current_state:
		State.PATROL: _do_patrol(delta)
		State.CHASE:  _do_chase()
		State.DIG:    _do_dig()
		State.ATTACK: _do_attack()
		State.HURT:   pass


func _do_patrol(delta: float) -> void:
	velocity.x = patrol_dir * SPEED * 0.4
	patrol_timer -= delta
	if patrol_timer <= 0.0 or is_on_wall():
		patrol_dir *= -1.0
		patrol_timer = PATROL_TIME
	sprite.flip_h = patrol_dir < 0.0


func _do_chase() -> void:
	if not player or not is_instance_valid(player): return
	var dir: float = signf(player.global_position.x - global_position.x)
	velocity.x = dir * SPEED
	sprite.flip_h = dir < 0.0


func _do_dig() -> void:
	if not world or not player or not is_instance_valid(player): return
	velocity.x = 0.0
	if dig_timer <= 0.0:
		var dir: float = signf(player.global_position.x - global_position.x)
		var check_pos := global_position + Vector2(dir * 20, 0)
		var tp := world.world_to_tile(check_pos)
		world.damage_block(tp, 2)
		dig_timer = DIG_COOLDOWN
		# Efecto de sacudida al excavar
		sprite.position.x = dir * 3.0
	else:
		sprite.position.x = lerp(sprite.position.x, 0.0, 0.3)
	sprite.flip_h = signf(player.global_position.x - global_position.x) < 0.0


func _do_attack() -> void:
	if attack_timer > 0.0:
		velocity.x = 0.0
		return
	if player and is_instance_valid(player):
		GameManager.take_damage(ATTACK_DAMAGE)
		attack_timer = ATTACK_COOLDOWN
		velocity.x = 0.0


func take_damage(damage: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead: return
	hp -= damage
	if from_pos != Vector2.ZERO:
		var kb := (global_position - from_pos).normalized()
		velocity = kb * KNOCKBACK_FORCE + Vector2(0, -60)
	current_state = State.HURT
	hurt_timer = 0.25
	sprite.modulate = Color(1.5, 0.3, 0.3)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.2)
	if hp <= 0:
		_die()


func _die() -> void:
	is_dead = true
	current_state = State.DEAD
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	var parent_n := get_parent()
	var t_amt: int = randi_range(1, 3)
	var g_amt: int = randi_range(1, 2)
	GameManager.add_to_inventory("tierra", t_amt)
	GameManager.add_to_inventory("gel", g_amt)
	GameFX.spawn_item_drop_popup(parent_n, global_position + Vector2(-8, 0), "tierra", t_amt)
	GameFX.spawn_item_drop_popup(parent_n, global_position + Vector2(8, -6), "gel", g_amt)
	if randf() > 0.7:
		GameManager.add_to_inventory("carbon", 1)
		GameFX.spawn_item_drop_popup(parent_n, global_position + Vector2(0, -14), "carbon", 1)
	GameManager.enemy_killed.emit()
	GameFX.spawn_death_burst(parent_n, global_position, Color(0.55, 0.38, 0.22))
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.4)
	tw.tween_property(sprite, "scale", Vector2(0.2, 0.2), 0.35)
	tw.set_parallel(false)
	tw.tween_callback(queue_free)


func _draw() -> void:
	if is_dead:
		return
	var name_str := "Topo Ciego"
	var font := ThemeDB.fallback_font
	if font:
		var fs := 10
		var tw: float = font.get_string_size(name_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(-tw * 0.5, -22), name_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.95, 0.95, 0.9))
	var w: float = 22.0
	var h: float = 3.0
	var pos := Vector2(-w / 2.0, -16.0)
	draw_rect(Rect2(pos, Vector2(w, h)), Color(0.08, 0.08, 0.08, 0.85))
	var pct: float = float(hp) / float(max_hp)
	draw_rect(Rect2(pos, Vector2(w * pct, h)), Color(0.30, 0.85, 0.30) if pct > 0.35 else Color(0.90, 0.45, 0.10))
