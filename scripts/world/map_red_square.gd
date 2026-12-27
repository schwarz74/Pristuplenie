class_name MapRedSquare
extends MapBase
## Map 6: "Krasnaya Ploshchad" (Moscow Red Square — Soviet Parade Lockdown, HUGE 108m x 68m)
## Massive Soviet-era Moscow Red Square (x: -54..+54, z: -34..+34) — larger than Airport!
## Landmarks:
##   - North (z = -34): Crenellated Kremlin Wall, Spasskaya Clock Tower & Nikolskaya Tower with
##     glowing ruby Soviet stars, plus walkable Lenin's Mausoleum & elevated granite Tribune terraces.
##   - South (z = +34): Grand GUM Department Store facade with Soviet crimson banners & sheltered
##     walk-through colonnade arcade.
##   - East (x = +54): Iconic multi-domed St. Basil's Cathedral skyline & playable Lobnoye Mesto dais.
##   - West (x = -54): Twin-towered State Historical Museum & guarded iron Resurrection Gate.
## Tactical Cover:
##   - Soviet military parade convoy (BTR armored carriers, ZIL-131 cargo trucks, militsiya vans & cars),
##     walk-through parade pavilions, Soviet propaganda monoliths, sandbag bunkers, jersey barriers & crates
##     keep every lane rich with cover and break long open sightlines.


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.11, 0.14, 0.22)
	sky_mat.sky_horizon_color = Color(0.40, 0.31, 0.30)
	sky_mat.ground_bottom_color = Color(0.10, 0.10, 0.11)
	sky_mat.ground_horizon_color = Color(0.24, 0.22, 0.23)
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.44, 0.46)
	env.ambient_light_energy = 0.78
	env.fog_enabled = true
	env.fog_light_color = Color(0.30, 0.28, 0.30)
	env.fog_density = 0.0068

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28.0, 38.0, 0.0)
	sun.light_color = Color(0.96, 0.82, 0.68)
	sun.light_energy = 0.92
	sun.shadow_enabled = true
	add_child(sun)


