## Catálogo del PixelFlush Pixel Tree Mega Pack.
## Cada PNG es un spritesheet horizontal de etapas de crecimiento (64×96 por frame).
## Frame 0 = brote, último frame = árbol maduro.
class_name TreeCatalog
extends RefCounted

const FRAME_W: int = 64
const FRAME_H: int = 96
const TREE_DIR := "res://assets/trees/"

# id → archivo
const TREE_FILES: Dictionary = {
	"oak":           "oak_tree.png",
	"maple":         "maple_tree.png",
	"birch":         "birch_tree.png",
	"fir":           "fir_tree.png",
	"cedar":         "cedar_tree.png",
	"willow":        "willow_tree.png",
	"hazel":         "hazel_tree.png",
	"apple":         "apple_tree.png",
	"cherry":        "cherry_tree.png",
	"goldleaf":      "goldleaf_tree.png",
	"crystal_birch": "crystal_birch_tree.png",
	"dragonwood":    "dragonwood_tree.png",
}

# Pesos de spawn en superficie (comunes → raros) — fallback genérico
const SURFACE_WEIGHTS: Dictionary = {
	"oak": 22,
	"maple": 16,
	"birch": 14,
	"fir": 12,
	"cedar": 10,
	"hazel": 10,
	"willow": 6,
	"apple": 5,
	"cherry": 4,
	"goldleaf": 2,
	"crystal_birch": 1,
	"dragonwood": 1,
}

# Pesos por bioma de superficie (estilo Terraria)
const BIOME_TREE_WEIGHTS: Dictionary = {
	"forest": {
		"oak": 28, "maple": 18, "birch": 14, "hazel": 12, "apple": 8, "cherry": 6, "willow": 5, "goldleaf": 2,
	},
	"jungle": {
		"cedar": 20, "willow": 18, "hazel": 14, "maple": 12, "dragonwood": 8, "cherry": 6, "oak": 5,
	},
	"snow": {
		"fir": 35, "cedar": 22, "birch": 18, "crystal_birch": 10, "maple": 4,
	},
	"corruption": {
		"dragonwood": 30, "willow": 15, "crystal_birch": 12, "oak": 8, "hazel": 6,
	},
	"desert": {
		# Muy pocos árboles (oasis)
		"palm_like": 0, "oak": 3, "willow": 2,
	},
	"ocean": {
		"willow": 8, "cedar": 4,
	},
}

# Cache: id → { "sheet": ImageTexture del sheet completo, "frames": Array[Texture2D], "count": int }
var _cache: Dictionary = {}
var _loaded: bool = false


func ensure_loaded() -> void:
	if _loaded:
		return
	for id: String in TREE_FILES.keys():
		_load_tree(id)
	_loaded = true


func _load_tree(id: String) -> void:
	var path: String = TREE_DIR + TREE_FILES[id]
	var img := _load_image(path, id)
	if img == null:
		push_warning("TreeCatalog: no se pudo cargar " + path)
		return

	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)

	# Validar layout 64×96
	if img.get_height() < FRAME_H or img.get_width() < FRAME_W:
		push_warning("TreeCatalog: tamaño inesperado en %s (%dx%d)" % [id, img.get_width(), img.get_height()])

	var frame_count: int = maxi(1, img.get_width() / FRAME_W)
	var frames: Array[Texture2D] = []
	var bottom_pads: Array[int] = []
	for i in range(frame_count):
		var region := img.get_region(Rect2i(i * FRAME_W, 0, FRAME_W, mini(FRAME_H, img.get_height())))
		var pad: int = _measure_bottom_padding(region)
		bottom_pads.append(pad)
		frames.append(ImageTexture.create_from_image(region))

	_cache[id] = {
		"frames": frames,
		"bottom_pads": bottom_pads,
		"count": frame_count,
		"sheet": ImageTexture.create_from_image(img),
	}


static func _measure_bottom_padding(frame: Image) -> int:
	## Filas transparentes abajo del frame (para clavar el pie al suelo).
	var h: int = frame.get_height()
	var w: int = frame.get_width()
	var pad: int = 0
	for y in range(h - 1, -1, -1):
		var row_empty: bool = true
		for x in range(w):
			if frame.get_pixel(x, y).a > 0.15:
				row_empty = false
				break
		if row_empty:
			pad += 1
		else:
			break
	return pad


