extends Node
## Autoload singleton ("TextureFactory").
## Generates crisp low-resolution PS2-era procedural textures and caches
## StandardMaterial3D instances for all maps (Courtyard, Apartments, Forest, Airport)
## and characters without external image dependencies.

var _materials: Dictionary = {} # String -> StandardMaterial3D


func get_material(mat_name: String, uv_scale: Vector3 = Vector3.ONE) -> StandardMaterial3D:
	var cache_key := "%s_%.2f_%.2f" % [mat_name, uv_scale.x, uv_scale.y]
	if _materials.has(cache_key):
		return _materials[cache_key]

	var mat := StandardMaterial3D.new()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.88
	mat.metallic = 0.0
	mat.uv1_scale = uv_scale
	if uv_scale != Vector3.ONE:
		mat.uv1_triplanar = true

	var tex := _build_texture(mat_name)
	if tex != null:
		mat.albedo_texture = tex

	match mat_name:
		"metal_rust", "car_blue", "car_red", "gun_metal", "corrugated_metal", "van_white", "conveyor_belt", "metro_tunnel_wall", "escalator_steps", "metro_train_blue":
			mat.roughness = 0.52
			mat.metallic = 0.35
		"airport_floor", "airport_marble", "granite_mausoleum", "granite_black", "metro_marble_red", "metro_marble_cream", "metro_granite_floor", "metro_platform_edge":
			mat.roughness = 0.34
			mat.metallic = 0.08
		"soviet_gold":
			mat.roughness = 0.30
			mat.metallic = 0.65
		"pool_tile_white", "pool_tile_teal", "pool_tile_mosaic", "pool_deck_wet":
			mat.roughness = 0.26
			mat.metallic = 0.06
		"pool_water":
			mat.albedo_color = Color(0.55, 0.90, 0.92, 0.56)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.roughness = 0.12
			mat.metallic = 0.08
			mat.emission_enabled = true
			mat.emission = Color(0.10, 0.32, 0.36)
			mat.emission_energy_multiplier = 0.30
		"pool_skylight":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(0.76, 0.93, 0.95)
		"metro_chandelier_glow":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(1.0, 0.90, 0.64)
		"metro_sign_m":
			mat.emission_enabled = true
			mat.emission = Color(0.85, 0.22, 0.18)
			mat.emission_energy_multiplier = 0.45
		"clock_face":
			mat.emission_enabled = true
			mat.emission = Color(0.92, 0.78, 0.34)
			mat.emission_energy_multiplier = 0.35
		"window_lit":
			mat.emission_enabled = true
			mat.emission = Color(0.95, 0.78, 0.42)
			mat.emission_energy_multiplier = 0.85
		"departure_board":
			mat.emission_enabled = true
			mat.emission = Color(0.95, 0.72, 0.22)
			mat.emission_energy_multiplier = 0.55
		"glass_dark":
			mat.roughness = 0.22
			mat.metallic = 0.22
		"glass_terminal":
			mat.albedo_color = Color(0.65, 0.78, 0.86, 0.40)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.roughness = 0.15
			mat.metallic = 0.15
		"fluorescent":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(0.92, 0.98, 0.90)
		"backrooms_light":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(0.98, 0.95, 0.72)
		"backrooms_light_off":
			mat.roughness = 0.50
			mat.metallic = 0.05
		"office_light_on":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(0.92, 0.96, 0.98)
		"office_light_off":
			mat.roughness = 0.48
			mat.metallic = 0.06
		"office_glass":
			mat.albedo_color = Color(0.58, 0.74, 0.78, 0.34)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.roughness = 0.14
			mat.metallic = 0.12
		"office_elevator":
			mat.roughness = 0.34
			mat.metallic = 0.58
		"office_wood_mahogany":
			mat.roughness = 0.44
			mat.metallic = 0.06
		"office_server_rack":
			mat.roughness = 0.42
			mat.metallic = 0.40
			mat.emission_enabled = true
			mat.emission = Color(0.10, 0.55, 0.24)
			mat.emission_energy_multiplier = 0.35
		"office_vending":
			mat.emission_enabled = true
			mat.emission = Color(0.76, 0.84, 0.92)
			mat.emission_energy_multiplier = 0.42
		"office_exit_sign":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(1.0, 0.24, 0.20)
		"office_logo_wall":
			mat.emission_enabled = true
			mat.emission = Color(0.36, 0.62, 0.78)
			mat.emission_energy_multiplier = 0.38

	_materials[cache_key] = mat
	return mat


func make_solid_material(color: Color, roughness: float = 0.82, metallic: float = 0.05) -> StandardMaterial3D:
	var key := "solid_%s_%.2f_%.2f" % [color.to_html(), roughness, metallic]
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_materials[key] = mat
	return mat