func _build_map_geometry() -> void:
	# 1. Cobblestone Square Ground (108m x 68m playable footprint)
	add_box(Vector3(0.0, -0.25, 0.0), Vector3(116.0, 0.5, 76.0), "cobblestone_red", Vector3(0.22, 0.22, 0.22), true)
	# Painted white Soviet Victory Parade lane lines running East-West across the cobbles
	var line_mat := TextureFactory.make_solid_material(Color(0.84, 0.82, 0.76), 0.9, 0.0)
	for lz: float in [-8.0, 0.0, 8.0]:
		add_box_mat(Vector3(0.0, 0.015, lz), Vector3(92.0, 0.02, 0.28), line_mat, false)
	# Granite sidewalk aprons along Kremlin (North) and GUM (South)
	add_box(Vector3(0.0, 0.05, -29.5), Vector3(108.0, 0.10, 9.5), "granite_black", Vector3(0.25, 0.25, 0.25), false)
	add_box(Vector3(0.0, 0.06, 29.8), Vector3(108.0, 0.12, 8.6), "airport_floor", Vector3(0.24, 0.24, 0.24), false)

	# 2. NORTH PERIMETER (z = -34): Kremlin Fortress Wall, Towers & Lenin's Mausoleum + Tribunes!
	_build_kremlin_wall_and_towers()
	_build_lenin_mausoleum_and_tribunes()

	# 3. SOUTH PERIMETER (z = +34): GUM Department Store + Sheltered Walk-Through Arcade!
	_build_gum_department_store()

	# 4. EAST PERIMETER (x = +54): St. Basil's Cathedral Skyline & Lobnoye Mesto Platform!
	_build_st_basils_cathedral()
	_build_lobnoye_mesto(Vector3(38.0, 0.0, 11.0))

	# 5. WEST PERIMETER (x = -54): State Historical Museum & Guarded Checkpoint Gate!
	_build_historical_museum()

	# 6. CENTRAL PARADE HUB & MONOLITHS (breaks cross-map sniper lines cleanly!)
	_build_central_parade_monolith(Vector3(0.0, 0.0, 0.0))
	_build_propaganda_arch(Vector3(-25.0, 0.0, 0.0), 90.0)
	_build_propaganda_arch(Vector3(25.0, 0.0, 0.0), 90.0)

	# 7. SOVIET MILITARY PARADE CONVOY (Heavy full-body & crouch cover across every lane)
	# Two low-poly Soviet BTR-80 style armored carriers
	_build_soviet_btr(Vector3(-14.5, 0.0, -7.5), 18.0)
	_build_soviet_btr(Vector3(15.0, 0.0, 7.5), -162.0)

	# Three Soviet ZIL-131 / Ural covered military parade trucks
	add_soviet_truck(Vector3(-34.0, 0.0, 7.5), 82.0, "military_green")
	add_soviet_truck(Vector3(12.0, 0.0, -10.0), -98.0, "military_green")
	add_soviet_truck(Vector3(35.0, 0.0, -4.5), -76.0, "military_green")

	# Militsiya / Militia UAZ Vans & Soviet Volga/Lada Cars
	add_soviet_van(Vector3(-12.0, 0.0, 13.5), 76.0, "van_white")
	add_soviet_van(Vector3(-37.0, 0.0, -8.5), 12.0, "military_green")
	add_soviet_car(Vector3(-42.5, 0.0, 15.0), 32.0, "car_blue")
	add_soviet_car(Vector3(41.5, 0.0, -16.5), -145.0, "car_blue")
	add_soviet_car(Vector3(2.5, 0.0, 16.5), 94.0, "car_red")

	# 8. FOUR WALK-THROUGH PAVILIONS / CHECKPOINT STRUCTURES (CQB pockets, zero dead ends!)
	_build_parade_pavilion(Vector3(-32.0, 0.0, -18.5), "kremlin_brick")
	_build_parade_pavilion(Vector3(30.0, 0.0, -18.5), "kremlin_brick")
	_build_parade_pavilion(Vector3(-24.0, 0.0, 19.5), "gum_facade")
	_build_parade_pavilion(Vector3(22.0, 0.0, 19.5), "gum_facade")

	# 9. LAYERED TACTICAL BARRICADES: Sandbag Emplacements, Concrete Jersey Blocks & Supply Crates
	var sandbags: Array[Array] = [
		[Vector3(-44.0, 0.0, -3.5), 90.0, 4.4],
		[Vector3(-44.0, 0.0, 5.5), 78.0, 4.0],
		[Vector3(44.5, 0.0, 2.5), 90.0, 4.4],
		[Vector3(44.5, 0.0, -10.5), 102.0, 4.0],
		[Vector3(-19.5, 0.0, -17.0), 15.0, 4.0],
		[Vector3(19.5, 0.0, -17.0), -15.0, 4.0],
		[Vector3(-7.0, 0.0, -14.5), 0.0, 4.2],
		[Vector3(7.0, 0.0, -14.5), 0.0, 4.2],
		[Vector3(-8.5, 0.0, 7.5), 25.0, 3.8],
		[Vector3(8.5, 0.0, -2.5), -22.0, 3.8],
		[Vector3(-16.0, 0.0, 22.0), 0.0, 4.2],
		[Vector3(12.0, 0.0, 21.5), 0.0, 4.2],
		[Vector3(-37.0, 0.0, 21.0), -20.0, 3.8],
		[Vector3(31.0, 0.0, 20.5), 18.0, 3.8],
	]
	for sb: Array in sandbags:
		add_sandbag_wall(sb[0] as Vector3, float(sb[1]), float(sb[2]), 1.24)

	# Concrete Parade Security Blocks & Supply Crate Stacks
	var crate_spots: Array[Array] = [
		[Vector3(-39.0, 0.0, 0.5), 20.0],
		[Vector3(-29.0, 0.0, -8.5), -18.0],
		[Vector3(-20.0, 0.0, 9.5), 34.0],
		[Vector3(-5.5, 0.0, 12.0), -12.0],
		[Vector3(8.0, 0.0, 13.5), 16.0],
		[Vector3(21.5, 0.0, -6.5), -26.0],
		[Vector3(31.0, 0.0, 5.5), 14.0],
		[Vector3(44.0, 0.0, 18.5), -30.0],
		[Vector3(-44.0, 0.0, -17.5), 22.0],
	]
	for cs: Array in crate_spots:
		add_crate_stack(cs[0] as Vector3, float(cs[1]))

	# Heavy Soviet granite flowerbed bollards / parade guard posts along Mid-North & Mid-South
	for px: float in [-40.0, -24.0, -9.0, 9.0, 24.0, 40.0]:
		add_box(Vector3(px, 0.65, -21.5), Vector3(2.8, 1.30, 1.1), "granite_mausoleum", Vector3(0.4, 0.4, 0.4), true)
		add_box(Vector3(px, 0.62, 24.5), Vector3(2.6, 1.24, 1.0), "concrete_panel", Vector3(0.4, 0.4, 0.4), true)

	# 10. Ornate Soviet Cast-Iron Streetlamps & Kremlin Floodlighting
	for lx: float in [-42.0, -24.0, -8.0, 8.0, 24.0, 42.0]:
		_build_red_square_lamp(Vector3(lx, 0.0, -22.5))
		_build_red_square_lamp(Vector3(lx, 0.0, 24.0))
	# Warm center-square festive parade floodlights
	add_omni_lamp(Vector3(-25.0, 7.2, 0.0), Color(1.0, 0.84, 0.56), 2.4, 28.0, Vector3(0.8, 0.25, 0.8))
	add_omni_lamp(Vector3(0.0, 8.2, 0.0), Color(1.0, 0.82, 0.52), 2.8, 32.0, Vector3(1.0, 0.30, 1.0))
	add_omni_lamp(Vector3(25.0, 7.2, 0.0), Color(1.0, 0.84, 0.56), 2.4, 28.0, Vector3(0.8, 0.25, 0.8))


func _build_kremlin_wall_and_towers() -> void:
	# Main Red-Brick Kremlin Fortress Wall (z = -34, length 116m, height 10.5m)
	add_box(Vector3(0.0, 5.25, -34.6), Vector3(116.0, 10.5, 2.2), "kremlin_brick", Vector3(0.18, 0.18, 0.18), true)
	# Iconic Kremlin swallowtail battlements (merlons) along top edge
	for mx: int in range(-54, 55, 3):
		add_box(Vector3(float(mx), 11.4, -34.0), Vector3(1.8, 1.8, 1.1), "kremlin_brick", Vector3(0.3, 0.3, 0.3), false)

	# Row of iconic Kremlin Blue Spruces nestled along the North wall flanks
	for tx: float in [-48.0, -40.0, -32.0, 32.0, 40.0, 48.0]:
		add_tree_pine(Vector3(tx, 0.0, -31.8), 1.10)

	# Giant Soviet crimson parade banners hanging on the Kremlin Wall flanks
	for bx: float in [-45.0, -33.0, 33.0, 45.0]:
		add_box(Vector3(bx, 6.2, -33.35), Vector3(4.2, 7.0, 0.15), "soviet_banner", Vector3.ONE, false)

	# SPASSKAYA CLOCK TOWER (NE Kremlin Corner, x = +38, z = -38.5)
	_build_kremlin_tower(Vector3(38.0, 0.0, -38.5), true)
	# NIKOLSKAYA TOWER (NW Kremlin Corner, x = -38, z = -38.5)
	_build_kremlin_tower(Vector3(-38.0, 0.0, -38.5), false)
	# SENATE TOWER (behind Mausoleum, x = 0, z = -38.5)
	_build_kremlin_tower(Vector3(0.0, 0.0, -38.5), false)


