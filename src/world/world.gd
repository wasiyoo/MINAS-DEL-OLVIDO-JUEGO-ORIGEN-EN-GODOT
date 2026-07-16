## Gestiona el mundo: generación procedural estilo Terraria — biomas horizontales,
## capas de profundidad, TileMapLayer, minería y enemigos (v3).
## Requiere Godot 4.3+ (TileMapLayer).
class_name WorldMap
extends Node2D

# ─── Constantes del mundo (≈4× el ancho anterior) ───
const TILE_SIZE: int = 32
const WORLD_WIDTH: int = 520
const WORLD_HEIGHT: int = 400
const SURFACE_HEIGHT: int = 48  # línea base del suelo (más cielo)

# ─── Capas de profundidad (eje Y, como Terraria) ───
enum Biome {
	SURFACE,        # superficie / cerca del suelo
	SHALLOW_MINES,  # subsuelo
	STONE_CAVES,    # cavernas
	ANCIENT_MINES,  # cavernas profundas
	LAVA_DEPTHS,    # inframundo
}

# ─── Biomas de superficie (eje X, estilo Terraria) ───
enum SurfaceBiome {
	FOREST,
	DESERT,
	SNOW,
	JUNGLE,
	CORRUPTION,
	OCEAN,
}

# ─── Tipos de bloque ───
enum BlockType {
	AIR          = -1,
	DIRT         = 0,
	STONE        = 1,
	COAL         = 2,
	IRON         = 3,
	GOLD         = 4,
	GRASS        = 5,
	HARD_STONE   = 6,
	COPPER       = 7,
	BEDROCK      = 8,
	LAVA         = 9,
	RAIL         = 10,
	WOOD_SUPPORT = 11,
	LAVA_STONE   = 12,
	OBSIDIAN     = 13,
	SAND         = 14,
	SANDSTONE    = 15,
	SNOW_BLOCK   = 16,
	ICE          = 17,
	MUD          = 18,
	JUNGLE_GRASS = 19,
	CORRUPT_GRASS = 20,
	CORRUPT_STONE = 21,
	WATER        = 22,
	PLATFORM     = 23,  # Plataforma atravesable (estilo Terraria)
	# ── Minerales extra (progresión tipo Terraria / wiki) ──
	TIN          = 24,  # alternativo de cobre
	LEAD         = 25,  # alternativo de hierro
	SILVER       = 26,
	TUNGSTEN     = 27,  # alternativo de plata
	PLATINUM     = 28,  # alternativo de oro
	DEMONITE     = 29,  # corrupción
	CRIMTANE     = 30,  # alternativo demonite
	METEORITE    = 31,
	HELLSTONE    = 32,  # inframundo
	ASH          = 33,  # ceniza del inframundo
}

# ─── Propiedades de cada bloque ───
# tool: "pickaxe" | "shovel" | "axe"
# min_pick: potencia de pico mínima (0 = cualquier pico/mano con pico)
const BLOCK_PROPS: Dictionary = {
	BlockType.DIRT:         { "name": "Tierra",          "hardness": 2,   "color": Color(0.55, 0.36, 0.18),  "drop": "tierra",       "tool": "shovel",  "min_pick": 0 },
	BlockType.STONE:        { "name": "Piedra",          "hardness": 4,   "color": Color(0.50, 0.50, 0.53),  "drop": "piedra",       "tool": "pickaxe", "min_pick": 0 },
	BlockType.COAL:         { "name": "Carbón",          "hardness": 3,   "color": Color(0.18, 0.17, 0.20),  "drop": "carbon",       "tool": "pickaxe", "min_pick": 0 },
	BlockType.IRON:         { "name": "Mineral de Hierro","hardness": 6,  "color": Color(0.72, 0.55, 0.42),  "drop": "hierro",       "tool": "pickaxe", "min_pick": 0 },
	BlockType.GOLD:         { "name": "Mineral de Oro",  "hardness": 6,   "color": Color(0.95, 0.78, 0.15),  "drop": "oro",          "tool": "pickaxe", "min_pick": 0 },
	BlockType.GRASS:        { "name": "Pasto",           "hardness": 1,   "color": Color(0.30, 0.55, 0.18),  "drop": "tierra",       "tool": "shovel",  "min_pick": 0 },
	BlockType.HARD_STONE:   { "name": "Roca Dura",       "hardness": 8,   "color": Color(0.35, 0.33, 0.38),  "drop": "piedra",       "tool": "pickaxe", "min_pick": 0 },
	BlockType.COPPER:       { "name": "Mineral de Cobre","hardness": 4,   "color": Color(0.80, 0.50, 0.25),  "drop": "cobre",        "tool": "pickaxe", "min_pick": 0 },
	BlockType.BEDROCK:      { "name": "Roca Madre",      "hardness": 999, "color": Color(0.12, 0.10, 0.10),  "drop": "",             "tool": "pickaxe", "min_pick": 99 },
	BlockType.LAVA:         { "name": "Lava",            "hardness": 999, "color": Color(0.95, 0.32, 0.05),  "drop": "",             "tool": "pickaxe", "min_pick": 99 },
	BlockType.RAIL:         { "name": "Riel",            "hardness": 3,   "color": Color(0.62, 0.58, 0.55),  "drop": "hierro",       "tool": "pickaxe", "min_pick": 0 },
	BlockType.WOOD_SUPPORT: { "name": "Soporte",         "hardness": 2,   "color": Color(0.48, 0.32, 0.14),  "drop": "tabla",        "tool": "axe",     "min_pick": 0 },
	BlockType.LAVA_STONE:   { "name": "Piedra de Lava",  "hardness": 10,  "color": Color(0.28, 0.12, 0.08),  "drop": "piedra",       "tool": "pickaxe", "min_pick": 0 },
	BlockType.OBSIDIAN:     { "name": "Obsidiana",       "hardness": 14,  "color": Color(0.14, 0.08, 0.20),  "drop": "obsidiana",    "tool": "pickaxe", "min_pick": 4 },
	BlockType.SAND:         { "name": "Arena",           "hardness": 1,   "color": Color(0.86, 0.75, 0.45),  "drop": "arena",        "tool": "shovel",  "min_pick": 0 },
	BlockType.SANDSTONE:    { "name": "Arenisca",        "hardness": 4,   "color": Color(0.72, 0.58, 0.32),  "drop": "arena",        "tool": "pickaxe", "min_pick": 0 },
	BlockType.SNOW_BLOCK:   { "name": "Nieve",           "hardness": 1,   "color": Color(0.92, 0.95, 0.98),  "drop": "nieve",        "tool": "shovel",  "min_pick": 0 },
	BlockType.ICE:          { "name": "Hielo",           "hardness": 3,   "color": Color(0.55, 0.78, 0.92),  "drop": "nieve",        "tool": "pickaxe", "min_pick": 0 },
	BlockType.MUD:          { "name": "Barro",           "hardness": 2,   "color": Color(0.32, 0.28, 0.18),  "drop": "tierra",       "tool": "shovel",  "min_pick": 0 },
	BlockType.JUNGLE_GRASS: { "name": "Pasto Selvático", "hardness": 1,   "color": Color(0.18, 0.55, 0.22),  "drop": "tierra",       "tool": "shovel",  "min_pick": 0 },
	BlockType.CORRUPT_GRASS:{ "name": "Pasto Corrupto",  "hardness": 1,   "color": Color(0.45, 0.22, 0.55),  "drop": "tierra",       "tool": "shovel",  "min_pick": 0 },
	BlockType.CORRUPT_STONE:{ "name": "Piedra Corrupta", "hardness": 6,   "color": Color(0.35, 0.18, 0.42),  "drop": "piedra",       "tool": "pickaxe", "min_pick": 0 },
	BlockType.WATER:        { "name": "Agua",            "hardness": 999, "color": Color(0.20, 0.45, 0.85),  "drop": "",             "tool": "shovel",  "min_pick": 99 },
	BlockType.PLATFORM:     { "name": "Plataforma",      "hardness": 2,   "color": Color(0.55, 0.38, 0.18),  "drop": "plataforma",   "tool": "axe",     "min_pick": 0 },
	BlockType.TIN:          { "name": "Mineral de Estaño","hardness": 4,  "color": Color(0.72, 0.74, 0.70),  "drop": "estano",       "tool": "pickaxe", "min_pick": 0 },
	BlockType.LEAD:         { "name": "Mineral de Plomo","hardness": 6,   "color": Color(0.45, 0.48, 0.55),  "drop": "plomo",        "tool": "pickaxe", "min_pick": 0 },
	BlockType.SILVER:       { "name": "Mineral de Plata","hardness": 6,   "color": Color(0.85, 0.88, 0.92),  "drop": "plata",        "tool": "pickaxe", "min_pick": 0 },
	BlockType.TUNGSTEN:     { "name": "Mineral de Tungsteno","hardness": 7,"color": Color(0.55, 0.72, 0.55), "drop": "tungsteno",    "tool": "pickaxe", "min_pick": 0 },
	BlockType.PLATINUM:     { "name": "Mineral de Platino","hardness": 7, "color": Color(0.70, 0.82, 0.95),  "drop": "platino",      "tool": "pickaxe", "min_pick": 0 },
	BlockType.DEMONITE:     { "name": "Demonita",        "hardness": 9,   "color": Color(0.45, 0.20, 0.75),  "drop": "demonita",     "tool": "pickaxe", "min_pick": 4 },
	BlockType.CRIMTANE:     { "name": "Carmesí",         "hardness": 9,   "color": Color(0.85, 0.18, 0.22),  "drop": "carmesí",      "tool": "pickaxe", "min_pick": 4 },
	BlockType.METEORITE:    { "name": "Meteorito",       "hardness": 8,   "color": Color(0.55, 0.35, 0.28),  "drop": "meteorito",    "tool": "pickaxe", "min_pick": 3 },
	BlockType.HELLSTONE:    { "name": "Piedra Infernal", "hardness": 12,  "color": Color(0.95, 0.35, 0.08),  "drop": "piedra_infernal","tool": "pickaxe", "min_pick": 5 },
	BlockType.ASH:          { "name": "Ceniza",          "hardness": 2,   "color": Color(0.32, 0.30, 0.28),  "drop": "ceniza",       "tool": "shovel",  "min_pick": 0 },
}

# Bloques que no se pueden minar
const UNMINEBLE: Array[int] = [BlockType.BEDROCK, BlockType.LAVA, BlockType.WATER]
# No bloquean autotile (aire / lava / plataformas delgadas)
const NON_SOLID: Array[int] = [BlockType.AIR, BlockType.LAVA, BlockType.PLATFORM]
# Física: sólidos = layer 1, plataformas one-way = layer 8
const PHYS_LAYER_SOLID: int = 0
const PHYS_LAYER_PLATFORM: int = 1
const COLLISION_BIT_SOLID: int = 1
const COLLISION_BIT_PLATFORM: int = 8

# ─── Atlas de texturas (PixelFlush World Atlas) ───
const ATLAS_PATH := "res://assets/world_atlas/atlas.png"

# Regiones EXACTAS detectadas en Atlas.png (464×784) — sprites completos
# Formato: Rect2i(x, y, w, h) del área opaca del sprite
const ATLAS_REGIONS: Dictionary = {
	# Follaje / copas (para pasto y overlays)
	"foliage_bright":  Rect2i(10, 16, 46, 40),
	"foliage_1":       Rect2i(74, 8, 46, 48),
	"foliage_2":       Rect2i(138, 8, 46, 48),
	"foliage_3":       Rect2i(202, 8, 46, 48),
	"foliage_dark":    Rect2i(266, 8, 46, 48),
	"foliage_mid_1":   Rect2i(8, 80, 48, 40),
	"foliage_mid_2":   Rect2i(72, 72, 48, 48),
	"foliage_small_1": Rect2i(9, 137, 46, 45),
	"foliage_small_2": Rect2i(73, 137, 46, 45),
	# Arbustos amarillos / desierto
	"bush_yellow_1":   Rect2i(9, 201, 46, 46),
	"bush_yellow_2":   Rect2i(73, 201, 46, 46),
	# Tierra / earth
	"earth_1":         Rect2i(12, 272, 42, 36),  # tierra marrón
	"earth_2":         Rect2i(76, 267, 42, 41),  # tierra media
	"earth_3":         Rect2i(140, 267, 42, 41), # tierra oscura
	# Piedra
	"stone_1":         Rect2i(9, 336, 45, 37),   # piedra clara
	"stone_2":         Rect2i(73, 331, 45, 42),  # piedra media
	"stone_dark":      Rect2i(137, 331, 45, 42), # piedra oscura
	"stone_darker":    Rect2i(201, 331, 45, 42), # muy oscura
	"stone_black":     Rect2i(266, 331, 45, 42), # negra
	# Troncos / madera vertical
	"wood_1":          Rect2i(14, 395, 36, 43),  # tronco claro
	"wood_2":          Rect2i(78, 395, 36, 43),  # tronco medio
	"wood_3":          Rect2i(142, 395, 36, 43), # tronco oscuro/musgo
	# Troncos grises / abedul
	"wood_birch_1":    Rect2i(15, 460, 34, 39),
	"wood_birch_2":    Rect2i(79, 460, 34, 39),
	# Tablas / planks
	"plank_1":         Rect2i(12, 528, 40, 34),  # tabla clara
	"plank_2":         Rect2i(76, 528, 40, 32),  # tabla media
	"plank_dark_1":    Rect2i(14, 592, 36, 32),  # tabla oscura
	"plank_dark_2":    Rect2i(78, 592, 36, 32),  # tabla muy oscura
}

# ─── Variables ───
var tile_map_layer: TileMapLayer
var world_data: Array = []            # [x][y] → BlockType
var block_health: Dictionary = {}     # Vector2i → golpes restantes
var tile_source_id: int = 0

# Pre-cavado: conjunto de tiles forzados a AIR
var pre_dug_cells: Dictionary = {}    # Vector2i → true

var noise_cave: FastNoiseLite
var noise_ore: FastNoiseLite
var noise_surface: FastNoiseLite
var noise_cave2: FastNoiseLite
var noise_biome: FastNoiseLite
var noise_ridge: FastNoiseLite      # túneles tipo “worm” (crestas)
var noise_dirt: FastNoiseLite       # grosor variable de tierra
var noise_detail: FastNoiseLite     # detalle fino de relieve

var torch_light_tex: Texture2D
var crack_overlay: Node2D
var _crack_nodes: Dictionary = {}  # Vector2i → Node2D

# Mapa de bioma de superficie por columna X
var surface_biome_col: PackedByteArray = PackedByteArray()
var forest_spawn_x: int = 260
var _surface_y_cache: PackedInt32Array = PackedInt32Array()
var world_seed: int = 0
var defer_generation: bool = false

# Variantes de mineral del mundo (como Terraria: un tipo por tier)
var world_ore_t1: int = BlockType.COPPER   # cobre / estaño
var world_ore_t2: int = BlockType.IRON     # hierro / plomo
var world_ore_t3: int = BlockType.SILVER   # plata / tungsteno
var world_ore_t4: int = BlockType.GOLD     # oro / platino
var world_ore_evil: int = BlockType.DEMONITE  # demonita / carmesí

# ─── Señales ───
signal block_broken(block_type: int, world_pos: Vector2, tile_pos: Vector2i)
signal lava_nearby(is_near: bool)
signal block_damaged(tile_pos: Vector2i, pct: float)


func _ready() -> void:
	if defer_generation:
		# Solo prepara capa de tiles vacía; main aplicará save o generará por pasos
		_create_tilemap()
		_create_crack_overlay()
		return
	generate_full_world()


func generate_full_world(seed_override: int = -1) -> void:
	## Generación completa (síncrona). Preferir generate_step para loading UI.
	_setup_noise(seed_override)
	_pick_world_ore_variants()
	_build_surface_biome_map()
	_cache_surface_heights()
	_smooth_surface_heights()
	_flatten_spawn_plateau()
	_plan_pre_dug_tunnels()
	_generate_world_data()
	_apply_world_structure()
	_place_ore_veins()
	_finalize_surface_and_fluids()
	_decorate_tunnels()
	_place_meteorite_craters()
	if not tile_map_layer:
		_create_tilemap()
	_apply_world_to_tilemap()
	if not crack_overlay:
		_create_crack_overlay()
	_place_auto_torches()


