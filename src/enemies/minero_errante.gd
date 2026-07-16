## Minero Errante — Enemigo base mejorado (v2).
## Esqueleto fantasmal de un minero muerto. Usa sprite PNG si existe.
class_name MineroErrante
extends CharacterBody2D

# ─── Constantes ───
const SPEED: float = 60.0
const GRAVITY: float = 820.0
const DETECTION_RANGE: float = 200.0
const ATTACK_RANGE: float = 38.0
const ATTACK_COOLDOWN: float = 1.2
const ATTACK_DAMAGE: int = 8
const PATROL_TIME: float = 3.0
const KNOCKBACK_FORCE: float = 200.0

# ─── Estado ───
enum State { PATROL, CHASE, ATTACK, HURT, DEAD }
var current_state: State = State.PATROL

var hp: int = 35
var max_hp: int = 35
var is_dead: bool = false

var player: CharacterBody2D = null
var patrol_dir: float = 1.0
var patrol_timer: float = 0.0
var attack_timer: float = 0.0
var hurt_timer: float = 0.0

# ─── Nodos ───
var sprite: Sprite2D
var light_green: PointLight2D  # luz verde espectral


func _ready() -> void:
	_build_sprite()
	_build_light()
	_build_collision()

	collision_layer = 4
	collision_mask  = 1 | 8  # sólidos + plataformas

	patrol_timer = PATROL_TIME
	patrol_dir = [-1.0, 1.0].pick_random()


# ═══════════════════════════════════════════════════════════════════════════════
#  VISUAL
# ═══════════════════════════════════════════════════════════════════════════════

func _build_sprite() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ptex: Texture2D = PremiumCatalog.build_enemy_texture("minero", 0)
	if ptex == null:
		ptex = PremiumCatalog.build_enemy_texture("zombie", 0)
	if ptex:
		sprite.texture = ptex
		sprite.scale = Vector2(1.0, 1.0)
		sprite.modulate = Color(0.75, 1.0, 0.75, 0.92)
	else:
		var tex := load("res://assets/sprites/minero_corrupto.png") as Texture2D
		if tex:
			sprite.texture = tex
			sprite.scale = Vector2(0.18, 0.18)
			sprite.modulate = Color(0.75, 1.0, 0.75, 0.88)
		else:
			sprite.texture = _make_corrupted_texture()
	# CharacterBody2D: origen ≈ centro del cuerpo
	sprite.centered = true
	sprite.position = Vector2(0, -4)
	sprite.set_meta("base_y", sprite.position.y)
	add_child(sprite)


func _make_corrupted_texture() -> ImageTexture:
	var img := Image.create(28, 42, false, Image.FORMAT_RGBA8)
	# Casco roto (marrón verdoso oxidado)
	for x in range(3, 25):
		for y in range(0, 10):
			img.set_pixel(x, y, Color(0.38, 0.40, 0.18, 0.85))
	# Grieta
	for y in range(1, 9):
		img.set_pixel(13, y, Color(0.12, 0.08, 0.03, 0.9))
	# Cuernos rotos
	for y in range(0, 5):
		img.set_pixel(1, y, Color(0.50, 0.38, 0.16, 0.75))
		img.set_pixel(25, y, Color(0.50, 0.38, 0.16, 0.75))
	# Linterna verde espectral
	for x in range(11, 17):
		for y in range(2, 6):
			img.set_pixel(x, y, Color(0.20, 0.90, 0.35, 0.90))
	# Cuerpo fantasmal verde
	for x in range(5, 23):
		for y in range(10, 34):
			var a: float = randf_range(0.60, 0.82)
			img.set_pixel(x, y, Color(0.22, 0.62, 0.30, a))
	# Ojos rojos brillantes
	for p in [Vector2i(9, 6), Vector2i(10, 6), Vector2i(17, 6), Vector2i(18, 6)]:
		img.set_pixel(p.x, p.y, Color(1.0, 0.08, 0.05))
	# Huesos en manos
	for x in range(23, 27):
		for y in range(16, 22):
			img.set_pixel(x, y, Color(0.88, 0.85, 0.78, 0.75))
	# Piernas difusas
	for x in range(6, 22):
		for y in range(34, 42):
			var a: float = maxf(0.05, 0.60 - float(y - 34) * 0.08)
			img.set_pixel(x, y, Color(0.20, 0.55, 0.28, a))
	# Pico roto
	for x in range(22, 28):
		for y in range(12, 17):
			img.set_pixel(x, y, Color(0.45, 0.43, 0.40, 0.65))
	return ImageTexture.create_from_image(img)


func _build_light() -> void:
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var center := Vector2(sz / 2.0, sz / 2.0)
	for x in range(sz):
		for y in range(sz):
			var d: float = Vector2(x, y).distance_to(center) / (sz / 2.0)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d * d, 0.0, 1.0)))

	light_green = PointLight2D.new()
	light_green.texture = ImageTexture.create_from_image(img)
	light_green.texture_scale = 0.8
	light_green.energy = 0.55
	light_green.color = Color(0.25, 0.95, 0.40)
	add_child(light_green)


