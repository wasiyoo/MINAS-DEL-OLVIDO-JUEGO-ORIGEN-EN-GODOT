## HUD estilo Terraria limpio — sin paneles solapados.
class_name GameHUD
extends CanvasLayer

const GOLD_CLR  := Color(1.0, 0.86, 0.22)
const TXT       := Color(0.96, 0.94, 0.88)
const DIM       := Color(0.78, 0.72, 0.82)
const BIOME_CLR := Color(0.75, 0.90, 1.0)
const SLOT_BG   := Color(0.12, 0.08, 0.14, 0.92)
const SLOT_EDGE := Color(0.55, 0.35, 0.55, 0.95)
const SLOT_SEL  := Color(1.0, 0.88, 0.30, 1.0)
const PANEL_BG  := Color(0.08, 0.05, 0.10, 0.88)
const HUD_DARK  := "res://assets/ui/hud_dark/"
const CORRUPT_PURPLE := Color(0.72, 0.35, 0.95)
const HP_RED := Color(0.92, 0.18, 0.22)

const BIOME_ICONS: Dictionary = {
	"Bosque": "🌲", "Desierto": "🏜", "Tundra": "❄", "Jungla": "🌴",
	"Corrupción": "💜", "Costa": "🏖", "Océano": "🏖", "Superficie": "🌄",
	"Subsuelo": "⛏", "Subsuelo del Bosque": "⛏", "Subsuelo del Desierto": "⛏",
	"Subsuelo Nevado": "⛏", "Subsuelo de la Jungla": "⛏", "Subsuelo Corrupto": "💜",
	"Subsuelo de la Costa": "⛏", "Subsuelo Costero": "⛏", "Minas Superficiales": "⛏",
	"Cavernas de Piedra": "🪨", "Cuevas de Hielo": "🧊", "Cuevas del Desierto": "🏜",
	"Raíces de la Jungla": "🌿", "Cuevas de la Costa": "🏖", "Grutas Costeras": "🏖",
	"Cavernas Corruptas": "💜", "Cavernas Heladas": "🧊", "Catacumbas de Arena": "🏜",
	"Cavernas de la Jungla": "🌿", "Cavernas Profundas": "🕳", "Minas Antiguas": "🛤",
	"Inframundo": "🔥", "Profundidades": "🔥",
}

# ── Nodos ──
var hearts_container: HFlowContainer
var info_label: Label
var oxygen_label: Label
var main_hotbar: HBoxContainer
var main_hotbar_slots: Array = []
var build_bar: PanelContainer
var build_slots_row: HBoxContainer
var selected_build_label: Label
var build_slot_buttons: Array = []
var inv_panel: PanelContainer
var inv_text: RichTextLabel = null  # legacy
var inv_scroll: ScrollContainer = null
var inv_list: VBoxContainer = null
var inv_visible: bool = false
var ctrl_label: Label
var toast_label: Label
var toast_tween: Tween
var death_overlay: ColorRect
var gold_notif: Label
var gold_notif_tween: Tween

# HUD Dark Corruption (mockup Codex)
var status_root: Control = null
var hp_value_label: Label = null
var gold_value_label: Label = null
var corrupt_value_label: Label = null
var hp_bar: ProgressBar = null
var corrupt_bar: ProgressBar = null
var depth_banner: Control = null  # legacy null
var depth_banner_label: Label = null  # legacy null
var hotbar_ornament: TextureRect = null
var build_bar_wrap: Control = null

# Compat (señales antiguas / lógica)
var hp_label: Label = null
var depth_label: Label = null
var tool_label: Label = null
var biome_label: Label = null
var gold_label: Label = null
var kill_label: Label = null
var morality_label: Label = null
var oxygen_bar: ProgressBar = null
var build_hint_label: Label = null
var ctrl_panel: Control = null

var _hp_display: float = 100.0
var _o2_display: float = 100.0
var _ctrl_fade_t: float = 0.0
var _pause_cb: Callable
var pause_btn: BaseButton = null
const CTRL_VISIBLE_TIME: float = 10.0
const BUILD_SLOT_SIZE := 44
const HOTBAR_SLOTS := 10


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS  # el botón de pausa funciona aunque el árbol esté en pausa
	_build_ui()
	_connect_signals()
	_hp_display = float(GameManager.player_hp)
	_refresh_build_hotbar()
	_refresh_status_panel()


func set_pause_callback(cb: Callable) -> void:
	_pause_cb = cb
	# El botón ya conecta a _on_pause_pressed en _build_pause_button()


func _on_pause_pressed() -> void:
	if _pause_cb.is_valid():
		_pause_cb.call()


func set_darkness_compensation(_inv: Color) -> void:
	pass


