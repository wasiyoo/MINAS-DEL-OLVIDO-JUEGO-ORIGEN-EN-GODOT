## Decoraciones procedurales — Árboles anclados al suelo + props World Atlas.
class_name WorldDecoration
extends Node2D

const PROPS_PATH := "res://assets/world_atlas/props.png"
const MIN_TREE_GAP_TILES: int = 4
const TREE_PLACE_CHANCE: float = 0.48

const TREE_CHANCE_BY_BIOME: Dictionary = {
	WorldMap.SurfaceBiome.FOREST: 0.55,
	WorldMap.SurfaceBiome.JUNGLE: 0.68,
	WorldMap.SurfaceBiome.SNOW: 0.42,
	WorldMap.SurfaceBiome.CORRUPTION: 0.36,
	WorldMap.SurfaceBiome.DESERT: 0.04,
	WorldMap.SurfaceBiome.OCEAN: 0.05,
}

const TREE_GAP_BY_BIOME: Dictionary = {
	WorldMap.SurfaceBiome.FOREST: 4,
	WorldMap.SurfaceBiome.JUNGLE: 3,
	WorldMap.SurfaceBiome.SNOW: 5,
	WorldMap.SurfaceBiome.CORRUPTION: 4,
	WorldMap.SurfaceBiome.DESERT: 10,
	WorldMap.SurfaceBiome.OCEAN: 9,
}

# Regiones Props.png (336×272)
const PROP_BUSH_1 := Rect2i(12, 17, 34, 15)
const PROP_BUSH_2 := Rect2i(12, 33, 25, 15)
const PROP_FERN := Rect2i(49, 19, 14, 13)
const PROP_GRASS_TUFT := Rect2i(2, 9, 13, 7)
const PROP_GRASS_TUFT_2 := Rect2i(16, 8, 16, 8)
const PROP_BRANCH_1 := Rect2i(0, 53, 96, 27)
const PROP_BRANCH_2 := Rect2i(0, 117, 96, 27)
const PROP_ROOT_1 := Rect2i(1, 85, 30, 27)
const PROP_ROOT_2 := Rect2i(35, 80, 28, 32)
const PROP_ROOT_3 := Rect2i(73, 80, 23, 26)
const PROP_VINE_1 := Rect2i(119, 86, 18, 36)
const PROP_VINE_2 := Rect2i(0, 149, 31, 58)
const PROP_CRYSTAL_1 := Rect2i(51, 1, 11, 15)
const PROP_CRYSTAL_2 := Rect2i(66, 1, 10, 15)
const PROP_GEM_1 := Rect2i(103, 38, 18, 36)
const PROP_GEM_2 := Rect2i(131, 38, 10, 20)
const PROP_GEM_LG := Rect2i(153, 73, 46, 46)
const PROP_MUSHROOM_SM := Rect2i(17, 240, 31, 32)
const PROP_MUSHROOM_TINY := Rect2i(48, 256, 16, 16)
const PROP_MUSHROOM_LG := Rect2i(35, 178, 88, 94)
const PROP_WATERFALL := Rect2i(80, 0, 64, 32)
const PROP_SWORD := Rect2i(99, 102, 10, 20)
const PROP_STALACTITE := Rect2i(8, 208, 16, 32)

var world: WorldMap
var props_texture: Texture2D
var tree_catalog: TreeCatalog
var trees_root: Node2D
var props_root: Node2D
var _last_tree_x: int = -999
var trees_by_ground: Dictionary = {}  # Vector2i -> SurfaceTree
## Props anclados al suelo (planta, hongo, cactus…): se borran si falta el bloque
var grounded_props: Dictionary = {}  # Vector2i support -> Array[Node2D]
## Props colgando del techo (lianas, estalactitas)
var ceiling_props: Dictionary = {}  # Vector2i support -> Array[Node2D]

const PLANTABLE_BLOCKS: Array = [
	WorldMap.BlockType.GRASS, WorldMap.BlockType.DIRT, WorldMap.BlockType.STONE,
	WorldMap.BlockType.JUNGLE_GRASS, WorldMap.BlockType.CORRUPT_GRASS,
	WorldMap.BlockType.SNOW_BLOCK, WorldMap.BlockType.SAND, WorldMap.BlockType.MUD,
	WorldMap.BlockType.SANDSTONE, WorldMap.BlockType.ASH, WorldMap.BlockType.HARD_STONE,
]


func _init(world_ref: WorldMap) -> void:
	world = world_ref


func _ready() -> void:
	z_index = 0
	tree_catalog = TreeCatalog.new()
	tree_catalog.ensure_loaded()

	trees_root = Node2D.new()
	trees_root.name = "SurfaceTrees"
	trees_root.z_index = 1
	add_child(trees_root)

	props_root = Node2D.new()
	props_root.name = "AnchoredProps"
	props_root.z_index = 1
	add_child(props_root)

	props_texture = load(PROPS_PATH) as Texture2D

	_place_surface_trees()
	if props_texture:
		_decorate_surface()
		_decorate_caves()
		_decorate_deep()
		_place_stalactites()
		_place_ambient_crystals()
	_place_biome_landmarks()
	_decorate_biome_caves()

	# Limpieza final: nada flotando
	_validate_all_props()

	if world and world.has_signal("block_broken"):
		world.block_broken.connect(_on_block_broken)


func find_tree_at(world_point: Vector2) -> SurfaceTree:
	for t in trees_by_ground.values():
		if t is SurfaceTree and is_instance_valid(t) and not t.is_falling:
			if t.contains_point(world_point):
				return t
	return null


func on_block_placed(tile_pos: Vector2i) -> void:
	## Si se rellena el aire donde estaba una planta, se aplasta.
	var below := Vector2i(tile_pos.x, tile_pos.y + 1)
	if grounded_props.has(below):
		_clear_grounded_at(below)
	# Colocar en el techo de una liana
	if ceiling_props.has(tile_pos):
		_clear_ceiling_at(tile_pos)


func try_break_prop_at(world_point: Vector2) -> bool:
	## Cosechar planta/hongo cerca del cursor (como hierba en Terraria).
	var best: Node2D = null
	var best_d: float = 28.0
	for arr in grounded_props.values():
		if not arr is Array:
			continue
		for n in arr:
			if not is_instance_valid(n) or not (n is Node2D):
				continue
			var spr: Node2D = n as Node2D
			var foot: Vector2 = spr.global_position
			if spr is Sprite2D:
				var s: Sprite2D = spr as Sprite2D
				# pie aproximado
				foot = s.global_position + Vector2(s.get_rect().size.x * s.scale.x * 0.5, s.get_rect().size.y * s.scale.y)
			var d: float = foot.distance_to(world_point)
			# También probar centro del sprite
			var d2: float = spr.global_position.distance_to(world_point)
			d = minf(d, d2)
			if d < best_d:
				best_d = d
				best = spr
	if best == null:
		return false
	_harvest_prop(best)
	return true


