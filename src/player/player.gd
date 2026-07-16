## Jugador — Movimiento con juice, minería, combate, iluminación y antorchas (v3 polish).
class_name PlayerCharacter
extends CharacterBody2D

# ─── Movimiento ───
const SPEED: float = 210.0
const ACCEL: float = 1600.0
const FRICTION: float = 1800.0
const AIR_ACCEL: float = 900.0
const JUMP_VELOCITY: float = -380.0
const GRAVITY: float = 900.0
const FALL_GRAVITY: float = 1100.0
const TERMINAL_VEL: float = 820.0
const COYOTE_TIME: float = 0.10
const JUMP_BUFFER: float = 0.12
const LAND_SQUASH: float = 0.18

# ─── Interacción ───
const MINING_RANGE: float = 105.0
const MINING_COOLDOWN: float = 0.20
const PLACE_RANGE: float = 110.0
const PLACE_COOLDOWN: float = 0.12
const ATTACK_RANGE: float = 62.0
const ATTACK_COOLDOWN: float = 0.32
const FALL_DAMAGE_THRESHOLD: float = 280.0
const FALL_DAMAGE_MULT: float = 0.05
const LAVA_DAMAGE_PER_SEC: float = 18.0
const PLATFORM_DROP_TIME: float = 0.35
# Máscaras: sólidos (1) + plataformas (8)
const MASK_SOLID: int = 1
const MASK_PLATFORM: int = 8
const MASK_ALL_TERRAIN: int = MASK_SOLID | MASK_PLATFORM

# ─── Herramientas (estilo Terraria) ───
enum ToolType { PICKAXE, SHOVEL, AXE }  # AXE = talar / madera (antes machete)
var current_tool: ToolType = ToolType.PICKAXE

const TOOL_INFO: Dictionary = {
	ToolType.PICKAXE: { "name": "Pico",  "mine": 1, "atk": 8,  "color": Color(0.70, 0.70, 0.72), "role": "pickaxe" },
	ToolType.SHOVEL:  { "name": "Pala",  "mine": 1, "atk": 5,  "color": Color(0.55, 0.42, 0.28), "role": "shovel" },
	ToolType.AXE:     { "name": "Hacha", "mine": 1, "atk": 14, "color": Color(0.85, 0.75, 0.55), "role": "axe" },
}

# Power extras de herramientas crafteadas
var mine_power_bonus: int = 0
var attack_power_mult: float = 1.0
var speed_mult: float = 1.0

# ─── Estado ───
var world: WorldMap
var decorations: WorldDecoration = null
var furniture: FurnitureSystem = null
var world_loot_ref: WorldLoot = null
var mining_timer: float = 0.0
var place_timer: float = 0.0
var attack_timer: float = 0.0
var platform_drop_timer: float = 0.0
var _wrong_tool_toast_cd: float = 0.0
var facing_right: bool = true
var combo_count: int = 0
var combo_timer: float = 0.0
var fall_start_y: float = 0.0
var was_on_floor: bool = true
var _prev_hp: int = 100
var lava_damage_acc: float = 0.0
var near_lava: bool = false
var lava_overlay_alpha: float = 0.0
var shake_intensity: float = 0.0
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var invuln_timer: float = 0.0
var walk_bob_t: float = 0.0
var base_sprite_scale: Vector2 = Vector2.ONE
var is_dead: bool = false
var spawn_position: Vector2 = Vector2.ZERO
var has_double_jump: bool = false
var double_jump_used: bool = false
var no_fall_damage: bool = false
var hook_active: bool = false
var hook_target: Vector2 = Vector2.ZERO
var hook_line: Line2D = null

# ─── Nodos hijo ───
var sprite: Sprite2D
var light: PointLight2D
var camera: Camera2D
var particles: GPUParticles2D
var lava_overlay: ColorRect
var mine_highlight: Line2D
var place_ghost: Polygon2D
var place_ghost_outline: Line2D
var aim_cursor: Sprite2D

# ─── Señales ───
signal attacked(damage: int, attack_pos: Vector2, attack_range: float, is_crit: bool)
signal respawned()


func _ready() -> void:
	_build_sprite()
	_build_collision()
	_build_camera()
	_build_light()
	_build_particles()
	_build_lava_overlay()
	_build_mine_highlight()
	_build_place_ghost()
	_build_aim_cursor()

	collision_layer = 2
	collision_mask  = MASK_ALL_TERRAIN  # sólidos + plataformas
	z_index = 5  # Delante de árboles y decoraciones de superficie

	GameManager.player_hp_changed.connect(_on_hp_changed)
	GameManager.player_died.connect(_on_player_died)
	GameManager.player_respawned.connect(_do_respawn)
	GameManager.inventory_changed.connect(_refresh_tool_bonuses)
	_refresh_tool_bonuses()


# ═══════════════════════════════════════════════════════════════════════════════
#  CREACIÓN DE COMPONENTES
# ═══════════════════════════════════════════════════════════════════════════════

## Sprite del minero boliviano (pack 40x56): idle + 8 walk.
const PLAYER_IDLE_PATH := "res://assets/sprites/player/player_idle.png"
const PLAYER_WALK_PATHS: Array[String] = [
	"res://assets/sprites/player/player_walk_01.png",
	"res://assets/sprites/player/player_walk_02.png",
	"res://assets/sprites/player/player_walk_03.png",
	"res://assets/sprites/player/player_walk_04.png",
	"res://assets/sprites/player/player_walk_05.png",
	"res://assets/sprites/player/player_walk_06.png",
	"res://assets/sprites/player/player_walk_07.png",
	"res://assets/sprites/player/player_walk_08.png",
]


## Carga textura del pack. Godot no importa PNGs nuevos sin abrir el editor,
## por eso leemos el archivo directo con Image.load_from_file (no load()).
func _load_player_png(res_path: String) -> Texture2D:
	var rel: String = res_path.trim_prefix("res://")
	var candidates: PackedStringArray = PackedStringArray([
		ProjectSettings.globalize_path(res_path),
		ProjectSettings.globalize_path("res://").path_join(rel),
		"C:/Users/wilia/Desktop/MinasDelOlvido".path_join(rel),
		"C:/Users/wilia/Desktop/bolivian_miner_sprite_pack".path_join(rel.get_file()),
	])

	# 1) Lectura directa del PNG (funciona sin .import)
	for abs_path in candidates:
		if abs_path.is_empty():
			continue
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and img.get_width() > 0:
				return ImageTexture.create_from_image(img)

	# 2) Solo si ya fue importado por el editor
	if ResourceLoader.exists(res_path):
		var res: Resource = ResourceLoader.load(res_path, "Texture2D", ResourceLoader.CACHE_MODE_REUSE)
		if res is Texture2D:
			return res as Texture2D

	push_warning("Minero boliviano: no se pudo cargar %s" % res_path)
	return null


func _build_sprite() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED

	# CharacterBody2D: origen = centro del cuerpo. Pack boliviano 40x56 @ 1:1.
	var idle: Texture2D = _load_player_png(PLAYER_IDLE_PATH)
	var from_pack: bool = idle != null
	if idle == null:
		idle = PremiumCatalog.build_player_idle_texture()
	if idle == null:
		idle = _make_player_texture()

	sprite.texture = idle
	sprite.scale = Vector2(1.0, 1.0)
	sprite.centered = true
	sprite.position = Vector2(0, -4)
	sprite.z_index = 10

	base_sprite_scale = sprite.scale
	_sprite_base_y = sprite.position.y
	add_child(sprite)
	_setup_player_anim()
	# Confirmación visual al iniciar (solo una vez por sesión)
	if from_pack:
		call_deferred("_notify_bolivian_sprite_loaded")