func _process(delta: float) -> void:
	# Con el menú de pausa abierto no se abre inventario ni se anima el HUD
	if get_tree().paused:
		return
	if Input.is_action_just_pressed("inventory_toggle"):
		inv_visible = not inv_visible
		inv_panel.visible = inv_visible
		GameManager.set_inventory_open(inv_visible)
		if inv_visible:
			_refresh_inventory()

	_hp_display = lerpf(_hp_display, float(GameManager.player_hp), 8.0 * delta)
	_o2_display = lerpf(_o2_display, GameManager.player_oxygen, 8.0 * delta)
	_refresh_oxygen()
	_refresh_info()
	_update_main_hotbar_selection()

	_ctrl_fade_t += delta
	if _ctrl_fade_t > CTRL_VISIBLE_TIME and ctrl_label:
		var a: float = clampf(1.0 - (_ctrl_fade_t - CTRL_VISIBLE_TIME) / 2.0, 0.0, 1.0)
		ctrl_label.modulate.a = a
		if a <= 0.01:
			ctrl_label.visible = false


# ═══════════════════════════════════════════════════════════════════════════════
#  BUILD UI — HUD Dark Corruption (mockup Codex pixel-perfect)
# ═══════════════════════════════════════════════════════════════════════════════

func _hud_tex(name: String) -> Texture2D:
	var path: String = HUD_DARK + name
	if ResourceLoader.exists(path):
		var t: Resource = load(path)
		if t is Texture2D:
			return t as Texture2D
	var abs_p: String = ProjectSettings.globalize_path(path)
	if not abs_p.is_empty() and FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img:
			return ImageTexture.create_from_image(img)
	# PCK web / sin import: buffer PNG
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f:
			var buf := f.get_buffer(f.get_length())
			f.close()
			var img2 := Image.new()
			if img2.load_png_from_buffer(buf) == OK:
				return ImageTexture.create_from_image(img2)
	return null


func _pix_tex(tr: TextureRect) -> void:
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _style_9slice(tex_name: String = "panel_9slice.png") -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	var tex: Texture2D = _hud_tex(tex_name)
	if tex:
		sb.texture = tex
		sb.texture_margin_left = 40
		sb.texture_margin_right = 40
		sb.texture_margin_top = 40
		sb.texture_margin_bottom = 40
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 16
	sb.content_margin_bottom = 14
	return sb


func _build_ui() -> void:
	hearts_container = HFlowContainer.new()
	hearts_container.visible = false
	add_child(hearts_container)

	info_label = Label.new()
	info_label.visible = false
	add_child(info_label)

	_build_status_panel()
	# depth banner (PICO · m) eliminado a pedido del usuario
	_build_pause_button()

	oxygen_label = Label.new()
	oxygen_label.position = Vector2(14, 136)
	oxygen_label.add_theme_font_size_override("font_size", 12)
	oxygen_label.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	oxygen_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	oxygen_label.add_theme_constant_override("outline_size", 2)
	oxygen_label.visible = false
	add_child(oxygen_label)

	_build_bottom_bar()
	_build_controls()
	_build_inventory_panel()
	_build_gold_notification()
	_build_toast()
	_build_death_overlay()


func _build_status_panel() -> void:
	## Mockup: un solo marco ornate con 3 filas (VIDA / ORO / CORRUPCIÓN).
	status_root = Control.new()
	status_root.name = "StatusPanel"
	status_root.position = Vector2(10, 8)
	status_root.custom_minimum_size = Vector2(304, 124)
	status_root.size = Vector2(304, 124)
	add_child(status_root)

	# Shell precompuesto del atlas (esquinas + bordes + relleno)
	var shell := TextureRect.new()
	shell.texture = _hud_tex("status_panel_shell.png")
	if shell.texture == null:
		shell.texture = _hud_tex("panel_9slice.png")
	_pix_tex(shell)
	shell.stretch_mode = TextureRect.STRETCH_SCALE
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	status_root.add_child(shell)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 18)
	pad.add_theme_constant_override("margin_right", 18)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 12)
	status_root.add_child(pad)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	pad.add_child(vbox)

	# --- VIDA ---
	var row_hp := _make_status_row("icon_heart.png", "VIDA", Color(0.98, 0.82, 0.84), true)
	hp_value_label = row_hp["value"] as Label
	hp_bar = row_hp["bar"] as ProgressBar
	_apply_bar_texture(hp_bar, "hp_bar_strip.png", HP_RED)
	vbox.add_child(row_hp["root"] as Control)

	# divisor sutil
	vbox.add_child(_make_divider())

	# --- ORO ---
	var row_g := _make_status_row("icon_coin.png", "ORO", Color(0.98, 0.88, 0.45), false)
	gold_value_label = row_g["value"] as Label
	vbox.add_child(row_g["root"] as Control)

	vbox.add_child(_make_divider())

	# --- CORRUPCIÓN ---
	var row_c := _make_status_row("icon_corrupt.png", "CORRUPCIÓN", Color(0.88, 0.72, 1.0), true)
	corrupt_value_label = row_c["value"] as Label
	corrupt_bar = row_c["bar"] as ProgressBar
	_apply_bar_texture(corrupt_bar, "corrupt_bar_strip.png", CORRUPT_PURPLE)
	vbox.add_child(row_c["root"] as Control)


