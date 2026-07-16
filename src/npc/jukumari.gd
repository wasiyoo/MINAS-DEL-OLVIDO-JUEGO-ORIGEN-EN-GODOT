## El Juk'umarí — oso andino guardián / trueque de minerales raros (GDD).
class_name Jukumari
extends Area2D

var player: Node2D = null
var story: StoryManager = null
var sprite: Sprite2D
var label: Label
var in_range: bool = false
var talk_cd: float = 0.0
var trade_index: int = 0
var _base_sprite_y: float = 0.0

const TRADES: Array = [
	{"pay": "platino", "pay_n": 3, "get": "pulmones", "get_n": 1, "label": "3 platino → Pulmones de Montaña (+O₂)"},
	{"pay": "plata", "pay_n": 6, "get": "pocion_vida", "get_n": 3, "label": "6 plata → 3 pociones de vida"},
	{"pay": "tungsteno", "pay_n": 4, "get": "mate_coca", "get_n": 4, "label": "4 tungsteno → 4 mate de coca"},
	{"pay": "demonita", "pay_n": 3, "get": "dinamita", "get_n": 3, "label": "3 demonita → 3 dinamita"},
	{"pay": "obsidiana", "pay_n": 2, "get": "cristal_vida", "get_n": 1, "label": "2 obsidiana → 1 cristal de vida"},
	{"pay": "oro", "pay_n": 8, "get": "ofrenda", "get_n": 2, "label": "8 oro → 2 ofrendas al Tío"},
]


func _ready() -> void:
	z_index = 5
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	_build()


func _build() -> void:
	var shape := CircleShape2D.new()
	shape.radius = 56.0
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -16)
	add_child(col)
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var img := Image.create(22, 18, false, Image.FORMAT_RGBA8)
	var fur := Color(0.25, 0.18, 0.12)
	for x in range(2, 20):
		for y in range(4, 16):
			var d: float = absf(x - 11.0) / 10.0 + absf(y - 10.0) / 8.0
			if d < 1.0:
				img.set_pixel(x, y, fur if (x + y) % 3 != 0 else fur.lightened(0.12))
	for x in range(6, 16):
		for y in range(1, 8):
			img.set_pixel(x, y, fur.lightened(0.08))
	img.set_pixel(8, 4, Color(0.9, 0.85, 0.3))
	img.set_pixel(13, 4, Color(0.9, 0.85, 0.3))
	img.set_pixel(4, 8, Color(0.3, 0.85, 0.45))
	img.set_pixel(17, 9, Color(0.35, 0.9, 0.5))
	img.set_pixel(10, 14, Color(0.25, 0.8, 0.4))
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.scale = Vector2(2.4, 2.4)
	_base_sprite_y = GameFX.place_sprite_feet_on_origin(sprite)
	add_child(sprite)
	var light := GameFX.make_point_light(Color(0.4, 0.9, 0.55), 2.0, 3.0)
	light.position = Vector2(0, -14)
	add_child(light)
	var glow := GameFX.make_additive_glow(Color(0.35, 0.85, 0.5), 120.0, 0.2)
	glow.position = Vector2(0, -14)
	add_child(glow)
	label = Label.new()
	label.text = "Juk'umarí  [F]"
	label.position = Vector2(-42, -52)
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 2)
	label.visible = false
	add_child(label)


func _process(delta: float) -> void:
	talk_cd = maxf(0.0, talk_cd - delta)
	if sprite:
		sprite.position.y = _base_sprite_y + sin(Time.get_ticks_msec() * 0.003) * 1.0
	if player and is_instance_valid(player):
		in_range = global_position.distance_to(player.global_position) < 64.0
		if label:
			label.visible = in_range
	if in_range and Input.is_action_just_pressed("interact") and talk_cd <= 0.0:
		_talk_or_trade()
		talk_cd = 0.4


func _talk_or_trade() -> void:
	if not GameManager.has_story_flag("met_jukumari"):
		GameManager.set_story_flag("met_jukumari")
		GameManager.change_morality(5, "Respeto al Juk'umarí")
		if story:
			story.show_dialogue(
				"EL JUK'UMARÍ",
				[
					"*un gruñido suave resuena en la caverna*\nTrae minerales raros… te doy lo que el cerro guarda.",
					"Pulsa [F] de nuevo para truequear.\nCuida el musgo. Cuida el aire."
				],
				Color(0.55, 0.95, 0.65)
			)
		return

	var trade: Dictionary = TRADES[trade_index % TRADES.size()]
	trade_index += 1
	var pay: String = str(trade["pay"])
	var pay_n: int = int(trade["pay_n"])
	var get_id: String = str(trade["get"])
	var get_n: int = int(trade["get_n"])
	var lbl: String = str(trade["label"])

	if get_id == "pulmones":
		# Mejora permanente de oxígeno
		if GameManager.has_item(pay, pay_n):
			if GameManager.has_story_flag("pulmones_unlocked"):
				GameManager.toast_message.emit("🐻 Ya tienes Pulmones de Montaña", Color(0.7, 0.9, 0.7))
				return
			GameManager.remove_from_inventory(pay, pay_n)
			GameManager.set_story_flag("pulmones_unlocked")
			GameManager.boost_max_oxygen(30.0)
			GameManager.toast_message.emit("🐻 Pulmones de Montaña — +30 O₂ máx", Color(0.5, 0.95, 0.7))
			GameFX.spawn_heal_number(get_parent(), global_position + Vector2(0, -30), 30)
		else:
			GameManager.toast_message.emit("🐻 Trueque: %s (te falta)" % lbl, Color(0.85, 0.75, 0.5))
		return

	if GameManager.has_item(pay, pay_n):
		GameManager.remove_from_inventory(pay, pay_n)
		GameManager.add_to_inventory(get_id, get_n)
		GameFX.spawn_item_drop_popup(get_parent(), global_position + Vector2(0, -16), get_id, get_n)
		GameManager.toast_message.emit("🐻 Trueque: %s" % lbl, Color(0.55, 0.95, 0.65))
	else:
		GameManager.toast_message.emit("🐻 Ofrece: %s  (faltan materiales)" % lbl, Color(0.85, 0.75, 0.5))
