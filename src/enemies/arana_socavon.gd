## Araña de Socavón — cae del techo y embiste (GDD).
class_name AranaSocavon
extends CharacterBody2D

const GRAVITY: float = 900.0
const SPEED: float = 100.0
const DMG: int = 11

var hp: int = 28
var max_hp: int = 28
var is_dead: bool = false
var player: CharacterBody2D = null
var hanging: bool = true
var attack_cd: float = 0.0
var sprite: Sprite2D
var web_line: Line2D
var hang_origin: Vector2
var display_name: String = "Araña de Socavón"


func _ready() -> void:
	z_index = 4
	collision_layer = 4
	collision_mask = 1 | 8
	hang_origin = global_position
	_build()


func _build() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var img := Image.create(16, 12, false, Image.FORMAT_RGBA8)
	var c := Color(0.55, 0.2, 0.15)
	for x in range(4, 12):
		for y in range(3, 10):
			img.set_pixel(x, y, c)
	# Patas
	for i in range(4):
		img.set_pixel(2 + i, 5 + i % 2, c.darkened(0.1))
		img.set_pixel(13 - i, 5 + i % 2, c.darkened(0.1))
	img.set_pixel(6, 5, Color(1.0, 0.9, 0.2))
	img.set_pixel(9, 5, Color(1.0, 0.9, 0.2))
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.scale = Vector2(2.0, 2.0)
	add_child(sprite)
	web_line = Line2D.new()
	web_line.width = 1.0
	web_line.default_color = Color(0.85, 0.85, 0.9, 0.6)
	web_line.z_index = -1
	add_child(web_line)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 14)
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	attack_cd = maxf(0.0, attack_cd - delta)
	if hanging:
		velocity = Vector2.ZERO
		web_line.points = PackedVector2Array([Vector2(0, -40), Vector2.ZERO])
		if player and is_instance_valid(player):
			if absf(player.global_position.x - global_position.x) < 50.0 \
					and player.global_position.y > global_position.y \
					and player.global_position.y - global_position.y < 140.0:
				hanging = false
				velocity.y = 200.0
		move_and_slide()
		queue_redraw()
		return
	web_line.points = PackedVector2Array()
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0
		if player and is_instance_valid(player):
			var dx: float = player.global_position.x - global_position.x
			velocity.x = signf(dx) * SPEED
			if absf(dx) < 28.0 and attack_cd <= 0.0:
				GameManager.take_damage(DMG)
				attack_cd = 1.0
	move_and_slide()
	if sprite and absf(velocity.x) > 5.0:
		sprite.flip_h = velocity.x < 0.0
	queue_redraw()


func take_damage(damage: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
	hp -= damage
	hanging = false
	if from_pos != Vector2.ZERO:
		velocity = (global_position - from_pos).normalized() * 150.0
	if sprite:
		sprite.modulate = Color(1.5, 0.4, 0.4)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.15)
	if hp <= 0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	var p := get_parent()
	GameManager.add_to_inventory("tela", randi_range(1, 2))
	GameFX.spawn_item_drop_popup(p, global_position, "tela", 1)
	GameManager.enemy_killed.emit()
	GameFX.spawn_death_burst(p, global_position, Color(0.6, 0.2, 0.15))
	queue_free()


func _draw() -> void:
	if is_dead:
		return
	var font := ThemeDB.fallback_font
	if font:
		var tw: float = font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		draw_string(font, Vector2(-tw * 0.5, -22), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.95, 0.7, 0.6))
	var w := 24.0
	var pos := Vector2(-w / 2.0, -16.0)
	draw_rect(Rect2(pos, Vector2(w, 3)), Color(0.1, 0.05, 0.05, 0.85))
	var pct: float = float(hp) / float(max_hp)
	draw_rect(Rect2(pos, Vector2(w * pct, 3)), Color(0.9, 0.3, 0.2))
