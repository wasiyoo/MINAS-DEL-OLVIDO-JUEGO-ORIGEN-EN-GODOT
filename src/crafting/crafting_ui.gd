## UI de Crafteo estilo Terraria — Panel lateral con categorías, lista de recetas,
## preview de ingredientes y botón de crafteo.
class_name CraftingUI
extends CanvasLayer

# ─── Paleta ───
const BG_DARK     := Color(0.06, 0.055, 0.05, 0.97)
const BG_MID      := Color(0.10, 0.09, 0.08, 0.96)
const BG_LIGHT    := Color(0.14, 0.12, 0.10, 0.92)
const ACCENT      := Color(0.92, 0.74, 0.18)
const ACCENT_DIM  := Color(0.55, 0.42, 0.12)
const TXT         := Color(0.94, 0.91, 0.82)
const TXT_DIM     := Color(0.62, 0.58, 0.50)
const GREEN       := Color(0.25, 0.80, 0.30)
const RED         := Color(0.85, 0.20, 0.15)
const HIGHLIGHT   := Color(0.28, 0.24, 0.16, 0.65)
const CRAFTABLE   := Color(0.12, 0.25, 0.12, 0.90)
const NOT_CRAFTABLE := Color(0.20, 0.10, 0.10, 0.90)

# ─── Estado ───
var is_open: bool = false
var selected_recipe_idx: int = -1
var current_category: int = -1  # -1 = todas
var filtered_recipes: Array = []
var unlocked_stations: Array = [""]  # "" = a mano; también inventario + cercanas
var furniture: FurnitureSystem = null
var player_ref: Node2D = null

# ─── Nodos principales ───
var main_panel: PanelContainer
var category_container: VBoxContainer
var recipe_scroll: ScrollContainer
var recipe_list: VBoxContainer
var detail_panel: PanelContainer
var detail_vbox: VBoxContainer
var craft_button: Button
var close_button: Button
var title_label: Label
var search_edit: LineEdit

# Recipe item buttons (para destacar selección)
var recipe_buttons: Array = []

# ─── Señales ───
signal crafting_done(item_id: String, amount: int)


func _ready() -> void:
	layer = 15  # Por encima del HUD
	_build_ui()
	_refresh_recipes()
	main_panel.visible = false
	
	# Registrar input para crafteo
	if not InputMap.has_action("crafting_toggle"):
		InputMap.add_action("crafting_toggle")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_C
		InputMap.action_add_event("crafting_toggle", ev)


func set_darkness_compensation(_inv: Color) -> void:
	## Ya no se usa: UI fuera del SubViewport del mundo.
	pass


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("crafting_toggle"):
		toggle()
	if Input.is_action_just_pressed("inventory_toggle") and is_open:
		close()


# ═══════════════════════════════════════════════════════════════════════════════
#  TOGGLE / OPEN / CLOSE
# ═══════════════════════════════════════════════════════════════════════════════

func toggle() -> void:
	if is_open:
		close()
	else:
		open()


func open() -> void:
	is_open = true
	GameManager.set_crafting_open(true)
	main_panel.visible = true
	_refresh_recipes()
	# Animación de apertura
	main_panel.modulate = Color(1, 1, 1, 0)
	main_panel.scale = Vector2(0.95, 0.95)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(main_panel, "modulate:a", 1.0, 0.2).set_ease(Tween.EASE_OUT)
	tw.tween_property(main_panel, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT)


func close() -> void:
	is_open = false
	GameManager.set_crafting_open(false)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(main_panel, "modulate:a", 0.0, 0.15)
	tw.tween_property(main_panel, "scale", Vector2(0.95, 0.95), 0.15)
	tw.chain().tween_callback(func(): main_panel.visible = false)


# ═══════════════════════════════════════════════════════════════════════════════
#  CONSTRUCCIÓN DE LA UI
# ═══════════════════════════════════════════════════════════════════════════════

