## Guardado / carga de partidas — slot único principal + metadatos.
extends Node

const SAVE_DIR := "user://saves"
const SAVE_PATH := "user://saves/partida.save"
const SAVE_VERSION := 1

## Flags de arranque (el menú / loading las rellenan)
var load_requested: bool = false
var is_new_game: bool = true
var skip_intro: bool = false
var pending_save_data: Dictionary = {}  # datos a aplicar tras generar

signal save_completed(ok: bool, message: String)
signal load_completed(ok: bool, message: String)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func get_save_info() -> Dictionary:
	## Metadatos ligeros para el menú (sin cargar el mundo entero).
	if not has_save():
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return {}
	var text: String = f.get_as_text()
	f.close()
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = data
	return {
		"player_name": str(d.get("player_name", "Tito")),
		"timestamp": str(d.get("timestamp", "")),
		"depth": int(d.get("depth_meters", 0)),
		"gold": int(d.get("total_gold", 0)),
		"morality": int(d.get("morality", 50)),
		"biome": str(d.get("biome", "")),
		"play_time_sec": float(d.get("play_time_sec", 0.0)),
	}


func request_new_game() -> void:
	load_requested = false
	is_new_game = true
	skip_intro = false
	pending_save_data.clear()


func request_load_game() -> bool:
	if not has_save():
		return false
	var data: Dictionary = _read_save_file()
	if data.is_empty():
		return false
	load_requested = true
	is_new_game = false
	skip_intro = true
	pending_save_data = data
	return true


func _read_save_file() -> Dictionary:
	if not has_save():
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return {}
	var text: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed as Dictionary


func save_game(main: Node, silent: bool = false) -> bool:
	## Serializa el estado actual del juego desde la escena main.
	if main == null or not is_instance_valid(main):
		save_completed.emit(false, "No hay partida activa")
		return false
	var world = main.get("world")
	var player = main.get("player")
	var furniture = main.get("furniture")
	if world == null or player == null:
		save_completed.emit(false, "Mundo no listo")
		return false

	var data: Dictionary = {
		"version": SAVE_VERSION,
		"timestamp": Time.get_datetime_string_from_system(),
		"player_name": GameManager.player_name,
		"total_gold": GameManager.total_gold,
		"morality": GameManager.morality,
		"biome": GameManager.current_biome_name,
		"depth_meters": maxi(0, GameManager.current_depth - WorldMap.SURFACE_HEIGHT),
		"play_time_sec": float(main.get("play_time_sec") if main.get("play_time_sec") != null else 0.0),
		"day_time": float(main.get("day_time") if main.get("day_time") != null else 0.32),
		"world_seed": int(world.get("world_seed") if world.get("world_seed") != null else 0),
		"player": _serialize_player(player),
		"game": _serialize_game_manager(),
		"world": _serialize_world(world),
		"furniture": _serialize_furniture(furniture),
		"story_intro_done": true,
	}

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not f:
		save_completed.emit(false, "No se pudo escribir el archivo")
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	save_completed.emit(true, "Partida guardada")
	if not silent:
		GameManager.toast_message.emit("Partida guardada", Color(0.55, 0.95, 0.65))
	return true


func _serialize_player(player: Node) -> Dictionary:
	var pos: Vector2 = player.global_position if player is Node2D else Vector2.ZERO
	var spawn: Vector2 = player.get("spawn_position") if player.get("spawn_position") != null else pos
	return {
		"x": pos.x,
		"y": pos.y,
		"spawn_x": spawn.x if spawn is Vector2 else pos.x,
		"spawn_y": spawn.y if spawn is Vector2 else pos.y,
	}


func _serialize_game_manager() -> Dictionary:
	return {
		"player_hp": GameManager.player_hp,
		"player_max_hp": GameManager.player_max_hp,
		"player_base_max_hp": GameManager.player_base_max_hp,
		"life_crystals_used": GameManager.life_crystals_used,
		"player_oxygen": GameManager.player_oxygen,
		"player_max_oxygen": GameManager.player_max_oxygen,
		"total_gold": GameManager.total_gold,
		"kill_count": GameManager.kill_count,
		"blocks_mined": GameManager.blocks_mined,
		"morality": GameManager.morality,
		"challa_biomes": GameManager.challa_biomes.duplicate(),
		"altars_offered": GameManager.altars_offered,
		"supports_destroyed": GameManager.supports_destroyed,
		"ending_reached": GameManager.ending_reached,
		"player_name": GameManager.player_name,
		"story_flags": GameManager.story_flags.duplicate(),
		"inventory": GameManager.inventory.duplicate(),
		"current_tool": int(GameManager.current_tool),
		"selected_build_item": GameManager.selected_build_item,
	}