func _make_divider() -> ColorRect:
	var d := ColorRect.new()
	d.custom_minimum_size = Vector2(0, 1)
	d.color = Color(0.45, 0.28, 0.38, 0.55)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d


func _make_status_row(
	icon_name: String,
	title: String,
	title_col: Color,
	with_bar: bool = true
) -> Dictionary:
	## Fila mockup: [icono]  TITULO valor
	##                [======== barra ========]
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	root.custom_minimum_size = Vector2(0, 30 if with_bar else 22)

	var icon := TextureRect.new()
	icon.texture = _hud_tex(icon_name)
	_pix_tex(icon)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(24, 24)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	root.add_child(icon)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 2)
	root.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	col.add_child(top)

	var tlab := Label.new()
	tlab.text = title
	tlab.add_theme_font_size_override("font_size", 12)
	tlab.add_theme_color_override("font_color", title_col)
	tlab.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	tlab.add_theme_constant_override("outline_size", 2)
	top.add_child(tlab)

	var val := Label.new()
	val.text = "0"
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	val.add_theme_font_size_override("font_size", 12)
	val.add_theme_color_override("font_color", TXT)
	val.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	val.add_theme_constant_override("outline_size", 2)
	top.add_child(val)

	var bar: ProgressBar = null
	if with_bar:
		bar = ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 100
		bar.value = 100
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 12)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(bar)

	return {"root": root, "value": val, "bar": bar}


func _apply_bar_texture(bar: ProgressBar, strip_name: String, fill_fallback: Color) -> void:
	if bar == null:
		return
	var strip: Texture2D = _hud_tex(strip_name)
	var under := StyleBoxFlat.new()
	under.bg_color = Color(0.06, 0.03, 0.07, 0.95)
	under.set_corner_radius_all(2)
	under.set_border_width_all(1)
	under.border_color = Color(0.22, 0.10, 0.18, 0.9)
	under.content_margin_left = 0
	under.content_margin_right = 0
	under.content_margin_top = 0
	under.content_margin_bottom = 0
	bar.add_theme_stylebox_override("background", under)
	if strip:
		var fill := StyleBoxTexture.new()
		fill.texture = strip
		fill.texture_margin_left = 13
		fill.texture_margin_right = 13
		fill.texture_margin_top = 0
		fill.texture_margin_bottom = 0
		fill.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		bar.add_theme_stylebox_override("fill", fill)
	else:
		var fill_sb := StyleBoxFlat.new()
		fill_sb.bg_color = fill_fallback
		fill_sb.set_corner_radius_all(2)
		bar.add_theme_stylebox_override("fill", fill_sb)


func _build_pause_button() -> void:
	var tex_n: Texture2D = _hud_tex("pause48_normal.png")
	if tex_n == null:
		tex_n = _hud_tex("pause-button-normal.png")
	var tex_h: Texture2D = _hud_tex("pause48_hover.png")
	if tex_h == null:
		tex_h = _hud_tex("pause-button-hover.png")
	var tex_p: Texture2D = _hud_tex("pause48_pressed.png")
	if tex_p == null:
		tex_p = _hud_tex("pause-button-pressed.png")

	if tex_n:
		var tb := TextureButton.new()
		tb.texture_normal = tex_n
		if tex_h:
			tb.texture_hover = tex_h
		if tex_p:
			tb.texture_pressed = tex_p
		tb.ignore_texture_size = true
		tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		tb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tb.tooltip_text = "Pausa [Esc / P]"
		tb.anchor_left = 1.0
		tb.anchor_right = 1.0
		tb.offset_left = -56
		tb.offset_right = -8
		tb.offset_top = 8
		tb.offset_bottom = 56
		tb.focus_mode = Control.FOCUS_NONE
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tb.pressed.connect(_on_pause_pressed)
		add_child(tb)
		pause_btn = tb
	else:
		pause_btn = Button.new()
		pause_btn.text = "II"
		pause_btn.anchor_left = 1.0
		pause_btn.anchor_right = 1.0
		pause_btn.offset_left = -56
		pause_btn.offset_right = -8
		pause_btn.offset_top = 8
		pause_btn.offset_bottom = 56
		pause_btn.pressed.connect(_on_pause_pressed)
		add_child(pause_btn)