func generate_step(step: int, seed_override: int = -1) -> String:
	## Pasos 0..9 para pantalla de carga. Devuelve mensaje de estado.
	match step:
		0:
			_setup_noise(seed_override)
			return "Consultando las vetas del Cerro Rico…"
		1:
			_pick_world_ore_variants()
			_build_surface_biome_map()
			return "Trazando biomas de la superficie…"
		2:
			_cache_surface_heights()
			_smooth_surface_heights()
			_flatten_spawn_plateau()
			return "Modelando colinas, playas y valles…"
		3:
			_plan_pre_dug_tunnels()
			_generate_world_data()
			return "Formando corteza y roca profunda…"
		4:
			_apply_world_structure()
			return "Excavando cuevas, abismos y el inframundo…"
		5:
			_place_ore_veins()
			return "Sembrando vetas de mineral…"
		6:
			_finalize_surface_and_fluids()
			_decorate_tunnels()
			_place_meteorite_craters()
			return "Llenando océanos, lagos y meteoritos…"
		7:
			if not tile_map_layer:
				_create_tilemap()
			_apply_world_to_tilemap()
			return "Tallando la roca en el tilemap…"
		8:
			if not crack_overlay:
				_create_crack_overlay()
			_place_auto_torches()
			return "Encendiendo antorchas del socavón…"
		_:
			return "Listo."


func apply_world_from_save(world_dict: Dictionary) -> void:
	## Restaura tiles y metadatos desde un save (sin re-generar procedural).
	world_seed = int(world_dict.get("world_seed", 0))
	forest_spawn_x = int(world_dict.get("forest_spawn_x", 260))
	world_ore_t1 = int(world_dict.get("ore_t1", BlockType.COPPER))
	world_ore_t2 = int(world_dict.get("ore_t2", BlockType.IRON))
	world_ore_t3 = int(world_dict.get("ore_t3", BlockType.SILVER))
	world_ore_t4 = int(world_dict.get("ore_t4", BlockType.GOLD))
	world_ore_evil = int(world_dict.get("ore_evil", BlockType.DEMONITE))
	var w: int = int(world_dict.get("width", WORLD_WIDTH))
	var h: int = int(world_dict.get("height", WORLD_HEIGHT))
	var rle: Array = world_dict.get("rle", [])
	if rle.is_empty():
		generate_full_world(world_seed if world_seed != 0 else -1)
		return
	# Reconstruir biomas de superficie con la misma semilla (nombres de bioma)
	_setup_noise(world_seed if world_seed != 0 else -1)
	_build_surface_biome_map()
	_cache_surface_heights()
	_smooth_surface_heights()
	_flatten_spawn_plateau()
	# Decode local (evita dependencia circular WorldMap ↔ SaveManager en compile)
	world_data = _rle_decode_local(rle, w, h)
	if not tile_map_layer:
		_create_tilemap()
	_apply_world_to_tilemap()
	if not crack_overlay:
		_create_crack_overlay()


func _rle_decode_local(rle: Array, width: int, height: int) -> Array:
	## Descomprime RLE del save sin llamar al autoload SaveManager.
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
				col[y] = BlockType.AIR
			idx += 1
		data[x] = col
	return data


# ═══════════════════════════════════════════════════════════════════════════════
#  BIOMAS — profundidad (Y) + superficie (X)
# ═══════════════════════════════════════════════════════════════════════════════

func get_biome(y: int) -> Biome:
	## Capa de profundidad (Y absoluto, compat). Preferir get_biome_at(x,y).
	if y >= WORLD_HEIGHT - 58:
		return Biome.LAVA_DEPTHS
	var depth: int = y - SURFACE_HEIGHT
	if depth < 12:
		return Biome.SURFACE
	if depth < 65:
		return Biome.SHALLOW_MINES
	if depth < 150:
		return Biome.STONE_CAVES
	if depth < 240:
		return Biome.ANCIENT_MINES
	return Biome.LAVA_DEPTHS


func get_biome_at(x: int, y: int) -> Biome:
	## Capa relativa a la superficie de la columna (más fiel a Terraria con colinas).
	if y >= WORLD_HEIGHT - 58:
		return Biome.LAVA_DEPTHS
	var sy: int = get_surface_y(x)
	return _depth_biome_from_surface(y - sy)


func get_surface_biome(x: int) -> SurfaceBiome:
	if x < 0 or x >= surface_biome_col.size():
		return SurfaceBiome.FOREST
	return surface_biome_col[x] as SurfaceBiome


func get_surface_y(x: int) -> int:
	if x < 0 or x >= _surface_y_cache.size():
		return SURFACE_HEIGHT
	return _surface_y_cache[x]


func get_biome_name(y: int) -> String:
	## Solo profundidad (legacy). Preferir get_biome_name_at(x, y).
	return get_biome_name_at(forest_spawn_x, y)


func get_biome_name_at(x: int, y: int) -> String:
	var depth := get_biome_at(x, y)
	var surf := get_surface_biome(x)

	# Inframundo es global
	if depth == Biome.LAVA_DEPTHS:
		return "Inframundo"

	# Profundo: cavernas con acento del bioma de superficie
	if depth == Biome.ANCIENT_MINES:
		match surf:
			SurfaceBiome.CORRUPTION: return "Cavernas Corruptas"
			SurfaceBiome.SNOW: return "Cavernas Heladas"
			SurfaceBiome.DESERT: return "Catacumbas de Arena"
			SurfaceBiome.JUNGLE: return "Cavernas de la Jungla"
			_: return "Cavernas Profundas"

	if depth == Biome.STONE_CAVES:
		match surf:
			SurfaceBiome.CORRUPTION: return "Subsuelo Corrupto"
			SurfaceBiome.SNOW: return "Cuevas de Hielo"
			SurfaceBiome.DESERT: return "Cuevas del Desierto"
			SurfaceBiome.JUNGLE: return "Raíces de la Jungla"
			SurfaceBiome.OCEAN: return "Cuevas de la Costa"
			_: return "Cavernas de Piedra"

	if depth == Biome.SHALLOW_MINES:
		match surf:
			SurfaceBiome.FOREST: return "Subsuelo del Bosque"
			SurfaceBiome.DESERT: return "Subsuelo del Desierto"
			SurfaceBiome.SNOW: return "Subsuelo Nevado"
			SurfaceBiome.JUNGLE: return "Subsuelo de la Jungla"
			SurfaceBiome.CORRUPTION: return "Subsuelo Corrupto"
			SurfaceBiome.OCEAN: return "Subsuelo de la Costa"
		return "Subsuelo"

	# Superficie
	match surf:
		SurfaceBiome.FOREST: return "Bosque"
		SurfaceBiome.DESERT: return "Desierto"
		SurfaceBiome.SNOW: return "Tundra"
		SurfaceBiome.JUNGLE: return "Jungla"
		SurfaceBiome.CORRUPTION: return "Corrupción"
		SurfaceBiome.OCEAN: return "Costa"
	return "Superficie"


func get_surface_biome_name(x: int) -> String:
	match get_surface_biome(x):
		SurfaceBiome.FOREST: return "Bosque"
		SurfaceBiome.DESERT: return "Desierto"
		SurfaceBiome.SNOW: return "Tundra"
		SurfaceBiome.JUNGLE: return "Jungla"
		SurfaceBiome.CORRUPTION: return "Corrupción"
		SurfaceBiome.OCEAN: return "Costa"
	return "Bosque"


# ═══════════════════════════════════════════════════════════════════════════════
#  GENERACIÓN PROCEDURAL
# ═══════════════════════════════════════════════════════════════════════════════

func _setup_noise(seed_override: int = -1) -> void:
	var base_seed: int = seed_override if seed_override >= 0 else randi()
	world_seed = base_seed
	seed(base_seed)

	# Cuevas grandes (cavernas abiertas)
	noise_cave = FastNoiseLite.new()
	noise_cave.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_cave.frequency = 0.028
	noise_cave.seed = base_seed
	noise_cave.fractal_octaves = 4
	noise_cave.fractal_gain = 0.5
	noise_cave.fractal_lacunarity = 2.0

	# Cuevas secundarias / bolsas
	noise_cave2 = FastNoiseLite.new()
	noise_cave2.noise_type = FastNoiseLite.TYPE_PERLIN
	noise_cave2.frequency = 0.055
	noise_cave2.seed = base_seed + 1111
	noise_cave2.fractal_octaves = 3

	# Crestas → túneles finos estilo “worm”
	noise_ridge = FastNoiseLite.new()
	noise_ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise_ridge.frequency = 0.04
	noise_ridge.seed = base_seed + 3333
	noise_ridge.fractal_octaves = 2

	noise_ore = FastNoiseLite.new()
	noise_ore.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise_ore.frequency = 0.09
	noise_ore.seed = base_seed + 777
	noise_ore.fractal_octaves = 2

	# Relieve continental
	noise_surface = FastNoiseLite.new()
	noise_surface.noise_type = FastNoiseLite.TYPE_PERLIN
	noise_surface.frequency = 0.012
	noise_surface.seed = base_seed + 42
	noise_surface.fractal_octaves = 4
	noise_surface.fractal_gain = 0.45

	noise_detail = FastNoiseLite.new()
	noise_detail.noise_type = FastNoiseLite.TYPE_PERLIN
	noise_detail.frequency = 0.045
	noise_detail.seed = base_seed + 4242
	noise_detail.fractal_octaves = 2

	noise_dirt = FastNoiseLite.new()
	noise_dirt.noise_type = FastNoiseLite.TYPE_PERLIN
	noise_dirt.frequency = 0.06
	noise_dirt.seed = base_seed + 555

	noise_biome = FastNoiseLite.new()
	noise_biome.noise_type = FastNoiseLite.TYPE_PERLIN
	noise_biome.frequency = 0.008
	noise_biome.seed = base_seed + 999
	noise_biome.fractal_octaves = 2


func _build_surface_biome_map() -> void:
	## Layout estilo Terraria (izq → der) con bordes deformados por noise:
	## Océano | Desierto | Bosque (spawn) | Corrupción | Jungla | Bosque | Nieve | Océano
	surface_biome_col.resize(WORLD_WIDTH)

	# Centros relativos de cada bioma (se deforman con noise)
	# t ∈ [0,1] a lo largo del mundo
	var segments: Array = [
		{"sb": SurfaceBiome.OCEAN,      "center": 0.04, "half": 0.055},
		{"sb": SurfaceBiome.DESERT,     "center": 0.14, "half": 0.07},
		{"sb": SurfaceBiome.FOREST,     "center": 0.28, "half": 0.10},
		{"sb": SurfaceBiome.CORRUPTION, "center": 0.42, "half": 0.055},
		{"sb": SurfaceBiome.JUNGLE,     "center": 0.55, "half": 0.08},
		{"sb": SurfaceBiome.FOREST,     "center": 0.70, "half": 0.08},
		{"sb": SurfaceBiome.SNOW,       "center": 0.85, "half": 0.08},
		{"sb": SurfaceBiome.OCEAN,      "center": 0.96, "half": 0.055},
	]

	for x in range(WORLD_WIDTH):
		var t: float = float(x) / float(maxi(1, WORLD_WIDTH - 1))
		var warp: float = noise_biome.get_noise_2d(float(x) * 0.35, 8.0) * 0.04
		var tw: float = clampf(t + warp, 0.0, 1.0)
		# Elegir bioma por “influencia” (más suave que cortes duros)
		var best_sb: int = SurfaceBiome.FOREST
		var best_score: float = -999.0
		for seg in segments:
			var dist: float = absf(tw - float(seg["center"]))
			var half: float = float(seg["half"])
			var score: float = 1.0 - (dist / maxf(0.01, half))
			# Bonus de coherencia local
			score += noise_biome.get_noise_2d(float(x) * 0.2, float(seg["sb"]) * 17.0) * 0.08
			if score > best_score:
				best_score = score
				best_sb = int(seg["sb"])
		# Forzar océanos en los extremos absolutos
		if t < 0.045:
			best_sb = SurfaceBiome.OCEAN
		elif t > 0.955:
			best_sb = SurfaceBiome.OCEAN
		surface_biome_col[x] = best_sb

	# Suavizado mayoritario (evita franjas de 1–2 tiles)
	for _pass in range(2):
		var smoothed := PackedByteArray()
		smoothed.resize(WORLD_WIDTH)
		for x in range(WORLD_WIDTH):
			var counts: Dictionary = {}
			for dx in range(-6, 7):
				var nx: int = clampi(x + dx, 0, WORLD_WIDTH - 1)
				var b: int = surface_biome_col[nx]
				counts[b] = int(counts.get(b, 0)) + 1
			var best: int = surface_biome_col[x]
			var best_n: int = 0
			for k in counts.keys():
				if int(counts[k]) > best_n:
					best_n = int(counts[k])
					best = int(k)
			smoothed[x] = best
		surface_biome_col = smoothed

	# Spawn: centro del primer tramo de bosque ancho
	forest_spawn_x = int(WORLD_WIDTH * 0.28)
	var best_run: int = 0
	var run_start: int = 0
	var run_len: int = 0
	for x in range(WORLD_WIDTH):
		if surface_biome_col[x] == SurfaceBiome.FOREST:
			if run_len == 0:
				run_start = x
			run_len += 1
			if run_len > best_run and run_start > int(WORLD_WIDTH * 0.12) and run_start < int(WORLD_WIDTH * 0.55):
				best_run = run_len
				forest_spawn_x = run_start + run_len / 2
		else:
			run_len = 0


func _cache_surface_heights() -> void:
	## Relieve multi-octava estilo Terraria: continentes, colinas y detalle.
	_surface_y_cache.resize(WORLD_WIDTH)
	for x in range(WORLD_WIDTH):
		var sb := get_surface_biome(x)
		var fx: float = float(x)
		# Capas de frecuencia (continental + colinas + ruido fino)
		var n_cont: float = noise_surface.get_noise_2d(fx * 0.55, 0.0)
		var n_hill: float = noise_surface.get_noise_2d(fx * 1.8, 40.0)
		var n_fine: float = noise_detail.get_noise_2d(fx * 1.0, 0.0)
		var n_peak: float = noise_detail.get_noise_2d(fx * 2.4, 90.0)

		var base: float = float(SURFACE_HEIGHT)
		var amp: float = 8.0
		match sb:
			SurfaceBiome.OCEAN:
				base = float(SURFACE_HEIGHT + 10)
				amp = 1.6
			SurfaceBiome.DESERT:
				base = float(SURFACE_HEIGHT + 4)
				amp = 3.5   # dunas suaves
			SurfaceBiome.FOREST:
				base = float(SURFACE_HEIGHT)
				amp = 9.0   # colinas clásicas
			SurfaceBiome.JUNGLE:
				base = float(SURFACE_HEIGHT - 2)
				amp = 12.0  # más accidentado
			SurfaceBiome.SNOW:
				base = float(SURFACE_HEIGHT - 5)
				amp = 14.0  # montañas
			SurfaceBiome.CORRUPTION:
				base = float(SURFACE_HEIGHT + 1)
				amp = 7.0   # irregular / dentado

		var h: float = base \
			+ n_cont * amp \
			+ n_hill * amp * 0.45 \
			+ n_fine * amp * 0.18
		# Picos extra en nieve / jungla
		if sb == SurfaceBiome.SNOW and n_peak > 0.35:
			h -= n_peak * 6.0
		if sb == SurfaceBiome.JUNGLE and n_peak > 0.4:
			h -= n_peak * 3.0
		# Corrupción: “dientes” irregulares
		if sb == SurfaceBiome.CORRUPTION:
			h += sin(fx * 0.35 + n_fine * 3.0) * 2.2

		# Rampa playa: suavizar transición océano ↔ tierra
		var beach: float = _beach_blend(x)
		if beach > 0.0:
			var ocean_level: float = float(SURFACE_HEIGHT + 10)
			h = lerpf(h, ocean_level, beach)

		_surface_y_cache[x] = clampi(int(round(h)), 18, WORLD_HEIGHT - 110)