func _build_ui() -> void:
	# ── Panel principal (centrado) ──
	main_panel = PanelContainer.new()
	var main_style := StyleBoxFlat.new()
	main_style.bg_color = BG_DARK
	main_style.set_corner_radius_all(12)
	main_style.border_color = ACCENT_DIM
	main_style.set_border_width_all(2)
	main_style.shadow_color = Color(0, 0, 0, 0.5)
	main_style.shadow_size = 8
	main_panel.add_theme_stylebox_override("panel", main_style)
	
	main_panel.anchor_left  = 0.5
	main_panel.anchor_right = 0.5
	main_panel.anchor_top   = 0.5
	main_panel.anchor_bottom = 0.5
	main_panel.offset_left  = -380
	main_panel.offset_right = 380
	main_panel.offset_top   = -280
	main_panel.offset_bottom = 280
	main_panel.pivot_offset = Vector2(380, 280)
	add_child(main_panel)
	
	# ── Layout principal: MarginContainer > HBox ──
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	main_panel.add_child(margin)
	
	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	margin.add_child(root_vbox)
	
	# ── Barra superior: Título + Cerrar ──
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	root_vbox.add_child(top_bar)
	
	title_label = Label.new()
	title_label.text = "CRAFTEO"
	title_label.add_theme_font_size_override("font_size", 22)
	title_label.add_theme_color_override("font_color", ACCENT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Icono de estación de crafteo (textura, no emoji)
	var title_tex: Texture2D = CraftingRecipes.get_item_icon_texture("mesa_trabajo")
	if title_tex:
		var title_icon := TextureRect.new()
		title_icon.texture = title_tex
		title_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		title_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		title_icon.custom_minimum_size = Vector2(28, 28)
		title_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		top_bar.add_child(title_icon)
	top_bar.add_child(title_label)
	
	close_button = Button.new()
	# ASCII only — glyphs unicode/emoji se ven corruptos en Web HTML5
	close_button.text = "X"
	close_button.add_theme_font_size_override("font_size", 18)
	close_button.custom_minimum_size = Vector2(36, 36)
	var close_style := StyleBoxFlat.new()
	close_style.bg_color = Color(0.6, 0.15, 0.10, 0.8)
	close_style.set_corner_radius_all(6)
	close_button.add_theme_stylebox_override("normal", close_style)
	var close_hover := StyleBoxFlat.new()
	close_hover.bg_color = Color(0.85, 0.20, 0.15, 0.9)
	close_hover.set_corner_radius_all(6)
	close_button.add_theme_stylebox_override("hover", close_hover)
	close_button.add_theme_color_override("font_color", TXT)
	close_button.pressed.connect(close)
	top_bar.add_child(close_button)
	
	# ── Separador ──
	var sep := HSeparator.new()
	sep.add_theme_constant_override("separation", 4)
	root_vbox.add_child(sep)
	
	# ── Contenido: HBox [Categorías | Recetas | Detalle] ──
	var content_hbox := HBoxContainer.new()
	content_hbox.add_theme_constant_override("separation", 8)
	content_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(content_hbox)
	
	# ─ Columna izquierda: Categorías ─
	_build_categories(content_hbox)
	
	# ─ Columna central: Lista de recetas ─
	_build_recipe_list(content_hbox)
	
	# ─ Columna derecha: Detalle + Craft ─
	_build_detail_panel(content_hbox)


func _build_categories(parent: HBoxContainer) -> void:
	var cat_panel := PanelContainer.new()
	var cat_style := StyleBoxFlat.new()
	cat_style.bg_color = BG_MID
	cat_style.set_corner_radius_all(8)
	cat_panel.add_theme_stylebox_override("panel", cat_style)
	cat_panel.custom_minimum_size = Vector2(160, 0)
	parent.add_child(cat_panel)
	
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cat_panel.add_child(scroll)
	
	category_container = VBoxContainer.new()
	category_container.add_theme_constant_override("separation", 4)
	scroll.add_child(category_container)
	
	# Botón "Todas"
	_add_category_button("Todas", -1, "cofre")
	
	# Categorías individuales
	var cats: Array = [
		CraftingRecipes.Category.MATERIALES,
		CraftingRecipes.Category.MUEBLES,
		CraftingRecipes.Category.ILUMINACION,
		CraftingRecipes.Category.HERRAMIENTAS,
		CraftingRecipes.Category.ARMADURAS,
		CraftingRecipes.Category.POCIONES,
		CraftingRecipes.Category.BLOQUES,
	]
	for cat_idx: int in cats:
		_add_category_button(
			CraftingRecipes.get_category_name(cat_idx),
			cat_idx,
			CraftingRecipes.get_category_icon_item(cat_idx)
		)


func _add_category_button(text: String, cat_id: int, icon_item: String = "") -> void:
	var btn := Button.new()
	btn.text = text
	btn.add_theme_font_size_override("font_size", 13)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(150, 32)
	if icon_item != "":
		var ctex: Texture2D = CraftingRecipes.get_item_icon_texture(icon_item)
		if ctex:
			btn.icon = ctex
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 20)
			btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	
	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = Color(0.12, 0.12, 0.18, 0.6)
	normal_style.set_corner_radius_all(6)
	normal_style.content_margin_left = 8
	btn.add_theme_stylebox_override("normal", normal_style)
	
	var hover_style := StyleBoxFlat.new()
	hover_style.bg_color = Color(0.20, 0.20, 0.30, 0.8)
	hover_style.set_corner_radius_all(6)
	hover_style.content_margin_left = 8
	btn.add_theme_stylebox_override("hover", hover_style)
	
	var pressed_style := StyleBoxFlat.new()
	pressed_style.bg_color = ACCENT_DIM
	pressed_style.set_corner_radius_all(6)
	pressed_style.content_margin_left = 8
	btn.add_theme_stylebox_override("pressed", pressed_style)
	
	btn.add_theme_color_override("font_color", TXT)
	btn.add_theme_color_override("font_hover_color", ACCENT)
	
	btn.pressed.connect(_on_category_pressed.bind(cat_id))
	category_container.add_child(btn)


