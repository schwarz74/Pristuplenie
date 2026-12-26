class_name MapAirport
extends MapBase
## Map 4: "Aeroport" (Inside a Soviet/Russian Airport Terminal — LARGE 2X SCALE)
## Massive 84m x 56m (x: -42..42, z: -28..28, ceiling 8m) indoor airport terminal
## — roughly twice the scale of Dvor and Khrushchevka!
## Zones:
##   - South Hall (z: +12..+28): Main Departure Hall, Check-In Desks, Giant Departure Board, Security Checkpoint
##   - Central Atrium (z: -10..+12): Grand Concourse, Duty-Free / Bufet Island, Passport Control Booths
##   - West Wing (x: -42..-16): Baggage Claim Hall with 2 Luggage Carousels & Pass-Through Customs Office
##   - East Wing (x: +16..+42): Carpeted VIP Lounge, Airport Cafe & Pass-Through Security Office
##   - North Wing (z: -28..-10): Boarding Gates 1-4 + Panoramic Glass Wall overlooking a Soviet Airliner on the Tarmac!

const CEIL_H: float = 8.0


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.08, 0.11, 0.17)
	sky_mat.sky_horizon_color = Color(0.24, 0.27, 0.33)
	sky_mat.ground_bottom_color = Color(0.10, 0.11, 0.12)
	sky_mat.ground_horizon_color = Color(0.18, 0.20, 0.22)
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.48, 0.50)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.24, 0.27, 0.30)
	env.fog_density = 0.0075

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-32.0, 20.0, 0.0)
	moon.light_color = Color(0.76, 0.84, 0.96)
	moon.light_energy = 0.55
	moon.shadow_enabled = false
	add_child(moon)