func _build_kremlin_tower(pos: Vector3, with_clock: bool) -> void:
	var spire_green := TextureFactory.make_solid_material(Color(0.14, 0.34, 0.24), 0.72, 0.15)
	var ruby_star := StandardMaterial3D.new()
	ruby_star.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ruby_star.albedo_color = Color(1.0, 0.16, 0.14)

	# Lower fortress base + upper white-trimmed belfry + stepped green tent spire
	add_box(pos + Vector3(0.0, 9.0, 0.0), Vector3(9.6, 18.0, 9.6), "kremlin_brick", Vector3(0.18, 0.18, 0.18), false)
	add_box(pos + Vector3(0.0, 18.4, 0.0), Vector3(10.2, 0.9, 10.2), "airport_marble", Vector3(0.3, 0.3, 0.3), false)
	add_box(pos + Vector3(0.0, 22.8, 0.0), Vector3(7.4, 8.0, 7.4), "kremlin_brick", Vector3(0.22, 0.22, 0.22), false)
	if with_clock:
		# Iconic black-and-gold Spasskaya Kremlin Chimes clock face!
		add_box(pos + Vector3(0.0, 22.5, 3.82), Vector3(4.6, 4.6, 0.20), "clock_face", Vector3.ONE, false)
	add_box_mat(pos + Vector3(0.0, 29.5, 0.0), Vector3(5.6, 5.5, 5.6), spire_green, false)
	add_box_mat(pos + Vector3(0.0, 34.5, 0.0), Vector3(3.2, 5.0, 3.2), spire_green, false)
	add_box_mat(pos + Vector3(0.0, 38.5, 0.0), Vector3(1.2, 3.2, 1.2), spire_green, false)
	# Glowing Ruby Kremlin Star on top!
	add_box_mat(pos + Vector3(0.0, 41.2, 0.0), Vector3(2.4, 2.4, 0.55), ruby_star, false)
	add_box_mat(pos + Vector3(0.0, 41.2, 0.0), Vector3(0.55, 2.4, 2.4), ruby_star, false)
	add_omni_lamp(pos + Vector3(0.0, 41.2, 2.0), Color(1.0, 0.20, 0.16), 2.6, 26.0, Vector3.ZERO)


func _build_lenin_mausoleum_and_tribunes() -> void:
	# Playable Stepped Crimson & Black Granite Lenin's Mausoleum + Flanking Review Tribunes!
	# Upper playable terrace height y = 2.4m across x in [-26, +26], z in [-32.5, -26.5]
	# Central Mausoleum Stepped Pyramid (x in [-10, +10], z in [-33, -25])
	add_box(Vector3(0.0, 1.20, -29.2), Vector3(20.0, 2.40, 7.4), "granite_mausoleum", Vector3(0.32, 0.32, 0.32), true)
	# Iconic black labradorite lintel & recessed dark portal facing the square
	add_box(Vector3(0.0, 2.55, -25.45), Vector3(10.5, 0.65, 0.35), "granite_black", Vector3(0.4, 0.4, 0.4), false)
	add_box(Vector3(0.0, 1.15, -25.45), Vector3(3.6, 2.30, 0.28), "granite_black", Vector3(0.4, 0.4, 0.4), false)
	# Upper stepped Mausoleum crown behind the playable review parapet (blocks sightline over wall, provides back cover)
	add_box(Vector3(0.0, 3.85, -30.8), Vector3(14.0, 2.90, 3.8), "granite_mausoleum", Vector3(0.35, 0.35, 0.35), true)
	add_box(Vector3(0.0, 5.55, -31.2), Vector3(9.6, 1.10, 2.8), "granite_black", Vector3(0.35, 0.35, 0.35), true)
	add_box(Vector3(0.0, 6.45, -31.2), Vector3(8.6, 0.75, 2.4), "granite_mausoleum", Vector3(0.35, 0.35, 0.35), false)

	# Flanking Walkable Granite Grandstand Tribunes (West: x=-26..-10, East: x=+10..+26)
	add_box(Vector3(-18.0, 1.20, -29.8), Vector3(16.0, 2.40, 6.2), "airport_marble", Vector3(0.28, 0.28, 0.28), true)
	add_box(Vector3(18.0, 1.20, -29.8), Vector3(16.0, 2.40, 6.2), "airport_marble", Vector3(0.28, 0.28, 0.28), true)

	# Chest-high protective granite parapets along the elevated Tribune & Mausoleum review deck
	add_box(Vector3(-18.0, 2.95, -26.85), Vector3(13.0, 1.10, 0.36), "granite_black", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(18.0, 2.95, -26.85), Vector3(13.0, 1.10, 0.36), "granite_black", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(0.0, 2.95, -25.65), Vector3(16.0, 1.10, 0.36), "granite_mausoleum", Vector3(0.4, 0.4, 0.4), true)
	# Side cover blocks up on the Tribunes so snipers can duck & peek (clear of stair landings)
	add_box(Vector3(-15.5, 3.20, -29.2), Vector3(1.3, 1.60, 1.5), "granite_mausoleum", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(15.5, 3.20, -29.2), Vector3(1.3, 1.60, 1.5), "granite_mausoleum", Vector3(0.4, 0.4, 0.4), true)

	# 4 Smooth Walkable Staircases ascending to the Mausoleum/Tribune terrace (slope ~22 deg!)
	# West Outer Stairs (x = -26 -> -32, descending West along z = -29.2)
	add_staircase(Vector3(-32.2, 0.0, -29.2), Vector3(-26.0, 2.4, -29.2), 3.4, "granite_black", 10, true, "granite_mausoleum")
	# East Outer Stairs (x = +32 -> +26, descending East along z = -29.2)
	add_staircase(Vector3(32.2, 0.0, -29.2), Vector3(26.0, 2.4, -29.2), 3.4, "granite_black", 10, true, "granite_mausoleum")
	# Front-West & Front-East Tribune stairs facing the Square (z = -21.0 -> -26.8)
	add_staircase(Vector3(-10.0, 0.0, -20.8), Vector3(-10.0, 2.4, -26.8), 3.2, "airport_marble", 10, true, "granite_black")
	add_staircase(Vector3(10.0, 0.0, -20.8), Vector3(10.0, 2.4, -26.8), 3.2, "airport_marble", 10, true, "granite_black")

	# Warm dramatic uplight illuminating the Mausoleum front
	add_omni_lamp(Vector3(0.0, 3.8, -23.5), Color(1.0, 0.78, 0.46), 2.4, 22.0, Vector3.ZERO)


