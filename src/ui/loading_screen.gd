## Pantalla de carga pulida — atmósfera Cerro Rico / Potosí.
extends Control

const GAME_SCENE := "res://scenes/main.tscn"

var progress_bar: ProgressBar
var status_label: Label
var tip_label: Label
var title_label: Label
var pct_label: Label
var subtitle_label: Label
var _fade: ColorRect
var _torch_sprites: Array = []
var _dust: GPUParticles2D
var _t: float = 0.0
var _logo: TextureRect
var _ember_particles: GPUParticles2D

const TIPS: Array[String] = [
	"«Nunca silbes en la oscuridad… El Tío cree que lo llamas.»",
	"Ch'alla [V] al cambiar de bioma para ganar el favor del cerro.",
	"Los soportes de madera coloniales son sagrados. Respétalos.",
	"La llama del casco refleja tu moralidad: azul, amarilla o roja.",
	"En el Corazón Ígneo el aire escasea. Prepara oxígeno.",
	"K'ari el Palliri canjea pepitas por dinamita [Q].",
	"Coloca una cama para reaparecer en tu refugio.",
	"La dinamita abre peñascos… y también hiere si estás cerca.",
	"Habla con el Guía cerca del spawn [F] — tiene trueques útiles.",
	"El espejo mágico [R] te devuelve a casa en un parpadeo.",
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_visuals()
	_run_loading()


func _process(delta: float) -> void:
	_t += delta
	for i in range(_torch_sprites.size()):
		var s: Sprite2D = _torch_sprites[i]
		if is_instance_valid(s):
			var flicker: float = 0.82 + sin(_t * 9.0 + float(i) * 1.7) * 0.18
			s.modulate = Color(1.0, 0.72 * flicker, 0.28 * flicker, 1.0)
			var sc: float = 2.2 * (0.94 + sin(_t * 7.0 + float(i)) * 0.08)
			s.scale = Vector2(sc, sc)
	if _logo and is_instance_valid(_logo):
		_logo.modulate.a = 0.88 + sin(_t * 1.6) * 0.08


func _build_visuals() -> void:
	# ── Fondo base ──
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.03, 0.035)
	add_child(bg)

	# Arte de mina / splash
	var wall := TextureRect.new()
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var splash: Texture2D = null
	# Preferir arte contextual del menú o splash del pack
	if ResourceLoader.exists("res://assets/ui/main_menu.png"):
		splash = load("res://assets/ui/main_menu.png") as Texture2D
	if splash == null:
		splash = PremiumCatalog.load_texture("SplashScreens/Splash_9_0.png")
	if splash == null:
		splash = PremiumCatalog.load_texture("Backgrounds/Underworld 0.png")
	if splash:
		wall.texture = splash
		wall.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		wall.modulate = Color(0.55, 0.48, 0.42, 1.0)
	else:
		wall.texture = _make_rock_texture()
		wall.stretch_mode = TextureRect.STRETCH_TILE
		wall.modulate = Color(0.5, 0.45, 0.42)
	add_child(wall)

	# Gradiente oscuro superior/inferior (viñeta fuerte)
	var top_fade := ColorRect.new()
	top_fade.anchor_right = 1.0
	top_fade.offset_bottom = 180
	top_fade.color = Color(0, 0, 0, 0.55)
	add_child(top_fade)
	var bot_fade := ColorRect.new()
	bot_fade.anchor_top = 1.0
	bot_fade.anchor_bottom = 1.0
	bot_fade.anchor_right = 1.0
	bot_fade.offset_top = -280
	bot_fade.color = Color(0, 0, 0, 0.65)
	add_child(bot_fade)

	# Viñeta general
	var vignette := ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0, 0, 0, 0.28)
	add_child(vignette)

	# Antorchas laterales
	var left_torch := _make_torch_sprite()
	left_torch.position = Vector2(90, 220)
	add_child(left_torch)
	_torch_sprites.append(left_torch)
	var right_torch := _make_torch_sprite()
	right_torch.position = Vector2(1190, 220)
	add_child(right_torch)
	_torch_sprites.append(right_torch)

	# Embers
	_ember_particles = GPUParticles2D.new()
	_ember_particles.amount = 28
	_ember_particles.lifetime = 3.5
	_ember_particles.emitting = true
	_ember_particles.position = Vector2(640, 520)
	var emat := ParticleProcessMaterial.new()
	emat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	emat.emission_box_extents = Vector3(500, 40, 0)
	emat.direction = Vector3(0, -1, 0)
	emat.spread = 35.0
	emat.initial_velocity_min = 12.0
	emat.initial_velocity_max = 40.0
	emat.gravity = Vector3(0, -8, 0)
	emat.scale_min = 1.0
	emat.scale_max = 2.2
	emat.color = Color(1.0, 0.55, 0.15, 0.55)
	_ember_particles.process_material = emat
	add_child(_ember_particles)

	# Polvo
	_dust = GPUParticles2D.new()
	_dust.amount = 50
	_dust.lifetime = 5.0
	_dust.emitting = true
	_dust.position = Vector2(640, 280)
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(620, 220, 0)
	mat.direction = Vector3(0.15, 0.35, 0)
	mat.spread = 50.0
	mat.initial_velocity_min = 3.0
	mat.initial_velocity_max = 16.0
	mat.gravity = Vector3(0, 10, 0)
	mat.scale_min = 0.8
	mat.scale_max = 2.4
	mat.color = Color(0.65, 0.55, 0.4, 0.28)
	_dust.process_material = mat
	add_child(_dust)

	# Título grande arriba
	var title_wrap := VBoxContainer.new()
	title_wrap.anchor_left = 0.5
	title_wrap.anchor_right = 0.5
	title_wrap.offset_left = -360
	title_wrap.offset_right = 360
	title_wrap.offset_top = 48
	title_wrap.offset_bottom = 160
	title_wrap.add_theme_constant_override("separation", 4)
	add_child(title_wrap)

	title_label = Label.new()
	title_label.text = "MINAS DEL OLVIDO"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 36)
	title_label.add_theme_color_override("font_color", Color(0.96, 0.78, 0.28))
	title_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	title_label.add_theme_constant_override("outline_size", 5)
	title_wrap.add_child(title_label)

	subtitle_label = Label.new()
	subtitle_label.text = "Cerro Rico · Potosí"
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_font_size_override("font_size", 16)
	subtitle_label.add_theme_color_override("font_color", Color(0.75, 0.7, 0.6))
	subtitle_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	subtitle_label.add_theme_constant_override("outline_size", 3)
	title_wrap.add_child(subtitle_label)

	# Estatua del Tío
	var tio := _make_tio_idol()
	tio.position = Vector2(100, 400)
	add_child(tio)

	# ── Panel inferior de progreso ──
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -380
	panel.offset_right = 380
	panel.offset_top = -200
	panel.offset_bottom = -36
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.04, 0.035, 0.94)
	st.set_corner_radius_all(12)
	st.border_color = Color(0.82, 0.58, 0.2, 0.95)
	st.set_border_width_all(2)
	st.shadow_color = Color(0, 0, 0, 0.65)
	st.shadow_size = 16
	st.content_margin_left = 28
	st.content_margin_right = 28
	st.content_margin_top = 18
	st.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", st)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	status_label = Label.new()
	status_label.text = "Preparando el descenso…"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.78))
	vbox.add_child(status_label)

	# Barra + porcentaje
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 12)
	vbox.add_child(bar_row)

	progress_bar = ProgressBar.new()
	progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_bar.custom_minimum_size = Vector2(0, 22)
	progress_bar.max_value = 100.0
	progress_bar.value = 0.0
	progress_bar.show_percentage = false
	var bg_s := StyleBoxFlat.new()
	bg_s.bg_color = Color(0.1, 0.08, 0.07)
	bg_s.set_corner_radius_all(5)
	bg_s.set_border_width_all(1)
	bg_s.border_color = Color(0.3, 0.25, 0.18)
	progress_bar.add_theme_stylebox_override("background", bg_s)
	var fill_s := StyleBoxFlat.new()
	fill_s.bg_color = Color(0.9, 0.58, 0.16)
	fill_s.set_corner_radius_all(5)
	progress_bar.add_theme_stylebox_override("fill", fill_s)
	bar_row.add_child(progress_bar)

	pct_label = Label.new()
	pct_label.text = "0%"
	pct_label.custom_minimum_size = Vector2(48, 0)
	pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct_label.add_theme_font_size_override("font_size", 14)
	pct_label.add_theme_color_override("font_color", Color(0.95, 0.8, 0.35))
	bar_row.add_child(pct_label)

	tip_label = Label.new()
	tip_label.text = TIPS[randi() % TIPS.size()]
	tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_label.add_theme_font_size_override("font_size", 13)
	tip_label.add_theme_color_override("font_color", Color(0.6, 0.68, 0.75))
	tip_label.custom_minimum_size = Vector2(680, 44)
	vbox.add_child(tip_label)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.z_index = 40
	add_child(_fade)