func _harvest_prop(spr: Node2D) -> void:
	var kind: String = str(spr.get_meta("kind", "plant"))
	var pos: Vector2 = spr.global_position
	if spr is Sprite2D:
		var r: Rect2 = (spr as Sprite2D).get_rect()
		pos = spr.global_position + Vector2(r.size.x * spr.scale.x * 0.5, r.size.y * spr.scale.y * 0.3)
	# Drops según tipo
	match kind:
		"mushroom", "crystal_mushroom":
			GameManager.add_to_inventory("gel", randi_range(1, 2))
			GameFX.spawn_item_drop_popup(get_parent(), pos, "gel", 1)
		"bush", "fern", "grass", "cactus":
			if randf() < 0.35:
				GameManager.add_to_inventory("gel", 1)
				GameFX.spawn_item_drop_popup(get_parent(), pos, "gel", 1)
			elif randf() < 0.12:
				GameManager.add_to_inventory("tela", 1)
				GameFX.spawn_item_drop_popup(get_parent(), pos, "tela", 1)
		"crystal", "gem":
			if randf() < 0.4:
				var gems := ["amatista", "zafiro", "topacio"]
				var g: String = gems[randi() % gems.size()]
				GameManager.add_to_inventory(g, 1)
				GameFX.spawn_item_drop_popup(get_parent(), pos, g, 1)
		_:
			if randf() < 0.2:
				GameManager.add_to_inventory("gel", 1)
	GameFX.spawn_dust_burst(get_parent(), pos, Color(0.4, 0.75, 0.35), 8)
	_remove_prop_node(spr)


func _on_block_broken(_block_type: int, _world_pos: Vector2, tile_pos: Vector2i) -> void:
	# Árboles
	if trees_by_ground.has(tile_pos):
		var tree: SurfaceTree = trees_by_ground[tile_pos]
		if is_instance_valid(tree) and not tree.is_falling:
			tree.fall_from_support()
		trees_by_ground.erase(tile_pos)
	# Plantas sobre este bloque
	_clear_grounded_at(tile_pos)
	# Lianas/estalactitas colgando de este bloque
	_clear_ceiling_at(tile_pos)
	# Si se rompe un bloque, el aire encima ya no tiene suelo para props en tile_pos - 1? 
	# Floor props usan el tile SÓLIDO como support, así que basta con clear grounded_at.


func _clear_grounded_at(tile: Vector2i) -> void:
	if not grounded_props.has(tile):
		return
	var arr: Array = grounded_props[tile]
	for n in arr:
		if is_instance_valid(n):
			_pop_prop(n as Node2D)
	grounded_props.erase(tile)


func _clear_ceiling_at(tile: Vector2i) -> void:
	if not ceiling_props.has(tile):
		return
	var arr: Array = ceiling_props[tile]
	for n in arr:
		if is_instance_valid(n):
			_pop_prop(n as Node2D)
	ceiling_props.erase(tile)


func _pop_prop(spr: Node2D) -> void:
	if not is_instance_valid(spr):
		return
	var pos: Vector2 = spr.global_position
	GameFX.spawn_dust_burst(get_parent(), pos, Color(0.45, 0.7, 0.35), 5)
	_remove_prop_node(spr)


func _remove_prop_node(spr: Node2D) -> void:
	if not is_instance_valid(spr):
		return
	var support: Vector2i = spr.get_meta("support", Vector2i(-1, -1))
	var anchor: String = str(spr.get_meta("anchor", "ground"))
	var dict: Dictionary = grounded_props if anchor == "ground" else ceiling_props
	if dict.has(support):
		var arr: Array = dict[support]
		arr.erase(spr)
		if arr.is_empty():
			dict.erase(support)
		else:
			dict[support] = arr
	# Luces hijas meta-linked
	if spr.has_meta("linked_nodes"):
		for ln in spr.get_meta("linked_nodes"):
			if is_instance_valid(ln):
				ln.queue_free()
	spr.queue_free()


func _register_grounded(spr: Node2D, support: Vector2i, kind: String = "plant") -> void:
	if not is_instance_valid(spr):
		return
	# Validar soporte real
	if not _is_solid_support(support):
		spr.queue_free()
		return
	spr.set_meta("support", support)
	spr.set_meta("anchor", "ground")
	spr.set_meta("kind", kind)
	if not grounded_props.has(support):
		grounded_props[support] = []
	grounded_props[support].append(spr)


func _register_ceiling(spr: Node2D, support: Vector2i, kind: String = "vine") -> void:
	if not is_instance_valid(spr):
		return
	if not _is_solid_support(support):
		spr.queue_free()
		return
	spr.set_meta("support", support)
	spr.set_meta("anchor", "ceiling")
	spr.set_meta("kind", kind)
	if not ceiling_props.has(support):
		ceiling_props[support] = []
	ceiling_props[support].append(spr)


func _is_solid_support(tile: Vector2i) -> bool:
	if not world:
		return false
	if tile.x < 0 or tile.x >= WorldMap.WORLD_WIDTH or tile.y < 0 or tile.y >= WorldMap.WORLD_HEIGHT:
		return false
	var b: int = world.get_block_at(tile)
	return b not in WorldMap.NON_SOLID and b != WorldMap.BlockType.LAVA


func _is_plantable_support(tile: Vector2i) -> bool:
	if not _is_solid_support(tile):
		return false
	var b: int = world.get_block_at(tile)
	return b in PLANTABLE_BLOCKS


func _validate_all_props() -> void:
	## Elimina cualquier prop sin soporte sólido (corrige floaters).
	var to_clear: Array[Vector2i] = []
	for k in grounded_props.keys():
		var tile: Vector2i = k
		if not _is_solid_support(tile):
			to_clear.append(tile)
			continue
		# Debe haber aire encima del soporte (espacio de la planta)
		var above := Vector2i(tile.x, tile.y - 1)
		if above.y >= 0 and world.get_block_at(above) not in WorldMap.NON_SOLID:
			# Enterrado: quitar
			to_clear.append(tile)
	for t in to_clear:
		_clear_grounded_at(t)
	to_clear.clear()
	for k in ceiling_props.keys():
		var tile2: Vector2i = k
		if not _is_solid_support(tile2):
			to_clear.append(tile2)
	for t2 in to_clear:
		_clear_ceiling_at(t2)


func _unregister_tree(tree: SurfaceTree) -> void:
	if trees_by_ground.has(tree.ground_tile) and trees_by_ground[tree.ground_tile] == tree:
		trees_by_ground.erase(tree.ground_tile)


