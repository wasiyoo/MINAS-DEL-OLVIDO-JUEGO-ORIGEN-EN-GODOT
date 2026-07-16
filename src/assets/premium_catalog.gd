## Catálogo de assets premium (pack estilo Terraria en res://assets/premium/).
## Extracción correcta de tiles 18×18, composición de jugador coloreado y NPCs.
class_name PremiumCatalog
extends RefCounted

const ROOT := "res://assets/premium/"
## Bytes crudos empaquetados para HTML5 (export web escribe .bytes aquí)
const RAW_ROOT := "res://assets/premium_raw/"

## Celda del sheet Terraria clásico
const TILE_CELL: int = 18
const TILE_CONTENT: int = 16
const OUT_TILE: int = 32

## Caché de imágenes de tiles (evita recargar cientos de veces al generar el atlas)
static var _tile_cache: Dictionary = {}
static var _img_cache: Dictionary = {}

## Celda sólida 100% opaca y con textura (medida sobre el pack real)
## Formato: tile_id → Vector2i(cell_x, cell_y)
const SOLID_CELL: Dictionary = {
	0: Vector2i(11, 5),   # dirt — textura rica
	1: Vector2i(10, 2),   # stone
	2: Vector2i(10, 8),   # grass sheet (verde; se usa en overlay)
	6: Vector2i(1, 5),    # iron ore
	7: Vector2i(1, 5),    # copper
	8: Vector2i(1, 5),    # gold
	9: Vector2i(1, 5),    # silver-ish
	19: Vector2i(1, 1),   # wood platform sheet
	23: Vector2i(1, 1),   # corrupt grass base
	25: Vector2i(1, 1),   # corrupt stone (púrpura)
	30: Vector2i(1, 7),   # wood
	37: Vector2i(1, 5),   # meteorite
	53: Vector2i(1, 5),   # sand
	56: Vector2i(1, 5),   # obsidian
	57: Vector2i(1, 5),   # ash
	58: Vector2i(1, 5),   # hellstone
	59: Vector2i(1, 5),   # mud
	60: Vector2i(1, 1),   # jungle grass
	147: Vector2i(1, 5),  # snow
	151: Vector2i(1, 5),  # sandstone
	161: Vector2i(1, 5),  # ice
	166: Vector2i(1, 5),  # tin
	167: Vector2i(1, 5),  # lead
	168: Vector2i(1, 5),  # tungsten
	169: Vector2i(1, 5),  # platinum
	204: Vector2i(1, 5),  # crimtane
}

## Mapa BlockType del juego → ID de Tiles_X.png del pack
const BLOCK_TO_TILE_ID: Dictionary = {
	0: 0,    # DIRT
	1: 1,    # STONE
	2: 1,    # COAL → piedra (se tiñe oscuro)
	3: 6,    # IRON
	4: 8,    # GOLD
	5: 0,    # GRASS → base tierra + overlay verde (no Tiles_2 crudo)
	6: 1,    # HARD_STONE
	7: 7,    # COPPER
	8: 1,    # BEDROCK
	9: 1,    # LAVA base
	10: 1,   # RAIL
	11: 30,  # WOOD_SUPPORT
	12: 1,   # LAVA_STONE
	13: 56,  # OBSIDIAN
	14: 53,  # SAND
	15: 151, # SANDSTONE
	16: 147, # SNOW
	17: 161, # ICE
	18: 59,  # MUD
	19: 0,   # JUNGLE_GRASS → dirt + overlay jungla
	20: 23,  # CORRUPT_GRASS
	21: 25,  # CORRUPT_STONE
	22: 1,   # WATER base
	23: 19,  # PLATFORM wood
	24: 166, # TIN
	25: 167, # LEAD
	26: 9,   # SILVER
	27: 168, # TUNGSTEN
	28: 169, # PLATINUM
	29: 22,  # DEMONITE (si falta → fallback)
	30: 204, # CRIMTANE
	31: 37,  # METEORITE
	32: 58,  # HELLSTONE
	33: 57,  # ASH
}

const BLOCK_TINT: Dictionary = {
	2: Color(0.32, 0.32, 0.35),   # coal
	6: Color(0.72, 0.72, 0.78),   # hard stone
	8: Color(0.22, 0.20, 0.20),   # bedrock
	10: Color(0.78, 0.75, 0.70),  # rail
	12: Color(1.0, 0.55, 0.32),   # lava stone
}

