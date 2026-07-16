## Botín del mundo — cofres, jarrones y cristales de vida (progresión).
class_name WorldLoot
extends Node2D

var world: WorldMap
var player: Node2D = null
var interact_range: float = 48.0
var entries: Array = []  # {type, pos, node, looted, loot}


func setup(world_ref: WorldMap) -> void:
	world = world_ref
	name = "WorldLoot"
	z_index = 3
	_place_all()


func set_player(p: Node2D) -> void:
	player = p


func _place_all() -> void:
	_place_life_crystals(18)
	_place_chests(32)
	_place_pots(60)
	_place_starter_loot()  # cerca del spawn, fácil de encontrar


func _place_starter_loot() -> void:
	## Botín tutorial cerca del bosque de spawn (fase 5 jugable al instante).
	if not world:
		return
	var sx: int = clampi(world.forest_spawn_x, 12, WorldMap.WORLD_WIDTH - 12)
	var sy: int = world.get_surface_y(sx)
	# Buscar huecos de aire bajo la superficie cerca del spawn
	var found_crystal := false
	var found_chest := false
	var found_pot := false
	for dx in range(-30, 31, 2):
		var x: int = clampi(sx + dx, 5, WorldMap.WORLD_WIDTH - 5)
		for dy in range(4, 28):
			var y: int = sy + dy
			if y >= WorldMap.WORLD_HEIGHT - 5:
				continue
			if world.world_data[x][y] != WorldMap.BlockType.AIR:
				continue
			if world.world_data[x][y + 1] in WorldMap.NON_SOLID:
				continue
			if world.world_data[x][y + 1] == WorldMap.BlockType.LAVA:
				continue
			var pos := Vector2(x * WorldMap.TILE_SIZE + 16, (y + 1) * WorldMap.TILE_SIZE)
			if not found_crystal and dy >= 8:
				_spawn_life_crystal(pos)
				found_crystal = true
				continue
			if not found_chest and dy >= 6:
				_spawn_chest(pos, world.get_biome(y), world.get_surface_biome(x))
				found_chest = true
				continue
			if not found_pot:
				_spawn_pot(pos)
				found_pot = true
			if found_crystal and found_chest and found_pot:
				return


func _place_life_crystals(count: int) -> void:
	var placed: int = 0
	var attempts: int = 0
	while placed < count and attempts < count * 80:
		attempts += 1
		var x: int = randi_range(10, WorldMap.WORLD_WIDTH - 10)
		var y: int = randi_range(WorldMap.SURFACE_HEIGHT + 25, WorldMap.SURFACE_HEIGHT + 220)
		if world.world_data[x][y] != WorldMap.BlockType.AIR:
			continue
		if y + 1 >= WorldMap.WORLD_HEIGHT or world.world_data[x][y + 1] in WorldMap.NON_SOLID:
			continue
		if world.world_data[x][y + 1] == WorldMap.BlockType.LAVA:
			continue
		var pos := Vector2(x * WorldMap.TILE_SIZE + 16, (y + 1) * WorldMap.TILE_SIZE)
		_spawn_life_crystal(pos)
		placed += 1


func _place_chests(count: int) -> void:
	var placed: int = 0
	var attempts: int = 0
	while placed < count and attempts < count * 60:
		attempts += 1
		var x: int = randi_range(8, WorldMap.WORLD_WIDTH - 8)
		var y: int = randi_range(WorldMap.SURFACE_HEIGHT + 8, WorldMap.WORLD_HEIGHT - 20)
		if world.world_data[x][y] != WorldMap.BlockType.AIR:
			continue
		if world.world_data[x][y + 1] in WorldMap.NON_SOLID:
			continue
		if world.world_data[x][y + 1] == WorldMap.BlockType.LAVA:
			continue
		var depth := world.get_biome(y)
		var pos := Vector2(x * WorldMap.TILE_SIZE + 16, (y + 1) * WorldMap.TILE_SIZE)
		_spawn_chest(pos, depth, world.get_surface_biome(x))
		placed += 1


func _place_pots(count: int) -> void:
	var placed: int = 0
	var attempts: int = 0
	while placed < count and attempts < count * 50:
		attempts += 1
		var x: int = randi_range(6, WorldMap.WORLD_WIDTH - 6)
		var y: int = randi_range(WorldMap.SURFACE_HEIGHT + 5, WorldMap.WORLD_HEIGHT - 15)
		if world.world_data[x][y] != WorldMap.BlockType.AIR:
			continue
		if world.world_data[x][y + 1] in WorldMap.NON_SOLID:
			continue
		var pos := Vector2(x * WorldMap.TILE_SIZE + 16, (y + 1) * WorldMap.TILE_SIZE)
		_spawn_pot(pos)
		placed += 1