# ═══════════════════════════════════════════════════════════════════════════════
#  SUPERFICIE — Árboles anclados al suelo real
# ═══════════════════════════════════════════════════════════════════════════════

func _place_surface_trees() -> void:
	if not tree_catalog:
		return

	var x: int = 3
	while x < WorldMap.WORLD_WIDTH - 3:
		var ground_y: int = _find_plantable_surface(x)
		if ground_y < 0:
			x += 1
			continue

		var sb: int = world.get_surface_biome(x)
		var min_gap: int = int(TREE_GAP_BY_BIOME.get(sb, MIN_TREE_GAP_TILES))
		if x - _last_tree_x < min_gap:
			x += 1
			continue

		var chance: float = float(TREE_CHANCE_BY_BIOME.get(sb, TREE_PLACE_CHANCE))
		if randf() > chance:
			x += 1
			continue

		# Claro en el spawn
		if abs(x - world.forest_spawn_x) < 5 and randf() < 0.8:
			x += 1
			continue

		# No plantar en bordes de acantilado (suelo debe ser estable a los lados)
		if not _is_stable_ground(x, ground_y):
			x += 1
			continue

		# Espacio libre para la copa (~8–10 tiles)
		if not _has_air_column(x, ground_y, 10):
			x += 1
			continue

		_spawn_tree_at(x, ground_y, sb)
		_last_tree_x = x
		x += randi_range(min_gap, min_gap + 3)


func _find_plantable_surface(x: int) -> int:
	## Primer sólido plantable desde el cielo, con aire/agua encima.
	var plantable := [
		WorldMap.BlockType.GRASS, WorldMap.BlockType.DIRT, WorldMap.BlockType.STONE,
		WorldMap.BlockType.JUNGLE_GRASS, WorldMap.BlockType.CORRUPT_GRASS,
		WorldMap.BlockType.SNOW_BLOCK, WorldMap.BlockType.SAND, WorldMap.BlockType.MUD,
		WorldMap.BlockType.SANDSTONE,
	]
	# Preferir la altura de superficie generada (más fiable que el primer sólido)
	var sy: int = world.get_surface_y(x)
	# El top block está en sy - 1
	var top_y: int = sy - 1
	if top_y < 1 or top_y >= WorldMap.WORLD_HEIGHT - 1:
		return -1

	var block: int = world.world_data[x][top_y]
	if block in plantable:
		# Confirmar que arriba es aire
		if top_y > 0 and world.world_data[x][top_y - 1] == WorldMap.BlockType.AIR:
			return top_y
	# Fallback: escanear
	for y in range(2, mini(WorldMap.WORLD_HEIGHT - 2, WorldMap.SURFACE_HEIGHT + 40)):
		var b: int = world.world_data[x][y]
		if b in plantable:
			if y > 0 and world.world_data[x][y - 1] == WorldMap.BlockType.AIR:
				return y
			break
		if b not in WorldMap.NON_SOLID and b not in plantable:
			break
	return -1


func _is_stable_ground(x: int, ground_y: int) -> bool:
	## Evita pináculos de 1 tile: vecinos deben ser sólidos cerca.
	var solid_neighbors: int = 0
	for dx in [-1, 0, 1]:
		var nx: int = x + dx
		if nx < 0 or nx >= WorldMap.WORLD_WIDTH:
			continue
		var b: int = world.world_data[nx][ground_y]
		if b not in WorldMap.NON_SOLID:
			solid_neighbors += 1
		# También el de debajo
		if ground_y + 1 < WorldMap.WORLD_HEIGHT:
			var below: int = world.world_data[nx][ground_y + 1]
			if below not in WorldMap.NON_SOLID:
				solid_neighbors += 1
	return solid_neighbors >= 3


func _has_air_column(x: int, ground_y: int, height: int) -> bool:
	for dy in range(1, height + 1):
		var cy: int = ground_y - dy
		if cy < 0:
			return false
		if world.world_data[x][cy] != WorldMap.BlockType.AIR:
			return false
	return true


func _spawn_tree_at(tile_x: int, ground_tile_y: int, sb: int = WorldMap.SurfaceBiome.FOREST) -> void:
	var biome_key: String = TreeCatalog.surface_biome_to_key(sb)
	var id: String = tree_catalog.pick_tree_for_biome(biome_key)
	var frame_idx: int = tree_catalog.pick_growth_frame_index(id, true)
	var tex: Texture2D = tree_catalog.get_frame(id, frame_idx)
	if not tex:
		return
	var bottom_pad: int = tree_catalog.get_frame_bottom_pad(id, frame_idx)

	# Cara superior del tile de suelo (no el centro del tile)
	var ground_y: float = float(ground_tile_y) * WorldMap.TILE_SIZE
	var ground_x: float = float(tile_x) * WorldMap.TILE_SIZE + WorldMap.TILE_SIZE * 0.5
	# Micro-offset SOLO si el suelo vecino está a la misma altura (evita colgar en bordes)
	var x_off: float = 0.0
	if _is_stable_ground(tile_x, ground_tile_y):
		var left_ok: bool = tile_x > 0 and world.get_surface_y(tile_x - 1) == world.get_surface_y(tile_x)
		var right_ok: bool = tile_x < WorldMap.WORLD_WIDTH - 1 and world.get_surface_y(tile_x + 1) == world.get_surface_y(tile_x)
		if left_ok and right_ok:
			x_off = randf_range(-4.0, 4.0)
	ground_x += x_off

	# Frames 64×96: tamaño equilibrado (ni arbusto ni gigante).
	# scale ~2.3 → ~220px ≈ 7 tiles; jugador ~2 tiles → proporción Terraria razonable.
	var tree_scale: float = randf_range(2.1, 2.75)
	if sb == WorldMap.SurfaceBiome.JUNGLE:
		tree_scale *= 1.12
	elif sb == WorldMap.SurfaceBiome.DESERT or sb == WorldMap.SurfaceBiome.OCEAN:
		tree_scale *= 0.8
	elif sb == WorldMap.SurfaceBiome.SNOW:
		tree_scale *= 1.05
	elif sb == WorldMap.SurfaceBiome.CORRUPTION:
		tree_scale *= 0.95

	var tree := SurfaceTree.new()
	tree.name = "Tree_%s_%d" % [id, tile_x]
	# +2 px para hundir ligeramente el pie en el pasto
	tree.position = Vector2(ground_x, ground_y + 2.0)
	tree.z_index = randi_range(-1, 1)

	var mod: Color = TreeCatalog.get_modulate(id)
	match sb:
		WorldMap.SurfaceBiome.SNOW:
			mod = mod.lerp(Color(0.85, 0.92, 1.0), 0.25)
		WorldMap.SurfaceBiome.CORRUPTION:
			mod = mod.lerp(Color(0.75, 0.45, 0.95), 0.35)
		WorldMap.SurfaceBiome.JUNGLE:
			mod = mod.lerp(Color(0.55, 1.0, 0.55), 0.15)
		WorldMap.SurfaceBiome.DESERT:
			mod = mod.lerp(Color(1.0, 0.9, 0.6), 0.2)
	mod = mod.darkened(randf_range(0.0, 0.06))

	var ground_tile := Vector2i(tile_x, ground_tile_y)
	tree.setup(tex, tree_scale, randf() > 0.5, mod, true, bottom_pad, id, ground_tile)
	tree.chopped_down.connect(_unregister_tree)
	trees_root.add_child(tree)
	trees_by_ground[ground_tile] = tree

	if id in ["crystal_birch", "goldleaf", "dragonwood"]:
		_add_tree_glow(tree, id)


