## Paredes de fondo + muebles + estaciones de crafteo colocables (estilo Terraria).
## Arte procedural propio.
class_name FurnitureSystem
extends Node2D

const STATION_RANGE: float = 160.0

# item_id → config
const FURNITURE: Dictionary = {
	# Paredes de fondo (no colisionan)
	"pared_madera":        { "kind": "wall", "wall": "wood",   "color": Color(0.55, 0.38, 0.20) },
	"pared_piedra_fondo":  { "kind": "wall", "wall": "stone",  "color": Color(0.42, 0.42, 0.48) },
	"pared_ladrillo_fondo":{ "kind": "wall", "wall": "brick",  "color": Color(0.62, 0.32, 0.22) },
	"pared_tierra_fondo":  { "kind": "wall", "wall": "dirt",   "color": Color(0.48, 0.32, 0.18) },
	# Estaciones
	"mesa_trabajo":   { "kind": "station", "station": "mesa_trabajo", "w": 2, "h": 1, "color": Color(0.60, 0.42, 0.22) },
	"horno":          { "kind": "station", "station": "horno",        "w": 2, "h": 2, "color": Color(0.45, 0.40, 0.40) },
	"yunque":         { "kind": "station", "station": "yunque",       "w": 2, "h": 1, "color": Color(0.55, 0.55, 0.60) },
	"banco_alquimia": { "kind": "station", "station": "banco_alquimia","w": 2, "h": 2, "color": Color(0.35, 0.55, 0.40) },
	"forja_infierno": { "kind": "station", "station": "forja_infierno","w": 2, "h": 2, "color": Color(0.85, 0.35, 0.12) },
	# Muebles
	"cama":           { "kind": "bed",      "w": 2, "h": 1, "color": Color(0.70, 0.25, 0.28) },
	"silla":          { "kind": "seat",     "w": 1, "h": 1, "color": Color(0.58, 0.40, 0.22) },
	"mesa":           { "kind": "table",    "w": 2, "h": 1, "color": Color(0.62, 0.44, 0.24) },
	"cofre":          { "kind": "chest",    "w": 1, "h": 1, "color": Color(0.72, 0.52, 0.18) },
	"antorcha_pared": { "kind": "light",    "w": 1, "h": 1, "color": Color(1.0, 0.65, 0.25) },
	"farol":          { "kind": "light",    "w": 1, "h": 1, "color": Color(1.0, 0.75, 0.35) },
}

var world: WorldMap
var wall_root: Node2D
var furniture_root: Node2D
var wall_cells: Dictionary = {}       # Vector2i -> wall_id string
var wall_sprites: Dictionary = {}     # Vector2i -> Sprite2D
var furniture_at: Dictionary = {}     # Vector2i origin -> {item_id, node, tiles: Array}
var bed_spawn: Vector2 = Vector2.ZERO
var wall_tex_cache: Dictionary = {}   # wall_id -> Texture2D


func setup(world_ref: WorldMap) -> void:
	world = world_ref
	name = "FurnitureSystem"
	z_index = -1  # detrás del jugador, delante del backdrop de cueva

	wall_root = Node2D.new()
	wall_root.name = "Walls"
	wall_root.z_index = -3
	add_child(wall_root)

	furniture_root = Node2D.new()
	furniture_root.name = "Furniture"
	furniture_root.z_index = 2
	add_child(furniture_root)


static func is_furniture_item(item_id: String) -> bool:
	return FURNITURE.has(item_id)


static func is_wall_item(item_id: String) -> bool:
	return FURNITURE.has(item_id) and str(FURNITURE[item_id].get("kind", "")) == "wall"


static func get_config(item_id: String) -> Dictionary:
	return FURNITURE.get(item_id, {})