func _beach_blend(x: int) -> float:
	## 0 = interior, 1 = pleno océano (para rampas de playa).
	var t: float = float(x) / float(maxi(1, WORLD_WIDTH - 1))
	var left: float = clampf(1.0 - t / 0.08, 0.0, 1.0)
	var right: float = clampf((t - 0.92) / 0.08, 0.0, 1.0)
	var edge: float = maxf(left, right)
	if get_surface_biome(x) == SurfaceBiome.OCEAN:
		return maxf(edge, 0.55)
	if get_surface_biome(x) == SurfaceBiome.DESERT and t < 0.22:
		return edge * 0.65
	return edge * 0.35


func _smooth_surface_heights() -> void:
	## Suavizado gaussiano ligero: sin pináculos de 1 tile, sin aplanar biomas.
	var tmp := PackedInt32Array()
	tmp.resize(WORLD_WIDTH)
	for x in range(WORLD_WIDTH):
		var acc: float = 0.0
		var wsum: float = 0.0
		for dx in range(-4, 5):
			var nx: int = clampi(x + dx, 0, WORLD_WIDTH - 1)
			var w: float = 5.0 - absf(float(dx))
			# Menos suavizado en nieve/jungla (quiero picos)
			var sb := get_surface_biome(nx)
			if sb in [SurfaceBiome.SNOW, SurfaceBiome.JUNGLE]:
				w *= 0.7
			acc += float(_surface_y_cache[nx]) * w
			wsum += w
		tmp[x] = int(round(acc / wsum))
	for x in range(WORLD_WIDTH):
		# Segunda pasada más local
		var acc2: float = float(tmp[x]) * 2.0
		var n: float = 2.0
		if x > 0:
			acc2 += float(tmp[x - 1])
			n += 1.0
		if x < WORLD_WIDTH - 1:
			acc2 += float(tmp[x + 1])
			n += 1.0
		_surface_y_cache[x] = clampi(int(round(acc2 / n)), 18, WORLD_HEIGHT - 110)


func _flatten_spawn_plateau() -> void:
	## Meseta segura de spawn (Terraria aplana el área de inicio).
	var cx: int = forest_spawn_x
	var half: int = 14
	var target: int = get_surface_y(cx)
	# Media local para no “agujerear” el mundo
	var acc: int = 0
	var n: int = 0
	for x in range(cx - half, cx + half + 1):
		if x < 0 or x >= WORLD_WIDTH:
			continue
		acc += get_surface_y(x)
		n += 1
	if n > 0:
		target = int(round(float(acc) / float(n)))
	for x in range(cx - half, cx + half + 1):
		if x < 0 or x >= WORLD_WIDTH:
			continue
		var t: float = 1.0 - absf(float(x - cx)) / float(half + 1)
		t = clampf(t, 0.0, 1.0)
		var cur: int = _surface_y_cache[x]
		_surface_y_cache[x] = int(round(lerpf(float(cur), float(target), t * 0.92)))


# ── Pre-cavado: galerías de mina coloniales (decorativas, no el sistema principal) ─

func _plan_pre_dug_tunnels() -> void:
	pre_dug_cells.clear()
	# Galerías coloniales: más profundas y con huecos (no red continua)
	_plan_tunnel_relative(28, 55, 18, 2)
	_plan_tunnel_relative(110, 155, 20, 3)
	# Pocos pozos de acceso
	for _i in range(6):
		var vx := randi_range(25, WORLD_WIDTH - 25)
		if absi(vx - forest_spawn_x) < 25:
			continue
		if get_surface_biome(vx) == SurfaceBiome.OCEAN:
			continue
		var sy := get_surface_y(vx)
		# Empieza bajo la hierba, no abre un boquete en el césped
		_carve_vertical_connector(vx, sy + 6, sy + randi_range(40, 75))
	for _i in range(5):
		var vx := randi_range(25, WORLD_WIDTH - 25)
		if get_surface_biome(vx) == SurfaceBiome.OCEAN:
			continue
		var sy := get_surface_y(vx)
		_carve_vertical_connector(vx, sy + 60, sy + randi_range(120, 170))


func _plan_tunnel_relative(depth_start: int, depth_end: int, step: int, height: int) -> void:
	var d := depth_start
	while d < depth_end:
		var cx := 8
		var drift: int = 0
		while cx < WORLD_WIDTH - 8:
			# Huecos: no un túnel continuo monótono
			if randf() < 0.08:
				cx += randi_range(8, 20)
				continue
			var sy := get_surface_y(cx)
			var cy: int = sy + d + drift
			for h in range(height):
				var yy: int = cy + h
				if yy > 2 and yy < WORLD_HEIGHT - 6:
					pre_dug_cells[Vector2i(cx, yy)] = true
			if randf() < 0.15:
				drift = clampi(drift + randi_range(-1, 1), -4, 4)
			cx += 1
		for _c in range(3):
			var vx := randi_range(25, WORLD_WIDTH - 25)
			var sy := get_surface_y(vx)
			_carve_vertical_connector(vx, sy + d, sy + d + step + height)
		d += step + height + randi_range(2, 6)


func _carve_vertical_connector(x: int, y_top: int, y_bottom: int) -> void:
	var a: int = mini(y_top, y_bottom)
	var b: int = maxi(y_top, y_bottom)
	var wiggle: int = 0
	for y in range(a, b + 1):
		if y < 1 or y >= WORLD_HEIGHT - 2:
			continue
		if randf() < 0.2:
			wiggle = clampi(wiggle + randi_range(-1, 1), -1, 1)
		var xx: int = clampi(x + wiggle, 1, WORLD_WIDTH - 2)
		pre_dug_cells[Vector2i(xx, y)] = true
		if xx + 1 < WORLD_WIDTH - 1:
			pre_dug_cells[Vector2i(xx + 1, y)] = true
		if randf() < 0.35 and xx + 2 < WORLD_WIDTH - 1:
			pre_dug_cells[Vector2i(xx + 2, y)] = true


func _generate_world_data() -> void:
	## Fase 1: relleno sólido (corteza + roca). Las cuevas se tallan después.
	world_data.resize(WORLD_WIDTH)
	for x in range(WORLD_WIDTH):
		world_data[x] = []
		world_data[x].resize(WORLD_HEIGHT)
		for y in range(WORLD_HEIGHT):
			world_data[x][y] = _determine_solid_block(x, y)


# ── Estructura de mundo estilo Terraria ──────────────────────────────────────

func _apply_world_structure() -> void:
	# Una sola pasada de noise (cuevas + túneles cresta) — más rápido y coherente
	_carve_caves_and_tunnels_pass()
	_carve_worm_tunnels()
	_carve_surface_entrances()
	_carve_cavern_chambers()
	_carve_corruption_chasm()
	_carve_biome_pockets()
	_create_hell_layer()
	_carve_sky_islands()
	# Reaplicar galerías de mina
	for key in pre_dug_cells.keys():
		var p: Vector2i = key
		if p.x > 0 and p.x < WORLD_WIDTH - 1 and p.y > 0 and p.y < WORLD_HEIGHT - 3:
			if world_data[p.x][p.y] != BlockType.BEDROCK:
				world_data[p.x][p.y] = BlockType.AIR


func _set_air(x: int, y: int) -> void:
	if x <= 0 or x >= WORLD_WIDTH - 1 or y < 1 or y >= WORLD_HEIGHT - 3:
		return
	if world_data[x][y] != BlockType.BEDROCK:
		world_data[x][y] = BlockType.AIR


func _is_carvable(x: int, y: int) -> bool:
	if x <= 0 or x >= WORLD_WIDTH - 1 or y < 2 or y >= WORLD_HEIGHT - 4:
		return false
	var b: int = world_data[x][y]
	return b != BlockType.BEDROCK and b != BlockType.LAVA and b != BlockType.WATER


func _carve_ellipse(cx: int, cy: int, rx: int, ry: int, fill: int = BlockType.AIR) -> void:
	for x in range(cx - rx - 1, cx + rx + 2):
		for y in range(cy - ry - 1, cy + ry + 2):
			if not _is_carvable(x, y) and fill == BlockType.AIR:
				continue
			if x <= 0 or x >= WORLD_WIDTH - 1 or y < 2 or y >= WORLD_HEIGHT - 3:
				continue
			var dx: float = float(x - cx) / float(maxi(1, rx))
			var dy: float = float(y - cy) / float(maxi(1, ry))
			if dx * dx + dy * dy <= 1.0:
				if fill == BlockType.AIR:
					_set_air(x, y)
				elif world_data[x][y] != BlockType.BEDROCK:
					world_data[x][y] = fill


func _carve_caves_and_tunnels_pass() -> void:
	## Cuevas realistas: corteza casi sólida; cavernas de verdad más abajo.
	for x in range(1, WORLD_WIDTH - 1):
		var sy: int = get_surface_y(x)
		var sb: int = get_surface_biome(x)
		var y_end: int = WORLD_HEIGHT - 56
		# Empezar bajo la capa de tierra (~ no perforar la corteza superficial)
		for y in range(sy + 6, y_end):
			var b: int = world_data[x][y]
			if b == BlockType.BEDROCK or b == BlockType.AIR:
				continue
			var depth: int = y - sy
			var fx: float = float(x)
			var fy: float = float(y)
			var n1: float = noise_cave.get_noise_2d(fx * 0.85, fy * 0.85)
			# Umbrales ALTOS cerca de superficie = pocos huecos sin sentido
			var thr: float
			if depth < 22:
				thr = 0.78   # corteza casi intacta
			elif depth < 45:
				thr = 0.58
			elif depth < 70:
				thr = 0.48
			elif depth < 140:
				thr = 0.35   # cavernas abiertas (donde toca)
			elif depth < 200:
				thr = 0.42
			else:
				thr = 0.48
			match sb:
				SurfaceBiome.JUNGLE: thr -= 0.02
				SurfaceBiome.DESERT: thr += 0.05
				SurfaceBiome.CORRUPTION: thr -= 0.015
				SurfaceBiome.SNOW: thr += 0.02
			if n1 > thr:
				world_data[x][y] = BlockType.AIR
				continue
			# Túneles-cresta solo bajo la corteza
			if depth > 28:
				var ridge: float = noise_ridge.get_noise_2d(fx * 0.65, fy * 0.5)
				var rw: float = 0.032 if depth < 90 else 0.045
				if absf(ridge) < rw:
					world_data[x][y] = BlockType.AIR


func _carve_worm_tunnels() -> void:
	## Pocos gusanos, más profundos y largos (conexiones reales, no queso).
	var worms: int = 10
	for _w in range(worms):
		var cx: int = randi_range(20, WORLD_WIDTH - 20)
		var sy: int = get_surface_y(cx)
		var cy: int = sy + randi_range(45, 160)
		var length: int = randi_range(40, 100)
		var dir: float = randf() * TAU
		var rad: int = 2
		for _s in range(length):
			_carve_ellipse(cx, cy, rad, rad)
			dir += randf_range(-0.35, 0.35)
			cx = clampi(cx + int(round(cos(dir))), 6, WORLD_WIDTH - 6)
			cy = clampi(cy + int(round(sin(dir) * 0.75)), sy + 30, WORLD_HEIGHT - 60)
			if randf() < 0.04:
				rad = clampi(rad + randi_range(-1, 1), 2, 3)


func _carve_surface_entrances() -> void:
	## Pocas bocas de cueva naturales (no agujerear todo el horizonte).
	for _i in range(9):
		var x: int = randi_range(30, WORLD_WIDTH - 30)
		if absi(x - forest_spawn_x) < 22:
			continue
		if get_surface_biome(x) == SurfaceBiome.OCEAN:
			continue
		var sy: int = get_surface_y(x)
		var cx: int = x
		var cy: int = sy + 2
		var len_cave: int = randi_range(14, 28)
		# Boca moderada
		_carve_ellipse(cx, sy + 3, randi_range(2, 3), randi_range(2, 3))
		for _s in range(len_cave):
			_carve_ellipse(cx, cy, 2, 2)
			cx += randi_range(-1, 1)
			cy += randi_range(1, 2)  # tiende a bajar
			cx = clampi(cx, 6, WORLD_WIDTH - 6)
			cy = clampi(cy, sy + 2, sy + 50)
		if randf() < 0.5:
			_carve_vertical_connector(cx, cy, cy + randi_range(15, 35))


func _carve_corruption_chasm() -> void:
	## Abismo vertical de la Corrupción (sello visual del bioma, estilo Terraria).
	var x0: int = -1
	var x1: int = -1
	for x in range(WORLD_WIDTH):
		if get_surface_biome(x) == SurfaceBiome.CORRUPTION:
			if x0 < 0:
				x0 = x
			x1 = x
	if x0 < 0:
		return
	var mid: int = (x0 + x1) / 2
	var sy: int = get_surface_y(mid)
	var depth: int = mini(sy + randi_range(100, 170), WORLD_HEIGHT - 70)
	var wiggle: float = 0.0
	for y in range(sy - 2, depth):
		wiggle += randf_range(-0.7, 0.7)
		wiggle = clampf(wiggle, -5.0, 5.0)
		var t: float = float(y - sy) / float(maxi(1, depth - sy))
		# Boca ancha → se estrecha → se abre en profundidad
		var half_w: float = 3.0 + sin(t * PI) * 2.5 + (1.0 - t) * 1.5
		half_w += absf(sin(float(y) * 0.11)) * 1.2
		var center: int = mid + int(wiggle)
		for dx in range(-int(half_w) - 1, int(half_w) + 2):
			_set_air(center + dx, y)
		# Paredes de piedra corrupta
		for side in [-1, 1]:
			for t_wall in range(1, 4):
				var wx: int = center + int(half_w) * side + side * t_wall
				if wx > 0 and wx < WORLD_WIDTH - 1 and y > 0 and y < WORLD_HEIGHT - 3:
					if world_data[wx][y] not in NON_SOLID and world_data[wx][y] != BlockType.BEDROCK:
						world_data[wx][y] = BlockType.CORRUPT_STONE
	# Cámaras laterales del abismo
	for _i in range(5):
		var cy: int = sy + randi_range(30, depth - sy - 10)
		var side: int = -1 if randf() < 0.5 else 1
		_carve_ellipse(mid + side * randi_range(6, 14), cy, randi_range(5, 10), randi_range(4, 7))


func _carve_cavern_chambers() -> void:
	## Cámaras solo en capa de cavernas (no cerca de la superficie).
	for _i in range(14):
		var x: int = randi_range(25, WORLD_WIDTH - 25)
		var sy: int = get_surface_y(x)
		var cy: int = sy + randi_range(70, 180)
		if cy >= WORLD_HEIGHT - 60:
			continue
		var rx: int = randi_range(7, 16)
		var ry: int = randi_range(4, 10)
		_carve_ellipse(x, cy, rx, ry)
		if randf() < 0.55:
			var tx: int = x
			var ty: int = cy
			var steps: int = randi_range(12, 30)
			var dir: int = -1 if randf() < 0.5 else 1
			for _s in range(steps):
				tx += dir
				ty += randi_range(-1, 1)
				_carve_ellipse(tx, ty, 2, 2)