func _notify_bolivian_sprite_loaded() -> void:
	if GameManager:
		GameManager.toast_message.emit("👤 Minero boliviano cargado", Color(0.45, 0.9, 0.55))


var _walk_frames: Array = []
var _idle_tex: Texture2D = null
var _walk_i: int = 0
var _walk_t: float = 0.0
var _sprite_base_y: float = -4.0


func _setup_player_anim() -> void:
	_walk_frames.clear()
	_idle_tex = _load_player_png(PLAYER_IDLE_PATH)
	if _idle_tex == null:
		_idle_tex = PremiumCatalog.build_player_idle_texture()
	if _idle_tex == null and sprite:
		_idle_tex = sprite.texture
	if sprite and _idle_tex:
		sprite.texture = _idle_tex

	# Pack boliviano: 8 frames de caminata (carga directa de PNG)
	for path in PLAYER_WALK_PATHS:
		var tex: Texture2D = _load_player_png(path)
		if tex:
			_walk_frames.append(tex)
	if _walk_frames.is_empty():
		for i in range(1, 9):
			var tex2: Texture2D = PremiumCatalog.build_player_walk_frame(i)
			if tex2:
				_walk_frames.append(tex2)


func _update_walk_anim(delta: float) -> void:
	if not sprite:
		return
	if absf(velocity.x) > 20.0 and is_on_floor() and not _walk_frames.is_empty():
		_walk_t += delta
		if _walk_t > 0.09:
			_walk_t = 0.0
			_walk_i = (_walk_i + 1) % _walk_frames.size()
			sprite.texture = _walk_frames[_walk_i]
	else:
		_walk_i = 0
		if _idle_tex and absf(velocity.x) < 10.0:
			sprite.texture = _idle_tex


func _make_player_texture() -> ImageTexture:
	var img := Image.create(32, 48, false, Image.FORMAT_RGBA8)
	for x in range(4, 28):
		for y in range(0, 10):
			img.set_pixel(x, y, Color(0.52, 0.32, 0.14))
	for y in range(0, 6):
		img.set_pixel(2, y, Color(0.65, 0.45, 0.20))
		img.set_pixel(3, y, Color(0.60, 0.40, 0.18))
		img.set_pixel(28, y, Color(0.65, 0.45, 0.20))
		img.set_pixel(29, y, Color(0.60, 0.40, 0.18))
	for x in range(12, 20):
		for y in range(2, 7):
			img.set_pixel(x, y, Color(1.0, 0.90, 0.30))
	for x in range(8, 24):
		for y in range(10, 18):
			img.set_pixel(x, y, Color(0.75, 0.55, 0.38))
	for x in range(7, 25):
		for y in range(16, 24):
			img.set_pixel(x, y, Color(0.48, 0.26, 0.10))
	for p in [Vector2i(10, 13), Vector2i(11, 13), Vector2i(20, 13), Vector2i(21, 13)]:
		img.set_pixel(p.x, p.y, Color(0.08, 0.06, 0.05))
	for x in range(4, 28):
		for y in range(24, 42):
			img.set_pixel(x, y, Color(0.72, 0.38, 0.10))
	for x in range(4, 28):
		for y in range(36, 38):
			img.set_pixel(x, y, Color(0.30, 0.18, 0.06))
	for x in range(5, 14):
		for y in range(42, 48):
			img.set_pixel(x, y, Color(0.35, 0.22, 0.10))
	for x in range(18, 27):
		for y in range(42, 48):
			img.set_pixel(x, y, Color(0.35, 0.22, 0.10))
	for x in range(4, 15):
		for y in range(46, 48):
			img.set_pixel(x, y, Color(0.20, 0.15, 0.08))
	for x in range(17, 28):
		for y in range(46, 48):
			img.set_pixel(x, y, Color(0.20, 0.15, 0.08))
	return ImageTexture.create_from_image(img)


func _build_collision() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 38)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 3)
	add_child(col)


func _build_camera() -> void:
	camera = Camera2D.new()
	# Zoom estilo Terraria: se ve mucho más mundo (antes 2.4 = demasiado cerca).
	# Con tiles 32px y viewport ~1280: zoom ~1.0 → ~40 tiles de ancho visibles.
	camera.zoom = Vector2(1.05, 1.05)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.limit_left = 0
	camera.limit_top = -500
	camera.limit_smoothed = true
	add_child(camera)


func _build_light() -> void:
	# Casco: pozo local suave (no faro ni flash blanco).
	light = GameFX.make_point_light(Color(1.0, 0.78, 0.48), 1.4, 0.35)
	light.position = Vector2(0, -6)
	add_child(light)
	var glow := GameFX.make_additive_glow(Color(1.0, 0.55, 0.22), 90.0, 0.10)
	glow.name = "LanternGlow"
	glow.position = Vector2(0, -6)
	add_child(glow)


func _build_particles() -> void:
	particles = GPUParticles2D.new()
	particles.emitting = false
	particles.amount = 12
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.lifetime = 0.4
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 60.0
	mat.initial_velocity_min = 45.0
	mat.initial_velocity_max = 100.0
	mat.gravity = Vector3(0, 300, 0)
	mat.scale_min = 2.0
	mat.scale_max = 4.5
	particles.process_material = mat
	add_child(particles)


func _build_lava_overlay() -> void:
	lava_overlay = ColorRect.new()
	lava_overlay.color = Color(0.85, 0.18, 0.05, 0.0)
	lava_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	lava_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cl := CanvasLayer.new()
	cl.layer = 10
	cl.add_child(lava_overlay)
	add_child(cl)


func _build_mine_highlight() -> void:
	mine_highlight = Line2D.new()
	mine_highlight.width = 1.5
	mine_highlight.default_color = Color(1.0, 0.95, 0.55, 0.65)
	mine_highlight.z_index = 20
	mine_highlight.closed = true
	mine_highlight.visible = false
	mine_highlight.top_level = true
	var s := float(WorldMap.TILE_SIZE)
	mine_highlight.points = PackedVector2Array([
		Vector2(0, 0), Vector2(s, 0), Vector2(s, s), Vector2(0, s)
	])
	add_child(mine_highlight)


func _build_place_ghost() -> void:
	var s := float(WorldMap.TILE_SIZE)
	place_ghost = Polygon2D.new()
	place_ghost.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(s, 0), Vector2(s, s), Vector2(0, s)
	])
	place_ghost.color = Color(0.4, 1.0, 0.5, 0.35)
	place_ghost.z_index = 19
	place_ghost.top_level = true
	place_ghost.visible = false
	add_child(place_ghost)

	place_ghost_outline = Line2D.new()
	place_ghost_outline.width = 1.5
	place_ghost_outline.closed = true
	place_ghost_outline.points = PackedVector2Array([
		Vector2(0, 0), Vector2(s, 0), Vector2(s, s), Vector2(0, s)
	])
	place_ghost_outline.default_color = Color(1, 1, 1, 0.7)
	place_ghost_outline.z_index = 20
	place_ghost_outline.top_level = true
	place_ghost_outline.visible = false
	add_child(place_ghost_outline)