func _build_map_geometry() -> void:
	# 1. Floors & Vaulted Ceiling (84m x 56m interior)
	add_box(Vector3(0.0, -0.25, 0.0), Vector3(86.0, 0.5, 58.0), "airport_floor", Vector3(0.16, 0.16, 0.16), true)
	# Carpeted North Boarding Gate Concourse & East VIP Lounge
	add_box(Vector3(0.0, 0.015, -19.0), Vector3(82.0, 0.03, 17.5), "airport_carpet", Vector3(0.24, 0.24, 0.24), false)
	add_box(Vector3(29.0, 0.015, 0.0), Vector3(24.0, 0.03, 21.0), "airport_carpet", Vector3(0.24, 0.24, 0.24), false)
	# Terminal Ceiling + Exposed Steel Roof Trusses
	add_box(Vector3(0.0, CEIL_H + 0.25, 0.0), Vector3(86.0, 0.5, 58.0), "ceiling_plaster", Vector3(0.14, 0.14, 0.14), true)
	for tx: float in [-32.0, -16.0, 0.0, 16.0, 32.0]:
		add_box(Vector3(tx, CEIL_H - 0.35, 0.0), Vector3(0.65, 0.70, 56.0), "metal_rust", Vector3(0.3, 0.3, 0.3), false)

	# 2. Exterior Terminal Shell Walls
	# South, West, and East solid Soviet marble terminal walls
	add_box(Vector3(0.0, CEIL_H * 0.5, 28.0), Vector3(85.0, CEIL_H, 0.6), "airport_marble", Vector3(0.20, 0.20, 0.20), true)
	add_box(Vector3(-42.0, CEIL_H * 0.5, 0.0), Vector3(0.6, CEIL_H, 57.0), "airport_marble", Vector3(0.20, 0.20, 0.20), true)
	add_box(Vector3(42.0, CEIL_H * 0.5, 0.0), Vector3(0.6, CEIL_H, 57.0), "airport_marble", Vector3(0.20, 0.20, 0.20), true)

	# North Panoramic Glass Terminal Wall (z = -28) overlooking the Dusk Tarmac & Airliner!
	add_box(Vector3(0.0, 0.65, -28.0), Vector3(85.0, 1.3, 0.5), "airport_marble", Vector3(0.25, 0.25, 0.25), true)
	add_box(Vector3(0.0, 4.4, -28.0), Vector3(84.0, 6.2, 0.2), "glass_terminal", Vector3.ONE, true)
	for mx: int in range(-36, 37, 8):
		add_box(Vector3(float(mx), 4.0, -27.9), Vector3(0.45, 8.0, 0.55), "gun_metal", Vector3.ONE, false)

	# Outside Tarmac & Iconic Low-Poly Soviet Airliner (Tupolev Tu-154 silhouette) beyond the North glass!
	_build_tarmac_scenery()

	# 3. Structural Terminal Columns (provide vertical cover & scale throughout)
	for cx: float in [-28.0, -14.0, 0.0, 14.0, 28.0]:
		for cz: float in [-14.0, 0.0, 14.0]:
			add_box(Vector3(cx, CEIL_H * 0.5, cz), Vector3(1.25, CEIL_H, 1.25), "airport_marble", Vector3(0.4, 0.4, 0.4), true)

	# 4. SOUTH WING (z: +12 .. +28): Departure Hall, Check-In Desks, Giant Departure Board & Security!
	# Giant Soviet Departure Flight Board (Tablo) mounted on South wall
	add_box(Vector3(0.0, 4.8, 27.5), Vector3(18.0, 3.8, 0.35), "departure_board", Vector3(1.0, 1.0, 1.0), false)
	add_box(Vector3(-24.0, 5.2, 27.5), Vector3(8.0, 1.6, 0.30), "airport_sign_blue", Vector3.ONE, false)
	add_box(Vector3(24.0, 5.2, 27.5), Vector3(8.0, 1.6, 0.30), "airport_sign_blue", Vector3.ONE, false)

	# 3 Islands of Check-In Desks + Luggage Scales + Stacked Suitcases
	_build_checkin_island(Vector3(-22.0, 0.0, 20.5))
	_build_checkin_island(Vector3(0.0, 0.0, 20.5))
	_build_checkin_island(Vector3(22.0, 0.0, 20.5))

	# Security Screening Checkpoint Line along z = +11.5 (creates 4 wide tactical choke lanes!)
	add_box(Vector3(-34.0, 1.8, 11.5), Vector3(15.0, 3.6, 0.45), "airport_marble", Vector3(0.3, 0.3, 0.3), true)
	add_box(Vector3(34.0, 1.8, 11.5), Vector3(15.0, 3.6, 0.45), "airport_marble", Vector3(0.3, 0.3, 0.3), true)
	for sx: float in [-18.0, -6.0, 6.0, 18.0]:
		_build_security_lane(Vector3(sx, 0.0, 11.5))

	# 5. CENTRAL CONCOURSE (z: -10 .. +11): Duty-Free Kiosk / Bufet & Passport Control!
	_build_duty_free_atrium(Vector3(0.0, 0.0, 1.5))
	# Passport Control Booth Row along z = -10.0 (separating Atrium from Boarding Gates with generous gaps)
	for px: float in [-18.0, -8.5, 8.5, 18.0]:
		_build_passport_booth(Vector3(px, 0.0, -10.0))

	# 6. WEST WING (x: -42 .. -16, z: -12 .. +10): Baggage Claim Hall & Customs Pass-Through Office!
	_build_baggage_carousel(Vector3(-25.0, 0.0, 3.5))
	_build_baggage_carousel(Vector3(-25.0, 0.0, -5.5))
	# Pass-through Lost & Found / Customs Office against West wall (open North & South doorways)
	add_wall_with_doorway(Vector3(-34.5, 0.0, -10.0), Vector3(-34.5, 0.0, 8.0), 3.6, 0.30, 0.25, 2.8, 2.6, "hallway_wall")
	add_wall_with_doorway(Vector3(-42.0, 0.0, -10.0), Vector3(-34.5, 0.0, -10.0), 3.6, 0.30, 0.50, 2.6, 2.6, "hallway_wall")
	add_wall_with_doorway(Vector3(-42.0, 0.0, 8.0), Vector3(-34.5, 0.0, 8.0), 3.6, 0.30, 0.50, 2.6, 2.6, "hallway_wall")
	add_crate_stack(Vector3(-38.5, 0.0, -1.0), 14.0)
	add_crate_stack(Vector3(-37.8, 0.0, -5.5), -20.0)

	# 7. EAST WING (x: +16 .. +42, z: -12 .. +10): VIP Lounge, Airport Cafe & Security Office!
	# Pass-through Security Office & VIP Divider Walls
	add_wall_with_doorway(Vector3(33.5, 0.0, -10.0), Vector3(33.5, 0.0, 8.0), 3.6, 0.30, 0.72, 2.8, 2.6, "airport_marble")
	add_wall_with_doorway(Vector3(33.5, 0.0, -10.0), Vector3(42.0, 0.0, -10.0), 3.6, 0.30, 0.50, 2.6, 2.6, "airport_marble")
	add_wall_with_doorway(Vector3(33.5, 0.0, 8.0), Vector3(42.0, 0.0, 8.0), 3.6, 0.30, 0.50, 2.6, 2.6, "airport_marble")
	# VIP Lounge Sofas & Low Marble Dividers + Cafe Bar
	_build_vip_lounge_cluster(Vector3(23.5, 0.0, -4.0))
	_build_cafe_counter(Vector3(23.5, 0.0, 5.2))
	add_box(Vector3(37.8, 0.45, -2.0), Vector3(2.8, 0.90, 1.4), "wood_worn", Vector3.ONE, true)
	add_box(Vector3(37.8, 0.95, -6.2), Vector3(1.2, 1.9, 2.2), "metal_green", Vector3.ONE, true)

	# 8. NORTH WING (z: -28 .. -10): Boarding Gates 1 - 4 & Waiting Lounges!
	for gx: float in [-30.0, -10.0, 10.0, 30.0]:
		_build_boarding_gate(Vector3(gx, 0.0, -23.5))
		_build_seating_row(Vector3(gx, 0.0, -17.0))

	# Luggage carts & baggage stacks scattered across concourses for extra cover
	_build_luggage_pile(Vector3(-10.5, 0.0, 5.0), 15.0)
	_build_luggage_pile(Vector3(10.5, 0.0, 5.0), -18.0)
	_build_luggage_pile(Vector3(-19.5, 0.0, -18.5), 32.0)
	_build_luggage_pile(Vector3(19.5, 0.0, -18.5), -26.0)
	_build_luggage_pile(Vector3(0.0, 0.0, -18.0), 0.0)

	# 9. Terminal Overhead Lighting (cool Soviet terminal fluorescents + warm cafe/atrium accents)
	for lx: float in [-32.0, -16.0, 0.0, 16.0, 32.0]:
		for lz: float in [-20.0, -2.0, 18.0]:
			var col := Color(0.88, 0.94, 0.96) if lz != -2.0 else Color(0.96, 0.90, 0.78)
			add_omni_lamp(Vector3(lx, CEIL_H - 0.7, lz), col, 2.2, 24.0, Vector3(2.2, 0.14, 0.45))


