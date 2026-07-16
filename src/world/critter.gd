## Fauna menor por bioma — conejos, aves, slimes, bichos (inspirado en capturas).
## Arte procedural propio (no sprites de Terraria).
class_name Critter
extends CharacterBody2D

enum Kind { RABBIT, BIRD, SLIME, DESERT_BUG, SNOW_FLUFF, CORRUPT_BLOB, JUNGLE_BUG }

const GRAVITY: float = 700.0

var kind: Kind = Kind.RABBIT
var display_name: String = "Conejo"
var hp: int = 5
var max_hp: int = 5
var is_dead: bool = false
var player: Node2D = null
var wander_dir: float = 1.0
var wander_timer: float = 0.0
var hop_cd: float = 0.0
var fly_phase: float = 0.0
var base_y: float = 0.0
var sprite: Sprite2D
var body_color: Color = Color.WHITE
var speed: float = 40.0


func setup(k: Kind, p: Node2D = null) -> void:
	kind = k
	player = p
	match kind:
		Kind.RABBIT:
			display_name = "Conejo"
			body_color = Color(0.92, 0.90, 0.88)
			speed = 55.0
			hp = 4
		Kind.BIRD:
			display_name = "Pájaro"
			body_color = Color(0.55, 0.75, 0.95)
			speed = 70.0
			hp = 3
		Kind.SLIME:
			display_name = "Slime Verde"
			body_color = Color(0.35, 0.85, 0.30, 0.9)
			speed = 35.0
			hp = 12
		Kind.DESERT_BUG:
			display_name = "Escarabajo"
			body_color = Color(0.55, 0.40, 0.18)
			speed = 45.0
			hp = 6
		Kind.SNOW_FLUFF:
			display_name = "Fluff de Nieve"
			body_color = Color(0.95, 0.97, 1.0)
			speed = 30.0
			hp = 5
		Kind.CORRUPT_BLOB:
			display_name = "Baba Corrupta"
			body_color = Color(0.65, 0.25, 0.85, 0.9)
			speed = 40.0
			hp = 14
		Kind.JUNGLE_BUG:
			display_name = "Bicho Selvático"
			body_color = Color(0.25, 0.70, 0.35)
			speed = 50.0
			hp = 8
	max_hp = hp


func _ready() -> void:
	z_index = 3
	collision_layer = 0  # no empuja al jugador
	collision_mask = 1 | 8
	_build_sprite()
	_build_collision()
	wander_dir = [-1.0, 1.0].pick_random()
	wander_timer = randf_range(1.0, 3.0)
	base_y = global_position.y
	fly_phase = randf() * TAU


func _build_sprite() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = _make_texture()
	sprite.scale = Vector2(2, 2)
	sprite.centered = true
	sprite.position = Vector2(0, 0)
	add_child(sprite)


func _make_texture() -> ImageTexture:
	var w: int = 12
	var h: int = 10
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	match kind:
		Kind.RABBIT:
			# Cuerpo + orejas
			for x in range(2, 10):
				for y in range(4, 9):
					img.set_pixel(x, y, body_color)
			img.set_pixel(3, 2, body_color)
			img.set_pixel(3, 3, body_color)
			img.set_pixel(8, 2, body_color)
			img.set_pixel(8, 3, body_color)
			img.set_pixel(4, 5, Color(0.1, 0.1, 0.1))
			img.set_pixel(7, 5, Color(0.1, 0.1, 0.1))
		Kind.BIRD:
			for x in range(3, 9):
				for y in range(3, 7):
					img.set_pixel(x, y, body_color)
			img.set_pixel(9, 4, Color(0.95, 0.55, 0.15))
			img.set_pixel(2, 4, body_color.darkened(0.2))
			img.set_pixel(5, 4, Color(0.05, 0.05, 0.08))
		Kind.SLIME, Kind.CORRUPT_BLOB:
			for x in range(1, 11):
				for y in range(3, 10):
					var d: float = absf(x - 5.5) / 5.0 + absf(y - 7.0) / 5.0
					if d < 1.0:
						var c := body_color
						c.a = clampf(1.0 - d * 0.3, 0.6, 1.0)
						img.set_pixel(x, y, c)
			img.set_pixel(4, 5, Color(0.05, 0.05, 0.08, 0.9))
			img.set_pixel(7, 5, Color(0.05, 0.05, 0.08, 0.9))
		Kind.DESERT_BUG, Kind.JUNGLE_BUG:
			for x in range(2, 10):
				for y in range(4, 8):
					img.set_pixel(x, y, body_color)
			img.set_pixel(1, 5, body_color.darkened(0.15))
			img.set_pixel(10, 5, body_color.darkened(0.15))
			img.set_pixel(4, 5, Color(0.1, 0.1, 0.05))
			img.set_pixel(7, 5, Color(0.1, 0.1, 0.05))
		Kind.SNOW_FLUFF:
			for x in range(2, 10):
				for y in range(3, 9):
					if Vector2(x, y).distance_to(Vector2(6, 6)) < 4.2:
						img.set_pixel(x, y, body_color)
			img.set_pixel(4, 5, Color(0.2, 0.25, 0.35))
			img.set_pixel(7, 5, Color(0.2, 0.25, 0.35))
	return ImageTexture.create_from_image(img)


