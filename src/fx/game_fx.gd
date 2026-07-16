## Efectos visuales compartidos — combate, minado, drops (estilo capturas / Terraria).
class_name GameFX
extends RefCounted


static func spawn_damage_number(parent: Node, world_pos: Vector2, amount: int, is_crit: bool = false) -> void:
	if not parent or not is_instance_valid(parent):
		return
	var lbl := Label.new()
	lbl.text = str(amount) + ("!" if is_crit else "")
	lbl.z_index = 100
	lbl.position = world_pos + Vector2(randf_range(-10, 10), -22)
	lbl.scale = Vector2(0.4, 0.4)
	lbl.add_theme_font_size_override("font_size", 22 if is_crit else 15)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.25) if is_crit else Color(1.0, 0.32, 0.22))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	lbl.add_theme_constant_override("outline_size", 4 if is_crit else 3)
	parent.add_child(lbl)

	var rise: float = 48.0 if is_crit else 36.0
	var tw := parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "scale", Vector2(1.25, 1.25) if is_crit else Vector2(1.0, 1.0), 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", lbl.position.y - rise, 0.75).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:x", lbl.position.x + randf_range(-14, 14), 0.75)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.75).set_delay(0.28)
	tw.set_parallel(false)
	tw.tween_callback(lbl.queue_free)


static func spawn_heal_number(parent: Node, world_pos: Vector2, amount: int) -> void:
	if not parent or not is_instance_valid(parent):
		return
	var lbl := Label.new()
	lbl.text = "+" + str(amount)
	lbl.z_index = 100
	lbl.position = world_pos + Vector2(randf_range(-6, 6), -18)
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color(0.35, 0.95, 0.45))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	lbl.add_theme_constant_override("outline_size", 3)
	parent.add_child(lbl)

	var tw := parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 34.0, 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.7).set_delay(0.22)
	tw.set_parallel(false)
	tw.tween_callback(lbl.queue_free)


static func spawn_pickup_text(parent: Node, world_pos: Vector2, text: String, color: Color = Color(0.95, 0.90, 0.70)) -> void:
	if not parent or not is_instance_valid(parent):
		return
	var lbl := Label.new()
	lbl.text = text
	lbl.z_index = 100
	lbl.position = world_pos + Vector2(randf_range(-12, 4), -20)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	lbl.add_theme_constant_override("outline_size", 2)
	parent.add_child(lbl)

	var tw := parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 32.0, 0.95).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.95).set_delay(0.4)
	tw.set_parallel(false)
	tw.tween_callback(lbl.queue_free)


static func spawn_item_drop_popup(parent: Node, world_pos: Vector2, item_id: String, amount: int = 1) -> void:
	## Drop flotante con icono (estilo capturas: monedas / items).
	if not parent or not is_instance_valid(parent):
		return
	var icon := CraftingRecipes.get_item_icon(item_id) if CraftingRecipes.ITEM_INFO.has(item_id) else "📦"
	var name := CraftingRecipes.get_item_display(item_id) if CraftingRecipes.ITEM_INFO.has(item_id) else item_id
	var text := "%s %s" % [icon, name]
	if amount > 1:
		text += " (%d)" % amount
	var col := Color(0.95, 0.90, 0.70)
	if item_id in ["oro", "platino", "lingote_oro", "lingote_platino"]:
		col = Color(1.0, 0.88, 0.25)
	elif item_id in ["hierro", "cobre", "plata", "plomo", "estano", "tungsteno"]:
		col = Color(0.85, 0.80, 0.70)
	elif item_id in ["gel"]:
		col = Color(0.40, 0.95, 0.45)
	elif item_id in ["demonita", "carmesí"]:
		col = Color(0.85, 0.35, 0.95)
	spawn_pickup_text(parent, world_pos + Vector2(randf_range(-16, 16), randf_range(-8, 4)), text, col)