func _build_tarmac_scenery() -> void:
	# Asphalt runway apron visible outside the North glass wall
	add_box(Vector3(0.0, -0.35, -54.0), Vector3(120.0, 0.5, 52.0), "asphalt", Vector3(0.12, 0.12, 0.12), false)
	# Parked Low-Poly Soviet Airliner (white fuselage + blue Aeroflot-style stripe + swept wings + T-tail)
	var plane := Node3D.new()
	plane.position = Vector3(-6.0, 0.0, -48.0)
	plane.rotation.y = deg_to_rad(14.0)
	_geo_root.add_child(plane)
	var hull := TextureFactory.get_material("van_white")
	var metal := TextureFactory.get_material("corrugated_metal")
	var dark := TextureFactory.get_material("glass_dark")
	_add_local_box(plane, Vector3(0.0, 3.6, 0.0), Vector3(3.8, 3.6, 30.0), hull, false)
	_add_local_box(plane, Vector3(0.0, 3.2, 16.5), Vector3(2.8, 2.4, 4.0), hull, false)
	_add_local_box(plane, Vector3(0.0, 3.9, 17.5), Vector3(2.4, 0.9, 1.4), dark, false)
	_add_local_box(plane, Vector3(0.0, 2.8, -1.0), Vector3(32.0, 0.5, 5.2), metal, false)
	_add_local_box(plane, Vector3(0.0, 7.6, -13.5), Vector3(0.6, 5.8, 4.2), hull, false)
	_add_local_box(plane, Vector3(0.0, 10.4, -14.2), Vector3(10.5, 0.4, 2.6), metal, false)
	# Warm apron floodlight on the plane
	add_omni_lamp(Vector3(-4.0, 9.0, -38.0), Color(1.0, 0.84, 0.56), 3.6, 40.0, Vector3.ZERO)