func _add_tree_glow(tree: Node2D, id: String) -> void:
	var col := Color(1.0, 0.85, 0.35)
	var energy := 0.55
	match id:
		"goldleaf":
			col = Color(1.0, 0.85, 0.35)
		"crystal_birch":
			col = Color(0.65, 0.85, 1.0)
			energy = 0.65
		"dragonwood":
			col = Color(0.85, 0.25, 0.35)
			energy = 0.45
	var light := GameFX.make_point_light(col, 0.85, energy)
	light.position = Vector2(0, -40)
	tree.add_child(light)


# ═══════════════════════════════════════════════════════════════════════════════
#  SUPERFICIE — Props
# ═══════════════════════════════════════════════════════════════════════════════

func _decorate_surface() -> void:
	for x in range(2, WorldMap.WORLD_WIDTH - 2):
		var top_y: int = world.get_surface_y(x) - 1
		if top_y < 1:
			continue
		if world.world_data[x][top_y - 1] != WorldMap.BlockType.AIR:
			continue
		_try_place_surface_prop(x, top_y)


func _try_place_surface_prop(x: int, y: int) -> void:
	## y = tile de suelo (sólido). Planta solo si es plantable y hay aire encima.
	var support := Vector2i(x, y)
	if not _is_plantable_support(support):
		return
	if y < 1 or world.world_data[x][y - 1] != WorldMap.BlockType.AIR:
		return
	var sb: int = world.get_surface_biome(x)
	var roll := randf()
	var world_pos := Vector2(
		x * WorldMap.TILE_SIZE + WorldMap.TILE_SIZE / 2.0,
		float(y) * WorldMap.TILE_SIZE
	)

	match sb:
		WorldMap.SurfaceBiome.DESERT:
			if roll < 0.12:
				_place_prop(world_pos, PROP_GRASS_TUFT, randf_range(1.0, 1.5), support, "grass")
			if roll < 0.03:
				_place_cactus(world_pos, support)
		WorldMap.SurfaceBiome.OCEAN:
			if roll < 0.14:
				var grass := PROP_GRASS_TUFT if randf() > 0.5 else PROP_GRASS_TUFT_2
				var spr := _place_prop(world_pos, grass, randf_range(1.4, 2.0), support, "grass")
				if spr:
					spr.modulate = Color(0.75, 0.90, 0.55)
		WorldMap.SurfaceBiome.SNOW:
			if roll < 0.18:
				var spr := _place_prop(world_pos, PROP_GRASS_TUFT, randf_range(1.2, 1.7), support, "grass")
				if spr:
					spr.modulate = Color(0.85, 0.92, 1.0)
			if roll < 0.025:
				_place_snowman(world_pos, support)
		WorldMap.SurfaceBiome.JUNGLE:
			if roll < 0.22:
				var spr := _place_prop(world_pos, PROP_FERN, randf_range(1.9, 2.8), support, "fern")
				if spr:
					spr.modulate = Color(0.35, 0.95, 0.40)
			elif roll < 0.38:
				var region := PROP_BUSH_1 if randf() > 0.5 else PROP_BUSH_2
				var spr := _place_prop(world_pos, region, randf_range(1.7, 2.4), support, "bush")
				if spr:
					spr.modulate = Color(0.25, 0.85, 0.35)
			elif roll < 0.48:
				var spr := _place_prop(world_pos, PROP_MUSHROOM_SM, randf_range(1.4, 2.0), support, "mushroom")
				if spr:
					spr.modulate = Color(0.95, 0.45, 0.55)
		WorldMap.SurfaceBiome.CORRUPTION:
			if roll < 0.14:
				var spr := _place_prop(world_pos, PROP_MUSHROOM_SM, randf_range(1.5, 2.2), support, "mushroom")
				if spr:
					spr.modulate = Color(0.75, 0.30, 0.95)
			elif roll < 0.24:
				var spr := _place_prop(world_pos, PROP_FERN, randf_range(1.5, 2.0), support, "fern")
				if spr:
					spr.modulate = Color(0.55, 0.25, 0.70)
			elif roll < 0.30:
				var spr := _place_prop(world_pos, PROP_CRYSTAL_1, randf_range(1.6, 2.2), support, "crystal")
				if spr:
					spr.modulate = Color(0.80, 0.35, 1.0)
		_:
			if roll < 0.12:
				var region := PROP_BUSH_1 if randf() > 0.5 else PROP_BUSH_2
				_place_prop(world_pos, region, randf_range(1.6, 2.2), support, "bush")
			elif roll < 0.28:
				_place_prop(world_pos, PROP_FERN, randf_range(1.6, 2.2), support, "fern")
			elif roll < 0.48:
				var grass2 := PROP_GRASS_TUFT if randf() > 0.5 else PROP_GRASS_TUFT_2
				_place_prop(world_pos, grass2, randf_range(1.9, 2.6), support, "grass")
			elif roll < 0.54:
				var mush := PROP_MUSHROOM_SM if randf() > 0.4 else PROP_MUSHROOM_TINY
				_place_prop(world_pos, mush, randf_range(1.3, 1.8), support, "mushroom")


# ═══════════════════════════════════════════════════════════════════════════════
#  CUEVAS
# ═══════════════════════════════════════════════════════════════════════════════

func _decorate_caves() -> void:
	for x in range(3, WorldMap.WORLD_WIDTH - 3, 2):
		for y in range(WorldMap.SURFACE_HEIGHT + 5, WorldMap.WORLD_HEIGHT - 5, 2):
			if world.world_data[x][y] != WorldMap.BlockType.AIR:
				continue
			if y + 1 < WorldMap.WORLD_HEIGHT and world.world_data[x][y + 1] not in WorldMap.NON_SOLID:
				if world.world_data[x][y + 1] != WorldMap.BlockType.LAVA:
					_try_place_floor_prop(x, y)
			if y > 0 and world.world_data[x][y - 1] not in WorldMap.NON_SOLID:
				_try_place_ceiling_prop(x, y)