@warning_ignore("integer_division")
func _build_texture(mat_name: String) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(mat_name)
	var size := 64
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)

	match mat_name:
		"asphalt":
			_fill_noise(img, rng, Color(0.24, 0.25, 0.26), 0.07)
			for i in range(size):
				if i % 19 == 0:
					img.set_pixel(i, (i * 3) % size, Color(0.14, 0.14, 0.15))

		"concrete_panel":
			_fill_noise(img, rng, Color(0.54, 0.53, 0.49), 0.06)
			for x in range(size):
				img.set_pixel(x, 0, Color(0.30, 0.29, 0.27))
				img.set_pixel(x, 32, Color(0.34, 0.33, 0.31))
			for y in range(size):
				img.set_pixel(0, y, Color(0.30, 0.29, 0.27))
				img.set_pixel(32, y, Color(0.35, 0.34, 0.32))
			for x in range(0, size, 7):
				for y in range(1, 14):
					var c := img.get_pixel(x, y)
					img.set_pixel(x, y, c.darkened(0.12))

		"panel_ochre":
			_fill_noise(img, rng, Color(0.64, 0.56, 0.42), 0.06)
			for x in range(size):
				img.set_pixel(x, 0, Color(0.38, 0.33, 0.25))
				img.set_pixel(x, 32, Color(0.40, 0.35, 0.27))
			for y in range(size):
				img.set_pixel(0, y, Color(0.38, 0.33, 0.25))

		"panel_facade_windows":
			_fill_noise(img, rng, Color(0.52, 0.51, 0.47), 0.05)
			for row in range(2):
				for col in range(2):
					var wx := col * 32 + 7
					var wy := row * 32 + 7
					var lit := rng.randf() < 0.28
					var win_col := Color(0.76, 0.64, 0.36) if lit else Color(0.12, 0.16, 0.20)
					_fill_rect(img, wx, wy, 18, 18, Color(0.32, 0.31, 0.29))
					_fill_rect(img, wx + 2, wy + 2, 14, 14, win_col)
					_fill_rect(img, wx + 8, wy + 2, 2, 14, Color(0.62, 0.60, 0.56))
					_fill_rect(img, wx + 2, wy + 7, 14, 2, Color(0.62, 0.60, 0.56))

		"dirt_grass":
			_fill_noise(img, rng, Color(0.28, 0.33, 0.20), 0.08)
			for i in range(90):
				var px := rng.randi_range(0, size - 2)
				var py := rng.randi_range(0, size - 2)
				img.set_pixel(px, py, Color(0.36, 0.31, 0.22))

		"forest_floor":
			# Damp autumn Russian taiga moss, mud & fallen pine needles
			_fill_noise(img, rng, Color(0.24, 0.27, 0.16), 0.08)
			for i in range(140):
				var px := rng.randi_range(0, size - 2)
				var py := rng.randi_range(0, size - 2)
				var leaf_col := Color(0.42, 0.28, 0.14) if i % 3 == 0 else Color(0.19, 0.24, 0.12)
				_fill_rect(img, px, py, 2, 2, leaf_col)

		"mud_road":
			_fill_noise(img, rng, Color(0.31, 0.25, 0.19), 0.07)
			for x in range(size):
				if (x > 10 and x < 22) or (x > 42 and x < 54):
					for y in range(size):
						img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.16))

		"birch_bark":
			# Iconic white Russian birch tree bark with dark horizontal lenticels
			_fill_noise(img, rng, Color(0.84, 0.83, 0.78), 0.04)
			for i in range(42):
				var bx := rng.randi_range(0, size - 10)
				var by := rng.randi_range(0, size - 3)
				_fill_rect(img, bx, by, rng.randi_range(4, 12), rng.randi_range(1, 3), Color(0.16, 0.15, 0.14))

		"pine_bark":
			_fill_noise(img, rng, Color(0.30, 0.21, 0.14), 0.06)
			for x in range(0, size, 5):
				for y in range(size):
					img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.22))

		"pine_needles":
			_fill_noise(img, rng, Color(0.14, 0.26, 0.15), 0.07)
			for i in range(120):
				_fill_rect(img, rng.randi_range(0, size - 3), rng.randi_range(0, size - 3), 2, 2, Color(0.18, 0.34, 0.18))

		"birch_leaves":
			# Golden-green autumn birch foliage
			_fill_noise(img, rng, Color(0.56, 0.54, 0.20), 0.09)
			for i in range(100):
				_fill_rect(img, rng.randi_range(0, size - 3), rng.randi_range(0, size - 3), 2, 2, Color(0.38, 0.46, 0.18))

		"moss_rock":
			_fill_noise(img, rng, Color(0.40, 0.41, 0.39), 0.08)
			for y in range(0, 24):
				for x in range(size):
					if rng.randf() < 0.45:
						img.set_pixel(x, y, Color(0.24, 0.33, 0.18))

		"cabin_logs":
			_fill_noise(img, rng, Color(0.38, 0.25, 0.14), 0.05)
			for y in range(0, size, 12):
				for x in range(size):
					img.set_pixel(x, y, Color(0.18, 0.11, 0.06))
					if y + 1 < size:
						img.set_pixel(x, y + 1, Color(0.24, 0.15, 0.08))

		"corrugated_metal":
			# Classic Russian metal courtyard garage ("rakushka")
			_fill_noise(img, rng, Color(0.42, 0.45, 0.46), 0.04)
			for x in range(0, size, 4):
				for y in range(size):
					img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.24))
					if x + 1 < size:
						img.set_pixel(x + 1, y, img.get_pixel(x + 1, y).lightened(0.12))

		"van_white":
			_fill_noise(img, rng, Color(0.76, 0.77, 0.74), 0.03)
			_fill_rect(img, 0, 34, size, 6, Color(0.18, 0.36, 0.58))

		"military_green":
			_fill_noise(img, rng, Color(0.24, 0.30, 0.19), 0.05)

		"sand":
			_fill_noise(img, rng, Color(0.68, 0.60, 0.43), 0.06)

		"brick_soviet":
			_fill_noise(img, rng, Color(0.56, 0.33, 0.26), 0.06)
			for y in range(size):
				if y % 8 == 0:
					for x in range(size):
						img.set_pixel(x, y, Color(0.45, 0.43, 0.39))
				else:
					var offset := 0 if (y / 8) % 2 == 0 else 8
					for x in range(size):
						if (x + offset) % 16 == 0:
							img.set_pixel(x, y, Color(0.45, 0.43, 0.39))

		"hallway_wall":
			for y in range(size):
				for x in range(size):
					var n := rng.randf_range(-0.04, 0.04)
					var base: Color
					if y < 30:
						base = Color(0.70, 0.69, 0.62)
					elif y == 30 or y == 31:
						base = Color(0.18, 0.30, 0.22)
					else:
						base = Color(0.27, 0.42, 0.32)
					img.set_pixel(x, y, Color(clampf(base.r + n, 0, 1), clampf(base.g + n, 0, 1), clampf(base.b + n, 0, 1)))

		"wallpaper_floral":
			_fill_noise(img, rng, Color(0.66, 0.60, 0.46), 0.04)
			for y in range(4, size, 16):
				for x in range(4, size, 16):
					_fill_rect(img, x, y, 4, 4, Color(0.56, 0.46, 0.34))
					img.set_pixel(x + 1, y + 1, Color(0.72, 0.56, 0.38))

		"wallpaper_blue":
			_fill_noise(img, rng, Color(0.54, 0.60, 0.62), 0.04)
			for x in range(0, size, 8):
				for y in range(size):
					img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.08))

		"wallpaper_green":
			_fill_noise(img, rng, Color(0.52, 0.59, 0.48), 0.04)
			for x in range(0, size, 12):
				for y in range(size):
					img.set_pixel(x, y, img.get_pixel(x, y).lightened(0.06))

		"kitchen_tile":
			_fill_noise(img, rng, Color(0.76, 0.78, 0.74), 0.03)
			for y in range(size):
				for x in range(size):
					if x % 16 == 0 or y % 16 == 0:
						img.set_pixel(x, y, Color(0.46, 0.48, 0.46))
					elif ((x / 16) + (y / 16)) % 2 == 0:
						img.set_pixel(x, y, Color(0.62, 0.74, 0.72))

		"parquet":
			for y in range(size):
				for x in range(size):
					var plank := ((x / 16) + (y / 8)) % 3
					var base := Color(0.47, 0.32, 0.19) if plank == 0 else (Color(0.42, 0.28, 0.16) if plank == 1 else Color(0.51, 0.35, 0.21))
					var n := rng.randf_range(-0.03, 0.03)
					if x % 16 == 0 or y % 8 == 0:
						base = base.darkened(0.32)
					img.set_pixel(x, y, Color(clampf(base.r + n, 0, 1), clampf(base.g + n, 0, 1), clampf(base.b + n, 0, 1)))

		"linoleum":
			for y in range(size):
				for x in range(size):
					var odd := ((x / 16) + (y / 16)) % 2 == 0
					var base := Color(0.56, 0.53, 0.46) if odd else Color(0.37, 0.36, 0.32)
					var n := rng.randf_range(-0.03, 0.03)
					img.set_pixel(x, y, Color(clampf(base.r + n, 0, 1), clampf(base.g + n, 0, 1), clampf(base.b + n, 0, 1)))

		"airport_floor":
			# Soviet Sheremetyevo-style polished terrazzo/granite terminal tiles
			_fill_noise(img, rng, Color(0.62, 0.63, 0.60), 0.04)
			for y in range(size):
				for x in range(size):
					if x % 32 == 0 or y % 32 == 0:
						img.set_pixel(x, y, Color(0.38, 0.39, 0.38))
					elif rng.randf() < 0.06:
						img.set_pixel(x, y, Color(0.46, 0.46, 0.44))

		"airport_carpet":
			# Classic institutional dark blue-grey gate lounge carpet
			_fill_noise(img, rng, Color(0.20, 0.27, 0.36), 0.05)
			for y in range(0, size, 8):
				for x in range(0, size, 8):
					img.set_pixel(x, y, Color(0.28, 0.36, 0.46))

		"airport_marble":
			# Cream-grey Soviet terminal marble wall cladding
			_fill_noise(img, rng, Color(0.74, 0.72, 0.67), 0.04)
			for x in range(size):
				img.set_pixel(x, 0, Color(0.48, 0.46, 0.42))
				img.set_pixel(x, 32, Color(0.52, 0.50, 0.46))
			for y in range(size):
				img.set_pixel(0, y, Color(0.48, 0.46, 0.42))

		"airport_sign_blue":
			_fill_noise(img, rng, Color(0.12, 0.28, 0.54), 0.03)
			_fill_rect(img, 6, 18, size - 12, 6, Color(0.92, 0.88, 0.68))
			_fill_rect(img, 6, 36, size - 22, 6, Color(0.92, 0.88, 0.68))

		"departure_board":
			# Split-flap Soviet airport flight schedule board (amber text on charcoal)
			_fill_noise(img, rng, Color(0.08, 0.09, 0.10), 0.02)
			for row in range(6):
				var y := 6 + row * 9
				_fill_rect(img, 4, y, 10, 4, Color(0.95, 0.76, 0.22))
				_fill_rect(img, 18, y, 22, 4, Color(0.88, 0.86, 0.76))
				_fill_rect(img, 44, y, 14, 4, Color(0.32, 0.85, 0.42) if row % 2 == 0 else Color(0.92, 0.32, 0.24))

		"conveyor_belt":
			_fill_noise(img, rng, Color(0.16, 0.17, 0.18), 0.03)
			for y in range(0, size, 8):
				for x in range(size):
					img.set_pixel(x, y, Color(0.28, 0.29, 0.30))

		"glass_terminal":
			_fill_noise(img, rng, Color(0.55, 0.70, 0.78), 0.03)

		"ceiling_plaster":
			_fill_noise(img, rng, Color(0.72, 0.71, 0.67), 0.04)

		"soviet_rug":
			_fill_noise(img, rng, Color(0.55, 0.12, 0.12), 0.05)
			_fill_rect(img, 4, 4, size - 8, 4, Color(0.76, 0.58, 0.24))
			_fill_rect(img, 4, size - 8, size - 8, 4, Color(0.76, 0.58, 0.24))
			_fill_rect(img, 4, 4, 4, size - 8, Color(0.76, 0.58, 0.24))
			_fill_rect(img, size - 8, 4, 4, size - 8, Color(0.76, 0.58, 0.24))
			_fill_rect(img, 18, 18, size - 36, size - 36, Color(0.18, 0.14, 0.16))
			_fill_rect(img, 24, 24, size - 48, size - 48, Color(0.78, 0.62, 0.26))

		"wood_worn":
			_fill_noise(img, rng, Color(0.40, 0.26, 0.15), 0.05)
			for y in range(0, size, 4):
				for x in range(size):
					img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.08))

		"metal_rust":
			_fill_noise(img, rng, Color(0.38, 0.26, 0.20), 0.09)
			for i in range(60):
				_fill_rect(img, rng.randi_range(0, size - 4), rng.randi_range(0, size - 4), 3, 3, Color(0.52, 0.27, 0.14))

		"metal_green":
			_fill_noise(img, rng, Color(0.22, 0.42, 0.30), 0.06)

		"playground_red":
			_fill_noise(img, rng, Color(0.68, 0.20, 0.17), 0.06)

		"playground_yellow":
			_fill_noise(img, rng, Color(0.78, 0.62, 0.18), 0.06)

		"playground_blue":
			_fill_noise(img, rng, Color(0.20, 0.38, 0.62), 0.06)

		"car_blue":
			_fill_noise(img, rng, Color(0.20, 0.36, 0.54), 0.03)

		"car_red":
			_fill_noise(img, rng, Color(0.56, 0.18, 0.16), 0.03)

		"gun_metal":
			_fill_noise(img, rng, Color(0.20, 0.21, 0.23), 0.04)

		"glass_dark":
			_fill_noise(img, rng, Color(0.12, 0.16, 0.20), 0.03)

		"window_lit":
			_fill_noise(img, rng, Color(0.84, 0.72, 0.42), 0.04)

		"door_wood":
			_fill_noise(img, rng, Color(0.36, 0.22, 0.13), 0.04)
			_fill_rect(img, 8, 8, size - 16, 20, Color(0.30, 0.18, 0.10))
			_fill_rect(img, 8, 36, size - 16, 20, Color(0.30, 0.18, 0.10))

		"tracksuit_black":
			_make_tracksuit(img, rng, Color(0.11, 0.11, 0.13), Color(0.92, 0.92, 0.92))

		"tracksuit_navy":
			_make_tracksuit(img, rng, Color(0.13, 0.19, 0.33), Color(0.92, 0.92, 0.92))

		"tracksuit_burgundy":
			_make_tracksuit(img, rng, Color(0.38, 0.12, 0.15), Color(0.92, 0.90, 0.84))

		"tracksuit_green":
			_make_tracksuit(img, rng, Color(0.13, 0.28, 0.19), Color(0.90, 0.92, 0.88))

		"cop_uniform":
			_fill_noise(img, rng, Color(0.14, 0.20, 0.34), 0.03)
			_fill_rect(img, 30, 0, 4, size, Color(0.78, 0.16, 0.18))

		"backrooms_wallpaper":
			# Iconic Level 0 mono-yellow wallpaper with repeating stripes, diamond/arrow motif & damp baseboard stain
			_fill_noise(img, rng, Color(0.75, 0.69, 0.40), 0.04)
			for x in range(0, size, 8):
				for y in range(size):
					img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.08))
					if x + 1 < size:
						img.set_pixel(x + 1, y, img.get_pixel(x + 1, y).lightened(0.04))
			# Subtle repeating retro arrow/damask wallpaper motif
			for ry in range(4, size - 8, 16):
				for rx in range(2, size - 6, 16):
					var m_col := Color(0.62, 0.56, 0.31)
					_fill_rect(img, rx + 2, ry, 2, 6, m_col)
					img.set_pixel(rx + 1, ry + 1, m_col)
					img.set_pixel(rx + 4, ry + 1, m_col)
					img.set_pixel(rx, ry + 3, m_col)
					img.set_pixel(rx + 5, ry + 3, m_col)
			# Damp brownish water-stain gradient along bottom edge
			for y in range(52, size):
				var damp := float(y - 52) / 12.0
				for x in range(size):
					img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.28 * damp))

		"backrooms_carpet":
			# Damp, stained mustard-beige commercial office carpet
			_fill_noise(img, rng, Color(0.56, 0.49, 0.28), 0.07)
			for y in range(0, size, 2):
				for x in range(0, size, 4):
					img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.07))
			# Irregular damp water-stain blotches
			for i in range(6):
				var sx := rng.randi_range(6, size - 14)
				var sy := rng.randi_range(6, size - 14)
				var sw := rng.randi_range(6, 12)
				var sh := rng.randi_range(6, 12)
				for py in range(sy, mini(size, sy + sh)):
					for px in range(sx, mini(size, sx + sw)):
						img.set_pixel(px, py, img.get_pixel(px, py).darkened(0.14))

		"backrooms_ceiling":
			# Grimy suspended acoustic drop-ceiling tiles with metallic grid seams
			_fill_noise(img, rng, Color(0.68, 0.65, 0.50), 0.05)
			for i in range(180):
				img.set_pixel(rng.randi_range(0, size - 1), rng.randi_range(0, size - 1), Color(0.45, 0.43, 0.34))
			for i in range(size):
				img.set_pixel(i, 0, Color(0.36, 0.35, 0.30))
				img.set_pixel(i, 1, Color(0.44, 0.43, 0.36))
				img.set_pixel(i, 32, Color(0.36, 0.35, 0.30))
				img.set_pixel(0, i, Color(0.36, 0.35, 0.30))
				img.set_pixel(1, i, Color(0.44, 0.43, 0.36))
				img.set_pixel(32, i, Color(0.36, 0.35, 0.30))

		"backrooms_trim":
			_fill_noise(img, rng, Color(0.32, 0.27, 0.16), 0.04)

		"backrooms_damp_patch":
			_fill_noise(img, rng, Color(0.28, 0.25, 0.14), 0.06)

		"backrooms_light_off":
			_fill_noise(img, rng, Color(0.42, 0.41, 0.35), 0.03)
			for x in range(size):
				img.set_pixel(x, 0, Color(0.22, 0.22, 0.20))
				img.set_pixel(x, size - 1, Color(0.22, 0.22, 0.20))
			for y in range(size):
				img.set_pixel(0, y, Color(0.22, 0.22, 0.20))
				img.set_pixel(size - 1, y, Color(0.22, 0.22, 0.20))

		# ---- RED SQUARE (MOSCOW SOVIET) TEXTURES ----
		"cobblestone_red":
			# Iconic Moscow Red Square dark basalt paving blocks (bruschatka)
			_fill_noise(img, rng, Color(0.29, 0.29, 0.31), 0.06)
			for y in range(size):
				var row_idx := y / 8
				if y % 8 == 0:
					for x in range(size):
						img.set_pixel(x, y, Color(0.15, 0.15, 0.17))
				else:
					var off := 0 if row_idx % 2 == 0 else 6
					for x in range(size):
						if (x + off) % 12 == 0:
							img.set_pixel(x, y, Color(0.16, 0.16, 0.18))
						elif rng.randf() < 0.08:
							img.set_pixel(x, y, img.get_pixel(x, y).lightened(0.08))

		"kremlin_brick":
			# Deep crimson-terracotta Moscow Kremlin fortress brick
			_fill_noise(img, rng, Color(0.54, 0.18, 0.15), 0.06)
			for y in range(size):
				if y % 8 == 0:
					for x in range(size):
						img.set_pixel(x, y, Color(0.36, 0.28, 0.25))
				else:
					var off := 0 if (y / 8) % 2 == 0 else 8
					for x in range(size):
						if (x + off) % 16 == 0:
							img.set_pixel(x, y, Color(0.36, 0.28, 0.25))

		"granite_mausoleum":
			# Polished deep crimson-brown Shoksha quartzite granite (Lenin's Mausoleum)
			_fill_noise(img, rng, Color(0.34, 0.11, 0.11), 0.05)
			for i in range(size):
				img.set_pixel(i, 0, Color(0.16, 0.07, 0.07))
				img.set_pixel(i, 32, Color(0.18, 0.08, 0.08))
				img.set_pixel(0, i, Color(0.16, 0.07, 0.07))
				img.set_pixel(32, i, Color(0.18, 0.08, 0.08))
			for i in range(90):
				img.set_pixel(rng.randi_range(0, size - 1), rng.randi_range(0, size - 1), Color(0.46, 0.18, 0.16))

		"granite_black":
			# Dark polished labradorite granite bands
			_fill_noise(img, rng, Color(0.11, 0.11, 0.13), 0.03)
			for i in range(70):
				img.set_pixel(rng.randi_range(0, size - 1), rng.randi_range(0, size - 1), Color(0.22, 0.24, 0.28))

		"gum_facade":
			# Warm limestone/sandstone Russian Revival GUM department store facade with arched windows
			_fill_noise(img, rng, Color(0.76, 0.71, 0.60), 0.04)
			for col in range(2):
				var wx := col * 32 + 6
				_fill_rect(img, wx - 2, 10, 24, 42, Color(0.62, 0.56, 0.45))
				_fill_rect(img, wx, 14, 20, 36, Color(0.18, 0.22, 0.26))
				_fill_rect(img, wx + 4, 18, 12, 26, Color(0.74, 0.62, 0.36) if col == 0 else Color(0.24, 0.28, 0.34))
				_fill_rect(img, wx + 9, 14, 2, 36, Color(0.72, 0.67, 0.56))
			_fill_rect(img, 0, 0, size, 5, Color(0.84, 0.80, 0.70))
			_fill_rect(img, 0, 56, size, 4, Color(0.54, 0.49, 0.40))

		"cathedral_stripe":
			# Colorful St. Basil's onion-dome chevron/stripe pattern
			for y in range(size):
				for x in range(size):
					var band := ((x + y) / 8) % 4
					var col: Color
					match band:
						0: col = Color(0.74, 0.18, 0.14)
						1: col = Color(0.86, 0.72, 0.24)
						2: col = Color(0.16, 0.48, 0.26)
						_: col = Color(0.84, 0.82, 0.74)
					var n := rng.randf_range(-0.04, 0.04)
					img.set_pixel(x, y, Color(clampf(col.r + n, 0, 1), clampf(col.g + n, 0, 1), clampf(col.b + n, 0, 1)))

		"cathedral_blue":
			for y in range(size):
				for x in range(size):
					var band := ((x - y + 64) / 8) % 2
					var col := Color(0.16, 0.34, 0.64) if band == 0 else Color(0.86, 0.84, 0.78)
					var n := rng.randf_range(-0.03, 0.03)
					img.set_pixel(x, y, Color(clampf(col.r + n, 0, 1), clampf(col.g + n, 0, 1), clampf(col.b + n, 0, 1)))

		"soviet_banner":
			# Bold crimson Soviet parade banner with gold border & star emblem
			_fill_noise(img, rng, Color(0.68, 0.10, 0.10), 0.03)
			_fill_rect(img, 0, 2, size, 4, Color(0.90, 0.74, 0.22))
			_fill_rect(img, 0, size - 6, size, 4, Color(0.90, 0.74, 0.22))
			# Stylized gold Soviet star/emblem in center
			_fill_rect(img, 29, 18, 6, 26, Color(0.92, 0.76, 0.24))
			_fill_rect(img, 19, 26, 26, 6, Color(0.92, 0.76, 0.24))
			_fill_rect(img, 24, 22, 16, 16, Color(0.92, 0.76, 0.24))

		"soviet_gold":
			_fill_noise(img, rng, Color(0.84, 0.68, 0.24), 0.05)

		"clock_face":
			# Spasskaya Tower dark-and-gold clock face
			_fill_noise(img, rng, Color(0.08, 0.08, 0.10), 0.02)
			for y in range(size):
				for x in range(size):
					var dx := float(x - 32)
					var dy := float(y - 32)
					var r := sqrt(dx * dx + dy * dy)
					if r >= 24.0 and r <= 29.0:
						img.set_pixel(x, y, Color(0.88, 0.72, 0.22))
					elif r >= 20.0 and r < 24.0 and (absf(dx) < 2.0 or absf(dy) < 2.0):
						img.set_pixel(x, y, Color(0.92, 0.78, 0.26))
			_fill_rect(img, 30, 14, 4, 20, Color(0.94, 0.80, 0.28))
			_fill_rect(img, 30, 30, 16, 4, Color(0.94, 0.80, 0.28))

		"tarp_olive":
			_fill_noise(img, rng, Color(0.28, 0.32, 0.22), 0.06)
			for y in range(0, size, 8):
				for x in range(size):
					img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.08))

		"sandbag":
			_fill_noise(img, rng, Color(0.58, 0.52, 0.39), 0.06)
			for y in range(size):
				if y % 12 == 0:
					for x in range(size):
						img.set_pixel(x, y, Color(0.34, 0.30, 0.22))
				else:
					var off := 0 if (y / 12) % 2 == 0 else 10
					for x in range(size):
						if (x + off) % 20 == 0:
							img.set_pixel(x, y, Color(0.36, 0.32, 0.24))

		# ---- LIMINAL SOVIET POOLROOMS (BASSEYN) TEXTURES ----
		"pool_tile_white":
			# Crisp liminal glossy white ceramic tiles with pale blue-grey grout & damp bottom stain
			_fill_noise(img, rng, Color(0.86, 0.90, 0.90), 0.03)
			for y in range(size):
				for x in range(size):
					if x % 16 == 0 or y % 16 == 0:
						img.set_pixel(x, y, Color(0.54, 0.63, 0.66))
					elif x % 16 == 1 or y % 16 == 1:
						img.set_pixel(x, y, Color(0.94, 0.97, 0.97))
			for y in range(54, size):
				var damp := float(y - 54) / 10.0
				for x in range(size):
					img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color(0.36, 0.56, 0.58), 0.35 * damp))

		"pool_tile_teal":
			# Classic Soviet municipal swimming pool (Basseyn) turquoise-seafoam glazed ceramic tiles
			_fill_noise(img, rng, Color(0.36, 0.68, 0.66), 0.04)
			for y in range(size):
				for x in range(size):
					if x % 16 == 0 or y % 16 == 0:
						img.set_pixel(x, y, Color(0.20, 0.42, 0.44))
					elif ((x / 16) + (y / 16)) % 3 == 0:
						img.set_pixel(x, y, img.get_pixel(x, y).lightened(0.08))

		"pool_tile_mosaic":
			# Fine square Soviet pool basin mosaic tiles (cyan, pale aqua, off-white)
			for y in range(size):
				for x in range(size):
					if x % 8 == 0 or y % 8 == 0:
						img.set_pixel(x, y, Color(0.38, 0.56, 0.60))
					else:
						var cell_h := ((x / 8) * 17 + (y / 8) * 31) % 5
						var c := Color(0.56, 0.82, 0.84) if cell_h < 2 else (Color(0.76, 0.89, 0.90) if cell_h < 4 else Color(0.34, 0.68, 0.74))
						var n := rng.randf_range(-0.025, 0.025)
						img.set_pixel(x, y, Color(clampf(c.r + n, 0, 1), clampf(c.g + n, 0, 1), clampf(c.b + n, 0, 1)))

		"pool_water":
			# Shimmering translucent chlorinated pool water caustics
			_fill_noise(img, rng, Color(0.42, 0.82, 0.86), 0.05)
			for y in range(size):
				for x in range(size):
					var wave := sin(float(x) * 0.35 + sin(float(y) * 0.25) * 1.8) + cos(float(y) * 0.35)
					if wave > 1.15:
						img.set_pixel(x, y, Color(0.76, 0.96, 0.98))

		"pool_deck_wet":
			# Damp non-slip Soviet pool deck tiles with faint turquoise water sheen
			_fill_noise(img, rng, Color(0.72, 0.77, 0.78), 0.04)
			for y in range(size):
				for x in range(size):
					if x % 16 == 0 or y % 16 == 0:
						img.set_pixel(x, y, Color(0.46, 0.53, 0.55))
					elif (x % 4 == 0 and y % 4 == 0):
						img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.06))

		"pool_ceiling":
			# Coffered Soviet concrete bathhouse ceiling panels
			_fill_noise(img, rng, Color(0.76, 0.82, 0.82), 0.04)
			for i in range(size):
				img.set_pixel(i, 0, Color(0.46, 0.54, 0.56))
				img.set_pixel(i, 32, Color(0.46, 0.54, 0.56))
				img.set_pixel(0, i, Color(0.46, 0.54, 0.56))
				img.set_pixel(32, i, Color(0.46, 0.54, 0.56))

		"soviet_pool_sign":
			# Soviet municipal pool enamel notice (white/blue/red stripes + bold bars)
			_fill_noise(img, rng, Color(0.86, 0.88, 0.86), 0.02)
			_fill_rect(img, 0, 0, size, 12, Color(0.74, 0.16, 0.14))
			_fill_rect(img, 0, size - 10, size, 10, Color(0.16, 0.42, 0.62))
			_fill_rect(img, 10, 22, 44, 6, Color(0.14, 0.24, 0.36))
			_fill_rect(img, 16, 36, 32, 6, Color(0.74, 0.16, 0.14))

		# ---- SOVIET UNDERGROUND METRO STATION TEXTURES ----
		"metro_marble_red":
			# Rich Stalinist burgundy-crimson Moscow Metro marble cladding
			_fill_noise(img, rng, Color(0.44, 0.13, 0.14), 0.04)
			for i in range(size):
				img.set_pixel(i, 0, Color(0.24, 0.07, 0.08))
				img.set_pixel(i, 32, Color(0.26, 0.08, 0.09))
				img.set_pixel(0, i, Color(0.24, 0.07, 0.08))
			for v in range(18):
				var vx := rng.randi_range(0, size - 1)
				var vy := rng.randi_range(0, size - 1)
				for s in range(14):
					var px := (vx + s) % size
					var py := (vy + (s / 2)) % size
					img.set_pixel(px, py, Color(0.64, 0.46, 0.44))

		"metro_marble_cream":
			# Grand cream-beige Moscow Metro marble arches & vaults
			_fill_noise(img, rng, Color(0.80, 0.77, 0.70), 0.03)
			for i in range(size):
				img.set_pixel(i, 0, Color(0.56, 0.53, 0.47))
				img.set_pixel(i, 32, Color(0.58, 0.55, 0.49))
				img.set_pixel(0, i, Color(0.56, 0.53, 0.47))
			for v in range(16):
				var vx := rng.randi_range(0, size - 1)
				var vy := rng.randi_range(0, size - 1)
				for s in range(16):
					var px := (vx + s) % size
					var py := (vy + (s / 3)) % size
					img.set_pixel(px, py, Color(0.66, 0.62, 0.55))

		"metro_granite_floor":
			# Polished speckled Soviet metro station granite floor slabs
			_fill_noise(img, rng, Color(0.42, 0.41, 0.42), 0.05)
			for y in range(size):
				for x in range(size):
					if x % 32 == 0 or y % 32 == 0:
						img.set_pixel(x, y, Color(0.22, 0.21, 0.22))
					elif ((x / 32) + (y / 32)) % 2 == 0:
						img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color(0.48, 0.24, 0.22), 0.22))
			for i in range(120):
				img.set_pixel(rng.randi_range(0, size - 1), rng.randi_range(0, size - 1), Color(0.62, 0.60, 0.58))

		"metro_platform_edge":
			# Yellow/white tactile safety strip along Soviet metro platform rim
			_fill_noise(img, rng, Color(0.32, 0.32, 0.34), 0.04)
			_fill_rect(img, 0, 18, size, 16, Color(0.88, 0.74, 0.20))
			_fill_rect(img, 0, 38, size, 6, Color(0.86, 0.86, 0.82))

		"metro_tunnel_wall":
			# Ribbed dark cast-iron Soviet subway tunnel tubing segments
			_fill_noise(img, rng, Color(0.20, 0.21, 0.23), 0.04)
			for x in range(0, size, 16):
				_fill_rect(img, x, 0, 3, size, Color(0.11, 0.12, 0.13))
				_fill_rect(img, x + 3, 0, 2, size, Color(0.30, 0.31, 0.33))
			for y in range(0, size, 16):
				_fill_rect(img, 0, y, size, 2, Color(0.12, 0.13, 0.14))

		"metro_ballast":
			# Dark gravel trackbed with timber rail ties
			_fill_noise(img, rng, Color(0.16, 0.15, 0.15), 0.06)
			for y in range(0, size, 16):
				_fill_rect(img, 6, y, size - 12, 5, Color(0.26, 0.19, 0.14))
			_fill_rect(img, 12, 0, 3, size, Color(0.46, 0.47, 0.49))
			_fill_rect(img, size - 15, 0, 3, size, Color(0.46, 0.47, 0.49))

		"metro_train_blue":
			# Iconic Soviet Moscow Metro 81-717 / Ezh3 turquoise-blue car body with white stripe!
			_fill_noise(img, rng, Color(0.14, 0.40, 0.58), 0.03)
			_fill_rect(img, 0, 0, size, 22, Color(0.26, 0.56, 0.66))
			_fill_rect(img, 0, 26, size, 7, Color(0.88, 0.89, 0.86))
			_fill_rect(img, 0, 33, size, 2, Color(0.10, 0.24, 0.38))

		"metro_train_interior":
			# Vintage Soviet metro car interior: pale mint/cream wall + dark brown faux-leather seat dado
			_fill_noise(img, rng, Color(0.76, 0.80, 0.72), 0.03)
			_fill_rect(img, 0, 40, size, 24, Color(0.38, 0.22, 0.14))
			_fill_rect(img, 0, 38, size, 3, Color(0.56, 0.58, 0.56))

		"metro_sign_m":
			# Illuminated Soviet Metro red-and-white station sign
			_fill_noise(img, rng, Color(0.90, 0.88, 0.82), 0.02)
			_fill_rect(img, 0, 0, size, 8, Color(0.76, 0.14, 0.14))
			_fill_rect(img, 0, size - 8, size, 8, Color(0.76, 0.14, 0.14))
			# Bold red "M" emblem
			_fill_rect(img, 12, 16, 7, 32, Color(0.78, 0.12, 0.12))
			_fill_rect(img, 45, 16, 7, 32, Color(0.78, 0.12, 0.12))
			_fill_rect(img, 19, 20, 8, 12, Color(0.78, 0.12, 0.12))
			_fill_rect(img, 37, 20, 8, 12, Color(0.78, 0.12, 0.12))
			_fill_rect(img, 27, 26, 10, 12, Color(0.78, 0.12, 0.12))

		"escalator_steps":
			# Grooved metallic Soviet escalator treads
			_fill_noise(img, rng, Color(0.36, 0.38, 0.40), 0.04)
			for y in range(0, size, 8):
				_fill_rect(img, 0, y, size, 2, Color(0.16, 0.17, 0.18))
				_fill_rect(img, 0, y + 2, size, 1, Color(0.56, 0.58, 0.60))
			for x in range(0, size, 4):
				for y in range(size):
					if y % 8 > 2:
						img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.16))

		# ---- LIMINAL AMERICAN BIG OFFICE TEXTURES ----
		"office_carpet_grey":
			# Corporate commercial flecked blue-grey modular carpet squares
			_fill_noise(img, rng, Color(0.34, 0.37, 0.41), 0.05)
			for y in range(size):
				for x in range(size):
					if x % 32 == 0 or y % 32 == 0:
						img.set_pixel(x, y, Color(0.24, 0.26, 0.30))
					elif ((x / 32) + (y / 32)) % 2 == 0 and (x % 4 == 0):
						img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.05))
					elif rng.randf() < 0.06:
						img.set_pixel(x, y, Color(0.46, 0.49, 0.53))

		"office_carpet_beige":
			# Liminal worn corporate oatmeal-beige carpet tiles
			_fill_noise(img, rng, Color(0.48, 0.46, 0.39), 0.05)
			for y in range(size):
				for x in range(size):
					if x % 32 == 0 or y % 32 == 0:
						img.set_pixel(x, y, Color(0.36, 0.34, 0.29))
					elif ((x / 32) + (y / 32)) % 2 == 0 and (y % 4 == 0):
						img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.05))

		"office_carpet_teal":
			# 90s American corporate slate-teal carpet tiles (Sales Wing)
			_fill_noise(img, rng, Color(0.26, 0.36, 0.39), 0.05)
			for y in range(size):
				for x in range(size):
					if x % 32 == 0 or y % 32 == 0:
						img.set_pixel(x, y, Color(0.18, 0.26, 0.29))
					elif rng.randf() < 0.05:
						img.set_pixel(x, y, Color(0.36, 0.46, 0.49))

		"office_drywall":
			# Sterile off-white/putty American office drywall with dark rubber cove baseboard
			_fill_noise(img, rng, Color(0.76, 0.76, 0.72), 0.025)
			for y in range(56, size):
				for x in range(size):
					img.set_pixel(x, y, Color(0.22, 0.23, 0.24))
			for x in range(size):
				img.set_pixel(x, 55, Color(0.45, 0.45, 0.43))

		"office_cubicle":
			# Woven grey-taupe acoustic fabric cubicle partition with aluminum trim
			_fill_noise(img, rng, Color(0.56, 0.57, 0.56), 0.05)
			for y in range(0, size, 2):
				for x in range(0, size, 2):
					if ((x + y) / 2) % 2 == 0:
						img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.08))
			_fill_rect(img, 0, 0, size, 3, Color(0.38, 0.40, 0.42))
			_fill_rect(img, 0, size - 4, size, 4, Color(0.26, 0.27, 0.28))
			_fill_rect(img, 0, 0, 2, size, Color(0.40, 0.42, 0.44))
			_fill_rect(img, size - 2, 0, 2, size, Color(0.40, 0.42, 0.44))

		"office_ceiling":
			# Classic American 2x4 suspended acoustic drop-ceiling tile grid
			_fill_noise(img, rng, Color(0.78, 0.79, 0.76), 0.03)
			for i in range(160):
				img.set_pixel(rng.randi_range(0, size - 1), rng.randi_range(0, size - 1), Color(0.58, 0.59, 0.57))
			for x in range(size):
				img.set_pixel(x, 0, Color(0.48, 0.50, 0.50))
				img.set_pixel(x, 32, Color(0.48, 0.50, 0.50))
			for y in range(size):
				img.set_pixel(0, y, Color(0.48, 0.50, 0.50))
				img.set_pixel(16, y, Color(0.52, 0.54, 0.54))
				img.set_pixel(32, y, Color(0.48, 0.50, 0.50))
				img.set_pixel(48, y, Color(0.52, 0.54, 0.54))

		"office_light_off":
			_fill_noise(img, rng, Color(0.40, 0.42, 0.44), 0.02)
			_fill_rect(img, 0, 0, size, 3, Color(0.24, 0.25, 0.26))
			_fill_rect(img, 0, size - 3, size, 3, Color(0.24, 0.25, 0.26))

		"office_wood_mahogany":
			# Dark polished American corporate mahogany wood veneer
			_fill_noise(img, rng, Color(0.32, 0.16, 0.10), 0.035)
			for y in range(0, size, 4):
				for x in range(size):
					img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.12))

		"office_glass":
			_fill_noise(img, rng, Color(0.56, 0.72, 0.76), 0.02)
			_fill_rect(img, 0, 28, size, 4, Color(0.76, 0.84, 0.86))

		"office_blinds":
			# Night-time skyscraper office window with horizontal beige venetian blinds
			_fill_noise(img, rng, Color(0.06, 0.08, 0.12), 0.02)
			for y in range(0, size, 5):
				_fill_rect(img, 2, y, size - 4, 3, Color(0.58, 0.57, 0.52))
			_fill_rect(img, 0, 0, 3, size, Color(0.34, 0.35, 0.36))
			_fill_rect(img, size - 3, 0, 3, size, Color(0.34, 0.35, 0.36))

		"office_elevator":
			# Brushed stainless steel corporate elevator doors with vertical center seam
			_fill_noise(img, rng, Color(0.58, 0.60, 0.62), 0.03)
			for y in range(0, size, 2):
				for x in range(size):
					img.set_pixel(x, y, img.get_pixel(x, y).lightened(0.03))
			_fill_rect(img, 31, 0, 2, size, Color(0.16, 0.17, 0.18))
			_fill_rect(img, 0, 0, 3, size, Color(0.32, 0.34, 0.36))
			_fill_rect(img, size - 3, 0, 3, size, Color(0.32, 0.34, 0.36))

		"office_server_rack":
			# Black corporate server cabinet with vented rack slots & blinking green/amber/red LEDs
			_fill_noise(img, rng, Color(0.10, 0.11, 0.13), 0.02)
			for row in range(8):
				var ry := 4 + row * 7
				_fill_rect(img, 6, ry, size - 12, 4, Color(0.16, 0.18, 0.20))
				_fill_rect(img, 9, ry + 1, 2, 2, Color(0.16, 0.92, 0.34))
				if row % 2 == 0:
					_fill_rect(img, 14, ry + 1, 2, 2, Color(0.95, 0.72, 0.18))
				if row % 3 == 1:
					_fill_rect(img, 19, ry + 1, 2, 2, Color(0.95, 0.24, 0.20))

		"office_server_floor":
			# Dark anti-static raised data-center access floor tiles
			_fill_noise(img, rng, Color(0.20, 0.22, 0.25), 0.03)
			for i in range(size):
				img.set_pixel(i, 0, Color(0.10, 0.11, 0.13))
				img.set_pixel(i, 32, Color(0.10, 0.11, 0.13))
				img.set_pixel(0, i, Color(0.10, 0.11, 0.13))
				img.set_pixel(32, i, Color(0.10, 0.11, 0.13))

		"office_vending":
			# Glowing retro 90s breakroom snack/soda vending machine front
			_fill_noise(img, rng, Color(0.18, 0.22, 0.28), 0.02)
			_fill_rect(img, 6, 6, 36, 36, Color(0.76, 0.84, 0.88))
			for row in range(4):
				var sy := 10 + row * 8
				_fill_rect(img, 9, sy, 8, 5, Color(0.84, 0.22, 0.20) if row % 2 == 0 else Color(0.22, 0.56, 0.86))
				_fill_rect(img, 20, sy, 8, 5, Color(0.88, 0.72, 0.20))
				_fill_rect(img, 31, sy, 8, 5, Color(0.24, 0.72, 0.38))
			_fill_rect(img, 46, 12, 12, 22, Color(0.10, 0.11, 0.13))
			_fill_rect(img, 10, 48, 44, 10, Color(0.08, 0.09, 0.10))

		"office_exit_sign":
			_fill_noise(img, rng, Color(0.14, 0.14, 0.14), 0.01)
			_fill_rect(img, 4, 14, size - 8, 36, Color(0.88, 0.14, 0.12))
			_fill_rect(img, 10, 24, 44, 16, Color(1.0, 0.92, 0.86))

		"office_logo_wall":
			# Cold corporate atrium monolith slate wall with stylized blue-silver horizon emblem
			_fill_noise(img, rng, Color(0.16, 0.20, 0.26), 0.03)
			_fill_rect(img, 8, 22, size - 16, 6, Color(0.46, 0.72, 0.88))
			_fill_rect(img, 14, 34, size - 28, 4, Color(0.82, 0.86, 0.88))
			_fill_rect(img, 24, 12, 16, 6, Color(0.46, 0.72, 0.88))

		"face_gopnik_0":
			_make_ps2_face(img, rng, Color(0.84, 0.68, 0.56), Color(0.14, 0.11, 0.09), false, true)

		"face_gopnik_1":
			_make_ps2_face(img, rng, Color(0.82, 0.65, 0.53), Color(0.24, 0.17, 0.11), true, false)

		"face_gopnik_2":
			_make_ps2_face(img, rng, Color(0.86, 0.70, 0.58), Color(0.11, 0.10, 0.11), false, false)

		"face_cop_0":
			_make_ps2_face(img, rng, Color(0.83, 0.67, 0.55), Color(0.16, 0.13, 0.10), false, true)

		"face_cop_1":
			_make_ps2_face(img, rng, Color(0.80, 0.63, 0.52), Color(0.26, 0.19, 0.13), false, false)

		_:
			_fill_noise(img, rng, Color(0.5, 0.5, 0.5), 0.05)

	return ImageTexture.create_from_image(img)