func can_place(item_id: String, origin: Vector2i) -> bool:
	if not world or not FURNITURE.has(item_id):
		return false
	var cfg: Dictionary = FURNITURE[item_id]
	var kind: String = str(cfg.get("kind", ""))
	if kind == "wall":
		return _can_place_wall(origin)
	return _can_place_furniture(item_id, origin, cfg)


func place(item_id: String, origin: Vector2i) -> bool:
	if not can_place(item_id, origin):
		return false
	var cfg: Dictionary = FURNITURE[item_id]
	if str(cfg.get("kind", "")) == "wall":
		return _place_wall(origin, str(cfg["wall"]), cfg.get("color", Color.GRAY))
	return _place_furniture(item_id, origin, cfg)


func try_remove_at(tile: Vector2i) -> String:
	## Quita mueble o pared en el tile. Devuelve item_id o "".
	# Primero muebles (cubren varios tiles)
	for origin in furniture_at.keys():
		var data: Dictionary = furniture_at[origin]
		var tiles: Array = data.get("tiles", [])
		if tile in tiles or tile == origin:
			var id: String = str(data["item_id"])
			_remove_furniture(origin)
			return id
	if wall_cells.has(tile):
		var wid: String = str(wall_cells[tile])
		_remove_wall(tile)
		return _wall_item_from_id(wid)
	return ""


func get_stations_near(world_pos: Vector2, radius: float = STATION_RANGE) -> Array:
	var result: Array = [""]  # siempre a mano
	for origin in furniture_at.keys():
		var data: Dictionary = furniture_at[origin]
		var cfg: Dictionary = FURNITURE.get(data["item_id"], {})
		if not cfg.has("station"):
			continue
		var node: Node2D = data.get("node")
		if node and is_instance_valid(node):
			if node.global_position.distance_to(world_pos) <= radius:
				var sid: String = str(cfg["station"])
				if sid not in result:
					result.append(sid)
	return result


func get_bed_spawn() -> Vector2:
	return bed_spawn


# ── Walls ────────────────────────────────────────────────────────────────────

func _can_place_wall(tile: Vector2i) -> bool:
	if wall_cells.has(tile):
		return false
	# Se puede poner detrás de aire o de bloques (fondo siempre)
	if tile.x < 1 or tile.x >= WorldMap.WORLD_WIDTH - 1:
		return false
	if tile.y < 0 or tile.y >= WorldMap.WORLD_HEIGHT - 2:
		return false
	return true


func _place_wall(tile: Vector2i, wall_id: String, color: Color) -> bool:
	wall_cells[tile] = wall_id
	var spr := Sprite2D.new()
	spr.texture = _get_wall_texture(wall_id, color)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.centered = false
	spr.position = Vector2(tile) * WorldMap.TILE_SIZE
	spr.modulate = Color(0.75, 0.75, 0.78, 1.0)  # un poco más oscuro (fondo)
	wall_root.add_child(spr)
	wall_sprites[tile] = spr
	return true


func _remove_wall(tile: Vector2i) -> void:
	wall_cells.erase(tile)
	if wall_sprites.has(tile):
		var spr: Sprite2D = wall_sprites[tile]
		if is_instance_valid(spr):
			spr.queue_free()
		wall_sprites.erase(tile)