func _spawn_life_crystal(pos: Vector2) -> void:
	var node := Node2D.new()
	node.global_position = pos
	node.z_index = 3
	var spr := Sprite2D.new()
	spr.texture = _make_crystal_tex()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(2.2, 2.2)
	spr.position = Vector2(0, -18)
	node.add_child(spr)
	var light := GameFX.make_point_light(Color(1.0, 0.25, 0.4), 0.85, 0.9)
	light.position = Vector2(0, -16)
	node.add_child(light)
	var glow := GameFX.make_additive_glow(Color(1.0, 0.2, 0.35), 100.0, 0.25)
	glow.position = Vector2(0, -14)
	node.add_child(glow)
	add_child(node)
	entries.append({"type": "crystal", "pos": pos, "node": node, "looted": false})


func _spawn_chest(pos: Vector2, depth: int, sb: int) -> void:
	var node := Node2D.new()
	node.global_position = pos
	node.z_index = 3
	var spr := Sprite2D.new()
	var col := Color(0.72, 0.52, 0.18)
	if depth == WorldMap.Biome.LAVA_DEPTHS:
		col = Color(0.85, 0.35, 0.12)
	elif sb == WorldMap.SurfaceBiome.CORRUPTION:
		col = Color(0.55, 0.25, 0.75)
	elif sb == WorldMap.SurfaceBiome.SNOW:
		col = Color(0.55, 0.70, 0.85)
	spr.texture = _make_chest_tex(col)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(2.0, 2.0)
	spr.position = Vector2(0, -14)
	node.add_child(spr)
	add_child(node)
	entries.append({
		"type": "chest",
		"pos": pos,
		"node": node,
		"looted": false,
		"depth": depth,
		"biome": sb,
	})


func _spawn_pot(pos: Vector2) -> void:
	var node := Node2D.new()
	node.global_position = pos
	node.z_index = 3
	var spr := Sprite2D.new()
	spr.texture = _make_pot_tex()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(2.0, 2.0)
	spr.position = Vector2(0, -10)
	node.add_child(spr)
	add_child(node)
	entries.append({"type": "pot", "pos": pos, "node": node, "looted": false})


func _process(_delta: float) -> void:
	if not player or not is_instance_valid(player):
		return
	if not Input.is_action_just_pressed("interact") and not Input.is_action_just_pressed("mine"):
		# interact se añade en game_manager; mine como fallback al click cerca
		pass
	# Interacción: tecla F o E no inventario — usamos F (interact)
	if Input.is_action_just_pressed("interact"):
		_try_interact()


func _try_interact() -> bool:
	if not player:
		return false
	var best_i: int = -1
	var best_d: float = interact_range
	for i in range(entries.size()):
		var e: Dictionary = entries[i]
		if e.get("looted", false):
			continue
		var d: float = player.global_position.distance_to(e["pos"])
		if d < best_d:
			best_d = d
			best_i = i
	if best_i < 0:
		return false
	_loot_entry(entries[best_i])
	return true


func try_break_at(world_pos: Vector2) -> bool:
	## Llamado al minar cerca (rompe jarrones / abre cofres).
	for e in entries:
		if e.get("looted", false):
			continue
		if world_pos.distance_to(e["pos"]) < 36.0:
			_loot_entry(e)
			return true
	return false


func _loot_entry(e: Dictionary) -> void:
	if e.get("looted", false):
		return
	e["looted"] = true
	var pos: Vector2 = e["pos"]
	var t: String = str(e["type"])
	match t:
		"crystal":
			GameManager.add_to_inventory("cristal_vida", 1)
			GameFX.spawn_item_drop_popup(self, pos + Vector2(0, -20), "cristal_vida", 1)
			GameManager.toast_message.emit("❤  ¡Cristal de Vida! Úsalo con [G]", Color(1.0, 0.4, 0.55))
			GameFX.spawn_death_burst(self, pos + Vector2(0, -12), Color(1.0, 0.25, 0.4))
		"pot":
			_loot_pot(pos)
			GameFX.spawn_dust_burst(self, pos, Color(0.75, 0.55, 0.30), 10)
		"chest":
			_loot_chest(pos, int(e.get("depth", 0)), int(e.get("biome", 0)))
			GameFX.spawn_dust_burst(self, pos, Color(0.85, 0.70, 0.25), 12)
			GameManager.toast_message.emit("📦  ¡Cofre abierto!", Color(0.95, 0.85, 0.4))
	var node: Node2D = e.get("node")
	if node and is_instance_valid(node):
		var tw := create_tween()
		tw.tween_property(node, "modulate:a", 0.0, 0.25)
		tw.tween_callback(node.queue_free)