func _carve_biome_pockets() -> void:
	## Extensiones subterráneas del bioma (Terraria: UG desert / ice / jungle / corrupt).
	for x in range(6, WORLD_WIDTH - 6, 3):
		var sb := get_surface_biome(x)
		var sy := get_surface_y(x)
		match sb:
			SurfaceBiome.DESERT:
				for y in range(sy + 5, mini(sy + 85, WORLD_HEIGHT - 60), 1):
					var cur: int = world_data[x][y]
					if cur == BlockType.STONE or cur == BlockType.DIRT or cur == BlockType.HARD_STONE:
						var n: float = noise_dirt.get_noise_2d(float(x) * 0.5, float(y) * 0.5)
						if n > -0.15:
							world_data[x][y] = BlockType.SAND if y < sy + 40 else BlockType.SANDSTONE
				if randf() < 0.07:
					_carve_ellipse(x, sy + randi_range(30, 70), randi_range(5, 10), randi_range(3, 6))
			SurfaceBiome.SNOW:
				for y in range(sy + 4, mini(sy + 95, WORLD_HEIGHT - 60)):
					var cur2: int = world_data[x][y]
					if cur2 == BlockType.STONE or cur2 == BlockType.DIRT or cur2 == BlockType.HARD_STONE:
						var n2: float = noise_dirt.get_noise_2d(float(x) * 0.4 + 20.0, float(y) * 0.4)
						if n2 > 0.1:
							world_data[x][y] = BlockType.ICE if y > sy + 20 else BlockType.SNOW_BLOCK
						elif n2 > -0.05 and y < sy + 25:
							world_data[x][y] = BlockType.SNOW_BLOCK
				if randf() < 0.06:
					_carve_ellipse(x, sy + randi_range(35, 90), randi_range(6, 12), randi_range(3, 7))
			SurfaceBiome.JUNGLE:
				for y in range(sy + 3, mini(sy + 80, WORLD_HEIGHT - 60)):
					var cur3: int = world_data[x][y]
					if cur3 == BlockType.STONE or cur3 == BlockType.DIRT:
						var n3: float = noise_dirt.get_noise_2d(float(x) * 0.45, float(y) * 0.45 + 40.0)
						if n3 > -0.1:
							world_data[x][y] = BlockType.MUD
				if randf() < 0.08:
					_carve_ellipse(x, sy + randi_range(25, 65), randi_range(5, 10), randi_range(4, 8))
			SurfaceBiome.CORRUPTION:
				for y in range(sy + 3, mini(sy + 105, WORLD_HEIGHT - 60)):
					var cur4: int = world_data[x][y]
					if cur4 == BlockType.STONE or cur4 == BlockType.DIRT or cur4 == BlockType.HARD_STONE:
						var n4: float = noise_dirt.get_noise_2d(float(x) * 0.5 + 80.0, float(y) * 0.5)
						if n4 > 0.0:
							world_data[x][y] = BlockType.CORRUPT_STONE
			SurfaceBiome.OCEAN:
				for y in range(sy + 2, mini(sy + 38, WORLD_HEIGHT - 60)):
					var cur5: int = world_data[x][y]
					if cur5 == BlockType.STONE or cur5 == BlockType.DIRT:
						world_data[x][y] = BlockType.SAND if y < sy + 18 else BlockType.SANDSTONE


func _create_hell_layer() -> void:
	## Inframundo Terraria: techo irregular, cámara, mar de lava con islas de ash/hellstone.
	var hell_y: int = WORLD_HEIGHT - 58
	for x in range(1, WORLD_WIDTH - 1):
		# Perfil de techo del infierno
		var roof_wobble: int = int(noise_cave.get_noise_2d(float(x) * 0.07, 700.0) * 5.0)
		for y in range(hell_y + roof_wobble, WORLD_HEIGHT - 3):
			var local: int = y - hell_y
			if local < 4 + roof_wobble:
				# Techo: roca dura con huecos
				if noise_cave.get_noise_2d(float(x) * 0.1, float(y) * 0.1) > 0.12:
					if world_data[x][y] != BlockType.BEDROCK:
						world_data[x][y] = BlockType.AIR
				else:
					if world_data[x][y] != BlockType.BEDROCK:
						world_data[x][y] = BlockType.HARD_STONE if randf() > 0.3 else BlockType.LAVA_STONE
			elif local < 20:
				# Cámara principal abierta
				if world_data[x][y] != BlockType.BEDROCK:
					world_data[x][y] = BlockType.AIR
			elif local < 32:
				# Mar de lava + islas
				var island: float = noise_cave2.get_noise_2d(float(x) * 0.055, 900.0)
				var island2: float = noise_detail.get_noise_2d(float(x) * 0.1, 12.0)
				if island > 0.32 or (island > 0.18 and island2 > 0.4):
					if randf() < 0.25:
						world_data[x][y] = BlockType.HELLSTONE
					elif randf() < 0.4:
						world_data[x][y] = BlockType.ASH
					else:
						world_data[x][y] = BlockType.LAVA_STONE
				else:
					world_data[x][y] = BlockType.LAVA
			else:
				# Lecho
				if world_data[x][y] != BlockType.BEDROCK:
					if randf() < 0.15:
						world_data[x][y] = BlockType.HELLSTONE
					elif randf() < 0.45:
						world_data[x][y] = BlockType.OBSIDIAN
					else:
						world_data[x][y] = BlockType.LAVA_STONE


func _carve_sky_islands() -> void:
	## Islas flotantes (mini-bioma en el cielo) — más naturales, con forma de lente.
	## Nunca cerca del spawn: el jugador no debe reaparecer en una isla suelta.
	var count: int = 5 + absi(world_seed) % 4
	for _i in range(count):
		var x: int = randi_range(50, WORLD_WIDTH - 50)
		if absi(x - forest_spawn_x) < 48:
			continue
		var sb := get_surface_biome(x)
		if sb in [SurfaceBiome.OCEAN, SurfaceBiome.DESERT]:
			continue
		var sy: int = get_surface_y(x)
		var iy: int = sy - randi_range(20, 38)
		if iy < 10:
			continue
		var rx: int = randi_range(8, 16)
		var ry: int = randi_range(3, 6)
		for dx in range(-rx - 1, rx + 2):
			for dy in range(-ry - 1, ry + 2):
				var nx: int = x + dx
				var ny: int = iy + dy
				if nx <= 0 or nx >= WORLD_WIDTH - 1 or ny < 3 or ny >= WORLD_HEIGHT - 5:
					continue
				var ddx: float = float(dx) / float(rx)
				var ddy: float = float(dy) / float(maxi(1, ry))
				# Forma de lente: más ancha arriba
				var shape: float = ddx * ddx + ddy * ddy * (1.15 if dy > 0 else 0.75)
				if shape > 1.0:
					continue
				if dy <= -ry + 1 or (dy < 0 and shape > 0.55):
					match sb:
						SurfaceBiome.SNOW: world_data[nx][ny] = BlockType.SNOW_BLOCK
						SurfaceBiome.JUNGLE: world_data[nx][ny] = BlockType.JUNGLE_GRASS
						SurfaceBiome.CORRUPTION: world_data[nx][ny] = BlockType.CORRUPT_GRASS
						_: world_data[nx][ny] = BlockType.GRASS
				elif dy < 1:
					world_data[nx][ny] = BlockType.DIRT
				else:
					world_data[nx][ny] = BlockType.STONE if randf() > 0.25 else BlockType.DIRT
		# Cueva interior pequeña en islas grandes
		if rx >= 12 and randf() < 0.5:
			_carve_ellipse(x, iy + 1, rx / 3, maxi(2, ry / 2))


func _determine_solid_block(x: int, y: int) -> int:
	## Solo relleno sólido (sin cuevas ni minerales). Cuevas/ores en post-proceso.
	if x <= 0 or x >= WORLD_WIDTH - 1:
		return BlockType.BEDROCK
	if y >= WORLD_HEIGHT - 3:
		return BlockType.BEDROCK

	var surface_y: int = get_surface_y(x)
	var sb := get_surface_biome(x)

	# Cielo
	if y < surface_y - 1:
		return BlockType.AIR

	# Superficie (césped / arena / nieve)
	if y == surface_y - 1:
		return _surface_top_block(sb)

	var depth_from_surf: int = y - surface_y
	# Grosor de tierra estilo Terraria (capa gruesa irregular, luego piedra)
	var dirt_base: int = 14
	match sb:
		SurfaceBiome.DESERT: dirt_base = 22
		SurfaceBiome.JUNGLE: dirt_base = 18
		SurfaceBiome.SNOW: dirt_base = 10
		SurfaceBiome.OCEAN: dirt_base = 16
		SurfaceBiome.CORRUPTION: dirt_base = 13
		SurfaceBiome.FOREST: dirt_base = 15
	var dirt_var: int = int(noise_dirt.get_noise_2d(float(x) * 0.7, 0.0) * 6.0)
	var dirt_depth: int = clampi(dirt_base + dirt_var, 8, 28)

	if depth_from_surf < dirt_depth:
		return _surface_fill_block(sb, depth_from_surf)

	# Transición tierra/piedra (bolsas de tierra más abajo, como Terraria)
	var stone_blend: float = noise_dirt.get_noise_2d(float(x) * 0.35, float(y) * 0.35)
	if depth_from_surf < dirt_depth + 16 and stone_blend > 0.28:
		return _surface_fill_block(sb, depth_from_surf)

	# Capas profundas
	var depth_biome := _depth_biome_from_surface(depth_from_surf)
	return _base_block(y, depth_biome, sb)


func _depth_biome_from_surface(depth_from_surf: int) -> Biome:
	## Capas relativas a la superficie (mejor que Y absoluto en mundos con colinas).
	if depth_from_surf < 12:
		return Biome.SURFACE
	if depth_from_surf < 55:
		return Biome.SHALLOW_MINES
	if depth_from_surf < 140:
		return Biome.STONE_CAVES
	if depth_from_surf < 220:
		return Biome.ANCIENT_MINES
	return Biome.LAVA_DEPTHS


func _surface_top_block(sb: SurfaceBiome) -> int:
	match sb:
		SurfaceBiome.DESERT, SurfaceBiome.OCEAN:
			return BlockType.SAND
		SurfaceBiome.SNOW:
			return BlockType.SNOW_BLOCK
		SurfaceBiome.JUNGLE:
			return BlockType.JUNGLE_GRASS
		SurfaceBiome.CORRUPTION:
			return BlockType.CORRUPT_GRASS
		_:
			return BlockType.GRASS


func _surface_fill_block(sb: SurfaceBiome, depth_from_surface: int) -> int:
	match sb:
		SurfaceBiome.DESERT, SurfaceBiome.OCEAN:
			if depth_from_surface > 12:
				return BlockType.SANDSTONE if randf() > 0.28 else BlockType.SAND
			return BlockType.SAND
		SurfaceBiome.SNOW:
			if depth_from_surface > 6:
				return BlockType.ICE if randf() > 0.78 else BlockType.DIRT
			return BlockType.SNOW_BLOCK if randf() > 0.3 else BlockType.DIRT
		SurfaceBiome.JUNGLE:
			return BlockType.MUD if randf() > 0.15 else BlockType.DIRT
		SurfaceBiome.CORRUPTION:
			if depth_from_surface > 5:
				return BlockType.CORRUPT_STONE if randf() > 0.5 else BlockType.DIRT
			return BlockType.DIRT
		_:
			# Bosque: tierra limpia en la corteza (poca piedra suelta)
			if depth_from_surface < 10:
				return BlockType.DIRT
			return BlockType.DIRT if randf() > 0.08 else BlockType.STONE


func _is_lava_pool(x: int, y: int) -> bool:
	var v: float = noise_cave2.get_noise_2d(float(x) * 0.55, float(y) * 0.55)
	return v > 0.52


func _base_block(y: int, biome: Biome, sb: SurfaceBiome) -> int:
	# Influencia del bioma de superficie en el subsuelo
	if biome == Biome.SHALLOW_MINES or biome == Biome.SURFACE:
		match sb:
			SurfaceBiome.DESERT:
				return BlockType.SANDSTONE if randf() > 0.35 else BlockType.STONE
			SurfaceBiome.SNOW:
				return BlockType.ICE if randf() > 0.88 else BlockType.STONE
			SurfaceBiome.JUNGLE:
				return BlockType.MUD if randf() > 0.5 else BlockType.STONE
			SurfaceBiome.CORRUPTION:
				return BlockType.CORRUPT_STONE if randf() > 0.4 else BlockType.STONE
			SurfaceBiome.OCEAN:
				return BlockType.SANDSTONE if randf() > 0.55 else BlockType.STONE

	match biome:
		Biome.SURFACE:
			return BlockType.DIRT if randf() > 0.3 else BlockType.STONE
		Biome.SHALLOW_MINES:
			return BlockType.STONE if randf() > 0.22 else BlockType.DIRT
		Biome.STONE_CAVES:
			if sb == SurfaceBiome.CORRUPTION and randf() > 0.5:
				return BlockType.CORRUPT_STONE
			return BlockType.STONE if randf() > 0.38 else BlockType.HARD_STONE
		Biome.ANCIENT_MINES:
			if sb == SurfaceBiome.CORRUPTION and randf() > 0.45:
				return BlockType.CORRUPT_STONE
			return BlockType.HARD_STONE if randf() > 0.32 else BlockType.STONE
		Biome.LAVA_DEPTHS:
			if randf() > 0.55:
				return BlockType.LAVA_STONE
			return BlockType.OBSIDIAN if randf() > 0.7 else BlockType.HARD_STONE
	return BlockType.STONE


func _pick_world_ore_variants() -> void:
	## Cada mundo elige 1 mineral por tier (como Terraria: Copper/Tin, Iron/Lead…).
	var s: int = world_seed if world_seed != 0 else (noise_ore.seed if noise_ore else randi())
	world_ore_t1 = BlockType.TIN if (s % 2 == 0) else BlockType.COPPER
	world_ore_t2 = BlockType.LEAD if ((s / 3) % 2 == 0) else BlockType.IRON
	world_ore_t3 = BlockType.TUNGSTEN if ((s / 7) % 2 == 0) else BlockType.SILVER
	world_ore_t4 = BlockType.PLATINUM if ((s / 11) % 2 == 0) else BlockType.GOLD
	world_ore_evil = BlockType.CRIMTANE if ((s / 13) % 2 == 0) else BlockType.DEMONITE


func _place_ore_veins() -> void:
	## Vetas en racimo (blobs) por profundidad — mucho más Terraria que noise suelto.
	# [ore_type, min_depth, max_depth, count, radius, chance_per_cell]
	var table: Array = [
		[BlockType.COAL, 8, 90, 90, 3, 0.55],
		[world_ore_t1, 6, 70, 70, 3, 0.5],
		[world_ore_t2, 25, 120, 55, 3, 0.48],
		[world_ore_t3, 60, 170, 40, 3, 0.45],
		[world_ore_t4, 100, 220, 28, 2, 0.42],
		[world_ore_evil, 80, 200, 22, 3, 0.4],
		[BlockType.HELLSTONE, 250, 380, 35, 3, 0.5],
	]
	for entry in table:
		var ore_type: int = int(entry[0])
		var dmin: int = int(entry[1])
		var dmax: int = int(entry[2])
		var count: int = int(entry[3])
		var rad: int = int(entry[4])
		var chance: float = float(entry[5])
		# Evil ore más denso bajo corrupción
		for _i in range(count):
			var cx: int = randi_range(8, WORLD_WIDTH - 8)
			var sy: int = get_surface_y(cx)
			var cy: int = sy + randi_range(dmin, dmax)
			if cy >= WORLD_HEIGHT - 8 or cy < 5:
				continue
			if ore_type == world_ore_evil and get_surface_biome(cx) != SurfaceBiome.CORRUPTION and randf() < 0.55:
				continue
			if ore_type == BlockType.HELLSTONE and cy < WORLD_HEIGHT - 70:
				cy = WORLD_HEIGHT - randi_range(20, 55)
			_paint_ore_blob(cx, cy, rad, ore_type, chance)
	# Relleno residual ligero (carbón / t1 cerca de superficie)
	for x in range(2, WORLD_WIDTH - 2, 3):
		var sy: int = get_surface_y(x)
		for y in range(sy + 8, mini(sy + 70, WORLD_HEIGHT - 60), 3):
			var cur: int = world_data[x][y]
			if cur != BlockType.STONE and cur != BlockType.DIRT and cur != BlockType.HARD_STONE:
				continue
			var v: float = noise_ore.get_noise_2d(float(x) * 2.2, float(y) * 2.2)
			if v > 0.64:
				world_data[x][y] = world_ore_t1 if randf() > 0.4 else BlockType.COAL