func _build_gum_department_store() -> void:
	# Grand GUM Soviet Department Store bounding the South side (z = +34, length 114m, height 16m)
	add_box(Vector3(0.0, 8.0, 35.2), Vector3(116.0, 16.0, 2.4), "gum_facade", Vector3(0.16, 0.16, 0.16), true)
	# Ornate triangular central pediment & glass barrel roof accents
	add_box(Vector3(0.0, 17.5, 35.0), Vector3(24.0, 3.2, 2.8), "gum_facade", Vector3(0.2, 0.2, 0.2), false)
	add_box(Vector3(-32.0, 17.2, 35.0), Vector3(16.0, 2.6, 2.6), "gum_facade", Vector3(0.2, 0.2, 0.2), false)
	add_box(Vector3(32.0, 17.2, 35.0), Vector3(16.0, 2.6, 2.6), "gum_facade", Vector3(0.2, 0.2, 0.2), false)
	add_box(Vector3(0.0, 16.5, 35.0), Vector3(114.0, 0.7, 3.0), "metal_green", Vector3(0.3, 0.3, 0.3), false)

	# Huge vertical crimson Soviet propaganda banners draped across the GUM facade!
	for bx: float in [-42.0, -22.0, -6.0, 6.0, 22.0, 42.0]:
		add_box(Vector3(bx, 10.0, 33.85), Vector3(3.8, 8.4, 0.16), "soviet_banner", Vector3.ONE, false)

	# Walkable Sheltered GUM Arcade Colonnade (z = 27.5..33.8, ceiling y = 4.6)
	add_box(Vector3(0.0, 4.75, 30.8), Vector3(106.0, 0.55, 6.6), "airport_marble", Vector3(0.25, 0.25, 0.25), true)
	for px: int in range(-48, 49, 8):
		add_box(Vector3(float(px), 2.3, 27.8), Vector3(1.15, 4.6, 1.15), "airport_marble", Vector3(0.4, 0.4, 0.4), true)
	# Soviet Street Kiosks & Benches inside the GUM Arcade for juicy flank cover!
	for kx: float in [-36.0, -12.0, 12.0, 36.0]:
		add_box(Vector3(kx, 1.25, 32.3), Vector3(3.8, 2.5, 2.1), "airport_sign_blue", Vector3(0.4, 0.4, 0.4), true)
		add_box(Vector3(kx, 1.45, 31.2), Vector3(2.8, 1.0, 0.10), "window_lit", Vector3.ONE, false)
	for bx2: float in [-24.0, 0.0, 24.0]:
		add_bench(Vector3(bx2, 0.0, 31.8), 180.0)
	# Warm arcade lanterns
	for lx: float in [-40.0, -20.0, 0.0, 20.0, 40.0]:
		add_omni_lamp(Vector3(lx, 4.1, 30.8), Color(1.0, 0.85, 0.58), 1.8, 18.0, Vector3(0.45, 0.18, 0.45))


