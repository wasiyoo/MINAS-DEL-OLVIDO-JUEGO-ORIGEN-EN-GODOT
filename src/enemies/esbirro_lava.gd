## Esbirro de Lava — Enemigo de las Profundidades.
## Criatura nacida de la lava. Rápida, agresiva, con aura de fuego.
class_name EsbirroLava
extends CharacterBody2D

const SPEED: float = 110.0
const GRAVITY: float = 820.0
const DETECTION_RANGE: float = 240.0
const ATTACK_RANGE: float = 35.0
const ATTACK_COOLDOWN: float = 0.9
const ATTACK_DAMAGE: int = 14
const PATROL_TIME: float = 2.0
const KNOCKBACK_FORCE: float = 180.0
const JUMP_ON_DETECT_CHANCE: float = 0.3

enum State { PATROL, CHASE, ATTACK, HURT, DEAD }
var current_state: State = State.PATROL

var hp: int = 48
var max_hp: int = 48
var is_dead: bool = false

var player: CharacterBody2D = null
var patrol_dir: float = 1.0
var patrol_timer: float = 0.0
var attack_timer: float = 0.0
var hurt_timer: float = 0.0
var aura_time: float = 0.0

var sprite: Sprite2D
var lava_light: PointLight2D
var embers: GPUParticles2D


func _ready() -> void:
	_build_sprite()
	_build_light()
	_build_embers()
	_build_collision()
	collision_layer = 4
	collision_mask  = 1 | 8
	patrol_dir = [-1.0, 1.0].pick_random()
	patrol_timer = PATROL_TIME


func _build_sprite() -> void:
	var img := Image.create(26, 38, false, Image.FORMAT_RGBA8)
	# Cuerpo de roca ígnea (gris oscuro con venas naranjas)
	for x in range(3, 23):
		for y in range(2, 32):
			var c := Color(0.22, 0.12, 0.08)
			# Venas de lava
			if (x + y) % 6 == 0 or (x * 2 + y) % 9 == 0:
				c = Color(0.90, 0.40, 0.05)
			img.set_pixel(x, y, c)
	# Cabeza redonda
	for x in range(6, 20):
		for y in range(0, 10):
			img.set_pixel(x, y, Color(0.28, 0.15, 0.09))
	# Ojos brillantes naranja-rojo
	for p in [Vector2i(9, 4), Vector2i(10, 4), Vector2i(15, 4), Vector2i(16, 4)]:
		img.set_pixel(p.x, p.y, Color(1.0, 0.55, 0.05))
	for p in [Vector2i(9, 3), Vector2i(15, 3)]:
		img.set_pixel(p.x, p.y, Color(1.0, 0.85, 0.45, 0.70))
	# Garras (roca fundida)
	for x in range(0, 4):
		for y in range(18, 26):
			img.set_pixel(x, y, Color(0.80, 0.30, 0.05, 0.85))
	for x in range(22, 26):
		for y in range(18, 26):
			img.set_pixel(x, y, Color(0.80, 0.30, 0.05, 0.85))
	# Piernas cortas pero anchas
	for x in range(4, 11):
		for y in range(32, 38):
			img.set_pixel(x, y, Color(0.20, 0.10, 0.06))
	for x in range(15, 22):
		for y in range(32, 38):
			img.set_pixel(x, y, Color(0.20, 0.10, 0.06))

	sprite = Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)


func _build_light() -> void:
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var center := Vector2(sz / 2.0, sz / 2.0)
	for x in range(sz):
		for y in range(sz):
			var d: float = Vector2(x, y).distance_to(center) / (sz / 2.0)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d * d, 0.0, 1.0)))
	lava_light = PointLight2D.new()
	lava_light.texture = ImageTexture.create_from_image(img)
	lava_light.texture_scale = 1.0
	lava_light.energy = 0.80
	lava_light.color = Color(1.0, 0.42, 0.06)
	add_child(lava_light)


func _build_embers() -> void:
	embers = GPUParticles2D.new()
	embers.amount = 12
	embers.lifetime = 0.7
	embers.explosiveness = 0.0
	embers.emitting = true
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 60.0
	mat.initial_velocity_min = 15.0
	mat.initial_velocity_max = 40.0
	mat.gravity = Vector3(0, -50, 0)
	mat.scale_min = 1.5
	mat.scale_max = 3.0
	mat.color = Color(1.0, 0.50, 0.08)
	embers.process_material = mat
	add_child(embers)


