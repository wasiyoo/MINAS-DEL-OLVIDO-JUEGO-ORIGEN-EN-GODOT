## Ánima del Mit'ayo — empuja vagón espectral por rieles; daño por contacto (GDD).
class_name AnimaMitayo
extends CharacterBody2D

const SPEED: float = 55.0
const DMG: int = 14

var hp: int = 80  # resistente, no "inmune" total
var max_hp: int = 80
var is_dead: bool = false
var player: CharacterBody2D = null
var dir: float = 1.0
var attack_cd: float = 0.0
var sprite: Sprite2D
var cart: Polygon2D
var display_name: String = "Ánima del Mit'ayo"


func _ready() -> void:
	z_index = 3
	collision_layer = 4
	collision_mask = 1
	dir = [-1.0, 1.0].pick_random()
	_build()


func _build() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var img := Image.create(12, 20, false, Image.FORMAT_RGBA8)
	for x in range(2, 10):
		for y in range(4, 18):
			img.set_pixel(x, y, Color(0.55, 0.75, 0.85, 0.55))
	img.set_pixel(4, 7, Color(0.9, 0.95, 1.0, 0.8))
	img.set_pixel(7, 7, Color(0.9, 0.95, 1.0, 0.8))
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.scale = Vector2(2.0, 2.0)
	sprite.modulate = Color(0.7, 0.9, 1.0, 0.75)
	add_child(sprite)
	# Vagón
	cart = Polygon2D.new()
	cart.polygon = PackedVector2Array([
		Vector2(-18, 4), Vector2(18, 4), Vector2(16, 16), Vector2(-16, 16)
	])
	cart.color = Color(0.4, 0.45, 0.5, 0.55)
	cart.position = Vector2(20, 0)
	add_child(cart)
	var light := GameFX.make_point_light(Color(0.5, 0.8, 1.0), 0.55, 0.35)
	add_child(light)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(40, 20)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(10, 6)
	add_child(col)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	attack_cd = maxf(0.0, attack_cd - delta)
	velocity.x = dir * SPEED
	velocity.y = 0.0
	# Rebote en paredes
	if is_on_wall():
		dir *= -1.0
	# Daño por contacto (cíclico, no chase)
	if player and is_instance_valid(player) and attack_cd <= 0.0:
		if global_position.distance_to(player.global_position) < 36.0:
			GameManager.take_damage(DMG)
			attack_cd = 1.4
	move_and_slide()
	if sprite:
		sprite.flip_h = dir < 0.0
		if cart:
			cart.position.x = 20.0 if dir > 0.0 else -20.0
	# Flotación sutil
	sprite.position.y = sin(Time.get_ticks_msec() * 0.005) * 2.0
	queue_redraw()


func take_damage(damage: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
	# Difícil de matar pero no inmune
	hp -= maxi(1, int(damage * 0.6))
	if from_pos != Vector2.ZERO:
		dir = signf(global_position.x - from_pos.x)
	if hp <= 0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	var p := get_parent()
	GameManager.add_to_inventory("hierro", randi_range(1, 3))
	GameManager.change_morality(-5, "Disipaste un mit'ayo… el cerro recuerda")
	GameFX.spawn_item_drop_popup(p, global_position, "hierro", 2)
	GameManager.enemy_killed.emit()
	GameFX.spawn_death_burst(p, global_position, Color(0.5, 0.8, 1.0))
	queue_free()


func _draw() -> void:
	if is_dead:
		return
	var font := ThemeDB.fallback_font
	if font:
		var tw: float = font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		draw_string(font, Vector2(-tw * 0.5, -28), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.7, 0.9, 1.0, 0.85))