func _build_st_basils_cathedral() -> void:
	# Enclosing East brick parapet & terrace wall (x = +54)
	add_box(Vector3(54.8, 3.8, 0.0), Vector3(1.8, 7.6, 72.0), "kremlin_brick", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(53.8, 0.65, 0.0), Vector3(1.4, 1.3, 66.0), "airport_marble", Vector3(0.25, 0.25, 0.25), true)

	# Monumental St. Basil's Cathedral Silhouette rising directly beyond x = +56!
	var base := Vector3(62.5, 0.0, 0.0)
	# Terraced brick cathedral base & central octagonal tented tower
	add_box(base + Vector3(0.0, 5.5, 0.0), Vector3(14.0, 11.0, 24.0), "kremlin_brick", Vector3(0.18, 0.18, 0.18), false)
	add_box(base + Vector3(0.0, 15.0, 0.0), Vector3(7.5, 10.0, 7.5), "airport_marble", Vector3(0.22, 0.22, 0.22), false)
	add_box(base + Vector3(0.0, 23.0, 0.0), Vector3(4.8, 7.5, 4.8), "kremlin_brick", Vector3(0.25, 0.25, 0.25), false)
	add_box(base + Vector3(0.0, 29.0, 0.0), Vector3(2.4, 5.0, 2.4), "soviet_gold", Vector3(0.4, 0.4, 0.4), false)
	add_cyl(base + Vector3(0.0, 32.8, 0.0), 1.4, 2.8, "soviet_gold", false, 8)

	# 6 Iconic Colorful Onion Dome Chapels flanking the central spire!
	var domes: Array[Array] = [
		[Vector3(-3.8, 12.5, -8.5), 3.4, 10.0, "cathedral_stripe"],
		[Vector3(-3.8, 12.5, 8.5), 3.4, 10.0, "cathedral_blue"],
		[Vector3(2.5, 13.5, -11.5), 2.8, 9.0, "cathedral_blue"],
		[Vector3(2.5, 13.5, 11.5), 2.8, 9.0, "cathedral_stripe"],
		[Vector3(-5.0, 11.5, -3.6), 2.6, 8.0, "playground_red"],
		[Vector3(-5.0, 11.5, 3.6), 2.6, 8.0, "metal_green"],
	]
	for d: Array in domes:
		var p: Vector3 = base + (d[0] as Vector3)
		var r: float = float(d[1])
		var h: float = float(d[2])
		var m: String = str(d[3])
		add_cyl(p, r * 0.72, h, "airport_marble", false, 8)
		# Chunky PS2 faceted onion bulb (stacked tapered cylinders)
		add_cyl(p + Vector3(0.0, h * 0.5 + 1.4, 0.0), r * 0.96, 2.6, m, false, 8)
		add_cyl(p + Vector3(0.0, h * 0.5 + 3.4, 0.0), r * 0.70, 2.0, m, false, 8)
		add_cyl(p + Vector3(0.0, h * 0.5 + 5.0, 0.0), r * 0.30, 1.6, "soviet_gold", false, 6)

	# Cathedral golden accent floodlight
	add_omni_lamp(Vector3(50.0, 12.0, 0.0), Color(1.0, 0.80, 0.48), 3.2, 34.0, Vector3.ZERO)


func _build_lobnoye_mesto(pos: Vector3) -> void:
	# Historic circular white-stone Red Square platform (playable elevated cover hub!)
	add_cyl(pos + Vector3(0.0, 0.60, 0.0), 4.6, 1.20, "airport_marble", true, 12)
	# Four low curved stone parapet segments with 4 open entry gaps
	add_box(pos + Vector3(0.0, 1.65, -4.1), Vector3(3.4, 1.0, 0.45), "airport_marble", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(0.0, 1.65, 4.1), Vector3(3.4, 1.0, 0.45), "airport_marble", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(-4.1, 1.65, 0.0), Vector3(0.45, 1.0, 3.4), "airport_marble", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(4.1, 1.65, 0.0), Vector3(0.45, 1.0, 3.4), "airport_marble", Vector3(0.4, 0.4, 0.4), true)
	# Smooth ramps onto the dais from West & North
	add_ramp(pos + Vector3(-6.8, 0.0, -2.2), pos + Vector3(-3.6, 1.2, -2.2), 2.2, "airport_marble", 0.25)
	add_ramp(pos + Vector3(2.2, 0.0, 6.8), pos + Vector3(2.2, 1.2, 3.6), 2.2, "airport_marble", 0.25)


func _build_historical_museum() -> void:
	# Monumental dark-red State Historical Museum enclosing the West border (x = -54)
	add_box(Vector3(-55.6, 7.5, 0.0), Vector3(3.2, 15.0, 72.0), "kremlin_brick", Vector3(0.18, 0.18, 0.18), true)
	add_box(Vector3(-53.8, 15.4, 0.0), Vector3(3.6, 0.8, 72.0), "airport_marble", Vector3(0.25, 0.25, 0.25), false)
	# Twin Russian Revival spires framing the West skyline
	for tz: float in [-16.0, 16.0]:
		add_box(Vector3(-56.0, 20.0, tz), Vector3(6.2, 10.0, 6.2), "kremlin_brick", Vector3(0.22, 0.22, 0.22), false)
		add_box(Vector3(-56.0, 27.5, tz), Vector3(3.8, 6.0, 3.8), "airport_marble", Vector3(0.3, 0.3, 0.3), false)
		add_box(Vector3(-56.0, 32.0, tz), Vector3(1.6, 3.5, 1.6), "soviet_gold", Vector3(0.4, 0.4, 0.4), false)
	# Massive Soviet banner & barred Resurrection iron archway on West center
	add_box(Vector3(-53.85, 8.2, 0.0), Vector3(0.20, 8.2, 12.0), "soviet_banner", Vector3.ONE, false)
	add_box(Vector3(-53.6, 2.2, 0.0), Vector3(0.55, 4.4, 7.6), "metal_rust", Vector3(0.5, 0.5, 0.5), true)


func _build_central_parade_monolith(pos: Vector3) -> void:
	# Iconic Soviet Victory Day Red-and-Gold Parade Centerpiece with walk-through cross-arches & cover!
	add_box(pos + Vector3(0.0, 0.25, 0.0), Vector3(11.0, 0.50, 9.0), "granite_black", Vector3(0.35, 0.35, 0.35), false)
	# Tall crimson-and-gold monument core (blocks dead-center map-wide sniping!)
	add_box(pos + Vector3(0.0, 2.4, 0.0), Vector3(3.6, 4.8, 3.6), "granite_mausoleum", Vector3(0.35, 0.35, 0.35), true)
	add_box(pos + Vector3(0.0, 5.1, 0.0), Vector3(4.1, 0.6, 4.1), "soviet_gold", Vector3(0.4, 0.4, 0.4), false)
	add_box(pos + Vector3(0.0, 6.6, 0.0), Vector3(1.6, 2.6, 1.6), "soviet_banner", Vector3.ONE, false)
	# Flanking low granite benches & banner stanchions creating 4 peek corners
	add_box(pos + Vector3(-5.2, 0.72, -3.2), Vector3(2.8, 1.44, 0.55), "granite_mausoleum", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(5.2, 0.72, 3.2), Vector3(2.8, 1.44, 0.55), "granite_mausoleum", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(5.2, 0.72, -3.2), Vector3(0.55, 1.44, 2.6), "granite_black", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(-5.2, 0.72, 3.2), Vector3(0.55, 1.44, 2.6), "granite_black", Vector3(0.4, 0.4, 0.4), true)


