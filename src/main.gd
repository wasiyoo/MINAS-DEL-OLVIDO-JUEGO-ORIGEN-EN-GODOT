## Escena principal v4 — Mundo, Jugador, Enemigos, HUD, Parallax, FX y ambient.
extends Node2D

const TREES_BG_PATH := "res://assets/world_atlas/trees_bg.png"
const ROCKS_BG_PATH := "res://assets/world_atlas/rocks_bg.png"

var world: WorldMap
var player: PlayerCharacter
var hud: GameHUD
var enemies_node: Node2D
var decorations: WorldDecoration
var furniture: FurnitureSystem
var world_loot: WorldLoot
var merchant: MerchantNPC
var story: StoryManager
var altars: AltarSystem
var don_cleto: DonCleto
var mamita: MamitaSocavon
var kari: KariPalliri
var jukumari: Jukumari
var parallax_bg: ParallaxBackground
var _sombra_spawn_cd: float = 8.0
var _supay_spawned: bool = false
var _safe_purge_cd: float = 0.0
var canvas_modulate: CanvasModulate
var crafting_ui: CraftingUI
var fade_rect: ColorRect
var ambient_particles: GPUParticles2D
var sky_layer: ParallaxLayer = null
var biome_sky_sprites: Array = []  # Sprite2D strips por bioma
var cave_bg_sprite: Sprite2D = null
var cave_fill_sprite: Sprite2D = null  # relleno opaco detrás de la pared
var cave_bg_layer: ParallaxLayer = null
var trees_parallax_layer: ParallaxLayer = null
var rocks_parallax_layer: ParallaxLayer = null
var mountain_layers: Array = []  # ParallaxLayer de superficie a ocultar en cueva
var sun_sprite: Sprite2D = null
var moon_sprite: Sprite2D = null
var stars_sprite: Sprite2D = null
var cloud_layer: ParallaxLayer = null
var cloud_sprites: Array = []
var sun_glow: Sprite2D = null
var day_time: float = 0.32  # 0–1 ciclo (arranca de día, no amanecer crudo)
const DAY_LENGTH_SEC: float = 480.0  # 8 min por día completo
var _last_depth_milestone: int = -1
var _last_biome_toast: String = ""
var play_time_sec: float = 0.0
var _save_toast_cd: float = 0.0
var _autosave_cd: float = 180.0  # autoguardado cada 3 min
var pause_menu: PauseMenu = null

# Mundo en SubViewport: CanvasModulate + luces NO afectan a la UI
var world_viewport: SubViewport
var world_root: Node2D
var _loading_layer: CanvasLayer
var _loading_status: Label
var _loading_bar: ProgressBar


func _ready() -> void:
	_setup_world_viewport()
	_show_ingame_loading()
	await _boot_world_async()
	_hide_ingame_loading()
	var loading_save: bool = SaveManager.load_requested and not SaveManager.pending_save_data.is_empty()
	_create_parallax_bg()
	_create_furniture()
	if not loading_save:
		_create_decorations()
	else:
		# En carga no re-sembramos flora procedural (evita plantas en huecos minados)
		decorations = null
	_create_world_loot()
	_create_player()
	if furniture and player:
		player.set_furniture(furniture)
	if world_loot and player:
		world_loot.set_player(player)
		player.set_world_loot(world_loot)
	_create_merchant()
	_create_story_and_altars()
	_create_story_npcs()
	if not loading_save:
		_create_enemies()
	else:
		# Enemigos frescos lejos del jugador (el save no guarda IA)
		_create_enemies()
	_create_ambient_particles()
	_create_hud()
	_create_crafting_ui()
	_create_pause_menu()
	_create_fade()
	_wire_signals()
	if loading_save:
		_apply_loaded_save(SaveManager.pending_save_data)
		SaveManager.clear_boot_flags()
		_post_load_polish()
		_play_intro_fade()
		GameManager.toast_message.emit("Partida cargada — [Esc] pausa · [F5] guardar", Color(0.55, 0.85, 1.0))
	else:
		SaveManager.clear_boot_flags()
		_play_intro_fade()
		if story:
			story.start_intro()
		# Primer guardado de seguridad tras un rato de juego
		_autosave_cd = 120.0


func _show_ingame_loading() -> void:
	_loading_layer = CanvasLayer.new()
	_loading_layer.layer = 100
	_loading_layer.name = "BootLoading"
	add_child(_loading_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.03, 0.03, 1)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	# Arte de fondo si existe
	var wall := TextureRect.new()
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wall.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wall.modulate = Color(0.45, 0.4, 0.36)
	if ResourceLoader.exists("res://assets/ui/main_menu.png"):
		wall.texture = load("res://assets/ui/main_menu.png") as Texture2D
	root.add_child(wall)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -320
	panel.offset_right = 320
	panel.offset_top = -90
	panel.offset_bottom = 90
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.05, 0.04, 0.96)
	st.set_corner_radius_all(12)
	st.border_color = Color(0.85, 0.58, 0.18)
	st.set_border_width_all(2)
	st.shadow_color = Color(0, 0, 0, 0.55)
	st.shadow_size = 14
	st.content_margin_left = 22
	st.content_margin_right = 22
	st.content_margin_top = 18
	st.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", st)
	root.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var title := Label.new()
	title.text = "MINAS DEL OLVIDO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.95, 0.78, 0.28))
	vb.add_child(title)
	_loading_status = Label.new()
	_loading_status.text = "Generando el Cerro Rico…"
	_loading_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_status.add_theme_font_size_override("font_size", 15)
	_loading_status.add_theme_color_override("font_color", Color(0.92, 0.88, 0.75))
	vb.add_child(_loading_status)
	_loading_bar = ProgressBar.new()
	_loading_bar.custom_minimum_size = Vector2(0, 20)
	_loading_bar.max_value = 100
	_loading_bar.value = 0
	_loading_bar.show_percentage = true
	var bg_s := StyleBoxFlat.new()
	bg_s.bg_color = Color(0.12, 0.1, 0.08)
	bg_s.set_corner_radius_all(5)
	_loading_bar.add_theme_stylebox_override("background", bg_s)
	var fill_s := StyleBoxFlat.new()
	fill_s.bg_color = Color(0.9, 0.55, 0.15)
	fill_s.set_corner_radius_all(5)
	_loading_bar.add_theme_stylebox_override("fill", fill_s)
	vb.add_child(_loading_bar)


func _set_boot_progress(pct: float, msg: String) -> void:
	if _loading_bar:
		_loading_bar.value = pct
	if _loading_status:
		_loading_status.text = msg


func _hide_ingame_loading() -> void:
	if _loading_layer and is_instance_valid(_loading_layer):
		_loading_layer.queue_free()
		_loading_layer = null


func _boot_world_async() -> void:
	_create_darkness()
	# Mundo con generación diferida
	world = WorldMap.new()
	world.name = "World"
	world.defer_generation = true
	_world_add(world)
	await get_tree().process_frame

	if SaveManager.load_requested and not SaveManager.pending_save_data.is_empty():
		var wd: Dictionary = SaveManager.pending_save_data.get("world", {})
		_set_boot_progress(20, "Reconstruyendo galerías guardadas…")
		await get_tree().process_frame
		world.apply_world_from_save(wd)
		_set_boot_progress(70, "Restaurando el socavón…")
		await get_tree().process_frame
		_set_boot_progress(100, "Listo")
		await get_tree().process_frame
	else:
		const GEN_STEPS: int = 9
		for step in range(GEN_STEPS):
			var msg: String = world.generate_step(step, -1)
			_set_boot_progress((float(step + 1) / float(GEN_STEPS)) * 100.0, msg)
			await get_tree().process_frame
			# Ceder frames extra en pasos pesados (caves, ores, tilemap)
			if step in [3, 4, 5, 7]:
				await get_tree().process_frame


func _apply_loaded_save(data: Dictionary) -> void:
	SaveManager.apply_game_manager_state(data)
	if data.has("day_time"):
		day_time = float(data["day_time"])
	if data.has("play_time_sec"):
		play_time_sec = float(data["play_time_sec"])
	var pd: Dictionary = data.get("player", {})
	if player and pd:
		var loaded_pos := Vector2(float(pd.get("x", 0)), float(pd.get("y", 0)))
		var loaded_spawn := Vector2(float(pd.get("spawn_x", pd.get("x", 0))), float(pd.get("spawn_y", pd.get("y", 0))))
		# Posición de exploración se respeta; el punto de reaparición se ancla a suelo continuo
		player.global_position = loaded_pos
		if world:
			player.spawn_position = world.resolve_safe_spawn(loaded_spawn)
		else:
			player.spawn_position = loaded_spawn
		player.velocity = Vector2.ZERO
		if player.get("invuln_timer") != null:
			player.invuln_timer = 2.0
	# Muebles
	var fd: Dictionary = data.get("furniture", {})
	if furniture and fd:
		for w in fd.get("walls", []):
			if w is Dictionary:
				var tile := Vector2i(int(w.get("x", 0)), int(w.get("y", 0)))
				var wid: String = str(w.get("id", "wood"))
				var item := "pared_madera"
				match wid:
					"stone": item = "pared_piedra_fondo"
					"brick": item = "pared_ladrillo_fondo"
					"dirt": item = "pared_tierra_fondo"
				furniture.place(item, tile)
		for it in fd.get("items", []):
			if it is Dictionary:
				var origin := Vector2i(int(it.get("x", 0)), int(it.get("y", 0)))
				var iid: String = str(it.get("item_id", ""))
				if iid != "":
					furniture.place(iid, origin)
	if story:
		story._intro_done = true


func _post_load_polish() -> void:
	## Limpia hostiles pegados al punto de carga y da un respiro.
	if not player or not enemies_node:
		return
	var safe_r: float = 160.0
	for child in enemies_node.get_children():
		if not is_instance_valid(child):
			continue
		if child is Critter:
			continue
		if child is CharacterBody2D and child.has_method("take_damage"):
			if child.global_position.distance_to(player.global_position) < safe_r:
				child.queue_free()


func _do_autosave() -> void:
	## Guardado silencioso periódico (sin spamear toasts).
	if GameManager.is_player_dead:
		return
	if pause_menu and pause_menu.is_open:
		return
	SaveManager.save_game(self, true)