func _build_checkin_island(pos: Vector3) -> void:
	# U-shaped check-in counter + luggage belt + overhead blue sign
	add_box(pos + Vector3(0.0, 0.55, 0.0), Vector3(10.5, 1.1, 1.4), "airport_marble", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(0.0, 1.15, 0.0), Vector3(10.7, 0.14, 1.6), "wood_worn", Vector3.ONE, true)
	add_box(pos + Vector3(-5.0, 0.95, 1.3), Vector3(0.8, 1.9, 2.4), "airport_sign_blue", Vector3.ONE, true)
	add_box(pos + Vector3(5.0, 0.95, 1.3), Vector3(0.8, 1.9, 2.4), "airport_sign_blue", Vector3.ONE, true)
	add_box(pos + Vector3(0.0, 0.42, 2.2), Vector3(8.4, 0.84, 1.2), "conveyor_belt", Vector3(0.4, 0.4, 0.4), true)
	_build_luggage_pile(pos + Vector3(-2.6, 0.0, -2.0), 10.0)
	_build_luggage_pile(pos + Vector3(2.8, 0.0, -2.2), -15.0)


func _build_security_lane(pos: Vector3) -> void:
	# Metal detector arch + X-ray baggage scanner tunnel (full chest cover beside open walkthrough)
	add_box(pos + Vector3(-1.3, 1.25, 0.0), Vector3(0.28, 2.5, 0.95), "gun_metal", Vector3.ONE, true)
	add_box(pos + Vector3(1.3, 1.25, 0.0), Vector3(0.28, 2.5, 0.95), "gun_metal", Vector3.ONE, true)
	add_box(pos + Vector3(0.0, 2.55, 0.0), Vector3(2.9, 0.30, 0.95), "airport_sign_blue", Vector3.ONE, true)
	# X-ray conveyor beside detector
	add_box(pos + Vector3(2.6, 0.65, 0.0), Vector3(1.5, 1.3, 4.4), "conveyor_belt", Vector3(0.5, 0.5, 0.5), true)
	add_box(pos + Vector3(2.6, 1.45, 0.0), Vector3(1.6, 0.85, 1.8), "airport_marble", Vector3(0.5, 0.5, 0.5), true)


func _build_duty_free_atrium(pos: Vector3) -> void:
	# Iconic central Soviet Airport Bufet / Duty-Free island with walk-through passages!
	add_box(pos + Vector3(0.0, 3.7, 0.0), Vector3(14.0, 0.45, 9.0), "airport_sign_blue", Vector3(0.3, 0.3, 0.3), false)
	for cx: float in [-6.4, 6.4]:
		for cz: float in [-4.0, 4.0]:
			add_box(pos + Vector3(cx, 1.85, cz), Vector3(0.45, 3.7, 0.45), "gun_metal", Vector3.ONE, true)
	# Waist-to-chest display counters with central open cross-aisles
	add_box(pos + Vector3(-3.8, 0.65, -3.5), Vector3(4.2, 1.3, 1.0), "wood_worn", Vector3.ONE, true)
	add_box(pos + Vector3(3.8, 0.65, -3.5), Vector3(4.2, 1.3, 1.0), "wood_worn", Vector3.ONE, true)
	add_box(pos + Vector3(-3.8, 0.65, 3.5), Vector3(4.2, 1.3, 1.0), "wood_worn", Vector3.ONE, true)
	add_box(pos + Vector3(3.8, 0.65, 3.5), Vector3(4.2, 1.3, 1.0), "wood_worn", Vector3.ONE, true)
	# Central tall liquor/souvenir display kiosk (full-body cover in dead center of map)
	add_box(pos + Vector3(0.0, 1.2, 0.0), Vector3(3.4, 2.4, 2.4), "airport_marble", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(0.0, 1.7, 1.24), Vector3(2.4, 1.2, 0.08), "soviet_rug", Vector3.ONE, false)