func _get_wall_texture(wall_id: String, color: Color) -> Texture2D:
	var key := wall_id + str(color)
	if wall_tex_cache.has(key):
		return wall_tex_cache[key]
	var s: int = WorldMap.TILE_SIZE
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	match wall_id:
		"wood":
			for y in range(s):
				for x in range(s):
					var c := color
					if y % 8 == 0:
						c = c.darkened(0.25)
					elif x % 4 == 0:
						c = c.darkened(0.08)
					else:
						c = c.lightened(randf_range(-0.04, 0.04))
					img.set_pixel(x, y, c)
		"brick":
			for y in range(s):
				for x in range(s):
					var row: int = y / 8
					var ox: int = (row % 2) * 8
					var lx: int = (x + ox) % 16
					var ly: int = y % 8
					var c := color
					if lx == 0 or ly == 0:
						c = c.darkened(0.3)
					elif lx == 15 or ly == 7:
						c = c.lightened(0.08)
					img.set_pixel(x, y, c)
		"stone":
			for y in range(s):
				for x in range(s):
					var n: float = randf_range(-0.06, 0.06)
					var c := Color(clampf(color.r + n, 0, 1), clampf(color.g + n, 0, 1), clampf(color.b + n, 0, 1))
					if x == 0 or y == 0 or x == s - 1 or y == s - 1:
						c = c.darkened(0.15)
					img.set_pixel(x, y, c)
		_:  # dirt
			for y in range(s):
				for x in range(s):
					var n: float = randf_range(-0.05, 0.05)
					img.set_pixel(x, y, Color(clampf(color.r + n, 0, 1), clampf(color.g + n, 0, 1), clampf(color.b + n, 0, 1)))
	var tex := ImageTexture.create_from_image(img)
	wall_tex_cache[key] = tex
	return tex


func _wall_item_from_id(wall_id: String) -> String:
	match wall_id:
		"wood": return "pared_madera"
		"stone": return "pared_piedra_fondo"
		"brick": return "pared_ladrillo_fondo"
		"dirt": return "pared_tierra_fondo"
	return "pared_madera"


# ── Furniture ────────────────────────────────────────────────────────────────

func _can_place_furniture(item_id: String, origin: Vector2i, cfg: Dictionary) -> bool:
	var w: int = int(cfg.get("w", 1))
	var h: int = int(cfg.get("h", 1))
	var kind: String = str(cfg.get("kind", ""))
	for dx in range(w):
		for dy in range(h):
			var t := origin + Vector2i(dx, -dy)  # crece hacia arriba
			if t.x < 1 or t.x >= WorldMap.WORLD_WIDTH - 1 or t.y < 0 or t.y >= WorldMap.WORLD_HEIGHT - 2:
				return false
			# Necesita aire
			if world.get_block_at(t) not in [WorldMap.BlockType.AIR, WorldMap.BlockType.PLATFORM]:
				# antorcha de pared puede ir en aire junto a sólido
				if kind != "light":
					return false
			# No solapar otro mueble
			for origin2 in furniture_at.keys():
				var tiles: Array = furniture_at[origin2].get("tiles", [])
				if t in tiles:
					return false
	# Soporte: suelo bajo el origen (excepto luces de pared)
	if kind == "light":
		# Preferir adyacente a sólido o con pared de fondo
		var solid_near := false
		for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var nb: int = world.get_block_at(origin + d)
			if nb != WorldMap.BlockType.AIR and nb != WorldMap.BlockType.PLATFORM and nb != WorldMap.BlockType.LAVA:
				solid_near = true
				break
		if wall_cells.has(origin):
			solid_near = true
		return solid_near or world.get_block_at(origin) == WorldMap.BlockType.AIR
	# Muebles: necesitan sólido o plataforma debajo del pie
	var below := origin + Vector2i(0, 1)
	var b: int = world.get_block_at(below)
	if b == WorldMap.BlockType.AIR or b == WorldMap.BlockType.LAVA or b == WorldMap.BlockType.WATER:
		return false
	return true