func _paint_ore_blob(cx: int, cy: int, rad: int, ore_type: int, chance: float) -> void:
	for dx in range(-rad, rad + 1):
		for dy in range(-rad, rad + 1):
			if dx * dx + dy * dy > rad * rad + randi_range(0, 2):
				continue
			if randf() > chance:
				continue
			var x: int = cx + dx
			var y: int = cy + dy
			if x <= 0 or x >= WORLD_WIDTH - 1 or y <= 1 or y >= WORLD_HEIGHT - 4:
				continue
			var b: int = world_data[x][y]
			if b in [BlockType.STONE, BlockType.DIRT, BlockType.HARD_STONE, BlockType.SANDSTONE,
					BlockType.MUD, BlockType.CORRUPT_STONE, BlockType.LAVA_STONE, BlockType.ASH,
					BlockType.ICE, BlockType.SAND]:
				world_data[x][y] = ore_type


func _finalize_surface_and_fluids() -> void:
	## Océanos, lagos, relleno de huecos tontos, césped solo en superficie real.
	_fill_oceans()
	_fill_underground_lakes()
	_fill_tiny_surface_holes()
	_grow_surface_grass()
	_fix_buried_grass()
	_place_spawn_clearing()


func _fill_oceans() -> void:
	## Agua en biomas OCEAN: columna de agua sobre el lecho de arena.
	var water_surface: int = SURFACE_HEIGHT + 6  # nivel del mar mundial
	for x in range(1, WORLD_WIDTH - 1):
		var sb := get_surface_biome(x)
		var sy: int = get_surface_y(x)
		# Solo océano y franjas de playa cercanas
		var near_ocean: bool = sb == SurfaceBiome.OCEAN
		if not near_ocean:
			# Playa: si está cerca de un océano y bajo el nivel del mar
			if sy >= water_surface - 1:
				for dx in [-3, -2, -1, 1, 2, 3]:
					var nx: int = clampi(x + dx, 0, WORLD_WIDTH - 1)
					if get_surface_biome(nx) == SurfaceBiome.OCEAN:
						near_ocean = true
						break
		if not near_ocean:
			continue
		# Nivel de agua local
		var wl: int = mini(water_surface, sy)
		for y in range(0, sy):
			if y >= wl - 1 and world_data[x][y] == BlockType.AIR:
				world_data[x][y] = BlockType.WATER
		# Asegurar lecho de arena bajo el agua
		for y in range(sy - 1, mini(sy + 8, WORLD_HEIGHT - 4)):
			if world_data[x][y] in [BlockType.DIRT, BlockType.GRASS, BlockType.STONE]:
				world_data[x][y] = BlockType.SAND


func _fill_underground_lakes() -> void:
	## Lagos en cuevas: si hay un “bolsillo” de aire con suelo, llenar con agua (o lava profundo).
	for _i in range(18):
		var cx: int = randi_range(20, WORLD_WIDTH - 20)
		var sy: int = get_surface_y(cx)
		var cy: int = sy + randi_range(40, 160)
		if cy >= WORLD_HEIGHT - 65:
			continue
		# Buscar suelo de cueva
		if world_data[cx][cy] != BlockType.AIR:
			continue
		# Medir ancho del bolsillo hacia abajo un poco
		var floor_y: int = cy
		while floor_y < WORLD_HEIGHT - 5 and world_data[cx][floor_y] == BlockType.AIR:
			floor_y += 1
		var depth: int = floor_y - cy
		if depth < 3 or depth > 14:
			continue
		var is_lava: bool = (floor_y - sy) > 150 and randf() < 0.35
		var fill: int = BlockType.LAVA if is_lava else BlockType.WATER
		var rx: int = randi_range(4, 10)
		for dx in range(-rx, rx + 1):
			var x: int = cx + dx
			if x <= 0 or x >= WORLD_WIDTH - 1:
				continue
			# Llenar desde el fondo hacia arriba parcialmente
			var local_floor: int = cy
			while local_floor < WORLD_HEIGHT - 5 and world_data[x][local_floor] == BlockType.AIR:
				local_floor += 1
			var water_top: int = local_floor - randi_range(2, mini(depth, 6))
			for y in range(maxi(cy, water_top), local_floor):
				if world_data[x][y] == BlockType.AIR:
					world_data[x][y] = fill


func _grow_surface_grass() -> void:
	## Césped SOLO si hay aire/agua ARRIBA (techo del tile = superficie real).
	## Nunca por laterales: eso metía franjas verdes dentro de la tierra.
	for x in range(1, WORLD_WIDTH - 1):
		var sb := get_surface_biome(x)
		var sy: int = get_surface_y(x)
		# Solo la capa superior y como máximo 1 tile bajo la línea de suelo
		var y0: int = maxi(1, sy - 2)
		var y1: int = mini(WORLD_HEIGHT - 4, sy + 2)
		for y in range(y0, y1):
			var b: int = world_data[x][y]
			if b != BlockType.DIRT and b != BlockType.MUD and b != BlockType.GRASS \
					and b != BlockType.JUNGLE_GRASS and b != BlockType.CORRUPT_GRASS:
				continue
			var above: int = world_data[x][y - 1]
			if above != BlockType.AIR and above != BlockType.WATER:
				continue
			match sb:
				SurfaceBiome.JUNGLE:
					world_data[x][y] = BlockType.JUNGLE_GRASS if b == BlockType.MUD else BlockType.GRASS
				SurfaceBiome.CORRUPTION:
					world_data[x][y] = BlockType.CORRUPT_GRASS
				SurfaceBiome.DESERT, SurfaceBiome.OCEAN:
					world_data[x][y] = BlockType.SAND
				SurfaceBiome.SNOW:
					world_data[x][y] = BlockType.SNOW_BLOCK
				_:
					world_data[x][y] = BlockType.GRASS


func _fix_buried_grass() -> void:
	## Cualquier césped con bloque sólido encima → tierra (evita “pasto bajo tierra”).
	for x in range(1, WORLD_WIDTH - 1):
		for y in range(2, WORLD_HEIGHT - 3):
			var b: int = world_data[x][y]
			if b != BlockType.GRASS and b != BlockType.JUNGLE_GRASS and b != BlockType.CORRUPT_GRASS:
				continue
			var above: int = world_data[x][y - 1]
			if above == BlockType.AIR or above == BlockType.WATER or above == BlockType.PLATFORM:
				continue
			# Enterrado: volver a tierra / barro / corrupto base
			match b:
				BlockType.JUNGLE_GRASS:
					world_data[x][y] = BlockType.MUD
				BlockType.CORRUPT_GRASS:
					world_data[x][y] = BlockType.DIRT
				_:
					world_data[x][y] = BlockType.DIRT


func _fill_tiny_surface_holes() -> void:
	## Rellena huecos de 1–2 tiles cerca de la superficie (menos “queso suizo”).
	for _pass in range(2):
		for x in range(2, WORLD_WIDTH - 2):
			var sy: int = get_surface_y(x)
			for y in range(sy, mini(sy + 40, WORLD_HEIGHT - 8)):
				if world_data[x][y] != BlockType.AIR:
					continue
				# Contar vecinos sólidos (4-dir)
				var solid_n: int = 0
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nb: int = world_data[x + d.x][y + d.y]
					if nb != BlockType.AIR and nb != BlockType.WATER and nb != BlockType.LAVA \
							and nb != BlockType.PLATFORM:
						solid_n += 1
				# Hueco cerrado o casi: rellenar con tierra/piedra según profundidad
				if solid_n >= 3:
					var depth: int = y - sy
					var fill: int = BlockType.DIRT if depth < 18 else BlockType.STONE
					# Si vecinos son piedra, preferir piedra
					var st: int = 0
					for d2 in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						if world_data[x + d2.x][y + d2.y] in [BlockType.STONE, BlockType.HARD_STONE]:
							st += 1
					if st >= 2:
						fill = BlockType.STONE
					world_data[x][y] = fill


func _place_spawn_clearing() -> void:
	## Zona de spawn limpia: suelo plano de césped, sin islas flotantes ni agua/lava.
	var cx: int = forest_spawn_x
	var sy: int = get_surface_y(cx)
	for dx in range(-14, 15):
		var x: int = cx + dx
		if x <= 0 or x >= WORLD_WIDTH - 1:
			continue
		# Aire limpio sobre la superficie real (incluye hierba de islas del cielo)
		for y in range(0, sy):
			if world_data[x][y] == BlockType.AIR:
				continue
			# Todo sólido o fluido por encima de la corteza → aire
			world_data[x][y] = BlockType.AIR
		# Corteza continua gruesa (evita reaparecer en 1–2 tiles sueltos)
		if sy - 1 > 0:
			world_data[x][sy - 1] = BlockType.GRASS
		for dy in range(0, 12):
			var y2: int = sy + dy
			if y2 >= WORLD_HEIGHT - 3:
				break
			var b: int = world_data[x][y2]
			if b in [BlockType.AIR, BlockType.WATER, BlockType.LAVA, BlockType.PLATFORM]:
				world_data[x][y2] = BlockType.DIRT if dy < 8 else BlockType.STONE
			elif dy == 0 and b in [BlockType.DIRT, BlockType.STONE, BlockType.SAND]:
				# Asegurar top de césped en la meseta
				pass
		if sy - 1 > 0:
			world_data[x][sy - 1] = BlockType.GRASS
		if sy < WORLD_HEIGHT - 3 and world_data[x][sy] in [BlockType.AIR, BlockType.WATER, BlockType.GRASS]:
			world_data[x][sy] = BlockType.DIRT


func _place_meteorite_craters() -> void:
	## 2–4 cráteres de meteorito en superficie (inspirado en Terraria).
	var count: int = 2 + (absi(world_seed) % 3)
	for i in range(count):
		var cx: int = 40 + int(absi(world_seed + i * 9973) % maxi(1, WORLD_WIDTH - 80))
		# Evitar spawn y océanos
		if absi(cx - forest_spawn_x) < 30:
			cx = clampi(cx + 40, 40, WORLD_WIDTH - 40)
		if get_surface_biome(cx) == SurfaceBiome.OCEAN:
			continue
		var sy: int = get_surface_y(cx)
		var r: int = 4 + (i % 3)
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 2):
				if dx * dx + dy * dy > r * r:
					continue
				var tx: int = cx + dx
				var ty: int = sy + dy - 1
				if tx < 1 or tx >= WORLD_WIDTH - 1 or ty < 1 or ty >= WORLD_HEIGHT - 2:
					continue
				if dy < 0:
					world_data[tx][ty] = BlockType.AIR
				elif world_data[tx][ty] not in [BlockType.BEDROCK, BlockType.LAVA, BlockType.WATER]:
					if randf() < 0.6:
						world_data[tx][ty] = BlockType.METEORITE


# ── Decoración de túneles ───────────────────────────────────────────────────

func _decorate_tunnels() -> void:
	# Recorrer todos los tiles pre-cavados: colocar rieles en el suelo
	for tile_vec in pre_dug_cells.keys():
		var tx: int = tile_vec.x
		var ty: int = tile_vec.y
		# ¿Suelo del túnel? (el tile de abajo es sólido)
		if ty + 1 < WORLD_HEIGHT and world_data[tx][ty + 1] != BlockType.AIR:
			if world_data[tx][ty] == BlockType.AIR:
				var biome := get_biome(ty)
				if biome == Biome.SHALLOW_MINES and randf() < 0.40:
					world_data[tx][ty + 1] = BlockType.RAIL
				elif biome == Biome.ANCIENT_MINES and randf() < 0.55:
					world_data[tx][ty + 1] = BlockType.RAIL
		# Soportes de madera verticales cada ~12 tiles horizontales
		var tx_local: int = tx % 12
		if tx_local in [0, 1]:
			var biome := get_biome(ty)
			if biome in [Biome.SHALLOW_MINES, Biome.ANCIENT_MINES]:
				# Solo si el tile tiene techo sólido encima
				if ty > 0 and world_data[tx][ty - 1] != BlockType.AIR and world_data[tx][ty] == BlockType.AIR:
					world_data[tx][ty] = BlockType.WOOD_SUPPORT


# ── Auto-antorchas en túneles ──────────────────────────────────────────────

func _place_auto_torches() -> void:
	# Solo unas pocas antorchas en entradas de mina (el resto: el jugador ilumina)
	var placed: Dictionary = {}
	for tile_vec in pre_dug_cells.keys():
		var tx: int = tile_vec.x
		var ty: int = tile_vec.y
		var sy: int = get_surface_y(tx)
		# Solo cerca de la superficie y muy espaciadas
		if ty > sy + 18:
			continue
		if tx % 42 != 11:
			continue
		if ty + 1 < WORLD_HEIGHT and world_data[tx][ty + 1] not in NON_SOLID:
			if world_data[tx][ty] == BlockType.AIR:
				var key := Vector2i(tx, ty)
				if not placed.has(key):
					placed[key] = true
					place_torch(tile_to_world(key), false)


# ═══════════════════════════════════════════════════════════════════════════════
#  TILEMAP
# ═══════════════════════════════════════════════════════════════════════════════

func _create_tilemap() -> void:
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)

	var block_keys: Array = BLOCK_PROPS.keys()
	var num_types: int = block_keys.size()
	# ── Assets premium (Tiles_*.png) con fallback al atlas / procedural ──
	var premium_ok: bool = _premium_tiles_available()
	var atlas_samples: Dictionary = {} if premium_ok else _load_atlas_samples()

	var img := Image.create(TILE_SIZE * num_types, TILE_SIZE * 16, false, Image.FORMAT_RGBA8)

	for i in range(num_types):
		var btype: int = block_keys[i]
		for v in range(16):
			if premium_ok:
				_paint_premium_tile(img, i, v, btype)
			elif not atlas_samples.is_empty():
				_paint_atlas_tile(img, i, v, btype, atlas_samples)
			else:
				var base_color: Color = BLOCK_PROPS[btype]["color"]
				_paint_tile(img, i, v, base_color, btype)

	var tex := ImageTexture.create_from_image(img)

	var source := TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	for i in range(num_types):
		for v in range(16):
			source.create_tile(Vector2i(i, v))

	tile_source_id = tileset.add_source(source)

	# ── Física: sólidos (bit 1) + plataformas one-way (bit 8) ──
	tileset.add_physics_layer()  # 0 = sólidos
	tileset.set_physics_layer_collision_layer(PHYS_LAYER_SOLID, COLLISION_BIT_SOLID)
	tileset.add_physics_layer()  # 1 = plataformas
	tileset.set_physics_layer_collision_layer(PHYS_LAYER_PLATFORM, COLLISION_BIT_PLATFORM)

	# ── Oclusión ──
	tileset.add_occlusion_layer()

	var half: float = TILE_SIZE / 2.0
	var square := PackedVector2Array([
		Vector2(-half, -half), Vector2(half, -half),
		Vector2(half, half),   Vector2(-half, half),
	])
	# Franja superior ~6px para plataformas (one-way hacia arriba)
	var plat_h: float = 6.0
	var platform_poly := PackedVector2Array([
		Vector2(-half, -half),
		Vector2(half, -half),
		Vector2(half, -half + plat_h),
		Vector2(-half, -half + plat_h),
	])

	for i in range(num_types):
		var btype: int = block_keys[i]
		for v in range(16):
			var td: TileData = source.get_tile_data(Vector2i(i, v), 0)
			if btype == BlockType.PLATFORM:
				td.add_collision_polygon(PHYS_LAYER_PLATFORM)
				td.set_collision_polygon_points(PHYS_LAYER_PLATFORM, 0, platform_poly)
				td.set_collision_polygon_one_way(PHYS_LAYER_PLATFORM, 0, true)
				td.set_collision_polygon_one_way_margin(PHYS_LAYER_PLATFORM, 0, 2.0)
			elif btype not in [BlockType.LAVA, BlockType.WATER]:
				td.add_collision_polygon(PHYS_LAYER_SOLID)
				td.set_collision_polygon_points(PHYS_LAYER_SOLID, 0, square)
			# Oclusión: plataformas no tapan la luz; rieles/fluidos tampoco
			if btype not in [BlockType.RAIL, BlockType.LAVA, BlockType.WATER, BlockType.PLATFORM]:
				var occ := OccluderPolygon2D.new()
				occ.polygon = square
				td.set_occluder(0, occ)

	tile_map_layer = TileMapLayer.new()
	tile_map_layer.tile_set = tileset
	tile_map_layer.name = "TerrainLayer"
	add_child(tile_map_layer)


