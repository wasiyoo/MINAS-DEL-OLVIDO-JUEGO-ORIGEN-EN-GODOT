## La Mamita del Socavón — sanación si moralidad alta (GDD).
class_name MamitaSocavon
extends Area2D

var player: Node2D = null
var story: StoryManager = null
var sprite: Sprite2D
var label: Label
var in_range: bool = false
var talk_cd: float = 0.0
var heal_cd: float = 0.0
var _base_sprite_y: float = 0.0


func _ready() -> void:
	z_index = 5
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	_build()


func _build() -> void:
	var shape := CircleShape2D.new()
	shape.radius = 52.0
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -20)
	add_child(col)
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ptex: Texture2D = PremiumCatalog.build_npc_texture("nurse", 0)
	if ptex == null:
		ptex = PremiumCatalog.build_npc_texture("dryad", 0)
	if ptex:
		sprite.texture = ptex
		sprite.scale = Vector2(1.0, 1.0)
		sprite.modulate = Color(0.9, 0.95, 1.0, 0.95)
	else:
		var img := Image.create(16, 28, false, Image.FORMAT_RGBA8)
		for x in range(2, 14):
			for y in range(8, 26):
				img.set_pixel(x, y, Color(0.25, 0.4, 0.85, 0.9))
		sprite.texture = ImageTexture.create_from_image(img)
		sprite.scale = Vector2(2.2, 2.2)
	_base_sprite_y = GameFX.place_sprite_feet_on_origin(sprite)
	add_child(sprite)
	var light := GameFX.make_point_light(Color(0.55, 0.75, 1.0), 2.4, 3.5)
	light.position = Vector2(0, -18)
	add_child(light)
	var glow := GameFX.make_additive_glow(Color(0.5, 0.7, 1.0), 180.0, 0.22)
	glow.position = Vector2(0, -18)
	add_child(glow)
	label = Label.new()
	label.text = "Mamita del Socavón  [F]"
	label.position = Vector2(-55, -58)
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 2)
	label.visible = false
	add_child(label)


func _process(delta: float) -> void:
	talk_cd = maxf(0.0, talk_cd - delta)
	heal_cd = maxf(0.0, heal_cd - delta)
	if sprite:
		sprite.position.y = _base_sprite_y + sin(Time.get_ticks_msec() * 0.0035) * 0.8
	if player and is_instance_valid(player):
		var d: float = global_position.distance_to(player.global_position)
		in_range = d < 60.0
		if label:
			label.visible = in_range
		visible = GameManager.morality >= 40
	if in_range and visible and Input.is_action_just_pressed("interact") and talk_cd <= 0.0:
		_talk()
		talk_cd = 0.5


func _talk() -> void:
	if GameManager.morality < 45:
		GameManager.toast_message.emit(
			"🕯 La Mamita te ignora… el Tío está inquieto por tu codicia.",
			Color(0.7, 0.6, 0.9)
		)
		return
	if not GameManager.has_story_flag("met_mamita"):
		GameManager.set_story_flag("met_mamita")
		if story:
			story.show_dialogue(
				"LA MAMITA DEL SOCAVÓN",
				[
					"Hijito, aquí abajo no llega la luz de la Virgen,\npero llega mi mano. Descansa un momento.",
					"¿Has dejado tu ofrenda en el altar? El Tío está inquieto hoy…\nCh'alla [V] y respeta los soportes. Así el cerro te deja vivir."
				],
				Color(0.65, 0.85, 1.0)
			)
		GameManager.change_morality(5, "Respeto a la Mamita")
	if heal_cd <= 0.0 and GameManager.player_hp < GameManager.player_max_hp:
		var amt: int = int(40.0 * GameManager.get_altar_heal_mult())
		GameManager.heal(amt)
		GameFX.spawn_heal_number(get_parent(), global_position + Vector2(0, -30), amt)
		heal_cd = 45.0
		GameManager.toast_message.emit("🕯 «Descansa, hijito…»  +%d HP" % amt, Color(0.6, 0.9, 1.0))
	elif story and GameManager.has_story_flag("met_mamita"):
		story.show_dialogue(
			"LA MAMITA DEL SOCAVÓN",
			["Sigue con cuidado. El oro brilla… pero la vida brilla más."],
			Color(0.65, 0.85, 1.0)
		)