func _load_image(path: String, id: String) -> Image:
	# 1) Bytes res:// (PCK web / editor)
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f:
			var buf := f.get_buffer(f.get_length())
			f.close()
			var from_buf := Image.new()
			if from_buf.load_png_from_buffer(buf) == OK:
				return from_buf

	# 2) PNG fuente en disco
	var img := Image.new()
	var global_p: String = ProjectSettings.globalize_path(path)
	if not global_p.is_empty() and FileAccess.file_exists(global_p) and img.load(global_p) == OK:
		return img
	if img.load(path) == OK:
		return img

	# 3) Texture importada por Godot
	var tex = load(path)
	if tex is Texture2D:
		var from_tex: Image = tex.get_image()
		if from_tex == null:
			from_tex = RenderingServer.texture_2d_get((tex as Texture2D).get_rid())
		if from_tex:
			return from_tex

	# 4) Pack original en Desktop (fallback)
	var fallback := "C:/Users/wilia/Desktop/MinasDelOlvido/PixelFlush - Pixel Tree Mega Pack/pngs/"
	img = Image.new()
	if img.load(fallback + _original_filename(id)) == OK:
		return img
	return null


func _original_filename(id: String) -> String:
	match id:
		"oak": return "Oak Tree.png"
		"maple": return "Maple Tree.png"
		"birch": return "Birch Tree 1.png"
		"fir": return "Fir Tree.png"
		"cedar": return "Cedar Tree.png"
		"willow": return "Willow Tree.png"
		"hazel": return "Hazel Tree.png"
		"apple": return "Apple Tree.png"
		"cherry": return "Cherry Blossom Tree.png"
		"goldleaf": return "Goldleaf Tree.png"
		"crystal_birch": return "Crystal Birch Tree.png"
		"dragonwood": return "Dragonwood Tree.png"
	return id + ".png"


func has_tree(id: String) -> bool:
	ensure_loaded()
	return _cache.has(id)


func get_frame_count(id: String) -> int:
	ensure_loaded()
	if not _cache.has(id):
		return 0
	return _cache[id]["count"]


func get_frame(id: String, frame_index: int = -1) -> Texture2D:
	ensure_loaded()
	if not _cache.has(id):
		return null
	var frames: Array = _cache[id]["frames"]
	if frames.is_empty():
		return null
	var idx: int = frame_index
	if idx < 0:
		idx = frames.size() - 1  # maduro por defecto
	idx = clampi(idx, 0, frames.size() - 1)
	return frames[idx]


func get_frame_bottom_pad(id: String, frame_index: int = -1) -> int:
	ensure_loaded()
	if not _cache.has(id):
		return 0
	var pads: Array = _cache[id].get("bottom_pads", [])
	if pads.is_empty():
		return 0
	var idx: int = frame_index
	if idx < 0:
		idx = pads.size() - 1
	idx = clampi(idx, 0, pads.size() - 1)
	return int(pads[idx])


func get_mature_frame(id: String) -> Texture2D:
	return get_frame(id, -1)


func pick_growth_frame_index(id: String, prefer_mature: bool = true) -> int:
	ensure_loaded()
	if not _cache.has(id):
		return 0
	var count: int = _cache[id]["count"]
	if count <= 1:
		return 0
	if prefer_mature:
		var r := randf()
		if r < 0.55:
			return count - 1
		elif r < 0.80:
			return maxi(0, count - 2)
		else:
			return randi_range(maxi(1, count - 4), count - 1)
	return randi_range(1, count - 1)


func get_random_growth_frame(id: String, prefer_mature: bool = true) -> Texture2D:
	return get_frame(id, pick_growth_frame_index(id, prefer_mature))


func pick_surface_tree_id() -> String:
	return pick_tree_for_biome("forest")


func pick_tree_for_biome(biome_key: String) -> String:
	var weights: Dictionary = BIOME_TREE_WEIGHTS.get(biome_key, SURFACE_WEIGHTS)
	var total: int = 0
	for id: String in weights.keys():
		var w: int = int(weights[id])
		if w <= 0:
			continue
		if not TREE_FILES.has(id):
			continue
		total += w
	if total <= 0:
		return "oak"
	var roll: int = randi_range(0, total - 1)
	var acc: int = 0
	for id: String in weights.keys():
		var w: int = int(weights[id])
		if w <= 0 or not TREE_FILES.has(id):
			continue
		acc += w
		if roll < acc:
			return id
	return "oak"


static func surface_biome_to_key(sb: int) -> String:
	match sb:
		0: return "forest"      # FOREST
		1: return "desert"      # DESERT
		2: return "snow"        # SNOW
		3: return "jungle"      # JUNGLE
		4: return "corruption"  # CORRUPTION
		5: return "ocean"       # OCEAN
	return "forest"


func all_ids() -> Array:
	return TREE_FILES.keys()


## Tint sutil por tipo (identidad visual sin romper el pixel art)
static func get_modulate(id: String) -> Color:
	match id:
		"goldleaf":
			return Color(1.08, 1.02, 0.85, 1.0)
		"crystal_birch":
			return Color(0.92, 0.98, 1.12, 1.0)
		"dragonwood":
			return Color(1.05, 0.88, 0.90, 1.0)
		"cherry":
			return Color(1.05, 0.95, 1.02, 1.0)
		"fir", "cedar":
			return Color(0.95, 1.02, 0.95, 1.0)
		_:
			return Color.WHITE
