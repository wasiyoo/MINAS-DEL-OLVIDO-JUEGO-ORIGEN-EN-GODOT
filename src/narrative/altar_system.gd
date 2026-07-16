## Altares de El Tío, placas de lore y zonas sagradas (GDD potosino).
class_name AltarSystem
extends Node2D

var world: WorldMap
var player: Node2D = null
var story: StoryManager = null
var entries: Array = []  # {type, pos, node, used, text}


func setup(world_ref: WorldMap) -> void:
	world = world_ref
	name = "AltarSystem"
	z_index = 3
	_place_altars()
	_place_lore_plaques()
	_place_grand_altar()


func set_player(p: Node2D) -> void:
	player = p


func set_story(s: StoryManager) -> void:
	story = s


func _place_altars() -> void:
	## Altares menores en cada capa de profundidad
	var depths: Array = [
		WorldMap.SURFACE_HEIGHT + 12,
		WorldMap.SURFACE_HEIGHT + 50,
		WorldMap.SURFACE_HEIGHT + 100,
		WorldMap.SURFACE_HEIGHT + 160,
		WorldMap.SURFACE_HEIGHT + 220,
		WorldMap.SURFACE_HEIGHT + 280,
	]
	for base_y in depths:
		for _n in range(3):
			var x: int = randi_range(15, WorldMap.WORLD_WIDTH - 15)
			var y: int = int(base_y) + randi_range(-8, 12)
			_try_place_at(x, y, "altar")


func _place_lore_plaques() -> void:
	var texts: Array[String] = [
		"«Aquí yacen los huesos del indio, y aquí se enriqueció el rey.»",
		"«La mit'a no descansa. Tampoco las ánimas.»",
		"«Diego Huallpa abrió la puerta. Nosotros pagamos el peaje.»",
		"«No silbes en la oscuridad. El Tío cree que lo llamas.»",
		"«Con la plata de este cerro se hizo un imperio. Con la sangre, una maldición.»",
		"«Ch'alla antes de picar. El cerro tiene oídos.»",
		"«Los rieles cantan de noche. Son los mit'ayos que aún cargan.»",
	]
	for i in range(texts.size()):
		var x: int = randi_range(20, WorldMap.WORLD_WIDTH - 20)
		var y: int = WorldMap.SURFACE_HEIGHT + 20 + i * 35 + randi_range(0, 15)
		_try_place_at(x, y, "lore", texts[i])


func _place_grand_altar() -> void:
	## Altar final profundo (decisión moral)
	var y: int = WorldMap.SURFACE_HEIGHT + 300
	var x: int = clampi(world.forest_spawn_x if world else 260, 40, WorldMap.WORLD_WIDTH - 40)
	for attempt in range(80):
		var tx: int = x + randi_range(-30, 30)
		var ty: int = y + randi_range(-20, 30)
		if _try_place_at(tx, ty, "grand"):
			return
	# Forzar cerca del fondo
	_force_grand(x, mini(y, WorldMap.WORLD_HEIGHT - 30))


func _try_place_at(x: int, y: int, kind: String, text: String = "") -> bool:
	if x < 3 or x >= WorldMap.WORLD_WIDTH - 3 or y < 3 or y >= WorldMap.WORLD_HEIGHT - 5:
		return false
	if world.world_data[x][y] != WorldMap.BlockType.AIR:
		return false
	if world.world_data[x][y + 1] in WorldMap.NON_SOLID:
		return false
	if world.world_data[x][y + 1] == WorldMap.BlockType.LAVA:
		return false
	var pos := Vector2(x * WorldMap.TILE_SIZE + 16, (y + 1) * WorldMap.TILE_SIZE)
	match kind:
		"altar":
			_spawn_altar(pos, false)
		"grand":
			_spawn_altar(pos, true)
		"lore":
			_spawn_lore(pos, text)
	return true


func _force_grand(x: int, y: int) -> void:
	# Limpiar 3x3 de aire y suelo
	for dx in range(-1, 2):
		for dy in range(-2, 1):
			var tx: int = clampi(x + dx, 1, WorldMap.WORLD_WIDTH - 2)
			var ty: int = clampi(y + dy, 1, WorldMap.WORLD_HEIGHT - 2)
			if dy < 0:
				world.world_data[tx][ty] = WorldMap.BlockType.AIR
			else:
				world.world_data[tx][ty] = WorldMap.BlockType.HARD_STONE
	var pos := Vector2(x * WorldMap.TILE_SIZE + 16, y * WorldMap.TILE_SIZE)
	_spawn_altar(pos, true)


func _spawn_altar(pos: Vector2, is_grand: bool) -> void:
	var node := Node2D.new()
	node.global_position = pos
	node.z_index = 3
	var spr := Sprite2D.new()
	spr.texture = _make_altar_tex(is_grand)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(2.4, 2.4) if is_grand else Vector2(2.0, 2.0)
	spr.position = Vector2(0, -22 if is_grand else -16)
	node.add_child(spr)
	var light_col := Color(0.35, 0.95, 0.4) if not is_grand else Color(0.9, 0.25, 0.2)
	var light := GameFX.make_point_light(light_col, 1.1 if is_grand else 0.7, 0.85 if is_grand else 0.55)
	light.position = Vector2(0, -18)
	node.add_child(light)
	add_child(node)
	entries.append({
		"type": "grand" if is_grand else "altar",
		"pos": pos,
		"node": node,
		"used": false,
	})


func _spawn_lore(pos: Vector2, text: String) -> void:
	var node := Node2D.new()
	node.global_position = pos
	node.z_index = 2
	var spr := Sprite2D.new()
	spr.texture = _make_plaque_tex()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(2.0, 2.0)
	spr.position = Vector2(0, -12)
	node.add_child(spr)
	add_child(node)
	entries.append({
		"type": "lore",
		"pos": pos,
		"node": node,
		"used": false,
		"text": text,
	})