func _build_propaganda_arch(pos: Vector3, yaw_deg: float) -> void:
	# Walk-through Soviet Parade Banner Archway with thick flank piers (full-body peek cover!)
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)

	var gran := TextureFactory.get_material("granite_mausoleum", Vector3(0.4, 0.4, 0.4))
	var ban := TextureFactory.get_material("soviet_banner")
	var gold := TextureFactory.get_material("soviet_gold")

	_add_local_box(root, Vector3(-4.2, 2.4, 0.0), Vector3(1.6, 4.8, 1.8), gran, true)
	_add_local_box(root, Vector3(4.2, 2.4, 0.0), Vector3(1.6, 4.8, 1.8), gran, true)
	_add_local_box(root, Vector3(0.0, 5.1, 0.0), Vector3(10.6, 1.2, 1.4), ban, false)
	_add_local_box(root, Vector3(0.0, 5.85, 0.0), Vector3(10.8, 0.25, 1.5), gold, false)
	# Sandbag cover wings beside the arch piers
	_add_local_box(root, Vector3(-6.2, 0.62, 0.4), Vector3(2.4, 1.24, 0.75), TextureFactory.get_material("sandbag", Vector3(0.45, 0.45, 0.45)), true)
	_add_local_box(root, Vector3(6.2, 0.62, -0.4), Vector3(2.4, 1.24, 0.75), TextureFactory.get_material("sandbag", Vector3(0.45, 0.45, 0.45)), true)


func _build_soviet_btr(pos: Vector3, yaw_deg: float) -> void:
	# Iconic 8-wheeled Soviet BTR-80 Armored Personnel Carrier (great armored cover!)
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)

	var armor := TextureFactory.get_material("military_green")
	var gun := TextureFactory.get_material("gun_metal")
	var tire := TextureFactory.make_solid_material(Color(0.08, 0.08, 0.09), 0.9, 0.0)
	var star := TextureFactory.get_material("soviet_banner")

	_add_local_box(root, Vector3(0.0, 1.25, 0.0), Vector3(2.85, 1.35, 7.2), armor, true)
	_add_local_box(root, Vector3(0.0, 1.78, -0.4), Vector3(2.25, 0.65, 5.2), armor, true)
	# Conical BTR turret + KPVT heavy machine gun barrel
	_add_local_box(root, Vector3(0.0, 2.35, -1.1), Vector3(1.35, 0.68, 1.45), armor, true)
	_add_local_box(root, Vector3(0.0, 2.42, -2.75), Vector3(0.18, 0.18, 2.1), gun, false)
	# Red Soviet star badge on hull sides
	_add_local_box(root, Vector3(-1.45, 1.38, 0.2), Vector3(0.06, 0.75, 0.75), star, false)
	_add_local_box(root, Vector3(1.45, 1.38, 0.2), Vector3(0.06, 0.75, 0.75), star, false)
	# 8 chunky armored wheels
	for wx: float in [-1.38, 1.38]:
		for wz: float in [-2.4, -0.8, 0.9, 2.5]:
			_add_local_box(root, Vector3(wx, 0.54, wz), Vector3(0.42, 1.08, 1.08), tire, false)


func _build_parade_pavilion(pos: Vector3, wall_mat: String) -> void:
	# Walk-through Soviet security/press pavilion (9m x 7m) with 3 wide open doorways!
	add_box(pos + Vector3(0.0, 0.08, 0.0), Vector3(9.2, 0.16, 7.2), "airport_floor", Vector3(0.4, 0.4, 0.4), true)
	add_wall_with_doorway(pos + Vector3(-4.5, 0.0, -3.5), pos + Vector3(4.5, 0.0, -3.5), 3.4, 0.34, 0.50, 2.8, 2.6, wall_mat)
	add_wall_with_doorway(pos + Vector3(-4.5, 0.0, 3.5), pos + Vector3(4.5, 0.0, 3.5), 3.4, 0.34, 0.50, 2.8, 2.6, wall_mat)
	add_wall_with_doorway(pos + Vector3(-4.5, 0.0, -3.5), pos + Vector3(-4.5, 0.0, 3.5), 3.4, 0.34, 0.50, 2.6, 2.6, wall_mat)
	add_wall_with_doorway(pos + Vector3(4.5, 0.0, -3.5), pos + Vector3(4.5, 0.0, 3.5), 3.4, 0.34, 0.50, 2.6, 2.6, wall_mat)
	add_box(pos + Vector3(0.0, 3.58, 0.0), Vector3(9.8, 0.36, 7.8), "granite_black", Vector3(0.35, 0.35, 0.35), true)
	add_box(pos + Vector3(0.0, 3.92, 0.0), Vector3(6.0, 0.60, 0.25), "soviet_banner", Vector3.ONE, false)
	# Internal cover desk + warm interior lamp
	add_box(pos + Vector3(0.0, 0.55, 0.0), Vector3(2.2, 1.10, 1.2), "wood_worn", Vector3.ONE, true)
	add_omni_lamp(pos + Vector3(0.0, 3.05, 0.0), Color(1.0, 0.84, 0.54), 1.8, 13.0, Vector3(0.35, 0.14, 0.35))