func _build_aim_cursor() -> void:
	var img := Image.create(9, 9, false, Image.FORMAT_RGBA8)
	var c := Color(1.0, 0.95, 0.7, 0.9)
	for i in range(9):
		img.set_pixel(4, i, c)
		img.set_pixel(i, 4, c)
	img.set_pixel(4, 4, Color(1, 1, 1, 0))
	aim_cursor = Sprite2D.new()
	aim_cursor.texture = ImageTexture.create_from_image(img)
	aim_cursor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	aim_cursor.z_index = 30
	aim_cursor.top_level = true
	aim_cursor.scale = Vector2(1.5, 1.5)
	add_child(aim_cursor)


# ═══════════════════════════════════════════════════════════════════════════════
#  GAME LOOP
# ═══════════════════════════════════════════════════════════════════════════════

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	# Menú de pausa: congelar por completo
	if get_tree().paused:
		invuln_timer = maxf(0.0, invuln_timer - delta)
		velocity = Vector2.ZERO
		return

	invuln_timer = maxf(0.0, invuln_timer - delta)
	_wrong_tool_toast_cd = maxf(0.0, _wrong_tool_toast_cd - delta)
	_update_platform_drop(delta)
	_handle_hook(delta)
	if not hook_active:
		_apply_gravity(delta)
		_handle_movement(delta)
	_check_fall_damage()
	_handle_tools(delta)
	_handle_progression_items()
	_handle_dynamite()
	_handle_build_input(delta)
	_update_facing()
	_update_depth()
	_check_lava(delta)
	_update_visuals(delta)
	_update_walk_anim(delta)
	_update_mine_highlight()
	_update_place_ghost()
	move_and_slide()


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		var g: float = FALL_GRAVITY if velocity.y > 0.0 else GRAVITY
		# Salto variable: soltar antes recorta altura
		if velocity.y < 0.0 and not Input.is_action_pressed("jump"):
			g *= 1.65
		velocity.y = minf(velocity.y + g * delta, TERMINAL_VEL)


func _handle_movement(delta: float) -> void:
	var dir: float = Input.get_axis("move_left", "move_right")
	var target_speed: float = dir * SPEED * speed_mult
	var accel: float = ACCEL if is_on_floor() else AIR_ACCEL

	if dir != 0.0:
		velocity.x = move_toward(velocity.x, target_speed, accel * delta)
	else:
		var fric: float = FRICTION if is_on_floor() else FRICTION * 0.35
		velocity.x = move_toward(velocity.x, 0.0, fric * delta)

	# Coyote + jump buffer + doble salto
	if is_on_floor():
		coyote_timer = COYOTE_TIME
		double_jump_used = false
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)

	if Input.is_action_just_pressed("jump"):
		if is_on_floor() and Input.is_action_pressed("move_down"):
			_start_platform_drop()
			jump_buffer_timer = 0.0
		else:
			jump_buffer_timer = JUMP_BUFFER
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)

	if jump_buffer_timer > 0.0 and coyote_timer > 0.0 and platform_drop_timer <= 0.0:
		velocity.y = JUMP_VELOCITY
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
		double_jump_used = false
		_squash_stretch(Vector2(0.82, 1.18), 0.12)
	elif jump_buffer_timer > 0.0 and has_double_jump and not double_jump_used and not is_on_floor() and coyote_timer <= 0.0:
		# Doble salto (Nube en Botella)
		velocity.y = JUMP_VELOCITY * 0.92
		double_jump_used = true
		jump_buffer_timer = 0.0
		_squash_stretch(Vector2(0.78, 1.22), 0.12)
		GameFX.spawn_dust_burst(get_parent(), global_position + Vector2(0, 10), Color(0.85, 0.9, 1.0), 6)


func _start_platform_drop() -> void:
	## Desactiva colisión con plataformas un instante para caer a través
	platform_drop_timer = PLATFORM_DROP_TIME
	collision_mask = MASK_SOLID
	velocity.y = 60.0
	# Micro-empuje para salir del contacto one-way
	global_position.y += 2.0


func _update_platform_drop(delta: float) -> void:
	if platform_drop_timer > 0.0:
		platform_drop_timer = maxf(0.0, platform_drop_timer - delta)
		collision_mask = MASK_SOLID
		if platform_drop_timer <= 0.0:
			collision_mask = MASK_ALL_TERRAIN


func _check_fall_damage() -> void:
	if is_on_floor():
		if not was_on_floor:
			var dist: float = global_position.y - fall_start_y
			if dist > FALL_DAMAGE_THRESHOLD and not no_fall_damage:
				var dmg := int(dist * FALL_DAMAGE_MULT)
				if dmg > 0:
					GameManager.take_damage(dmg)
			# Aterrizaje suave + polvo
			if dist > 40.0:
				_squash_stretch(Vector2(1.2, 0.75), LAND_SQUASH)
				shake_intensity = minf(dist * 0.02, 5.0)
				if particles:
					particles.global_position = global_position + Vector2(0, 18)
					(particles.process_material as ParticleProcessMaterial).color = Color(0.55, 0.48, 0.38)
					particles.restart()
					particles.emitting = true
		fall_start_y = global_position.y
	elif was_on_floor:
		fall_start_y = global_position.y
	was_on_floor = is_on_floor()


func _check_lava(delta: float) -> void:
	if not world:
		return
	near_lava = world.check_lava_around(global_position, 2)
	var on_lava := world.is_lava_at_world_pos(global_position + Vector2(0, 20))

	if on_lava and invuln_timer <= 0.0:
		lava_damage_acc += LAVA_DAMAGE_PER_SEC * delta
		if lava_damage_acc >= 1.0:
			var dmg := int(lava_damage_acc)
			lava_damage_acc -= dmg
			GameManager.take_damage(dmg)

	var target_alpha: float = 0.28 if on_lava else (0.10 if near_lava else 0.0)
	lava_overlay_alpha = lerpf(lava_overlay_alpha, target_alpha, 0.1)
	lava_overlay.color.a = lava_overlay_alpha

	var tp := world.world_to_tile(global_position)
	var biome_name := world.get_biome_name_at(tp.x, tp.y)
	GameManager.set_biome(biome_name)


func _handle_tools(delta: float) -> void:
	mining_timer = maxf(0, mining_timer - delta)
	place_timer = maxf(0, place_timer - delta)
	attack_timer = maxf(0, attack_timer - delta)
	combo_timer  = maxf(0, combo_timer - delta)
	if combo_timer <= 0:
		combo_count = 0

	# Con inventario/crafteo abiertos no minar ni construir
	if GameManager.ui_blocks_world:
		return

	if Input.is_action_just_pressed("slot_1"):
		current_tool = ToolType.PICKAXE
		GameManager.current_tool = GameManager.Tool.PICKAXE
		_refresh_tool_bonuses()
	elif Input.is_action_just_pressed("slot_2"):
		current_tool = ToolType.SHOVEL
		GameManager.current_tool = GameManager.Tool.SHOVEL
		_refresh_tool_bonuses()
	elif Input.is_action_just_pressed("slot_3"):
		current_tool = ToolType.AXE
		GameManager.current_tool = GameManager.Tool.AXE
		_refresh_tool_bonuses()

	if Input.is_action_pressed("mine") and mining_timer <= 0.0:
		_try_mine()

	# Click derecho: construir si hay bloque seleccionado, si no atacar
	if Input.is_action_pressed("attack"):
		if GameManager.is_build_mode():
			if place_timer <= 0.0:
				_try_place_block()
		elif Input.is_action_just_pressed("attack") and attack_timer <= 0.0:
			_try_attack()

	if Input.is_action_just_pressed("place_torch"):
		_try_place_torch()

	if Input.is_action_just_pressed("use_potion"):
		_try_use_potion()