func _build_bottom_bar() -> void:
	## Hotbar mockup: shell ornate + 10 tools + build slots (sin texto de ayuda).
	var wrap := Control.new()
	wrap.name = "BottomHotbarWrap"
	wrap.anchor_left = 0.5
	wrap.anchor_right = 0.5
	wrap.anchor_top = 1.0
	wrap.anchor_bottom = 1.0
	wrap.offset_left = -360
	wrap.offset_right = 360
	wrap.offset_top = -140
	wrap.offset_bottom = -8
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(wrap)
	build_bar_wrap = wrap

	# Shell precompuesto (incluye ornamento diamante superior)
	var shell := TextureRect.new()
	shell.texture = _hud_tex("hotbar_shell.png")
	_pix_tex(shell)
	shell.stretch_mode = TextureRect.STRETCH_SCALE
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.add_child(shell)

	# Panel invisible solo para layout (sin StyleBox visual)
	var root := PanelContainer.new()
	var empty := StyleBoxEmpty.new()
	root.add_theme_stylebox_override("panel", empty)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 28
	root.offset_right = -28
	root.offset_top = 22
	root.offset_bottom = -16
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.add_child(root)
	build_bar = root

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(vbox)

	# Label oculto (API legacy / toasts de selección)
	selected_build_label = Label.new()
	selected_build_label.visible = false
	selected_build_label.text = ""
	vbox.add_child(selected_build_label)

	main_hotbar = HBoxContainer.new()
	main_hotbar.add_theme_constant_override("separation", 4)
	main_hotbar.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(main_hotbar)

	var tools := [
		{"key": "1", "icon": "P", "name": "Pico", "item": 1},
		{"key": "2", "icon": "L", "name": "Pala", "item": 3521},
		{"key": "3", "icon": "H", "name": "Hacha", "item": 10},
		{"key": "T", "icon": "A", "name": "Antorcha", "item": 8},
		{"key": "H", "icon": "V", "name": "Pocion", "item": 28},
		{"key": "Q", "icon": "D", "name": "Dinamita", "item": 167},
		{"key": "E", "icon": "I", "name": "Inventario", "item": 48},
		{"key": "C", "icon": "C", "name": "Crafteo", "item": 36},
		{"key": "F", "icon": "U", "name": "Usar", "item": 3349},
		{"key": "R", "icon": "E", "name": "Espejo", "item": 50},
	]
	main_hotbar_slots.clear()
	for i in range(tools.size()):
		var t: Dictionary = tools[i]
		var slot := _make_tool_slot(t["key"], t["icon"], t["name"], int(t.get("item", -1)))
		main_hotbar.add_child(slot["panel"])
		main_hotbar_slots.append(slot)

	build_slots_row = HBoxContainer.new()
	build_slots_row.add_theme_constant_override("separation", 4)
	build_slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(build_slots_row)


func _make_tool_slot(key: String, icon: String, name: String, item_id: int = -1) -> Dictionary:
	## Slot 44×44 con textura atlas (slot_n / slot_s).
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(44, 44)
	slot.mouse_filter = Control.MOUSE_FILTER_STOP

	var bg := TextureRect.new()
	bg.name = "SlotBg"
	bg.texture = _hud_tex("slot_n.png")
	if bg.texture == null:
		bg.texture = _hud_tex("slot_normal.png")
	_pix_tex(bg)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot.add_child(bg)

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0)
	st.set_border_width_all(0)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 6
	center.offset_right = -6
	center.offset_top = 6
	center.offset_bottom = -6
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(center)

	var item_tex: Texture2D = null
	if item_id >= 0:
		item_tex = PremiumCatalog.load_texture(PremiumCatalog.item_path(item_id))
	if item_tex:
		var tr := TextureRect.new()
		tr.texture = item_tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.custom_minimum_size = Vector2(26, 26)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		center.add_child(tr)
	else:
		var lbl := Label.new()
		lbl.text = icon
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", TXT)
		center.add_child(lbl)

	var key_lbl := Label.new()
	key_lbl.text = key
	key_lbl.position = Vector2(3, 1)
	key_lbl.add_theme_font_size_override("font_size", 9)
	key_lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.7))
	key_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	key_lbl.add_theme_constant_override("outline_size", 2)
	key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(key_lbl)
	slot.tooltip_text = "%s [%s]" % [name, key]
	return {"panel": slot, "style": st, "key": key, "bg": bg}