# ═══════════════════════════════════════════════════════════════════════════════
#  VIEWPORT DE JUEGO (aisla oscuridad y PointLight2D de la UI)
# ═══════════════════════════════════════════════════════════════════════════════

func _setup_world_viewport() -> void:
	var game_layer := CanvasLayer.new()
	game_layer.layer = 0
	game_layer.name = "GameCanvas"
	add_child(game_layer)

	var container := SubViewportContainer.new()
	container.name = "WorldViewportContainer"
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_STOP
	# No tintar el viewport del mundo desde el contenedor (UI queda limpia)
	container.modulate = Color.WHITE
	game_layer.add_child(container)

	world_viewport = SubViewport.new()
	world_viewport.name = "WorldViewport"
	world_viewport.size = Vector2i(1280, 720)
	world_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world_viewport.handle_input_locally = true
	world_viewport.physics_object_picking = true
	world_viewport.audio_listener_enable_2d = true
	world_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	world_viewport.transparent_bg = false
	world_viewport.disable_3d = true
	container.add_child(world_viewport)

	world_root = Node2D.new()
	world_root.name = "WorldRoot"
	world_viewport.add_child(world_root)


func _world_add(node: Node) -> void:
	world_root.add_child(node)


# ═══════════════════════════════════════════════════════════════════════════════
#  CREACIÓN DE NODOS
# ═══════════════════════════════════════════════════════════════════════════════

func _create_darkness() -> void:
	# Solo afecta al mundo del SubViewport — la UI no se tiñe
	canvas_modulate = CanvasModulate.new()
	canvas_modulate.color = Color(1.0, 1.0, 1.0)
	_world_add(canvas_modulate)


func _create_world() -> void:
	## Legacy: la generación real es _boot_world_async()
	world = WorldMap.new()
	world.name = "World"
	_world_add(world)


func _create_player() -> void:
	var spawn := world.get_spawn_position()
	player = PlayerCharacter.new()
	player.name = "Player"
	player.position = spawn
	_world_add(player)
	player.set_world(world)
	if decorations:
		player.set_decorations(decorations)
	# Límites de cámara al mundo
	if player.camera:
		player.camera.limit_right = WorldMap.WORLD_WIDTH * WorldMap.TILE_SIZE
		player.camera.limit_bottom = WorldMap.WORLD_HEIGHT * WorldMap.TILE_SIZE + 200


## Radio seguro (tiles) alrededor del spawn: sin hostiles. Amplio como Terraria spawn protection.
const SAFE_SPAWN_TILES: float = 90.0
const SAFE_SURFACE_DEPTH: int = 70  # hostiles solo bajo superficie+70 cerca del spawn


func _create_enemies() -> void:
	enemies_node = Node2D.new()
	enemies_node.name = "Enemies"
	_world_add(enemies_node)

	var sw := WorldMap.SURFACE_HEIGHT
	var SAFE: float = SAFE_SPAWN_TILES

	# Subsuelo — bien lejos del spawn
	for pos in world.get_enemy_spawn_positions(sw + SAFE_SURFACE_DEPTH, sw + 95, 14, -1, SAFE):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_minero(pos)
	for pos in world.get_enemy_spawn_positions(sw + SAFE_SURFACE_DEPTH, sw + 100, 10, -1, SAFE):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_topo(pos)

	# Cavernas
	for pos in world.get_enemy_spawn_positions(sw + 95, sw + 155, 20, -1, SAFE):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_minero(pos)

	# Cavernas profundas + guardianes
	for pos in world.get_enemy_spawn_positions(sw + 155, sw + 245, 8, -1, SAFE * 0.6):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_guardian(pos)
	for pos in world.get_enemy_spawn_positions(sw + 155, sw + 245, 14, -1, SAFE * 0.6):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_minero(pos)

	# Inframundo
	for pos in world.get_enemy_spawn_positions(sw + 250, sw + 360, 16, -1, 24.0):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_esbirro_lava(pos)

	# Corrupción / Jungla
	for pos in world.get_enemy_spawn_positions(sw + 40, sw + 100, 8, WorldMap.SurfaceBiome.CORRUPTION, SAFE):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_minero(pos)
	for pos in world.get_enemy_spawn_positions(sw + 40, sw + 95, 6, WorldMap.SurfaceBiome.JUNGLE, SAFE):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_topo(pos)

	_spawn_surface_critters()

	# Progresión — solo profundo / lejos
	for pos in world.get_enemy_spawn_positions(sw + SAFE_SURFACE_DEPTH + 10, sw + 200, 14, -1, SAFE):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_bat(pos + Vector2(0, -20))
	for pos in world.get_enemy_spawn_positions(sw + SAFE_SURFACE_DEPTH, sw + 120, 8, -1, SAFE):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_slime(pos, "forest")
	for pos in world.get_enemy_spawn_positions(sw + 40, sw + 130, 6, WorldMap.SurfaceBiome.SNOW, SAFE):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_slime(pos, "ice")
	for pos in world.get_enemy_spawn_positions(sw + 40, sw + 150, 8, WorldMap.SurfaceBiome.CORRUPTION, SAFE):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_slime(pos, "corrupt")
			_spawn_corruptor(pos + Vector2(randf_range(-40, 40), 0))
	for pos in world.get_enemy_spawn_positions(sw + 260, sw + 360, 6, -1, 24.0):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_slime(pos, "lava")
	for pos in world.get_enemy_spawn_positions(sw + 50, sw + 110, 6, WorldMap.SurfaceBiome.JUNGLE, SAFE):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_slime(pos, "forest")

	var m: float = GameManager.get_enemy_spawn_mult()
	var ara_n: int = maxi(4, int(10.0 * m))
	var ani_n: int = maxi(3, int(7.0 * m))
	var gus_n: int = maxi(3, int(8.0 * m))
	var som_n: int = maxi(2, int(5.0 * m))
	for pos in world.get_enemy_spawn_positions(sw + SAFE_SURFACE_DEPTH + 20, sw + 240, ara_n, -1, SAFE):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_arana(pos + Vector2(0, -28))
	for pos in world.get_enemy_spawn_positions(sw + 160, sw + 245, ani_n, -1, SAFE * 0.6):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_anima(pos)
	for pos in world.get_enemy_spawn_positions(sw + 250, sw + 360, gus_n, -1, 24.0):
		if not _is_in_spawn_safe_zone(pos):
			_spawn_gusano(pos)
	for pos in world.get_enemy_spawn_positions(sw + 120, sw + 280, som_n, -1, SAFE):
		if randf() < 0.45 * m and not _is_in_spawn_safe_zone(pos):
			_spawn_sombra(pos)

	# Cinturón de seguridad final: borrar cualquier hostil que se haya colado
	call_deferred("_purge_hostiles_near_spawn")


func _is_in_spawn_safe_zone(pos: Vector2) -> bool:
	if not world:
		return false
	var sp: Vector2 = world.get_spawn_position()
	var dx_tiles: float = absf(pos.x - sp.x) / float(WorldMap.TILE_SIZE)
	var dy_tiles: float = absf(pos.y - sp.y) / float(WorldMap.TILE_SIZE)
	# Cilindro ancho + profundo bajo el spawn
	if dx_tiles < SAFE_SPAWN_TILES and dy_tiles < float(SAFE_SURFACE_DEPTH):
		return true
	if pos.distance_to(sp) < SAFE_SPAWN_TILES * float(WorldMap.TILE_SIZE) * 0.75:
		return true
	return false


func _purge_hostiles_near_spawn() -> void:
	if not enemies_node or not world:
		return
	var sp: Vector2 = world.get_spawn_position()
	var safe_r: float = SAFE_SPAWN_TILES * float(WorldMap.TILE_SIZE)
	for child in enemies_node.get_children():
		if not is_instance_valid(child):
			continue
		# Critters pacíficos (conejo/ave) se permiten
		if child is Critter:
			var ck: Critter = child as Critter
			if ck.kind == Critter.Kind.RABBIT or ck.kind == Critter.Kind.BIRD or ck.kind == Critter.Kind.SNOW_FLUFF:
				continue
			# Cualquier slime/bicho hostil-looking cerca: fuera
			if child.global_position.distance_to(sp) < safe_r:
				child.queue_free()
			continue
		# Todos los CharacterBody2D hostiles
		if child is CharacterBody2D and child.has_method("take_damage"):
			if _is_in_spawn_safe_zone(child.global_position):
				child.queue_free()


func _spawn_bat(pos: Vector2) -> void:
	var e := Murcielago.new()
	e.player = player
	e.global_position = pos
	enemies_node.add_child(e)


func _spawn_slime(pos: Vector2, variant: String) -> void:
	var e := SlimeHostil.new()
	e.setup_variant(variant)
	e.player = player
	e.global_position = pos
	enemies_node.add_child(e)


func _spawn_corruptor(pos: Vector2) -> void:
	var e := Corruptor.new()
	e.player = player
	e.global_position = pos
	enemies_node.add_child(e)


func _spawn_minero(pos: Vector2) -> void:
	var enemy := MineroErrante.new()
	enemy.player = player
	enemy.global_position = pos
	enemy.z_index = 4
	enemies_node.add_child(enemy)


func _spawn_topo(pos: Vector2) -> void:
	var enemy := TopoCiego.new()
	enemy.player = player
	enemy.world = world
	enemy.global_position = pos
	enemy.z_index = 4
	enemies_node.add_child(enemy)


func _spawn_guardian(pos: Vector2) -> void:
	var enemy := GuardianMina.new()
	enemy.player = player
	enemy.global_position = pos
	enemy.z_index = 4
	enemies_node.add_child(enemy)


func _spawn_esbirro_lava(pos: Vector2) -> void:
	var enemy := EsbirroLava.new()
	enemy.player = player
	enemy.global_position = pos
	enemy.z_index = 4
	enemies_node.add_child(enemy)


func _spawn_sombra(pos: Vector2) -> void:
	var e := SombraSocavon.new()
	e.player = player
	e.global_position = pos
	enemies_node.add_child(e)


func _spawn_arana(pos: Vector2) -> void:
	var e := AranaSocavon.new()
	e.player = player
	e.global_position = pos
	enemies_node.add_child(e)