func _serialize_world(world: Node) -> Dictionary:
	## RLE del mapa de tiles (compacto).
	var tiles: Array = world.get("world_data")
	if tiles == null or tiles.is_empty():
		return {}
	var flat: Array = []
	var w: int = WorldMap.WORLD_WIDTH
	var h: int = WorldMap.WORLD_HEIGHT
	for x in range(mini(w, tiles.size())):
		var col = tiles[x]
		if col == null:
			continue
		for y in range(mini(h, col.size() if col is Array else 0)):
			flat.append(int(col[y]))
	var rle: Array = _rle_encode(flat)
	return {
		"width": w,
		"height": h,
		"rle": rle,
		"forest_spawn_x": int(world.get("forest_spawn_x") if world.get("forest_spawn_x") != null else 260),
		"world_seed": int(world.get("world_seed") if world.get("world_seed") != null else 0),
		"ore_t1": int(world.get("world_ore_t1") if world.get("world_ore_t1") != null else 0),
		"ore_t2": int(world.get("world_ore_t2") if world.get("world_ore_t2") != null else 0),
		"ore_t3": int(world.get("world_ore_t3") if world.get("world_ore_t3") != null else 0),
		"ore_t4": int(world.get("world_ore_t4") if world.get("world_ore_t4") != null else 0),
		"ore_evil": int(world.get("world_ore_evil") if world.get("world_ore_evil") != null else 0),
	}


func _serialize_furniture(furniture: Node) -> Dictionary:
	if furniture == null:
		return {"walls": [], "items": []}
	var walls: Array = []
	var wall_cells = furniture.get("wall_cells")
	if wall_cells is Dictionary:
		for k in wall_cells.keys():
			var t: Vector2i = k
			walls.append({"x": t.x, "y": t.y, "id": str(wall_cells[k])})
	var items: Array = []
	var furniture_at = furniture.get("furniture_at")
	if furniture_at is Dictionary:
		for k in furniture_at.keys():
			var origin: Vector2i = k
			var data: Dictionary = furniture_at[k]
			items.append({
				"x": origin.x,
				"y": origin.y,
				"item_id": str(data.get("item_id", "")),
			})
	return {"walls": walls, "items": items}


func _rle_encode(flat: Array) -> Array:
	var out: Array = []
	if flat.is_empty():
		return out
	var prev: int = int(flat[0])
	var count: int = 1
	for i in range(1, flat.size()):
		var v: int = int(flat[i])
		if v == prev and count < 65535:
			count += 1
		else:
			out.append(prev)
			out.append(count)
			prev = v
			count = 1
	out.append(prev)
	out.append(count)
	return out


func rle_decode(rle: Array, width: int, height: int) -> Array:
	var flat: Array = []
	var i: int = 0
	while i + 1 < rle.size():
		var val: int = int(rle[i])
		var cnt: int = int(rle[i + 1])
		for _c in range(cnt):
			flat.append(val)
		i += 2
	var data: Array = []
	data.resize(width)
	var idx: int = 0
	for x in range(width):
		var col: Array = []
		col.resize(height)
		for y in range(height):
			if idx < flat.size():
				col[y] = int(flat[idx])
			else:
				col[y] = WorldMap.BlockType.AIR
			idx += 1
		data[x] = col
	return data


func apply_game_manager_state(data: Dictionary) -> void:
	var g: Dictionary = data.get("game", {})
	if g.is_empty():
		return
	GameManager.player_hp = int(g.get("player_hp", 100))
	GameManager.player_max_hp = int(g.get("player_max_hp", 100))
	GameManager.player_base_max_hp = int(g.get("player_base_max_hp", 100))
	GameManager.life_crystals_used = int(g.get("life_crystals_used", 0))
	GameManager.player_oxygen = float(g.get("player_oxygen", 100.0))
	GameManager.player_max_oxygen = float(g.get("player_max_oxygen", 100.0))
	GameManager.total_gold = int(g.get("total_gold", 0))
	GameManager.kill_count = int(g.get("kill_count", 0))
	GameManager.blocks_mined = int(g.get("blocks_mined", 0))
	GameManager.morality = int(g.get("morality", 50))
	GameManager.challa_biomes = g.get("challa_biomes", {}).duplicate() if g.get("challa_biomes") is Dictionary else {}
	GameManager.altars_offered = int(g.get("altars_offered", 0))
	GameManager.supports_destroyed = int(g.get("supports_destroyed", 0))
	GameManager.ending_reached = str(g.get("ending_reached", ""))
	GameManager.player_name = str(g.get("player_name", "Tito Quispe Condori"))
	GameManager.story_flags = g.get("story_flags", {}).duplicate() if g.get("story_flags") is Dictionary else {}
	GameManager.inventory = g.get("inventory", {}).duplicate() if g.get("inventory") is Dictionary else {}
	GameManager.current_tool = g.get("current_tool", 0) as GameManager.Tool
	GameManager.selected_build_item = str(g.get("selected_build_item", ""))
	GameManager.is_player_dead = false
	GameManager.inventory_changed.emit()
	GameManager.player_hp_changed.emit(GameManager.player_hp, GameManager.player_max_hp)
	GameManager.morality_changed.emit(GameManager.morality, GameManager.get_flame_color())


func clear_boot_flags() -> void:
	load_requested = false
	is_new_game = true
	pending_save_data.clear()