## Mapa item_id del juego → Item_N.png del pack (IDs estilo Terraria).
const ITEM_ICONS: Dictionary = {
	# Materiales base
	"tierra": 2, "piedra": 3, "carbon": 192, "arena": 169, "nieve": 593,
	"ceniza": 172, "obsidiana": 173, "gel": 23, "tela": 225, "tabla": 9,
	"ladrillo": 129, "vidrio": 170, "cadena": 85, "hilo_cobre": 849,
	# Ores
	"cobre": 11, "estano": 699, "hierro": 12, "plomo": 700, "plata": 14,
	"tungsteno": 701, "oro": 13, "platino": 703, "demonita": 57, "carmesí": 880,
	"meteorito": 116, "piedra_infernal": 174,
	# Lingotes
	"lingote_cobre": 20, "lingote_estano": 703, "lingote_hierro": 22,
	"lingote_plomo": 704, "lingote_plata": 21, "lingote_tungsteno": 705,
	"lingote_oro": 19, "lingote_platino": 706, "lingote_demonita": 57,
	"lingote_carmesí": 1257, "lingote_meteorito": 117, "lingote_infernal": 175,
	# Gemas
	"amatista": 181, "topacio": 180, "zafiro": 177, "esmeralda": 179,
	"rubi": 178, "diamante": 182,
	# Herramientas
	"pico_madera": 3509, "pico_cobre": 3509, "pico_estano": 3509,
	"pico_hierro": 1, "pico_plomo": 1, "pico_plata": 1, "pico_tungsteno": 1,
	"pico_oro": 1, "pico_platino": 1, "pico_demonita": 1030, "pico_carmesí": 1030,
	"pico_meteorito": 1, "pico_infernal": 1222, "pico_obsidiana": 1222,
	"pala_hierro": 3521, "pala_oro": 3521,
	"machete_hierro": 10, "machete_oro": 10, "hacha_demonita": 10,
	"espada_cobre": 3508, "espada_hierro": 4, "espada_oro": 4,
	"espada_demonita": 46, "espada_infernal": 121,
	# Armaduras
	"casco_cobre": 89, "casco_hierro": 90, "casco_oro": 91, "casco_demonita": 102,
	"casco_infernal": 231, "armadura_cobre": 80, "armadura_hierro": 81,
	"armadura_oro": 82, "armadura_demonita": 83, "armadura_infernal": 232,
	"botas_hierro": 54, "botas_oro": 54, "botas_infernal": 54,
	# Luz / pociones
	"antorcha": 8, "linterna": 282, "farol": 148,
	"pocion_vida": 28, "pocion_escudo": 293, "pocion_mineria": 2322, "pocion_brillo": 3111,
	# Estaciones / bloques
	"mesa_trabajo": 36, "horno": 33, "yunque": 35, "yunque_oricalco": 525,
	"banco_alquimia": 3000, "forja_infierno": 221,
	"pared_piedra": 3, "pared_ladrillo": 129, "plataforma": 94, "cuerda": 965,
	"pared_madera": 93, "pared_piedra_fondo": 1, "pared_ladrillo_fondo": 131,
	"pared_tierra_fondo": 2,
	# Muebles
	"cama": 224, "silla": 34, "mesa": 32, "cofre": 48, "antorcha_pared": 8,
	# Progresión
	"cristal_vida": 29, "espejo_magico": 50, "gancho": 1236, "bota_hermes": 54,
	"nube_botella": 53, "herradura": 158,
	# Cultura / misc
	"ofrenda": 28, "coca": 5, "singani": 3532, "mate_coca": 3532, "dinamita": 167,
	"oro_moneda": 73,
}

const NPC_SHEETS: Dictionary = {
	"merchant": "TownNPCs/Merchant_Default.png",
	"guide": "TownNPCs/Guide_Default.png",
	"nurse": "TownNPCs/Nurse_Default.png",
	"demolitionist": "TownNPCs/Demolitionist_Default.png",
	"dryad": "TownNPCs/Dryad_Default.png",
	"arms_dealer": "TownNPCs/ArmsDealer_Default.png",
}

const ENEMY_NPC_ID: Dictionary = {
	"minero": 21, "slime": 1, "slime_green": 1, "bat": 49,
	"zombie": 3, "demon_eye": 2, "corrupt": 7, "lava": 24,
}

## Variantes de celda para autotile (offsets relativos a SOLID, se clampean)
const VARIANT_OFFSETS: Array = [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(0, -1), Vector2i(2, 0),
	Vector2i(-2, 0), Vector2i(1, -1), Vector2i(-1, -1), Vector2i(2, 1),
	Vector2i(0, 2), Vector2i(1, 2), Vector2i(-1, 2), Vector2i(2, 2),
]


static func path(rel: String) -> String:
	return ROOT + rel


static func tiles_path(tile_id: int) -> String:
	return path("Tiles_%d.png" % tile_id)


static func item_path(item_id: int) -> String:
	return path("Item_%d.png" % item_id)


static func wall_path(wall_id: int) -> String:
	return path("Wall_%d.png" % wall_id)


static func npc_path(npc_id: int) -> String:
	return path("NPC_%d.png" % npc_id)


static func background_path(bg_id: int) -> String:
	return path("Background_%d.png" % bg_id)


static func exists(rel_or_res: String) -> bool:
	var p: String = rel_or_res
	if not p.begins_with("res://"):
		p = path(p)
	return ResourceLoader.exists(p) or FileAccess.file_exists(ProjectSettings.globalize_path(p))


static func _raw_bytes_path(res_path: String) -> String:
	## res://assets/premium/Tiles_0.png → res://assets/premium_raw/Tiles_0.bytes
	## res://assets/premium/TownNPCs/X.png → res://assets/premium_raw/TownNPCs/X.bytes
	if res_path.begins_with(ROOT):
		var rel: String = res_path.substr(ROOT.length())
		if rel.ends_with(".png"):
			rel = rel.substr(0, rel.length() - 4) + ".bytes"
		elif not rel.ends_with(".bytes"):
			rel = rel + ".bytes"
		return RAW_ROOT + rel
	return ""