func _spawn_anima(pos: Vector2) -> void:
	var e := AnimaMitayo.new()
	e.player = player
	e.global_position = pos
	enemies_node.add_child(e)


func _spawn_gusano(pos: Vector2) -> void:
	var e := GusanoRoca.new()
	e.player = player
	e.global_position = pos
	enemies_node.add_child(e)


func _spawn_supay(pos: Vector2) -> void:
	var e := Supay.new()
	e.player = player
	e.global_position = pos
	enemies_node.add_child(e)
	_supay_spawned = true


func _spawn_surface_critters() -> void:
	## Solo fauna pacífica cerca del spawn. Sin slimes/bichos hostiles en el home.
	if not world or not enemies_node:
		return
	var spawn_x: int = world.forest_spawn_x
	var x: int = 6
	while x < WorldMap.WORLD_WIDTH - 6:
		var sb: int = world.get_surface_biome(x)
		var sy: int = world.get_surface_y(x)
		# Critter CharacterBody: un poco sobre el suelo para que la física apoye
		var pos := Vector2(
			float(x) * WorldMap.TILE_SIZE + WorldMap.TILE_SIZE * 0.5,
			float(sy - 1) * WorldMap.TILE_SIZE
		)
		if world.get_block_at(Vector2i(x, sy - 1)) != WorldMap.BlockType.AIR:
			x += randi_range(4, 10)
			continue
		var near_home: bool = absf(float(x - spawn_x)) < SAFE_SPAWN_TILES
		var roll := randf()
		var kind: int = -1
		if near_home:
			# Zona home: SOLO conejos y aves
			if sb == WorldMap.SurfaceBiome.SNOW:
				if roll < 0.18:
					kind = Critter.Kind.SNOW_FLUFF
				elif roll < 0.28:
					kind = Critter.Kind.BIRD
			else:
				if roll < 0.18:
					kind = Critter.Kind.RABBIT
				elif roll < 0.30:
					kind = Critter.Kind.BIRD
		else:
			match sb:
				WorldMap.SurfaceBiome.FOREST:
					if roll < 0.12:
						kind = Critter.Kind.RABBIT
					elif roll < 0.22:
						kind = Critter.Kind.BIRD
					# Sin slimes en superficie del bosque (hostiles van bajo tierra)
				WorldMap.SurfaceBiome.DESERT:
					if roll < 0.12:
						kind = Critter.Kind.DESERT_BUG
					elif roll < 0.20:
						kind = Critter.Kind.BIRD
				WorldMap.SurfaceBiome.SNOW:
					if roll < 0.14:
						kind = Critter.Kind.SNOW_FLUFF
					elif roll < 0.22:
						kind = Critter.Kind.BIRD
				WorldMap.SurfaceBiome.JUNGLE:
					if roll < 0.12:
						kind = Critter.Kind.JUNGLE_BUG
					elif roll < 0.22:
						kind = Critter.Kind.BIRD
				WorldMap.SurfaceBiome.CORRUPTION:
					if roll < 0.14:
						kind = Critter.Kind.CORRUPT_BLOB
					elif roll < 0.22:
						kind = Critter.Kind.BIRD
				WorldMap.SurfaceBiome.OCEAN:
					if roll < 0.12:
						kind = Critter.Kind.BIRD
					elif roll < 0.18:
						kind = Critter.Kind.RABBIT
		if kind >= 0:
			var c := Critter.new()
			c.setup(kind as Critter.Kind, player)
			c.global_position = pos
			if kind == Critter.Kind.BIRD:
				c.global_position.y -= randf_range(40.0, 100.0)
				c.base_y = c.global_position.y
			enemies_node.add_child(c)
			x += randi_range(10, 20)
		else:
			x += randi_range(4, 10)


func _create_furniture() -> void:
	furniture = FurnitureSystem.new()
	furniture.setup(world)
	_world_add(furniture)


func _create_world_loot() -> void:
	world_loot = WorldLoot.new()
	world_loot.setup(world)
	_world_add(world_loot)


func _create_story_and_altars() -> void:
	story = StoryManager.new()
	story.setup(player, world)
	add_child(story)  # UI fuera del SubViewport
	altars = AltarSystem.new()
	altars.setup(world)
	altars.set_player(player)
	altars.set_story(story)
	_world_add(altars)


func _find_ground_top_y(tile_x: int, start_y: int = 0) -> float:
	## Devuelve la Y mundial de la cara superior del primer suelo sólido usable.
	## (get_surface_y es la línea de gen; el césped está en surface_y-1 → no usarlo crudo.)
	tile_x = clampi(tile_x, 1, WorldMap.WORLD_WIDTH - 2)
	var y0: int = clampi(start_y, 0, WorldMap.WORLD_HEIGHT - 3)
	for y in range(y0, WorldMap.WORLD_HEIGHT - 2):
		var b: int = world.get_block_at(Vector2i(tile_x, y))
		if b in WorldMap.NON_SOLID or b == WorldMap.BlockType.PLATFORM:
			continue
		# Bloque sólido: la cara superior es y * TILE_SIZE
		# Debe haber aire (o poco sólido) arriba para poder pararse
		if y > 0:
			var above: int = world.get_block_at(Vector2i(tile_x, y - 1))
			if above not in WorldMap.NON_SOLID and above != WorldMap.BlockType.PLATFORM:
				continue
		return float(y) * float(WorldMap.TILE_SIZE)
	# Fallback
	var sy: int = world.get_surface_y(tile_x)
	return float(maxi(0, sy - 1)) * float(WorldMap.TILE_SIZE)


func _place_npc_on_ground(npc: Node2D, tile_x: int, start_y: int = 0) -> void:
	## Pies del NPC (y=0 del Area2D) exactamente en la cara superior del suelo.
	tile_x = clampi(tile_x, 4, WorldMap.WORLD_WIDTH - 4)
	var ground_top: float = _find_ground_top_y(tile_x, start_y)
	npc.global_position = Vector2(
		float(tile_x) * float(WorldMap.TILE_SIZE) + float(WorldMap.TILE_SIZE) * 0.5,
		ground_top
	)


func _create_story_npcs() -> void:
	don_cleto = DonCleto.new()
	don_cleto.player = player
	don_cleto.story = story
	# Bajo tierra cerca del spawn (busca suelo desde esa profundidad)
	var sx: int = world.forest_spawn_x + 18
	_place_npc_on_ground(don_cleto, sx, world.get_surface_y(sx) + 8)
	_world_add(don_cleto)

	mamita = MamitaSocavon.new()
	mamita.player = player
	mamita.story = story
	var mx: int = world.forest_spawn_x - 40
	_place_npc_on_ground(mamita, mx, WorldMap.SURFACE_HEIGHT + 60)
	_world_add(mamita)

	kari = KariPalliri.new()
	kari.player = player
	kari.story = story
	var kx: int = world.forest_spawn_x + 55
	_place_npc_on_ground(kari, kx, WorldMap.SURFACE_HEIGHT + 10)
	_world_add(kari)

	jukumari = Jukumari.new()
	jukumari.player = player
	jukumari.story = story
	var jx: int = world.forest_spawn_x - 70
	_place_npc_on_ground(jukumari, jx, WorldMap.SURFACE_HEIGHT + 100)
	_world_add(jukumari)


func _create_merchant() -> void:
	merchant = MerchantNPC.new()
	merchant.player = player
	# Superficie, a la derecha del spawn — pies EN el césped
	var mx: int = clampi(world.forest_spawn_x + 5, 4, WorldMap.WORLD_WIDTH - 4)
	_place_npc_on_ground(merchant, mx, 0)
	_world_add(merchant)
	call_deferred("_toast_guide_hint")


func _toast_guide_hint() -> void:
	await get_tree().create_timer(5.5).timeout
	if SaveManager.load_requested:
		return
	GameManager.toast_message.emit(
		"👤 El Guía está cerca del spawn — [F] hablar  ·  [Esc] pausa",
		Color(0.65, 0.9, 1.0)
	)


func _create_decorations() -> void:
	decorations = WorldDecoration.new(world)
	decorations.name = "Decorations"
	_world_add(decorations)
	if player:
		player.set_decorations(decorations)


func _create_ambient_particles() -> void:
	## Partículas de ambiente densas (polen/polvo/nieve) — mundo “vivo”.
	ambient_particles = GPUParticles2D.new()
	ambient_particles.name = "AmbientDust"
	ambient_particles.amount = 70
	ambient_particles.lifetime = 5.0
	ambient_particles.preprocess = 3.0
	ambient_particles.emitting = true
	ambient_particles.z_index = 8
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(520, 320, 0)
	mat.direction = Vector3(0.15, -0.25, 0)
	mat.spread = 180.0
	mat.initial_velocity_min = 3.0
	mat.initial_velocity_max = 22.0
	mat.gravity = Vector3(0, 6, 0)
	mat.scale_min = 1.2
	mat.scale_max = 2.8
	mat.color = Color(0.90, 0.88, 0.72, 0.40)
	ambient_particles.process_material = mat
	_world_add(ambient_particles)


func _create_pause_menu() -> void:
	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_menu.save_requested.connect(_do_save)
	pause_menu.load_requested.connect(_on_pause_load)
	pause_menu.quit_to_menu_requested.connect(_on_quit_to_menu)
	pause_menu.quit_game_requested.connect(_on_quit_game)
	# Botón de pausa en el HUD (HUD ya es PROCESS_MODE_ALWAYS)
	if hud and hud.has_method("set_pause_callback"):
		hud.set_pause_callback(_toggle_pause)


func _toggle_pause() -> void:
	# No pausar durante intro / diálogos de historia
	if story and is_instance_valid(story) and story.visible:
		var blocking = story.get("_blocking")
		if blocking == true:
			return
	if GameManager.is_player_dead:
		return
	if pause_menu:
		pause_menu.toggle()


func _on_pause_load() -> void:
	if not SaveManager.request_load_game():
		GameManager.toast_message.emit("No hay partida para cargar", Color(1.0, 0.7, 0.4))
		return
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/loading_screen.tscn")


func _on_quit_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_quit_game() -> void:
	get_tree().paused = false
	get_tree().quit()