func _try_place_floor_prop(x: int, y: int) -> void:
	## y = tile de aire; soporte = (x, y+1)
	var support := Vector2i(x, y + 1)
	if not _is_solid_support(support):
		return
	if world.world_data[x][y] != WorldMap.BlockType.AIR:
		return
	var biome := world.get_biome(y)
	var sb: int = world.get_surface_biome(x)
	var world_pos := Vector2(
		x * WorldMap.TILE_SIZE + WorldMap.TILE_SIZE / 2.0,
		float(y + 1) * WorldMap.TILE_SIZE
	)
	var roll := randf()
	if sb == WorldMap.SurfaceBiome.JUNGLE and roll < 0.10:
		var spr := _place_prop(world_pos, PROP_MUSHROOM_SM, randf_range(1.4, 2.1), support, "mushroom")
		if spr:
			spr.modulate = Color(0.40, 1.0, 0.45)
		return
	if sb == WorldMap.SurfaceBiome.CORRUPTION and roll < 0.09:
		var spr := _place_prop(world_pos, PROP_MUSHROOM_SM, randf_range(1.5, 2.2), support, "mushroom")
		if spr:
			spr.modulate = Color(0.70, 0.25, 0.95)
		return
	if sb == WorldMap.SurfaceBiome.SNOW and roll < 0.07:
		var spr := _place_prop(world_pos, PROP_CRYSTAL_1, randf_range(1.5, 2.3), support, "crystal")
		if spr:
			spr.modulate = Color(0.55, 0.85, 1.0)
		return
	match biome:
		WorldMap.Biome.SHALLOW_MINES:
			if roll < 0.07:
				_place_prop(world_pos, PROP_MUSHROOM_SM, randf_range(1.4, 2.0), support, "mushroom")
		WorldMap.Biome.STONE_CAVES:
			if roll < 0.04:
				var spr := _place_prop(world_pos, PROP_MUSHROOM_LG, randf_range(0.95, 1.35), support, "mushroom")
				if spr and sb == WorldMap.SurfaceBiome.SNOW:
					spr.modulate = Color(0.45, 0.75, 1.15)
			elif roll < 0.10:
				_place_prop(world_pos, PROP_MUSHROOM_SM, randf_range(1.3, 1.9), support, "mushroom")
		WorldMap.Biome.ANCIENT_MINES:
			if roll < 0.04:
				_place_prop(world_pos, PROP_SWORD, randf_range(1.4, 2.0), support, "relic")
			elif roll < 0.09:
				_place_prop(world_pos, PROP_MUSHROOM_SM, randf_range(1.4, 1.9), support, "mushroom")
		WorldMap.Biome.LAVA_DEPTHS:
			if roll < 0.05:
				var spr := _place_prop(world_pos, PROP_CRYSTAL_2, randf_range(1.4, 2.0), support, "crystal")
				if spr:
					spr.modulate = Color(1.2, 0.45, 0.15)


func _try_place_ceiling_prop(x: int, y: int) -> void:
	## y = aire; techo soporte = (x, y-1)
	var support := Vector2i(x, y - 1)
	if not _is_solid_support(support):
		return
	var biome := world.get_biome(y)
	var sb: int = world.get_surface_biome(x)
	var world_pos := Vector2(
		x * WorldMap.TILE_SIZE + WorldMap.TILE_SIZE / 2.0,
		float(y) * WorldMap.TILE_SIZE
	)
	var roll := randf()
	var vine_chance: float = 0.06
	if sb == WorldMap.SurfaceBiome.JUNGLE:
		vine_chance = 0.16
	elif sb == WorldMap.SurfaceBiome.CORRUPTION:
		vine_chance = 0.10

	if roll < 0.04:
		var root_opts: Array[Rect2i] = [PROP_ROOT_1, PROP_ROOT_2, PROP_ROOT_3]
		var region: Rect2i = root_opts[randi() % root_opts.size()]
		var spr := _place_prop_ceiling(world_pos + Vector2(0, 2), region, randf_range(1.3, 1.9), support, "root")
		if spr:
			if sb == WorldMap.SurfaceBiome.JUNGLE:
				spr.modulate = Color(0.35, 0.95, 0.40, 0.9)
			elif sb == WorldMap.SurfaceBiome.CORRUPTION:
				spr.modulate = Color(0.70, 0.35, 0.85, 0.88)
			else:
				spr.modulate = Color(0.85, 0.90, 0.80, 0.85)
	elif roll < vine_chance:
		var region2 := PROP_VINE_1 if randf() > 0.5 else PROP_VINE_2
		var spr2 := _place_prop_ceiling(world_pos + Vector2(0, 4), region2, randf_range(1.2, 2.0), support, "vine")
		if spr2:
			if sb == WorldMap.SurfaceBiome.JUNGLE:
				spr2.modulate = Color(0.25, 1.0, 0.40, 0.92)
			elif sb == WorldMap.SurfaceBiome.CORRUPTION:
				spr2.modulate = Color(0.65, 0.20, 0.90, 0.85)
			else:
				spr2.modulate = Color(0.70, 0.85, 0.65, 0.80)
	elif roll < vine_chance + 0.03 and biome != WorldMap.Biome.LAVA_DEPTHS:
		var region3 := PROP_BRANCH_1 if randf() > 0.5 else PROP_BRANCH_2
		_place_prop_ceiling(world_pos + Vector2(0, 2), region3, randf_range(0.9, 1.4), support, "branch")


func _decorate_deep() -> void:
	for x in range(3, WorldMap.WORLD_WIDTH - 3, 3):
		for y in range(WorldMap.SURFACE_HEIGHT + 210, WorldMap.WORLD_HEIGHT - 5, 3):
			if world.world_data[x][y] != WorldMap.BlockType.AIR:
				continue
			if y + 1 >= WorldMap.WORLD_HEIGHT:
				continue
			if world.world_data[x][y + 1] in WorldMap.NON_SOLID:
				continue
			if world.world_data[x][y + 1] == WorldMap.BlockType.LAVA:
				continue
			if randf() < 0.06:
				_place_crystal_with_light(x, y)


