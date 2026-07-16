## Slime hostil — salta hacia el jugador; variantes por bioma.
class_name SlimeHostil
extends CharacterBody2D

const GRAVITY: float = 900.0
const DETECT: float = 180.0

var hp: int = 28
var max_hp: int = 28
var is_dead: bool = false
var player: CharacterBody2D = null
var hop_cd: float = 0.0
var attack_cd: float = 0.0
var dmg: int = 8
var speed: float = 90.0
var body_color: Color = Color(0.3, 0.85, 0.35, 0.92)
var display_name: String = "Slime Verde"
var sprite: Sprite2D
var variant: String = "forest"


func setup_variant(v: String) -> void:
	variant = v
	match v:
		"ice":
			display_name = "Slime de Hielo"
			body_color = Color(0.45, 0.75, 1.0, 0.92)
			hp = 32
			dmg = 7
			speed = 80.0
		"corrupt":
			display_name = "Slime Corrupto"
			body_color = Color(0.65, 0.25, 0.9, 0.92)
			hp = 36
			dmg = 10
			speed = 100.0
		"lava":
			display_name = "Slime de Lava"
			body_color = Color(1.0, 0.4, 0.1, 0.92)
			hp = 42
			dmg = 12
			speed = 85.0
		_:
			display_name = "Slime Verde"
			body_color = Color(0.3, 0.85, 0.35, 0.92)
	max_hp = hp


func _ready() -> void:
	z_index = 4
	collision_layer = 4
	collision_mask = 1 | 8
	_build()


func _build() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var kind := "slime"
	if variant == "corrupt":
		kind = "corrupt"
	elif variant == "lava":
		kind = "lava"
	var ptex: Texture2D = PremiumCatalog.build_enemy_texture(kind, 0)
	if ptex:
		sprite.texture = ptex
		sprite.scale = Vector2(1.2, 1.2)
		sprite.modulate = body_color if variant != "forest" else Color.WHITE
	else:
		var img := Image.create(18, 14, false, Image.FORMAT_RGBA8)
		for x in range(18):
			for y in range(14):
				var d: float = absf(x - 9.0) / 8.0 + absf(y - 9.0) / 7.0
				if d < 1.0:
					var c := body_color
					c.a = clampf(0.7 + (1.0 - d) * 0.3, 0.5, 1.0)
					img.set_pixel(x, y, c)
		img.set_pixel(6, 6, Color(0.05, 0.05, 0.08))
		img.set_pixel(11, 6, Color(0.05, 0.05, 0.08))
		sprite.texture = ImageTexture.create_from_image(img)
		sprite.scale = Vector2(2.0, 2.0)
	sprite.centered = true
	sprite.position = Vector2(0, 0)
	add_child(sprite)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22, 16)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 2)
	add_child(col)
	if variant == "lava":
		var light := GameFX.make_point_light(Color(1.0, 0.4, 0.1), 2.0, 3.0)
		add_child(light)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	hop_cd = maxf(0.0, hop_cd - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0
		if player and is_instance_valid(player) and hop_cd <= 0.0:
			var dx: float = player.global_position.x - global_position.x
			if absf(dx) < DETECT:
				velocity.x = signf(dx) * speed
				velocity.y = -280.0 - randf() * 40.0
				hop_cd = randf_range(0.85, 1.4)
			else:
				velocity.x = 0.0
	if player and is_instance_valid(player) and attack_cd <= 0.0:
		if global_position.distance_to(player.global_position) < 28.0:
			GameManager.take_damage(dmg)
			attack_cd = 1.0
	move_and_slide()
	if sprite:
		if is_on_floor():
			sprite.scale = sprite.scale.lerp(Vector2(2.3, 1.6), 10.0 * delta)
		else:
			sprite.scale = sprite.scale.lerp(Vector2(1.7, 2.3), 8.0 * delta)
	queue_redraw()


func take_damage(damage: int, from_pos: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
	hp -= damage
	if from_pos != Vector2.ZERO:
		velocity = (global_position - from_pos).normalized() * 160.0 + Vector2(0, -60)
	if sprite:
		sprite.modulate = Color(1.6, 0.5, 0.5)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.18)
	if hp <= 0:
		_die()


func _die() -> void:
	is_dead = true
	collision_layer = 0
	var p := get_parent()
	var g: int = randi_range(2, 5)
	GameManager.add_to_inventory("gel", g)
	GameFX.spawn_item_drop_popup(p, global_position, "gel", g)
	if variant == "corrupt" and randf() > 0.7:
		GameManager.add_to_inventory("demonita", 1)
		GameFX.spawn_item_drop_popup(p, global_position + Vector2(0, -12), "demonita", 1)
	if variant == "lava" and randf() > 0.75:
		GameManager.add_to_inventory("obsidiana", 1)
	GameManager.enemy_killed.emit()
	GameFX.spawn_death_burst(p, global_position, body_color)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)


func _draw() -> void:
	if is_dead:
		return
	var font := ThemeDB.fallback_font
	if font:
		var tw: float = font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(font, Vector2(-tw * 0.5, -24), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.95, 0.95, 0.9))
	var w := 26.0
	var pos := Vector2(-w / 2.0, -18.0)
	draw_rect(Rect2(pos, Vector2(w, 3.5)), Color(0.08, 0.08, 0.08, 0.85))
	var pct: float = float(hp) / float(max_hp)
	draw_rect(Rect2(pos, Vector2(w * pct, 3.5)), Color(0.3, 0.9, 0.35) if pct > 0.35 else Color(0.95, 0.35, 0.15))