static func spawn_coin_burst(parent: Node, world_pos: Vector2, copper: int = 0, silver: int = 0) -> void:
	## Monedas flotantes tipo capturas ("Moneda de cobre (14)").
	if copper > 0:
		spawn_pickup_text(parent, world_pos + Vector2(randf_range(-10, 10), 0),
			"Moneda de cobre (%d)" % copper, Color(0.90, 0.55, 0.25))
	if silver > 0:
		spawn_pickup_text(parent, world_pos + Vector2(randf_range(-10, 10), -14),
			"⚪ Moneda de plata (%d)" % silver, Color(0.85, 0.90, 0.95))


static func spawn_dust_burst(parent: Node, world_pos: Vector2, color: Color, amount: int = 8) -> void:
	if not parent or not is_instance_valid(parent):
		return
	var p := GPUParticles2D.new()
	p.z_index = 50
	p.global_position = world_pos
	p.amount = amount
	p.lifetime = 0.45
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = true

	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 70.0
	mat.initial_velocity_min = 35.0
	mat.initial_velocity_max = 95.0
	mat.gravity = Vector3(0, 320, 0)
	mat.scale_min = 1.5
	mat.scale_max = 3.5
	mat.color = color
	p.process_material = mat
	parent.add_child(p)

	var tw := parent.create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(p.queue_free)


static func spawn_hit_sparks(parent: Node, world_pos: Vector2, dir: Vector2 = Vector2.UP, is_crit: bool = false) -> void:
	## Chispas de impacto en combate.
	if not parent or not is_instance_valid(parent):
		return
	var p := GPUParticles2D.new()
	p.z_index = 55
	p.global_position = world_pos
	p.amount = 14 if is_crit else 8
	p.lifetime = 0.35
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = true
	var mat := ParticleProcessMaterial.new()
	var d := dir.normalized() if dir.length() > 0.01 else Vector2.UP
	mat.direction = Vector3(d.x, d.y, 0)
	mat.spread = 55.0 if is_crit else 40.0
	mat.initial_velocity_min = 80.0
	mat.initial_velocity_max = 180.0 if is_crit else 140.0
	mat.gravity = Vector3(0, 200, 0)
	mat.scale_min = 1.2
	mat.scale_max = 2.8
	mat.color = Color(1.0, 0.85, 0.35) if is_crit else Color(1.0, 0.55, 0.25)
	p.process_material = mat
	parent.add_child(p)
	var tw := parent.create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(p.queue_free)

	# Destello central
	var flash := Sprite2D.new()
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var c := Vector2(8, 8)
	for x in range(16):
		for y in range(16):
			var dd: float = Vector2(x, y).distance_to(c) / 8.0
			if dd < 1.0:
				var a: float = (1.0 - dd) * (1.0 - dd)
				img.set_pixel(x, y, Color(1.0, 0.9, 0.5, a))
	flash.texture = ImageTexture.create_from_image(img)
	flash.global_position = world_pos
	flash.z_index = 56
	flash.scale = Vector2(1.2, 1.2) if is_crit else Vector2(0.8, 0.8)
	var fmat := CanvasItemMaterial.new()
	fmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fmat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	flash.material = fmat
	parent.add_child(flash)
	var tw2 := parent.create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(flash, "scale", flash.scale * 2.2, 0.12)
	tw2.tween_property(flash, "modulate:a", 0.0, 0.14)
	tw2.set_parallel(false)
	tw2.tween_callback(flash.queue_free)


static func spawn_death_burst(parent: Node, world_pos: Vector2, color: Color) -> void:
	## Explosión al morir (más densa + anillo).
	if not parent or not is_instance_valid(parent):
		return
	spawn_dust_burst(parent, world_pos, color, 16)
	spawn_hit_sparks(parent, world_pos, Vector2.UP, true)
	var ring := Sprite2D.new()
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var ctr := Vector2(16, 16)
	for x in range(32):
		for y in range(32):
			var d: float = Vector2(x, y).distance_to(ctr)
			if d > 10.0 and d < 14.0:
				var a: float = 1.0 - absf(d - 12.0) / 2.0
				img.set_pixel(x, y, Color(color.r, color.g, color.b, a))
	ring.texture = ImageTexture.create_from_image(img)
	ring.global_position = world_pos
	ring.z_index = 52
	var rmat := CanvasItemMaterial.new()
	rmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	rmat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	ring.material = rmat
	parent.add_child(ring)
	var tw := parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(3.5, 3.5), 0.28).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 0.28)
	tw.set_parallel(false)
	tw.tween_callback(ring.queue_free)