func _handle_build_input(_delta: float) -> void:
	if Input.is_action_just_pressed("build_prev"):
		GameManager.cycle_build_selection(-1)
	if Input.is_action_just_pressed("build_next"):
		GameManager.cycle_build_selection(1)
	if Input.is_action_just_pressed("build_deselect"):
		GameManager.clear_build_selection()

	for i in range(7):
		if Input.is_action_just_pressed("build_slot_%d" % i):
			GameManager.select_build_index(i)


func _unhandled_input(event: InputEvent) -> void:
	if is_dead:
		return
	# Rueda del ratón: cambiar bloque de construcción
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			GameManager.cycle_build_selection(-1)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			GameManager.cycle_build_selection(1)
			get_viewport().set_input_as_handled()


func _try_place_block() -> void:
	if not world or not GameManager.is_build_mode():
		return
	var item_id: String = GameManager.selected_build_item
	if not GameManager.has_item(item_id):
		GameManager.clear_build_selection()
		return

	var mouse_pos := get_global_mouse_position()
	var tile_pos := world.world_to_tile(mouse_pos)
	var tile_world := world.tile_to_world(tile_pos)
	if global_position.distance_to(tile_world) > PLACE_RANGE:
		return

	# ── Paredes de fondo / muebles / estaciones ──
	if furniture and FurnitureSystem.is_furniture_item(item_id):
		if not furniture.can_place(item_id, tile_pos):
			return
		if not GameManager.remove_from_inventory(item_id, 1):
			return
		if furniture.place(item_id, tile_pos):
			place_timer = PLACE_COOLDOWN
			var col := BuildCatalog.get_block_color(item_id)
			GameFX.spawn_dust_burst(get_parent(), tile_world, col, 5)
			shake_intensity = 1.2
			if item_id == "cama" and furniture.get_bed_spawn() != Vector2.ZERO:
				# Cama en isla flotante → anclar al suelo continuo de esa columna
				if world:
					spawn_position = world.resolve_safe_spawn(furniture.get_bed_spawn())
				else:
					spawn_position = furniture.get_bed_spawn()
		else:
			GameManager.add_to_inventory(item_id, 1)
		return

	# ── Bloques sólidos ──
	var block_type: int = BuildCatalog.get_block_type(item_id)
	if block_type < 0:
		return

	var body_rect := _get_body_world_rect()
	if not world.can_place_block(tile_pos, body_rect, block_type):
		return

	if not GameManager.remove_from_inventory(item_id, 1):
		return

	if world.place_block(tile_pos, block_type, body_rect):
		place_timer = PLACE_COOLDOWN
		if block_type == WorldMap.BlockType.PLATFORM:
			place_timer = PLACE_COOLDOWN * 0.65
		if decorations and decorations.has_method("on_block_placed"):
			decorations.on_block_placed(tile_pos)
		var col := BuildCatalog.get_block_color(item_id)
		GameFX.spawn_dust_burst(get_parent(), tile_world, col, 5)
		shake_intensity = 1.2
		sprite.modulate = Color(1.15, 1.15, 1.05)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.1)
	else:
		GameManager.add_to_inventory(item_id, 1)


func _get_body_world_rect() -> Rect2:
	# Coincide con la hitbox del jugador (~18×38)
	return Rect2(global_position + Vector2(-10, -18), Vector2(20, 40))


func _try_use_potion() -> void:
	if GameManager.player_hp < GameManager.player_max_hp and GameManager.has_item("pocion_vida"):
		GameManager.remove_from_inventory("pocion_vida")
		GameManager.heal(30)
		GameFX.spawn_heal_number(get_parent(), global_position + Vector2(0, -30), 30)
		shake_intensity = 1.5


func _handle_progression_items() -> void:
	if Input.is_action_just_pressed("use_crystal"):
		if GameManager.use_life_crystal():
			GameFX.spawn_heal_number(get_parent(), global_position + Vector2(0, -36), 20)
			GameFX.spawn_death_burst(get_parent(), global_position + Vector2(0, -12), Color(1.0, 0.3, 0.45))
			shake_intensity = 4.0
	if Input.is_action_just_pressed("use_mirror") and GameManager.has_item("espejo_magico"):
		_use_magic_mirror()
	if Input.is_action_just_pressed("challa"):
		if GameManager.do_challa():
			GameFX.spawn_dust_burst(get_parent(), global_position + Vector2(0, 12), Color(0.5, 0.8, 1.0), 10)
			var splash := GameFX.make_additive_glow(Color(0.4, 0.75, 1.0), 80.0, 0.35)
			splash.global_position = global_position + Vector2(0, 10)
			get_parent().add_child(splash)
			var tw := create_tween()
			tw.tween_property(splash, "modulate:a", 0.0, 0.5)
			tw.tween_callback(splash.queue_free)
			shake_intensity = 1.5
	# Mate de coca: curación ligera si no hay vida llena (y sin poción prioritaria)
	if Input.is_action_just_pressed("use_potion") and GameManager.has_item("mate_coca"):
		if GameManager.player_hp < GameManager.player_max_hp:
			if not GameManager.has_item("pocion_vida"):
				GameManager.remove_from_inventory("mate_coca", 1)
				GameManager.heal(15)
				GameFX.spawn_heal_number(get_parent(), global_position + Vector2(0, -30), 15)
				GameManager.toast_message.emit("🍵 Mate de coca — +15 HP", Color(0.5, 0.9, 0.55))


func _handle_dynamite() -> void:
	## [Q] Coloca dinamita a la mira; explota tras un momento (GDD).
	if not Input.is_action_just_pressed("use_dynamite"):
		return
	if GameManager.ui_blocks_world:
		return
	if not GameManager.has_item("dinamita"):
		GameManager.toast_message.emit("Sin dinamita — craftea o habla con K'ari", Color(1.0, 0.7, 0.4))
		return
	if not world:
		return
	var aim: Vector2 = get_global_mouse_position()
	if global_position.distance_to(aim) > MINING_RANGE * 1.6:
		aim = global_position + (aim - global_position).normalized() * MINING_RANGE * 1.4
	if not GameManager.remove_from_inventory("dinamita", 1):
		return
	_place_dynamite(aim)


func _place_dynamite(pos: Vector2) -> void:
	var stick := Sprite2D.new()
	stick.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var img := Image.create(6, 14, false, Image.FORMAT_RGBA8)
	for x in range(6):
		for y in range(2, 14):
			img.set_pixel(x, y, Color(0.75, 0.18, 0.12) if y % 3 != 0 else Color(0.9, 0.85, 0.2))
	for x in range(2, 4):
		img.set_pixel(x, 0, Color(0.15, 0.12, 0.1))
		img.set_pixel(x, 1, Color(1.0, 0.4, 0.1))
	stick.texture = ImageTexture.create_from_image(img)
	stick.scale = Vector2(2.0, 2.0)
	stick.z_index = 15
	stick.global_position = pos
	var parent_n: Node = get_parent()
	parent_n.add_child(stick)
	GameManager.toast_message.emit("💣 ¡Dinami…ta! (3…)", Color(1.0, 0.55, 0.2))
	# Parpadeo de mecha
	var tw := create_tween()
	tw.tween_property(stick, "modulate", Color(2.0, 1.2, 0.4), 0.35)
	tw.tween_property(stick, "modulate", Color.WHITE, 0.35)
	tw.tween_property(stick, "modulate", Color(2.0, 0.8, 0.3), 0.35)
	tw.tween_property(stick, "modulate", Color.WHITE, 0.35)
	tw.tween_property(stick, "modulate", Color(2.5, 0.5, 0.2), 0.4)
	tw.tween_callback(func():
		if is_instance_valid(stick):
			_detonate_dynamite(stick.global_position)
			stick.queue_free()
	)


