## Menú de pausa estilo Terraria — panel, iconos del pack y feedback visual.
class_name PauseMenu
extends CanvasLayer

signal resume_requested
signal save_requested
signal load_requested
signal quit_to_menu_requested
signal quit_game_requested

var is_open: bool = false
var _root: Control
var _dim: ColorRect
var _panel: PanelContainer
var _panel_bg: TextureRect
var _main_vbox: VBoxContainer
var _settings_vbox: VBoxContainer
var _confirm_vbox: VBoxContainer
var _title: Label
var _subtitle: Label
var _status: Label
var _save_info: Label
var _music_slider: HSlider
var _sfx_slider: HSlider
var _fullscreen: CheckBox
var _mode: String = "main"
var _logo: TextureRect
var _open_tween: Tween


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# Dim profundo
	_dim = ColorRect.new()
	_dim.color = Color(0.01, 0.01, 0.02, 0.78)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_dim)

	# Panel central
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -230
	_panel.offset_right = 230
	_panel.offset_top = -280
	_panel.offset_bottom = 280
	_panel.pivot_offset = Vector2(230, 280)

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.05, 0.045, 0.97)
	st.set_corner_radius_all(10)
	st.border_color = Color(0.92, 0.72, 0.22, 1.0)
	st.set_border_width_all(3)
	st.shadow_color = Color(0, 0, 0, 0.7)
	st.shadow_size = 20
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 16
	st.content_margin_bottom = 16
	# Doble borde interior sutil
	st.expand_margin_left = 0
	_panel.add_theme_stylebox_override("panel", st)
	_root.add_child(_panel)

	# Textura de inventario como fondo sutil del panel
	var inv_tex: Texture2D = PremiumCatalog.load_texture("Inventory_Back14.png")
	if inv_tex == null:
		inv_tex = PremiumCatalog.load_texture("Inventory_Back.png")
	if inv_tex:
		_panel_bg = TextureRect.new()
		_panel_bg.texture = inv_tex
		_panel_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_panel_bg.stretch_mode = TextureRect.STRETCH_TILE
		_panel_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_panel_bg.modulate = Color(1, 1, 1, 0.08)
		_panel_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_panel_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.add_child(_panel_bg)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	_panel.add_child(outer)

	# Sin logo de Terraria (pack premium) — solo título del juego
	_logo = null

	_title = Label.new()
	_title.text = "PAUSA"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 30)
	_title.add_theme_color_override("font_color", Color(0.98, 0.82, 0.28))
	_title.add_theme_color_override("font_outline_color", Color(0.15, 0.1, 0.02, 0.95))
	_title.add_theme_constant_override("outline_size", 4)
	outer.add_child(_title)

	_subtitle = Label.new()
	_subtitle.text = "Minas del Olvido · Cerro Rico"
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_font_size_override("font_size", 12)
	_subtitle.add_theme_color_override("font_color", Color(0.7, 0.66, 0.55))
	outer.add_child(_subtitle)

	# Separador dorado
	outer.add_child(_make_gold_sep())

	_status = Label.new()
	_status.text = ""
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 12)
	_status.add_theme_color_override("font_color", Color(0.55, 0.92, 0.65))
	_status.custom_minimum_size = Vector2(0, 18)
	outer.add_child(_status)

	_save_info = Label.new()
	_save_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_save_info.add_theme_font_size_override("font_size", 11)
	_save_info.add_theme_color_override("font_color", Color(0.55, 0.58, 0.52))
	_save_info.custom_minimum_size = Vector2(0, 16)
	outer.add_child(_save_info)

	# ── Vista principal ──
	_main_vbox = VBoxContainer.new()
	_main_vbox.add_theme_constant_override("separation", 7)
	outer.add_child(_main_vbox)

	_add_menu_btn(_main_vbox, "Reanudar", "Item_1.png", _on_resume, Color(0.18, 0.42, 0.28), Color(0.45, 0.95, 0.55))
	_add_menu_btn(_main_vbox, "Guardar partida", "Item_8.png", _on_save, Color(0.18, 0.28, 0.42), Color(0.5, 0.75, 1.0))
	_add_menu_btn(_main_vbox, "Cargar partida", "Item_28.png", _on_load_ask, Color(0.18, 0.28, 0.42), Color(0.5, 0.75, 1.0))
	_add_menu_btn(_main_vbox, "Ajustes", "Item_75.png", _on_settings, Color(0.32, 0.28, 0.22), Color(1.0, 0.85, 0.4))
	_add_menu_btn(_main_vbox, "Menú principal", "Item_50.png", _on_menu_ask, Color(0.36, 0.26, 0.18), Color(1.0, 0.7, 0.4))
	_add_menu_btn(_main_vbox, "Salir del juego", "Item_531.png", _on_quit_game, Color(0.42, 0.16, 0.14), Color(1.0, 0.45, 0.4))

	var hotkeys := Label.new()
	hotkeys.text = "[Esc] Cerrar   ·   [F5] Guardar rápido"
	hotkeys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hotkeys.add_theme_font_size_override("font_size", 11)
	hotkeys.add_theme_color_override("font_color", Color(0.5, 0.48, 0.42))
	_main_vbox.add_child(hotkeys)

	# ── Ajustes ──
	_settings_vbox = VBoxContainer.new()
	_settings_vbox.add_theme_constant_override("separation", 10)
	_settings_vbox.visible = false
	outer.add_child(_settings_vbox)

	_settings_vbox.add_child(_section_label("Audio"))
	_settings_vbox.add_child(_slider_row("Música", true))
	_settings_vbox.add_child(_slider_row("Efectos", false))

	_settings_vbox.add_child(_make_gold_sep())
	_settings_vbox.add_child(_section_label("Pantalla"))

	_fullscreen = CheckBox.new()
	_fullscreen.text = "  Pantalla completa"
	_fullscreen.button_pressed = SettingsManager.fullscreen
	_fullscreen.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8))
	_fullscreen.add_theme_font_size_override("font_size", 14)
	_fullscreen.toggled.connect(_on_fullscreen)
	_settings_vbox.add_child(_fullscreen)

	var hints := Label.new()
	hints.text = "Los cambios se aplican al instante"
	hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hints.add_theme_font_size_override("font_size", 11)
	hints.add_theme_color_override("font_color", Color(0.55, 0.55, 0.48))
	_settings_vbox.add_child(hints)

	_add_menu_btn(_settings_vbox, "Volver", "", _show_main, Color(0.25, 0.25, 0.28), Color(0.85, 0.85, 0.8))

	# ── Confirmaciones ──
	_confirm_vbox = VBoxContainer.new()
	_confirm_vbox.add_theme_constant_override("separation", 10)
	_confirm_vbox.visible = false
	outer.add_child(_confirm_vbox)


