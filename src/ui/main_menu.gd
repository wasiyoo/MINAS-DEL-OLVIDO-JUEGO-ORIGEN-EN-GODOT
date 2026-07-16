## Menú principal — usa el arte contextual tal cual (logo + botones dibujados).
extends Control

const MENU_ART := "res://assets/ui/main_menu.png"
const LOADING_SCENE := "res://scenes/loading_screen.tscn"
## Tamaño nativo del arte de menú
const ART_W: float = 1024.0
const ART_H: float = 569.0

## Rects de botones en coordenadas del arte (px), medidos sobre el PNG 1024×569.
## Cuerpo real ≈ x 414–609; se amplía un poco el hitbox para el click.
const BTN_PLAY := Rect2(400, 272, 226, 58)
const BTN_SETTINGS := Rect2(400, 344, 226, 58)
const BTN_QUIT := Rect2(400, 416, 226, 58)

var bg: TextureRect
var art_host: Control
var btn_play: Button
var btn_settings: Button
var btn_quit: Button
var btn_continue: Button
var save_info_label: Label
var settings_panel: PanelContainer
var music_slider: HSlider
var sfx_slider: HSlider
var fullscreen_check: CheckBox
var _fade: ColorRect
var _buttons: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	# Reposicionar hotspots cuando cambie el tamaño
	resized.connect(_layout_art_and_buttons)
	call_deferred("_layout_art_and_buttons")
	_play_enter_fade()


func _build_ui() -> void:
	# Color de relleno detrás (bordes si hay letterbox)
	var fill := ColorRect.new()
	fill.color = Color(0.04, 0.03, 0.03)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fill)

	# Contenedor del arte (mantiene aspect ratio del PNG)
	art_host = Control.new()
	art_host.name = "ArtHost"
	art_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art_host)

	bg = TextureRect.new()
	bg.name = "Background"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# SOLO el arte contextual del menú (logo + botones dibujados en el PNG).
	# No usar SplashScreens del pack: rompe el layout y los hotspots.
	var tex: Texture2D = load(MENU_ART) as Texture2D
	if tex == null and ResourceLoader.exists(MENU_ART):
		tex = ResourceLoader.load(MENU_ART) as Texture2D
	if tex:
		bg.texture = tex
	art_host.add_child(bg)

	# Hotspots transparentes sobre los botones ya dibujados en el arte
	btn_play = _make_hotspot("JUGAR")
	btn_settings = _make_hotspot("AJUSTES")
	btn_quit = _make_hotspot("SALIR")
	art_host.add_child(btn_play)
	art_host.add_child(btn_settings)
	art_host.add_child(btn_quit)
	_buttons = [btn_play, btn_settings, btn_quit]

	btn_play.pressed.connect(_on_play_new)
	btn_settings.pressed.connect(_on_settings)
	btn_quit.pressed.connect(_on_quit)
	btn_play.tooltip_text = "JUGAR — Nueva partida"

	for b in _buttons:
		b.mouse_entered.connect(_on_btn_hover.bind(b, true))
		b.mouse_exited.connect(_on_btn_hover.bind(b, false))

	# Continuar (si hay save) — barra bajo el arte
	_build_continue_bar()
	_build_settings_panel()

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.z_index = 50
	add_child(_fade)

	if not tex:
		_build_fallback_labels()


func _layout_art_and_buttons() -> void:
	if not art_host:
		return
	var vw: float = size.x
	var vh: float = size.y
	if vw < 2.0 or vh < 2.0:
		return
	# Cover: llena pantalla manteniendo aspect (puede recortar un poco)
	var scale: float = maxf(vw / ART_W, vh / ART_H)
	var dw: float = ART_W * scale
	var dh: float = ART_H * scale
	var ox: float = (vw - dw) * 0.5
	var oy: float = (vh - dh) * 0.5
	art_host.position = Vector2(ox, oy)
	art_host.size = Vector2(dw, dh)

	_place_hotspot(btn_play, BTN_PLAY, scale)
	_place_hotspot(btn_settings, BTN_SETTINGS, scale)
	_place_hotspot(btn_quit, BTN_QUIT, scale)


func _place_hotspot(btn: Button, art_rect: Rect2, scale: float) -> void:
	if not btn:
		return
	btn.position = art_rect.position * scale
	btn.size = art_rect.size * scale
	btn.pivot_offset = btn.size * 0.5