func _premium_tiles_available() -> bool:
	## ¿Existe el pack premium (PNG, raw web, o import)?
	return PremiumCatalog.premium_tiles_ready()


func _paint_premium_tile(img: Image, index: int, v: int, btype: int) -> void:
	## Pinta tile 32×32 con celdas sólidas del pack + césped/lava/plataformas.
	var cell: Image = PremiumCatalog.build_block_tile(btype, v)
	if cell == null:
		_paint_tile(img, index, v, BLOCK_PROPS[btype]["color"], btype)
		return
	var ox: int = index * TILE_SIZE
	var oy: int = v * TILE_SIZE
	img.blit_rect(cell, Rect2i(0, 0, mini(TILE_SIZE, cell.get_width()), mini(TILE_SIZE, cell.get_height())), Vector2i(ox, oy))


func _tint_image(img: Image, tint: Color) -> void:
	for x in range(img.get_width()):
		for y in range(img.get_height()):
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.05:
				continue
			img.set_pixel(x, y, Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, c.a))


func _paint_tile(img: Image, index: int, v: int, base: Color, btype: int) -> void:
	var ox: int = index * TILE_SIZE
	var oy: int = v * TILE_SIZE
	for x in range(TILE_SIZE):
		for y in range(TILE_SIZE):
			var nv: float = randf_range(-0.04, 0.04)
			if x == 0 or y == 0:
				nv -= 0.07
			elif x == TILE_SIZE - 1 or y == TILE_SIZE - 1:
				nv -= 0.11
			elif x == 1 or y == 1:
				nv += 0.03
			if randi() % 7 == 0:
				nv += randf_range(-0.06, 0.06)

			var c := Color(
				clampf(base.r + nv, 0.0, 1.0),
				clampf(base.g + nv, 0.0, 1.0),
				clampf(base.b + nv, 0.0, 1.0),
				1.0,
			)

			# Efecto de brillo animado para la lava (estático en el atlas)
			if btype == BlockType.LAVA:
				var glow: float = 0.2 * sin(float(x + y) * 0.4)
				c = Color(clampf(c.r + glow + 0.1, 0.0, 1.0), clampf(c.g + glow * 0.3, 0.0, 1.0), c.b, 1.0)

			# Agua: tono azul con ondas sutiles
			if btype == BlockType.WATER:
				var wave: float = 0.08 * sin(float(x) * 0.5 + float(y) * 0.3)
				c = Color(
					clampf(0.15 + wave, 0.0, 1.0),
					clampf(0.40 + wave * 0.5, 0.0, 1.0),
					clampf(0.80 + wave, 0.0, 1.0),
					0.75
				)

			# Rieles: patrón de rayas
			if btype == BlockType.RAIL:
				if x % 4 == 0 or x % 4 == 1:
					c = c.darkened(0.25)

			# Soporte de madera: veta de madera
			if btype == BlockType.WOOD_SUPPORT:
				if y % 5 == 0:
					c = c.darkened(0.20)

			# Plataforma: solo franja superior (resto transparente)
			if btype == BlockType.PLATFORM:
				if y < 8:
					var wood := Color(0.52, 0.34, 0.16)
					if y == 0:
						wood = wood.lightened(0.15)
					elif y >= 6:
						wood = wood.darkened(0.25)
					if x % 6 == 0:
						wood = wood.darkened(0.12)
					c = wood
				else:
					c = Color(0, 0, 0, 0)

			# Oro: brillos dorados extra
			if btype == BlockType.GOLD:
				if (x + y) % 3 == 0:
					c = c.lightened(0.15)

			img.set_pixel(ox + x, oy + y, c)


# ═══════════════════════════════════════════════════════════════════════════════
#  ATLAS — Carga y pintura de tiles desde Atlas.png
# ═══════════════════════════════════════════════════════════════════════════════

func _load_atlas_samples() -> Dictionary:
	var samples: Dictionary = {}
	var atlas_img := _load_atlas_image()
	if atlas_img == null:
		return samples

	for key: String in ATLAS_REGIONS:
		var region: Rect2i = ATLAS_REGIONS[key]
		var sample := _extract_tile_sample(atlas_img, region, true)
		if sample:
			samples[key] = sample

	return samples


func _load_atlas_image() -> Image:
	var atlas_img: Image = null
	var atlas_res = load(ATLAS_PATH)
	if atlas_res is Texture2D:
		atlas_img = atlas_res.get_image()
		if atlas_img and atlas_img.is_compressed():
			atlas_img.decompress()
	if atlas_img == null:
		atlas_img = Image.new()
		if atlas_img.load(ATLAS_PATH) != OK:
			# Fallback al pack en Desktop
			var fallback := "C:/Users/wilia/Desktop/World Atlas/Assets/Atlas.png"
			if atlas_img.load(fallback) != OK:
				push_warning("WorldMap: no se pudo cargar World Atlas")
				return null
	atlas_img.convert(Image.FORMAT_RGBA8)
	return atlas_img


func _extract_tile_sample(atlas_img: Image, region: Rect2i, force_opaque: bool) -> Image:
	var rx := clampi(region.position.x, 0, atlas_img.get_width() - 1)
	var ry := clampi(region.position.y, 0, atlas_img.get_height() - 1)
	var rw := mini(region.size.x, atlas_img.get_width() - rx)
	var rh := mini(region.size.y, atlas_img.get_height() - ry)
	if rw <= 0 or rh <= 0:
		return null

	var cropped := atlas_img.get_region(Rect2i(rx, ry, rw, rh))
	# Centrar el sprite en un canvas cuadrado antes de escalar (evita estirar mal)
	var side: int = maxi(rw, rh)
	var square := Image.create(side, side, false, Image.FORMAT_RGBA8)
	square.fill(Color(0, 0, 0, 0))
	var ox: int = (side - rw) / 2
	var oy: int = (side - rh) / 2
	square.blit_rect(cropped, Rect2i(0, 0, rw, rh), Vector2i(ox, oy))
	square.resize(TILE_SIZE, TILE_SIZE, Image.INTERPOLATE_NEAREST)

	if force_opaque:
		_fill_transparent_with_body_color(square)
	return square


func _fill_transparent_with_body_color(img: Image) -> void:
	## Rellena huecos transparentes con el color promedio del sprite (no marrón genérico).
	var sum: Color = Color(0, 0, 0, 0)
	var count: int = 0
	for x in range(img.get_width()):
		for y in range(img.get_height()):
			var c: Color = img.get_pixel(x, y)
			if c.a >= 0.45:
				sum += Color(c.r, c.g, c.b, 1.0)
				count += 1
	var fill: Color = Color(0.42, 0.30, 0.18, 1.0)
	if count > 0:
		fill = Color(sum.r / float(count), sum.g / float(count), sum.b / float(count), 1.0)

	# Primero: dilatar colores opacos hacia huecos cercanos (mejor que fill plano)
	for _pass in range(6):
		var changed: bool = false
		var snapshot: Image = img.duplicate()
		for x in range(img.get_width()):
			for y in range(img.get_height()):
				if snapshot.get_pixel(x, y).a >= 0.45:
					continue
				var found: Color = Color(0, 0, 0, 0)
				var n: int = 0
				for dx in range(-1, 2):
					for dy in range(-1, 2):
						var nx: int = x + dx
						var ny: int = y + dy
						if nx < 0 or ny < 0 or nx >= img.get_width() or ny >= img.get_height():
							continue
						var nc: Color = snapshot.get_pixel(nx, ny)
						if nc.a >= 0.45:
							found += Color(nc.r, nc.g, nc.b, 1.0)
							n += 1
				if n > 0:
					img.set_pixel(x, y, Color(found.r / float(n), found.g / float(n), found.b / float(n), 1.0))
					changed = true
		if not changed:
			break

	# Lo que quede vacío → color del cuerpo
	for x in range(img.get_width()):
		for y in range(img.get_height()):
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.45:
				img.set_pixel(x, y, fill)
			else:
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))


func _sample_or(samples: Dictionary, keys: Array, fallback_key: String = "") -> Image:
	for k in keys:
		if samples.has(k):
			var sample: Image = samples[k] as Image
			if sample:
				return sample.duplicate()
	if fallback_key != "" and samples.has(fallback_key):
		var fallback: Image = samples[fallback_key] as Image
		if fallback:
			return fallback.duplicate()
	return null


func _paint_atlas_tile(img: Image, index: int, v: int, btype: int, samples: Dictionary) -> void:
	var ox: int = index * TILE_SIZE
	var oy: int = v * TILE_SIZE
	var tile_img: Image = null
	var variant: int = (index * 7 + v * 3) % 3

	match btype:
		BlockType.DIRT:
			# Variedad de tierra del World Atlas
			var dirt_keys := ["earth_1", "earth_2", "earth_3"]
			tile_img = _sample_or(samples, [dirt_keys[variant], "earth_1", "earth_2"])
		BlockType.GRASS:
			tile_img = _sample_or(samples, ["earth_1", "earth_2"])
			if tile_img and (v & 1) == 0:
				_apply_foliage_cap(tile_img, samples, "forest", variant)
		BlockType.STONE:
			var stone_keys := ["stone_1", "stone_2", "stone_dark"]
			tile_img = _sample_or(samples, [stone_keys[variant], "stone_1"])
		BlockType.HARD_STONE:
			tile_img = _sample_or(samples, ["stone_dark", "stone_darker", "stone_2"])
		BlockType.COAL:
			tile_img = _sample_or(samples, ["stone_2", "stone_dark"])
			if tile_img:
				_add_mineral_spots(tile_img, Color(0.08, 0.06, 0.10), 10)
		BlockType.IRON:
			tile_img = _sample_or(samples, ["stone_1", "stone_2"])
			if tile_img:
				_add_mineral_spots(tile_img, Color(0.72, 0.55, 0.42), 7)
		BlockType.COPPER:
			tile_img = _sample_or(samples, ["stone_1", "stone_2"])
			if tile_img:
				_add_mineral_spots(tile_img, Color(0.80, 0.50, 0.25), 7)
		BlockType.GOLD:
			tile_img = _sample_or(samples, ["stone_2", "stone_1"])
			if tile_img:
				_add_mineral_spots(tile_img, Color(0.95, 0.82, 0.15), 6)
				_add_sparkle_dots(tile_img, Color(1.0, 0.98, 0.80), 4)
		BlockType.TIN:
			tile_img = _sample_or(samples, ["stone_1", "stone_2"])
			if tile_img:
				_add_mineral_spots(tile_img, Color(0.72, 0.74, 0.68), 7)
		BlockType.LEAD:
			tile_img = _sample_or(samples, ["stone_2", "stone_dark"])
			if tile_img:
				_add_mineral_spots(tile_img, Color(0.42, 0.45, 0.55), 7)
		BlockType.SILVER:
			tile_img = _sample_or(samples, ["stone_1", "stone_2"])
			if tile_img:
				_add_mineral_spots(tile_img, Color(0.88, 0.90, 0.95), 6)
				_add_sparkle_dots(tile_img, Color(0.95, 0.97, 1.0), 3)
		BlockType.TUNGSTEN:
			tile_img = _sample_or(samples, ["stone_2", "stone_dark"])
			if tile_img:
				_add_mineral_spots(tile_img, Color(0.50, 0.72, 0.50), 6)
		BlockType.PLATINUM:
			tile_img = _sample_or(samples, ["stone_1", "stone_2"])
			if tile_img:
				_add_mineral_spots(tile_img, Color(0.65, 0.80, 0.95), 6)
				_add_sparkle_dots(tile_img, Color(0.85, 0.95, 1.0), 4)
		BlockType.DEMONITE:
			tile_img = _sample_or(samples, ["stone_dark", "stone_darker"])
			if tile_img:
				_add_mineral_spots(tile_img, Color(0.50, 0.22, 0.80), 8)
				_add_sparkle_dots(tile_img, Color(0.70, 0.40, 1.0), 3)
		BlockType.CRIMTANE:
			tile_img = _sample_or(samples, ["stone_dark", "stone_2"])
			if tile_img:
				_add_mineral_spots(tile_img, Color(0.90, 0.15, 0.20), 8)
				_add_sparkle_dots(tile_img, Color(1.0, 0.40, 0.35), 3)
		BlockType.METEORITE:
			tile_img = _sample_or(samples, ["stone_darker", "stone_black"])
			if tile_img:
				_tint_tile(tile_img, Color(0.55, 0.32, 0.25))
				_add_mineral_spots(tile_img, Color(0.90, 0.45, 0.20), 5)
		BlockType.HELLSTONE:
			tile_img = _sample_or(samples, ["stone_darker", "stone_black"])
			if tile_img:
				_tint_tile(tile_img, Color(0.45, 0.15, 0.08))
				_add_mineral_spots(tile_img, Color(1.0, 0.40, 0.05), 8)
				_add_sparkle_dots(tile_img, Color(1.0, 0.75, 0.20), 3)
		BlockType.ASH:
			tile_img = _sample_or(samples, ["earth_3", "stone_dark"])
			if tile_img:
				_tint_tile(tile_img, Color(0.35, 0.32, 0.30))
		BlockType.WOOD_SUPPORT:
			var wood_keys := ["wood_1", "wood_2", "wood_3"]
			tile_img = _sample_or(samples, [wood_keys[variant], "wood_1", "plank_1"])
		BlockType.PLATFORM:
			tile_img = _make_platform_tile(samples)
		BlockType.RAIL:
			tile_img = _sample_or(samples, ["plank_1", "plank_2", "wood_1"])
			if tile_img:
				_add_rail_overlay(tile_img)
		BlockType.BEDROCK:
			tile_img = _sample_or(samples, ["stone_black", "stone_darker"])
			if tile_img:
				_tint_tile(tile_img, Color(0.22, 0.20, 0.18))
		BlockType.LAVA:
			var base_color: Color = BLOCK_PROPS[btype]["color"]
			_paint_tile(img, index, v, base_color, btype)
			return
		BlockType.LAVA_STONE:
			tile_img = _sample_or(samples, ["stone_darker", "stone_black", "stone_dark"])
			if tile_img:
				_tint_tile(tile_img, Color(0.95, 0.50, 0.32))
		BlockType.OBSIDIAN:
			tile_img = _sample_or(samples, ["stone_black", "stone_darker"])
			if tile_img:
				_tint_tile(tile_img, Color(0.50, 0.28, 0.60))
		BlockType.SAND:
			# Tierra clara + tinte arena / arbusto amarillo
			tile_img = _sample_or(samples, ["earth_2", "earth_1", "bush_yellow_1"])
			if tile_img:
				_tint_tile(tile_img, Color(1.12, 1.02, 0.62))
		BlockType.SANDSTONE:
			tile_img = _sample_or(samples, ["earth_1", "earth_2", "stone_1"])
			if tile_img:
				_tint_tile(tile_img, Color(1.05, 0.88, 0.50))
		BlockType.SNOW_BLOCK:
			tile_img = _sample_or(samples, ["stone_1", "wood_birch_1", "stone_2"])
			if tile_img:
				_tint_tile(tile_img, Color(1.18, 1.18, 1.28))
				if (v & 1) == 0:
					_add_snow_overlay(tile_img)
		BlockType.ICE:
			tile_img = _sample_or(samples, ["stone_2", "wood_birch_1", "stone_1"])
			if tile_img:
				_tint_tile(tile_img, Color(0.55, 0.95, 1.25))
		BlockType.MUD:
			tile_img = _sample_or(samples, ["earth_3", "earth_1"])
			if tile_img:
				_tint_tile(tile_img, Color(0.50, 0.68, 0.38))
		BlockType.JUNGLE_GRASS:
			tile_img = _sample_or(samples, ["earth_3", "earth_1"])
			if tile_img:
				_tint_tile(tile_img, Color(0.50, 0.85, 0.38))
				if (v & 1) == 0:
					_apply_foliage_cap(tile_img, samples, "jungle", variant)
		BlockType.CORRUPT_GRASS:
			tile_img = _sample_or(samples, ["earth_1", "earth_3"])
			if tile_img:
				_tint_tile(tile_img, Color(0.65, 0.38, 0.85))
				if (v & 1) == 0:
					_apply_foliage_cap(tile_img, samples, "corrupt", variant)
		BlockType.CORRUPT_STONE:
			tile_img = _sample_or(samples, ["stone_dark", "stone_darker"])
			if tile_img:
				_tint_tile(tile_img, Color(0.78, 0.42, 0.95))
		BlockType.WATER:
			var base_color: Color = BLOCK_PROPS[btype]["color"]
			_paint_tile(img, index, v, base_color, btype)
			return
		_:
			var base_color: Color = BLOCK_PROPS[btype]["color"]
			_paint_tile(img, index, v, base_color, btype)
			return

	if tile_img:
		if btype != BlockType.PLATFORM:
			_add_dynamic_tile_border(tile_img, v)
			_add_subtle_noise(tile_img)
		img.blit_rect(tile_img, Rect2i(0, 0, TILE_SIZE, TILE_SIZE), Vector2i(ox, oy))