static func _image_from_buffer(buf: PackedByteArray) -> Image:
	if buf.is_empty():
		return null
	var img := Image.new()
	if img.load_png_from_buffer(buf) == OK:
		img.convert(Image.FORMAT_RGBA8)
		return img
	img = Image.new()
	if img.load_jpg_from_buffer(buf) == OK:
		img.convert(Image.FORMAT_RGBA8)
		return img
	img = Image.new()
	if img.load_webp_from_buffer(buf) == OK:
		img.convert(Image.FORMAT_RGBA8)
		return img
	return null


static func _image_from_file_path(file_path: String) -> Image:
	if file_path.is_empty() or not FileAccess.file_exists(file_path):
		return null
	var f := FileAccess.open(file_path, FileAccess.READ)
	if f == null:
		return null
	var buf: PackedByteArray = f.get_buffer(f.get_length())
	f.close()
	return _image_from_buffer(buf)


static func load_image(res_path: String) -> Image:
	if not res_path.begins_with("res://"):
		res_path = path(res_path)
	if _img_cache.has(res_path):
		var cached: Image = _img_cache[res_path]
		return cached.duplicate() if cached else null

	var img: Image = null

	# 1) Bytes crudos del export web (premium_raw/*.bytes) — siempre PNG real en el PCK
	var raw_p: String = _raw_bytes_path(res_path)
	if not raw_p.is_empty():
		img = _image_from_file_path(raw_p)
		if img:
			_img_cache[res_path] = img
			return img.duplicate()

	# 2) PCK / res:// directo (PNG empaquetado o ruta editor)
	img = _image_from_file_path(res_path)
	if img:
		_img_cache[res_path] = img
		return img.duplicate()

	# 3) Filesystem desktop (sin .import / rutas absolutas)
	var global_p: String = ProjectSettings.globalize_path(res_path)
	if not global_p.is_empty() and global_p != res_path and FileAccess.file_exists(global_p):
		img = Image.new()
		if img.load(global_p) == OK:
			img.convert(Image.FORMAT_RGBA8)
			_img_cache[res_path] = img
			return img.duplicate()
		# También intentar buffer por si load() falla con rutas raras
		img = _image_from_file_path(global_p)
		if img:
			_img_cache[res_path] = img
			return img.duplicate()

	# 4) ResourceLoader (textura importada) + get_image / RenderingServer
	if ResourceLoader.exists(res_path):
		var tex = load(res_path)
		if tex is Texture2D:
			var t2: Texture2D = tex as Texture2D
			img = t2.get_image()
			if img == null:
				# Fallback HTML5 / VRAM: copiar desde el servidor de render
				img = RenderingServer.texture_2d_get(t2.get_rid())
			if img:
				if img.is_compressed():
					img.decompress()
				img.convert(Image.FORMAT_RGBA8)
				_img_cache[res_path] = img
				return img.duplicate()
	return null


static func load_texture(res_path: String) -> Texture2D:
	if not res_path.begins_with("res://"):
		res_path = path(res_path)
	# Preferir ImageTexture (compatible Web + desktop sin import)
	var img := load_image(res_path)
	if img:
		return ImageTexture.create_from_image(img)
	if ResourceLoader.exists(res_path):
		var t = load(res_path)
		if t is Texture2D:
			return t
	return null


static func premium_tiles_ready() -> bool:
	## True si hay al menos el tile sheet base cargable (desktop o web).
	if FileAccess.file_exists(path("Tiles_0.png")):
		return true
	if FileAccess.file_exists(RAW_ROOT + "Tiles_0.bytes"):
		return true
	var gp: String = ProjectSettings.globalize_path(path("Tiles_0.png"))
	if not gp.is_empty() and FileAccess.file_exists(gp):
		return true
	return ResourceLoader.exists(path("Tiles_0.png"))


static func _tile_sheet(tile_id: int) -> Image:
	if _tile_cache.has(tile_id):
		return _tile_cache[tile_id]
	var img := load_image(tiles_path(tile_id))
	if img == null and tile_id != 0:
		img = load_image(tiles_path(0))
	_tile_cache[tile_id] = img
	return img


static func _cell_opaque_ratio(sheet: Image, cx: int, cy: int) -> float:
	var px: int = cx * TILE_CELL
	var py: int = cy * TILE_CELL
	if px + TILE_CONTENT > sheet.get_width() or py + TILE_CONTENT > sheet.get_height():
		return 0.0
	var opaque: int = 0
	for y in range(TILE_CONTENT):
		for x in range(TILE_CONTENT):
			if sheet.get_pixel(px + x, py + y).a > 0.78:
				opaque += 1
	return float(opaque) / float(TILE_CONTENT * TILE_CONTENT)