func _section_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3))
	return l


func _make_gold_sep() -> ColorRect:
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(0.75, 0.55, 0.18, 0.55)
	return sep


func _slider_row(label_text: String, is_music: bool) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var l := Label.new()
	l.text = label_text
	l.add_theme_color_override("font_color", Color(0.88, 0.85, 0.75))
	l.add_theme_font_size_override("font_size", 13)
	box.add_child(l)
	var sl := HSlider.new()
	sl.min_value = 0
	sl.max_value = 100
	sl.custom_minimum_size = Vector2(0, 24)
	sl.scrollable = false
	if is_music:
		sl.value = SettingsManager.music_volume * 100.0
		sl.value_changed.connect(func(v: float): SettingsManager.set_music_volume(v / 100.0))
		_music_slider = sl
	else:
		sl.value = SettingsManager.sfx_volume * 100.0
		sl.value_changed.connect(func(v: float): SettingsManager.set_sfx_volume(v / 100.0))
		_sfx_slider = sl
	# Estilo slider
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.95, 0.75, 0.25)
	grab.set_corner_radius_all(4)
	grab.set_content_margin_all(4)
	sl.add_theme_stylebox_override("grabber_area", grab)
	var grab_hl := grab.duplicate() as StyleBoxFlat
	grab_hl.bg_color = Color(1.0, 0.9, 0.4)
	sl.add_theme_stylebox_override("grabber_area_highlight", grab_hl)
	var slider_bg := StyleBoxFlat.new()
	slider_bg.bg_color = Color(0.15, 0.13, 0.11)
	slider_bg.set_corner_radius_all(3)
	slider_bg.content_margin_top = 6
	slider_bg.content_margin_bottom = 6
	sl.add_theme_stylebox_override("slider", slider_bg)
	box.add_child(sl)
	return box