func _create_hud() -> void:
	hud = GameHUD.new()
	hud.name = "HUD"
	# Fuera del SubViewport → colores normales siempre
	add_child(hud)


func _create_crafting_ui() -> void:
	crafting_ui = CraftingUI.new()
	crafting_ui.name = "CraftingUI"
	crafting_ui.furniture = furniture
	crafting_ui.player_ref = player
	add_child(crafting_ui)


func _create_fade() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 100
	cl.name = "FadeLayer"
	add_child(cl)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0.02, 0.02, 0.04, 1.0)
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(fade_rect)


func _play_intro_fade() -> void:
	# Con intro narrativa, el fade se acorta (story cubre la pantalla)
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, 0.8).set_ease(Tween.EASE_IN_OUT)


# ═══════════════════════════════════════════════════════════════════════════════
#  GAME LOOP
# ═══════════════════════════════════════════════════════════════════════════════

func _process(delta: float) -> void:
	if not player or not world:
		return

	# Tiempo de juego + autoguardado
	play_time_sec += delta
	_save_toast_cd = maxf(0.0, _save_toast_cd - delta)
	if pause_menu == null or not pause_menu.is_open:
		_autosave_cd -= delta
		if _autosave_cd <= 0.0:
			_autosave_cd = 180.0
			_do_autosave()

	# Ciclo día/noche
	day_time = fmod(day_time + delta / DAY_LENGTH_SEC, 1.0)
	var day_factor: float = _daylight_factor(day_time)  # 1 = mediodía, 0 = medianoche

	if ambient_particles:
		ambient_particles.global_position = player.global_position

	var tp := world.world_to_tile(player.global_position)
	var surface_y := float(world.get_surface_y(tp.x))
	var sb := world.get_surface_biome(tp.x)
	var depth_layer := world.get_biome(tp.y)
	var depth_below: float = float(tp.y) - surface_y

	# ── Factor de oscuridad 0 = día en superficie, 1 = cueva a oscuras ──
	var cave: float = _compute_cave_darkness(tp, surface_y, depth_below)
	# Linterna del casco reduce un poco la "oscuridad mecánica" para spawns espectrales
	var light_relief: float = 0.0
	if player.light and player.light.enabled:
		light_relief = clampf(player.light.energy * 0.12, 0.0, 0.22)
	GameManager.darkness_level = clampf(cave - light_relief, 0.0, 1.0)

	# Oxígeno en Fase 4 (Corazón Ígneo / lava depths)
	var deep_o2: bool = depth_layer == WorldMap.Biome.LAVA_DEPTHS or depth_below >= 240.0
	GameManager.set_oxygen_zone(deep_o2)

	# Protección de spawn: sin daño de enemigos + purga de hostiles
	GameManager.spawn_protection = _is_in_spawn_safe_zone(player.global_position)
	_update_darkness_spawns(delta, cave, depth_layer)
	_safe_purge_cd -= delta
	if _safe_purge_cd <= 0.0:
		_safe_purge_cd = 1.2
		if GameManager.spawn_protection:
			_purge_hostiles_near_spawn()

	# Hitos de progresión (Fase 5): profundidad y bioma
	_update_progression_milestones(depth_below, depth_layer)

	# Tinte diurno por bioma + hora del día
	var day_tint := Color(1.0, 1.0, 1.0)
	var dust_col := Color(0.9, 0.88, 0.75, 0.28)
	match sb:
		WorldMap.SurfaceBiome.DESERT:
			day_tint = Color(1.05, 0.98, 0.82)
			dust_col = Color(0.95, 0.85, 0.55, 0.30)
		WorldMap.SurfaceBiome.SNOW:
			day_tint = Color(0.88, 0.94, 1.05)
			dust_col = Color(0.9, 0.95, 1.0, 0.45)
		WorldMap.SurfaceBiome.JUNGLE:
			day_tint = Color(0.88, 1.02, 0.88)
			dust_col = Color(0.55, 0.85, 0.45, 0.28)
		WorldMap.SurfaceBiome.CORRUPTION:
			day_tint = Color(0.95, 0.82, 1.05)
			dust_col = Color(0.7, 0.4, 0.85, 0.30)
		WorldMap.SurfaceBiome.OCEAN:
			day_tint = Color(1.02, 0.98, 0.88)
			dust_col = Color(0.9, 0.85, 0.65, 0.25)

	# Noche en superficie: azul frío (como capturas nocturnas)
	var night_tint := Color(0.35, 0.40, 0.62)
	match sb:
		WorldMap.SurfaceBiome.CORRUPTION:
			night_tint = Color(0.32, 0.22, 0.48)
		WorldMap.SurfaceBiome.SNOW:
			night_tint = Color(0.40, 0.48, 0.68)
		WorldMap.SurfaceBiome.DESERT:
			night_tint = Color(0.38, 0.36, 0.55)
	day_tint = night_tint.lerp(day_tint, day_factor)

	# Cueva oscura pero no negra absoluta (permite luz local sin quemar a blanco).
	var cave_ambient := Color(0.04, 0.035, 0.045)
	if depth_layer == WorldMap.Biome.LAVA_DEPTHS:
		cave_ambient = Color(0.10, 0.04, 0.025)
	elif sb == WorldMap.SurfaceBiome.CORRUPTION and cave > 0.4:
		cave_ambient = Color(0.06, 0.03, 0.08)
	elif sb == WorldMap.SurfaceBiome.JUNGLE and cave > 0.4:
		cave_ambient = Color(0.03, 0.06, 0.035)
	elif sb == WorldMap.SurfaceBiome.SNOW and cave > 0.4:
		cave_ambient = Color(0.04, 0.05, 0.07)

	var surface_color: Color = day_tint
	# Penumbra llega rápido; el difuminado visual lo da el PointLight suave
	var cave_vis: float = pow(clampf(cave, 0.0, 1.0), 0.72)
	var target_color: Color = surface_color.lerp(cave_ambient, cave_vis)

	dust_col.a *= lerpf(lerpf(0.15, 1.0, day_factor), 0.08, cave)
	if ambient_particles:
		var mat := ambient_particles.process_material as ParticleProcessMaterial
		if mat:
			mat.color = dust_col
		ambient_particles.emitting = cave < 0.85

	if canvas_modulate:
		canvas_modulate.color = canvas_modulate.color.lerp(target_color, 4.0 * delta)

	# ── Superficie vs Cueva: NUNCA se ve el bosque bajo tierra ──
	var surface_vis: float = clampf(1.0 - cave * 1.35, 0.0, 1.0)
	surface_vis = surface_vis * surface_vis  # se apaga rápido al entrar

	# Pared de cueva del pack (Wall_*) — opaca y delante del cielo
	var wall_vis: float = clampf((cave - 0.08) / 0.35, 0.0, 1.0)
	if cave_fill_sprite:
		# Relleno negro (como el vacío de la captura Terraria)
		cave_fill_sprite.modulate = cave_fill_sprite.modulate.lerp(
			Color(0.02, 0.02, 0.03, wall_vis), 5.0 * delta)
	if cave_bg_sprite:
		# Pared visible pero tenue; se funde al negro lejos de la luz
		var wall_a: float = wall_vis * 0.55
		var wall_rgb := Color(0.55, 0.48, 0.42)
		if depth_layer == WorldMap.Biome.LAVA_DEPTHS:
			wall_rgb = Color(0.7, 0.28, 0.15)
			wall_a = wall_vis * 0.7
		elif depth_layer == WorldMap.Biome.ANCIENT_MINES or depth_layer == WorldMap.Biome.STONE_CAVES:
			wall_rgb = Color(0.42, 0.40, 0.40)
		elif sb == WorldMap.SurfaceBiome.CORRUPTION:
			wall_rgb = Color(0.48, 0.30, 0.58)
		elif sb == WorldMap.SurfaceBiome.JUNGLE:
			wall_rgb = Color(0.32, 0.48, 0.30)
		elif sb == WorldMap.SurfaceBiome.SNOW:
			wall_rgb = Color(0.40, 0.48, 0.55)
		var wall_col := Color(wall_rgb.r, wall_rgb.g, wall_rgb.b, wall_a)
		cave_bg_sprite.modulate = cave_bg_sprite.modulate.lerp(wall_col, 4.0 * delta)

	# Ocultar TODAS las capas de superficie (montañas verdes, árboles, cielo…)
	for ml in mountain_layers:
		if ml is CanvasItem:
			(ml as CanvasItem).modulate.a = lerpf((ml as CanvasItem).modulate.a, surface_vis * 0.95, 5.0 * delta)
	if trees_parallax_layer:
		var ta: float = surface_vis * lerpf(0.35, 1.0, day_factor)
		trees_parallax_layer.modulate.a = lerpf(trees_parallax_layer.modulate.a, ta, 5.0 * delta)
	if rocks_parallax_layer:
		# Rocas de superficie: se ocultan en cueva (antes se acentuaban y se veían mal)
		var rock_a: float = surface_vis * 0.7
		rocks_parallax_layer.modulate.a = lerpf(rocks_parallax_layer.modulate.a, rock_a, 5.0 * delta)
	if sky_layer:
		sky_layer.modulate.a = lerpf(sky_layer.modulate.a, surface_vis, 5.0 * delta)
		var sky_day: Color = Color(1.0, 1.0, 1.0)
		var sky_night: Color = Color(0.18, 0.20, 0.42)
		var sky_col: Color = sky_night.lerp(sky_day, day_factor)
		sky_col.a = surface_vis
		for spr in biome_sky_sprites:
			if spr is Sprite2D:
				var sc: Color = sky_col
				(spr as Sprite2D).modulate = sc

	if cloud_layer:
		cloud_layer.modulate.a = lerpf(cloud_layer.modulate.a, surface_vis * lerpf(0.15, 0.95, day_factor), 5.0 * delta)
		for cs in cloud_sprites:
			if cs is Sprite2D and is_instance_valid(cs):
				var drift: float = float(cs.get_meta("drift", 8.0))
				cs.position.x += drift * delta
				# Loop horizontal suave
				var ww: float = float(WorldMap.WORLD_WIDTH * WorldMap.TILE_SIZE)
				if cs.position.x > ww + 200.0:
					cs.position.x = -200.0
				elif cs.position.x < -200.0:
					cs.position.x = ww + 200.0
				var by: float = float(cs.get_meta("base_y", cs.position.y))
				cs.position.y = by + sin(Time.get_ticks_msec() * 0.0004 + cs.position.x * 0.001) * 6.0

	_update_celestial(day_factor, cave, delta)

	if player.has_method("update_lantern_for_darkness"):
		# En noche en superficie también sube un poco la linterna
		var night_need: float = (1.0 - day_factor) * 0.45 * (1.0 - cave)
		player.update_lantern_for_darkness(clampf(cave + night_need, 0.0, 1.0), delta)

	# La UI está fuera del viewport: no se toca su color