func _build_collision() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(14, 12)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 2)
	add_child(col)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	hop_cd = maxf(0.0, hop_cd - delta)
	wander_timer -= delta
	if wander_timer <= 0.0:
		wander_dir = [-1.0, 1.0].pick_random()
		wander_timer = randf_range(1.2, 3.5)
		if randf() < 0.15:
			wander_dir = 0.0  # pausa

	match kind:
		Kind.BIRD:
			_process_bird(delta)
		Kind.SLIME, Kind.CORRUPT_BLOB:
			_process_slime(delta)
		_:
			_process_walker(delta)

	move_and_slide()
	if sprite:
		if absf(velocity.x) > 5.0:
			sprite.flip_h = velocity.x < 0.0
	queue_redraw()


func _process_walker(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0
		if hop_cd <= 0.0 and absf(wander_dir) > 0.1 and randf() < 0.02:
			velocity.y = -180.0
			hop_cd = 0.8
	velocity.x = wander_dir * speed
	# Huir del jugador si se acerca
	if player and is_instance_valid(player):
		var d: float = global_position.distance_to(player.global_position)
		if d < 80.0:
			wander_dir = signf(global_position.x - player.global_position.x)
			velocity.x = wander_dir * speed * 1.6


func _process_slime(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0
		if hop_cd <= 0.0:
			velocity.y = -220.0 - randf() * 40.0
			velocity.x = wander_dir * speed * 1.4
			hop_cd = randf_range(0.9, 1.6)
	# Squash visual
	if sprite and is_on_floor():
		sprite.scale = sprite.scale.lerp(Vector2(2.3, 1.6), 10.0 * delta)
	elif sprite:
		sprite.scale = sprite.scale.lerp(Vector2(1.8, 2.2), 8.0 * delta)


func _process_bird(delta: float) -> void:
	fly_phase += delta * 3.0
	velocity.x = wander_dir * speed
	velocity.y = sin(fly_phase) * 40.0
	# Mantener altura relativa
	if global_position.y > base_y + 40.0:
		velocity.y = -50.0
	elif global_position.y < base_y - 80.0:
		velocity.y = 40.0
	if player and is_instance_valid(player):
		if global_position.distance_to(player.global_position) < 70.0:
			wander_dir = signf(global_position.x - player.global_position.x)
			velocity.y = -60.0


func take_damage(amount: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
	hp -= amount
	if from_pos != Vector2.ZERO:
		var kick: Vector2 = (global_position - from_pos).normalized() * 120.0
		velocity += kick
	if sprite:
		sprite.modulate = Color(1.5, 0.5, 0.5)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.15)
	if hp <= 0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	collision_mask = 0
	var parent_n := get_parent()
	if kind in [Kind.SLIME, Kind.CORRUPT_BLOB]:
		var g: int = randi_range(1, 2)
		GameManager.add_to_inventory("gel", g)
		GameFX.spawn_item_drop_popup(parent_n, global_position, "gel", g)
	elif randf() < 0.25:
		GameManager.add_to_inventory("tierra", 1)
		GameFX.spawn_item_drop_popup(parent_n, global_position, "tierra", 1)
	GameFX.spawn_death_burst(parent_n, global_position, body_color)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 0.3)
	tw.tween_callback(queue_free)


func _draw() -> void:
	if is_dead or hp >= max_hp:
		return
	var font := ThemeDB.fallback_font
	if font:
		var fs := 9
		var tw: float = font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(-tw * 0.5, -18), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.95, 0.95, 0.9, 0.85))
	var w: float = 20.0
	var h: float = 2.5
	var pos := Vector2(-w / 2.0, -14.0)
	draw_rect(Rect2(pos, Vector2(w, h)), Color(0.08, 0.08, 0.08, 0.8))
	var pct: float = float(hp) / float(max_hp)
	draw_rect(Rect2(pos, Vector2(w * pct, h)), Color(0.30, 0.85, 0.35))