func _build_recipe_list(parent: HBoxContainer) -> void:
	var list_panel := PanelContainer.new()
	var list_style := StyleBoxFlat.new()
	list_style.bg_color = BG_MID
	list_style.set_corner_radius_all(8)
	list_panel.add_theme_stylebox_override("panel", list_style)
	list_panel.custom_minimum_size = Vector2(260, 0)
	list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(list_panel)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	list_panel.add_child(vbox)
	
	# Barra de búsqueda (sin emoji de lupa — se corrompe en Web)
	search_edit = LineEdit.new()
	search_edit.placeholder_text = "Buscar receta..."
	search_edit.add_theme_font_size_override("font_size", 12)
	# Sin icono de limpiar del tema que a veces pinta un glyph roto
	search_edit.clear_button_enabled = false
	search_edit.custom_minimum_size = Vector2(0, 28)
	var search_style := StyleBoxFlat.new()
	search_style.bg_color = Color(0.08, 0.08, 0.14, 0.9)
	search_style.set_corner_radius_all(5)
	search_style.border_color = Color(0.30, 0.30, 0.38)
	search_style.set_border_width_all(1)
	search_style.content_margin_left = 8
	search_edit.add_theme_stylebox_override("normal", search_style)
	search_edit.add_theme_color_override("font_color", TXT)
	search_edit.add_theme_color_override("font_placeholder_color", TXT_DIM)
	search_edit.text_changed.connect(_on_search_changed)
	vbox.add_child(search_edit)
	
	# Scroll de recetas
	recipe_scroll = ScrollContainer.new()
	recipe_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	recipe_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(recipe_scroll)
	
	recipe_list = VBoxContainer.new()
	recipe_list.add_theme_constant_override("separation", 3)
	recipe_scroll.add_child(recipe_list)