func _make_rock_texture() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var n: float = sin(float(x) * 0.4 + float(y) * 0.25) * 0.04
			var brick_row: int = y / 10
			var ox: int = (brick_row % 2) * 8
			var lx: int = (x + ox) % 16
			var ly: int = y % 10
			var c := Color(0.22 + n, 0.18 + n, 0.16 + n)
			if lx == 0 or ly == 0:
				c = c.darkened(0.25)
			elif lx == 15 or ly == 9:
				c = c.lightened(0.08)
			if randf() < 0.03:
				c = c.lerp(Color(0.35, 0.28, 0.15), 0.4)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _make_torch_sprite() -> Sprite2D:
	var img := Image.create(10, 22, false, Image.FORMAT_RGBA8)
	for y in range(10, 22):
		img.set_pixel(4, y, Color(0.4, 0.25, 0.12))
		img.set_pixel(5, y, Color(0.48, 0.3, 0.14))
	for y in range(0, 11):
		for x in range(1, 9):
			var d: float = absf(x - 4.5) / 4.0 + float(y) / 12.0
			if d < 1.0:
				img.set_pixel(x, y, Color(1.0, 0.75 - float(y) * 0.04, 0.12, 0.95))
	var spr := Sprite2D.new()
	spr.texture = ImageTexture.create_from_image(img)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(2.4, 2.4)
	spr.z_index = 2
	return spr