func _build_passport_booth(pos: Vector3) -> void:
	add_box(pos + Vector3(0.0, 0.65, 0.0), Vector3(2.6, 1.3, 2.4), "airport_marble", Vector3(0.5, 0.5, 0.5), true)
	add_box(pos + Vector3(0.0, 1.9, 0.0), Vector3(2.5, 1.2, 2.3), "glass_dark", Vector3.ONE, true)
	add_box(pos + Vector3(0.0, 2.65, 0.0), Vector3(2.8, 0.30, 2.6), "airport_sign_blue", Vector3.ONE, false)


func _build_baggage_carousel(pos: Vector3) -> void:
	# Long oval-style baggage conveyor island with suitcases on top
	add_box(pos + Vector3(0.0, 0.46, 0.0), Vector3(13.5, 0.92, 3.6), "conveyor_belt", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(0.0, 1.2, 0.0), Vector3(9.0, 0.85, 1.3), "corrugated_metal", Vector3(0.5, 0.5, 0.5), true)
	# Suitcases & boxes riding the carousel
	add_box(pos + Vector3(-5.0, 1.22, 1.1), Vector3(1.1, 0.62, 0.75), "car_red", Vector3.ONE, true)
	add_box(pos + Vector3(-1.5, 1.25, -1.1), Vector3(1.3, 0.68, 0.80), "car_blue", Vector3.ONE, true)
	add_box(pos + Vector3(3.4, 1.22, 1.0), Vector3(1.2, 0.62, 0.80), "wood_worn", Vector3.ONE, true)
	add_box(pos + Vector3(5.6, 1.24, -0.8), Vector3(1.1, 0.66, 0.78), "playground_yellow", Vector3.ONE, true)


func _build_vip_lounge_cluster(pos: Vector3) -> void:
	var sofa := TextureFactory.make_solid_material(Color(0.44, 0.16, 0.16), 0.85, 0.0)
	add_box(pos + Vector3(0.0, 0.85, -3.5), Vector3(8.5, 1.7, 0.42), "airport_marble", Vector3(0.4, 0.4, 0.4), true)
	add_box_mat(pos + Vector3(-2.4, 0.45, 0.0), Vector3(2.8, 0.90, 1.1), sofa, true)
	add_box_mat(pos + Vector3(2.4, 0.45, 0.0), Vector3(2.8, 0.90, 1.1), sofa, true)
	add_box(pos + Vector3(0.0, 0.35, 1.6), Vector3(2.2, 0.70, 1.2), "wood_worn", Vector3.ONE, true)


func _build_cafe_counter(pos: Vector3) -> void:
	add_box(pos + Vector3(0.0, 0.60, 0.0), Vector3(8.8, 1.2, 1.3), "wood_worn", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(-3.2, 1.45, 1.6), Vector3(1.4, 2.1, 1.2), "van_white", Vector3.ONE, true)
	add_box(pos + Vector3(2.8, 0.42, -2.4), Vector3(1.6, 0.84, 1.6), "wood_worn", Vector3.ONE, true)


func _build_boarding_gate(pos: Vector3) -> void:
	add_box(pos + Vector3(0.0, 0.62, 0.0), Vector3(4.6, 1.24, 1.4), "airport_sign_blue", Vector3.ONE, true)
	add_box(pos + Vector3(0.0, 2.5, -0.5), Vector3(3.8, 1.1, 0.24), "departure_board", Vector3.ONE, false)


func _build_seating_row(pos: Vector3) -> void:
	var seat := TextureFactory.make_solid_material(Color(0.22, 0.28, 0.38), 0.78, 0.1)
	add_box_mat(pos + Vector3(0.0, 0.38, 0.0), Vector3(7.4, 0.44, 0.85), seat, true)
	add_box_mat(pos + Vector3(0.0, 0.78, -0.34), Vector3(7.4, 0.56, 0.16), seat, true)


func _build_luggage_pile(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)
	var r := TextureFactory.get_material("car_red")
	var b := TextureFactory.get_material("car_blue")
	var w := TextureFactory.get_material("wood_worn")
	_add_local_box(root, Vector3(-0.55, 0.48, 0.0), Vector3(1.15, 0.96, 1.3), b, true)
	_add_local_box(root, Vector3(0.58, 0.44, 0.15), Vector3(1.1, 0.88, 1.1), r, true)
	_add_local_box(root, Vector3(0.0, 1.28, 0.05), Vector3(1.0, 0.72, 0.95), w, true)


