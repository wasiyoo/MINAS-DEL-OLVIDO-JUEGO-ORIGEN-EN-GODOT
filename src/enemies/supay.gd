## El Supay — mini-boss si moralidad baja (GDD).
class_name Supay
extends CharacterBody2D

const SPEED: float = 95.0
const GRAVITY: float = 700.0

var hp: int = 180
var max_hp: int = 180
var is_dead: bool = false
var player: CharacterBody2D = null
var phase: int = 1
var attack_cd: float = 0.0
var lava_cd: float = 0.0
var sprite: Sprite2D
var display_name: String = "El Supay"


func _ready() -> void:
	z_index = 8
	collision_layer = 4
	collision_mask = 1 | 8
	_build()
	GameManager.toast_message.emit(
		"👹 ¡EL SUPAY emerge! El Tío castiga tu codicia…",
		Color(1.0, 0.25, 0.15)
	)


func _build() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var img := Image.create(28, 36, false, Image.FORMAT_RGBA8)
	# Cuerpo de fuego/obsidiana
	for x in range(4, 24):
		for y in range(6, 32):
			var t: float = float(y) / 36.0
			var c := Color(0.15, 0.05, 0.08).lerp(Color(1.0, 0.35, 0.08), t * 0.7)
			if (x + y) % 4 == 0:
				c = Color(1.0, 0.55, 0.1)
			img.set_pixel(x, y, c)
	# Cuernos
	for y in range(0, 8):
		img.set_pixel(6, y, Color(0.3, 0.08, 0.05))
		img.set_pixel(21, y, Color(0.3, 0.08, 0.05))
	img.set_pixel(9, 12, Color(1.0, 0.9, 0.2))
	img.set_pixel(18, 12, Color(1.0, 0.9, 0.2))
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.scale = Vector2(2.4, 2.4)
	add_child(sprite)
	var light := GameFX.make_point_light(Color(1.0, 0.35, 0.1), 1.8, 1.4)
	add_child(light)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(36, 50)
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	attack_cd = maxf(0.0, attack_cd - delta)
	lava_cd = maxf(0.0, lava_cd - delta)
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0
	if player and is_instance_valid(player):
		var to_p: Vector2 = player.global_position - global_position
		velocity.x = signf(to_p.x) * SPEED * (1.2 if phase >= 2 else 1.0)
		if to_p.length() < 40.0 and attack_cd <= 0.0:
			GameManager.take_damage(18 if phase == 1 else 24)
			attack_cd = 1.0
			velocity.y = -220.0
		if lava_cd <= 0.0 and to_p.length() < 200.0:
			_spit_lava()
			lava_cd = 2.8 if phase == 1 else 1.8
	# Fases
	var pct: float = float(hp) / float(max_hp)
	if pct < 0.45:
		phase = 2
	move_and_slide()
	if sprite:
		sprite.modulate = Color(1.0, 0.7 + sin(Time.get_ticks_msec() * 0.01) * 0.3, 0.4)
		if absf(velocity.x) > 5.0:
			sprite.flip_h = velocity.x < 0.0
	queue_redraw()


func _spit_lava() -> void:
	if not player:
		return
	# Proyectil simple: daño si el jugador está en la zona al cabo de un momento
	var target: Vector2 = player.global_position
	GameFX.spawn_dust_burst(get_parent(), global_position + Vector2(0, -20), Color(1.0, 0.4, 0.1), 8)
	var warn := Sprite2D.new()
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for x in range(8):
		for y in range(8):
			img.set_pixel(x, y, Color(1.0, 0.3, 0.05, 0.7))
	warn.texture = ImageTexture.create_from_image(img)
	warn.global_position = target
	warn.scale = Vector2(3, 3)
	warn.z_index = 20
	get_parent().add_child(warn)
	var tw := create_tween()
	tw.tween_property(warn, "scale", Vector2(5, 5), 0.45)
	tw.tween_callback(func():
		if player and is_instance_valid(player) and player.global_position.distance_to(target) < 40.0:
			GameManager.take_damage(12)
		GameFX.spawn_dust_burst(get_parent(), target, Color(1.0, 0.35, 0.05), 14)
		if is_instance_valid(warn):
			warn.queue_free()
	)


func take_damage(damage: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
	# Más daño con pico obsidiana / herramientas fuertes
	var mult: float = 1.0
	if GameManager.has_item("pico_obsidiana") or GameManager.has_item("pico_infernal"):
		mult = 1.5
	if GameManager.has_item("dinamita"):
		mult = maxf(mult, 1.2)
	hp -= int(damage * mult)
	if from_pos != Vector2.ZERO:
		velocity = (global_position - from_pos).normalized() * 100.0 + Vector2(0, -80)
	if sprite:
		sprite.modulate = Color(2.0, 0.5, 0.3)
	if hp <= 0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	var p := get_parent()
	GameManager.set_story_flag("supay_defeated")
	GameManager.change_morality(15, "Derrotaste al Supay")
	GameManager.add_to_inventory("obsidiana", randi_range(4, 8))
	GameManager.add_to_inventory("piedra_infernal", randi_range(2, 5))
	GameManager.add_to_inventory("oro", randi_range(5, 12))
	GameFX.spawn_item_drop_popup(p, global_position, "obsidiana", 5)
	GameFX.spawn_item_drop_popup(p, global_position + Vector2(0, -16), "oro", 8)
	GameManager.enemy_killed.emit()
	GameFX.spawn_death_burst(p, global_position, Color(1.0, 0.3, 0.1))
	GameManager.toast_message.emit("👹 El Supay se disuelve… El Tío te observa en silencio.", Color(1.0, 0.5, 0.3))
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 0.8)
	tw.tween_callback(queue_free)


func _draw() -> void:
	if is_dead:
		return
	var font := ThemeDB.fallback_font
	if font:
		var tw: float = font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(font, Vector2(-tw * 0.5, -55), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.4, 0.2))
	var w := 70.0
	var pos := Vector2(-w / 2.0, -48.0)
	draw_rect(Rect2(pos - Vector2(1, 1), Vector2(w + 2, 7)), Color(0.1, 0.02, 0.02))
	draw_rect(Rect2(pos, Vector2(w, 5)), Color(0.25, 0.08, 0.05))
	var pct: float = float(hp) / float(max_hp)
	draw_rect(Rect2(pos, Vector2(w * pct, 5)), Color(1.0, 0.25, 0.1) if pct > 0.3 else Color(1.0, 0.7, 0.15))