static func _pick_solid_cell(tile_id: int, variant: int = 0) -> Vector2i:
	var base: Vector2i = SOLID_CELL.get(tile_id, Vector2i(1, 1)) as Vector2i
	var sheet := _tile_sheet(tile_id)
	if sheet == null:
		return base
	var max_cx: int = maxi(0, sheet.get_width() / TILE_CELL - 1)
	var max_cy: int = maxi(0, sheet.get_height() / TILE_CELL - 1)
	var off: Vector2i = VARIANT_OFFSETS[variant % VARIANT_OFFSETS.size()] as Vector2i
	var cx: int = clampi(base.x + off.x, 0, max_cx)
	var cy: int = clampi(base.y + off.y, 0, max_cy)
	if _cell_opaque_ratio(sheet, cx, cy) >= 0.92:
		return Vector2i(cx, cy)
	# Buscar vecino sólido cerca del base
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var tx: int = clampi(base.x + dx, 0, max_cx)
			var ty: int = clampi(base.y + dy, 0, max_cy)
			if _cell_opaque_ratio(sheet, tx, ty) >= 0.95:
				return Vector2i(tx, ty)
	# Último recurso: escanear sheet
	for ty in range(mini(max_cy + 1, 12)):
		for tx in range(mini(max_cx + 1, 14)):
			if _cell_opaque_ratio(sheet, tx, ty) >= 0.98:
				return Vector2i(tx, ty)
	return base


static func extract_tile_cell(tile_id: int, cell_x: int = -1, cell_y: int = -1, variant: int = 0) -> Image:
	## Extrae 16×16 opaco del sheet y lo escala a 32×32 (nearest).
	var sheet := _tile_sheet(tile_id)
	if sheet == null:
		return null
	var cell: Vector2i
	if cell_x < 0 or cell_y < 0:
		cell = _pick_solid_cell(tile_id, variant)
	else:
		cell = Vector2i(cell_x, cell_y)
		if _cell_opaque_ratio(sheet, cell.x, cell.y) < 0.85:
			cell = _pick_solid_cell(tile_id, variant)
	var px: int = cell.x * TILE_CELL
	var py: int = cell.y * TILE_CELL
	var rw: int = mini(TILE_CONTENT, sheet.get_width() - px)
	var rh: int = mini(TILE_CONTENT, sheet.get_height() - py)
	if rw <= 0 or rh <= 0:
		return null
	var cropped := sheet.get_region(Rect2i(px, py, rw, rh))
	# Rellenar bordes transparentes residuales con el color medio (evita “cuadros magentas”)
	_fill_transparent_with_neighbor(cropped)
	cropped.resize(OUT_TILE, OUT_TILE, Image.INTERPOLATE_NEAREST)
	return cropped


static func _fill_transparent_with_neighbor(img: Image) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	# Color promedio opaco
	var r := 0.0
	var g := 0.0
	var b := 0.0
	var n := 0
	for y in range(h):
		for x in range(w):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.5:
				r += c.r
				g += c.g
				b += c.b
				n += 1
	if n == 0:
		return
	var fill := Color(r / n, g / n, b / n, 1.0)
	for y in range(h):
		for x in range(w):
			var c2: Color = img.get_pixel(x, y)
			if c2.a < 0.5:
				img.set_pixel(x, y, fill)


static func build_block_tile(btype: int, variant: int = 0) -> Image:
	## Construye un tile 32×32 listo para el atlas según BlockType.
	var tile_id: int = int(BLOCK_TO_TILE_ID.get(btype, 0))
	# Si el tile no existe, fallback a dirt/stone
	if _tile_sheet(tile_id) == null:
		tile_id = 0 if btype in [0, 5, 14, 18, 19] else 1
	var cell := extract_tile_cell(tile_id, -1, -1, variant)
	if cell == null:
		return null

	# Tintes por tipo
	if BLOCK_TINT.has(btype):
		_tint_image(cell, BLOCK_TINT[btype])

	match btype:
		5:  # GRASS — tierra + franja verde superior estilo Terraria
			_apply_grass_top(cell, Color(0.28, 0.62, 0.22), Color(0.45, 0.78, 0.30))
		19: # JUNGLE_GRASS
			_apply_grass_top(cell, Color(0.18, 0.55, 0.20), Color(0.35, 0.72, 0.28))
		20: # CORRUPT_GRASS
			_apply_grass_top(cell, Color(0.45, 0.28, 0.65), Color(0.62, 0.40, 0.85))
		9:  # LAVA
			_tint_image(cell, Color(1.0, 0.38, 0.08))
			_add_lava_glow(cell)
		22: # WATER
			_tint_image(cell, Color(0.22, 0.48, 0.92))
			_make_semi_transparent(cell, 0.72)
		8:  # BEDROCK
			_tint_image(cell, Color(0.18, 0.16, 0.16))
		23: # PLATFORM — madera con franja
			_make_platform(cell)
		10: # RAIL
			_make_rail(cell)
	return cell