func _detonate_dynamite(pos: Vector2) -> void:
	if not world:
		return
	var broken: int = world.explode_at(pos, 2.8, 28)
	GameFX.spawn_dust_burst(get_parent(), pos, Color(1.0, 0.45, 0.15), 22)
	GameFX.spawn_death_burst(get_parent(), pos, Color(1.0, 0.55, 0.2))
	# Daño a enemigos cercanos (nodo Enemies hermano del player)
	var parent_n: Node = get_parent()
	var enemies_root: Node = parent_n.get_node_or_null("Enemies") if parent_n else null
	var scan: Array = []
	if enemies_root:
		scan = enemies_root.get_children()
	elif parent_n:
		scan = parent_n.get_children()
	for n in scan:
		if not is_instance_valid(n) or n == self:
			continue
		if not n.has_method("take_damage"):
			continue
		var dead_val = n.get("is_dead")
		if dead_val is bool and dead_val:
			continue
		var d: float = n.global_position.distance_to(pos)
		if d < 96.0:
			var dmg: int = int(lerpf(42.0, 14.0, clampf(d / 96.0, 0.0, 1.0)))
			n.take_damage(dmg, pos)
			if parent_n:
				GameFX.spawn_damage_number(parent_n, n.global_position + Vector2(0, -18), dmg, true)
	# Daño al jugador si está muy cerca
	if global_position.distance_to(pos) < 48.0:
		GameManager.take_damage(int(lerpf(22.0, 6.0, global_position.distance_to(pos) / 48.0)))
		shake_intensity = 14.0
	else:
		shake_intensity = 8.0
	GameManager.toast_message.emit("💥 Boom — %d bloques" % broken, Color(1.0, 0.6, 0.25))


func _use_magic_mirror() -> void:
	var dest := _resolve_respawn_position()
	if dest == Vector2.ZERO:
		return
	GameFX.spawn_dust_burst(get_parent(), global_position, Color(0.6, 0.8, 1.0), 12)
	global_position = dest
	spawn_position = dest  # mantener spawn alineado al suelo seguro
	velocity = Vector2.ZERO
	GameFX.spawn_dust_burst(get_parent(), global_position, Color(0.6, 0.8, 1.0), 12)
	GameManager.toast_message.emit("🪞  Teletransportado al hogar", Color(0.7, 0.9, 1.0))
	shake_intensity = 3.0
	invuln_timer = maxf(invuln_timer, 0.6)


func _handle_hook(_delta: float) -> void:
	## [F]: loot/NPC primero; si tienes gancho, engancha bloques (mantener).
	if Input.is_action_just_pressed("interact") and not hook_active:
		var used_loot := false
		if world_loot_ref:
			used_loot = world_loot_ref._try_interact()
		if used_loot:
			return

	if not GameManager.has_item("gancho") or not world:
		_release_hook()
		return
	if not hook_line:
		hook_line = Line2D.new()
		hook_line.width = 2.0
		hook_line.default_color = Color(0.75, 0.75, 0.8, 0.9)
		hook_line.z_index = 20
		hook_line.top_level = true
		add_child(hook_line)

	if Input.is_action_just_pressed("interact") and not hook_active:
		var aim := get_global_mouse_position()
		var dir: Vector2 = (aim - global_position).normalized()
		var max_len: float = 180.0
		var hit_pos := global_position
		var hit := false
		for i in range(1, 18):
			var p: Vector2 = global_position + dir * (max_len * float(i) / 18.0)
			var t: Vector2i = world.world_to_tile(p)
			var b: int = world.get_block_at(t)
			if b != WorldMap.BlockType.AIR and b != WorldMap.BlockType.PLATFORM and b != WorldMap.BlockType.LAVA and b != WorldMap.BlockType.WATER:
				hit = true
				hit_pos = world.tile_to_world(t)
				break
		if hit:
			hook_active = true
			hook_target = hit_pos
			GameFX.spawn_dust_burst(get_parent(), hit_pos, Color(0.7, 0.7, 0.75), 4)

	if hook_active:
		if not Input.is_action_pressed("interact"):
			_release_hook()
			return
		var to_t: Vector2 = hook_target - global_position
		if to_t.length() < 18.0:
			_release_hook()
			return
		velocity = to_t.normalized() * 320.0
		hook_line.points = PackedVector2Array([global_position, hook_target])
		hook_line.visible = true
	else:
		if hook_line:
			hook_line.visible = false


func _release_hook() -> void:
	hook_active = false
	if hook_line:
		hook_line.visible = false


func _try_mine() -> void:
	if not world:
		return
	var mouse_pos := get_global_mouse_position()

	# 1) Prioridad: talar árbol con hacha
	if decorations and current_tool == ToolType.AXE:
		var tree: SurfaceTree = decorations.find_tree_at(mouse_pos)
		if tree and global_position.distance_to(tree.global_position) <= MINING_RANGE * 1.15:
			var chop_power: int = 1 + mine_power_bonus
			if GameManager.has_item("machete_oro"):
				chop_power += 2
			elif GameManager.has_item("machete_hierro"):
				chop_power += 1
			var felled := tree.take_chop_damage(chop_power)
			particles.global_position = mouse_pos
			(particles.process_material as ParticleProcessMaterial).color = Color(0.5, 0.35, 0.18)
			particles.restart()
			particles.emitting = true
			mining_timer = MINING_COOLDOWN
			shake_intensity = 3.5 if felled else 2.0
			return

	var tile_pos  := world.world_to_tile(mouse_pos)
	var tile_world := world.tile_to_world(tile_pos)
	if global_position.distance_to(tile_world) > MINING_RANGE:
		return

	var block: int = world.get_block_at(tile_pos)
	# Quitar muebles / paredes de fondo en aire
	if (block == WorldMap.BlockType.AIR or block == WorldMap.BlockType.PLATFORM) and furniture:
		var removed: String = furniture.try_remove_at(tile_pos)
		if removed != "":
			GameManager.add_to_inventory(removed, 1)
			GameFX.spawn_item_drop_popup(get_parent(), tile_world, removed, 1)
			GameFX.spawn_dust_burst(get_parent(), tile_world, BuildCatalog.get_block_color(removed), 6)
			mining_timer = PLACE_COOLDOWN
			shake_intensity = 1.5
			return
	# Romper jarrones / abrir cofres al picar cerca
	if world_loot_ref and world_loot_ref.try_break_at(tile_world):
		mining_timer = PLACE_COOLDOWN * 0.8
		shake_intensity = 2.0
		return

	# Cosechar plantas / hongos / hierba (anclados al suelo)
	if decorations and decorations.try_break_prop_at(mouse_pos):
		mining_timer = MINING_COOLDOWN * 0.55
		shake_intensity = 1.5
		return

	if block == WorldMap.BlockType.AIR or block in WorldMap.UNMINEBLE:
		if decorations:
			var tree2: SurfaceTree = decorations.find_tree_at(mouse_pos)
			if tree2 and global_position.distance_to(tree2.global_position) <= MINING_RANGE:
				_wrong_tool_feedback("Necesitas el hacha [3] para talar")
				mining_timer = MINING_COOLDOWN * 0.5
		return

	var power: int = _calc_block_mine_power(block)
	if power <= 0:
		_wrong_tool_feedback(_tool_hint_for_block(block))
		mining_timer = MINING_COOLDOWN
		# Golpe inútil: partículas débiles
		particles.global_position = tile_world
		if block in WorldMap.BLOCK_PROPS:
			(particles.process_material as ParticleProcessMaterial).color = WorldMap.BLOCK_PROPS[block]["color"]
		particles.restart()
		particles.emitting = true
		shake_intensity = 0.8
		return

	var broke := world.damage_block(tile_pos, power)

	var bcol: Color = WorldMap.BLOCK_PROPS[block]["color"] if block in WorldMap.BLOCK_PROPS else Color(0.5, 0.5, 0.5)
	var is_ore: bool = block in [
		WorldMap.BlockType.COAL, WorldMap.BlockType.IRON, WorldMap.BlockType.GOLD,
		WorldMap.BlockType.COPPER, WorldMap.BlockType.TIN, WorldMap.BlockType.LEAD,
		WorldMap.BlockType.SILVER, WorldMap.BlockType.TUNGSTEN, WorldMap.BlockType.PLATINUM,
		WorldMap.BlockType.DEMONITE, WorldMap.BlockType.CRIMTANE, WorldMap.BlockType.METEORITE,
		WorldMap.BlockType.HELLSTONE, WorldMap.BlockType.OBSIDIAN,
	]
	if broke:
		GameFX.spawn_block_break_burst(get_parent(), tile_world, bcol)
	else:
		GameFX.spawn_mining_sparks(get_parent(), tile_world, bcol, is_ore)

	particles.global_position = tile_world
	if particles.process_material is ParticleProcessMaterial:
		(particles.process_material as ParticleProcessMaterial).color = bcol
	particles.restart()
	particles.emitting = true
	mining_timer = MINING_COOLDOWN

	var kick := (tile_world - global_position).normalized() * (4.0 if broke else 2.5)
	sprite.position = kick
	var tw := create_tween()
	tw.tween_property(sprite, "position", Vector2.ZERO, 0.08)

	shake_intensity = (5.5 if broke else 2.2) + power * 0.45
	if is_ore and not broke:
		shake_intensity += 0.8