func _place_furniture(item_id: String, origin: Vector2i, cfg: Dictionary) -> bool:
	var w: int = int(cfg.get("w", 1))
	var h: int = int(cfg.get("h", 1))
	var tiles: Array = []
	for dx in range(w):
		for dy in range(h):
			tiles.append(origin + Vector2i(dx, -dy))

	var node := Node2D.new()
	node.z_index = 2
	# Pie del mueble en la esquina inferior izquierda del origin tile
	node.global_position = Vector2(origin) * WorldMap.TILE_SIZE + Vector2(
		float(w) * WorldMap.TILE_SIZE * 0.5,
		WorldMap.TILE_SIZE
	)
	furniture_root.add_child(node)

	var spr := _make_furniture_sprite(item_id, cfg, w, h)
	node.add_child(spr)

	# Luz en antorchas/faroles
	if str(cfg.get("kind", "")) == "light":
		var light := GameFX.make_point_light(Color(1.0, 0.72, 0.35), 1.2, 1.15)
		light.position = Vector2(0, -18)
		node.add_child(light)
		var glow := GameFX.make_additive_glow(Color(1.0, 0.55, 0.15), 120.0, 0.2)
		glow.position = Vector2(0, -14)
		node.add_child(glow)

	# Horno / forja: luz naranja
	if item_id in ["horno", "forja_infierno"]:
		var light := GameFX.make_point_light(Color(1.0, 0.45, 0.12), 0.9, 0.7)
		light.position = Vector2(0, -20)
		node.add_child(light)

	furniture_at[origin] = {
		"item_id": item_id,
		"node": node,
		"tiles": tiles,
		"cfg": cfg,
	}

	if str(cfg.get("kind", "")) == "bed":
		bed_spawn = node.global_position + Vector2(0, -20)
		GameManager.toast_message.emit("🛏  Punto de reaparición actualizado", Color(0.7, 0.9, 1.0))

	if cfg.has("station"):
		GameManager.toast_message.emit(
			"🔧  Estación colocada: " + CraftingRecipes.get_item_display(item_id),
			Color(0.75, 0.95, 0.55)
		)
	return true


func _remove_furniture(origin: Vector2i) -> void:
	if not furniture_at.has(origin):
		return
	var data: Dictionary = furniture_at[origin]
	var node: Node2D = data.get("node")
	if node and is_instance_valid(node):
		node.queue_free()
	if str(data.get("item_id", "")) == "cama":
		# Si era la cama del spawn, limpiar si coincide
		if bed_spawn != Vector2.ZERO and node and is_instance_valid(node):
			if bed_spawn.distance_to(node.global_position + Vector2(0, -20)) < 40.0:
				bed_spawn = Vector2.ZERO
	furniture_at.erase(origin)


func _make_furniture_sprite(item_id: String, cfg: Dictionary, w: int, h: int) -> Sprite2D:
	var tw: int = w * WorldMap.TILE_SIZE
	var th: int = h * WorldMap.TILE_SIZE
	var img := Image.create(maxi(tw, 8), maxi(th, 8), false, Image.FORMAT_RGBA8)
	var base: Color = cfg.get("color", Color(0.6, 0.5, 0.4))
	var kind: String = str(cfg.get("kind", ""))

	match kind:
		"station":
			_draw_station(img, item_id, base)
		"bed":
			_draw_bed(img, base)
		"seat":
			_draw_chair(img, base)
		"table":
			_draw_table(img, base)
		"chest":
			_draw_chest(img, base)
		"light":
			_draw_wall_torch(img, base)
		_:
			for x in range(img.get_width()):
				for y in range(img.get_height()):
					img.set_pixel(x, y, base)

	var spr := Sprite2D.new()
	spr.texture = ImageTexture.create_from_image(img)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.centered = true
	spr.offset = Vector2(0, -th * 0.5)
	return spr