func _build_detail_panel(parent: HBoxContainer) -> void:
	detail_panel = PanelContainer.new()
	var detail_style := StyleBoxFlat.new()
	detail_style.bg_color = BG_MID
	detail_style.set_corner_radius_all(8)
	detail_panel.add_theme_stylebox_override("panel", detail_style)
	detail_panel.custom_minimum_size = Vector2(260, 0)
	parent.add_child(detail_panel)
	
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	detail_panel.add_child(margin)
	
	detail_vbox = VBoxContainer.new()
	detail_vbox.add_theme_constant_override("separation", 8)
	margin.add_child(detail_vbox)
	
	# Placeholder inicial
	var placeholder := Label.new()
	placeholder.text = "Selecciona una receta\npara ver los detalles"
	placeholder.add_theme_font_size_override("font_size", 13)
	placeholder.add_theme_color_override("font_color", TXT_DIM)
	placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	placeholder.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_vbox.add_child(placeholder)


# ═══════════════════════════════════════════════════════════════════════════════
#  LÓGICA DE RECETAS
# ═══════════════════════════════════════════════════════════════════════════════

func _gather_available_stations() -> Array:
	## A mano + estaciones en inventario + estaciones colocadas cerca.
	var stations: Array = [""]
	for id: String in unlocked_stations:
		if id not in stations:
			stations.append(id)
	# Inventario: si llevas el ítem-estación, cuenta
	for sid: String in ["mesa_trabajo", "horno", "yunque", "banco_alquimia", "forja_infierno", "yunque_oricalco"]:
		if GameManager.has_item(sid) and sid not in stations:
			stations.append(sid)
	# Cercanas en el mundo
	if furniture and player_ref and is_instance_valid(player_ref):
		for sid in furniture.get_stations_near(player_ref.global_position):
			if sid not in stations:
				stations.append(sid)
	return stations


func _refresh_recipes() -> void:
	# Limpiar lista
	for child in recipe_list.get_children():
		child.queue_free()
	recipe_buttons.clear()
	
	# Obtener recetas disponibles (estaciones cercanas/inventario)
	var stations: Array = _gather_available_stations()
	var all_recipes: Array = CraftingRecipes.get_all_available_recipes(
		GameManager.inventory, stations
	)
	
	# Filtrar por categoría
	filtered_recipes.clear()
	var search_text: String = search_edit.text.strip_edges().to_lower() if search_edit else ""
	
	for recipe in all_recipes:
		if current_category >= 0 and recipe["category"] != current_category:
			continue
		if search_text != "":
			var display_name: String = CraftingRecipes.get_item_display(recipe["result"]).to_lower()
			if display_name.find(search_text) == -1:
				continue
		filtered_recipes.append(recipe)
	
	# Crear botones
	for i in range(filtered_recipes.size()):
		var recipe: Dictionary = filtered_recipes[i]
		_add_recipe_button(recipe, i)
	
	# Resetear selección si está fuera de rango
	if selected_recipe_idx >= filtered_recipes.size():
		selected_recipe_idx = -1
		_show_placeholder()


func _add_recipe_button(recipe: Dictionary, idx: int) -> void:
	var can_craft: bool = CraftingRecipes.can_craft(recipe, GameManager.inventory)
	
	var btn := Button.new()
	var display: String = CraftingRecipes.get_item_display(recipe["result"])
	var amount: int = recipe["amount"]
	var amount_txt: String = " x" + str(amount) if amount > 1 else ""
	btn.text = display + amount_txt
	btn.add_theme_font_size_override("font_size", 13)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(240, 34)
	# Icono del pack premium (no emoji)
	var itex: Texture2D = CraftingRecipes.get_item_icon_texture(str(recipe["result"]))
	if itex:
		btn.icon = itex
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 22)
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	
	var bg_color: Color = CRAFTABLE if can_craft else NOT_CRAFTABLE
	var normal_s := StyleBoxFlat.new()
	normal_s.bg_color = bg_color
	normal_s.set_corner_radius_all(5)
	normal_s.content_margin_left = 10
	btn.add_theme_stylebox_override("normal", normal_s)
	
	var hover_s := StyleBoxFlat.new()
	hover_s.bg_color = bg_color.lightened(0.15)
	hover_s.set_corner_radius_all(5)
	hover_s.content_margin_left = 10
	btn.add_theme_stylebox_override("hover", hover_s)
	
	var font_color: Color = TXT if can_craft else TXT_DIM
	btn.add_theme_color_override("font_color", font_color)
	btn.add_theme_color_override("font_hover_color", ACCENT if can_craft else TXT_DIM)
	
	btn.pressed.connect(_on_recipe_selected.bind(idx))
	recipe_list.add_child(btn)
	recipe_buttons.append(btn)