func _apply_foliage_cap(base: Image, samples: Dictionary, style: String, variant: int) -> void:
	## Superpone follaje real del Atlas en la parte superior del tile de tierra.
	var foliage_keys: Array
	match style:
		"jungle":
			foliage_keys = ["foliage_dark", "foliage_3", "foliage_mid_2", "foliage_2"]
		"corrupt":
			foliage_keys = ["foliage_dark", "foliage_3", "foliage_mid_1"]
		"desert":
			foliage_keys = ["bush_yellow_1", "bush_yellow_2", "foliage_bright"]
		_:
			foliage_keys = ["foliage_1", "foliage_2", "foliage_bright", "foliage_mid_2", "foliage_small_1"]

	var key: String = foliage_keys[variant % foliage_keys.size()]
	var foliage: Image = _sample_or(samples, [key] + foliage_keys)
	if foliage == null:
		_add_grass_overlay(base)
		return

	var top_h: int = 12
	for x in range(TILE_SIZE):
		for y in range(top_h):
			var f: Color = foliage.get_pixel(x, y)
			if f.a < 0.25:
				# Tomar también de la zona media del follaje
				f = foliage.get_pixel(x, clampi(y + 8, 0, TILE_SIZE - 1))
			if f.a < 0.20:
				continue
			var b: Color = base.get_pixel(x, y)
			var edge: float = 1.0 - float(y) / float(top_h)
			var blend: float = clampf(edge * 0.92 * f.a + 0.15, 0.0, 0.95)
			var leaf: Color = Color(f.r, f.g, f.b, 1.0)
			if style == "corrupt":
				leaf = leaf.lerp(Color(0.55, 0.20, 0.70), 0.55)
			elif style == "jungle":
				leaf = leaf.lerp(Color(0.10, 0.45, 0.15), 0.25)
			base.set_pixel(x, y, b.lerp(leaf, blend))

	# Briznas extra en el borde superior
	for x in range(TILE_SIZE):
		if (x + variant) % 3 == 0:
			var tip: Color = base.get_pixel(x, 0)
			base.set_pixel(x, 0, tip.lightened(0.08))


# ─── Overlays para tiles ─────────────────────────────────────────────────────

func _add_grass_overlay(img: Image) -> void:
	_add_grass_overlay_colored(img, Color(0.28, 0.52, 0.16))


func _add_grass_overlay_colored(img: Image, grass_base: Color) -> void:
	for x in range(TILE_SIZE):
		for y in range(0, 8):
			var existing := img.get_pixel(x, y)
			var blend: float = 1.0 - float(y) / 8.0
			var grass_c := Color(
				grass_base.r,
				clampf(grass_base.g + randf_range(-0.05, 0.05), 0.0, 1.0),
				grass_base.b
			)
			img.set_pixel(x, y, existing.lerp(grass_c, blend * 0.85))
		if randi() % 3 == 0:
			var blade_h := randi_range(1, 4)
			for by in range(blade_h):
				img.set_pixel(x, by, grass_base.darkened(0.1))


func _add_snow_overlay(img: Image) -> void:
	for x in range(TILE_SIZE):
		for y in range(0, 6):
			var existing := img.get_pixel(x, y)
			var blend: float = 1.0 - float(y) / 6.0
			img.set_pixel(x, y, existing.lerp(Color(0.95, 0.97, 1.0), blend * 0.9))


func _make_platform_tile(samples: Dictionary) -> Image:
	## Tabla delgada en la parte superior del tile (resto transparente)
	var tile_img := Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	tile_img.fill(Color(0, 0, 0, 0))
	var wood_src: Image = null
	if samples.has("plank_1"):
		wood_src = samples["plank_1"]
	elif samples.has("wood_1"):
		wood_src = samples["wood_1"]
	for x in range(TILE_SIZE):
		for y in range(0, 8):
			var c: Color
			if wood_src:
				c = wood_src.get_pixel(x, mini(y + 4, TILE_SIZE - 1))
				c = c.lerp(Color(0.55, 0.36, 0.16), 0.25)
			else:
				c = Color(0.52, 0.34, 0.16)
			if y == 0:
				c = c.lightened(0.12)
			elif y >= 6:
				c = c.darkened(0.2)
			if x % 7 == 0:
				c = c.darkened(0.1)
			c.a = 1.0
			tile_img.set_pixel(x, y, c)
	return tile_img


func _add_mineral_spots(img: Image, color: Color, count: int) -> void:
	for _i in range(count):
		var cx := randi_range(3, TILE_SIZE - 4)
		var cy := randi_range(3, TILE_SIZE - 4)
		var spot_size := randi_range(1, 2)
		for dx in range(-spot_size, spot_size + 1):
			for dy in range(-spot_size, spot_size + 1):
				var px := cx + dx
				var py := cy + dy
				if px >= 0 and px < TILE_SIZE and py >= 0 and py < TILE_SIZE:
					var blend := randf_range(0.55, 0.85)
					var existing := img.get_pixel(px, py)
					img.set_pixel(px, py, existing.lerp(color, blend))


func _add_sparkle_dots(img: Image, color: Color, count: int) -> void:
	for _i in range(count):
		var x := randi_range(2, TILE_SIZE - 3)
		var y := randi_range(2, TILE_SIZE - 3)
		img.set_pixel(x, y, color)
		# Cruz pequeña de brillo
		if x > 0:
			var c := img.get_pixel(x - 1, y)
			img.set_pixel(x - 1, y, c.lerp(color, 0.4))
		if x < TILE_SIZE - 1:
			var c := img.get_pixel(x + 1, y)
			img.set_pixel(x + 1, y, c.lerp(color, 0.4))


func _add_rail_overlay(img: Image) -> void:
	# Rayas metálicas horizontales sobre las tablas
	for x in range(TILE_SIZE):
		for y_off in [TILE_SIZE / 3, TILE_SIZE * 2 / 3]:
			for dy in range(-1, 1):
				var py: int = y_off + dy
				if py >= 0 and py < TILE_SIZE:
					var c := img.get_pixel(x, py)
					img.set_pixel(x, py, c.lerp(Color(0.55, 0.52, 0.50), 0.6))
	# Remaches cada ciertos píxeles
	for rx in range(4, TILE_SIZE - 2, 8):
		for y_off in [TILE_SIZE / 3, TILE_SIZE * 2 / 3]:
			img.set_pixel(rx, y_off, Color(0.68, 0.65, 0.60))


func _tint_tile(img: Image, tint: Color) -> void:
	## Tinte suave que conserva la textura del World Atlas
	for x in range(TILE_SIZE):
		for y in range(TILE_SIZE):
			var c := img.get_pixel(x, y)
			if c.a < 0.1:
				continue
			# Mezcla: 55% color original * tinte, 45% lerp al tinte
			var mul := Color(
				clampf(c.r * tint.r * 1.35, 0.0, 1.0),
				clampf(c.g * tint.g * 1.35, 0.0, 1.0),
				clampf(c.b * tint.b * 1.35, 0.0, 1.0),
				c.a
			)
			img.set_pixel(x, y, c.lerp(mul, 0.75))


func _add_dynamic_tile_border(img: Image, bitmask: int) -> void:
	# Oscurecer solo los bordes opacos que dan hacia el AIRE
	for i in range(TILE_SIZE):
		if (bitmask & 1) == 0:
			var c1 := img.get_pixel(i, 0)
			if c1.a >= 0.5:
				img.set_pixel(i, 0, c1.darkened(0.08))
		if (bitmask & 2) == 0:
			var c2 := img.get_pixel(TILE_SIZE - 1, i)
			if c2.a >= 0.5:
				img.set_pixel(TILE_SIZE - 1, i, c2.darkened(0.12))
		if (bitmask & 4) == 0:
			var c3 := img.get_pixel(i, TILE_SIZE - 1)
			if c3.a >= 0.5:
				img.set_pixel(i, TILE_SIZE - 1, c3.darkened(0.10))
		if (bitmask & 8) == 0:
			var c4 := img.get_pixel(0, i)
			if c4.a >= 0.5:
				img.set_pixel(0, i, c4.darkened(0.08))


func _add_subtle_noise(img: Image) -> void:
	for x in range(TILE_SIZE):
		for y in range(TILE_SIZE):
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			if randi() % 4 == 0:
				var v := randf_range(-0.025, 0.025)
				img.set_pixel(x, y, Color(
					clampf(c.r + v, 0.0, 1.0),
					clampf(c.g + v, 0.0, 1.0),
					clampf(c.b + v, 0.0, 1.0),
					c.a
				))


func _apply_world_to_tilemap() -> void:
	var block_keys: Array = BLOCK_PROPS.keys()
	for x in range(WORLD_WIDTH):
		for y in range(WORLD_HEIGHT):
			var block: int = world_data[x][y]
			if block == BlockType.AIR:
				continue
			var atlas_idx: int = block_keys.find(block)
			if atlas_idx >= 0:
				var v: int = _compute_autotile_bitmask(x, y)
				tile_map_layer.set_cell(Vector2i(x, y), tile_source_id, Vector2i(atlas_idx, v))


# ═══════════════════════════════════════════════════════════════════════════════
#  INTERACCIÓN CON BLOQUES
# ═══════════════════════════════════════════════════════════════════════════════

func get_block_at(tile_pos: Vector2i) -> int:
	if tile_pos.x < 0 or tile_pos.x >= WORLD_WIDTH or tile_pos.y < 0 or tile_pos.y >= WORLD_HEIGHT:
		return BlockType.BEDROCK
	return world_data[tile_pos.x][tile_pos.y]


func get_block_tool(block: int) -> String:
	if BLOCK_PROPS.has(block) and BLOCK_PROPS[block].has("tool"):
		return str(BLOCK_PROPS[block]["tool"])
	return "pickaxe"


func damage_block(tile_pos: Vector2i, damage: int) -> bool:
	var block: int = get_block_at(tile_pos)
	if block == BlockType.AIR or block in UNMINEBLE:
		return false
	if damage <= 0:
		return false

	if not block_health.has(tile_pos):
		block_health[tile_pos] = BLOCK_PROPS[block]["hardness"]

	block_health[tile_pos] -= damage
	var pct := get_block_damage_pct(tile_pos)
	_update_crack_visual(tile_pos, pct)
	block_damaged.emit(tile_pos, pct)

	if block_health[tile_pos] <= 0:
		# Moralidad: destruir soportes de madera histórica
		if block == BlockType.WOOD_SUPPORT:
			GameManager.on_support_destroyed()
		_break_block(tile_pos, block)
		return true
	return false


func explode_at(world_pos: Vector2, radius_tiles: float = 2.6, power: int = 24) -> int:
	## Explosión de dinamita: rompe roca en área. No toca bedrock/lava.
	var center: Vector2i = world_to_tile(world_pos)
	var r: int = int(ceil(radius_tiles))
	var broken: int = 0
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			var dist: float = Vector2(float(dx), float(dy)).length()
			if dist > radius_tiles + 0.15:
				continue
			var tp := Vector2i(center.x + dx, center.y + dy)
			var b: int = get_block_at(tp)
			if b == BlockType.AIR or b in UNMINEBLE:
				continue
			# Más cerca = más potencia
			var dmg: int = int(float(power) * (1.0 - dist / (radius_tiles + 0.5)))
			dmg = maxi(dmg, int(power * 0.35))
			if damage_block(tp, dmg):
				broken += 1
	return broken


func get_block_damage_pct(tile_pos: Vector2i) -> float:
	var block: int = get_block_at(tile_pos)
	if block == BlockType.AIR or not block_health.has(tile_pos):
		return 0.0
	var max_h: int = BLOCK_PROPS[block]["hardness"]
	return 1.0 - (float(block_health[tile_pos]) / float(max_h))


# ─── Construcción / colocación ───────────────────────────────────────────────

func can_place_block(tile_pos: Vector2i, avoid_rect: Rect2 = Rect2(), block_type: int = -1) -> bool:
	if tile_pos.x <= 0 or tile_pos.x >= WORLD_WIDTH - 1:
		return false
	if tile_pos.y < 0 or tile_pos.y >= WORLD_HEIGHT - 3:
		return false
	var current: int = get_block_at(tile_pos)
	if current != BlockType.AIR:
		return false
	# Colisión con el jugador
	if avoid_rect.size != Vector2.ZERO:
		if block_type == BlockType.PLATFORM:
			# Solo la franja superior (~8px) cuenta: se puede colocar “a los pies”
			var plat_rect := Rect2(
				Vector2(tile_pos) * TILE_SIZE,
				Vector2(TILE_SIZE, 10)
			)
			if plat_rect.intersects(avoid_rect):
				return false
		else:
			var tile_rect := Rect2(
				Vector2(tile_pos) * TILE_SIZE,
				Vector2(TILE_SIZE, TILE_SIZE)
			)
			if tile_rect.intersects(avoid_rect):
				return false
	return true


func place_block(tile_pos: Vector2i, block_type: int, avoid_rect: Rect2 = Rect2()) -> bool:
	if block_type < 0 or not BLOCK_PROPS.has(block_type):
		return false
	# No permitir colocar fluidos / indestructibles
	if block_type in [BlockType.BEDROCK, BlockType.LAVA, BlockType.WATER]:
		return false  # WATER legacy: no colocable
	if not can_place_block(tile_pos, avoid_rect, block_type):
		return false

	world_data[tile_pos.x][tile_pos.y] = block_type
	block_health.erase(tile_pos)
	_clear_crack_visual(tile_pos)
	_set_tile_visual(tile_pos)
	_refresh_neighbor_autotiles(tile_pos)
	return true


func is_platform_block(block_type: int) -> bool:
	return block_type == BlockType.PLATFORM


func is_platform_at_world_pos(world_pos: Vector2) -> bool:
	return get_block_at(world_to_tile(world_pos)) == BlockType.PLATFORM


func _set_tile_visual(tile_pos: Vector2i) -> void:
	if not tile_map_layer:
		return
	var block: int = get_block_at(tile_pos)
	if block == BlockType.AIR:
		tile_map_layer.erase_cell(tile_pos)
		return
	var block_keys: Array = BLOCK_PROPS.keys()
	var atlas_idx: int = block_keys.find(block)
	if atlas_idx < 0:
		return
	var v: int = _compute_autotile_bitmask(tile_pos.x, tile_pos.y)
	tile_map_layer.set_cell(tile_pos, tile_source_id, Vector2i(atlas_idx, v))