func _make_tracksuit(img: Image, rng: RandomNumberGenerator, base: Color, stripe: Color) -> void:
	_fill_noise(img, rng, base, 0.03)
	_fill_rect(img, 24, 0, 3, img.get_height(), stripe)
	_fill_rect(img, 30, 0, 3, img.get_height(), stripe)
	_fill_rect(img, 36, 0, 3, img.get_height(), stripe)


@warning_ignore("integer_division")
func _make_ps2_face(img: Image, rng: RandomNumberGenerator, skin: Color, hair: Color, with_shades: bool, with_stubble: bool) -> void:
	# Cylindrical head UV layout (64x64):
	# u = 0.5 (x = 32) is front center of face (-Z); u = 0.0 / 1.0 (x = 0 / 63) is back of head (+Z).
	# v = 0.0 (y = 0) is bottom of chin; v = 1.0 (y = 63) is crown of skull (flipped for Godot Image Y-down: y=0 top, y=63 bottom).
	var w := img.get_width()
	var h := img.get_height()
	_fill_noise(img, rng, skin, 0.025)

	var skin_shadow := skin.darkened(0.16)
	var skin_deep := skin.darkened(0.28)
	var skin_hi := skin.lightened(0.08)
	var stubble_col := skin.lerp(hair, 0.28)

	# 1. Hair / Slavic short buzzcut across crown, back of head, and sideburns
	_fill_rect(img, 0, 0, w, 16, hair)
	# Back of head hair (x < 17 and x > 47, down to nape y = 44)
	_fill_rect(img, 0, 14, 17, 30, hair)
	_fill_rect(img, 47, 14, 17, 30, hair)
	# Tapered temples & sideburns framing the face
	_fill_rect(img, 16, 14, 4, 18, hair)
	_fill_rect(img, 44, 14, 4, 18, hair)
	_fill_rect(img, 19, 14, 3, 6, hair)
	_fill_rect(img, 42, 14, 3, 6, hair)
	# Subtle fade / noise on hair
	for y in range(0, 44):
		for x in range(w):
			var c := img.get_pixel(x, y)
			if c.is_equal_approx(hair):
				var n := rng.randf_range(-0.03, 0.03)
				img.set_pixel(x, y, Color(clampf(c.r + n, 0, 1), clampf(c.g + n, 0, 1), clampf(c.b + n, 0, 1)))

	# 2. Cheekbone shading & jaw contour (gives classic PS2 painted lighting depth!)
	_fill_rect(img, 20, 34, 4, 12, skin_shadow)
	_fill_rect(img, 40, 34, 4, 12, skin_shadow)
	_fill_rect(img, 24, 52, 16, 8, skin_shadow) # Under-jaw / chin shadow

	# 3. Optional light Slavic stubble across jaw & upper lip
	if with_stubble:
		for y in range(42, 56):
			for x in range(21, 43):
				if rng.randf() < 0.65:
					img.set_pixel(x, y, img.get_pixel(x, y).lerp(stubble_col, 0.55))

	# 4. Brow ridge shadow + stern eyebrows (y = 24..26)
	_fill_rect(img, 23, 25, 8, 2, skin_shadow)
	_fill_rect(img, 33, 25, 8, 2, skin_shadow)
	_fill_rect(img, 23, 24, 7, 2, hair.darkened(0.1))
	_fill_rect(img, 34, 24, 7, 2, hair.darkened(0.1))

	# 5. Eyes or retro PS2 dark shades (y = 28..32)
	if with_shades:
		var frame := Color(0.06, 0.06, 0.07)
		var lens := Color(0.11, 0.13, 0.16)
		var glint := Color(0.45, 0.50, 0.56)
		_fill_rect(img, 20, 27, 24, 2, frame)
		_fill_rect(img, 22, 27, 9, 6, frame)
		_fill_rect(img, 33, 27, 9, 6, frame)
		_fill_rect(img, 23, 28, 7, 4, lens)
		_fill_rect(img, 34, 28, 7, 4, lens)
		img.set_pixel(24, 29, glint)
		img.set_pixel(25, 29, glint)
		img.set_pixel(35, 29, glint)
		img.set_pixel(36, 29, glint)
	else:
		# Soft shadowed eye sockets
		_fill_rect(img, 23, 27, 7, 5, skin_shadow)
		_fill_rect(img, 34, 27, 7, 5, skin_shadow)
		# Eye whites (sclera)
		var sclera := Color(0.88, 0.86, 0.83)
		var iris := Color(0.16, 0.22, 0.28)
		var pupil := Color(0.06, 0.06, 0.07)
		_fill_rect(img, 24, 29, 5, 2, sclera)
		_fill_rect(img, 35, 29, 5, 2, sclera)
		# Upper eyelid lash line
		_fill_rect(img, 24, 28, 5, 1, skin_deep)
		_fill_rect(img, 35, 28, 5, 1, skin_deep)
		# Irises & pupils
		_fill_rect(img, 26, 29, 2, 2, iris)
		_fill_rect(img, 36, 29, 2, 2, iris)
		img.set_pixel(26, 29, pupil)
		img.set_pixel(37, 29, pupil)

	# 6. Nose highlight & underside nostril shadow (x = 30..33, y = 29..39)
	_fill_rect(img, 31, 29, 2, 8, skin_hi)
	_fill_rect(img, 30, 37, 4, 2, skin_shadow)
	img.set_pixel(30, 38, skin_deep)
	img.set_pixel(33, 38, skin_deep)

	# 7. Stern mouth & lower lip shadow (x = 28..35, y = 43..46)
	var lip_col := Color(0.56, 0.36, 0.31)
	_fill_rect(img, 28, 44, 8, 1, lip_col.darkened(0.22))
	_fill_rect(img, 29, 45, 6, 1, lip_col)
	_fill_rect(img, 30, 47, 4, 1, skin_shadow)


func _fill_noise(img: Image, rng: RandomNumberGenerator, base: Color, variance: float) -> void:
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var n := rng.randf_range(-variance, variance)
			img.set_pixel(x, y, Color(
				clampf(base.r + n, 0.0, 1.0),
				clampf(base.g + n, 0.0, 1.0),
				clampf(base.b + n, 0.0, 1.0),
				1.0
			))


func _fill_rect(img: Image, rx: int, ry: int, rw: int, rh: int, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in range(maxi(0, ry), mini(h, ry + rh)):
		for x in range(maxi(0, rx), mini(w, rx + rw)):
			img.set_pixel(x, y, col)