func _draw_station(img: Image, item_id: String, base: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	# Cuerpo
	for x in range(2, w - 2):
		for y in range(4, h):
			img.set_pixel(x, y, base.lightened(0.05) if (x + y) % 3 == 0 else base)
	# Tablero superior
	for x in range(1, w - 1):
		for y in range(2, 6):
			img.set_pixel(x, y, base.lightened(0.15))
	match item_id:
		"horno", "forja_infierno":
			# Boca de fuego
			for x in range(w / 2 - 6, w / 2 + 6):
				for y in range(h / 2, h - 4):
					img.set_pixel(x, y, Color(0.15, 0.12, 0.12))
			for x in range(w / 2 - 4, w / 2 + 4):
				for y in range(h / 2 + 2, h - 6):
					img.set_pixel(x, y, Color(1.0, 0.45, 0.1) if y % 2 == 0 else Color(1.0, 0.7, 0.2))
		"yunque":
			for x in range(4, w - 4):
				for y in range(6, 14):
					img.set_pixel(x, y, Color(0.55, 0.55, 0.58))
			for x in range(w / 2 - 3, w / 2 + 3):
				for y in range(14, h):
					img.set_pixel(x, y, Color(0.4, 0.4, 0.42))
		"banco_alquimia":
			for x in range(w / 2 - 5, w / 2 + 5):
				for y in range(8, 18):
					img.set_pixel(x, y, Color(0.45, 0.85, 0.55, 0.7))
		"mesa_trabajo":
			# Patas
			for y in range(10, h):
				img.set_pixel(4, y, base.darkened(0.2))
				img.set_pixel(5, y, base.darkened(0.2))
				img.set_pixel(w - 5, y, base.darkened(0.2))
				img.set_pixel(w - 6, y, base.darkened(0.2))


func _draw_bed(img: Image, base: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for x in range(2, w - 2):
		for y in range(h / 2, h - 2):
			img.set_pixel(x, y, base)
	# Almohada
	for x in range(4, 14):
		for y in range(h / 2 - 4, h / 2 + 2):
			img.set_pixel(x, y, Color(0.9, 0.9, 0.92))
	# Manta
	for x in range(14, w - 4):
		for y in range(h / 2 - 2, h / 2 + 4):
			img.set_pixel(x, y, base.lightened(0.2))
	# Patas
	for y in range(h - 6, h):
		img.set_pixel(3, y, Color(0.4, 0.28, 0.15))
		img.set_pixel(w - 4, y, Color(0.4, 0.28, 0.15))


func _draw_chair(img: Image, base: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	# Asiento
	for x in range(4, w - 4):
		for y in range(h / 2, h / 2 + 6):
			img.set_pixel(x, y, base)
	# Respaldo
	for x in range(w - 10, w - 4):
		for y in range(4, h / 2 + 2):
			img.set_pixel(x, y, base.darkened(0.1))
	# Patas
	for y in range(h / 2 + 6, h):
		img.set_pixel(6, y, base.darkened(0.2))
		img.set_pixel(w - 7, y, base.darkened(0.2))


func _draw_table(img: Image, base: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for x in range(2, w - 2):
		for y in range(8, 14):
			img.set_pixel(x, y, base.lightened(0.1))
	for y in range(14, h):
		img.set_pixel(6, y, base.darkened(0.15))
		img.set_pixel(7, y, base.darkened(0.15))
		img.set_pixel(w - 7, y, base.darkened(0.15))
		img.set_pixel(w - 8, y, base.darkened(0.15))


func _draw_chest(img: Image, base: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for x in range(4, w - 4):
		for y in range(8, h - 2):
			img.set_pixel(x, y, base)
	for x in range(4, w - 4):
		img.set_pixel(x, 14, base.darkened(0.25))
	# Cerradura
	img.set_pixel(w / 2, 16, Color(0.95, 0.8, 0.2))
	img.set_pixel(w / 2, 17, Color(0.85, 0.7, 0.15))


func _draw_wall_torch(img: Image, base: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	# Palo
	for y in range(h / 2, h - 4):
		img.set_pixel(w / 2, y, Color(0.45, 0.30, 0.12))
		img.set_pixel(w / 2 - 1, y, Color(0.40, 0.26, 0.10))
	# Llama
	for x in range(w / 2 - 3, w / 2 + 3):
		for y in range(6, h / 2 + 2):
			var d: float = absf(x - w / 2.0) / 3.0 + absf(y - 10.0) / 8.0
			if d < 1.0:
				img.set_pixel(x, y, Color(1.0, 0.55 + (1.0 - d) * 0.4, 0.1))