func _add_menu_btn(parent: Control, text: String, icon_rel: String, cb: Callable, col: Color, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = "  " + text
	btn.custom_minimum_size = Vector2(0, 44)
	btn.add_theme_font_size_override("font_size", 15)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_ALL
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER

	if icon_rel != "":
		var itex: Texture2D = PremiumCatalog.load_texture(icon_rel)
		if itex:
			btn.icon = itex
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 24)

	var n := StyleBoxFlat.new()
	n.bg_color = col
	n.set_corner_radius_all(6)
	n.set_border_width_all(2)
	n.border_color = col.lightened(0.22)
	n.content_margin_left = 14
	n.content_margin_right = 14
	n.content_margin_top = 8
	n.content_margin_bottom = 8
	btn.add_theme_stylebox_override("normal", n)

	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = col.lightened(0.14)
	h.border_color = accent
	h.shadow_color = Color(accent.r, accent.g, accent.b, 0.35)
	h.shadow_size = 6
	btn.add_theme_stylebox_override("hover", h)

	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = col.darkened(0.12)
	p.border_color = accent.darkened(0.15)
	btn.add_theme_stylebox_override("pressed", p)

	var f := h.duplicate() as StyleBoxFlat
	f.border_color = Color(0.7, 0.9, 1.0)
	btn.add_theme_stylebox_override("focus", f)

	btn.add_theme_color_override("font_color", Color(0.96, 0.95, 0.9))
	btn.add_theme_color_override("font_hover_color", Color(1, 1, 0.95))
	btn.add_theme_color_override("font_pressed_color", Color(0.9, 0.9, 0.85))

	btn.pressed.connect(cb)
	btn.mouse_entered.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2(1.025, 1.025), 0.08)
	)
	btn.mouse_exited.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.08)
	)
	parent.add_child(btn)
	return btn


func _refresh_save_info() -> void:
	if not _save_info:
		return
	if SaveManager.has_save():
		var info: Dictionary = SaveManager.get_save_info()
		_save_info.text = "Partida: Prof. %d m  ·  Oro %d  ·  %s" % [
			int(info.get("depth", 0)),
			int(info.get("gold", 0)),
			str(info.get("timestamp", "")).substr(0, 16),
		]
	else:
		_save_info.text = "Sin partida guardada"


func open_menu() -> void:
	is_open = true
	visible = true
	_show_main()
	_status.text = ""
	_refresh_save_info()
	get_tree().paused = true
	# Animación de entrada
	_panel.scale = Vector2(0.92, 0.92)
	_panel.modulate.a = 0.0
	_dim.color.a = 0.0
	if _open_tween and _open_tween.is_valid():
		_open_tween.kill()
	_open_tween = create_tween()
	_open_tween.set_parallel(true)
	_open_tween.tween_property(_dim, "color:a", 0.78, 0.18)
	_open_tween.tween_property(_panel, "modulate:a", 1.0, 0.2)
	_open_tween.tween_property(_panel, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func close_menu() -> void:
	is_open = false
	visible = false
	get_tree().paused = false
	resume_requested.emit()


func toggle() -> void:
	if is_open:
		close_menu()
	else:
		open_menu()


func _show_main() -> void:
	_mode = "main"
	_title.text = "PAUSA"
	_subtitle.text = "Minas del Olvido · Cerro Rico"
	_main_vbox.visible = true
	_settings_vbox.visible = false
	_confirm_vbox.visible = false
	_refresh_save_info()
	_clear_confirm()


func _on_resume() -> void:
	close_menu()


func _on_save() -> void:
	save_requested.emit()
	_status.text = "Partida guardada"
	_status.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))
	_refresh_save_info()