func _loot_pot(pos: Vector2) -> void:
	var roll := randf()
	if roll < 0.35:
		var n: int = randi_range(1, 4)
		GameManager.add_to_inventory("antorcha", n)
		GameFX.spawn_item_drop_popup(self, pos, "antorcha", n)
	elif roll < 0.55:
		var n2: int = randi_range(2, 6)
		GameManager.add_to_inventory("gel", n2)
		GameFX.spawn_item_drop_popup(self, pos, "gel", n2)
	elif roll < 0.75:
		GameManager.add_to_inventory("carbon", randi_range(1, 3))
		GameFX.spawn_item_drop_popup(self, pos, "carbon", 2)
	elif roll < 0.88:
		GameManager.add_to_inventory("pocion_vida", 1)
		GameFX.spawn_item_drop_popup(self, pos, "pocion_vida", 1)
	else:
		GameFX.spawn_coin_burst(self, pos, randi_range(3, 12), 1 if randf() > 0.8 else 0)
	GameManager.total_gold += randi_range(0, 2)


func _loot_chest(pos: Vector2, depth: int, sb: int) -> void:
	# Loot base
	var loot: Array = [
		["antorcha", randi_range(3, 8)],
		["tabla", randi_range(4, 12)],
	]
	if depth >= WorldMap.Biome.STONE_CAVES:
		loot.append(["hierro", randi_range(2, 6)])
		loot.append(["lingote_hierro", randi_range(0, 2)])
	if depth >= WorldMap.Biome.ANCIENT_MINES:
		loot.append(["oro", randi_range(1, 4)])
		if randf() > 0.5:
			loot.append(["plata", randi_range(1, 3)])
	if depth == WorldMap.Biome.LAVA_DEPTHS:
		loot.append(["obsidiana", randi_range(1, 3)])
		if randf() > 0.6:
			loot.append(["piedra_infernal", randi_range(1, 2)])
	if sb == WorldMap.SurfaceBiome.CORRUPTION and randf() > 0.55:
		loot.append(["demonita", randi_range(1, 3)])
	if sb == WorldMap.SurfaceBiome.SNOW and randf() > 0.6:
		loot.append(["zafiro", 1])
	if randf() > 0.7:
		loot.append(["pocion_vida", randi_range(1, 2)])
	if randf() > 0.85:
		loot.append(["espejo_magico", 1])
	if randf() > 0.88:
		loot.append(["gancho", 1])
	if randf() > 0.92:
		loot.append(["cristal_vida", 1])

	var delay: float = 0.0
	for d in loot:
		if int(d[1]) <= 0:
			continue
		GameManager.add_to_inventory(d[0], d[1])
		var p := pos + Vector2(randf_range(-16, 16), -12 - delay * 20.0)
		GameFX.spawn_item_drop_popup(self, p, d[0], d[1])
		delay += 1.0
	GameFX.spawn_coin_burst(self, pos + Vector2(0, -8), randi_range(5, 18), randi_range(0, 2))


func _make_crystal_tex() -> ImageTexture:
	var img := Image.create(14, 20, false, Image.FORMAT_RGBA8)
	var red := Color(1.0, 0.2, 0.4)
	var light := Color(1.0, 0.55, 0.7)
	for x in range(14):
		for y in range(20):
			var d: float = absf(x - 7.0) / 5.0 + absf(y - 10.0) / 12.0
			if d < 1.0:
				img.set_pixel(x, y, light if d < 0.35 else red)
	return ImageTexture.create_from_image(img)


func _make_chest_tex(col: Color) -> ImageTexture:
	var img := Image.create(16, 14, false, Image.FORMAT_RGBA8)
	for x in range(2, 14):
		for y in range(3, 13):
			img.set_pixel(x, y, col)
	for x in range(2, 14):
		img.set_pixel(x, 7, col.darkened(0.3))
	img.set_pixel(8, 8, Color(0.95, 0.8, 0.2))
	img.set_pixel(8, 9, Color(0.85, 0.7, 0.15))
	return ImageTexture.create_from_image(img)


func _make_pot_tex() -> ImageTexture:
	var img := Image.create(10, 12, false, Image.FORMAT_RGBA8)
	var clay := Color(0.72, 0.48, 0.28)
	for x in range(2, 8):
		for y in range(3, 11):
			img.set_pixel(x, y, clay)
	for x in range(3, 7):
		img.set_pixel(x, 2, clay.lightened(0.1))
	img.set_pixel(3, 5, clay.darkened(0.2))
	img.set_pixel(6, 6, clay.darkened(0.15))
	return ImageTexture.create_from_image(img)