func _make_hotspot(label: String) -> Button:
	var btn := Button.new()
	btn.name = "Btn_" + label
	btn.text = ""
	btn.tooltip_text = label
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.flat = false

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0, 0, 0, 0)
	normal.set_corner_radius_all(8)
	normal.set_border_width_all(0)
	btn.add_theme_stylebox_override("normal", normal)

	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1.0, 0.92, 0.45, 0.10)
	hover.set_corner_radius_all(8)
	hover.set_border_width_all(2)
	hover.border_color = Color(1.0, 0.95, 0.55, 0.85)
	hover.shadow_color = Color(1.0, 0.8, 0.25, 0.4)
	hover.shadow_size = 10
	btn.add_theme_stylebox_override("hover", hover)

	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(1.0, 0.88, 0.3, 0.18)
	pressed.set_corner_radius_all(8)
	pressed.set_border_width_all(2)
	pressed.border_color = Color(1.0, 0.95, 0.65, 1.0)
	btn.add_theme_stylebox_override("pressed", pressed)

	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = Color(0.7, 0.9, 1.0, 0.9)
	btn.add_theme_stylebox_override("focus", focus)
	return btn


func _on_btn_hover(btn: Button, enter: bool) -> void:
	var tw := create_tween()
	btn.pivot_offset = btn.size * 0.5
	tw.tween_property(btn, "scale", Vector2(1.05, 1.05) if enter else Vector2.ONE, 0.1).set_ease(Tween.EASE_OUT)


func _build_fallback_labels() -> void:
	var title := Label.new()
	title.text = "MINAS DEL OLVIDO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_top = 80
	title.offset_bottom = 140
	title.offset_left = -300
	title.offset_right = 300
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.92, 0.72, 0.25))
	add_child(title)
	for b in _buttons:
		if b:
			b.text = b.tooltip_text
			b.add_theme_font_size_override("font_size", 20)
			b.add_theme_color_override("font_color", Color.WHITE)


func _build_settings_panel() -> void:
	settings_panel = PanelContainer.new()
	settings_panel.visible = false
	settings_panel.anchor_left = 0.5
	settings_panel.anchor_right = 0.5
	settings_panel.anchor_top = 0.5
	settings_panel.anchor_bottom = 0.5
	settings_panel.offset_left = -210
	settings_panel.offset_right = 210
	settings_panel.offset_top = -170
	settings_panel.offset_bottom = 170
	settings_panel.z_index = 30

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.05, 0.95)
	style.set_corner_radius_all(10)
	style.border_color = Color(0.78, 0.58, 0.22, 0.95)
	style.set_border_width_all(2)
	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 14
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	settings_panel.add_theme_stylebox_override("panel", style)
	add_child(settings_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	settings_panel.add_child(vbox)

	var title := Label.new()
	title.text = "AJUSTES"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.95, 0.8, 0.3))
	vbox.add_child(title)

	var ml := Label.new()
	ml.text = "Música"
	ml.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8))
	vbox.add_child(ml)
	music_slider = HSlider.new()
	music_slider.min_value = 0.0
	music_slider.max_value = 100.0
	music_slider.value = SettingsManager.music_volume * 100.0
	music_slider.custom_minimum_size = Vector2(0, 22)
	music_slider.value_changed.connect(func(v: float): SettingsManager.set_music_volume(v / 100.0))
	vbox.add_child(music_slider)

	var sl := Label.new()
	sl.text = "Efectos"
	sl.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8))
	vbox.add_child(sl)
	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 100.0
	sfx_slider.value = SettingsManager.sfx_volume * 100.0
	sfx_slider.custom_minimum_size = Vector2(0, 22)
	sfx_slider.value_changed.connect(func(v: float): SettingsManager.set_sfx_volume(v / 100.0))
	vbox.add_child(sfx_slider)

	fullscreen_check = CheckBox.new()
	fullscreen_check.text = "  Pantalla completa"
	fullscreen_check.button_pressed = SettingsManager.fullscreen
	fullscreen_check.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8))
	fullscreen_check.toggled.connect(_on_fullscreen)
	vbox.add_child(fullscreen_check)

	var save_hint := Label.new()
	save_hint.text = "En partida: [F5] Guardar  ·  [F6] Guardar y menú"
	save_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	save_hint.add_theme_font_size_override("font_size", 11)
	save_hint.add_theme_color_override("font_color", Color(0.7, 0.68, 0.55))
	vbox.add_child(save_hint)

	if SaveManager.has_save():
		var cont := Button.new()
		cont.text = "Cargar partida guardada"
		cont.custom_minimum_size = Vector2(0, 36)
		cont.pressed.connect(func():
			settings_panel.visible = false
			_on_continue()
		)
		vbox.add_child(cont)
		var del := Button.new()
		del.text = "Borrar partida"
		del.custom_minimum_size = Vector2(0, 32)
		del.pressed.connect(func():
			if FileAccess.file_exists(SaveManager.SAVE_PATH):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.SAVE_PATH))
			_refresh_save_info_label()
			settings_panel.visible = false
		)
		vbox.add_child(del)

	var close_btn := Button.new()
	close_btn.text = "Cerrar"
	close_btn.custom_minimum_size = Vector2(0, 40)
	close_btn.pressed.connect(func(): settings_panel.visible = false)
	vbox.add_child(close_btn)


func _play_enter_fade() -> void:
	if not _fade:
		return
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.9).set_ease(Tween.EASE_IN_OUT)