func _on_load_ask() -> void:
	if not SaveManager.has_save():
		_status.text = "No hay partida guardada"
		_status.add_theme_color_override("font_color", Color(1.0, 0.7, 0.4))
		return
	_mode = "confirm_load"
	_title.text = "¿CARGAR PARTIDA?"
	_subtitle.text = "Se perderá el progreso no guardado"
	_main_vbox.visible = false
	_settings_vbox.visible = false
	_confirm_vbox.visible = true
	_clear_confirm()
	var info: Dictionary = SaveManager.get_save_info()
	var lbl := Label.new()
	lbl.text = "Depth %d'  ·  Oro %d\n%s" % [
		int(info.get("depth", 0)),
		int(info.get("gold", 0)),
		str(info.get("timestamp", "")),
	]
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.88, 0.85, 0.75))
	_confirm_vbox.add_child(lbl)
	_add_menu_btn(_confirm_vbox, "Sí, cargar", "Item_28.png", _on_load_confirm, Color(0.2, 0.38, 0.48), Color(0.5, 0.85, 1.0))
	_add_menu_btn(_confirm_vbox, "Cancelar", "", _show_main, Color(0.28, 0.26, 0.26), Color(0.8, 0.8, 0.75))


func _on_load_confirm() -> void:
	get_tree().paused = false
	is_open = false
	visible = false
	load_requested.emit()


func _on_settings() -> void:
	_mode = "settings"
	_title.text = "AJUSTES"
	_subtitle.text = "Audio y pantalla"
	_main_vbox.visible = false
	_settings_vbox.visible = true
	_confirm_vbox.visible = false
	_music_slider.value = SettingsManager.music_volume * 100.0
	_sfx_slider.value = SettingsManager.sfx_volume * 100.0
	_fullscreen.button_pressed = SettingsManager.fullscreen


func _on_menu_ask() -> void:
	_mode = "confirm_menu"
	_title.text = "¿MENÚ PRINCIPAL?"
	_subtitle.text = "Salir de la partida actual"
	_main_vbox.visible = false
	_settings_vbox.visible = false
	_confirm_vbox.visible = true
	_clear_confirm()
	var lbl := Label.new()
	lbl.text = "¿Guardar antes de volver al menú?"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8))
	_confirm_vbox.add_child(lbl)
	_add_menu_btn(_confirm_vbox, "Guardar y salir", "Item_8.png", _on_menu_save, Color(0.18, 0.4, 0.28), Color(0.5, 0.95, 0.55))
	_add_menu_btn(_confirm_vbox, "Salir sin guardar", "", _on_menu_nosave, Color(0.42, 0.22, 0.18), Color(1.0, 0.55, 0.4))
	_add_menu_btn(_confirm_vbox, "Cancelar", "", _show_main, Color(0.28, 0.26, 0.26), Color(0.8, 0.8, 0.75))


func _on_menu_save() -> void:
	save_requested.emit()
	get_tree().paused = false
	is_open = false
	visible = false
	quit_to_menu_requested.emit()


func _on_menu_nosave() -> void:
	get_tree().paused = false
	is_open = false
	visible = false
	quit_to_menu_requested.emit()


func _on_quit_game() -> void:
	_mode = "confirm_quit"
	_title.text = "¿SALIR DEL JUEGO?"
	_subtitle.text = "Cerrar por completo"
	_main_vbox.visible = false
	_settings_vbox.visible = false
	_confirm_vbox.visible = true
	_clear_confirm()
	var lbl := Label.new()
	lbl.text = "¿Cerrar Minas del Olvido?"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.9, 0.85, 0.8))
	_confirm_vbox.add_child(lbl)
	_add_menu_btn(_confirm_vbox, "Guardar y salir", "Item_8.png", func():
		save_requested.emit()
		get_tree().paused = false
		quit_game_requested.emit()
	, Color(0.38, 0.18, 0.16), Color(1.0, 0.5, 0.4))
	_add_menu_btn(_confirm_vbox, "Salir sin guardar", "", func():
		get_tree().paused = false
		quit_game_requested.emit()
	, Color(0.42, 0.16, 0.14), Color(1.0, 0.45, 0.4))
	_add_menu_btn(_confirm_vbox, "Cancelar", "", _show_main, Color(0.28, 0.26, 0.26), Color(0.8, 0.8, 0.75))


func _on_fullscreen(pressed: bool) -> void:
	SettingsManager.set_fullscreen(pressed)


func _clear_confirm() -> void:
	for c in _confirm_vbox.get_children():
		c.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _mode == "main":
				close_menu()
			else:
				_show_main()
			get_viewport().set_input_as_handled()
