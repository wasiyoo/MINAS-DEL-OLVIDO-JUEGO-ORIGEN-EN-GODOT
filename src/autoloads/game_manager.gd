## Singleton global — Estado del jugador, inventario e inputs (v3 polish).
extends Node

# ─── Señales globales ───
signal player_hp_changed(new_hp: int, max_hp: int)
signal depth_changed(depth: int)
signal inventory_changed()
signal block_mined(block_type: int, position: Vector2i)
signal enemy_killed()
signal gold_collected(amount: int)
signal biome_changed(biome_name: String)
signal item_crafted(item_id: String, amount: int)
signal player_died()
signal player_respawned()
signal toast_message(text: String, color: Color)
signal build_selection_changed(item_id: String)
signal build_hotbar_changed()
signal morality_changed(value: int, flame_color: Color)
signal story_flag(flag: String)
signal player_oxygen_changed(new_o2: float, max_o2: float)

# ─── Estadísticas del jugador ───
var player_hp: int = 100
var player_max_hp: int = 100
var player_base_max_hp: int = 100  # sin armadura; cristales suman aquí
var life_crystals_used: int = 0
const MAX_LIFE_CRYSTALS: int = 10  # +200 HP máx de cristales
var current_depth: int = 0
var total_gold: int = 0
var current_biome_name: String = "Bosque"
var is_player_dead: bool = false
var kill_count: int = 0
var blocks_mined: int = 0

# ─── Oscuridad / oxígeno (GDD) ───
## 0 = luz total, 1 = oscuridad total (actualizado desde main cada frame)
var darkness_level: float = 0.0
var player_oxygen: float = 100.0
var player_max_oxygen: float = 100.0
var oxygen_active: bool = false  # true en Fase 4 / profundidades
const OXYGEN_DRAIN_RATE: float = 1.0   # por segundo en zona profunda
const OXYGEN_REGEN_RATE: float = 8.0   # fuera de zona
const OXYGEN_DAMAGE_INTERVAL: float = 1.0
var _oxygen_dmg_cd: float = 0.0

# ─── Moralidad Minera (GDD: La Veta del Diablo) ───
# 0–100: <40 baja (rojo), 40–60 neutro (amarillo), >60 alta (azul)
var morality: int = 50
var challa_biomes: Dictionary = {}  # biome_name -> true
var altars_offered: int = 0
var supports_destroyed: int = 0
var ending_reached: String = ""  # "" | "A" | "B"
var player_name: String = "Tito Quispe Condori"
var story_flags: Dictionary = {}  # flag -> true

# ─── Inventario ───
var inventory: Dictionary = {}

# ─── Construcción ───
var build_hotbar: Array[String] = []   # items placeables disponibles
var selected_build_item: String = ""   # "" = no hay bloque seleccionado
var selected_build_index: int = -1
var ui_blocks_world: bool = false      # inventario / crafteo abiertos
var _inv_open: bool = false
var _craft_open: bool = false


func set_inventory_open(open: bool) -> void:
	_inv_open = open
	ui_blocks_world = _inv_open or _craft_open


func set_crafting_open(open: bool) -> void:
	_craft_open = open
	ui_blocks_world = _inv_open or _craft_open

# ─── Herramienta equipada ───
enum Tool { PICKAXE, SHOVEL, AXE }  # AXE = hacha (talar / madera)
var current_tool: Tool = Tool.PICKAXE

func _ready() -> void:
	_setup_input_map()
	gold_collected.connect(_on_gold_collected)
	enemy_killed.connect(_on_enemy_killed)
	inventory_changed.connect(_refresh_build_hotbar)
	# El kit de inicio se da al empezar partida nueva (no al cargar)
	if not SaveManager.load_requested:
		_give_starting_gear()