func _daylight_factor(t: float) -> float:
	## Curva suave: 1 de ~0.3 a ~0.7 del día, 0 de noche.
	# t=0 medianoche, 0.25 amanecer, 0.5 mediodía, 0.75 atardecer
	var ang: float = (t - 0.25) * TAU  # 0 al amanecer
	var s: float = sin(ang)  # positivo de día
	return clampf(s * 1.15, 0.0, 1.0)


func _update_progression_milestones(depth_below: float, depth_layer: int) -> void:
	## Capas históricas del Cerro Rico (GDD).
	var milestone: int = -1
	var msg := ""
	var col := Color(0.85, 0.9, 0.7)
	if depth_below >= 6.0 and depth_below < 40.0:
		milestone = 0
		msg = "⛏ FASE 1 — Minas Superficiales (Las Bocaminas)\nCh'alla [V] · ofrenda en altares [F]"
		col = Color(0.9, 0.75, 0.45)
	elif depth_layer == WorldMap.Biome.STONE_CAVES:
		milestone = 1
		msg = "🪨 FASE 2 — Cavernas Olvidadas\nBusca a Don Cleto · respetar soportes de madera"
		col = Color(0.65, 0.8, 0.95)
	elif depth_layer == WorldMap.Biome.ANCIENT_MINES:
		milestone = 2
		msg = "🏛 FASE 3 — Minas Coloniales\nRieles de la mit'a · Guardián Colonial · altares del Tío"
		col = Color(0.95, 0.8, 0.35)
		if story and not GameManager.has_story_flag("said_colonial"):
			GameManager.set_story_flag("said_colonial")
			GameManager.toast_message.emit(
				"Tito: «Estos rieles tienen más de cuatrocientos años…»",
				Color(0.85, 0.85, 0.75)
			)
	elif depth_layer == WorldMap.Biome.LAVA_DEPTHS:
		milestone = 3
		msg = "🌋 FASE 4 — El Corazón Ígneo\nGran Altar de El Tío · decisión final"
		col = Color(1.0, 0.4, 0.2)
		if story and not GameManager.has_story_flag("said_lava"):
			GameManager.set_story_flag("said_lava")
			GameManager.toast_message.emit(
				"Tito: «Esto ya no es mina… es el estómago del Cerro Rico.»",
				Color(1.0, 0.55, 0.3)
			)
	if milestone >= 0 and milestone != _last_depth_milestone:
		_last_depth_milestone = milestone
		GameManager.toast_message.emit(msg, col)
		# Sugerir ch'alla al entrar bioma de profundidad
		if not GameManager.challa_biomes.has(GameManager.current_biome_name):
			GameManager.toast_message.emit(
				"💧 Tip: ch'alla este bioma con [V] (singani/ofrenda/coca)",
				Color(0.55, 0.85, 1.0)
			)


func _update_celestial(day_factor: float, cave: float, delta: float) -> void:
	if not player:
		return
	var px: float = player.global_position.x
	var py: float = player.global_position.y - 300.0
	# Arco del sol/luna (Terraria: arco alto de día)
	var sun_ang: float = (day_time - 0.25) * TAU
	var moon_ang: float = sun_ang + PI
	var orbit_r: float = 340.0
	var sun_pos := Vector2(px + cos(sun_ang) * orbit_r, py - sin(sun_ang) * orbit_r * 0.58)
	if sun_sprite:
		sun_sprite.global_position = sun_pos
		sun_sprite.modulate.a = lerpf(sun_sprite.modulate.a, day_factor * (1.0 - cave) * 0.98, 5.0 * delta)
	if sun_glow:
		sun_glow.global_position = sun_pos
		sun_glow.modulate.a = lerpf(sun_glow.modulate.a, day_factor * (1.0 - cave) * 0.7, 5.0 * delta)
	if moon_sprite:
		moon_sprite.global_position = Vector2(px + cos(moon_ang) * orbit_r, py - sin(moon_ang) * orbit_r * 0.58)
		moon_sprite.modulate.a = lerpf(moon_sprite.modulate.a, (1.0 - day_factor) * (1.0 - cave) * 0.95, 5.0 * delta)
	if stars_sprite:
		stars_sprite.modulate.a = lerpf(stars_sprite.modulate.a, (1.0 - day_factor) * (1.0 - cave) * 0.9, 4.0 * delta)
		stars_sprite.global_position.x = px - 500.0
		stars_sprite.global_position.y = py - 260.0


func _update_darkness_spawns(delta: float, cave: float, depth_layer: int) -> void:
	if not player or not enemies_node or GameManager.is_player_dead:
		return
	# Nunca spawnear hostiles dinámicos en la zona segura del spawn
	if _is_in_spawn_safe_zone(player.global_position):
		return
	# Supay: mini-boss en inframundo si codicioso
	if not _supay_spawned and not GameManager.has_story_flag("supay_defeated"):
		if depth_layer == WorldMap.Biome.LAVA_DEPTHS and GameManager.morality <= 35:
			var off := Vector2(randf_range(-120, 120), -20)
			var spos: Vector2 = player.global_position + off
			if not _is_in_spawn_safe_zone(spos):
				_spawn_supay(spos)
			return
	# Sombras: solo oscuridad alta y lejos del home
	_sombra_spawn_cd = maxf(0.0, _sombra_spawn_cd - delta)
	if GameManager.darkness_level < 0.72 or cave < 0.65:
		return
	if _sombra_spawn_cd > 0.0:
		return
	var sombra_count: int = 0
	for e in enemies_node.get_children():
		if e is SombraSocavon and is_instance_valid(e):
			sombra_count += 1
	if sombra_count >= 5:
		_sombra_spawn_cd = 6.0
		return
	var mult: float = GameManager.get_enemy_spawn_mult()
	if randf() > 0.35 * mult:
		_sombra_spawn_cd = 4.0
		return
	var ang: float = randf() * TAU
	var dist: float = randf_range(100.0, 180.0)
	var pos: Vector2 = player.global_position + Vector2(cos(ang), sin(ang)) * dist
	if _is_in_spawn_safe_zone(pos):
		_sombra_spawn_cd = 3.0
		return
	_spawn_sombra(pos)
	_sombra_spawn_cd = randf_range(10.0, 18.0) / mult
	if randf() < 0.4:
		GameManager.toast_message.emit("👁 …susurros en la oscuridad…", Color(0.55, 0.35, 0.7))


func _compute_cave_darkness(tp: Vector2i, surface_y: float, depth_below: float) -> float:
	## 0 = exterior, 1 = negro total. Transición suave como el acantilado de Terraria.
	if depth_below <= 0.5:
		return 0.0

	# Techo sólido (enclosure) — mirar más alto para detectar cuevas
	var solid_above: int = 0
	var checks: int = 0
	for dx in range(-3, 4):
		for dy in range(1, 20):
			checks += 1
			var b: int = world.get_block_at(Vector2i(tp.x + dx, tp.y - dy))
			if b != WorldMap.BlockType.AIR and b != WorldMap.BlockType.PLATFORM \
					and b != WorldMap.BlockType.LAVA and b != WorldMap.BlockType.WATER:
				solid_above += 1
	var enclosure: float = float(solid_above) / float(maxi(1, checks))

	# Profundidad: a ~5 tiles ya hay penumbra; a ~15 casi total
	var depth_f: float = clampf(depth_below / 12.0, 0.0, 1.0)
	depth_f = depth_f * depth_f * (3.0 - 2.0 * depth_f)  # smoothstep suave

	# Pozo abierto: la luz del cielo se pierde al bajar (difumina como la captura)
	var open_shaft: float = clampf((depth_below - 1.5) / 16.0, 0.0, 1.0)
	open_shaft = pow(open_shaft, 0.9) * 0.95

	# Techo cierra la luz de forma gradual (no un corte duro)
	var roof: float = enclosure * clampf(depth_below / 5.0, 0.0, 1.0)
	roof = pow(roof, 0.85)

	var cave: float = maxf(depth_f * lerpf(0.55, 1.0, enclosure), open_shaft)
	cave = maxf(cave, roof)
	if depth_below > 14.0:
		cave = maxf(cave, clampf(0.5 + (depth_below - 14.0) / 20.0, 0.5, 0.99))
	return clampf(cave, 0.0, 1.0)


# ═══════════════════════════════════════════════════════════════════════════════
#  PARALLAX BACKGROUND — cielos por bioma
# ═══════════════════════════════════════════════════════════════════════════════

func _create_parallax_bg() -> void:
	parallax_bg = ParallaxBackground.new()
	parallax_bg.name = "ParallaxBG"
	_world_add(parallax_bg)
	_create_biome_sky_strips()
	_create_cave_backdrop()
	_create_trees_layer()
	_create_rocks_layer()