func _build_controls() -> void:
	## Tips bajo el panel de status (no solapar mockup).
	ctrl_label = Label.new()
	ctrl_label.text = "[WASD] mover · [Click] minar · [Esc] pausa · [E] inv · [C] craft · [F5] guardar"
	ctrl_label.position = Vector2(14, 138)
	ctrl_label.size = Vector2(560, 20)
	ctrl_label.add_theme_font_size_override("font_size", 11)
	ctrl_label.add_theme_color_override("font_color", DIM)
	ctrl_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	ctrl_label.add_theme_constant_override("outline_size", 2)
	add_child(ctrl_label)
	ctrl_panel = ctrl_label


func _build_inventory_panel() -> void:
	inv_panel = PanelContainer.new()
	var style_tex := _style_9slice("panel_9slice.png")
	if style_tex.texture != null:
		inv_panel.add_theme_stylebox_override("panel", style_tex)
	else:
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color(0.07, 0.04, 0.09, 0.94)
		flat.set_corner_radius_all(8)
		flat.border_color = Color(0.58, 0.35, 0.55, 0.95)
		flat.set_border_width_all(2)
		flat.shadow_color = Color(0.3, 0.05, 0.4, 0.4)
		flat.shadow_size = 12
		flat.content_margin_left = 10
		flat.content_margin_right = 10
		flat.content_margin_top = 8
		flat.content_margin_bottom = 8
		inv_panel.add_theme_stylebox_override("panel", flat)
	inv_panel.anchor_left = 0.5
	inv_panel.anchor_right = 0.5
	inv_panel.anchor_top = 0.5
	inv_panel.anchor_bottom = 0.5
	inv_panel.offset_left = -220
	inv_panel.offset_right = 220
	inv_panel.offset_top = -240
	inv_panel.offset_bottom = 200
	inv_panel.visible = false
	add_child(inv_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	inv_panel.add_child(vbox)

	var title := Label.new()
	title.text = "INVENTARIO"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", GOLD_CLR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	# Lista con iconos de textura (compatible HTML5; sin emoji)
	inv_scroll = ScrollContainer.new()
	inv_scroll.custom_minimum_size = Vector2(400, 360)
	inv_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(inv_scroll)

	inv_list = VBoxContainer.new()
	inv_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_list.add_theme_constant_override("separation", 4)
	inv_scroll.add_child(inv_list)

	var hint := Label.new()
	hint.text = "[E] cerrar"
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(hint)


func _build_gold_notification() -> void:
	gold_notif = Label.new()
	gold_notif.add_theme_font_size_override("font_size", 16)
	gold_notif.add_theme_color_override("font_color", GOLD_CLR)
	gold_notif.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	gold_notif.add_theme_constant_override("outline_size", 3)
	gold_notif.modulate.a = 0.0
	gold_notif.anchor_left = 1.0
	gold_notif.anchor_right = 1.0
	gold_notif.offset_left = -240
	gold_notif.offset_right = -42
	gold_notif.offset_top = 72
	gold_notif.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(gold_notif)


func _build_toast() -> void:
	toast_label = Label.new()
	toast_label.add_theme_font_size_override("font_size", 15)
	toast_label.add_theme_color_override("font_color", TXT)
	toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	toast_label.add_theme_constant_override("outline_size", 4)
	toast_label.modulate.a = 0.0
	toast_label.anchor_left = 0.5
	toast_label.anchor_right = 0.5
	toast_label.offset_left = -320
	toast_label.offset_right = 320
	toast_label.offset_top = 100
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(toast_label)


func _build_death_overlay() -> void:
	death_overlay = ColorRect.new()
	death_overlay.color = Color(0.02, 0.0, 0.0, 0.0)
	death_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(death_overlay)


# ═══════════════════════════════════════════════════════════════════════════════
#  REFRESH
# ═══════════════════════════════════════════════════════════════════════════════

func _refresh_hearts() -> void:
	# Vida va al panel de status (barra roja)
	_refresh_status_panel()


func _refresh_info() -> void:
	_refresh_status_panel()


func _refresh_status_panel() -> void:
	var hp: int = GameManager.player_hp
	var mx: int = maxi(1, GameManager.player_max_hp)
	# Mockup: "VIDA 100/100" — valor al lado del título
	if hp_value_label:
		hp_value_label.text = "%d/%d" % [hp, mx]
	if hp_bar:
		hp_bar.max_value = 100.0
		hp_bar.value = clampf(float(hp) / float(mx) * 100.0, 0.0, 100.0)
	if gold_value_label:
		gold_value_label.text = str(GameManager.total_gold)
	# Corrupción = inverso de moralidad minera (0 respetuoso → 100 codicioso)
	var corrupt: int = clampi(100 - GameManager.morality, 0, 100)
	if corrupt_value_label:
		corrupt_value_label.text = "%d%%" % corrupt
	if corrupt_bar:
		corrupt_bar.value = float(corrupt)


func _refresh_oxygen() -> void:
	var show_o2: bool = GameManager.oxygen_active or GameManager.player_oxygen < GameManager.player_max_oxygen * 0.98
	if oxygen_label:
		oxygen_label.visible = show_o2
		if show_o2:
			oxygen_label.text = "Oxigeno %d/%d" % [int(GameManager.player_oxygen), int(GameManager.player_max_oxygen)]
			if GameManager.player_oxygen < 25.0 and GameManager.oxygen_active:
				oxygen_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.35))
			else:
				oxygen_label.add_theme_color_override("font_color", Color(0.4, 0.85, 1.0))