func _calc_block_mine_power(block: int) -> int:
	## Potencia según herramienta correcta + potencia de pico (Terraria).
	var preferred: String = world.get_block_tool(block)
	var role: String = str(TOOL_INFO[current_tool]["role"])
	var base: int = int(TOOL_INFO[current_tool]["mine"]) + mine_power_bonus

	# Requisitos de pico (demonita, hellstone, obsidiana…)
	if preferred == "pickaxe" and WorldMap.BLOCK_PROPS.has(block):
		var min_pick: int = int(WorldMap.BLOCK_PROPS[block].get("min_pick", 0))
		var pick_pw: int = CraftingRecipes.get_best_pick_power(GameManager.inventory)
		if pick_pw < min_pick:
			return 0

	if role == preferred:
		if current_tool == ToolType.SHOVEL and preferred == "shovel":
			return maxi(2, base + 2)
		if current_tool == ToolType.AXE and preferred == "axe":
			return maxi(2, base + 1)
		if current_tool == ToolType.PICKAXE and preferred == "pickaxe":
			return maxi(1, base)
		return maxi(1, base)

	if preferred == "pickaxe":
		return 0
	if preferred == "axe":
		return 0
	if preferred == "shovel":
		if current_tool == ToolType.PICKAXE:
			return 1
		return 0
	return 0


func _tool_hint_for_block(block: int) -> String:
	var preferred: String = world.get_block_tool(block)
	if preferred == "pickaxe" and WorldMap.BLOCK_PROPS.has(block):
		var min_pick: int = int(WorldMap.BLOCK_PROPS[block].get("min_pick", 0))
		var pick_pw: int = CraftingRecipes.get_best_pick_power(GameManager.inventory)
		if min_pick > 0 and pick_pw < min_pick:
			var need := "un pico más fuerte"
			if min_pick >= 5:
				need = "Pico Pesadilla / Mortífero o superior"
			elif min_pick >= 4:
				need = "Pico de Oro / Tungsteno o superior"
			elif min_pick >= 3:
				need = "Pico de Plata o superior"
			return "Pico insuficiente (req. %s)" % need
	match preferred:
		"pickaxe":
			return "Necesitas el pico [1]"
		"shovel":
			return "Mejor con la pala [2]"
		"axe":
			return "Necesitas el hacha [3]"
	return "Herramienta incorrecta"


func _wrong_tool_feedback(msg: String) -> void:
	if _wrong_tool_toast_cd > 0.0:
		return
	_wrong_tool_toast_cd = 1.0
	GameManager.toast_message.emit(msg, Color(1.0, 0.75, 0.4))


func _try_attack() -> void:
	var dmg: int = int(TOOL_INFO[current_tool]["atk"] * attack_power_mult)
	var is_crit := false
	# Combo de hacha
	if current_tool == ToolType.AXE:
		combo_count += 1
		combo_timer = 0.85
		if combo_count >= 3:
			dmg = int(dmg * 2.0)
			combo_count = 0
			is_crit = true
	# Crítico aleatorio (~12%)
	if not is_crit and randf() < 0.12:
		is_crit = true
		dmg = int(dmg * 1.75)

	var dir_x: float = 1.0 if facing_right else -1.0
	var atk_pos: Vector2 = global_position + Vector2(dir_x * 36.0, -4.0)
	var range_bonus: float = 8.0 if is_crit else 0.0
	attacked.emit(dmg, atk_pos, ATTACK_RANGE + range_bonus, is_crit)
	attack_timer = ATTACK_COOLDOWN * (0.85 if is_crit else 1.0)

	var slash_col: Color = TOOL_INFO[current_tool]["color"]
	slash_col.a = 0.95 if is_crit else 0.8
	GameFX.spawn_attack_slash(get_parent(), atk_pos, facing_right, slash_col, is_crit)

	# Swing + leve embestida
	var swing: float = 0.32 if facing_right else -0.32
	if is_crit:
		swing *= 1.35
	sprite.rotation = swing
	var lunge := Vector2(dir_x * (10.0 if is_crit else 5.0), 0)
	sprite.position = lunge
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "rotation", 0.0, 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "position", Vector2.ZERO, 0.12)
	shake_intensity = 7.0 if is_crit else 3.8


func _try_place_torch() -> void:
	if not world:
		return
	var mouse_pos := get_global_mouse_position()
	var tile_pos  := world.world_to_tile(mouse_pos)
	if world.get_block_at(tile_pos) != WorldMap.BlockType.AIR:
		return
	if global_position.distance_to(mouse_pos) > MINING_RANGE * 1.5:
		return
	world.place_torch(world.tile_to_world(tile_pos), true)


# ─── Visuales ────────────────────────────────────────────────────────────────

func _update_facing() -> void:
	facing_right = get_global_mouse_position().x > global_position.x
	sprite.flip_h = not facing_right


func _update_depth() -> void:
	GameManager.set_depth(global_position.y)


