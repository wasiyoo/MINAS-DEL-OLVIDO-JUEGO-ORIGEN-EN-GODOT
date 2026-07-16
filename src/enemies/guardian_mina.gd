## Guardián de la Mina — Mini-boss de las Minas Antiguas.
## Versión poderosa del MineroErrante. Grande, lento y devastador.
## Barra de vida siempre visible. Usa sprite corrupto agrandado.
class_name GuardianMina
extends CharacterBody2D

const SPEED: float = 40.0
const GRAVITY: float = 820.0
const DETECTION_RANGE: float = 260.0
const ATTACK_RANGE: float = 55.0
const ATTACK_COOLDOWN: float = 1.8
const ATTACK_DAMAGE: int = 18
const CHARGE_COOLDOWN: float = 5.0  # embestida ocasional
const PATROL_TIME: float = 4.0
const KNOCKBACK_FORCE: float = 140.0
const CHARGE_SPEED: float = 220.0

enum State { PATROL, CHASE, ATTACK, CHARGE, HURT, DEAD }
var current_state: State = State.PATROL

var hp: int = 90
var max_hp: int = 90
var is_dead: bool = false

var player: CharacterBody2D = null
var patrol_dir: float = 1.0
var patrol_timer: float = 0.0
var attack_timer: float = 0.0
var charge_timer: float = 0.0
var hurt_timer: float = 0.0
var charge_cooldown_timer: float = CHARGE_COOLDOWN
var is_charging: bool = false

var sprite: Sprite2D
var aura_light: PointLight2D
var boss_bar_offset: Vector2 = Vector2(-35, -55)


func _ready() -> void:
	_build_sprite()
	_build_light()
	_build_collision()
	collision_layer = 4
	collision_mask  = 1 | 8
	patrol_dir = [-1.0, 1.0].pick_random()
	patrol_timer = PATROL_TIME


func _build_sprite() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	# Intentar cargar el sprite corrupto (más grande)
	var tex := load("res://assets/sprites/minero_corrupto.png") as Texture2D
	if tex:
		sprite.texture = tex
		sprite.scale = Vector2(0.26, 0.26)
		sprite.modulate = Color(1.0, 0.55, 0.55, 0.92)
	else:
		sprite.texture = _make_guardian_texture()
	sprite.centered = true
	sprite.position = Vector2(0, -6)
	add_child(sprite)


func _make_guardian_texture() -> ImageTexture:
	var img := Image.create(34, 52, false, Image.FORMAT_RGBA8)
	# Armadura oscura rojo-marrón, grande y maciza
	for x in range(2, 32):
		for y in range(0, 14):
			img.set_pixel(x, y, Color(0.42, 0.14, 0.10))
	# Cuernos anchos
	for y in range(0, 8):
		img.set_pixel(0, y, Color(0.28, 0.08, 0.05))
		img.set_pixel(1, y, Color(0.30, 0.10, 0.06))
		img.set_pixel(32, y, Color(0.28, 0.08, 0.05))
		img.set_pixel(33, y, Color(0.30, 0.10, 0.06))
	# Linterna apagada (roja)
	for x in range(14, 20):
		for y in range(3, 8):
			img.set_pixel(x, y, Color(0.80, 0.12, 0.08, 0.90))
	# Cara amenazante
	for x in range(8, 26):
		for y in range(14, 22):
			img.set_pixel(x, y, Color(0.62, 0.42, 0.28))
	# Ojos rojo ardiente (más grandes)
	for p in [Vector2i(11, 17), Vector2i(12, 17), Vector2i(13, 17),
			  Vector2i(20, 17), Vector2i(21, 17), Vector2i(22, 17)]:
		img.set_pixel(p.x, p.y, Color(1.0, 0.06, 0.04))
	# Barba larga y apelmazada
	for x in range(10, 24):
		for y in range(22, 32):
			img.set_pixel(x, y, Color(0.30, 0.14, 0.08))
	# Torso macizo con armadura
	for x in range(4, 30):
		for y in range(30, 48):
			img.set_pixel(x, y, Color(0.38, 0.12, 0.08))
	# Remaches de armadura
	for rv in [Vector2i(6,33), Vector2i(12,33), Vector2i(18,33), Vector2i(24,33),
			   Vector2i(6,40), Vector2i(12,40), Vector2i(18,40), Vector2i(24,40)]:
		img.set_pixel(rv.x, rv.y, Color(0.62, 0.55, 0.48))
	# Piernas gruesas
	for x in range(5, 15):
		for y in range(48, 52):
			img.set_pixel(x, y, Color(0.28, 0.10, 0.06))
	for x in range(19, 29):
		for y in range(48, 52):
			img.set_pixel(x, y, Color(0.28, 0.10, 0.06))
	# Pico enorme
	for x in range(28, 34):
		for y in range(22, 30):
			img.set_pixel(x, y, Color(0.55, 0.52, 0.48, 0.85))
	for y in range(30, 38):
		img.set_pixel(30, y, Color(0.40, 0.28, 0.14, 0.80))
		img.set_pixel(31, y, Color(0.40, 0.28, 0.14, 0.80))
	return ImageTexture.create_from_image(img)


func _build_light() -> void:
	var sz: int = 192
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var center := Vector2(sz / 2.0, sz / 2.0)
	for x in range(sz):
		for y in range(sz):
			var d: float = Vector2(x, y).distance_to(center) / (sz / 2.0)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d * d, 0.0, 1.0)))
	aura_light = PointLight2D.new()
	aura_light.texture = ImageTexture.create_from_image(img)
	aura_light.texture_scale = 1.2
	aura_light.energy = 0.45
	aura_light.color = Color(0.85, 0.12, 0.08)
	add_child(aura_light)