func reset_for_new_game() -> void:
	## Limpia estado antes de una partida nueva.
	player_hp = 100
	player_max_hp = 100
	player_base_max_hp = 100
	life_crystals_used = 0
	player_oxygen = 100.0
	player_max_oxygen = 100.0
	oxygen_active = false
	current_depth = 0
	total_gold = 0
	current_biome_name = "Bosque"
	is_player_dead = false
	kill_count = 0
	blocks_mined = 0
	morality = 50
	challa_biomes.clear()
	altars_offered = 0
	supports_destroyed = 0
	ending_reached = ""
	story_flags.clear()
	inventory.clear()
	current_tool = Tool.PICKAXE
	selected_build_item = ""
	selected_build_index = -1
	_give_starting_gear()
	player_hp_changed.emit(player_hp, player_max_hp)
	morality_changed.emit(morality, get_flame_color())


func _process(delta: float) -> void:
	if is_player_dead:
		return
	_update_oxygen(delta)


func _update_oxygen(delta: float) -> void:
	## Oxígeno solo en zonas profundas (Fase 4 / Corazón Ígneo).
	if oxygen_active:
		var prev: float = player_oxygen
		player_oxygen = maxf(0.0, player_oxygen - OXYGEN_DRAIN_RATE * delta)
		if absf(prev - player_oxygen) > 0.05:
			player_oxygen_changed.emit(player_oxygen, player_max_oxygen)
		if player_oxygen <= 0.0:
			_oxygen_dmg_cd -= delta
			if _oxygen_dmg_cd <= 0.0:
				_oxygen_dmg_cd = OXYGEN_DAMAGE_INTERVAL
				take_damage(8)
				toast_message.emit("😵 Sin oxígeno… ¡sube o busca aire!", Color(0.6, 0.85, 1.0))
	else:
		_oxygen_dmg_cd = 0.0
		if player_oxygen < player_max_oxygen:
			player_oxygen = minf(player_max_oxygen, player_oxygen + OXYGEN_REGEN_RATE * delta)
			player_oxygen_changed.emit(player_oxygen, player_max_oxygen)


func set_oxygen_zone(active: bool) -> void:
	if oxygen_active == active:
		return
	oxygen_active = active
	if active:
		toast_message.emit("El aire se espesa… oxigeno activo", Color(0.55, 0.8, 1.0))
	player_oxygen_changed.emit(player_oxygen, player_max_oxygen)


func boost_max_oxygen(amount: float) -> void:
	player_max_oxygen += amount
	player_oxygen = minf(player_max_oxygen, player_oxygen + amount)
	player_oxygen_changed.emit(player_oxygen, player_max_oxygen)


func _give_starting_gear() -> void:
	# Kit de inicio + material de construcción
	add_to_inventory("carbon", 16)
	add_to_inventory("tierra", 48)
	add_to_inventory("piedra", 32)
	add_to_inventory("arena", 16)
	add_to_inventory("plataforma", 36)
	add_to_inventory("tabla", 40)
	add_to_inventory("gel", 8)
	add_to_inventory("pico_madera", 1)
	add_to_inventory("pared_madera", 40)
	add_to_inventory("antorcha_pared", 8)
	add_to_inventory("ofrenda", 3)
	add_to_inventory("coca", 6)
	add_to_inventory("singani", 2)
	add_to_inventory("dinamita", 2)  # kit inicial + quest K'ari da más
	_refresh_build_hotbar()
	if has_item("tierra"):
		select_build_item("tierra")
	elif has_item("plataforma"):
		select_build_item("plataforma")
	# La intro narrativa (StoryManager) reemplaza los toasts de bienvenida


# ─── Input Map ───────────────────────────────────────────────────────────────