func update_lantern_for_darkness(cave_factor: float, _delta: float) -> void:
	## cave_factor 0 = exterior, 1 = cueva.
	## Pozo pequeño y cálido: se ve el terreno sin quemarlo a blanco (Terraria).
	if not light:
		return
	var has_lantern: bool = GameManager.has_item("linterna")
	# Exterior casi apagado. Cueva: radio corto, energía moderada.
	var energy_day: float = 0.04
	var energy_cave: float = 1.35 if not has_lantern else 1.85
	var scale_day: float = 0.4
	var scale_cave: float = 1.75 if not has_lantern else 2.25
	var base_e: float = lerpf(energy_day, energy_cave, cave_factor)
	var base_s: float = lerpf(scale_day, scale_cave, cave_factor)
	var flicker: float = sin(Time.get_ticks_msec() * 0.004) * (0.02 + cave_factor * 0.04)
	light.energy = base_e + flicker
	light.texture_scale = base_s
	light.enabled = true
	# Color cálido suave (no blanco)
	var flame: Color = GameManager.get_flame_color()
	flame = flame.lerp(Color(1.0, 0.72, 0.38), 0.45)
	if near_lava:
		flame = flame.lerp(Color(1.0, 0.45, 0.15), 0.45)
	light.color = light.color.lerp(flame, 0.12)

	var glow := get_node_or_null("LanternGlow") as Sprite2D
	if glow:
		# Halo mínimo — solo un toque alrededor del casco
		var g_a: float = lerpf(0.0, 0.09 if not has_lantern else 0.13, cave_factor)
		var g_d: float = lerpf(50.0, 100.0 if not has_lantern else 130.0, cave_factor)
		glow.modulate.a = g_a + flicker * 0.02
		var s: float = g_d / 256.0
		glow.scale = Vector2(s, s)
		if near_lava:
			glow.modulate = Color(1.0, 0.4, 0.12, glow.modulate.a)
		else:
			glow.modulate = Color(1.0, 0.5, 0.2, glow.modulate.a)


func _update_visuals(delta: float) -> void:
	# Walk bob (sobre la y base de pies en el suelo)
	if is_on_floor() and absf(velocity.x) > 20.0:
		walk_bob_t += delta * 12.0
		sprite.position.y = _sprite_base_y + sin(walk_bob_t) * 1.5
	else:
		sprite.position.y = lerpf(sprite.position.y, _sprite_base_y, 0.2)
		walk_bob_t = 0.0

	# Invulnerabilidad parpadeo
	if invuln_timer > 0.0:
		sprite.modulate.a = 0.45 if int(invuln_timer * 12.0) % 2 == 0 else 1.0
	else:
		sprite.modulate.a = 1.0

	# Camera shake + ligero look-ahead
	var look := Vector2((1.0 if facing_right else -1.0) * 18.0, clampf(velocity.y * 0.04, -20, 28))
	if shake_intensity > 0:
		camera.offset = look + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_intensity
		shake_intensity = lerpf(shake_intensity, 0.0, 12.0 * delta)
		if shake_intensity < 0.08:
			shake_intensity = 0.0
	else:
		camera.offset = camera.offset.lerp(look, 6.0 * delta)

	# Aim cursor
	aim_cursor.global_position = get_global_mouse_position()


func _update_mine_highlight() -> void:
	if not world:
		mine_highlight.visible = false
		return
	if GameManager.is_build_mode():
		mine_highlight.visible = false
		return
	var mouse_pos := get_global_mouse_position()

	# Highlight de árbol con hacha
	if decorations and current_tool == ToolType.AXE:
		var tree: SurfaceTree = decorations.find_tree_at(mouse_pos)
		if tree and global_position.distance_to(tree.global_position) <= MINING_RANGE * 1.15:
			mine_highlight.visible = true
			var r := tree.get_hit_rect()
			mine_highlight.global_position = r.position
			var s := WorldMap.TILE_SIZE
			# Aproximar rect del árbol con el marco de tile reescalado visualmente
			mine_highlight.points = PackedVector2Array([
				Vector2(0, 0), Vector2(r.size.x, 0), Vector2(r.size.x, r.size.y), Vector2(0, r.size.y)
			])
			var pct: float = 1.0 - float(tree.hp) / float(maxi(1, tree.max_hp))
			mine_highlight.default_color = Color(0.85, 0.65, 0.25, 0.55 + pct * 0.35)
			return

	var tile_pos := world.world_to_tile(mouse_pos)
	var tile_world := world.tile_to_world(tile_pos)
	var block := world.get_block_at(tile_pos)
	var in_range := global_position.distance_to(tile_world) <= MINING_RANGE
	var mineable := block != WorldMap.BlockType.AIR and block not in WorldMap.UNMINEBLE
	var s := float(WorldMap.TILE_SIZE)
	mine_highlight.points = PackedVector2Array([
		Vector2(0, 0), Vector2(s, 0), Vector2(s, s), Vector2(0, s)
	])

	if in_range and mineable:
		mine_highlight.visible = true
		mine_highlight.global_position = Vector2(tile_pos) * WorldMap.TILE_SIZE
		var pct := world.get_block_damage_pct(tile_pos)
		var power := _calc_block_mine_power(block)
		if power > 0:
			mine_highlight.default_color = Color(1.0, 0.95 - pct * 0.4, 0.4, 0.55 + pct * 0.35)
		else:
			# Rojo = herramienta incorrecta
			mine_highlight.default_color = Color(1.0, 0.25, 0.2, 0.55)
	else:
		mine_highlight.visible = false


func _update_place_ghost() -> void:
	if not place_ghost or not world:
		return
	if not GameManager.is_build_mode():
		place_ghost.visible = false
		if place_ghost_outline:
			place_ghost_outline.visible = false
		return

	var mouse_pos := get_global_mouse_position()
	var tile_pos := world.world_to_tile(mouse_pos)
	var tile_world := world.tile_to_world(tile_pos)
	var in_range := global_position.distance_to(tile_world) <= PLACE_RANGE
	var item_id := GameManager.selected_build_item
	var btype := BuildCatalog.get_block_type(item_id)
	var is_furn: bool = FurnitureSystem.is_furniture_item(item_id)
	var can: bool = false
	var fw: int = 1
	var fh: int = 1
	if is_furn and furniture:
		can = in_range and furniture.can_place(item_id, tile_pos)
		var cfg: Dictionary = FurnitureSystem.get_config(item_id)
		fw = int(cfg.get("w", 1))
		fh = int(cfg.get("h", 1))
	elif btype >= 0:
		can = in_range and world.can_place_block(tile_pos, _get_body_world_rect(), btype)
	var corner := Vector2(tile_pos) * WorldMap.TILE_SIZE
	var s := float(WorldMap.TILE_SIZE)

	if is_furn:
		# Fantasma multi-tile (muebles crecen hacia arriba)
		var pw: float = s * float(fw)
		var ph: float = s * float(fh)
		place_ghost.polygon = PackedVector2Array([
			Vector2(0, s - ph), Vector2(pw, s - ph), Vector2(pw, s), Vector2(0, s)
		])
		if place_ghost_outline:
			place_ghost_outline.points = PackedVector2Array([
				Vector2(0, s - ph), Vector2(pw, s - ph), Vector2(pw, s), Vector2(0, s)
			])
	elif btype == WorldMap.BlockType.PLATFORM:
		place_ghost.polygon = PackedVector2Array([
			Vector2(0, 0), Vector2(s, 0), Vector2(s, 8), Vector2(0, 8)
		])
		if place_ghost_outline:
			place_ghost_outline.points = PackedVector2Array([
				Vector2(0, 0), Vector2(s, 0), Vector2(s, 8), Vector2(0, 8)
			])
	else:
		place_ghost.polygon = PackedVector2Array([
			Vector2(0, 0), Vector2(s, 0), Vector2(s, s), Vector2(0, s)
		])
		if place_ghost_outline:
			place_ghost_outline.points = PackedVector2Array([
				Vector2(0, 0), Vector2(s, 0), Vector2(s, s), Vector2(0, s)
			])

	place_ghost.visible = in_range
	place_ghost.color = Color(0.3, 1.0, 0.4, 0.35) if can else Color(1.0, 0.25, 0.2, 0.35)
	place_ghost.global_position = corner
	if place_ghost_outline:
		place_ghost_outline.visible = in_range
		place_ghost_outline.default_color = Color(0.4, 1.0, 0.5, 0.7) if can else Color(1.0, 0.3, 0.25, 0.7)
		place_ghost_outline.global_position = corner

	var base_col := BuildCatalog.get_block_color(item_id)
	if can:
		place_ghost.color = Color(base_col.r, base_col.g, base_col.b, 0.42)
		if place_ghost_outline:
			place_ghost_outline.default_color = Color(0.5, 1.0, 0.55, 0.85)
	else:
		place_ghost.color = Color(0.95, 0.2, 0.15, 0.40)
		if place_ghost_outline:
			place_ghost_outline.default_color = Color(1.0, 0.3, 0.25, 0.9)