static func spawn_attack_slash(parent: Node, origin: Vector2, facing_right: bool, color: Color = Color(1.0, 0.95, 0.75, 0.85), is_crit: bool = false) -> void:
	if not parent or not is_instance_valid(parent):
		return
	var slash := Node2D.new()
	slash.z_index = 40
	slash.global_position = origin
	parent.add_child(slash)

	var poly := Polygon2D.new()
	var dir: float = 1.0 if facing_right else -1.0
	var reach: float = 58.0 if is_crit else 48.0
	poly.polygon = PackedVector2Array([
		Vector2(0, -8),
		Vector2(dir * reach * 0.85, -22),
		Vector2(dir * reach, 0),
		Vector2(dir * reach * 0.85, 22),
		Vector2(0, 8),
	])
	poly.color = color
	if is_crit:
		poly.color = Color(1.0, 0.85, 0.25, 0.95)
	slash.add_child(poly)

	# Trail de partículas del slash
	var p := GPUParticles2D.new()
	p.amount = 10 if is_crit else 6
	p.lifetime = 0.25
	p.one_shot = true
	p.explosiveness = 0.9
	p.emitting = true
	p.position = Vector2(dir * 28, 0)
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(dir, -0.2, 0)
	mat.spread = 25.0
	mat.initial_velocity_min = 40.0
	mat.initial_velocity_max = 100.0
	mat.gravity = Vector3(0, 80, 0)
	mat.scale_min = 1.0
	mat.scale_max = 2.5
	mat.color = color
	p.process_material = mat
	slash.add_child(p)

	var tw := parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(poly, "modulate:a", 0.0, 0.18)
	tw.tween_property(poly, "scale", Vector2(1.35, 0.65), 0.18)
	tw.set_parallel(false)
	tw.tween_interval(0.15)
	tw.tween_callback(slash.queue_free)


static func spawn_mining_sparks(parent: Node, world_pos: Vector2, block_color: Color, is_ore: bool = false) -> void:
	## Feedback de minado: polvo + chispas de mineral.
	if not parent or not is_instance_valid(parent):
		return
	spawn_dust_burst(parent, world_pos, block_color, 10 if is_ore else 6)
	if is_ore:
		var p := GPUParticles2D.new()
		p.z_index = 51
		p.global_position = world_pos
		p.amount = 10
		p.lifetime = 0.4
		p.one_shot = true
		p.explosiveness = 0.95
		p.emitting = true
		var mat := ParticleProcessMaterial.new()
		mat.direction = Vector3(0, -1, 0)
		mat.spread = 80.0
		mat.initial_velocity_min = 50.0
		mat.initial_velocity_max = 120.0
		mat.gravity = Vector3(0, 280, 0)
		mat.scale_min = 1.0
		mat.scale_max = 2.2
		mat.color = block_color.lightened(0.45)
		p.process_material = mat
		parent.add_child(p)
		var tw := parent.create_tween()
		tw.tween_interval(0.55)
		tw.tween_callback(p.queue_free)


static func spawn_block_break_burst(parent: Node, world_pos: Vector2, block_color: Color) -> void:
	## Romper bloque: ráfaga grande de trozos.
	if not parent or not is_instance_valid(parent):
		return
	spawn_dust_burst(parent, world_pos, block_color, 14)
	var p := GPUParticles2D.new()
	p.z_index = 50
	p.global_position = world_pos
	p.amount = 12
	p.lifetime = 0.55
	p.one_shot = true
	p.explosiveness = 0.92
	p.emitting = true
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 100.0
	mat.initial_velocity_min = 40.0
	mat.initial_velocity_max = 130.0
	mat.gravity = Vector3(0, 400, 0)
	mat.scale_min = 2.0
	mat.scale_max = 4.5
	mat.color = block_color
	p.process_material = mat
	parent.add_child(p)
	var tw := parent.create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(p.queue_free)