func _break_block(tile_pos: Vector2i, block_type: int) -> void:
	world_data[tile_pos.x][tile_pos.y] = BlockType.AIR
	tile_map_layer.erase_cell(tile_pos)
	block_health.erase(tile_pos)
	_clear_crack_visual(tile_pos)

	# Actualizar bordes de vecinos (autotile) para que no queden costuras feas
	_refresh_neighbor_autotiles(tile_pos)

	var drop: String = BLOCK_PROPS[block_type]["drop"]
	var world_pos := Vector2(tile_pos) * TILE_SIZE + Vector2(TILE_SIZE / 2.0, TILE_SIZE / 2.0)
	if drop != "":
		var amount: int = 1
		if block_type in [BlockType.GOLD, BlockType.PLATINUM]:
			amount = randi_range(1, 3)
			GameManager.gold_collected.emit(amount)
		elif block_type in [BlockType.HELLSTONE, BlockType.DEMONITE, BlockType.CRIMTANE, BlockType.METEORITE]:
			amount = randi_range(1, 2)
		GameManager.add_to_inventory(drop, amount)
		GameFX.spawn_item_drop_popup(self, world_pos + Vector2(0, -8), drop, amount)
		# Gemas raras al minar piedra (estilo Terraria)
		if block_type in [BlockType.STONE, BlockType.HARD_STONE] and randf() < 0.035:
			var gems := ["amatista", "topacio", "zafiro", "esmeralda", "rubi", "diamante"]
			var gem: String = gems[randi() % gems.size()]
			GameManager.add_to_inventory(gem, 1)
			GameFX.spawn_item_drop_popup(self, world_pos + Vector2(randf_range(-10, 10), -20), gem, 1)

	# Partículas al romper
	var col: Color = BLOCK_PROPS[block_type]["color"] if BLOCK_PROPS.has(block_type) else Color(0.5, 0.5, 0.5)
	GameFX.spawn_block_break_burst(self, world_pos, col)

	block_broken.emit(block_type, world_pos, tile_pos)


func _refresh_neighbor_autotiles(center: Vector2i) -> void:
	var block_keys: Array = BLOCK_PROPS.keys()
	var neighbors := [
		center,
		center + Vector2i(0, -1), center + Vector2i(0, 1),
		center + Vector2i(-1, 0), center + Vector2i(1, 0),
		center + Vector2i(-1, -1), center + Vector2i(1, -1),
		center + Vector2i(-1, 1), center + Vector2i(1, 1),
	]
	for tp: Vector2i in neighbors:
		if tp.x < 0 or tp.x >= WORLD_WIDTH or tp.y < 0 or tp.y >= WORLD_HEIGHT:
			continue
		var block: int = world_data[tp.x][tp.y]
		if block == BlockType.AIR:
			continue
		var atlas_idx: int = block_keys.find(block)
		if atlas_idx < 0:
			continue
		var v: int = _compute_autotile_bitmask(tp.x, tp.y)
		tile_map_layer.set_cell(tp, tile_source_id, Vector2i(atlas_idx, v))


func _compute_autotile_bitmask(x: int, y: int) -> int:
	var v: int = 0
	if _is_solid_cell(x, y - 1): v |= 1
	if _is_solid_cell(x + 1, y): v |= 2
	if _is_solid_cell(x, y + 1): v |= 4
	if _is_solid_cell(x - 1, y): v |= 8
	return v


func _is_solid_cell(cx: int, cy: int) -> bool:
	if cx < 0 or cx >= WORLD_WIDTH or cy < 0 or cy >= WORLD_HEIGHT:
		return true
	var b: int = world_data[cx][cy]
	return b not in NON_SOLID


# ─── Grietas de minería ──────────────────────────────────────────────────────

func _create_crack_overlay() -> void:
	crack_overlay = Node2D.new()
	crack_overlay.name = "CrackOverlay"
	crack_overlay.z_index = 5
	add_child(crack_overlay)


func _update_crack_visual(tile_pos: Vector2i, pct: float) -> void:
	if pct <= 0.05:
		_clear_crack_visual(tile_pos)
		return
	var node: _CrackDrawer
	if _crack_nodes.has(tile_pos):
		node = _crack_nodes[tile_pos]
	else:
		node = _CrackDrawer.new()
		node.position = Vector2(tile_pos) * TILE_SIZE
		crack_overlay.add_child(node)
		_crack_nodes[tile_pos] = node
	node.pct = pct
	node.queue_redraw()


func _clear_crack_visual(tile_pos: Vector2i) -> void:
	if _crack_nodes.has(tile_pos):
		var n = _crack_nodes[tile_pos]
		if is_instance_valid(n):
			n.queue_free()
		_crack_nodes.erase(tile_pos)


## Dibuja grietas de minería sobre un tile dañado
class _CrackDrawer extends Node2D:
	var pct: float = 0.0

	func _draw() -> void:
		var stage: int = clampi(int(pct * 4.0), 1, 4)
		var c := Color(0.05, 0.04, 0.04, 0.35 + pct * 0.45)
		var s: float = 32.0
		if stage >= 1:
			draw_line(Vector2(s * 0.2, s * 0.15), Vector2(s * 0.55, s * 0.5), c, 1.5)
		if stage >= 2:
			draw_line(Vector2(s * 0.55, s * 0.5), Vector2(s * 0.85, s * 0.3), c, 1.5)
			draw_line(Vector2(s * 0.45, s * 0.45), Vector2(s * 0.4, s * 0.85), c, 1.2)
		if stage >= 3:
			draw_line(Vector2(s * 0.15, s * 0.7), Vector2(s * 0.5, s * 0.55), c, 1.5)
			draw_line(Vector2(s * 0.65, s * 0.2), Vector2(s * 0.75, s * 0.75), c, 1.2)
		if stage >= 4:
			draw_line(Vector2(s * 0.3, s * 0.1), Vector2(s * 0.25, s * 0.9), c, 1.8)
			draw_line(Vector2(s * 0.1, s * 0.4), Vector2(s * 0.9, s * 0.55), c, 1.5)


# ─── Chequeo de lava para el jugador ────────────────────────────────────────

func is_lava_at_world_pos(world_pos: Vector2) -> bool:
	var tp := world_to_tile(world_pos)
	var block := get_block_at(tp)
	return block == BlockType.LAVA


func check_lava_around(world_pos: Vector2, radius_tiles: int = 2) -> bool:
	var tp := world_to_tile(world_pos)
	for dx in range(-radius_tiles, radius_tiles + 1):
		for dy in range(-radius_tiles, radius_tiles + 1):
			if get_block_at(Vector2i(tp.x + dx, tp.y + dy)) == BlockType.LAVA:
				return true
	return false


# ═══════════════════════════════════════════════════════════════════════════════
#  UTILIDADES DE COORDENADAS
# ═══════════════════════════════════════════════════════════════════════════════

func world_to_tile(world_pos: Vector2) -> Vector2i:
	return tile_map_layer.local_to_map(tile_map_layer.to_local(world_pos))


func tile_to_world(tile_pos: Vector2i) -> Vector2:
	return tile_map_layer.to_global(tile_map_layer.map_to_local(tile_pos))


func get_spawn_position() -> Vector2:
	## Spawn en el bosque sobre terreno continuo (nunca islas flotantes).
	return resolve_safe_spawn(Vector2.ZERO)


func is_floating_ground_at(tile_x: int, top_y: int) -> bool:
	## True si el "suelo" en (tile_x, top_y) es una isla/plataforma suelta.
	if tile_x < 1 or tile_x >= WORLD_WIDTH - 1 or top_y < 1 or top_y >= WORLD_HEIGHT - 3:
		return true
	if world_data[tile_x][top_y] in NON_SOLID:
		return true
	var sy: int = get_surface_y(tile_x)
	# Muy por encima de la superficie esperada → isla del cielo
	if top_y < sy - 8:
		return true
	# Corteza real: varios tiles sólidos continuos hacia abajo
	for dy in range(0, 5):
		var y: int = top_y + dy
		if y >= WORLD_HEIGHT - 2 or world_data[tile_x][y] in NON_SOLID:
			return true
	return false


func find_continuous_surface_y(tile_x: int) -> int:
	## Y del primer suelo sólido continuo cerca de la superficie del mundo.
	var sx: int = clampi(tile_x, 1, WORLD_WIDTH - 2)
	var sy: int = get_surface_y(sx)
	# Buscar top-of-solid cerca de surface_y (no desde el cielo)
	for y in range(maxi(1, sy - 4), mini(sy + 60, WORLD_HEIGHT - 3)):
		if world_data[sx][y] in NON_SOLID:
			continue
		if world_data[sx][y - 1] not in NON_SOLID:
			continue
		if not is_floating_ground_at(sx, y):
			return y
	# Fallback: cavar hacia abajo desde surface_y hasta hallar sólido
	for y in range(sy, WORLD_HEIGHT - 3):
		if world_data[sx][y] not in NON_SOLID and not is_floating_ground_at(sx, y):
			return y
	return sy


func resolve_safe_spawn(preferred: Vector2 = Vector2.ZERO) -> Vector2:
	## Punto de reaparición sobre terreno continuo. Si `preferred` es flotante, baja a la corteza.
	var sx: int = clampi(forest_spawn_x, 8, WORLD_WIDTH - 8)
	if preferred != Vector2.ZERO:
		# Coordenadas en tiles (no depende del TileMapLayer transform)
		sx = clampi(int(floor(preferred.x / float(TILE_SIZE))), 8, WORLD_WIDTH - 8)
		var body_ty: int = int(floor(preferred.y / float(TILE_SIZE)))
		# ¿El preferred ya está sobre suelo bueno?
		var feet_y: int = body_ty + 1  # bajo el origen del body
		var stand_y: int = -1
		for y in range(maxi(1, feet_y - 2), mini(feet_y + 10, WORLD_HEIGHT - 3)):
			if world_data[sx][y] not in NON_SOLID and world_data[sx][y - 1] in NON_SOLID:
				stand_y = y
				break
		if stand_y >= 0 and not is_floating_ground_at(sx, stand_y):
			return Vector2(sx * TILE_SIZE + TILE_SIZE / 2.0, float(stand_y - 2) * TILE_SIZE)
		# Preferred flotante: suelo continuo en esa columna
		var gy: int = find_continuous_surface_y(sx)
		if not is_floating_ground_at(sx, gy):
			return Vector2(sx * TILE_SIZE + TILE_SIZE / 2.0, float(gy - 2) * TILE_SIZE)
		# Último recurso: meseta del bosque
		sx = clampi(forest_spawn_x, 8, WORLD_WIDTH - 8)
	var ground_y: int = find_continuous_surface_y(sx)
	return Vector2(sx * TILE_SIZE + TILE_SIZE / 2.0, float(ground_y - 2) * TILE_SIZE)


func is_water_at_world_pos(_world_pos: Vector2) -> bool:
	return false  # agua eliminada del mundo


# ═══════════════════════════════════════════════════════════════════════════════
#  SPAWN DE ENEMIGOS
# ═══════════════════════════════════════════════════════════════════════════════

func get_enemy_spawn_positions(
	min_depth: int,
	max_depth: int,
	count: int,
	surface_filter: int = -1,
	safe_radius_tiles: float = 90.0
) -> Array[Vector2]:
	## surface_filter: SurfaceBiome o -1. safe_radius: excluye cilindro del spawn.
	var positions: Array[Vector2] = []
	var spawn_world: Vector2 = get_spawn_position()
	var safe_px: float = safe_radius_tiles * float(TILE_SIZE)
	var attempts: int = 0
	while positions.size() < count and attempts < count * 60:
		attempts += 1
		var x: int = randi_range(5, WORLD_WIDTH - 5)
		if surface_filter >= 0 and get_surface_biome(x) != surface_filter:
			continue
		# Excluir columna del spawn en un ancho grande
		var y_min: int = min_depth
		if absf(float(x) - float(forest_spawn_x)) < safe_radius_tiles:
			var min_ok: int = get_surface_y(x) + 70
			if max_depth < min_ok:
				continue
			y_min = maxi(min_depth, min_ok)
		var y_hi: int = mini(max_depth, WORLD_HEIGHT - 5)
		if y_min > y_hi:
			continue
		var y: int = randi_range(y_min, y_hi)
		if y > 0 and y < WORLD_HEIGHT - 1:
			if world_data[x][y] == BlockType.AIR and world_data[x][y + 1] not in NON_SOLID:
				if world_data[x][y - 1] == BlockType.AIR:
					if world_data[x][y + 1] != BlockType.LAVA:
						var pos := Vector2(x * TILE_SIZE + TILE_SIZE / 2.0, y * TILE_SIZE)
						if pos.distance_to(spawn_world) < safe_px:
							continue
						# Extra: no surface hostiles near spawn columns
						var surf: int = get_surface_y(x)
						if y < surf + 55 and absf(float(x) - float(forest_spawn_x)) < safe_radius_tiles * 1.2:
							continue
						positions.append(pos)
	return positions


func is_near_spawn(world_pos: Vector2, radius_tiles: float = 48.0) -> bool:
	return world_pos.distance_to(get_spawn_position()) < radius_tiles * float(TILE_SIZE)


# ═══════════════════════════════════════════════════════════════════════════════
#  ANTORCHAS
# ═══════════════════════════════════════════════════════════════════════════════

func place_torch(world_pos: Vector2, consume_carbon: bool = true) -> void:
	# Acepta carbón o antorchas crafteadas
	if consume_carbon:
		if GameManager.has_item("antorcha"):
			GameManager.remove_from_inventory("antorcha")
		elif not GameManager.remove_from_inventory("carbon"):
			return
	if not torch_light_tex:
		_create_torch_texture()

	var holder := Node2D.new()
	holder.z_index = 12
	holder.global_position = world_pos
	add_child(holder)

	# Pozo de luz local (Terraria): naranja cálido, radio corto, no faro blanco.
	# Antorcha: pozo cálido moderado (no saturar a blanco)
	var torch_light := GameFX.make_point_light(
		Color(1.0, 0.58, 0.25), 1.6, 1.45, torch_light_tex)
	torch_light.position = Vector2(0, -4)
	holder.add_child(torch_light)

	# Halo sutil (calidez de llama, no bola amarilla)
	var glow := GameFX.make_additive_glow(Color(1.0, 0.42, 0.08), 150.0, 0.22)
	glow.position = Vector2(0, -4)
	holder.add_child(glow)

	var img := Image.create(6, 10, false, Image.FORMAT_RGBA8)
	for y in range(4, 10):
		img.set_pixel(2, y, Color(0.45, 0.30, 0.12))
		img.set_pixel(3, y, Color(0.45, 0.30, 0.12))
	for x in range(1, 5):
		for y in range(0, 4):
			img.set_pixel(x, y, Color(1.0, 0.65, 0.15, 0.9))
	img.set_pixel(2, 0, Color(1.0, 0.95, 0.6))
	img.set_pixel(3, 0, Color(1.0, 0.95, 0.6))
	var spr := Sprite2D.new()
	spr.texture = ImageTexture.create_from_image(img)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(2.5, 2.5)
	spr.position = Vector2(0, -2)
	# El sprite de la llama no se oscurece del todo (se lee en la penumbra)
	var flame_mat := CanvasItemMaterial.new()
	flame_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	spr.material = flame_mat
	holder.add_child(spr)

	# Parpadeo natural de la llama
	var flicker := _TorchFlicker.new()
	flicker.light = torch_light
	flicker.sprite = spr
	flicker.glow = glow
	holder.add_child(flicker)


func _create_torch_texture() -> void:
	torch_light_tex = GameFX.make_radial_light_texture(256)


## Nodo ligero para animar antorchas
class _TorchFlicker extends Node:
	var light: PointLight2D
	var sprite: Sprite2D
	var glow: Sprite2D
	var t: float = 0.0

	func _ready() -> void:
		t = randf() * 10.0

	func _process(delta: float) -> void:
		t += delta
		if light:
			light.energy = 1.25 + sin(t * 9.0) * 0.12 + sin(t * 17.0) * 0.06
			light.texture_scale = 1.40 + sin(t * 7.0) * 0.05
		if sprite:
			sprite.modulate = Color(1.0, 0.9 + sin(t * 11.0) * 0.08, 0.65, 1.0)
		if glow:
			glow.modulate.a = 0.18 + sin(t * 8.0) * 0.04 + sin(t * 15.0) * 0.02
			var gs: float = (145.0 + sin(t * 6.0) * 10.0) / 256.0
			glow.scale = Vector2(gs, gs)