func _refresh_morality() -> void:
	_refresh_info()


func _update_main_hotbar_selection() -> void:
	if main_hotbar_slots.is_empty():
		return
	var sel: int = 0
	match GameManager.current_tool:
		GameManager.Tool.PICKAXE: sel = 0
		GameManager.Tool.SHOVEL: sel = 1
		GameManager.Tool.AXE: sel = 2
	var tex_n: Texture2D = _hud_tex("slot_n.png")
	if tex_n == null:
		tex_n = _hud_tex("slot_normal.png")
	var tex_s: Texture2D = _hud_tex("slot_s.png")
	if tex_s == null:
		tex_s = _hud_tex("slot_selected.png")
	for i in range(main_hotbar_slots.size()):
		var slot_data: Dictionary = main_hotbar_slots[i]
		var panel: Control = slot_data["panel"] as Control
		var bg: TextureRect = null
		if slot_data.has("bg") and slot_data["bg"] is TextureRect:
			bg = slot_data["bg"] as TextureRect
		elif panel:
			bg = panel.get_node_or_null("SlotBg") as TextureRect
		if bg == null:
			continue
		if i == sel:
			if tex_s:
				bg.texture = tex_s
		else:
			if tex_n:
				bg.texture = tex_n


# ═══════════════════════════════════════════════════════════════════════════════
#  SEÑALES
# ═══════════════════════════════════════════════════════════════════════════════

func _connect_signals() -> void:
	GameManager.player_hp_changed.connect(_on_hp)
	GameManager.player_oxygen_changed.connect(_on_oxygen)
	GameManager.depth_changed.connect(_on_depth)
	GameManager.inventory_changed.connect(_on_inv)
	GameManager.gold_collected.connect(_on_gold)
	GameManager.biome_changed.connect(_on_biome)
	GameManager.toast_message.connect(_on_toast)
	GameManager.player_died.connect(_on_death)
	GameManager.player_respawned.connect(_on_respawn)
	GameManager.enemy_killed.connect(_on_kill)
	GameManager.build_hotbar_changed.connect(_refresh_build_hotbar)
	GameManager.build_selection_changed.connect(_on_build_selection)
	GameManager.morality_changed.connect(func(_v, _c): _refresh_morality())


func _on_hp(_new_hp: int, _max_hp: int) -> void:
	_refresh_hearts()
	_refresh_info()


func _on_oxygen(_val: float, _mx: float) -> void:
	_refresh_oxygen()


func _on_depth(_d: int) -> void:
	_refresh_info()


func _on_biome(biome_name: String) -> void:
	_refresh_info()
	show_toast(biome_name, BIOME_CLR)


func _on_gold(amount: int) -> void:
	_refresh_info()
	gold_notif.text = "+%d oro" % amount
	if gold_notif_tween:
		gold_notif_tween.kill()
	gold_notif_tween = create_tween()
	gold_notif_tween.set_parallel(true)
	gold_notif_tween.tween_property(gold_notif, "modulate:a", 1.0, 0.12)
	gold_notif_tween.tween_property(gold_notif, "offset_top", 68.0, 0.12)
	gold_notif_tween.set_parallel(false)
	gold_notif_tween.tween_interval(0.7)
	gold_notif_tween.set_parallel(true)
	gold_notif_tween.tween_property(gold_notif, "modulate:a", 0.0, 0.35)
	gold_notif_tween.tween_property(gold_notif, "offset_top", 85.0, 0.35)


func _on_inv() -> void:
	if inv_visible:
		_refresh_inventory()
	_refresh_info()


func _on_build_selection(_item_id: String) -> void:
	_refresh_build_hotbar()


func _on_kill() -> void:
	pass


func _on_toast(text: String, color: Color) -> void:
	show_toast(text, color)