func _process(_delta: float) -> void:
	if not player or not is_instance_valid(player):
		return
	if not Input.is_action_just_pressed("interact"):
		return
	var best: Dictionary = {}
	var best_d: float = 52.0
	for e in entries:
		var d: float = player.global_position.distance_to(e["pos"])
		if d < best_d:
			best_d = d
			best = e
	if best.is_empty():
		return
	_interact(best)


func _interact(e: Dictionary) -> void:
	var t: String = str(e["type"])
	match t:
		"lore":
			if e.get("used", false):
				GameManager.toast_message.emit(str(e.get("text", "…")), Color(0.85, 0.8, 0.65))
				return
			e["used"] = true
			GameManager.change_morality(2, "Leíste la historia del cerro")
			if story:
				story.show_dialogue("GRABADO EN LA ROCA", [str(e.get("text", "…"))], Color(0.8, 0.75, 0.55))
			else:
				GameManager.toast_message.emit(str(e.get("text", "")), Color(0.85, 0.8, 0.65))
		"altar":
			_use_minor_altar(e)
		"grand":
			_use_grand_altar(e)


func _use_minor_altar(e: Dictionary) -> void:
	if e.get("used", false):
		# Se puede ofrendar de nuevo
		pass
	var ok: bool = GameManager.offer_at_altar(3)
	if ok:
		e["used"] = true
		var heal_amt: int = int(25.0 * GameManager.get_altar_heal_mult())
		if heal_amt > 25:
			GameManager.heal(heal_amt - 25)  # ya curó 25 en offer
		var node: Node2D = e.get("node")
		if node and is_instance_valid(node):
			GameFX.spawn_dust_burst(self, e["pos"] + Vector2(0, -16), Color(0.4, 0.95, 0.45), 10)
	elif GameManager.morality <= 35:
		# Altares dañan si eres codicioso y no ofrendas
		GameManager.take_damage(8)
		GameManager.toast_message.emit("El altar te rechaza…", Color(1.0, 0.3, 0.25))


func _use_grand_altar(e: Dictionary) -> void:
	if e.get("used", false):
		GameManager.toast_message.emit("El Gran Altar ya ha hablado.", Color(0.8, 0.6, 0.4))
		return
	# Requiere haber bajado profundo y preferible matar guardián
	if not GameManager.has_story_flag("guardian_defeated") and GameManager.current_depth < WorldMap.SURFACE_HEIGHT + 250:
		GameManager.toast_message.emit(
			"El Gran Altar exige que derrotes al Guardián… o desciendas más profundo.",
			Color(1.0, 0.55, 0.35)
		)
		return
	e["used"] = true
	# Ofrenda final: gasta oro del inventario
	var offered := false
	if GameManager.has_item("oro"):
		var n: int = int(GameManager.inventory.get("oro", 0))
		GameManager.remove_from_inventory("oro", n)
		offered = n > 0
		if n > 0:
			GameManager.change_morality(20, "Ofrenda final de oro")
	if GameManager.has_item("ofrenda"):
		var on: int = int(GameManager.inventory.get("ofrenda", 0))
		GameManager.remove_from_inventory("ofrenda", on)
		if on > 0:
			GameManager.change_morality(10, "Ofrendas finales")
			offered = true
	if not offered and GameManager.morality < 55:
		GameManager.change_morality(-15, "Intentaste saquear el altar")
	if story:
		story.trigger_ending()
	else:
		GameManager.toast_message.emit("El Tío ha juzgado tu camino…", Color(0.95, 0.5, 0.3))


func _make_altar_tex(is_grand: bool) -> ImageTexture:
	var w: int = 22 if is_grand else 16
	var h: int = 24 if is_grand else 18
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var stone := Color(0.35, 0.32, 0.30) if not is_grand else Color(0.28, 0.18, 0.16)
	# Base
	for x in range(2, w - 2):
		for y in range(h / 2, h):
			img.set_pixel(x, y, stone)
	# Figura sentada (simplificada)
	var cx: int = w / 2
	for x in range(cx - 3, cx + 4):
		for y in range(4, h / 2 + 2):
			img.set_pixel(x, y, Color(0.25, 0.22, 0.2))
	# Cuernos
	img.set_pixel(cx - 4, 3, Color(0.4, 0.15, 0.1))
	img.set_pixel(cx + 4, 3, Color(0.4, 0.15, 0.1))
	img.set_pixel(cx - 5, 2, Color(0.45, 0.12, 0.08))
	img.set_pixel(cx + 5, 2, Color(0.45, 0.12, 0.08))
	# Ojos
	var eye := Color(0.3, 1.0, 0.35) if not is_grand else Color(1.0, 0.25, 0.15)
	img.set_pixel(cx - 2, 7, eye)
	img.set_pixel(cx + 2, 7, eye)
	# Cigarrillo
	img.set_pixel(cx + 3, 9, Color(0.9, 0.7, 0.3))
	return ImageTexture.create_from_image(img)


func _make_plaque_tex() -> ImageTexture:
	var img := Image.create(14, 12, false, Image.FORMAT_RGBA8)
	var rock := Color(0.45, 0.42, 0.38)
	for x in range(14):
		for y in range(12):
			img.set_pixel(x, y, rock.lightened(randf_range(-0.05, 0.05)))
	# Líneas de texto
	for x in range(3, 11):
		img.set_pixel(x, 4, Color(0.2, 0.18, 0.15))
		img.set_pixel(x, 6, Color(0.2, 0.18, 0.15))
		img.set_pixel(x, 8, Color(0.22, 0.2, 0.16))
	return ImageTexture.create_from_image(img)