func _build_continue_bar() -> void:
	var bar := HBoxContainer.new()
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -260
	bar.offset_right = 260
	bar.offset_top = -52
	bar.offset_bottom = -12
	bar.add_theme_constant_override("separation", 12)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.z_index = 15
	add_child(bar)

	btn_continue = Button.new()
	# Sin emoji: en HTML5/Web no hay fuente de emoji y se ve el icono roto
	btn_continue.text = "CONTINUAR PARTIDA"
	btn_continue.custom_minimum_size = Vector2(260, 36)
	btn_continue.visible = SaveManager.has_save()
	btn_continue.pressed.connect(_on_continue)
	_style_solid_button(btn_continue, Color(0.25, 0.45, 0.35))
	# Icono de textura (pico / inventario del pack premium)
	var cont_icon: Texture2D = PremiumCatalog.load_texture(PremiumCatalog.item_path(1))
	if cont_icon == null:
		cont_icon = PremiumCatalog.load_texture("Inventory_Back.png")
	if cont_icon:
		btn_continue.icon = cont_icon
		btn_continue.expand_icon = true
		btn_continue.add_theme_constant_override("icon_max_width", 22)
	bar.add_child(btn_continue)

	save_info_label = Label.new()
	save_info_label.add_theme_font_size_override("font_size", 11)
	save_info_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.6))
	save_info_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_refresh_save_info_label()
	bar.add_child(save_info_label)


func _refresh_save_info_label() -> void:
	if not save_info_label:
		return
	if not SaveManager.has_save():
		save_info_label.text = "Sin partida guardada  ·  En juego: [F5] guardar"
		if btn_continue:
			btn_continue.visible = false
		return
	var info: Dictionary = SaveManager.get_save_info()
	# Texto plano compatible con Web (sin emoji de monedas)
	save_info_label.text = "Profundidad %d m  ·  Oro %d  ·  %s" % [
		int(info.get("depth", 0)),
		int(info.get("gold", 0)),
		str(info.get("timestamp", "")).substr(0, 16),
	]
	if btn_continue:
		btn_continue.visible = true


func _style_solid_button(btn: Button, col: Color) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = col
	n.set_corner_radius_all(6)
	n.set_border_width_all(2)
	n.border_color = col.lightened(0.35)
	btn.add_theme_stylebox_override("normal", n)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = col.lightened(0.15)
	h.border_color = Color(1.0, 0.9, 0.4)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_color_override("font_color", Color(0.95, 0.95, 0.9))
	btn.add_theme_font_size_override("font_size", 14)


func _go_to_loading() -> void:
	if settings_panel:
		settings_panel.visible = false
	if _fade:
		_fade.mouse_filter = Control.MOUSE_FILTER_STOP
		_fade.color.a = 0.0
		var tw := create_tween()
		tw.tween_property(_fade, "color:a", 1.0, 0.45)
		tw.tween_callback(func(): get_tree().change_scene_to_file(LOADING_SCENE))
	else:
		get_tree().change_scene_to_file(LOADING_SCENE)


func _on_play_new() -> void:
	## Nueva partida — confirma si ya hay un save
	if SaveManager.has_save():
		_show_new_game_confirm()
		return
	_start_new_game()


func _start_new_game() -> void:
	SaveManager.request_new_game()
	GameManager.reset_for_new_game()
	_go_to_loading()


func _show_new_game_confirm() -> void:
	var dlg := ConfirmationDialog.new()
	dlg.title = "Nueva partida"
	dlg.dialog_text = "Hay una partida guardada.\n¿Empezar de cero? (se puede sobrescribir al guardar)"
	dlg.ok_button_text = "Nueva partida"
	dlg.cancel_button_text = "Cancelar"
	dlg.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(dlg)
	dlg.confirmed.connect(func():
		_start_new_game()
		dlg.queue_free()
	)
	dlg.canceled.connect(dlg.queue_free)
	dlg.close_requested.connect(dlg.queue_free)
	dlg.popup_centered()


func _on_continue() -> void:
	if not SaveManager.request_load_game():
		return
	_go_to_loading()


func _on_settings() -> void:
	if settings_panel:
		settings_panel.visible = not settings_panel.visible
		if settings_panel.visible:
			_refresh_save_info_label()


func _on_quit() -> void:
	if _fade:
		_fade.mouse_filter = Control.MOUSE_FILTER_STOP
		var tw := create_tween()
		tw.tween_property(_fade, "color:a", 1.0, 0.4)
		tw.tween_callback(func(): get_tree().quit())
	else:
		get_tree().quit()


func _on_fullscreen(pressed: bool) -> void:
	SettingsManager.set_fullscreen(pressed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if settings_panel and settings_panel.visible:
			settings_panel.visible = false
		else:
			_on_quit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		if settings_panel and settings_panel.visible:
			return
		if SaveManager.has_save():
			_on_continue()
		else:
			_on_play_new()
		get_viewport().set_input_as_handled()