func _biome_sky_colors(sb: int) -> Dictionary:
	## Cielos estilo Terraria: azul profundo arriba, horizonte claro, tinte por bioma.
	match sb:
		WorldMap.SurfaceBiome.DESERT:
			return {
				"top": Color(0.25, 0.45, 0.88),
				"mid": Color(0.55, 0.75, 0.95),
				"bot": Color(1.0, 0.82, 0.48),
				"haze": Color(1.0, 0.88, 0.55),
			}
		WorldMap.SurfaceBiome.SNOW:
			return {
				"top": Color(0.30, 0.48, 0.82),
				"mid": Color(0.65, 0.82, 0.98),
				"bot": Color(0.88, 0.94, 1.0),
				"haze": Color(0.95, 0.97, 1.0),
			}
		WorldMap.SurfaceBiome.JUNGLE:
			return {
				"top": Color(0.15, 0.38, 0.72),
				"mid": Color(0.30, 0.62, 0.78),
				"bot": Color(0.55, 0.82, 0.55),
				"haze": Color(0.70, 0.90, 0.60),
			}
		WorldMap.SurfaceBiome.CORRUPTION:
			return {
				"top": Color(0.18, 0.08, 0.32),
				"mid": Color(0.40, 0.18, 0.55),
				"bot": Color(0.55, 0.28, 0.48),
				"haze": Color(0.65, 0.40, 0.70),
			}
		WorldMap.SurfaceBiome.OCEAN:
			return {
				"top": Color(0.18, 0.42, 0.88),
				"mid": Color(0.42, 0.72, 0.98),
				"bot": Color(0.85, 0.90, 0.70),
				"haze": Color(0.95, 0.92, 0.70),
			}
		_:  # FOREST — cielo clásico Terraria
			return {
				"top": Color(0.12, 0.35, 0.85),
				"mid": Color(0.35, 0.62, 0.98),
				"bot": Color(0.62, 0.82, 0.98),
				"haze": Color(0.85, 0.92, 0.98),
			}


func _make_sky_gradient_texture(top_c: Color, mid_c: Color, bot_c: Color, haze_c: Color) -> ImageTexture:
	## Gradiente limpio estilo Terraria (sin nubes embebidas: van en capa aparte).
	var sky_w: int = 64
	var sky_h: int = 320
	var img := Image.create(sky_w, sky_h, false, Image.FORMAT_RGBA8)
	for y in range(sky_h):
		var t: float = float(y) / float(sky_h - 1)
		var c: Color
		if t < 0.45:
			c = top_c.lerp(mid_c, t / 0.45)
		elif t < 0.78:
			c = mid_c.lerp(bot_c, (t - 0.45) / 0.33)
		else:
			# Banda de horizonte suave (como Terraria al atardecer/día)
			c = bot_c.lerp(haze_c, (t - 0.78) / 0.22)
		for x in range(sky_w):
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _make_terraria_cloud_texture(tint: Color = Color.WHITE) -> ImageTexture:
	## Nube pixel-soft al estilo Terraria (varios óvalos apilados).
	var w: int = 96
	var h: int = 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var blobs: Array = [
		Vector2(28, 24), Vector2(42, 18), Vector2(56, 22), Vector2(70, 26), Vector2(38, 28), Vector2(52, 28)
	]
	var radii: Array = [14.0, 16.0, 15.0, 12.0, 11.0, 10.0]
	for y in range(h):
		for x in range(w):
			var a: float = 0.0
			for i in range(blobs.size()):
				var d: float = Vector2(float(x), float(y)).distance_to(blobs[i]) / radii[i]
				if d < 1.0:
					a = maxf(a, (1.0 - d * d) * 0.92)
			if a > 0.02:
				var c := tint
				c.a = a * 0.88
				# Sombra inferior sutil
				if y > h * 0.55:
					c = c.darkened(0.08)
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _create_biome_sky_strips() -> void:
	## Franjas de cielo + colinas de fondo del pack + nubes.
	if not world:
		return
	sky_layer = ParallaxLayer.new()
	sky_layer.motion_scale = Vector2(0.015, 0.02)
	sky_layer.name = "BiomeSkies"
	parallax_bg.add_child(sky_layer)
	biome_sky_sprites.clear()

	var x: int = 0
	while x < WorldMap.WORLD_WIDTH:
		var sb: int = world.get_surface_biome(x)
		var x1: int = x + 1
		while x1 < WorldMap.WORLD_WIDTH and world.get_surface_biome(x1) == sb:
			x1 += 1

		var cols := _biome_sky_colors(sb)
		var tex := _make_sky_gradient_texture(cols["top"], cols["mid"], cols["bot"], cols["haze"])
		var strip_w_px: float = float(x1 - x) * WorldMap.TILE_SIZE
		var strip_h_px: float = 980.0
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		spr.centered = false
		spr.position = Vector2(float(x) * WorldMap.TILE_SIZE, -420.0)
		spr.scale = Vector2(strip_w_px / 64.0, strip_h_px / 320.0)
		spr.z_index = -22
		spr.set_meta("biome", sb)
		sky_layer.add_child(spr)
		biome_sky_sprites.append(spr)
		x = x1

	# Montañas / colinas en capas (estilo capturas Terraria: fondo lejano + medio)
	_create_mountain_parallax()

	_create_cloud_layer()


func _create_mountain_parallax() -> void:
	## Varias capas de Background_*.png del pack, con parallax distinto por bioma.
	if not world or not parallax_bg:
		return
	mountain_layers.clear()
	var world_w_px: float = float(WorldMap.WORLD_WIDTH * WorldMap.TILE_SIZE)
	# Capas globales de bosque (base lejana) — SOLO superficie
	var layers_def: Array = PremiumCatalog.get_biome_backgrounds("forest")
	var z_base: int = -21
	for li in range(layers_def.size()):
		var def: Dictionary = layers_def[li]
		var tex: Texture2D = PremiumCatalog.load_texture("Background_%d.png" % int(def["id"]))
		if tex == null:
			continue
		var layer := ParallaxLayer.new()
		var motion: float = float(def.get("motion", 0.04))
		layer.motion_scale = Vector2(motion, motion * 0.6)
		layer.name = "Mountains_%d" % li
		parallax_bg.add_child(layer)
		mountain_layers.append(layer)
		var sc: float = float(def.get("scale", 1.3))
		var tw: float = float(tex.get_width()) * sc
		var repeats: int = maxi(2, int(ceil(world_w_px / maxf(1.0, tw * 0.9))) + 1)
		var base_y: float = float(def.get("y", -40.0))
		for i in range(repeats):
			var hs := Sprite2D.new()
			hs.texture = tex
			hs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			hs.centered = false
			hs.scale = Vector2(sc, sc)
			hs.position = Vector2(float(i) * tw * 0.88, base_y)
			var fade: float = 0.55 + float(li) * 0.15
			hs.modulate = Color(0.75 + fade * 0.2, 0.82 + fade * 0.1, 0.95, clampf(0.7 + float(li) * 0.1, 0.7, 0.95))
			hs.z_index = z_base + li
			layer.add_child(hs)
	_create_biome_mountain_strips()


func _create_biome_mountain_strips() -> void:
	if not world or not parallax_bg:
		return
	var layer := ParallaxLayer.new()
	layer.motion_scale = Vector2(0.05, 0.035)
	layer.name = "BiomeMountains"
	parallax_bg.add_child(layer)
	mountain_layers.append(layer)
	var x: int = 0
	while x < WorldMap.WORLD_WIDTH:
		var sb: int = world.get_surface_biome(x)
		var x1: int = x + 1
		while x1 < WorldMap.WORLD_WIDTH and world.get_surface_biome(x1) == sb:
			x1 += 1
		var key := "forest"
		match sb:
			WorldMap.SurfaceBiome.DESERT, WorldMap.SurfaceBiome.OCEAN: key = "desert"
			WorldMap.SurfaceBiome.SNOW: key = "snow"
			WorldMap.SurfaceBiome.JUNGLE: key = "jungle"
			WorldMap.SurfaceBiome.CORRUPTION: key = "corruption"
		if key != "forest":
			var defs: Array = PremiumCatalog.get_biome_backgrounds(key)
			if not defs.is_empty():
				var def: Dictionary = defs[0]
				var tex: Texture2D = PremiumCatalog.load_texture("Background_%d.png" % int(def["id"]))
				if tex:
					var strip_w: float = float(x1 - x) * WorldMap.TILE_SIZE
					var sc: float = float(def.get("scale", 1.2)) * 0.95
					var spr := Sprite2D.new()
					spr.texture = tex
					spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					spr.centered = false
					spr.scale = Vector2(sc, sc)
					# Encajar en el ancho del bioma
					var tw: float = float(tex.get_width()) * sc
					if tw > 1.0:
						spr.scale.x = strip_w / float(tex.get_width())
					spr.position = Vector2(float(x) * WorldMap.TILE_SIZE, float(def.get("y", -30.0)))
					match sb:
						WorldMap.SurfaceBiome.CORRUPTION:
							spr.modulate = Color(0.85, 0.7, 1.0, 0.85)
						WorldMap.SurfaceBiome.SNOW:
							spr.modulate = Color(0.85, 0.9, 1.0, 0.88)
						WorldMap.SurfaceBiome.DESERT:
							spr.modulate = Color(1.0, 0.92, 0.7, 0.85)
						_:
							spr.modulate = Color(1, 1, 1, 0.8)
					spr.z_index = -19
					layer.add_child(spr)
		x = x1


func _create_cloud_layer() -> void:
	## Nubes premium (Cloud_*.png) o procedural.
	cloud_layer = ParallaxLayer.new()
	cloud_layer.motion_scale = Vector2(0.06, 0.04)
	cloud_layer.name = "Clouds"
	parallax_bg.add_child(cloud_layer)
	cloud_sprites.clear()
	var premium_clouds: Array = []
	for ci in range(0, 12):
		var ct: Texture2D = PremiumCatalog.load_texture("Cloud_%d.png" % ci)
		if ct:
			premium_clouds.append(ct)
	var cloud_tex_w := _make_terraria_cloud_texture(Color(1.0, 1.0, 1.0))
	var cloud_tex_p := _make_terraria_cloud_texture(Color(0.95, 0.88, 1.0))
	var world_w: float = float(WorldMap.WORLD_WIDTH * WorldMap.TILE_SIZE)
	var n_clouds: int = 32
	for i in range(n_clouds):
		var cx: float = (float(i) + randf() * 0.6) * (world_w / float(n_clouds))
		var tx: int = clampi(int(cx / WorldMap.TILE_SIZE), 0, WorldMap.WORLD_WIDTH - 1)
		var sb: int = world.get_surface_biome(tx)
		var spr := Sprite2D.new()
		if not premium_clouds.is_empty():
			spr.texture = premium_clouds[randi() % premium_clouds.size()]
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var sc: float = randf_range(0.9, 1.8)
			spr.scale = Vector2(sc, sc)
		else:
			spr.texture = cloud_tex_p if sb == WorldMap.SurfaceBiome.CORRUPTION else cloud_tex_w
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			var sc2: float = randf_range(2.2, 4.2)
			spr.scale = Vector2(sc2, sc2 * randf_range(0.75, 1.05))
		spr.centered = true
		spr.position = Vector2(cx, -220.0 - randf_range(0.0, 180.0))
		spr.modulate = Color(1, 1, 1, randf_range(0.55, 0.88))
		if sb == WorldMap.SurfaceBiome.CORRUPTION:
			spr.modulate = Color(0.85, 0.7, 1.0, spr.modulate.a)
		spr.z_index = -20
		spr.set_meta("base_y", spr.position.y)
		spr.set_meta("drift", randf_range(4.0, 14.0) * (1.0 if randf() > 0.5 else -1.0))
		cloud_layer.add_child(spr)
		cloud_sprites.append(spr)