func _setup_input_map() -> void:
	_add_key("move_left",  KEY_A)
	_add_key("move_right", KEY_D)
	_add_key("move_down",  KEY_S)
	_add_key("jump",       KEY_W)
	_add_key("jump",       KEY_SPACE)
	_add_mouse("mine",     MOUSE_BUTTON_LEFT)
	_add_mouse("attack",   MOUSE_BUTTON_RIGHT)  # también colocar si hay bloque
	_add_key("inventory_toggle", KEY_E)
	_add_key("crafting_toggle",  KEY_C)
	_add_key("place_torch",      KEY_T)
	_add_key("use_potion",       KEY_H)
	_add_key("interact",         KEY_F)
	_add_key("use_mirror",       KEY_R)
	_add_key("use_crystal",      KEY_G)
	_add_key("challa",           KEY_V)  # Ch'allar (ofrenda de líquido)
	_set_key("use_dynamite",     KEY_Q)  # Dinamita (GDD)
	_set_key("save_game",        KEY_F5)  # Guardar partida
	_add_key("slot_1", KEY_1)
	_add_key("slot_2", KEY_2)
	_add_key("slot_3", KEY_3)
	_add_key("build_prev", KEY_BRACKETLEFT)
	_add_key("build_next", KEY_BRACKETRIGHT)
	_set_key("build_deselect", KEY_X)  # Deseleccionar bloque (Q = dinamita)

	# Slots de construcción 4–0
	_add_key("build_slot_0", KEY_4)
	_add_key("build_slot_1", KEY_5)
	_add_key("build_slot_2", KEY_6)
	_add_key("build_slot_3", KEY_7)
	_add_key("build_slot_4", KEY_8)
	_add_key("build_slot_5", KEY_9)
	_add_key("build_slot_6", KEY_0)


func _add_key(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	# Evitar duplicados
	for existing in InputMap.action_get_events(action):
		if existing is InputEventKey and existing.physical_keycode == keycode:
			return
	InputMap.action_add_event(action, ev)


func _set_key(action: String, keycode: Key) -> void:
	## Reemplaza teclas de la acción (evita que Q quede en deseleccionar).
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)


func _add_mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for existing in InputMap.action_get_events(action):
		if existing is InputEventMouseButton and existing.button_index == button:
			return
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


# ─── Inventario ──────────────────────────────────────────────────────────────

func add_to_inventory(item_name: String, amount: int = 1) -> void:
	if inventory.has(item_name):
		inventory[item_name] += amount
	else:
		inventory[item_name] = amount
	inventory_changed.emit()


func remove_from_inventory(item_name: String, amount: int = 1) -> bool:
	if inventory.has(item_name) and inventory[item_name] >= amount:
		inventory[item_name] -= amount
		if inventory[item_name] <= 0:
			inventory.erase(item_name)
		inventory_changed.emit()
		return true
	return false


func has_item(item_name: String, amount: int = 1) -> bool:
	return inventory.has(item_name) and inventory[item_name] >= amount


func get_item_count(item_name: String) -> int:
	return int(inventory.get(item_name, 0))


# ─── Hotbar de construcción ──────────────────────────────────────────────────

func _refresh_build_hotbar() -> void:
	var prev: String = selected_build_item
	build_hotbar = BuildCatalog.build_hotbar_from_inventory(inventory)
	# Mantener selección si sigue disponible
	if prev != "" and prev in build_hotbar:
		selected_build_index = build_hotbar.find(prev)
		selected_build_item = prev
	elif selected_build_index >= 0 and selected_build_index < build_hotbar.size():
		selected_build_item = build_hotbar[selected_build_index]
	elif not build_hotbar.is_empty() and prev != "":
		# Se acabó el item: seleccionar el de al lado o deseleccionar
		selected_build_index = mini(selected_build_index, build_hotbar.size() - 1)
		if selected_build_index >= 0:
			selected_build_item = build_hotbar[selected_build_index]
		else:
			clear_build_selection()
	elif build_hotbar.is_empty():
		clear_build_selection()
	build_hotbar_changed.emit()
	build_selection_changed.emit(selected_build_item)


func select_build_item(item_id: String) -> void:
	if item_id == "" or not has_item(item_id) or not BuildCatalog.is_placeable(item_id):
		clear_build_selection()
		return
	if item_id not in build_hotbar:
		_refresh_build_hotbar()
	selected_build_item = item_id
	selected_build_index = build_hotbar.find(item_id)
	build_selection_changed.emit(selected_build_item)


