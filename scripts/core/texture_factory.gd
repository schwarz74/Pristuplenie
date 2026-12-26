extends Node
## Autoload singleton ("TextureFactory").
## Generates crisp low-resolution PS2-era procedural textures and caches
## StandardMaterial3D instances so the project runs with authentic retro Soviet
## visuals out-of-the-box without external image dependencies.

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
		"metal_rust", "car_blue", "car_red", "gun_metal":
			mat.roughness = 0.55
			mat.metallic = 0.35
		"window_lit":
			mat.emission_enabled = true
			mat.emission = Color(0.95, 0.78, 0.42)
			mat.emission_energy_multiplier = 0.85
		"glass_dark":
			mat.roughness = 0.25
			mat.metallic = 0.2
		"fluorescent":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(0.92, 0.98, 0.90)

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
			# Subtle cracks
			for i in range(size):
				if i % 19 == 0:
					img.set_pixel(i, (i * 3) % size, Color(0.14, 0.14, 0.15))

		"concrete_panel":
			# Soviet Khrushchevka/Brezhnevka exterior concrete slabs
			_fill_noise(img, rng, Color(0.54, 0.53, 0.49), 0.06)
			for x in range(size):
				img.set_pixel(x, 0, Color(0.30, 0.29, 0.27))
				img.set_pixel(x, 32, Color(0.34, 0.33, 0.31))
			for y in range(size):
				img.set_pixel(0, y, Color(0.30, 0.29, 0.27))
				img.set_pixel(32, y, Color(0.35, 0.34, 0.32))
			# Weather grime streaks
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
			# Apartment building upper facade with recessed windows
			_fill_noise(img, rng, Color(0.52, 0.51, 0.47), 0.05)
			for row in range(2):
				for col in range(2):
					var wx := col * 32 + 7
					var wy := row * 32 + 7
					var lit := rng.randf() < 0.28
					var win_col := Color(0.76, 0.64, 0.36) if lit else Color(0.12, 0.16, 0.20)
					_fill_rect(img, wx, wy, 18, 18, Color(0.32, 0.31, 0.29))
					_fill_rect(img, wx + 2, wy + 2, 14, 14, win_col)
					# Window mullions
					_fill_rect(img, wx + 8, wy + 2, 2, 14, Color(0.62, 0.60, 0.56))
					_fill_rect(img, wx + 2, wy + 7, 14, 2, Color(0.62, 0.60, 0.56))

		"dirt_grass":
			_fill_noise(img, rng, Color(0.28, 0.33, 0.20), 0.08)
			for i in range(90):
				var px := rng.randi_range(0, size - 2)
				var py := rng.randi_range(0, size - 2)
				img.set_pixel(px, py, Color(0.36, 0.31, 0.22))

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
			# Iconic Soviet stair/corridor two-tone: olive-green bottom, cream-grey top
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
			# Vintage faded yellow-brown Soviet wallpaper
			_fill_noise(img, rng, Color(0.66, 0.60, 0.46), 0.04)
			for y in range(4, size, 16):
				for x in range(4, size, 16):
					_fill_rect(img, x, y, 4, 4, Color(0.56, 0.46, 0.34))
					img.set_pixel(x + 1, y + 1, Color(0.72, 0.56, 0.38))

		"wallpaper_blue":
			# Faded pale blue-grey bedroom wallpaper with stripes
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
			# Classic Soviet herringbone-ish wooden parquet floor
			for y in range(size):
				for x in range(size):
					var plank := ((x / 16) + (y / 8)) % 3
					var base := Color(0.47, 0.32, 0.19) if plank == 0 else (Color(0.42, 0.28, 0.16) if plank == 1 else Color(0.51, 0.35, 0.21))
					var n := rng.randf_range(-0.03, 0.03)
					if x % 16 == 0 or y % 8 == 0:
						base = base.darkened(0.32)
					img.set_pixel(x, y, Color(clampf(base.r + n, 0, 1), clampf(base.g + n, 0, 1), clampf(base.b + n, 0, 1)))

		"linoleum":
			# Checkered Soviet kitchen/hall linoleum
			for y in range(size):
				for x in range(size):
					var odd := ((x / 16) + (y / 16)) % 2 == 0
					var base := Color(0.56, 0.53, 0.46) if odd else Color(0.37, 0.36, 0.32)
					var n := rng.randf_range(-0.03, 0.03)
					img.set_pixel(x, y, Color(clampf(base.r + n, 0, 1), clampf(base.g + n, 0, 1), clampf(base.b + n, 0, 1)))

		"ceiling_plaster":
			_fill_noise(img, rng, Color(0.72, 0.71, 0.67), 0.04)

		"soviet_rug":
			# Ornate crimson & gold wall rug (kover)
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
			# Red piping stripe on Russian Militsiya/Politsiya uniform
			_fill_rect(img, 30, 0, 4, size, Color(0.78, 0.16, 0.18))

		_:
			_fill_noise(img, rng, Color(0.5, 0.5, 0.5), 0.05)

	return ImageTexture.create_from_image(img)


func _make_tracksuit(img: Image, rng: RandomNumberGenerator, base: Color, stripe: Color) -> void:
	_fill_noise(img, rng, base, 0.03)
	# Classic iconic 3 vertical tracksuit stripes
	_fill_rect(img, 24, 0, 3, img.get_height(), stripe)
	_fill_rect(img, 30, 0, 3, img.get_height(), stripe)
	_fill_rect(img, 36, 0, 3, img.get_height(), stripe)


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