func _create_cave_backdrop() -> void:
	## Fondo de cueva estilo Terraria: relleno opaco + Wall_*.png del pack.
	## Debe tapar por completo el bosque/cielo al estar bajo tierra.
	cave_bg_layer = ParallaxLayer.new()
	cave_bg_layer.motion_scale = Vector2(0.08, 0.10)
	cave_bg_layer.name = "CaveBackdrop"
	parallax_bg.add_child(cave_bg_layer)

	var world_w: float = float(WorldMap.WORLD_WIDTH * WorldMap.TILE_SIZE) + 1200.0
	var world_h: float = float(WorldMap.WORLD_HEIGHT * WorldMap.TILE_SIZE) + 800.0

	# 1) Relleno sólido oscuro (nada de superficie se filtra por detrás)
	var fill_img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	fill_img.fill(Color(0.06, 0.05, 0.07, 1.0))
	cave_fill_sprite = Sprite2D.new()
	cave_fill_sprite.texture = ImageTexture.create_from_image(fill_img)
	cave_fill_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cave_fill_sprite.centered = false
	cave_fill_sprite.position = Vector2(-400, -200)
	cave_fill_sprite.scale = Vector2(world_w / 64.0, world_h / 64.0)
	cave_fill_sprite.modulate = Color(1, 1, 1, 0.0)
	cave_fill_sprite.z_index = -16
	cave_bg_layer.add_child(cave_fill_sprite)

	# 2) Pared de roca/tierra del pack (Wall_2 = dirt wall clásico Terraria)
	var wall_img: Image = PremiumCatalog.build_cave_wall_texture(2, 8)
	if wall_img == null:
		wall_img = PremiumCatalog.build_cave_wall_texture(1, 8)
	if wall_img == null:
		# Fallback procedural oscuro
		wall_img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in range(128):
			for x in range(128):
				var brick_row: int = y / 16
				var ox: int = (brick_row % 2) * 16
				var lx: int = (x + ox) % 32
				var ly: int = y % 16
				var base := Color(0.22, 0.18, 0.16)
				if lx == 0 or ly == 0:
					base = Color(0.12, 0.10, 0.09)
				elif lx == 31 or ly == 15:
					base = Color(0.28, 0.22, 0.20)
				else:
					var n: float = randf_range(-0.04, 0.04)
					base = Color(clampf(base.r + n, 0, 1), clampf(base.g + n, 0, 1), clampf(base.b + n, 0, 1))
				wall_img.set_pixel(x, y, base)

	var tex_w: float = float(wall_img.get_width())
	var tex_h: float = float(wall_img.get_height())
	cave_bg_sprite = Sprite2D.new()
	cave_bg_sprite.texture = ImageTexture.create_from_image(wall_img)
	cave_bg_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cave_bg_sprite.centered = false
	cave_bg_sprite.position = Vector2(-400, -200)
	# Repetir el patrón escalando para cubrir el mundo
	cave_bg_sprite.scale = Vector2(world_w / tex_w, world_h / tex_h)
	cave_bg_sprite.modulate = Color(0.7, 0.65, 0.6, 0.0)
	cave_bg_sprite.z_index = -15
	cave_bg_layer.add_child(cave_bg_sprite)

	_create_celestial_bodies()


func _create_celestial_bodies() -> void:
	## Sol, luna y estrellas — preferir Moon_*.png / Star_*.png del pack.
	if not sky_layer:
		return
	# Estrellas densas
	var star_img := Image.create(320, 180, false, Image.FORMAT_RGBA8)
	for _i in range(140):
		var sx := randi_range(0, 319)
		var sy := randi_range(0, 150)
		var b: float = randf_range(0.55, 1.0)
		star_img.set_pixel(sx, sy, Color(b, b, 1.0, randf_range(0.35, 1.0)))
		if randf() < 0.25 and sx + 1 < 320:
			star_img.set_pixel(sx + 1, sy, Color(b, b, 1.0, 0.35))
	stars_sprite = Sprite2D.new()
	stars_sprite.texture = ImageTexture.create_from_image(star_img)
	stars_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stars_sprite.centered = false
	stars_sprite.position = Vector2(0, -400)
	stars_sprite.scale = Vector2(
		(WorldMap.WORLD_WIDTH * WorldMap.TILE_SIZE) / 320.0 * 1.15,
		5.5
	)
	stars_sprite.modulate.a = 0.0
	stars_sprite.z_index = -21
	sky_layer.add_child(stars_sprite)

	# Halo del sol
	var glow_img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var gc := Vector2(32, 32)
	for x in range(64):
		for y in range(64):
			var d: float = Vector2(x, y).distance_to(gc) / 30.0
			if d < 1.0:
				var a: float = clampf((1.0 - d) * 0.45, 0.0, 0.45)
				glow_img.set_pixel(x, y, Color(1.0, 0.9, 0.4, a))
	sun_glow = Sprite2D.new()
	sun_glow.texture = ImageTexture.create_from_image(glow_img)
	sun_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sun_glow.scale = Vector2(5.5, 5.5)
	sun_glow.z_index = -19
	sky_layer.add_child(sun_glow)

	# Sol (pack o procedural)
	sun_sprite = Sprite2D.new()
	var sun_tex: Texture2D = PremiumCatalog.load_texture("Moon_0.png")  # a veces el pack tiene sol en Moon set
	# Preferir procedural brillante si no hay sol claro
	var sun_img := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	var sc := Vector2(20, 20)
	for x in range(40):
		for y in range(40):
			var d: float = Vector2(x, y).distance_to(sc) / 16.0
			if d < 1.0:
				var a: float = clampf(1.0 - d * d * 0.85, 0.0, 1.0)
				var c := Color(1.0, 0.96, 0.55).lerp(Color(1.0, 0.65, 0.15), d * 0.7)
				c.a = a
				sun_img.set_pixel(x, y, c)
	sun_sprite.texture = ImageTexture.create_from_image(sun_img)
	sun_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sun_sprite.scale = Vector2(3.2, 3.2)
	sun_sprite.z_index = -18
	sky_layer.add_child(sun_sprite)

	# Luna premium
	moon_sprite = Sprite2D.new()
	var moon_tex: Texture2D = PremiumCatalog.load_texture("Moon_1.png")
	if moon_tex == null:
		moon_tex = PremiumCatalog.load_texture("Moon_0.png")
	if moon_tex:
		moon_sprite.texture = moon_tex
		moon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		moon_sprite.scale = Vector2(1.2, 1.2)
	else:
		var moon_img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		var mc := Vector2(16, 16)
		for x in range(32):
			for y in range(32):
				var d2: float = Vector2(x, y).distance_to(mc) / 13.0
				if d2 < 1.0:
					var a2: float = clampf(1.0 - d2 * d2, 0.0, 1.0)
					var c2 := Color(0.92, 0.94, 0.98)
					c2.a = a2
					moon_img.set_pixel(x, y, c2)
		moon_sprite.texture = ImageTexture.create_from_image(moon_img)
		moon_sprite.scale = Vector2(2.6, 2.6)
	moon_sprite.z_index = -18
	moon_sprite.modulate.a = 0.0
	sky_layer.add_child(moon_sprite)


func _create_trees_layer() -> void:
	# Bosque de fondo anclado a la superficie REAL del mundo
	var catalog := TreeCatalog.new()
	catalog.ensure_loaded()
	var ids: Array = catalog.all_ids()
	if ids.is_empty():
		_create_trees_layer_fallback()
		return

	var world_px: float = float(WorldMap.WORLD_WIDTH * WorldMap.TILE_SIZE)

	trees_parallax_layer = ParallaxLayer.new()
	trees_parallax_layer.motion_scale = Vector2(0.20, 0.28)
	trees_parallax_layer.name = "TreesParallax"
	# Solo árboles de fondo en biomas con vegetación
	_fill_parallax_trees_by_biome(trees_parallax_layer, catalog, ids, world_px)
	parallax_bg.add_child(trees_parallax_layer)