func select_build_index(idx: int) -> void:
	if idx < 0 or idx >= build_hotbar.size():
		return
	selected_build_index = idx
	selected_build_item = build_hotbar[idx]
	build_selection_changed.emit(selected_build_item)


func cycle_build_selection(direction: int) -> void:
	if build_hotbar.is_empty():
		clear_build_selection()
		return
	if selected_build_index < 0:
		selected_build_index = 0 if direction > 0 else build_hotbar.size() - 1
	else:
		selected_build_index = (selected_build_index + direction) % build_hotbar.size()
		if selected_build_index < 0:
			selected_build_index = build_hotbar.size() - 1
	selected_build_item = build_hotbar[selected_build_index]
	build_selection_changed.emit(selected_build_item)


func clear_build_selection() -> void:
	selected_build_item = ""
	selected_build_index = -1
	build_selection_changed.emit("")


func is_build_mode() -> bool:
	return selected_build_item != "" and has_item(selected_build_item)


# ─── Vida ────────────────────────────────────────────────────────────────────

## Protección de spawn (main actualiza): sin daño de enemigos en el home
var spawn_protection: bool = true


func take_damage(amount: int) -> void:
	if is_player_dead or amount <= 0:
		return
	# En zona segura del spawn no hay daño de combate (sí caídas se aplican desde player)
	if spawn_protection and amount < 40:
		return
	player_hp = maxi(0, player_hp - amount)
	player_hp_changed.emit(player_hp, player_max_hp)
	if player_hp <= 0:
		_on_player_death()


func heal(amount: int) -> void:
	if is_player_dead:
		return
	player_hp = mini(player_max_hp, player_hp + amount)
	player_hp_changed.emit(player_hp, player_max_hp)


func use_life_crystal() -> bool:
	## +20 HP máximo permanente (máx 10 cristales).
	if life_crystals_used >= MAX_LIFE_CRYSTALS:
		toast_message.emit("Ya usaste el máximo de cristales de vida", Color(1.0, 0.6, 0.4))
		return false
	if not has_item("cristal_vida"):
		return false
	remove_from_inventory("cristal_vida", 1)
	life_crystals_used += 1
	player_base_max_hp += 20
	player_max_hp += 20
	player_hp = mini(player_max_hp, player_hp + 20)
	player_hp_changed.emit(player_hp, player_max_hp)
	toast_message.emit("❤  Vida máxima: %d (+20)" % player_max_hp, Color(1.0, 0.4, 0.55))
	return true


# ─── Moralidad Minera ────────────────────────────────────────────────────────

func get_flame_color() -> Color:
	## Azul = respetuoso · Amarillo = neutro · Rojo = codicioso
	if morality >= 65:
		return Color(0.35, 0.75, 1.0)  # azul frío
	if morality <= 35:
		return Color(1.0, 0.25, 0.15)  # rojo intenso
	return Color(1.0, 0.85, 0.35)  # amarillo neutro


func get_morality_label() -> String:
	if morality >= 65:
		return "Respetuoso"
	if morality <= 35:
		return "Codicioso"
	return "Neutral"


func change_morality(delta: int, reason: String = "") -> void:
	var prev: int = morality
	morality = clampi(morality + delta, 0, 100)
	if morality == prev:
		return
	morality_changed.emit(morality, get_flame_color())
	if reason != "":
		var sign_s := "+" if delta > 0 else ""
		var col := Color(0.45, 0.85, 1.0) if delta > 0 else Color(1.0, 0.4, 0.3)
		toast_message.emit("🔥 Moralidad %s%d — %s" % [sign_s, delta, reason], col)


