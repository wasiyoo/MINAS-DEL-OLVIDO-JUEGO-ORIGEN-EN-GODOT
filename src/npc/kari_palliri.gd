## K'ari el Palliri — niño fantasma; quest de pepitas (GDD).
class_name KariPalliri
extends Area2D

var player: Node2D = null
var story: StoryManager = null
var sprite: Sprite2D
var label: Label
var in_range: bool = false
var talk_cd: float = 0.0
var _base_sprite_y: float = 0.0
const PEPITAS_NEEDED: int = 5


func _ready() -> void:
	z_index = 5
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	_build()


func _build() -> void:
	var shape := CircleShape2D.new()
	shape.radius = 46.0
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -16)
	add_child(col)
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Preferir sprite del pack (niño/guía pequeño)
	var ptex: Texture2D = PremiumCatalog.build_npc_texture("guide", 0)
	if ptex:
		sprite.texture = ptex
		sprite.scale = Vector2(0.85, 0.85)
		sprite.modulate = Color(0.75, 0.9, 1.0, 0.9)
	else:
		var img := Image.create(12, 20, false, Image.FORMAT_RGBA8)
		for x in range(3, 9):
			for y in range(6, 18):
				img.set_pixel(x, y, Color(0.75, 0.8, 0.85, 0.75))
		for x in range(4, 8):
			for y in range(2, 7):
				img.set_pixel(x, y, Color(0.9, 0.92, 0.95, 0.85))
		sprite.texture = ImageTexture.create_from_image(img)
		sprite.scale = Vector2(2.0, 2.0)
		sprite.modulate = Color(0.85, 0.95, 1.0, 0.88)
	_base_sprite_y = GameFX.place_sprite_feet_on_origin(sprite)
	add_child(sprite)
	var light := GameFX.make_point_light(Color(0.7, 0.85, 1.0), 1.6, 2.2)
	light.position = Vector2(0, -14)
	add_child(light)
	label = Label.new()
	label.text = "K'ari el Palliri  [F]"
	label.position = Vector2(-48, -52)
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(0.8, 0.92, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 2)
	label.visible = false
	add_child(label)


func _process(delta: float) -> void:
	talk_cd = maxf(0.0, talk_cd - delta)
	if sprite:
		# Fantasma: bob sutil manteniendo pies cerca del suelo
		sprite.position.y = _base_sprite_y + sin(Time.get_ticks_msec() * 0.005) * 1.2
		sprite.modulate.a = 0.78 + sin(Time.get_ticks_msec() * 0.003) * 0.1
	if player and is_instance_valid(player):
		in_range = global_position.distance_to(player.global_position) < 54.0
		if label:
			label.visible = in_range
	if in_range and Input.is_action_just_pressed("interact") and talk_cd <= 0.0:
		_talk()
		talk_cd = 0.45


func _talk() -> void:
	if GameManager.has_story_flag("kari_quest_done"):
		if story:
			story.show_dialogue(
				"K'ARI EL PALLIRI",
				["Gracias, tío… con las pepitas ya no me regañan.\nSi encuentras más oro, guárdalo para tu mamá."],
				Color(0.8, 0.92, 1.0)
			)
		else:
			GameManager.toast_message.emit("👦 K'ari: «Ya tengo mis pepitas…»", Color(0.8, 0.92, 1.0))
		return

	if not GameManager.has_story_flag("kari_quest_started"):
		GameManager.set_story_flag("kari_quest_started")
		if story:
			story.show_dialogue(
				"K'ARI EL PALLIRI",
				[
					"¡Shh! No le digas al capataz… se me cayeron cinco pepitas de oro.\nSi las traes, te doy algo que hace ¡bum!",
					"Busca oro en la mina. Cuando tengas 5 pepitas (oro),\nvuelve y pulsa [F]."
				],
				Color(0.8, 0.92, 1.0)
			)
		else:
			GameManager.toast_message.emit(
				"👦 K'ari: Trae 5 oro (pepitas) y te doy dinamita",
				Color(0.8, 0.92, 1.0)
			)
		return

	# Entregar pepitas
	if GameManager.has_item("oro", PEPITAS_NEEDED):
		GameManager.remove_from_inventory("oro", PEPITAS_NEEDED)
		GameManager.add_to_inventory("dinamita", 4)
		GameManager.set_story_flag("kari_quest_done")
		GameManager.change_morality(8, "Ayudaste a un palliri")
		GameFX.spawn_item_drop_popup(get_parent(), global_position + Vector2(0, -20), "dinamita", 4)
		if story:
			story.show_dialogue(
				"K'ARI EL PALLIRI",
				[
					"¡Son ellas! Toma esta dinamita… el capataz no debe verla.\nÚsala con [Q], pero lejos de los soportes, ¿sí?"
				],
				Color(0.8, 0.92, 1.0)
			)
		GameManager.toast_message.emit("👦 +4 Dinamita  [Q]  ·  +moralidad", Color(0.5, 0.95, 0.65))
	else:
		var have: int = GameManager.get_item_count("oro")
		GameManager.toast_message.emit(
			"👦 K'ari: «Me faltan pepitas… (%d/%d oro)»" % [have, PEPITAS_NEEDED],
			Color(0.85, 0.9, 0.7)
		)
