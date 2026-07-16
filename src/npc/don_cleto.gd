## Don Cleto — espíritu guía minero (GDD).
class_name DonCleto
extends Area2D

var player: Node2D = null
var story: StoryManager = null
var sprite: Sprite2D
var label: Label
var in_range: bool = false
var talk_cd: float = 0.0
var met: bool = false
var _base_sprite_y: float = 0.0

const LINES_FIRST: Array[String] = [
	"¡Atatay, muchacho! ¿Has bajado solo? Yo bajé hace… ¿cuánto?\nYa no recuerdo si estoy vivo o muerto.",
	"Pero sé esto: nunca mines de espaldas al Tío.\nY nunca, nunca silbes en la oscuridad.",
	"Si ves un altar, deja oro o ofrenda. Si ch'allas [V] al cambiar de bioma,\nel cerro te trata mejor. Si no… el Supay te huele."
]

const LINES_TIPS: Array[String] = [
	"Los soportes de madera coloniales son sagrados. Romperlos es ofender al Tío.",
	"En la oscuridad total los Errantes se ponen bravos. Lleva antorchas.",
	"La Mamita del Socavón solo ayuda a los que respetan. Busca su luz azul.",
	"Si tu llama del casco se pone roja… estás yendo por mal camino, minerito.",
	"El oro cura a tu madre… pero solo si sales vivo. Piensa bien.",
]


func _ready() -> void:
	z_index = 5
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	_build()
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func _build() -> void:
	var shape := CircleShape2D.new()
	shape.radius = 48.0
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -20)
	add_child(col)
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ptex: Texture2D = PremiumCatalog.build_npc_texture("demolitionist", 0)
	if ptex == null:
		ptex = PremiumCatalog.build_npc_texture("guide", 0)
	if ptex:
		sprite.texture = ptex
		sprite.scale = Vector2(1.0, 1.0)
		sprite.modulate = Color(0.85, 1.0, 0.9, 0.95)
	else:
		var img := Image.create(14, 26, false, Image.FORMAT_RGBA8)
		for x in range(3, 11):
			for y in range(8, 22):
				img.set_pixel(x, y, Color(0.45, 0.42, 0.28))
		sprite.texture = ImageTexture.create_from_image(img)
		sprite.scale = Vector2(2.3, 2.3)
		sprite.modulate = Color(0.85, 1.0, 0.9, 0.92)
	_base_sprite_y = GameFX.place_sprite_feet_on_origin(sprite)
	add_child(sprite)
	var light := GameFX.make_point_light(Color(0.6, 0.9, 0.7), 1.8, 2.5)
	light.position = Vector2(0, -18)
	add_child(light)
	label = Label.new()
	label.text = "Don Cleto  [F]"
	label.position = Vector2(-36, -58)
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(0.75, 1.0, 0.8))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 2)
	label.visible = false
	add_child(label)


func _process(delta: float) -> void:
	talk_cd = maxf(0.0, talk_cd - delta)
	if sprite:
		sprite.position.y = _base_sprite_y + sin(Time.get_ticks_msec() * 0.003) * 0.8
	if player and is_instance_valid(player):
		var d: float = global_position.distance_to(player.global_position)
		in_range = d < 56.0
		if label:
			label.visible = in_range
	if in_range and Input.is_action_just_pressed("interact") and talk_cd <= 0.0:
		_talk()
		talk_cd = 0.4


func _on_enter(body: Node2D) -> void:
	if body is PlayerCharacter:
		in_range = true


func _on_exit(body: Node2D) -> void:
	if body is PlayerCharacter:
		in_range = false


func _talk() -> void:
	# Compartir coca/singani
	if GameManager.has_item("singani") or GameManager.has_item("coca"):
		if randf() > 0.55:
			if GameManager.has_item("singani"):
				GameManager.remove_from_inventory("singani", 1)
			elif GameManager.has_item("coca"):
				GameManager.remove_from_inventory("coca", 1)
			GameManager.change_morality(10, "Compartiste con Don Cleto")
			GameManager.toast_message.emit("👴 Cleto: «¡Eso sí es minero de verdad!»", Color(0.7, 0.95, 0.75))
	if not met:
		met = true
		GameManager.set_story_flag("met_cleto")
		if story:
			story.show_dialogue("DON CLETO", LINES_FIRST, Color(0.7, 0.95, 0.75))
		else:
			GameManager.toast_message.emit("👴 " + LINES_FIRST[0], Color(0.7, 0.95, 0.75))
	else:
		var tip: String = LINES_TIPS[randi() % LINES_TIPS.size()]
		if story:
			story.show_dialogue("DON CLETO", [tip], Color(0.7, 0.95, 0.75))
		else:
			GameManager.toast_message.emit("👴 Cleto: " + tip, Color(0.7, 0.95, 0.75))