func _define_spawns_and_nav() -> void:
	# TDM: Russian Cops breach from South Departure/Check-In Hall; Gopniks hold North Boarding Gates
	cop_spawns = [
		make_spawn(Vector3(-30.0, 0.2, 24.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-10.0, 0.2, 24.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(10.0, 0.2, 24.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(30.0, 0.2, 24.5), Vector3(0.0, 0.2, 0.0)),
	]
	gopnik_spawns = [
		make_spawn(Vector3(-30.0, 0.2, -20.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-10.0, 0.2, -20.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(10.0, 0.2, -20.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(30.0, 0.2, -20.5), Vector3(0.0, 0.2, 0.0)),
	]

	ffa_spawns = [
		make_spawn(Vector3(-34.0, 0.2, 24.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(0.0, 0.2, 25.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(34.0, 0.2, 24.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(38.0, 0.2, 3.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(36.0, 0.2, -22.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(12.0, 0.2, -24.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-12.0, 0.2, -24.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-36.0, 0.2, -22.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-38.0, 0.2, 3.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-14.0, 0.2, -2.0), Vector3(0.0, 0.2, 0.0)),
	]

	# Scaled pickups for the 2x-size terminal (12 weapon spots, 8 consumable spots)
	weapon_spawn_points = [
		Vector3(0.0, 0.2, -4.5),      # North of Duty-Free Atrium
		Vector3(0.0, 0.2, 7.5),       # South of Duty-Free Atrium
		Vector3(-25.0, 0.2, -1.0),    # Between Baggage Claim carousels
		Vector3(-38.5, 0.2, 3.0),     # Inside Customs Office
		Vector3(24.0, 0.2, 0.5),      # VIP Lounge / Cafe aisle
		Vector3(38.0, 0.2, 2.5),      # Inside East Security Office
		Vector3(-20.0, 0.2, -14.0),   # West Boarding Concourse
		Vector3(20.0, 0.2, -14.0),    # East Boarding Concourse
		Vector3(-12.0, 0.2, 16.5),    # West Departure Hall
		Vector3(12.0, 0.2, 16.5),     # East Departure Hall
		Vector3(-35.0, 0.2, -22.0),   # Gate 1 corner
		Vector3(35.0, 0.2, -22.0),    # Gate 4 corner
	]

	consumable_spawn_points = [
		Vector3(23.5, 0.2, 2.8),      # Airport Cafe (Vodka/Cigs!)
		Vector3(-5.0, 0.2, 1.5),      # Duty-Free Bufet West
		Vector3(5.0, 0.2, 1.5),       # Duty-Free Bufet East
		Vector3(-38.0, 0.2, -7.0),    # Customs break room
		Vector3(38.0, 0.2, -7.5),     # Security break room
		Vector3(0.0, 0.2, -22.0),     # Central Boarding Gates
		Vector3(-22.0, 0.2, 16.5),    # South-West Check-In
		Vector3(22.0, 0.2, 16.5),     # South-East Check-In
	]

	# Comprehensive AStar3D Waypoint Grid spanning all 5 Terminal Zones
	# Row S (Departure Hall z = 16.5)
	var s0 := add_waypoint(Vector3(-32.0, 0.2, 16.5))
	var s1 := add_waypoint(Vector3(-18.0, 0.2, 16.5))
	var s2 := add_waypoint(Vector3(-6.0, 0.2, 16.5))
	var s3 := add_waypoint(Vector3(6.0, 0.2, 16.5))
	var s4 := add_waypoint(Vector3(18.0, 0.2, 16.5))
	var s5 := add_waypoint(Vector3(32.0, 0.2, 16.5))
	connect_waypoints(s0, s1)
	connect_waypoints(s1, s2)
	connect_waypoints(s2, s3)
	connect_waypoints(s3, s4)
	connect_waypoints(s4, s5)

	# Row Sec (Through Security Lanes z = 11.5)
	var sec1 := add_waypoint(Vector3(-18.0, 0.2, 11.5))
	var sec2 := add_waypoint(Vector3(-6.0, 0.2, 11.5))
	var sec3 := add_waypoint(Vector3(6.0, 0.2, 11.5))
	var sec4 := add_waypoint(Vector3(18.0, 0.2, 11.5))
	connect_waypoints(s1, sec1)
	connect_waypoints(s2, sec2)
	connect_waypoints(s3, sec3)
	connect_waypoints(s4, sec4)

	# Row Mid-South (z = 7.5)
	var ms0 := add_waypoint(Vector3(-38.0, 0.2, 9.5))
	var ms1 := add_waypoint(Vector3(-18.0, 0.2, 7.5))
	var ms2 := add_waypoint(Vector3(-6.0, 0.2, 7.5))
	var ms3 := add_waypoint(Vector3(6.0, 0.2, 7.5))
	var ms4 := add_waypoint(Vector3(18.0, 0.2, 7.5))
	var ms5 := add_waypoint(Vector3(38.0, 0.2, 9.5))
	connect_waypoints(sec1, ms1)
	connect_waypoints(sec2, ms2)
	connect_waypoints(sec3, ms3)
	connect_waypoints(sec4, ms4)
	connect_waypoints(ms0, ms1)
	connect_waypoints(ms1, ms2)
	connect_waypoints(ms2, ms3)
	connect_waypoints(ms3, ms4)
	connect_waypoints(ms4, ms5)

	# Row Center (z = -1.0: Customs, Baggage Claim, Atrium flanks, VIP, Security Office)
	var m0 := add_waypoint(Vector3(-38.0, 0.2, -1.0))
	var m1 := add_waypoint(Vector3(-25.0, 0.2, -1.0))
	var m2 := add_waypoint(Vector3(-11.0, 0.2, -1.0))
	var m3 := add_waypoint(Vector3(11.0, 0.2, -1.0))
	var m4 := add_waypoint(Vector3(24.0, 0.2, -1.0))
	var m5 := add_waypoint(Vector3(38.0, 0.2, -1.0))
	connect_waypoints(ms0, m0)
	connect_waypoints(ms1, m1)
	connect_waypoints(ms1, m2)
	connect_waypoints(ms2, m2)
	connect_waypoints(ms3, m3)
	connect_waypoints(ms4, m3)
	connect_waypoints(ms4, m4)
	connect_waypoints(ms5, m5)
	connect_waypoints(m1, m2)
	connect_waypoints(m3, m4)

	# Row Passport (z = -10.0 gaps)
	var p0 := add_waypoint(Vector3(-38.0, 0.2, -10.5))
	var p1 := add_waypoint(Vector3(-25.0, 0.2, -10.5))
	var p2 := add_waypoint(Vector3(-13.0, 0.2, -10.5))
	var p3 := add_waypoint(Vector3(0.0, 0.2, -10.5))
	var p4 := add_waypoint(Vector3(13.0, 0.2, -10.5))
	var p5 := add_waypoint(Vector3(25.0, 0.2, -10.5))
	var p6 := add_waypoint(Vector3(38.0, 0.2, -10.5))
	connect_waypoints(m0, p0)
	connect_waypoints(m1, p1)
	connect_waypoints(m2, p2)
	connect_waypoints(m2, p3)
	connect_waypoints(m3, p3)
	connect_waypoints(m3, p4)
	connect_waypoints(m4, p5)
	connect_waypoints(m5, p6)
	connect_waypoints(p0, p1)
	connect_waypoints(p1, p2)
	connect_waypoints(p2, p3)
	connect_waypoints(p3, p4)
	connect_waypoints(p4, p5)
	connect_waypoints(p5, p6)

	# Row North (Boarding Gates Concourse z = -20.5)
	var n0 := add_waypoint(Vector3(-34.0, 0.2, -20.5))
	var n1 := add_waypoint(Vector3(-20.0, 0.2, -20.5))
	var n2 := add_waypoint(Vector3(0.0, 0.2, -20.5))
	var n3 := add_waypoint(Vector3(20.0, 0.2, -20.5))
	var n4 := add_waypoint(Vector3(34.0, 0.2, -20.5))
	connect_waypoints(p0, n0)
	connect_waypoints(p1, n1)
	connect_waypoints(p2, n1)
	connect_waypoints(p3, n2)
	connect_waypoints(p4, n3)
	connect_waypoints(p5, n3)
	connect_waypoints(p6, n4)
	connect_waypoints(n0, n1)
	connect_waypoints(n1, n2)
	connect_waypoints(n2, n3)
	connect_waypoints(n3, n4)