func _fill_parallax_trees_by_biome(layer: ParallaxLayer, catalog: TreeCatalog, ids: Array, world_px: float) -> void:
	if not world:
		_fill_parallax_trees(layer, catalog, ids, world_px, 1.1, 1.7, Color(0.65, 0.78, 0.68, 0.6), 45.0, true)
		return
	var x: float = 0.0
	while x < world_px:
		var tx: int = clampi(int(x / WorldMap.TILE_SIZE), 0, WorldMap.WORLD_WIDTH - 1)
		var sb: int = world.get_surface_biome(tx)
		# Desierto/costa: casi sin árboles de fondo
		var dens: float = 1.0
		var pool: Array = ["oak", "maple", "birch", "fir", "cedar", "hazel", "willow"]
		var tint := Color(0.65, 0.78, 0.68, 0.62)
		match sb:
			WorldMap.SurfaceBiome.DESERT:
				dens = 0.08
				pool = ["oak", "willow"]
				tint = Color(0.75, 0.65, 0.40, 0.45)
			WorldMap.SurfaceBiome.OCEAN:
				dens = 0.12
				pool = ["willow", "cedar"]
				tint = Color(0.70, 0.75, 0.55, 0.50)
			WorldMap.SurfaceBiome.SNOW:
				dens = 0.7
				pool = ["fir", "cedar", "birch", "crystal_birch"]
				tint = Color(0.70, 0.80, 0.88, 0.65)
			WorldMap.SurfaceBiome.JUNGLE:
				dens = 1.2
				pool = ["cedar", "willow", "hazel", "maple", "dragonwood"]
				tint = Color(0.40, 0.70, 0.40, 0.70)
			WorldMap.SurfaceBiome.CORRUPTION:
				dens = 0.55
				pool = ["dragonwood", "willow", "oak"]
				tint = Color(0.55, 0.35, 0.65, 0.55)
			_:
				dens = 1.0
		var spacing: float = 48.0 / dens
		if dens > 0.05 and randf() < dens:
			var id: String = str(pool[randi() % pool.size()])
			if id not in ids and not catalog.has_tree(id):
				id = "oak"
			var tex: Texture2D = catalog.get_mature_frame(id)
			if tex:
				var pad: int = catalog.get_frame_bottom_pad(id, -1)
				var sc: float = randf_range(1.1, 1.75)
				var tw: float = float(tex.get_width())
				var th: float = float(tex.get_height())
				var foot: float = (th - float(pad)) * sc
				var ground: float = _surface_y_at_px(x)
				var spr := Sprite2D.new()
				spr.texture = tex
				spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				spr.centered = false
				spr.scale = Vector2(sc, sc)
				spr.flip_h = randf() > 0.5
				spr.modulate = tint * TreeCatalog.get_modulate(id)
				spr.position = Vector2(x - tw * 0.5 * sc, ground - foot + 2.0)
				layer.add_child(spr)
		x += spacing + randf_range(-6, 10)


func _surface_y_at_px(world_x_px: float) -> float:
	## Altura de superficie en píxeles para anclar el parallax.
	if world:
		var tx: int = clampi(int(world_x_px / WorldMap.TILE_SIZE), 0, WorldMap.WORLD_WIDTH - 1)
		return float(world.get_surface_y(tx) - 1) * WorldMap.TILE_SIZE
	return float(WorldMap.SURFACE_HEIGHT) * WorldMap.TILE_SIZE


func _fill_parallax_trees(
	layer: ParallaxLayer,
	catalog: TreeCatalog,
	ids: Array,
	world_px: float,
	scale_min: float,
	scale_max: float,
	tint: Color,
	spacing: float,
	prefer_common: bool
) -> void:
	var pool: Array = ["oak", "maple", "birch", "fir", "cedar", "hazel", "willow"]
	if not prefer_common:
		pool = ids.duplicate()

	var x: float = -80.0
	while x < world_px + 120.0:
		var id: String = str(pool[randi() % pool.size()])
		var tex: Texture2D = catalog.get_mature_frame(id)
		if not tex:
			x += spacing
			continue
		var pad: int = catalog.get_frame_bottom_pad(id, -1)
		var sc: float = randf_range(scale_min, scale_max)
		var tw: float = float(tex.get_width())
		var th: float = float(tex.get_height())
		var foot: float = (th - float(pad)) * sc
		var ground: float = _surface_y_at_px(x)

		var spr := Sprite2D.new()
		spr.texture = tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.centered = false
		spr.scale = Vector2(sc, sc)
		spr.flip_h = randf() > 0.5
		spr.modulate = tint * TreeCatalog.get_modulate(id)
		# Pie del árbol en la superficie real
		spr.position = Vector2(x - tw * 0.5 * sc, ground - foot + 2.0)
		layer.add_child(spr)
		x += spacing + randf_range(-10, 18)


func _create_trees_layer_fallback() -> void:
	var trees_tex := _load_bg_texture_transparent(TREES_BG_PATH)
	if not trees_tex:
		return
	var layer := ParallaxLayer.new()
	layer.motion_scale = Vector2(0.22, 0.30)
	var tree_w: float = trees_tex.get_width()
	var tree_h: float = trees_tex.get_height()
	var world_px: float = WorldMap.WORLD_WIDTH * WorldMap.TILE_SIZE
	var sc: float = 1.8
	var x: float = -tree_w
	while x < world_px + tree_w:
		var ground: float = _surface_y_at_px(x + tree_w * 0.5)
		var spr := Sprite2D.new()
		spr.texture = trees_tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.centered = false
		spr.scale = Vector2(sc, sc)
		spr.modulate = Color(0.80, 0.88, 0.80, 0.70)
		spr.position = Vector2(x, ground - tree_h * sc + 4.0)
		if randf() > 0.5:
			spr.flip_h = true
		layer.add_child(spr)
		x += tree_w * 1.5
	parallax_bg.add_child(layer)


func _load_bg_texture_transparent(path: String) -> Texture2D:
	var tex = load(path) as Texture2D
	var img: Image = null
	if tex:
		img = tex.get_image()
	if img == null:
		img = Image.new()
		if img.load(path) != OK:
			return null
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	# Quitar fondo negro / color de esquina
	var bg := img.get_pixel(0, 0)
	for x in range(img.get_width()):
		for y in range(img.get_height()):
			var c := img.get_pixel(x, y)
			var dark: bool = (c.r + c.g + c.b) < 0.08
			var near_bg: bool = c.is_equal_approx(bg) or (
				absf(c.r - bg.r) < 0.06 and absf(c.g - bg.g) < 0.06 and absf(c.b - bg.b) < 0.06
			)
			if c.a < 0.1 or dark or near_bg:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


func _create_rocks_layer() -> void:
	# World Atlas Background/Rocks.png (con transparencia)
	var rocks_tex := _load_bg_texture_transparent(ROCKS_BG_PATH)
	if not rocks_tex:
		rocks_tex = load(ROCKS_BG_PATH) as Texture2D
	if not rocks_tex:
		return

	rocks_parallax_layer = ParallaxLayer.new()
	var layer := rocks_parallax_layer
	layer.motion_scale = Vector2(0.14, 0.18)
	layer.modulate.a = 0.4

	var rock_w: float = rocks_tex.get_width()
	var world_px: float = WorldMap.WORLD_WIDTH * WorldMap.TILE_SIZE
	var reps: int = int(world_px / (rock_w * 1.8)) + 3

	var depths := [
		WorldMap.SURFACE_HEIGHT + 40,
		WorldMap.SURFACE_HEIGHT + 100,
		WorldMap.SURFACE_HEIGHT + 170,
		WorldMap.SURFACE_HEIGHT + 250,
	]
	var tints := [
		Color(0.75, 0.70, 0.58, 0.55),
		Color(0.58, 0.58, 0.64, 0.58),
		Color(0.52, 0.44, 0.38, 0.52),
		Color(0.48, 0.26, 0.20, 0.55),
	]

	for d_idx in range(depths.size()):
		var depth_y: float = depths[d_idx] * WorldMap.TILE_SIZE
		for i in range(reps):
			var spr := Sprite2D.new()
			spr.texture = rocks_tex
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.centered = false
			spr.position = Vector2(
				i * rock_w * 2.0 - rock_w + randf_range(-50, 50),
				depth_y + randf_range(-30, 30)
			)
			spr.scale = Vector2(2.2, 2.2)
			spr.modulate = tints[d_idx]
			if randf() > 0.5:
				spr.flip_h = true
			layer.add_child(spr)

	parallax_bg.add_child(layer)


# ═══════════════════════════════════════════════════════════════════════════════
#  SEÑALES
# ═══════════════════════════════════════════════════════════════════════════════

func _wire_signals() -> void:
	player.attacked.connect(_on_player_attack)
	player.respawned.connect(_on_player_respawned)
	crafting_ui.crafting_done.connect(_on_crafted)


func _on_player_attack(damage: int, attack_pos: Vector2, attack_range: float, is_crit: bool = false) -> void:
	var hit_any := false
	var fx_parent: Node = world_root if world_root else self
	for enemy in enemies_node.get_children():
		if not is_instance_valid(enemy):
			continue
		if not enemy.has_method("take_damage"):
			continue
		var dead_val = enemy.get("is_dead")
		if dead_val == true:
			continue
		if enemy.global_position.distance_to(attack_pos) > attack_range:
			continue
		var dir: Vector2 = (enemy.global_position - player.global_position)
		enemy.take_damage(damage, player.global_position)
		GameFX.spawn_damage_number(fx_parent, enemy.global_position + Vector2(0, -22), damage, is_crit)
		GameFX.spawn_hit_sparks(fx_parent, enemy.global_position + Vector2(0, -8), dir, is_crit)
		GameFX.spawn_dust_burst(fx_parent, enemy.global_position, Color(0.75, 0.18, 0.12), 8 if is_crit else 5)
		hit_any = true
	if hit_any and player:
		player.shake_intensity = maxf(player.shake_intensity, 8.0 if is_crit else 5.0)
		# Hitstop corto (no await: evita reentradas)
		if Engine.time_scale >= 0.99:
			Engine.time_scale = 0.18 if is_crit else 0.28
			var dur: float = 0.07 if is_crit else 0.04
			get_tree().create_timer(dur, true, true).timeout.connect(
				func(): Engine.time_scale = 1.0, CONNECT_ONE_SHOT)


func _on_player_respawned() -> void:
	# Flash suave al respawnear
	if fade_rect:
		fade_rect.color = Color(0.02, 0.02, 0.04, 0.7)
		var tw := create_tween()
		tw.tween_property(fade_rect, "color:a", 0.0, 0.9)


func _on_crafted(item_id: String, amount: int) -> void:
	var display := CraftingRecipes.get_item_display(item_id)
	var icon := CraftingRecipes.get_item_icon(item_id)
	GameManager.toast_message.emit("%s  Crafteado: %s x%d" % [icon, display, amount], Color(0.55, 0.95, 0.55))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F5:
			_do_save()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F6:
			_do_save()
			get_tree().paused = false
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			# No abrir pausa si hay diálogo de historia bloqueando
			if story and story.visible and story.get("_blocking") == true:
				return
			_toggle_pause()
			get_viewport().set_input_as_handled()


func _do_save() -> void:
	if _save_toast_cd > 0.0:
		return
	_save_toast_cd = 1.5
	SaveManager.save_game(self)
	if pause_menu and pause_menu.is_open and pause_menu._status:
		pause_menu._status.text = "Partida guardada"
		pause_menu._status.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))