func show_toast(text: String, color: Color = TXT) -> void:
	toast_label.text = text
	toast_label.add_theme_color_override("font_color", color)
	if toast_tween:
		toast_tween.kill()
	toast_label.modulate.a = 0.0
	toast_label.offset_top = 110
	toast_tween = create_tween()
	toast_tween.set_parallel(true)
	toast_tween.tween_property(toast_label, "modulate:a", 1.0, 0.15)
	toast_tween.tween_property(toast_label, "offset_top", 100.0, 0.15)
	toast_tween.set_parallel(false)
	toast_tween.tween_interval(2.0)
	toast_tween.set_parallel(true)
	toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.45)
	toast_tween.tween_property(toast_label, "offset_top", 88.0, 0.45)


func _on_death() -> void:
	var tw := create_tween()
	tw.tween_property(death_overlay, "color:a", 0.55, 0.5)


func _on_respawn() -> void:
	var tw := create_tween()
	tw.tween_property(death_overlay, "color:a", 0.0, 0.7)
	_hp_display = float(GameManager.player_hp)
	_refresh_hearts()
	_refresh_info()


func _refresh_build_hotbar() -> void:
	if not build_slots_row:
		return
	for child in build_slots_row.get_children():
		child.queue_free()
	build_slot_buttons.clear()

	var items: Array[String] = GameManager.build_hotbar
	if items.is_empty():
		var empty := Label.new()
		empty.text = "mina bloques para construir"
		empty.add_theme_font_size_override("font_size", 11)
		empty.add_theme_color_override("font_color", DIM)
		build_slots_row.add_child(empty)
		if selected_build_label:
			selected_build_label.text = "Bloques [4-0]"
		return

	# Máximo 10 slots visibles
	var n: int = mini(items.size(), 10)
	for i in range(n):
		var item_id: String = items[i]
		var btn := _make_build_slot(item_id, i)
		build_slots_row.add_child(btn)
		build_slot_buttons.append(btn)
	_update_selected_build_label()


func _make_build_slot(item_id: String, index: int) -> Button:
	## Slot de construcción con texturas del atlas (igual que mockup).
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(40, 40)
	btn.toggle_mode = true
	btn.button_pressed = (item_id == GameManager.selected_build_item)
	btn.focus_mode = Control.FOCUS_NONE
	var count: int = GameManager.get_item_count(item_id)
	var itex: Texture2D = PremiumCatalog.get_item_icon_texture(item_id)
	if itex:
		btn.icon = itex
		btn.expand_icon = true
		btn.text = str(count)
		btn.add_theme_font_size_override("font_size", 10)
		btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	else:
		btn.text = str(count)
		btn.add_theme_font_size_override("font_size", 12)
	btn.tooltip_text = "%s x%d" % [BuildCatalog.get_display_name(item_id), count]

	var tex_n: Texture2D = _hud_tex("slot_n.png")
	if tex_n == null:
		tex_n = _hud_tex("slot_normal.png")
	var tex_h: Texture2D = _hud_tex("slot_h.png")
	if tex_h == null:
		tex_h = _hud_tex("slot_hover.png")
	var tex_s: Texture2D = _hud_tex("slot_s.png")
	if tex_s == null:
		tex_s = _hud_tex("slot_selected.png")

	if tex_n:
		var sn := StyleBoxTexture.new()
		sn.texture = tex_n
		sn.texture_margin_left = 6
		sn.texture_margin_right = 6
		sn.texture_margin_top = 6
		sn.texture_margin_bottom = 6
		sn.content_margin_left = 4
		sn.content_margin_right = 4
		sn.content_margin_top = 4
		sn.content_margin_bottom = 4
		btn.add_theme_stylebox_override("normal", sn)
		if tex_h:
			var sh := sn.duplicate() as StyleBoxTexture
			sh.texture = tex_h
			btn.add_theme_stylebox_override("hover", sh)
		else:
			btn.add_theme_stylebox_override("hover", sn)
		if tex_s:
			var ss := sn.duplicate() as StyleBoxTexture
			ss.texture = tex_s
			btn.add_theme_stylebox_override("pressed", ss)
			btn.add_theme_stylebox_override("hover_pressed", ss)
		else:
			btn.add_theme_stylebox_override("pressed", sn)
			btn.add_theme_stylebox_override("hover_pressed", sn)
	else:
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.10, 0.06, 0.12, 0.95)
		normal.set_corner_radius_all(4)
		normal.border_color = Color(0.45, 0.28, 0.42)
		normal.set_border_width_all(2)
		btn.add_theme_stylebox_override("normal", normal)
		var hover := normal.duplicate() as StyleBoxFlat
		hover.border_color = Color(0.75, 0.55, 0.95)
		btn.add_theme_stylebox_override("hover", hover)
		var pressed := normal.duplicate() as StyleBoxFlat
		pressed.border_color = SLOT_SEL
		pressed.set_border_width_all(3)
		btn.add_theme_stylebox_override("pressed", pressed)
		btn.add_theme_stylebox_override("hover_pressed", pressed)

	btn.add_theme_color_override("font_color", TXT)
	btn.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	btn.add_theme_constant_override("outline_size", 2)
	btn.pressed.connect(_on_build_slot_pressed.bind(index))
	return btn