func do_challa() -> bool:
	## Ch'allar: derramar ofrenda al entrar a un bioma (o en general).
	var biome: String = current_biome_name
	if challa_biomes.has(biome):
		toast_message.emit("Ya ch'allaste en: " + biome, Color(0.7, 0.7, 0.6))
		return false
	# Preferir singani / ofrenda / coca
	if has_item("singani"):
		remove_from_inventory("singani", 1)
	elif has_item("ofrenda"):
		remove_from_inventory("ofrenda", 1)
	elif has_item("coca"):
		remove_from_inventory("coca", 1)
	else:
		toast_message.emit("Necesitas singani, ofrenda o coca para ch'allar [V]", Color(1.0, 0.7, 0.4))
		return false
	challa_biomes[biome] = true
	change_morality(10, "Ch'alla en " + biome)
	toast_message.emit("💧 Ch'alla hecha. El Tío toma nota…", Color(0.55, 0.85, 1.0))
	return true


func offer_at_altar(gold_amount: int = 5) -> bool:
	## Dejar oro en altar de El Tío.
	var gold_items := ["oro", "lingote_oro", "platino"]
	var paid := false
	if has_item("ofrenda"):
		remove_from_inventory("ofrenda", 1)
		paid = true
	elif has_item("oro", gold_amount):
		remove_from_inventory("oro", gold_amount)
		paid = true
	elif has_item("oro"):
		remove_from_inventory("oro", 1)
		paid = true
	if not paid:
		toast_message.emit("El altar exige oro u ofrenda…", Color(1.0, 0.55, 0.3))
		return false
	altars_offered += 1
	change_morality(15, "Ofrenda a El Tío")
	heal(25)
	toast_message.emit("🙏 El Tío acepta tu ofrenda. (+HP)", Color(0.4, 0.95, 0.55))
	return true


func on_support_destroyed() -> void:
	supports_destroyed += 1
	change_morality(-10, "Soporte histórico destruido")


func on_altar_destroyed() -> void:
	change_morality(-25, "Altar de El Tío profanado")


func set_story_flag(flag: String) -> void:
	if story_flags.get(flag, false):
		return
	story_flags[flag] = true
	story_flag.emit(flag)


func has_story_flag(flag: String) -> bool:
	return bool(story_flags.get(flag, false))


func get_enemy_spawn_mult() -> float:
	## Moralidad baja → más enemigos espectrales
	if morality <= 35:
		return 1.35
	if morality >= 65:
		return 0.75
	return 1.0


func get_altar_heal_mult() -> float:
	if morality >= 65:
		return 1.5
	if morality <= 35:
		return 0.5
	return 1.0


# ─── Profundidad ─────────────────────────────────────────────────────────────

func set_depth(y_position: float) -> void:
	var new_depth := int(y_position / 32.0)
	if new_depth != current_depth:
		current_depth = new_depth
		depth_changed.emit(current_depth)


func set_biome(biome_name: String) -> void:
	if biome_name != current_biome_name:
		current_biome_name = biome_name
		biome_changed.emit(biome_name)


# ─── Oro / Kills ─────────────────────────────────────────────────────────────

func _on_gold_collected(amount: int) -> void:
	total_gold += amount


func _on_enemy_killed() -> void:
	kill_count += 1


# ─── Muerte / Respawn ────────────────────────────────────────────────────────

func _on_player_death() -> void:
	if is_player_dead:
		return
	is_player_dead = true
	player_died.emit()
	toast_message.emit("Has caído... regresando a la superficie", Color(0.95, 0.35, 0.30))

	# Respawn con delay (el player anima la muerte)
	await get_tree().create_timer(1.2).timeout
	_respawn()


func _respawn() -> void:
	# Pena suave: pierde ~20% del oro del inventario
	if inventory.has("oro") and inventory["oro"] > 0:
		var loss: int = mini(inventory["oro"], maxi(1, inventory["oro"] / 5))
		remove_from_inventory("oro", loss)
	player_hp = player_max_hp
	player_oxygen = player_max_oxygen
	oxygen_active = false
	is_player_dead = false
	player_hp_changed.emit(player_hp, player_max_hp)
	player_oxygen_changed.emit(player_oxygen, player_max_oxygen)
	player_respawned.emit()
	toast_message.emit("De nuevo en pie. Las minas esperan.", Color(0.55, 0.90, 0.65))