func _show_detail(recipe: Dictionary) -> void:
	# Limpiar panel de detalle
	for child in detail_vbox.get_children():
		child.queue_free()
	
	var can_craft: bool = CraftingRecipes.can_craft(recipe, GameManager.inventory)
	
	# ── Nombre del item (icono textura + texto) ──
	var name_row := HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	name_row.add_theme_constant_override("separation", 8)
	detail_vbox.add_child(name_row)
	var result_tex: Texture2D = CraftingRecipes.get_item_icon_texture(str(recipe["result"]))
	if result_tex:
		var result_icon := TextureRect.new()
		result_icon.texture = result_tex
		result_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		result_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		result_icon.custom_minimum_size = Vector2(32, 32)
		result_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		name_row.add_child(result_icon)
	var name_label := Label.new()
	var display: String = CraftingRecipes.get_item_display(recipe["result"])
	name_label.text = display
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.add_theme_color_override("font_color", ACCENT)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_row.add_child(name_label)
	
	# ── Cantidad producida ──
	if recipe["amount"] > 1:
		var amt_label := Label.new()
		amt_label.text = "Produce: x" + str(recipe["amount"])
		amt_label.add_theme_font_size_override("font_size", 12)
		amt_label.add_theme_color_override("font_color", GREEN)
		amt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail_vbox.add_child(amt_label)
	
	# ── Descripción ──
	var desc: String = CraftingRecipes.get_item_desc(recipe["result"])
	if desc != "":
		var desc_label := Label.new()
		desc_label.text = desc
		desc_label.add_theme_font_size_override("font_size", 11)
		desc_label.add_theme_color_override("font_color", TXT_DIM)
		desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail_vbox.add_child(desc_label)
	
	# ── Separador ──
	detail_vbox.add_child(HSeparator.new())
	
	# ── Estación requerida ──
	var station: String = recipe["station"]
	var station_label := Label.new()
	station_label.text = "Estacion: " + CraftingRecipes.get_station_name(station)
	station_label.add_theme_font_size_override("font_size", 12)
	var avail: Array = _gather_available_stations()
	var has_station: bool = station == "" or station in avail
	if has_station and station != "" and furniture and player_ref:
		# Indicar si es por proximidad
		var near: Array = furniture.get_stations_near(player_ref.global_position) if furniture else []
		if station in near:
			station_label.text += "  (cerca ✓)"
		elif GameManager.has_item(station):
			station_label.text += "  (inventario ✓)"
	station_label.add_theme_color_override("font_color", GREEN if has_station else RED)
	detail_vbox.add_child(station_label)
	
	# ── Separador ──
	detail_vbox.add_child(HSeparator.new())
	
	# ── Ingredientes ──
	var ing_title := Label.new()
	ing_title.text = "Ingredientes:"
	ing_title.add_theme_font_size_override("font_size", 13)
	ing_title.add_theme_color_override("font_color", TXT)
	detail_vbox.add_child(ing_title)
	
	for item_id: String in recipe["ingredients"]:
		var needed: int = recipe["ingredients"][item_id]
		var have: int = GameManager.inventory.get(item_id, 0)
		var has_enough: bool = have >= needed
		
		var ing_name: String = CraftingRecipes.get_item_display(item_id)
		
		var ing_hbox := HBoxContainer.new()
		ing_hbox.add_theme_constant_override("separation", 6)
		detail_vbox.add_child(ing_hbox)
		
		var ing_tex: Texture2D = CraftingRecipes.get_item_icon_texture(item_id)
		if ing_tex:
			var ing_icon_tr := TextureRect.new()
			ing_icon_tr.texture = ing_tex
			ing_icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ing_icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ing_icon_tr.custom_minimum_size = Vector2(20, 20)
			ing_icon_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ing_hbox.add_child(ing_icon_tr)
		
		var ing_label := Label.new()
		ing_label.text = ing_name
		ing_label.add_theme_font_size_override("font_size", 12)
		ing_label.add_theme_color_override("font_color", TXT if has_enough else RED)
		ing_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ing_hbox.add_child(ing_label)
		
		var count_label := Label.new()
		count_label.text = str(have) + "/" + str(needed)
		count_label.add_theme_font_size_override("font_size", 12)
		count_label.add_theme_color_override("font_color", GREEN if has_enough else RED)
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_label.custom_minimum_size = Vector2(60, 0)
		ing_hbox.add_child(count_label)
		
		# Checkmark o X (ASCII)
		var check := Label.new()
		check.text = " OK" if has_enough else " X"
		check.add_theme_font_size_override("font_size", 12)
		check.add_theme_color_override("font_color", GREEN if has_enough else RED)
		ing_hbox.add_child(check)
	
	# ── Spacer ──
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_vbox.add_child(spacer)
	
	# ── Botón de crafteo ──
	craft_button = Button.new()
	craft_button.text = "CRAFTEAR" if can_craft else "Faltan materiales"
	craft_button.add_theme_font_size_override("font_size", 16)
	craft_button.custom_minimum_size = Vector2(0, 44)
	craft_button.disabled = not can_craft
	if can_craft:
		var craft_tex: Texture2D = CraftingRecipes.get_item_icon_texture("yunque")
		if craft_tex == null:
			craft_tex = CraftingRecipes.get_item_icon_texture("mesa_trabajo")
		if craft_tex:
			craft_button.icon = craft_tex
			craft_button.expand_icon = true
			craft_button.add_theme_constant_override("icon_max_width", 24)
			craft_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	
	var craft_normal := StyleBoxFlat.new()
	craft_normal.bg_color = Color(0.18, 0.55, 0.20) if can_craft else Color(0.30, 0.15, 0.12)
	craft_normal.set_corner_radius_all(8)
	craft_button.add_theme_stylebox_override("normal", craft_normal)
	
	var craft_hover := StyleBoxFlat.new()
	craft_hover.bg_color = Color(0.22, 0.68, 0.25) if can_craft else Color(0.30, 0.15, 0.12)
	craft_hover.set_corner_radius_all(8)
	craft_button.add_theme_stylebox_override("hover", craft_hover)
	
	var craft_disabled := StyleBoxFlat.new()
	craft_disabled.bg_color = Color(0.20, 0.12, 0.10, 0.7)
	craft_disabled.set_corner_radius_all(8)
	craft_button.add_theme_stylebox_override("disabled", craft_disabled)
	
	craft_button.add_theme_color_override("font_color", TXT)
	craft_button.add_theme_color_override("font_disabled_color", TXT_DIM)
	
	craft_button.pressed.connect(_on_craft_pressed)
	detail_vbox.add_child(craft_button)