func _make_tio_idol() -> Sprite2D:
	var img := Image.create(28, 36, false, Image.FORMAT_RGBA8)
	var stone := Color(0.45, 0.4, 0.35)
	for x in range(6, 22):
		for y in range(10, 34):
			img.set_pixel(x, y, stone)
	for x in range(8, 20):
		for y in range(2, 14):
			img.set_pixel(x, y, stone.lightened(0.05))
	for y in range(0, 8):
		img.set_pixel(8, y, stone.darkened(0.1))
		img.set_pixel(19, y, stone.darkened(0.1))
	img.set_pixel(11, 7, Color(0.1, 0.08, 0.06))
	img.set_pixel(16, 7, Color(0.1, 0.08, 0.06))
	img.set_pixel(14, 11, Color(0.9, 0.5, 0.15))
	var spr := Sprite2D.new()
	spr.texture = ImageTexture.create_from_image(img)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(3.0, 3.0)
	spr.modulate = Color(0.9, 0.82, 0.7, 0.95)
	return spr


func _set_status(pct: float, msg: String) -> void:
	if progress_bar:
		var tw := create_tween()
		tw.tween_property(progress_bar, "value", pct, 0.18).set_ease(Tween.EASE_OUT)
	if status_label:
		status_label.text = msg
	if pct_label:
		pct_label.text = "%d%%" % int(pct)


func _run_loading() -> void:
	await get_tree().process_frame
	await get_tree().create_timer(0.12).timeout

	if SaveManager.load_requested:
		title_label.text = "MINAS DEL OLVIDO"
		subtitle_label.text = "Cargando partida guardada…"
		var load_steps: Array = [
			[12.0, "Abriendo el libro de la mina…"],
			[28.0, "Recordando las galerías excavadas…"],
			[48.0, "Reconstruyendo el Cerro Rico…"],
			[68.0, "Reuniendo tus herramientas…"],
			[85.0, "Despertando a Tito…"],
			[96.0, "Encendiendo la lámpara del casco…"],
		]
		for step in load_steps:
			_set_status(float(step[0]), str(step[1]))
			if tip_label:
				tip_label.text = TIPS[randi() % TIPS.size()]
			await get_tree().process_frame
			await get_tree().create_timer(0.22).timeout
	else:
		title_label.text = "MINAS DEL OLVIDO"
		subtitle_label.text = "Generando el Cerro Rico…"
		SaveManager.request_new_game()
		GameManager.reset_for_new_game()
		var steps: Array = [
			[8.0, "Consultando las vetas del Cerro Rico…"],
			[18.0, "Trazando biomas de la superficie…"],
			[30.0, "Modelando colinas, playas y valles…"],
			[42.0, "Formando corteza y roca profunda…"],
			[55.0, "Excavando cuevas, abismos y el inframundo…"],
			[68.0, "Sembrando vetas de mineral…"],
			[78.0, "Llenando océanos, lagos y meteoritos…"],
			[88.0, "Tallando la roca del tilemap…"],
			[95.0, "Encendiendo antorchas del socavón…"],
		]
		for i in range(steps.size()):
			var step: Array = steps[i]
			_set_status(float(step[0]), str(step[1]))
			if tip_label and i % 2 == 1:
				tip_label.text = TIPS[randi() % TIPS.size()]
			await get_tree().process_frame
			await get_tree().create_timer(0.14).timeout

	_set_status(100, "¡Bajamos al socavón!")
	await get_tree().create_timer(0.3).timeout

	if _fade:
		_fade.mouse_filter = Control.MOUSE_FILTER_STOP
		var tw := create_tween()
		tw.tween_property(_fade, "color:a", 1.0, 0.45).set_ease(Tween.EASE_IN)
		await tw.finished
	get_tree().change_scene_to_file(GAME_SCENE)
