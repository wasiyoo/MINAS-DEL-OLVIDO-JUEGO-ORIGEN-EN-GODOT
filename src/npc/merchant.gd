## NPC Guía / Mercader cerca del spawn — tips y trueque simple.
class_name MerchantNPC
extends Area2D

var player: Node2D = null
var sprite: Sprite2D
var label: Label
var in_range: bool = false
var talk_cd: float = 0.0
var trade_index: int = 0
var _base_sprite_y: float = 0.0

const TIPS: Array[String] = [
	"¡Hola, minero! Coloca una cama para reaparecer ahí.",
	"Los cristales de vida rojos suben tu vida máxima [G].",
	"El espejo mágico [R] te devuelve al spawn / cama.",
	"Con el gancho [F] te lanzas a paredes y techos.",
	"Abre cofres y jarrones con [F] cerca de ellos.",
	"Funde minerales en un horno colocado cerca de ti.",
	"La corrupción suelta demonita… y Corruptors.",
	"En el inframundo hay piedra infernal y esbirros de lava.",
]

const TRADES: Array = [
	{"pay": "carbon", "pay_n": 5, "get": "antorcha", "get_n": 8, "label": "5 carbón → 8 antorchas"},
	{"pay": "piedra", "pay_n": 20, "get": "pocion_vida", "get_n": 2, "label": "20 piedra → 2 pociones"},
	{"pay": "gel", "pay_n": 10, "get": "tela", "get_n": 3, "label": "10 gel → 3 tela"},
	{"pay": "hierro", "pay_n": 8, "get": "cadena", "get_n": 2, "label": "8 hierro → 2 cadenas"},
	{"pay": "oro", "pay_n": 5, "get": "espejo_magico", "get_n": 1, "label": "5 oro → Espejo mágico"},
	{"pay": "lingote_hierro", "pay_n": 6, "get": "gancho", "get_n": 1, "label": "6 lingotes hierro → Gancho"},
]


func _ready() -> void:
	z_index = 5
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	_build()
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	set_process(true)


func _build() -> void:
	var shape := CircleShape2D.new()
	shape.radius = 42.0
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -20)
	add_child(col)

	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ptex: Texture2D = PremiumCatalog.build_npc_texture("merchant", 0)
	if ptex == null:
		ptex = PremiumCatalog.build_npc_texture("guide", 0)
	if ptex:
		sprite.texture = ptex
		sprite.scale = Vector2(1.0, 1.0)
	else:
		var img := Image.create(16, 28, false, Image.FORMAT_RGBA8)
		for x in range(3, 13):
			for y in range(8, 22):
				img.set_pixel(x, y, Color(0.35, 0.55, 0.85))
		for x in range(4, 12):
			for y in range(2, 9):
				img.set_pixel(x, y, Color(0.92, 0.78, 0.62))
		sprite.texture = ImageTexture.create_from_image(img)
		sprite.scale = Vector2(2.2, 2.2)
	_base_sprite_y = GameFX.place_sprite_feet_on_origin(sprite)
	add_child(sprite)

	label = Label.new()
	label.text = "Guía  [F]"
	label.position = Vector2(-28, -58)
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 2)
	label.visible = false
	add_child(label)


func _process(delta: float) -> void:
	talk_cd = maxf(0.0, talk_cd - delta)
	if sprite:
		# Bob muy sutil sin despegar los pies del suelo
		sprite.position.y = _base_sprite_y + sin(Time.get_ticks_msec() * 0.004) * 1.0
	if player and is_instance_valid(player):
		var d: float = global_position.distance_to(player.global_position)
		var near: bool = d < 56.0
		if near != in_range:
			in_range = near
			if label:
				label.visible = in_range
	if in_range and Input.is_action_just_pressed("interact") and talk_cd <= 0.0:
		_talk_or_trade()
		talk_cd = 0.45


func _on_enter(body: Node2D) -> void:
	if body == player:
		in_range = true
		if label:
			label.visible = true


func _on_exit(body: Node2D) -> void:
	if body == player:
		in_range = false
		if label:
			label.visible = false


func _talk_or_trade() -> void:
	if player and is_instance_valid(player) and global_position.distance_to(player.global_position) > 60.0:
		return
	# Alterna tip / oferta de trueque
	if trade_index % 2 == 0:
		var tip: String = TIPS[randi() % TIPS.size()]
		GameManager.toast_message.emit("🧙 " + tip, Color(0.75, 0.9, 1.0))
	else:
		_offer_trade()
	trade_index += 1


func _offer_trade() -> void:
	var t: Dictionary = TRADES[randi() % TRADES.size()]
	var pay: String = str(t["pay"])
	var pay_n: int = int(t["pay_n"])
	if not GameManager.has_item(pay, pay_n):
		GameManager.toast_message.emit(
			"💱 Trueque: %s (te faltan recursos)" % str(t["label"]),
			Color(1.0, 0.7, 0.4)
		)
		return
	GameManager.remove_from_inventory(pay, pay_n)
	GameManager.add_to_inventory(str(t["get"]), int(t["get_n"]))
	GameManager.toast_message.emit("💱 Trueque hecho: %s" % str(t["label"]), Color(0.5, 1.0, 0.55))
	if get_parent():
		GameFX.spawn_item_drop_popup(get_parent(), global_position + Vector2(0, -30), str(t["get"]), int(t["get_n"]))