func _build_red_square_lamp(pos: Vector3) -> void:
	add_cyl(pos + Vector3(0.0, 3.1, 0.0), 0.16, 6.2, "gun_metal", true, 6)
	add_box(pos + Vector3(0.0, 6.2, 0.0), Vector3(1.1, 0.14, 0.18), "gun_metal", Vector3.ONE, false)
	add_omni_lamp(pos + Vector3(0.0, 5.9, 0.0), Color(1.0, 0.80, 0.46), 2.3, 22.0, Vector3(0.45, 0.28, 0.45))


func _define_spawns_and_nav() -> void:
	# TDM: Russian Cops advance from West (State Historical Museum Gate); Gopniks hold East (St. Basil's)
	cop_spawns = [
		make_spawn(Vector3(-48.5, 0.2, -16.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-48.5, 0.2, -4.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-48.5, 0.2, 6.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-48.5, 0.2, 18.0), Vector3(0.0, 0.2, 0.0)),
	]
	gopnik_spawns = [
		make_spawn(Vector3(48.5, 0.2, -16.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(48.5, 0.2, -4.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(48.5, 0.2, 6.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(48.5, 0.2, 18.0), Vector3(0.0, 0.2, 0.0)),
	]

	ffa_spawns = [
		make_spawn(Vector3(-48.5, 0.2, -22.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-48.5, 0.2, 0.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-48.5, 0.2, 22.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-18.0, 2.6, -28.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(18.0, 2.6, -28.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(48.5, 0.2, -22.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(48.5, 0.2, 0.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(48.5, 0.2, 22.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(16.0, 0.2, 29.8), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-16.0, 0.2, 29.8), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(38.0, 1.4, 11.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(0.0, 0.2, 29.8), Vector3(0.0, 0.2, 0.0)),
	]

	# Generous Weapon & Consumable Pickups across the 108m x 68m square
	weapon_spawn_points = [
		Vector3(0.0, 2.6, -27.2),      # Top of Lenin's Mausoleum review deck!
		Vector3(-20.0, 2.6, -28.4),    # West Tribune high ground
		Vector3(20.0, 2.6, -28.4),     # East Tribune high ground
		Vector3(38.0, 1.4, 11.0),      # Lobnoye Mesto stone dais
		Vector3(0.0, 0.2, -6.5),       # North of Central Monolith
		Vector3(0.0, 0.2, 6.5),        # South of Central Monolith
		Vector3(-25.0, 0.2, 0.0),      # Under West Propaganda Arch
		Vector3(25.0, 0.2, 0.0),       # Under East Propaganda Arch
		Vector3(-32.0, 0.35, -16.5),   # NW Pavilion
		Vector3(30.0, 0.35, -16.5),    # NE Pavilion
		Vector3(-24.0, 0.35, 17.5),    # SW Pavilion
		Vector3(22.0, 0.35, 17.5),     # SE Pavilion
		Vector3(-28.0, 0.2, 29.5),     # West GUM Arcade
		Vector3(28.0, 0.2, 29.5),      # East GUM Arcade
	]

	consumable_spawn_points = [
		Vector3(0.0, 0.2, 29.8),       # GUM Arcade Center
		Vector3(-12.0, 0.2, 29.2),     # GUM Kiosk West
		Vector3(12.0, 0.2, 29.2),      # GUM Kiosk East
		Vector3(-34.0, 0.2, -18.5),    # NW Pavilion interior
		Vector3(32.0, 0.2, -18.5),     # NE Pavilion interior
		Vector3(-22.0, 0.2, 19.5),     # SW Pavilion interior
		Vector3(20.0, 0.2, 19.5),      # SE Pavilion interior
		Vector3(-42.0, 0.2, -10.5),    # West Gate checkpoint
		Vector3(43.0, 0.2, -6.5),      # East Cathedral approach
		Vector3(0.0, 0.2, -18.0),      # Mausoleum forecourt
	]

	# Comprehensive AStar3D Waypoint Network covering all ground lanes, GUM arcade, & elevated Mausoleum!
	# Elevated Mausoleum & Tribunes (y = 2.6) + 4 staircase links
	var tr_w_bot := add_waypoint(Vector3(-34.0, 0.2, -29.2))
	var tr_w_mid := add_waypoint(Vector3(-29.0, 1.35, -29.2))
	var tr_w_top := add_waypoint(Vector3(-24.5, 2.6, -28.8))
	var tr_fw_bot := add_waypoint(Vector3(-10.0, 0.2, -19.5))
	var tr_fw_mid := add_waypoint(Vector3(-10.0, 1.35, -23.8))
	var tr_fw_top := add_waypoint(Vector3(-10.0, 2.6, -27.8))
	var tr_c := add_waypoint(Vector3(0.0, 2.6, -27.2))
	var tr_fe_top := add_waypoint(Vector3(10.0, 2.6, -27.8))
	var tr_fe_mid := add_waypoint(Vector3(10.0, 1.35, -23.8))
	var tr_fe_bot := add_waypoint(Vector3(10.0, 0.2, -19.5))
	var tr_e_top := add_waypoint(Vector3(24.5, 2.6, -28.8))
	var tr_e_mid := add_waypoint(Vector3(29.0, 1.35, -29.2))
	var tr_e_bot := add_waypoint(Vector3(34.0, 0.2, -29.2))

	connect_waypoints(tr_w_bot, tr_w_mid)
	connect_waypoints(tr_w_mid, tr_w_top)
	connect_waypoints(tr_w_top, tr_fw_top)
	connect_waypoints(tr_fw_bot, tr_fw_mid)
	connect_waypoints(tr_fw_mid, tr_fw_top)
	connect_waypoints(tr_fw_top, tr_c)
	connect_waypoints(tr_c, tr_fe_top)
	connect_waypoints(tr_fe_top, tr_fe_mid)
	connect_waypoints(tr_fe_mid, tr_fe_bot)
	connect_waypoints(tr_fe_top, tr_e_top)
	connect_waypoints(tr_e_top, tr_e_mid)
	connect_waypoints(tr_e_mid, tr_e_bot)

	# Row N (North Square Lane z = -12.5)
	var n0 := add_waypoint(Vector3(-47.0, 0.2, -14.0))
	var n1 := add_waypoint(Vector3(-32.0, 0.2, -13.0))
	var n2 := add_waypoint(Vector3(-18.0, 0.2, -12.5))
	var n3 := add_waypoint(Vector3(0.0, 0.2, -12.5))
	var n4 := add_waypoint(Vector3(18.0, 0.2, -12.5))
	var n5 := add_waypoint(Vector3(30.0, 0.2, -13.0))
	var n6 := add_waypoint(Vector3(47.0, 0.2, -14.0))
	connect_waypoints(n0, n1)
	connect_waypoints(n1, n2)
	connect_waypoints(n2, n3)
	connect_waypoints(n3, n4)
	connect_waypoints(n4, n5)
	connect_waypoints(n5, n6)
	connect_waypoints(n0, tr_w_bot)
	connect_waypoints(n1, tr_w_bot)
	connect_waypoints(n2, tr_fw_bot)
	connect_waypoints(n3, tr_fw_bot)
	connect_waypoints(n3, tr_fe_bot)
	connect_waypoints(n4, tr_fe_bot)
	connect_waypoints(n5, tr_e_bot)
	connect_waypoints(n6, tr_e_bot)

	# Row Mid (Central Parade Spine z = 0..±2)
	var m0 := add_waypoint(Vector3(-47.0, 0.2, 0.5))
	var m1 := add_waypoint(Vector3(-35.0, 0.2, 0.0))
	var m2 := add_waypoint(Vector3(-25.0, 0.2, 0.0))
	var m3 := add_waypoint(Vector3(-10.0, 0.2, 0.0))
	var m4 := add_waypoint(Vector3(0.0, 0.2, -6.5))
	var m5 := add_waypoint(Vector3(0.0, 0.2, 6.5))
	var m6 := add_waypoint(Vector3(10.0, 0.2, 0.0))
	var m7 := add_waypoint(Vector3(25.0, 0.2, 0.0))
	var m8 := add_waypoint(Vector3(47.0, 0.2, -1.5))
	connect_waypoints(m0, m1)
	connect_waypoints(m1, m2)
	connect_waypoints(m2, m3)
	connect_waypoints(m3, m4)
	connect_waypoints(m3, m5)
	connect_waypoints(m4, m6)
	connect_waypoints(m5, m6)
	connect_waypoints(m6, m7)
	connect_waypoints(m7, m8)
	connect_waypoints(m0, n0)
	connect_waypoints(m1, n1)
	connect_waypoints(m2, n2)
	connect_waypoints(m4, n3)
	connect_waypoints(m6, n4)
	connect_waypoints(m7, n5)
	connect_waypoints(m8, n6)

	# Row S (South Square Lane z = +13.5 + Lobnoye Mesto)
	var s0 := add_waypoint(Vector3(-47.0, 0.2, 14.0))
	var s1 := add_waypoint(Vector3(-32.0, 0.2, 14.0))
	var s2 := add_waypoint(Vector3(-18.0, 0.2, 14.0))
	var s3 := add_waypoint(Vector3(0.0, 0.2, 13.0))
	var s4 := add_waypoint(Vector3(18.0, 0.2, 14.0))
	var s5 := add_waypoint(Vector3(30.0, 0.2, 8.8))
	var lob_w := add_waypoint(Vector3(33.5, 0.75, 8.8))
	var lob := add_waypoint(Vector3(38.0, 1.4, 11.0))
	var lob_s := add_waypoint(Vector3(40.2, 0.75, 16.0))
	var s6 := add_waypoint(Vector3(47.0, 0.2, 14.0))
	connect_waypoints(s0, s1)
	connect_waypoints(s1, s2)
	connect_waypoints(s2, s3)
	connect_waypoints(s3, s4)
	connect_waypoints(s4, s5)
	connect_waypoints(s5, lob_w)
	connect_waypoints(lob_w, lob)
	connect_waypoints(lob, lob_s)
	connect_waypoints(lob_s, s6)
	connect_waypoints(s5, s6)
	connect_waypoints(m0, s0)
	connect_waypoints(m1, s1)
	connect_waypoints(m2, s2)
	connect_waypoints(m5, s3)
	connect_waypoints(m6, s4)
	connect_waypoints(m7, s5)
	connect_waypoints(m8, s6)

	# Row GUM (Covered GUM Arcade Colonnade z = +29.5)
	var g0 := add_waypoint(Vector3(-44.0, 0.2, 29.5))
	var g1 := add_waypoint(Vector3(-28.0, 0.2, 29.5))
	var g2 := add_waypoint(Vector3(-12.0, 0.2, 29.5))
	var g3 := add_waypoint(Vector3(0.0, 0.2, 29.5))
	var g4 := add_waypoint(Vector3(12.0, 0.2, 29.5))
	var g5 := add_waypoint(Vector3(28.0, 0.2, 29.5))
	var g6 := add_waypoint(Vector3(44.0, 0.2, 29.5))
	connect_waypoints(g0, g1)
	connect_waypoints(g1, g2)
	connect_waypoints(g2, g3)
	connect_waypoints(g3, g4)
	connect_waypoints(g4, g5)
	connect_waypoints(g5, g6)
	connect_waypoints(s0, g0)
	connect_waypoints(s1, g1)
	connect_waypoints(s2, g2)
	connect_waypoints(s3, g3)
	connect_waypoints(s4, g4)
	connect_waypoints(s5, g5)
	connect_waypoints(s6, g6)