func _place_crystal_with_light(x: int, y: int) -> void:
	var support := Vector2i(x, y + 1)
	if not _is_solid_support(support):
		return
	var world_pos := Vector2(
		x * WorldMap.TILE_SIZE + WorldMap.TILE_SIZE / 2.0,
		float(y + 1) * WorldMap.TILE_SIZE
	)
	var gem_opts: Array[Rect2i] = [PROP_GEM_1, PROP_GEM_2, PROP_GEM_LG, PROP_CRYSTAL_1]
	var region: Rect2i = gem_opts[randi() % gem_opts.size()]
	var spr := _place_prop(world_pos, region, randf_range(1.4, 2.2), support, "crystal")
	if spr:
		spr.modulate = Color(1.15, 0.55, 0.45, 0.95)
		var light := GameFX.make_point_light(Color(0.95, 0.35, 0.20), 0.55, 0.55)
		light.global_position = world_pos + Vector2(0, -8)
		add_child(light)
		spr.set_meta("linked_nodes", [light])


func _place_stalactites() -> void:
	for x in range(2, WorldMap.WORLD_WIDTH - 2, 2):
		for y in range(WorldMap.SURFACE_HEIGHT + 8, WorldMap.WORLD_HEIGHT - 5, 3):
			if world.world_data[x][y] != WorldMap.BlockType.AIR:
				continue
			if y <= 0 or world.world_data[x][y - 1] in WorldMap.NON_SOLID:
				continue
			if randf() < 0.04:
				var world_pos := Vector2(
					x * WorldMap.TILE_SIZE + WorldMap.TILE_SIZE / 2.0,
					float(y) * WorldMap.TILE_SIZE + 2
				)
				_place_stalactite_sprite(world_pos, Vector2i(x, y - 1))


func _place_stalactite_sprite(pos: Vector2, support: Vector2i) -> void:
	var height := randi_range(6, 16)
	var width := randi_range(3, 6)
	var img := Image.create(width * 2, height, false, Image.FORMAT_RGBA8)
	for y in range(height):
		var w_at_y: int = maxi(1, int(float(width) * (1.0 - float(y) / float(height))))
		var cx: int = width
		for dx in range(-w_at_y, w_at_y + 1):
			var px: int = cx + dx
			if px >= 0 and px < width * 2:
				var v := randf_range(-0.04, 0.04)
				var base_c := Color(0.45 + v, 0.43 + v, 0.48 + v, 0.90)
				if y > height - 3:
					base_c = base_c.lightened(0.15)
				img.set_pixel(px, y, base_c)
	var spr := Sprite2D.new()
	spr.texture = ImageTexture.create_from_image(img)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.centered = false
	spr.position = pos + Vector2(-width, 0)
	spr.scale = Vector2(2.0, 2.0)
	if props_root:
		props_root.add_child(spr)
	else:
		add_child(spr)
	_register_ceiling(spr, support, "stalactite")


func _place_ambient_crystals() -> void:
	## Cristales pegados a un bloque sólido adyacente (no flotando en el aire).
	for x in range(3, WorldMap.WORLD_WIDTH - 3, 4):
		for y in range(WorldMap.SURFACE_HEIGHT + 30, WorldMap.WORLD_HEIGHT - 5, 4):
			if world.world_data[x][y] != WorldMap.BlockType.AIR:
				continue
			var support := Vector2i(-1, -1)
			# Preferir suelo debajo
			if y + 1 < WorldMap.WORLD_HEIGHT and world.world_data[x][y + 1] not in WorldMap.NON_SOLID:
				support = Vector2i(x, y + 1)
			else:
				# O pared lateral con mineral cerca
				for dx in [-1, 1]:
					if world.world_data[x + dx][y] not in WorldMap.NON_SOLID:
						support = Vector2i(x + dx, y)
						break
			if support.x < 0:
				continue
			var has_mineral := false
			for dx2 in [-1, 0, 1]:
				for dy2 in [-1, 0, 1]:
					var nx: int = x + dx2
					var ny: int = y + dy2
					if nx >= 0 and nx < WorldMap.WORLD_WIDTH and ny >= 0 and ny < WorldMap.WORLD_HEIGHT:
						var block: int = world.world_data[nx][ny]
						if block in [WorldMap.BlockType.GOLD, WorldMap.BlockType.IRON,
									WorldMap.BlockType.COPPER, WorldMap.BlockType.COAL]:
							has_mineral = true
							break
				if has_mineral:
					break
			if has_mineral and randf() < 0.15:
				var foot_y: float = float(support.y) * WorldMap.TILE_SIZE if support.y > y else float(y + 1) * WorldMap.TILE_SIZE
				if support.y == y:
					# pared: colocar en el aire junto a la pared, anclado a ella
					foot_y = float(y + 1) * WorldMap.TILE_SIZE
					# si no hay suelo, skip
					if y + 1 >= WorldMap.WORLD_HEIGHT or world.world_data[x][y + 1] in WorldMap.NON_SOLID:
						continue
					support = Vector2i(x, y + 1)
					foot_y = float(y + 1) * WorldMap.TILE_SIZE
				var world_pos := Vector2(
					x * WorldMap.TILE_SIZE + WorldMap.TILE_SIZE / 2.0,
					foot_y
				)
				var region := PROP_CRYSTAL_1 if randf() > 0.5 else PROP_CRYSTAL_2
				var spr := _place_prop(world_pos, region, randf_range(1.6, 2.4), support, "crystal")
				if spr:
					spr.modulate = Color(1.0, 0.85, 0.50, 0.80)


func _place_prop(pos: Vector2, region: Rect2i, scale_factor: float = 1.0, support: Vector2i = Vector2i(-1, -1), kind: String = "plant") -> Sprite2D:
	# Compensar zoom Terraria: props un poco más chicos
	scale_factor *= 0.78
	## Pie del prop en `pos` (cara superior del suelo). Requiere support válido.
	if not props_texture:
		return null
	if support.x < 0 or not _is_solid_support(support):
		return null
	var atlas_tex := AtlasTexture.new()
	atlas_tex.atlas = props_texture
	atlas_tex.region = Rect2(region)
	atlas_tex.filter_clip = true

	var spr := Sprite2D.new()
	spr.texture = atlas_tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.centered = false
	spr.scale = Vector2(scale_factor, scale_factor)
	spr.position = pos + Vector2(-region.size.x * 0.5 * scale_factor, -region.size.y * scale_factor)
	if randf() > 0.5:
		spr.flip_h = true
	if props_root:
		props_root.add_child(spr)
	else:
		add_child(spr)
	_register_grounded(spr, support, kind)
	return spr


