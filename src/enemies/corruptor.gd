## Corruptor — enemigo de la corrupción; embiste y deja demonita.
class_name Corruptor
extends CharacterBody2D

const SPEED: float = 110.0
const GRAVITY: float = 850.0
const DETECT: float = 240.0
const DMG: int = 12

var hp: int = 55
var max_hp: int = 55
var is_dead: bool = false
var player: CharacterBody2D = null
var attack_cd: float = 0.0
var charge_cd: float = 0.0
var sprite: Sprite2D
var display_name: String = "Corruptor"


func _ready() -> void:
	z_index = 4
	collision_layer = 4
	collision_mask = 1 | 8
	_build()


func _build() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ptex: Texture2D = PremiumCatalog.build_enemy_texture("corrupt", 0)
	if ptex:
		sprite.texture = ptex
		sprite.scale = Vector2(1.0, 1.0)
		sprite.modulate = Color(0.95, 0.8, 1.0)
	else:
		var img := Image.create(20, 28, false, Image.FORMAT_RGBA8)
		var purp := Color(0.55, 0.2, 0.75)
		for x in range(4, 16):
			for y in range(4, 24):
				img.set_pixel(x, y, purp if (x + y) % 3 != 0 else purp.lightened(0.1))
		img.set_pixel(7, 10, Color(1.0, 0.2, 0.9))
		img.set_pixel(12, 10, Color(1.0, 0.2, 0.9))
		sprite.texture = ImageTexture.create_from_image(img)
		sprite.scale = Vector2(2.0, 2.0)
		sprite.modulate = Color(0.9, 0.75, 1.0)
	add_child(sprite)
	var light := GameFX.make_point_light(Color(0.7, 0.25, 1.0), 0.6, 0.4)
	add_child(light)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 30)
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	attack_cd = maxf(0.0, attack_cd - delta)
	charge_cd = maxf(0.0, charge_cd - delta)
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0
	if player and is_instance_valid(player):
		var dx: float = player.global_position.x - global_position.x
		var dist: float = global_position.distance_to(player.global_position)
		if dist < DETECT:
			velocity.x = signf(dx) * SPEED
			if charge_cd <= 0.0 and dist < 120.0:
				velocity.x = signf(dx) * SPEED * 1.8
				if is_on_floor():
					velocity.y = -160.0
				charge_cd = 2.2
			if dist < 30.0 and attack_cd <= 0.0:
				GameManager.take_damage(DMG)
				attack_cd = 1.1
		else:
			velocity.x = lerpf(velocity.x, 0.0, 4.0 * delta)
	move_and_slide()
	if sprite and absf(velocity.x) > 5.0:
		sprite.flip_h = velocity.x < 0.0
	queue_redraw()


func take_damage(damage: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
	hp -= damage
	if from_pos != Vector2.ZERO:
		velocity = (global_position - from_pos).normalized() * 200.0 + Vector2(0, -80)
	if sprite:
		sprite.modulate = Color(1.6, 0.4, 1.2)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(0.9, 0.75, 1.0), 0.2)
	if hp <= 0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	var p := get_parent()
	var drops: Array = [["demonita", randi_range(1, 3)], ["gel", randi_range(1, 3)]]
	if randf() > 0.6:
		drops.append(["obsidiana", 1])
	for d in drops:
		GameManager.add_to_inventory(d[0], d[1])
		GameFX.spawn_item_drop_popup(p, global_position + Vector2(randf_range(-10, 10), randf_range(-8, 0)), d[0], d[1])
	GameManager.enemy_killed.emit()
	GameFX.spawn_death_burst(p, global_position, Color(0.7, 0.25, 0.95))
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)


func _draw() -> void:
	if is_dead:
		return
	var font := ThemeDB.fallback_font
	if font:
		var tw: float = font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(font, Vector2(-tw * 0.5, -36), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.9, 0.6, 1.0))
	var w := 28.0
	var pos := Vector2(-w / 2.0, -30.0)
	draw_rect(Rect2(pos, Vector2(w, 3.5)), Color(0.08, 0.05, 0.1, 0.85))
	var pct: float = float(hp) / float(max_hp)
	draw_rect(Rect2(pos, Vector2(w * pct, 3.5)), Color(0.75, 0.3, 1.0) if pct > 0.35 else Color(1.0, 0.3, 0.5))