func _build_collision() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 34)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 2)
	add_child(col)


# ═══════════════════════════════════════════════════════════════════════════════
#  GAME LOOP
# ═══════════════════════════════════════════════════════════════════════════════

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 600.0)

	attack_timer = maxf(0.0, attack_timer - delta)
	hurt_timer   = maxf(0.0, hurt_timer - delta)

	_update_state()
	_execute_state(delta)

	# Bob sutil sin despegar del suelo
	if sprite:
		var base_y: float = float(sprite.get_meta("base_y", sprite.position.y))
		if not sprite.has_meta("base_y"):
			sprite.set_meta("base_y", sprite.position.y)
			base_y = sprite.position.y
		sprite.position.y = base_y + sin(Time.get_ticks_msec() * 0.003 + global_position.x) * 1.2
	if light_green:
		light_green.energy = 0.55 + sin(Time.get_ticks_msec() * 0.005) * 0.12

	move_and_slide()
	queue_redraw()


func _update_state() -> void:
	if current_state == State.DEAD:
		return
	if current_state == State.HURT and hurt_timer > 0.0:
		return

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


func _execute_state(delta: float) -> void:
	match current_state:
		State.PATROL: _do_patrol(delta)
		State.CHASE:  _do_chase()
		State.ATTACK: _do_attack()
		State.HURT:   pass


func _do_patrol(delta: float) -> void:
	velocity.x = patrol_dir * SPEED * 0.5
	patrol_timer -= delta
	if patrol_timer <= 0.0 or is_on_wall():
		patrol_dir *= -1.0
		patrol_timer = PATROL_TIME
	sprite.flip_h = patrol_dir < 0.0


func _do_chase() -> void:
	if not player or not is_instance_valid(player):
		return
	var dir: float = signf(player.global_position.x - global_position.x)
	velocity.x = dir * SPEED
	sprite.flip_h = dir < 0.0


func _do_attack() -> void:
	if attack_timer > 0.0:
		velocity.x = 0.0
		return
	if player and is_instance_valid(player):
		GameManager.take_damage(ATTACK_DAMAGE)
		attack_timer = ATTACK_COOLDOWN
		velocity.x = 0.0


# ═══════════════════════════════════════════════════════════════════════════════
#  RECIBIR DAÑO
# ═══════════════════════════════════════════════════════════════════════════════

func take_damage(damage: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
	hp -= damage

	if from_pos != Vector2.ZERO:
		var kb: Vector2 = (global_position - from_pos).normalized()
		velocity = kb * KNOCKBACK_FORCE + Vector2(0, -80)

	current_state = State.HURT
	hurt_timer = 0.3

	sprite.modulate = Color(1.5, 0.3, 0.3)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.25)

	if hp <= 0:
		_die()


func _die() -> void:
	is_dead = true
	current_state = State.DEAD
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO

	var parent_n := get_parent()
	var drops: Array = [
		["piedra", randi_range(1, 2)],
		["gel", randi_range(1, 3)],
	]
	if randf() > 0.6:
		drops.append(["hierro", 1])
	if randf() > 0.85:
		drops.append(["carbon", 2])
	for d in drops:
		GameManager.add_to_inventory(d[0], d[1])
		GameFX.spawn_item_drop_popup(parent_n, global_position + Vector2(randf_range(-12, 12), randf_range(-8, 4)), d[0], d[1])
	if randf() > 0.55:
		var cop: int = randi_range(1, 8)
		GameManager.total_gold += 0  # monedas visuales (oro de juego ya aparte)
		GameFX.spawn_coin_burst(parent_n, global_position + Vector2(0, -6), cop, 1 if randf() > 0.85 else 0)

	GameManager.enemy_killed.emit()
	GameFX.spawn_death_burst(parent_n, global_position, Color(0.35, 0.85, 0.40))

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.45)
	tw.tween_property(sprite, "scale", Vector2(0.1, 0.1), 0.4)
	if light_green:
		tw.tween_property(light_green, "energy", 0.0, 0.3)
	tw.set_parallel(false)
	tw.tween_callback(queue_free)


# ═══════════════════════════════════════════════════════════════════════════════
#  BARRA DE VIDA
# ═══════════════════════════════════════════════════════════════════════════════

func _draw() -> void:
	if is_dead:
		return
	# Nombre + barra (estilo capturas Terraria)
	var name_str := "Minero Errante"
	var font := ThemeDB.fallback_font
	var fs := 10
	if font:
		var tw: float = font.get_string_size(name_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(-tw * 0.5, -38), name_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.95, 0.95, 0.9))
	var w: float = 28.0
	var h: float = 3.5
	var pos := Vector2(-w / 2.0, -32.0)
	draw_rect(Rect2(pos, Vector2(w, h)), Color(0.08, 0.08, 0.08, 0.85))
	var pct: float = float(hp) / float(max_hp)
	draw_rect(Rect2(pos, Vector2(w * pct, h)), Color(0.25, 0.85, 0.30) if pct > 0.35 else Color(0.90, 0.20, 0.15))