func _place_prop_ceiling(pos: Vector2, region: Rect2i, scale_factor: float = 1.0, support: Vector2i = Vector2i(-1, -1), kind: String = "vine") -> Sprite2D:
	## Cuelga desde el techo: top del prop en `pos`.
	if not props_texture:
		return null
	if support.x < 0 or not _is_solid_support(support):
		return null
	var atlas_tex := AtlasTexture.new()
	atlas_tex.atlas = props_texture
	atlas_tex.region = Rect2(region)
	atlas_tex.filter_clip = true
	var spr := Sprite2D.new()
	spr.texture = atlas_tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.centered = false
	spr.scale = Vector2(scale_factor, scale_factor)
	spr.position = pos + Vector2(-region.size.x * 0.5 * scale_factor, 0)
	if randf() > 0.5:
		spr.flip_h = true
	if props_root:
		props_root.add_child(spr)
	else:
		add_child(spr)
	_register_ceiling(spr, support, kind)
	return spr


# ═══════════════════════════════════════════════════════════════════════════════
#  LANDMARKS POR BIOMA (cactus, nieve, cristales) — arte procedural
# ═══════════════════════════════════════════════════════════════════════════════

func _place_biome_landmarks() -> void:
	for x in range(4, WorldMap.WORLD_WIDTH - 4, 2):
		var sb: int = world.get_surface_biome(x)
		var gy: int = _find_plantable_surface(x)
		if gy < 0:
			continue
		var support := Vector2i(x, gy)
		if not _is_plantable_support(support):
			continue
		var pos := Vector2(
			x * WorldMap.TILE_SIZE + WorldMap.TILE_SIZE / 2.0,
			float(gy) * WorldMap.TILE_SIZE
		)
		match sb:
			WorldMap.SurfaceBiome.DESERT:
				if randf() < 0.07:
					_place_cactus(pos, support)
			WorldMap.SurfaceBiome.SNOW:
				if randf() < 0.035:
					_place_snowman(pos, support)
			WorldMap.SurfaceBiome.OCEAN:
				if randf() < 0.04:
					_place_cactus(pos, support)


func _place_cactus(pos: Vector2, support: Vector2i = Vector2i(-1, -1)) -> void:
	if support.x < 0 or not _is_solid_support(support):
		return
	var h: int = randi_range(14, 26)
	var w: int = 8
	var img := Image.create(w + 10, h + 4, false, Image.FORMAT_RGBA8)
	var green := Color(0.28, 0.72, 0.28)
	var dark := Color(0.18, 0.52, 0.18)
	# Tallo
	for y in range(h):
		for x in range(3, 6):
			img.set_pixel(x + 5, y + 2, green if (x + y) % 3 != 0 else dark)
	# Brazos
	if h > 16 and randf() > 0.3:
		for x in range(0, 5):
			img.set_pixel(x + 2, int(h * 0.45), green)
			img.set_pixel(x + 2, int(h * 0.45) + 1, dark)
		for y in range(int(h * 0.25), int(h * 0.45)):
			img.set_pixel(2, y + 2, green)
	if h > 18 and randf() > 0.4:
		for x in range(5, 10):
			img.set_pixel(x + 5, int(h * 0.55), green)
		for y in range(int(h * 0.35), int(h * 0.55)):
			img.set_pixel(14, y + 2, green)
	var spr := Sprite2D.new()
	spr.texture = ImageTexture.create_from_image(img)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.centered = false
	spr.scale = Vector2(2.0, 2.0)
	spr.position = pos + Vector2(-(w + 10), -float(h + 4) * 2.0)
	spr.z_index = 1
	if props_root:
		props_root.add_child(spr)
	else:
		add_child(spr)
	_register_grounded(spr, support, "cactus")


func _place_snowman(pos: Vector2, support: Vector2i = Vector2i(-1, -1)) -> void:
	if support.x < 0 or not _is_solid_support(support):
		return
	var img := Image.create(16, 22, false, Image.FORMAT_RGBA8)
	var white := Color(0.95, 0.97, 1.0)
	var gray := Color(0.75, 0.80, 0.88)
	# Base / medio / cabeza
	for c in [Vector2i(8, 17), Vector2i(8, 11), Vector2i(8, 5)]:
		var r: int = 5 if c.y > 14 else (4 if c.y > 8 else 3)
		for x in range(16):
			for y in range(22):
				if Vector2(x, y).distance_to(Vector2(c)) < float(r):
					img.set_pixel(x, y, white if (x + y) % 5 != 0 else gray)
	# Ojos y nariz
	img.set_pixel(6, 4, Color(0.1, 0.1, 0.12))
	img.set_pixel(10, 4, Color(0.1, 0.1, 0.12))
	img.set_pixel(8, 6, Color(1.0, 0.55, 0.15))
	img.set_pixel(9, 6, Color(1.0, 0.45, 0.1))
	# Sombrero
	for x in range(5, 12):
		img.set_pixel(x, 1, Color(0.12, 0.12, 0.14))
		img.set_pixel(x, 2, Color(0.18, 0.18, 0.22))
	var spr := Sprite2D.new()
	spr.texture = ImageTexture.create_from_image(img)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.centered = false
	spr.scale = Vector2(2.2, 2.2)
	spr.position = pos + Vector2(-18, -48)
	spr.z_index = 1
	if props_root:
		props_root.add_child(spr)
	else:
		add_child(spr)
	_register_grounded(spr, support, "snowman")


