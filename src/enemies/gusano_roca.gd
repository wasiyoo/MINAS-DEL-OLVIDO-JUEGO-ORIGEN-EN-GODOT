## Gusano de Roca — emerge del suelo en el inframundo (GDD).
class_name GusanoRoca
extends CharacterBody2D

const SPEED: float = 85.0
const DMG: int = 16
const BURROW_CD: float = 3.5

var hp: int = 65
var max_hp: int = 65
var is_dead: bool = false
var player: CharacterBody2D = null
var burrowed: bool = true
var burrow_timer: float = 1.0
var attack_cd: float = 0.0
var sprite: Sprite2D
var display_name: String = "Gusano de Roca"


func _ready() -> void:
	z_index = 3
	collision_layer = 4
	collision_mask = 1
	_build()


func _build() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var img := Image.create(28, 10, false, Image.FORMAT_RGBA8)
	var c := Color(0.55, 0.35, 0.22)
	for x in range(28):
		for y in range(2, 8):
			var wave: float = sin(x * 0.5) * 1.5
			var yy: int = clampi(int(y + wave * 0.3), 0, 9)
			img.set_pixel(x, yy, c if x % 3 != 0 else c.darkened(0.15))
	# Cabeza
	for x in range(22, 28):
		for y in range(1, 9):
			img.set_pixel(x, y, Color(0.7, 0.3, 0.15))
	img.set_pixel(26, 3, Color(1.0, 0.2, 0.1))
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.scale = Vector2(2.0, 2.0)
	add_child(sprite)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(48, 14)
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	attack_cd = maxf(0.0, attack_cd - delta)
	burrow_timer -= delta
	if burrowed:
		visible = false
		collision_layer = 0
		velocity = Vector2.ZERO
		if burrow_timer <= 0.0 and player and is_instance_valid(player):
			# Emerger cerca del jugador
			global_position = player.global_position + Vector2(randf_range(-80, 80), 0)
			burrowed = false
			visible = true
			collision_layer = 4
			burrow_timer = 2.5
			velocity.y = -200.0
			GameFX.spawn_dust_burst(get_parent(), global_position, Color(0.55, 0.35, 0.2), 12)
		return
	if not is_on_floor():
		velocity.y += 800.0 * delta
	else:
		velocity.y = 0.0
		if player and is_instance_valid(player):
			var dx: float = player.global_position.x - global_position.x
			velocity.x = signf(dx) * SPEED
			if absf(dx) < 40.0 and attack_cd <= 0.0:
				GameManager.take_damage(DMG)
				attack_cd = 1.2
		if burrow_timer <= 0.0:
			burrowed = true
			burrow_timer = BURROW_CD
			GameFX.spawn_dust_burst(get_parent(), global_position, Color(0.5, 0.3, 0.15), 8)
	move_and_slide()
	if sprite and absf(velocity.x) > 5.0:
		sprite.flip_h = velocity.x < 0.0
	queue_redraw()


func take_damage(damage: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead or burrowed:
		return
	hp -= damage
	if from_pos != Vector2.ZERO:
		velocity.x = signf(global_position.x - from_pos.x) * 120.0
	if hp <= 0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	var p := get_parent()
	GameManager.add_to_inventory("piedra", randi_range(3, 6))
	GameManager.add_to_inventory("obsidiana", randi_range(0, 2))
	GameFX.spawn_item_drop_popup(p, global_position, "piedra", 4)
	GameManager.enemy_killed.emit()
	GameFX.spawn_death_burst(p, global_position, Color(0.6, 0.35, 0.2))
	queue_free()


func _draw() -> void:
	if is_dead or burrowed:
		return
	var font := ThemeDB.fallback_font
	if font:
		var tw: float = font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		draw_string(font, Vector2(-tw * 0.5, -24), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.95, 0.7, 0.4))
	var w := 36.0
	var pos := Vector2(-w / 2.0, -18.0)
	draw_rect(Rect2(pos, Vector2(w, 3)), Color(0.1, 0.05, 0.05, 0.85))
	var pct: float = float(hp) / float(max_hp)
	draw_rect(Rect2(pos, Vector2(w * pct, 3)), Color(0.85, 0.4, 0.15))