func _on_build_slot_pressed(index: int) -> void:
	if GameManager.selected_build_index == index:
		GameManager.clear_build_selection()
	else:
		GameManager.select_build_index(index)


func _update_selected_build_label() -> void:
	if not selected_build_label:
		return
	if GameManager.is_build_mode():
		var id: String = GameManager.selected_build_item
		selected_build_label.text = "> %s x%d  · click der. coloca  · [X] quita" % [
			BuildCatalog.get_display_name(id),
			GameManager.get_item_count(id),
		]
		selected_build_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.55))
	else:
		selected_build_label.text = "Bloques [4-0] / rueda  ·  click der. coloca"
		selected_build_label.add_theme_color_override("font_color", DIM)


func _refresh_inventory() -> void:
	if inv_list == null:
		return
	for c in inv_list.get_children():
		c.queue_free()

	if GameManager.inventory.is_empty():
		var empty := Label.new()
		empty.text = "Vacio"
		empty.add_theme_color_override("font_color", DIM)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inv_list.add_child(empty)
		return

	# Oro primero
	if GameManager.inventory.has("oro") and int(GameManager.inventory["oro"]) > 0:
		inv_list.add_child(_make_inv_row("oro", int(GameManager.inventory["oro"]), true))

	var keys: Array = GameManager.inventory.keys()
	keys.sort()
	for item_name in keys:
		if str(item_name) == "oro":
			continue
		var amt: int = int(GameManager.inventory[item_name])
		if amt <= 0:
			continue
		inv_list.add_child(_make_inv_row(str(item_name), amt, false))

	if GameManager.total_gold > 0 or GameManager.kill_count > 0:
		var sep := HSeparator.new()
		sep.modulate = Color(1, 1, 1, 0.25)
		inv_list.add_child(sep)
	if GameManager.total_gold > 0:
		var tot := Label.new()
		tot.text = "Total oro: %d" % GameManager.total_gold
		tot.add_theme_color_override("font_color", GOLD_CLR)
		tot.add_theme_font_size_override("font_size", 13)
		inv_list.add_child(tot)
	if GameManager.kill_count > 0:
		var kills := Label.new()
		kills.text = "Kills: %d" % GameManager.kill_count
		kills.add_theme_color_override("font_color", Color(0.78, 0.62, 0.62))
		kills.add_theme_font_size_override("font_size", 12)
		inv_list.add_child(kills)


func _make_inv_row(item_id: String, amount: int, is_gold: bool = false) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.custom_minimum_size = Vector2(0, 34)

	# Slot de fondo + icono
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(32, 32)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.14, 0.14, 0.18, 0.95)
	st.set_corner_radius_all(3)
	st.set_border_width_all(1)
	st.border_color = SLOT_EDGE
	slot.add_theme_stylebox_override("panel", st)

	var inv_back: Texture2D = PremiumCatalog.load_texture("Inventory_Back.png")
	if inv_back:
		var bg := TextureRect.new()
		bg.texture = inv_back
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = null
	if is_gold:
		tex = PremiumCatalog.load_texture(PremiumCatalog.item_path(73))  # monedas
		if tex == null:
			tex = PremiumCatalog.load_texture(PremiumCatalog.item_path(72))
	else:
		tex = PremiumCatalog.get_item_icon_texture(item_id)
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.custom_minimum_size = Vector2(24, 24)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		center.add_child(tr)
	else:
		# Fallback sin emoji: iniciales del item
		var fb := Label.new()
		var disp: String = CraftingRecipes.get_item_display(item_id)
		fb.text = disp.substr(0, 1).to_upper()
		fb.add_theme_font_size_override("font_size", 14)
		fb.add_theme_color_override("font_color", TXT)
		fb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		center.add_child(fb)
	slot.add_child(center)
	row.add_child(slot)

	var name_lbl := Label.new()
	if is_gold:
		name_lbl.text = "Oro"
		name_lbl.add_theme_color_override("font_color", GOLD_CLR)
	else:
		name_lbl.text = CraftingRecipes.get_item_display(item_id)
		name_lbl.add_theme_color_override("font_color", TXT)
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_lbl)

	var amt_lbl := Label.new()
	amt_lbl.text = "x%d" % amount
	amt_lbl.add_theme_font_size_override("font_size", 14)
	amt_lbl.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0) if not is_gold else GOLD_CLR)
	amt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	amt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amt_lbl.custom_minimum_size = Vector2(48, 0)
	row.add_child(amt_lbl)

	return row