func _decorate_biome_caves() -> void:
	## Cuevas con personalidad fuerte: cristal azul, jungla neón, corrupción, lava.
	for x in range(4, WorldMap.WORLD_WIDTH - 4, 3):
		var sb: int = world.get_surface_biome(x)
		for y in range(WorldMap.SURFACE_HEIGHT + 20, WorldMap.WORLD_HEIGHT - 8, 3):
			if world.world_data[x][y] != WorldMap.BlockType.AIR:
				continue
			var depth := world.get_biome(y)
			var pos := Vector2(
				x * WorldMap.TILE_SIZE + WorldMap.TILE_SIZE / 2.0,
				float(y) * WorldMap.TILE_SIZE + WorldMap.TILE_SIZE / 2.0
			)

			# ── Bioma cristalino (bajo nieve / costa, cavernas medias) ──
			if sb in [WorldMap.SurfaceBiome.SNOW, WorldMap.SurfaceBiome.OCEAN] \
					and depth in [WorldMap.Biome.STONE_CAVES, WorldMap.Biome.ANCIENT_MINES]:
				if y + 1 < WorldMap.WORLD_HEIGHT and world.world_data[x][y + 1] not in WorldMap.NON_SOLID:
					var floor_sup := Vector2i(x, y + 1)
					var foot := Vector2(pos.x, float(y + 1) * WorldMap.TILE_SIZE)
					if randf() < 0.09:
						_place_crystal_mushroom(foot, false, floor_sup)
					elif randf() < 0.06:
						_place_glow_crystal(foot, Color(0.45, 0.80, 1.0), Color(0.5, 0.85, 1.0), floor_sup)

			# ── Jungla subterránea neón ──
			if sb == WorldMap.SurfaceBiome.JUNGLE \
					and depth in [WorldMap.Biome.SHALLOW_MINES, WorldMap.Biome.STONE_CAVES, WorldMap.Biome.ANCIENT_MINES]:
				if y > 0 and world.world_data[x][y - 1] not in WorldMap.NON_SOLID and randf() < 0.12:
					if props_texture:
						var region := PROP_VINE_1 if randf() > 0.5 else PROP_VINE_2
						var ceil_sup := Vector2i(x, y - 1)
						var spr := _place_prop_ceiling(
							Vector2(pos.x, float(y) * WorldMap.TILE_SIZE),
							region, randf_range(1.4, 2.2), ceil_sup, "vine"
						)
						if spr:
							spr.modulate = Color(0.20, 1.0, 0.35, 0.95)
				if y + 1 < WorldMap.WORLD_HEIGHT and world.world_data[x][y + 1] not in WorldMap.NON_SOLID and randf() < 0.07:
					if props_texture:
						var floor_sup2 := Vector2i(x, y + 1)
						var foot2 := Vector2(pos.x, float(y + 1) * WorldMap.TILE_SIZE)
						var spr2 := _place_prop(foot2, PROP_MUSHROOM_SM, randf_range(1.5, 2.2), floor_sup2, "mushroom")
						if spr2:
							spr2.modulate = Color(0.35, 1.0, 0.55)
							if randf() < 0.35:
								var light := GameFX.make_point_light(Color(0.35, 1.0, 0.45), 0.45, 0.4)
								light.global_position = foot2 + Vector2(0, -10)
								add_child(light)
								spr2.set_meta("linked_nodes", [light])

			# ── Corrupción púrpura ──
			if sb == WorldMap.SurfaceBiome.CORRUPTION \
					and depth != WorldMap.Biome.LAVA_DEPTHS and depth != WorldMap.Biome.SURFACE:
				if y + 1 < WorldMap.WORLD_HEIGHT and world.world_data[x][y + 1] not in WorldMap.NON_SOLID:
					var floor_sup3 := Vector2i(x, y + 1)
					var foot3 := Vector2(pos.x, float(y + 1) * WorldMap.TILE_SIZE)
					if randf() < 0.06:
						_place_glow_crystal(foot3, Color(0.75, 0.25, 1.0), Color(0.70, 0.30, 0.95), floor_sup3)
					if randf() < 0.05 and props_texture:
						var spr3 := _place_prop(foot3, PROP_MUSHROOM_LG, randf_range(0.7, 1.1), floor_sup3, "mushroom")
						if spr3:
							spr3.modulate = Color(0.65, 0.20, 0.90)

			# ── Inframundo rojo ──
			if depth == WorldMap.Biome.LAVA_DEPTHS:
				if y + 1 < WorldMap.WORLD_HEIGHT and world.world_data[x][y + 1] not in WorldMap.NON_SOLID:
					var floor_sup4 := Vector2i(x, y + 1)
					var foot4 := Vector2(pos.x, float(y + 1) * WorldMap.TILE_SIZE)
					if randf() < 0.05:
						_place_glow_crystal(foot4, Color(1.0, 0.40, 0.10), Color(1.0, 0.35, 0.08), floor_sup4)
				if y + 1 < WorldMap.WORLD_HEIGHT and world.world_data[x][y + 1] == WorldMap.BlockType.LAVA and randf() < 0.08:
					_place_lava_ember(pos)


func _place_crystal_mushroom(pos: Vector2, tiny: bool, support: Vector2i) -> void:
	if not _is_solid_support(support):
		return
	var h: int = 28 if not tiny else 16
	var w: int = 18 if not tiny else 10
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var stem := Color(0.45, 0.70, 0.85)
	var cap := Color(0.35, 0.65, 1.0)
	var cap_l := Color(0.65, 0.85, 1.0)
	for yy in range(h / 3, h):
		for xx in range(w / 2 - 2, w / 2 + 2):
			img.set_pixel(xx, yy, stem)
	var cy: int = h / 3
	for xx in range(w):
		for yy in range(0, cy + 2):
			var d: float = absf(xx - w / 2.0) / (w * 0.5) + absf(yy - cy * 0.5) / float(cy)
			if d < 1.0:
				img.set_pixel(xx, yy, cap if d > 0.4 else cap_l)
	var spr := Sprite2D.new()
	spr.texture = ImageTexture.create_from_image(img)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.centered = false
	spr.scale = Vector2(2.0, 2.0)
	spr.position = pos + Vector2(-w, -float(h) * 2.0)
	spr.z_index = 1
	if props_root:
		props_root.add_child(spr)
	else:
		add_child(spr)
	var light := GameFX.make_point_light(Color(0.45, 0.80, 1.0), 0.7, 0.55)
	light.global_position = pos + Vector2(0, -20)
	add_child(light)
	var glow := GameFX.make_additive_glow(Color(0.4, 0.75, 1.0), 90.0, 0.18)
	glow.global_position = pos + Vector2(0, -16)
	add_child(glow)
	spr.set_meta("linked_nodes", [light, glow])
	_register_grounded(spr, support, "crystal_mushroom")


func _place_glow_crystal(pos: Vector2, color: Color, light_col: Color, support: Vector2i) -> void:
	if not _is_solid_support(support):
		return
	var spr: Sprite2D = null
	if props_texture:
		var region := PROP_CRYSTAL_1 if randf() > 0.5 else PROP_GEM_1
		spr = _place_prop(pos, region, randf_range(1.5, 2.4), support, "crystal")
		if spr:
			spr.modulate = color
	var light := GameFX.make_point_light(light_col, 0.6, 0.5)
	light.global_position = pos + Vector2(0, -8)
	add_child(light)
	if spr:
		spr.set_meta("linked_nodes", [light])


func _place_lava_ember(pos: Vector2) -> void:
	var img := Image.create(6, 6, false, Image.FORMAT_RGBA8)
	for x in range(6):
		for y in range(6):
			var d: float = Vector2(x, y).distance_to(Vector2(3, 3)) / 3.0
			if d < 1.0:
				img.set_pixel(x, y, Color(1.0, 0.45 + (1.0 - d) * 0.4, 0.1, 1.0 - d * 0.5))
	var spr := Sprite2D.new()
	spr.texture = ImageTexture.create_from_image(img)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(2.5, 2.5)
	spr.position = pos
	spr.z_index = 2
	add_child(spr)
	var light := GameFX.make_point_light(Color(1.0, 0.4, 0.1), 0.5, 0.65)
	light.global_position = pos
	add_child(light)
	var glow := GameFX.make_additive_glow(Color(1.0, 0.35, 0.05), 70.0, 0.22)
	glow.global_position = pos
	add_child(glow)
