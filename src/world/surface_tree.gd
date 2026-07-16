## Árbol talable (estilo Terraria). Se corta con hacha o cae al minar el soporte.
class_name SurfaceTree
extends Node2D

signal chopped_down(tree: SurfaceTree)

var sprite: Sprite2D
var sway_amp: float = 0.0
var sway_speed: float = 1.0
var sway_phase: float = 0.0
var _foot_y: float = 0.0
var _half_w: float = 0.0
var _tree_scale: float = 1.0

var ground_tile: Vector2i = Vector2i.ZERO
var tree_id: String = "oak"
var hp: int = 5
var max_hp: int = 5
var is_falling: bool = false
var hitbox_w: float = 28.0
var hitbox_h: float = 80.0


func setup(
	tex: Texture2D,
	tree_scale: float,
	flip: bool,
	modulate_col: Color,
	enable_sway: bool = true,
	bottom_pad: int = 0,
	p_tree_id: String = "oak",
	p_ground_tile: Vector2i = Vector2i.ZERO
) -> void:
	tree_id = p_tree_id
	ground_tile = p_ground_tile

	sprite = Sprite2D.new()
	sprite.texture = tex
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.flip_h = flip
	sprite.modulate = modulate_col
	_tree_scale = tree_scale
	sprite.scale = Vector2(tree_scale, tree_scale)

	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	var foot_from_top: float = th - float(maxi(0, bottom_pad))
	_half_w = tw * 0.5 * tree_scale
	_foot_y = -foot_from_top * tree_scale
	sprite.position = Vector2(-_half_w, _foot_y)
	add_child(sprite)

	# HP según tamaño visual
	max_hp = clampi(int(3 + tree_scale * 2.5), 4, 10)
	hp = max_hp
	hitbox_w = maxf(20.0, tw * tree_scale * 0.45)
	hitbox_h = maxf(40.0, foot_from_top * tree_scale * 0.92)

	if enable_sway:
		sway_amp = randf_range(0.008, 0.02)
		sway_speed = randf_range(0.7, 1.3)
		sway_phase = randf() * TAU


func get_hit_rect() -> Rect2:
	## Rectángulo del tronco/copa para clics (origen = pie del árbol).
	return Rect2(global_position + Vector2(-hitbox_w * 0.5, -hitbox_h), Vector2(hitbox_w, hitbox_h))


func contains_point(world_point: Vector2) -> bool:
	return get_hit_rect().has_point(world_point)


func take_chop_damage(amount: int) -> bool:
	## Devuelve true si el árbol cayó.
	if is_falling or amount <= 0:
		return false
	hp -= amount
	# Flash de golpe
	if sprite:
		sprite.modulate = Color(1.4, 1.2, 1.0)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.12)
		# Sacudida
		var kick: float = 3.0 if randf() > 0.5 else -3.0
		sprite.position.x = -_half_w + kick
		tw.parallel().tween_property(sprite, "position:x", -_half_w, 0.1)
	if hp <= 0:
		_fall_and_drop(false)
		return true
	return false


func fall_from_support() -> void:
	if is_falling:
		return
	_fall_and_drop(true)


func _fall_and_drop(from_support: bool) -> void:
	is_falling = true
	sway_amp = 0.0
	chopped_down.emit(self)

	# Drops de madera
	var wood_amt: int = randi_range(2, 5)
	if from_support:
		wood_amt = randi_range(1, 3)  # se pierde algo al caer
	GameManager.add_to_inventory("tabla", wood_amt)
	if randf() < 0.25:
		GameManager.add_to_inventory("tierra", 1)
	GameFX.spawn_pickup_text(get_parent(), global_position + Vector2(0, -20),
		"+%d Tabla" % wood_amt, Color(0.75, 0.55, 0.30))
	GameFX.spawn_dust_burst(get_parent(), global_position + Vector2(0, -10), Color(0.45, 0.32, 0.18), 10)

	# Animación de caída
	var fall_dir: float = 1.0 if randf() > 0.5 else -1.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "rotation", fall_dir * 1.15, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 0.5).set_delay(0.15)
	tw.set_parallel(false)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	if is_falling or not sprite or sway_amp <= 0.0:
		return
	sway_phase += delta * sway_speed
	sprite.rotation = sin(sway_phase) * sway_amp