func _build_collision() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 32)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 2)
	add_child(col)


func _physics_process(delta: float) -> void:
	if is_dead: return

	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 700.0)

	attack_timer = maxf(0.0, attack_timer - delta)
	hurt_timer   = maxf(0.0, hurt_timer - delta)
	aura_time   += delta

	_update_state()
	_execute_state()

	# Pulso de luz ardiente
	lava_light.energy = 0.80 + sin(aura_time * 6.0) * 0.20
	lava_light.color = Color(
		1.0,
		clampf(0.35 + sin(aura_time * 4.0) * 0.10, 0.25, 0.55),
		0.05
	)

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
		current_state = State.CHASE
	else:
		current_state = State.PATROL


func _execute_state() -> void:
	match current_state:
		State.PATROL: _do_patrol()
		State.CHASE:  _do_chase()
		State.ATTACK: _do_attack()
		State.HURT:   pass


func _do_patrol() -> void:
	velocity.x = patrol_dir * SPEED * 0.4
	if is_on_wall():
		patrol_dir *= -1.0
		patrol_timer = PATROL_TIME
	sprite.flip_h = patrol_dir < 0.0


func _do_chase() -> void:
	if not player or not is_instance_valid(player): return
	var dir: float = signf(player.global_position.x - global_position.x)
	velocity.x = dir * SPEED
	# Salto si el jugador está más arriba
	if player.global_position.y < global_position.y - 40 and is_on_floor():
		velocity.y = -300.0
	sprite.flip_h = dir < 0.0


func _do_attack() -> void:
	if attack_timer > 0.0:
		velocity.x *= 0.8
		return
	if player and is_instance_valid(player):
		GameManager.take_damage(ATTACK_DAMAGE)
		attack_timer = ATTACK_COOLDOWN
		# Lanzarse hacia el jugador
		var dir: float = signf(player.global_position.x - global_position.x)
		velocity = Vector2(dir * SPEED * 1.5, -150.0)


func take_damage(damage: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead: return
	hp -= damage
	if from_pos != Vector2.ZERO:
		var kb := (global_position - from_pos).normalized()
		velocity = kb * KNOCKBACK_FORCE + Vector2(0, -70)
	current_state = State.HURT
	hurt_timer = 0.2
	sprite.modulate = Color(1.6, 0.5, 0.2)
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
	var drops: Array = [["piedra", randi_range(1, 2)], ["ceniza", randi_range(1, 3)]]
	if randf() > 0.55:
		drops.append(["piedra_infernal", 1])
	if randf() > 0.50:
		drops.append(["oro", 1])
	if randf() > 0.65:
		drops.append(["obsidiana", 1])
	for d in drops:
		GameManager.add_to_inventory(d[0], d[1])
		GameFX.spawn_item_drop_popup(parent_n, global_position + Vector2(randf_range(-14, 14), randf_range(-10, 2)), d[0], d[1])
	GameFX.spawn_coin_burst(parent_n, global_position, randi_range(2, 10), 1 if randf() > 0.7 else 0)
	GameManager.enemy_killed.emit()
	GameFX.spawn_death_burst(parent_n, global_position, Color(1.0, 0.40, 0.08))

	if embers:
		embers.emitting = false
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "modulate", Color(1.0, 0.5, 0.1, 0.0), 0.5)
	if lava_light:
		tw.tween_property(lava_light, "energy", 0.0, 0.4)
	tw.tween_property(sprite, "scale", Vector2(1.4, 0.4), 0.3)
	tw.set_parallel(false)
	tw.tween_callback(queue_free)


func _draw() -> void:
	if is_dead:
		return
	var name_str := "Esbirro de Lava"
	var font := ThemeDB.fallback_font
	if font:
		var fs := 10
		var tw: float = font.get_string_size(name_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(-tw * 0.5, -36), name_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.75, 0.45))
	var w: float = 24.0
	var h: float = 3.5
	var pos := Vector2(-w / 2.0, -28.0)
	draw_rect(Rect2(pos, Vector2(w, h)), Color(0.08, 0.05, 0.05, 0.85))
	var pct: float = float(hp) / float(max_hp)
	draw_rect(Rect2(pos, Vector2(w * pct, h)), Color(0.95, 0.38, 0.05) if pct > 0.35 else Color(1.0, 0.75, 0.15))