func _build_collision() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(26, 44)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 3)
	add_child(col)


func _physics_process(delta: float) -> void:
	if is_dead: return

	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 600.0)

	attack_timer         = maxf(0.0, attack_timer - delta)
	hurt_timer           = maxf(0.0, hurt_timer - delta)
	charge_cooldown_timer = maxf(0.0, charge_cooldown_timer - delta)
	if is_charging:
		charge_timer = maxf(0.0, charge_timer - delta)
		if charge_timer <= 0.0:
			is_charging = false

	_update_state()
	_execute_state(delta)

	# Pulso de aura ominoso
	aura_light.energy = 0.45 + sin(Time.get_ticks_msec() * 0.002) * 0.15

	move_and_slide()
	queue_redraw()


func _update_state() -> void:
	if current_state == State.DEAD: return
	if current_state == State.HURT and hurt_timer > 0.0: return
	if is_charging and current_state == State.CHARGE: return

	if not player or not is_instance_valid(player):
		current_state = State.PATROL
		return

	var dist: float = global_position.distance_to(player.global_position)
	if dist <= ATTACK_RANGE:
		current_state = State.ATTACK
	elif dist <= DETECTION_RANGE:
		# Embestida si el cooldown está listo y hay distancia media
		if charge_cooldown_timer <= 0.0 and dist > 80.0:
			_start_charge()
		else:
			current_state = State.CHASE
	else:
		current_state = State.PATROL


func _start_charge() -> void:
	current_state = State.CHARGE
	is_charging = true
	charge_timer = 0.7
	charge_cooldown_timer = CHARGE_COOLDOWN
	# Flash de aviso
	sprite.modulate = Color(2.0, 0.3, 0.3)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.2)


func _execute_state(delta: float) -> void:
	match current_state:
		State.PATROL: _do_patrol(delta)
		State.CHASE:  _do_chase()
		State.CHARGE: _do_charge()
		State.ATTACK: _do_attack()
		State.HURT:   velocity.x *= 0.85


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


func _do_charge() -> void:
	if not player or not is_instance_valid(player): return
	var dir: float = signf(player.global_position.x - global_position.x)
	velocity.x = dir * CHARGE_SPEED
	sprite.flip_h = dir < 0.0
	# Daño de embestida al contacto
	if player.global_position.distance_to(global_position) < ATTACK_RANGE and attack_timer <= 0.0:
		GameManager.take_damage(int(ATTACK_DAMAGE * 1.5))
		attack_timer = ATTACK_COOLDOWN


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
	# Resistencia: recibe 20% menos de daño
	var actual_dmg: int = maxi(1, int(damage * 0.80))
	hp -= actual_dmg
	if from_pos != Vector2.ZERO:
		var kb := (global_position - from_pos).normalized()
		velocity = kb * KNOCKBACK_FORCE * 0.6 + Vector2(0, -50)
	current_state = State.HURT
	hurt_timer = 0.2
	sprite.modulate = Color(1.8, 0.4, 0.4)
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
	# Drops generosos (mini-boss)
	var parent_n := get_parent()
	var drops: Array = [
		["hierro", randi_range(2, 4)],
		["oro", randi_range(1, 3)],
		["gel", randi_range(2, 5)],
	]
	if randf() > 0.55:
		drops.append(["demonita", randi_range(1, 3)])
	if randf() > 0.4:
		drops.append(["carbon", 3])
	for d in drops:
		GameManager.add_to_inventory(d[0], d[1])
		GameFX.spawn_item_drop_popup(parent_n, global_position + Vector2(randf_range(-18, 18), randf_range(-16, 0)), d[0], d[1])
	GameFX.spawn_coin_burst(parent_n, global_position + Vector2(0, -10), randi_range(8, 20), randi_range(1, 3))
	GameManager.enemy_killed.emit()
	GameManager.set_story_flag("guardian_defeated")
	GameManager.change_morality(8, "Derrotaste al Guardián con honor")
	GameFX.spawn_death_burst(parent_n, global_position, Color(0.95, 0.20, 0.12))
	GameFX.spawn_pickup_text(parent_n, global_position + Vector2(0, -28), "☠ GUARDIÁN COLONIAL DERROTADO", Color(1.0, 0.45, 0.25))
	GameManager.toast_message.emit(
		"El Gran Altar de El Tío te espera en las profundidades… [F]",
		Color(0.95, 0.55, 0.35)
	)
	if aura_light:
		aura_light.energy = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "modulate:a", 0.0, 1.0)
	tw.tween_property(sprite, "scale", sprite.scale * 1.5, 0.5)
	tw.set_parallel(false)
	tw.tween_interval(0.35)
	tw.tween_callback(queue_free)


# Barra de vida SIEMPRE visible (incluso con HP lleno, es un boss)
func _draw() -> void:
	if is_dead:
		return
	var w: float = 60.0
	var h: float = 5.0
	var pos := Vector2(-w / 2.0, -62.0)
	var name_str := "Guardián de la Mina"
	var font := ThemeDB.fallback_font
	if font:
		var fs := 11
		var tw: float = font.get_string_size(name_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(-tw * 0.5, -74), name_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.55, 0.45))
	draw_rect(Rect2(pos - Vector2(1, 1), Vector2(w + 2, h + 2)), Color(0.08, 0.05, 0.05))
	draw_rect(Rect2(pos, Vector2(w, h)), Color(0.25, 0.08, 0.06))
	var pct: float = float(hp) / float(max_hp)
	var bar_color := Color(0.75, 0.12, 0.08) if pct > 0.3 else Color(0.95, 0.55, 0.05)
	draw_rect(Rect2(pos, Vector2(w * pct, h)), bar_color)