static func _apply_grass_top(img: Image, dark_g: Color, light_g: Color) -> void:
	## Césped SOLO en la franja superior del tile (tierra debajo).
	## No pintar laterales enteros: crean “franjas verdes” absurdas bajo tierra.
	var w: int = img.get_width()
	var h: int = img.get_height()
	# Cuerpo = tierra (ya viene del sheet dirt). Solo ~5–6 px de pasto arriba.
	var grass_h: int = 6
	for x in range(w):
		var blade: int = 4 + ((x * 5 + 2) % 3)  # 4–6 px
		for y in range(mini(blade, grass_h)):
			var t: float = float(y) / float(maxi(1, grass_h - 1))
			var c: Color = light_g.lerp(dark_g, t * 0.85)
			var base: Color = img.get_pixel(x, y)
			# Arriba casi 100% verde; se funde a tierra en la base del pasto
			var mix: float = lerpf(0.95, 0.35, t)
			img.set_pixel(x, y, c.lerp(base, 1.0 - mix))
		# Pepitas de hierba en la línea de unión (1 px)
		if (x * 3 + 1) % 4 == 0 and grass_h < h:
			var base2: Color = img.get_pixel(x, grass_h)
			img.set_pixel(x, grass_h, dark_g.lerp(base2, 0.35))
	# Esquinas superiores un toque más claras (borde de césped)
	for x in range(w):
		if x == 0 or x == w - 1:
			for y in range(mini(3, h)):
				var b3: Color = img.get_pixel(x, y)
				img.set_pixel(x, y, light_g.lerp(b3, 0.25))


static func _add_lava_glow(img: Image) -> void:
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			var glow: float = 0.12 * sin(float(x + y) * 0.55)
			img.set_pixel(x, y, Color(
				clampf(c.r + glow + 0.08, 0, 1),
				clampf(c.g + glow * 0.35, 0, 1),
				c.b, 1.0
			))


static func _make_semi_transparent(img: Image, a: float) -> void:
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			c.a = a
			img.set_pixel(x, y, c)


static func _make_platform(img: Image) -> void:
	## Solo franja superior de madera; resto transparente.
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(h):
		for x in range(w):
			if y >= 8:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				var wood := Color(0.55, 0.36, 0.18)
				if y == 0:
					wood = wood.lightened(0.18)
				elif y >= 6:
					wood = wood.darkened(0.22)
				if x % 6 == 0:
					wood = wood.darkened(0.12)
				img.set_pixel(x, y, wood)


static func _make_rail(img: Image) -> void:
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			if x % 4 <= 1:
				c = c.darkened(0.28)
			else:
				c = c.lightened(0.08)
			img.set_pixel(x, y, c)


static func _tint_image(img: Image, tint: Color) -> void:
	for x in range(img.get_width()):
		for y in range(img.get_height()):
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.05:
				continue
			img.set_pixel(x, y, Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, c.a))


static func extract_sheet_frame(sheet_path: String, frame_w: int, frame_h: int, index: int, vertical: bool = true) -> Image:
	var img := load_image(sheet_path)
	if img == null:
		return null
	var x: int = 0
	var y: int = 0
	if vertical:
		y = index * frame_h
		if y + frame_h > img.get_height():
			# grid vertical wrap
			var cols: int = maxi(1, img.get_width() / maxi(1, frame_w))
			var rows: int = maxi(1, img.get_height() / maxi(1, frame_h))
			var total: int = cols * rows
			if total > 0:
				var i2: int = index % total
				x = (i2 % cols) * frame_w
				y = (i2 / cols) * frame_h
			else:
				y = 0
	else:
		# Puede ser grilla horizontal o multi-fila (p.ej. 360×224 = 9×4 de 40×56)
		var cols: int = maxi(1, img.get_width() / maxi(1, frame_w))
		var rows: int = maxi(1, img.get_height() / maxi(1, frame_h))
		var total: int = cols * rows
		var i2: int = index % maxi(1, total)
		x = (i2 % cols) * frame_w
		y = (i2 / cols) * frame_h
	var fw: int = mini(frame_w, img.get_width() - x)
	var fh: int = mini(frame_h, img.get_height() - y)
	if fw <= 0 or fh <= 0:
		return null
	return img.get_region(Rect2i(x, y, fw, fh))


static func get_item_icon_texture(item_key: String) -> Texture2D:
	if not ITEM_ICONS.has(item_key):
		return null
	return load_texture(item_path(int(ITEM_ICONS[item_key])))


static func _colorize_luma(img: Image, color: Color, shadow: Color = Color.BLACK) -> void:
	## Colorea plantilla en escala de grises (estilo Terraria player dyes).
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.05:
				continue
			var lum: float = clampf((c.r + c.g + c.b) / 3.0, 0.0, 1.0)
			# Mapear luminancia: oscuro → shadow, medio → color, claro → highlight
			var out: Color
			if lum < 0.45:
				var t: float = lum / 0.45
				out = shadow.lerp(color, t)
			else:
				var t2: float = (lum - 0.45) / 0.55
				out = color.lerp(color.lightened(0.45), t2)
			out.a = c.a
			img.set_pixel(x, y, out)


