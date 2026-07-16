## Sombra del Socavón — solo existe en oscuridad (GDD).
class_name SombraSocavon
extends CharacterBody2D

const SPEED: float = 70.0
const DMG: int = 12
const DETECT: float = 160.0

var hp: int = 22
var max_hp: int = 22
var is_dead: bool = false
var player: CharacterBody2D = null
var attack_cd: float = 0.0
var sprite: Sprite2D
var display_name: String = "Sombra del Socavón"
var fade: float = 0.0


func _ready() -> void:
	z_index = 6
	collision_layer = 4
	collision_mask = 1
	_build()


func _build() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var img := Image.create(14, 22, false, Image.FORMAT_RGBA8)
	for x in range(14):
		for y in range(22):
			var d: float = absf(x - 7.0) / 6.0 + absf(y - 12.0) / 12.0
			if d < 1.0:
				img.set_pixel(x, y, Color(0.08, 0.05, 0.12, 0.55 + (1.0 - d) * 0.4))
	img.set_pixel(5, 8, Color(0.6, 0.2, 0.8, 0.9))
	img.set_pixel(9, 8, Color(0.6, 0.2, 0.8, 0.9))
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.scale = Vector2(2.2, 2.2)
	add_child(sprite)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 24)
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	attack_cd = maxf(0.0, attack_cd - delta)
	# Desaparece si hay mucha luz (linterna fuerte / no cueva)
	var darkness: float = GameManager.darkness_level
	if darkness < 0.55:
		fade = maxf(0.0, fade - delta * 2.0)
		if sprite:
			sprite.modulate.a = fade
		if fade <= 0.05:
			queue_free()
		return
	fade = minf(1.0, fade + delta * 1.5)
	if sprite:
		sprite.modulate.a = fade * 0.9
		sprite.modulate = Color(0.5 + sin(Time.get_ticks_msec() * 0.01) * 0.1, 0.3, 0.7, sprite.modulate.a)

	if player and is_instance_valid(player):
		var to_p: Vector2 = player.global_position - global_position
		if to_p.length() < DETECT:
			velocity = to_p.normalized() * SPEED
			if to_p.length() < 26.0 and attack_cd <= 0.0:
				GameManager.take_damage(DMG)
				attack_cd = 1.3
				velocity = -to_p.normalized() * 80.0
		else:
			velocity = velocity.lerp(Vector2.ZERO, 3.0 * delta)
	move_and_slide()
	queue_redraw()


func take_damage(damage: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
	# Más daño si hay luz (player nearby with light implied by low darkness)
	var mult: float = 1.0 + (1.0 - GameManager.darkness_level) * 1.5
	hp -= int(damage * mult)
	if from_pos != Vector2.ZERO:
		velocity = (global_position - from_pos).normalized() * 140.0
	if hp <= 0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	var p := get_parent()
	GameManager.add_to_inventory("gel", 1)
	GameFX.spawn_death_burst(p, global_position, Color(0.4, 0.15, 0.55))
	GameManager.enemy_killed.emit()
	queue_free()


func _draw() -> void:
	if is_dead or fade < 0.3:
		return
	var font := ThemeDB.fallback_font
	if font:
		var tw: float = font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		draw_string(font, Vector2(-tw * 0.5, -28), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.7, 0.5, 0.9, fade))