func _squash_stretch(scale_mul: Vector2, duration: float) -> void:
	if not sprite:
		return
	sprite.scale = Vector2(base_sprite_scale.x * scale_mul.x, base_sprite_scale.y * scale_mul.y)
	var tw := create_tween()
	tw.tween_property(sprite, "scale", base_sprite_scale, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _on_hp_changed(new_hp: int, _max_hp: int) -> void:
	if new_hp < _prev_hp:
		var dmg := _prev_hp - new_hp
		GameFX.spawn_damage_number(get_parent(), global_position + Vector2(0, -28), dmg)
		GameFX.spawn_hit_sparks(get_parent(), global_position + Vector2(0, -6), Vector2(0, -1), false)
		GameFX.spawn_dust_burst(get_parent(), global_position, Color(0.85, 0.2, 0.15), 6)
		_screen_shake(6.5, 0.2)
		invuln_timer = 0.45
		sprite.modulate = Color(1.8, 0.4, 0.4)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.2)
	elif new_hp > _prev_hp:
		GameFX.spawn_heal_number(get_parent(), global_position + Vector2(0, -28), new_hp - _prev_hp)
	_prev_hp = new_hp


func _screen_shake(intensity: float, duration: float) -> void:
	shake_intensity = maxf(shake_intensity, intensity)
	var tw := create_tween()
	tw.tween_interval(duration)
	tw.tween_callback(func(): shake_intensity = minf(shake_intensity, 0.5))


func _refresh_tool_bonuses() -> void:
	mine_power_bonus = 0
	attack_power_mult = 1.0
	speed_mult = 1.0
	# Velocidad de minado según mejor pico (pick_power de la wiki)
	if current_tool == ToolType.PICKAXE:
		var pp: int = CraftingRecipes.get_best_pick_power(GameManager.inventory)
		# power 1→0 bonus, 2→1, 3→1, 4→2, 5→3, 6→3, 7→4, 8→5
		mine_power_bonus = maxi(0, (pp - 1) / 1)  # escala suave
		if pp >= 7:
			mine_power_bonus = 5
		elif pp >= 5:
			mine_power_bonus = 3
		elif pp >= 4:
			mine_power_bonus = 2
		elif pp >= 2:
			mine_power_bonus = 1
		else:
			mine_power_bonus = 0
	# Hacha
	if current_tool == ToolType.AXE:
		if GameManager.has_item("hacha_demonita"):
			mine_power_bonus = 3
			attack_power_mult = 2.2
		elif GameManager.has_item("machete_oro"):
			mine_power_bonus = 2
			attack_power_mult = 2.0
		elif GameManager.has_item("machete_hierro"):
			mine_power_bonus = 1
			attack_power_mult = 1.5
	# Daño de espadas (siempre aplica si se tiene)
	if GameManager.has_item("espada_infernal"):
		attack_power_mult = maxf(attack_power_mult, 2.6)
	elif GameManager.has_item("espada_demonita"):
		attack_power_mult = maxf(attack_power_mult, 2.2)
	elif GameManager.has_item("espada_oro"):
		attack_power_mult = maxf(attack_power_mult, 1.8)
	elif GameManager.has_item("espada_hierro"):
		attack_power_mult = maxf(attack_power_mult, 1.4)
	elif GameManager.has_item("espada_cobre"):
		attack_power_mult = maxf(attack_power_mult, 1.15)
	elif GameManager.has_item("machete_oro"):
		attack_power_mult = maxf(attack_power_mult, 2.0)
	elif GameManager.has_item("machete_hierro"):
		attack_power_mult = maxf(attack_power_mult, 1.5)
	# Botas
	if GameManager.has_item("botas_infernal"):
		speed_mult = 1.18
	elif GameManager.has_item("botas_oro"):
		speed_mult = 1.15
	elif GameManager.has_item("botas_hierro"):
		speed_mult = 1.12
	# Armaduras + cristales de vida (base)
	var hp_bonus: int = 0
	for id: String in ["casco_cobre", "casco_hierro", "casco_oro", "casco_demonita", "casco_infernal",
			"armadura_cobre", "armadura_hierro", "armadura_oro", "armadura_demonita", "armadura_infernal"]:
		if GameManager.has_item(id) and CraftingRecipes.ITEM_INFO.has(id):
			hp_bonus += int(CraftingRecipes.ITEM_INFO[id].get("hp_bonus", 0))
	var new_max: int = GameManager.player_base_max_hp + hp_bonus
	if new_max != GameManager.player_max_hp:
		GameManager.player_max_hp = new_max
		GameManager.player_hp = mini(GameManager.player_hp, new_max)
		GameManager.player_hp_changed.emit(GameManager.player_hp, GameManager.player_max_hp)
	# Accesorios de movimiento
	if GameManager.has_item("bota_hermes"):
		speed_mult = maxf(speed_mult, 1.25)
	has_double_jump = GameManager.has_item("nube_botella")
	no_fall_damage = GameManager.has_item("herradura")


# ─── Muerte / Respawn ────────────────────────────────────────────────────────

func _on_player_died() -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector2.ZERO
	mine_highlight.visible = false
	sprite.modulate = Color(1.0, 0.3, 0.3, 0.6)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 0.7)


func _do_respawn() -> void:
	# Prioridad: cama → spawn guardado → mundo; siempre sobre terreno continuo (no islas).
	var dest: Vector2 = _resolve_respawn_position()
	if dest != Vector2.ZERO:
		spawn_position = dest
		global_position = dest
	velocity = Vector2.ZERO
	is_dead = false
	invuln_timer = 1.8
	_prev_hp = GameManager.player_hp
	sprite.modulate = Color.WHITE
	_squash_stretch(Vector2(1.3, 0.7), 0.25)
	respawned.emit()


func _resolve_respawn_position() -> Vector2:
	## Elige destino de reaparición y lo ancla a suelo sólido continuo.
	var preferred: Vector2 = Vector2.ZERO
	if furniture and furniture.get_bed_spawn() != Vector2.ZERO:
		preferred = furniture.get_bed_spawn()
	elif spawn_position != Vector2.ZERO:
		preferred = spawn_position
	if world:
		return world.resolve_safe_spawn(preferred)
	return preferred


# ─── API ─────────────────────────────────────────────────────────────────────

func set_world(w: WorldMap) -> void:
	world = w
	# Anclar spawn al suelo continuo (evita islas flotantes del gen / saves viejos)
	if world:
		spawn_position = world.resolve_safe_spawn(global_position)
		global_position = spawn_position
	else:
		spawn_position = global_position


func set_decorations(d: WorldDecoration) -> void:
	decorations = d


func set_furniture(f: FurnitureSystem) -> void:
	furniture = f


func set_world_loot(loot: WorldLoot) -> void:
	world_loot_ref = loot