static func make_radial_light_texture(size: int = 256) -> ImageTexture:
	## Caída estilo Terraria: núcleo pequeño, bordes suaves (sin quemar a blanco).
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size / 2.0, size / 2.0)
	var radius: float = size / 2.0
	for x in range(size):
		for y in range(size):
			var d: float = Vector2(x, y).distance_to(center) / radius
			var t: float = clampf(d, 0.0, 1.0)
			# Pico ~0.85 (no 1.0) + caída rápida → no satura el terreno
			var a: float = clampf(1.0 - t, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)  # smoothstep
			a = pow(a, 1.55) * 0.82
			img.set_pixel(x, y, Color(a, a, a, 1.0))
	return ImageTexture.create_from_image(img)


static func place_sprite_feet_on_origin(sprite: Sprite2D) -> float:
	## Coloca el sprite con los pies en y=0 del padre (no flota).
	## Devuelve la y base del sprite (para bob sutil sin despegar del suelo).
	if sprite == null or sprite.texture == null:
		return 0.0
	sprite.centered = true
	var h: float = float(sprite.texture.get_height()) * absf(sprite.scale.y)
	var base_y: float = -h * 0.5
	sprite.position = Vector2(0.0, base_y)
	return base_y


static func ground_entity_on_tile(world: Node, tile_x: int, prefer_y: int = -1) -> Vector2:
	## Busca el suelo sólido bajo tile_x y devuelve posición mundial (pies en la cara superior).
	if world == null or not world.has_method("get_block_at"):
		return Vector2.ZERO
	var w: int = int(world.get("WORLD_WIDTH")) if world.get("WORLD_WIDTH") != null else 520
	var h: int = int(world.get("WORLD_HEIGHT")) if world.get("WORLD_HEIGHT") != null else 400
	var ts: int = int(world.get("TILE_SIZE")) if world.get("TILE_SIZE") != null else 32
	tile_x = clampi(tile_x, 1, w - 2)
	var start_y: int = prefer_y if prefer_y >= 0 else 0
	# Si prefer_y dado, buscar desde ahí hacia abajo un tile de aire con sólido debajo
	if prefer_y >= 0:
		for y in range(prefer_y, mini(prefer_y + 80, h - 2)):
			var here: int = world.get_block_at(Vector2i(tile_x, y))
			var below: int = world.get_block_at(Vector2i(tile_x, y + 1))
			var non_solid = world.get("NON_SOLID")
			var is_air: bool = here == -1 or (non_solid is Array and here in non_solid)
			var solid_below: bool = below != -1 and not (non_solid is Array and below in non_solid)
			if is_air and solid_below:
				# Cara superior del bloque sólido (y+1)
				return Vector2(float(tile_x) * float(ts) + float(ts) * 0.5, float(y + 1) * float(ts))
	# Fallback: superficie
	if world.has_method("get_surface_y"):
		var sy: int = world.get_surface_y(tile_x)
		return Vector2(float(tile_x) * float(ts) + float(ts) * 0.5, float(sy) * float(ts))
	return Vector2(float(tile_x) * float(ts), float(start_y) * float(ts))


static func make_point_light(color: Color, texture_scale: float, energy: float, tex: Texture2D = null) -> PointLight2D:
	## PointLight2D para cuevas (sin sombras: oclusores del tilemap la mataban).
	var light := PointLight2D.new()
	light.texture = tex if tex else make_radial_light_texture(256)
	light.texture_scale = texture_scale
	light.energy = energy
	light.color = color
	light.shadow_enabled = false
	light.blend_mode = PointLight2D.BLEND_MODE_ADD
	light.range_item_cull_mask = 1
	return light


static func make_additive_glow(color: Color, diameter_px: float, alpha: float = 0.22) -> Sprite2D:
	## Halo sutil de antorcha (naranja suave). Alpha bajo = no bola amarilla.
	var spr := Sprite2D.new()
	spr.texture = make_radial_light_texture(256)
	var s: float = diameter_px / 256.0
	spr.scale = Vector2(s, s)
	spr.modulate = Color(color.r, color.g, color.b, clampf(alpha, 0.0, 1.0))
	spr.z_index = -2
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	spr.material = mat
	return spr