func _show_placeholder() -> void:
	for child in detail_vbox.get_children():
		child.queue_free()
	var placeholder := Label.new()
	placeholder.text = "Selecciona una receta\npara ver los detalles"
	placeholder.add_theme_font_size_override("font_size", 13)
	placeholder.add_theme_color_override("font_color", TXT_DIM)
	placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	placeholder.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_vbox.add_child(placeholder)


# ═══════════════════════════════════════════════════════════════════════════════
#  CALLBACKS
# ═══════════════════════════════════════════════════════════════════════════════

func _on_category_pressed(cat_id: int) -> void:
	current_category = cat_id
	selected_recipe_idx = -1
	_refresh_recipes()
	_show_placeholder()


func _on_search_changed(_new_text: String) -> void:
	selected_recipe_idx = -1
	_refresh_recipes()
	_show_placeholder()


func _on_recipe_selected(idx: int) -> void:
	selected_recipe_idx = idx
	if idx >= 0 and idx < filtered_recipes.size():
		_show_detail(filtered_recipes[idx])
		# Highlight del botón seleccionado
		for i in range(recipe_buttons.size()):
			var btn: Button = recipe_buttons[i]
			if i == idx:
				btn.modulate = Color(1.2, 1.2, 1.0)
			else:
				btn.modulate = Color.WHITE