static func _blit_opaque(dst: Image, src: Image, pos: Vector2i) -> void:
	if src == null:
		return
	for y in range(src.get_height()):
		for x in range(src.get_width()):
			var c: Color = src.get_pixel(x, y)
			if c.a < 0.08:
				continue
			var dx: int = pos.x + x
			var dy: int = pos.y + y
			if dx < 0 or dy < 0 or dx >= dst.get_width() or dy >= dst.get_height():
				continue
			if c.a >= 0.95:
				dst.set_pixel(dx, dy, c)
			else:
				var base: Color = dst.get_pixel(dx, dy)
				dst.set_pixel(dx, dy, base.lerp(c, c.a))


## Pack del minero boliviano (assets/sprites/player/)
const BOLIVIAN_IDLE := "res://assets/sprites/player/player_idle.png"
const BOLIVIAN_WALK := [
	"res://assets/sprites/player/player_walk_01.png",
	"res://assets/sprites/player/player_walk_02.png",
	"res://assets/sprites/player/player_walk_03.png",
	"res://assets/sprites/player/player_walk_04.png",
	"res://assets/sprites/player/player_walk_05.png",
	"res://assets/sprites/player/player_walk_06.png",
	"res://assets/sprites/player/player_walk_07.png",
	"res://assets/sprites/player/player_walk_08.png",
]


static func _load_png_texture(res_path: String) -> Texture2D:
	## Carga PNG directo desde disco (Godot no importa assets nuevos sin editor).
	var rel: String = res_path.trim_prefix("res://")
	var candidates: PackedStringArray = PackedStringArray([
		ProjectSettings.globalize_path(res_path),
		ProjectSettings.globalize_path("res://").path_join(rel),
		"C:/Users/wilia/Desktop/MinasDelOlvido".path_join(rel),
		"C:/Users/wilia/Desktop/bolivian_miner_sprite_pack".path_join(rel.get_file()),
	])
	for abs_path in candidates:
		if abs_path.is_empty():
			continue
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and img.get_width() > 0:
				return ImageTexture.create_from_image(img)
	if ResourceLoader.exists(res_path):
		var res: Resource = ResourceLoader.load(res_path, "Texture2D", ResourceLoader.CACHE_MODE_REUSE)
		if res is Texture2D:
			return res as Texture2D
	return null


static func build_player_idle_texture() -> Texture2D:
	## Prioridad: minero boliviano del pack del usuario.
	var bolivian: Texture2D = _load_png_texture(BOLIVIAN_IDLE)
	if bolivian:
		return bolivian

	## Fallback legacy: minero coloreado a partir de capas grises del pack premium.
	var out := Image.create(40, 56, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))

	var skin := Color(0.92, 0.72, 0.55)
	var skin_shadow := Color(0.55, 0.35, 0.25)
	var shirt := Color(0.55, 0.38, 0.22)
	var shirt_shadow := Color(0.28, 0.18, 0.10)
	var pants := Color(0.28, 0.30, 0.38)
	var pants_shadow := Color(0.12, 0.12, 0.16)
	var boots := Color(0.22, 0.16, 0.12)
	var hair := Color(0.25, 0.16, 0.10)
	var hair_shadow := Color(0.10, 0.06, 0.04)
	var hat := Color(0.45, 0.32, 0.12)
	var hat_shadow := Color(0.22, 0.14, 0.05)

	var legs := extract_sheet_frame("Player_0_10.png", 40, 56, 0, true)
	if legs:
		_colorize_luma(legs, pants, pants_shadow)
		_blit_opaque(out, legs, Vector2i.ZERO)

	var shoes := extract_sheet_frame("Player_0_11.png", 40, 56, 0, true)
	if shoes:
		_colorize_luma(shoes, boots, boots.darkened(0.4))
		_blit_opaque(out, shoes, Vector2i.ZERO)

	var body := extract_sheet_frame("Player_0_6.png", 40, 56, 0, false)
	if body == null:
		body = extract_sheet_frame("Player_0_3.png", 40, 56, 0, false)
	if body:
		_colorize_luma(body, shirt, shirt_shadow)
		_blit_opaque(out, body, Vector2i.ZERO)

	var head := extract_sheet_frame("Player_0_0.png", 40, 56, 0, true)
	if head:
		_colorize_luma(head, skin, skin_shadow)
		_blit_opaque(out, head, Vector2i.ZERO)

	var hair_img := extract_sheet_frame("Player_0_5.png", 40, 56, 0, false)
	if hair_img and _count_opaque(hair_img) > 20:
		_colorize_luma(hair_img, hair, hair_shadow)
		_blit_opaque(out, hair_img, Vector2i.ZERO)
	else:
		for y in range(0, 12):
			for x in range(8, 32):
				var c: Color = out.get_pixel(x, y)
				if c.a > 0.3:
					var tt: float = float(y) / 12.0
					out.set_pixel(x, y, hat_shadow.lerp(hat, 0.4 + tt * 0.5))

	var eyes := extract_sheet_frame("Player_0_1.png", 40, 56, 0, true)
	if eyes and _count_opaque(eyes) > 2:
		_blit_opaque(out, eyes, Vector2i.ZERO)
	var pupils := extract_sheet_frame("Player_0_2.png", 40, 56, 0, true)
	if pupils and _count_opaque(pupils) > 2:
		_colorize_luma(pupils, Color(0.15, 0.35, 0.55), Color(0.05, 0.1, 0.2))
		_blit_opaque(out, pupils, Vector2i.ZERO)

	if _count_opaque(out) < 80:
		var guide := extract_sheet_frame("TownNPCs/Guide_Default.png", 40, 56, 0, true)
		if guide:
			return ImageTexture.create_from_image(guide)
		return null
	return ImageTexture.create_from_image(out)


