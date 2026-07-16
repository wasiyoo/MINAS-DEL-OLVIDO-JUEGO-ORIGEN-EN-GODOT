## Murciélago de cueva — vuela y embiste al jugador.
class_name Murcielago
extends CharacterBody2D

const SPEED: float = 95.0
const DIVE_SPEED: float = 160.0
const DETECT: float = 220.0
const ATTACK_DMG: int = 6
const ATTACK_CD: float = 1.4

var hp: int = 18
var max_hp: int = 18
var is_dead: bool = false
var player: CharacterBody2D = null
var attack_timer: float = 0.0
var phase: float = 0.0
var sprite: Sprite2D
var display_name: String = "Murciélago"


func _ready() -> void:
	z_index = 4
	collision_layer = 4
	collision_mask = 1
	phase = randf() * TAU
	_build()


func _build() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ptex: Texture2D = PremiumCatalog.build_enemy_texture("bat", 0)
	if ptex:
		sprite.texture = ptex
		sprite.scale = Vector2(1.0, 1.0)
	else:
		var img := Image.create(16, 10, false, Image.FORMAT_RGBA8)
		var body := Color(0.35, 0.28, 0.40)
		for x in range(5, 11):
			for y in range(3, 8):
				img.set_pixel(x, y, body)
		for x in range(0, 5):
			img.set_pixel(x, 4, body.lightened(0.1))
			img.set_pixel(x, 5, body)
		for x in range(11, 16):
			img.set_pixel(x, 4, body.lightened(0.1))
			img.set_pixel(x, 5, body)
		img.set_pixel(6, 4, Color(0.9, 0.15, 0.1))
		img.set_pixel(9, 4, Color(0.9, 0.15, 0.1))
		sprite.texture = ImageTexture.create_from_image(img)
		sprite.scale = Vector2(2.2, 2.2)
	add_child(sprite)
	var shape := CircleShape2D.new()
	shape.radius = 10
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	phase += delta * 6.0
	if not player or not is_instance_valid(player):
		velocity = Vector2(cos(phase) * 40.0, sin(phase * 0.7) * 30.0)
		move_and_slide()
		queue_redraw()
		return
	var to_p: Vector2 = player.global_position - global_position
	var dist: float = to_p.length()
	if dist < DETECT and attack_timer <= 0.0:
		velocity = to_p.normalized() * DIVE_SPEED
		if dist < 22.0:
			GameManager.take_damage(ATTACK_DMG)
			attack_timer = ATTACK_CD
			velocity = -to_p.normalized() * 120.0
	else:
		velocity = Vector2(cos(phase) * SPEED * 0.5, sin(phase) * 40.0)
		if dist < DETECT:
			velocity += to_p.normalized() * 30.0
	move_and_slide()
	if sprite and absf(velocity.x) > 5.0:
		sprite.flip_h = velocity.x < 0.0
	queue_redraw()


func take_damage(damage: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
	hp -= damage
	if from_pos != Vector2.ZERO:
		velocity = (global_position - from_pos).normalized() * 180.0
	if sprite:
		sprite.modulate = Color(1.5, 0.4, 0.4)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.2)
	if hp <= 0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	var p := get_parent()
	GameManager.add_to_inventory("gel", randi_range(1, 2))
	GameFX.spawn_item_drop_popup(p, global_position, "gel", 1)
	if randf() > 0.7:
		GameManager.add_to_inventory("tela", 1)
		GameFX.spawn_item_drop_popup(p, global_position + Vector2(8, -8), "tela", 1)
	GameManager.enemy_killed.emit()
	GameFX.spawn_death_burst(p, global_position, Color(0.4, 0.3, 0.5))
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 0.3)
	tw.tween_callback(queue_free)


func _draw() -> void:
	if is_dead:
		return
	var font := ThemeDB.fallback_font
	if font:
		var tw: float = font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(font, Vector2(-tw * 0.5, -20), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.95, 0.9, 1.0))
	var w := 22.0
	var pos := Vector2(-w / 2.0, -14.0)
	draw_rect(Rect2(pos, Vector2(w, 3)), Color(0.08, 0.08, 0.08, 0.85))
	var pct: float = float(hp) / float(max_hp)
	draw_rect(Rect2(pos, Vector2(w * pct, 3)), Color(0.35, 0.85, 0.35) if pct > 0.35 else Color(0.95, 0.3, 0.15))