func _on_craft_pressed() -> void:
	if selected_recipe_idx < 0 or selected_recipe_idx >= filtered_recipes.size():
		return
	
	var recipe: Dictionary = filtered_recipes[selected_recipe_idx]
	if not CraftingRecipes.can_craft(recipe, GameManager.inventory):
		return
	var station_need: String = str(recipe.get("station", ""))
	var avail_st: Array = _gather_available_stations()
	if station_need != "" and station_need not in avail_st:
		GameManager.toast_message.emit("Necesitas la estación: " + CraftingRecipes.get_station_name(station_need), Color(1.0, 0.55, 0.35))
		return
	
	# Consumir ingredientes
	for item_id: String in recipe["ingredients"]:
		var needed: int = recipe["ingredients"][item_id]
		GameManager.remove_from_inventory(item_id, needed)
	
	# Dar resultado
	var result_id: String = recipe["result"]
	var amount: int = recipe["amount"]
	GameManager.add_to_inventory(result_id, amount)
	
	# Desbloquear estaciones si se craftea una (también se usan al colocarlas)
	if CraftingRecipes.ITEM_INFO.has(result_id):
		var info: Dictionary = CraftingRecipes.ITEM_INFO[result_id]
		if info.has("station") and info["station"] == true:
			if result_id not in unlocked_stations:
				unlocked_stations.append(result_id)
	
	# Aplicar buffs directos
	_apply_item_effects(result_id)
	
	# Emitir señal
	crafting_done.emit(result_id, amount)
	
	# Refresh UI
	_refresh_recipes()
	# Re-seleccionar misma receta para actualizar detalle
	if selected_recipe_idx < filtered_recipes.size():
		_show_detail(filtered_recipes[selected_recipe_idx])
	else:
		selected_recipe_idx = -1
		_show_placeholder()
	
	# Efecto visual de éxito
	_craft_success_effect()


func _apply_item_effects(item_id: String) -> void:
	if not CraftingRecipes.ITEM_INFO.has(item_id):
		return
	var info: Dictionary = CraftingRecipes.ITEM_INFO[item_id]

	# Bonus de HP al equipar armaduras (al craftear se "equipan")
	if info.has("hp_bonus"):
		GameManager.player_max_hp += info["hp_bonus"]
		GameManager.player_hp = mini(GameManager.player_hp + info["hp_bonus"], GameManager.player_max_hp)
		GameManager.player_hp_changed.emit(GameManager.player_hp, GameManager.player_max_hp)
	# Las pociones se guardan en inventario y se usan con [H] — no se consumen al craftear


func _craft_success_effect() -> void:
	if craft_button:
		craft_button.modulate = Color(1.5, 1.8, 1.5)
		var tw := create_tween()
		tw.tween_property(craft_button, "modulate", Color.WHITE, 0.3)
	
	# Flash en título
	title_label.modulate = Color(1.5, 1.5, 0.8)
	var tw2 := create_tween()
	tw2.tween_property(title_label, "modulate", Color.WHITE, 0.4)