static func build_player_walk_frame(index: int) -> Texture2D:
	## Prioridad: frames del pack boliviano (index 1..8 → walk_01..08).
	var walk_i: int = clampi(index - 1, 0, BOLIVIAN_WALK.size() - 1)
	if index >= 1 and index <= BOLIVIAN_WALK.size():
		walk_i = index - 1
	elif index >= 0 and index < BOLIVIAN_WALK.size():
		walk_i = index
	var bolivian: Texture2D = _load_png_texture(str(BOLIVIAN_WALK[walk_i]))
	if bolivian:
		return bolivian

	## Fallback legacy compuesto
	var out := Image.create(40, 56, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	var skin := Color(0.92, 0.72, 0.55)
	var skin_shadow := Color(0.55, 0.35, 0.25)
	var shirt := Color(0.55, 0.38, 0.22)
	var shirt_shadow := Color(0.28, 0.18, 0.10)
	var pants := Color(0.28, 0.30, 0.38)
	var pants_shadow := Color(0.12, 0.12, 0.16)
	var boots := Color(0.22, 0.16, 0.12)

	var legs := extract_sheet_frame("Player_0_10.png", 40, 56, index, true)
	if legs:
		_colorize_luma(legs, pants, pants_shadow)
		_blit_opaque(out, legs, Vector2i.ZERO)
	var shoes := extract_sheet_frame("Player_0_11.png", 40, 56, index, true)
	if shoes:
		_colorize_luma(shoes, boots, boots.darkened(0.4))
		_blit_opaque(out, shoes, Vector2i.ZERO)
	var body := extract_sheet_frame("Player_0_6.png", 40, 56, index, false)
	if body:
		_colorize_luma(body, shirt, shirt_shadow)
		_blit_opaque(out, body, Vector2i.ZERO)
	var head := extract_sheet_frame("Player_0_0.png", 40, 56, 0, true)
	if head:
		_colorize_luma(head, skin, skin_shadow)
		_blit_opaque(out, head, Vector2i.ZERO)
	for y in range(0, 12):
		for x in range(8, 32):
			var c: Color = out.get_pixel(x, y)
			if c.a > 0.3:
				out.set_pixel(x, y, Color(0.45, 0.32, 0.12).lerp(Color(0.22, 0.14, 0.05), float(y) / 12.0))
	if _count_opaque(out) < 80:
		return null
	return ImageTexture.create_from_image(out)


static func _count_opaque(img: Image) -> int:
	var n: int = 0
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.3:
				n += 1
	return n


static func build_npc_texture(kind: String, frame: int = 0) -> Texture2D:
	var rel: String = str(NPC_SHEETS.get(kind, "TownNPCs/Guide_Default.png"))
	var img := extract_sheet_frame(rel, 40, 56, frame, true)
	if img == null:
		# Probar altura 56 con anchos típicos
		var full := load_image(rel)
		if full == null:
			return null
		var fw: int = full.get_width()
		var fh: int = 56
		if full.get_height() % 56 != 0:
			if full.get_height() % 54 == 0:
				fh = 54
			elif full.get_height() >= 40:
				fh = mini(56, full.get_height())
		img = extract_sheet_frame(rel, fw, fh, frame, true)
	if img == null:
		return null
	return ImageTexture.create_from_image(img)


static func build_enemy_texture(kind: String, frame: int = 0) -> Texture2D:
	var nid: int = int(ENEMY_NPC_ID.get(kind, 1))
	var full := load_image(npc_path(nid))
	if full == null:
		return null
	var fw: int = full.get_width()
	var fh: int = full.get_height()
	# Inferir alto de frame
	if fh % 56 == 0 and fh >= 56:
		fh = 56
	elif fh % 52 == 0 and fh >= 52:
		fh = 52
	elif fh % 48 == 0 and fh >= 48:
		fh = 48
	elif fh > fw * 2:
		# hoja vertical de frames ≈ cuadrados
		fh = fw
	# else single frame
	var img := extract_sheet_frame(npc_path(nid), fw, fh, frame, true)
	if img == null:
		img = full
	return ImageTexture.create_from_image(img)


static func extract_wall_tile(wall_id: int = 2, variant: int = 0) -> Image:
	## Extrae celda de Wall_*.png (Terraria: grilla 36×36, contenido ~32×32).
	var sheet := load_image(wall_path(wall_id))
	if sheet == null:
		sheet = load_image(wall_path(1))
	if sheet == null:
		return null
	var cell: int = 36
	if sheet.get_width() % 36 != 0 and sheet.get_width() % 32 == 0:
		cell = 32
	var cols: int = maxi(1, sheet.get_width() / cell)
	var rows: int = maxi(1, sheet.get_height() / cell)
	# Preferir celdas del centro del sheet (más “pared llena”)
	var solid_variants: Array = []
	for cy in range(rows):
		for cx in range(cols):
			var px: int = cx * cell
			var py: int = cy * cell
			var content: int = mini(32, cell)
			var opaque: int = 0
			for yy in range(content):
				for xx in range(content):
					if px + xx < sheet.get_width() and py + yy < sheet.get_height():
						if sheet.get_pixel(px + xx, py + yy).a > 0.7:
							opaque += 1
			if opaque > content * content * 0.7:
				solid_variants.append(Vector2i(cx, cy))
	var cell_xy: Vector2i
	if solid_variants.is_empty():
		cell_xy = Vector2i(variant % cols, int(variant / cols) % rows)
	else:
		cell_xy = solid_variants[variant % solid_variants.size()] as Vector2i
	var px2: int = cell_xy.x * cell
	var py2: int = cell_xy.y * cell
	var content2: int = mini(32, cell)
	var rw: int = mini(content2, sheet.get_width() - px2)
	var rh: int = mini(content2, sheet.get_height() - py2)
	if rw <= 0 or rh <= 0:
		return null
	var cropped := sheet.get_region(Rect2i(px2, py2, rw, rh))
	# Rellenar transparencia residual
	_fill_transparent_with_neighbor(cropped)
	cropped.resize(32, 32, Image.INTERPOLATE_NEAREST)
	return cropped


static func build_cave_wall_texture(wall_id: int = 2, tiles: int = 6) -> Image:
	## Atlas tileable de paredes de cueva (Wall_*.png del pack). Rápido y opaco.
	var sheet := load_image(wall_path(wall_id))
	if sheet == null:
		sheet = load_image(wall_path(1))
	if sheet == null:
		return null
	var cell: int = 36 if sheet.get_width() >= 72 else 32
	var cols: int = maxi(1, sheet.get_width() / cell)
	var rows: int = maxi(1, sheet.get_height() / cell)
	# Celdas con más opacidad (pared llena)
	var good: Array = []
	for cy in range(rows):
		for cx in range(cols):
			var px: int = cx * cell + 2
			var py: int = cy * cell + 2
			if px + 16 > sheet.get_width() or py + 16 > sheet.get_height():
				continue
			var op: int = 0
			for yy in range(0, 16, 2):
				for xx in range(0, 16, 2):
					if sheet.get_pixel(px + xx, py + yy).a > 0.7:
						op += 1
			if op > 40:
				good.append(Vector2i(cx, cy))
	if good.is_empty():
		good.append(Vector2i(0, 0))
	var out := Image.create(32 * tiles, 32 * tiles, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.14, 0.11, 0.10, 1.0))
	for vy in range(tiles):
		for vx in range(tiles):
			var g: Vector2i = good[(vx + vy * 2) % good.size()] as Vector2i
			var px2: int = g.x * cell + 2
			var py2: int = g.y * cell + 2
			var rw: int = mini(32, sheet.get_width() - px2)
			var rh: int = mini(32, sheet.get_height() - py2)
			if rw < 8 or rh < 8:
				continue
			var cropped := sheet.get_region(Rect2i(px2, py2, rw, rh))
			_fill_transparent_with_neighbor(cropped)
			if cropped.get_width() != 32 or cropped.get_height() != 32:
				cropped.resize(32, 32, Image.INTERPOLATE_NEAREST)
			out.blit_rect(cropped, Rect2i(0, 0, 32, 32), Vector2i(vx * 32, vy * 32))
	return out


static func get_forest_background() -> Texture2D:
	## Paisaje de fondo (colinas / montañas del pack).
	for id in [90, 91, 53, 55, 50, 92]:
		var t: Texture2D = load_texture("Background_%d.png" % id)
		if t:
			return t
	return null


static func get_biome_backgrounds(biome_key: String) -> Array:
	## Capas de parallax por bioma (IDs del pack Terraria).
	## Cada entrada: { "id": int, "scale": float, "y": float, "motion": float }
	match biome_key:
		"desert":
			return [
				{"id": 92, "scale": 1.4, "y": -40.0, "motion": 0.03},
				{"id": 93, "scale": 1.2, "y": 20.0, "motion": 0.05},
			]
		"snow":
			return [
				{"id": 55, "scale": 1.35, "y": -60.0, "motion": 0.03},
				{"id": 56, "scale": 1.2, "y": 10.0, "motion": 0.05},
			]
		"jungle":
			return [
				{"id": 57, "scale": 1.3, "y": -50.0, "motion": 0.03},
				{"id": 50, "scale": 1.15, "y": 0.0, "motion": 0.05},
			]
		"corruption":
			return [
				{"id": 91, "scale": 1.35, "y": -55.0, "motion": 0.03},
				{"id": 90, "scale": 1.2, "y": 5.0, "motion": 0.05},
			]
		_:
			# Bosque / default — montañas lejanas como en capturas
			return [
				{"id": 90, "scale": 1.4, "y": -70.0, "motion": 0.025},
				{"id": 91, "scale": 1.25, "y": -20.0, "motion": 0.04},
				{"id": 53, "scale": 1.15, "y": 30.0, "motion": 0.055},
			]
