class_name MapApartments
extends MapBase
## Map 2: "Khrushchevka" (Inside a Soviet Apartment Building)
## One-story interior (36m x 28m) featuring a central Soviet hallway and 4
## interconnected apartments with adjoining pass-through rooms (prokhodnyye):
## Foyer/Kitchen -> Pass-Through Living Room (Zal) -> Adjoining Bedroom -> Next Flat.
## Zero dead-ends, tight CQB sightlines, Soviet wall rugs, sofas, cabinets, and flickering hallway lighting.

const WALL_H: float = 3.2
const WALL_T: float = 0.28
const DOOR_W: float = 2.2
const DOOR_H: float = 2.45


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.09, 0.11)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.40, 0.39, 0.36)
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_light_color = Color(0.18, 0.18, 0.17)
	env.fog_density = 0.018

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)


func _build_map_geometry() -> void:
	# 1. Floors & Ceiling (36m wide: x in [-18, 18], 28m deep: z in [-14, 14])
	# Central hallway checkered linoleum (z in [-2, 2])
	add_box(Vector3(0.0, -0.15, 0.0), Vector3(36.4, 0.3, 4.2), "linoleum", Vector3(0.45, 0.45, 0.45), true)
	# North & South apartment wooden parquet floors
	add_box(Vector3(0.0, -0.15, -8.0), Vector3(36.4, 0.3, 12.2), "parquet", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(0.0, -0.15, 8.0), Vector3(36.4, 0.3, 12.2), "parquet", Vector3(0.4, 0.4, 0.4), true)
	# Kitchen linoleum overlays in the 4 outer kitchen zones
	add_box(Vector3(-14.5, 0.01, -8.0), Vector3(6.8, 0.02, 11.6), "linoleum", Vector3(0.45, 0.45, 0.45), false)
	add_box(Vector3(14.5, 0.01, -8.0), Vector3(6.8, 0.02, 11.6), "linoleum", Vector3(0.45, 0.45, 0.45), false)
	add_box(Vector3(-14.5, 0.01, 8.0), Vector3(6.8, 0.02, 11.6), "linoleum", Vector3(0.45, 0.45, 0.45), false)
	add_box(Vector3(14.5, 0.01, 8.0), Vector3(6.8, 0.02, 11.6), "linoleum", Vector3(0.45, 0.45, 0.45), false)

	# Full ceiling slab
	add_box(Vector3(0.0, WALL_H + 0.15, 0.0), Vector3(36.6, 0.3, 28.6), "ceiling_plaster", Vector3(0.25, 0.25, 0.25), true)

	# 2. Exterior perimeter walls
	add_box(Vector3(0.0, WALL_H * 0.5, -14.0), Vector3(36.4, WALL_H, WALL_T), "wallpaper_floral", Vector3(0.35, 0.35, 0.35), true)
	add_box(Vector3(0.0, WALL_H * 0.5, 14.0), Vector3(36.4, WALL_H, WALL_T), "wallpaper_blue", Vector3(0.35, 0.35, 0.35), true)
	add_box(Vector3(-18.0, WALL_H * 0.5, 0.0), Vector3(WALL_T, WALL_H, 28.4), "hallway_wall", Vector3(0.35, 0.35, 0.35), true)
	add_box(Vector3(18.0, WALL_H * 0.5, 0.0), Vector3(WALL_T, WALL_H, 28.4), "hallway_wall", Vector3(0.35, 0.35, 0.35), true)

	# Exterior barred dusk windows along North & South walls
	for wx: float in [-14.0, -7.5, -2.5, 2.5, 7.5, 14.0]:
		add_box(Vector3(wx, 1.75, -13.84), Vector3(2.2, 1.5, 0.08), "glass_dark", Vector3.ONE, false)
		add_box(Vector3(wx, 1.75, 13.84), Vector3(2.2, 1.5, 0.08), "glass_dark", Vector3.ONE, false)

	# 3. Central Hallway Walls (z = -2.0 and z = +2.0) with 4 apartment doors on each side!
	# North Hallway Wall (4 clean doorways: x = -14.25, -7.2, +7.2, +14.25)
	add_wall_with_doorway(Vector3(-18.0, 0.0, -2.0), Vector3(-10.5, 0.0, -2.0), WALL_H, WALL_T, 0.50, DOOR_W, DOOR_H, "hallway_wall")
	add_wall_with_doorway(Vector3(-10.5, 0.0, -2.0), Vector3(0.0, 0.0, -2.0), WALL_H, WALL_T, 0.314, DOOR_W, DOOR_H, "hallway_wall")
	add_wall_with_doorway(Vector3(0.0, 0.0, -2.0), Vector3(10.5, 0.0, -2.0), WALL_H, WALL_T, 0.686, DOOR_W, DOOR_H, "hallway_wall")
	add_wall_with_doorway(Vector3(10.5, 0.0, -2.0), Vector3(18.0, 0.0, -2.0), WALL_H, WALL_T, 0.50, DOOR_W, DOOR_H, "hallway_wall")

	# South Hallway Wall (4 clean doorways: x = -14.25, -7.2, +7.2, +14.25)
	add_wall_with_doorway(Vector3(-18.0, 0.0, 2.0), Vector3(-10.5, 0.0, 2.0), WALL_H, WALL_T, 0.50, DOOR_W, DOOR_H, "hallway_wall")
	add_wall_with_doorway(Vector3(-10.5, 0.0, 2.0), Vector3(0.0, 0.0, 2.0), WALL_H, WALL_T, 0.314, DOOR_W, DOOR_H, "hallway_wall")
	add_wall_with_doorway(Vector3(0.0, 0.0, 2.0), Vector3(10.5, 0.0, 2.0), WALL_H, WALL_T, 0.686, DOOR_W, DOOR_H, "hallway_wall")
	add_wall_with_doorway(Vector3(10.5, 0.0, 2.0), Vector3(18.0, 0.0, 2.0), WALL_H, WALL_T, 0.50, DOOR_W, DOOR_H, "hallway_wall")

	# 4. Internal Apartment Partitions -> Adjoining Pass-Through Rooms (Prokhodnyye)!
	# NORTH SIDE (z: -14 .. -2):
	# Apt 12 Kitchen/Foyer (-18..-10.5) -> Pass-through Living Room (-10.5..-4.5) -> Adjoining Bedroom (-4.5..0)
	add_wall_with_doorway(Vector3(-10.5, 0.0, -14.0), Vector3(-10.5, 0.0, -2.0), WALL_H, WALL_T, 0.58, DOOR_W, DOOR_H, "kitchen_tile")
	add_wall_with_doorway(Vector3(-4.5, 0.0, -14.0), Vector3(-4.5, 0.0, -2.0), WALL_H, WALL_T, 0.32, DOOR_W, DOOR_H, "wallpaper_floral")
	# Adjoining wall between Apt 12 & Apt 13 (x = 0) with pass-through doorway!
	add_wall_with_doorway(Vector3(0.0, 0.0, -14.0), Vector3(0.0, 0.0, -2.0), WALL_H, WALL_T, 0.28, DOOR_W + 0.3, DOOR_H, "wallpaper_blue")
	# Apt 13 Adjoining Bedroom (0..4.5) -> Pass-through Living Room (4.5..10.5) -> Kitchen/Foyer (10.5..18)
	add_wall_with_doorway(Vector3(4.5, 0.0, -14.0), Vector3(4.5, 0.0, -2.0), WALL_H, WALL_T, 0.65, DOOR_W, DOOR_H, "wallpaper_green")
	add_wall_with_doorway(Vector3(10.5, 0.0, -14.0), Vector3(10.5, 0.0, -2.0), WALL_H, WALL_T, 0.42, DOOR_W, DOOR_H, "kitchen_tile")

	# SOUTH SIDE (z: +2 .. +14):
	# Apt 14 Kitchen/Foyer (-18..-10.5) -> Pass-through Living Room (-10.5..-4.5) -> Adjoining Room (-4.5..0)
	add_wall_with_doorway(Vector3(-10.5, 0.0, 2.0), Vector3(-10.5, 0.0, 14.0), WALL_H, WALL_T, 0.45, DOOR_W, DOOR_H, "kitchen_tile")
	add_wall_with_doorway(Vector3(-4.5, 0.0, 2.0), Vector3(-4.5, 0.0, 14.0), WALL_H, WALL_T, 0.70, DOOR_W, DOOR_H, "wallpaper_green")
	# Adjoining wall between Apt 14 & Apt 15 (x = 0) with pass-through doorway!
	add_wall_with_doorway(Vector3(0.0, 0.0, 2.0), Vector3(0.0, 0.0, 14.0), WALL_H, WALL_T, 0.72, DOOR_W + 0.3, DOOR_H, "wallpaper_floral")
	# Apt 15 Adjoining Room (0..4.5) -> Pass-through Living Room (4.5..10.5) -> Kitchen/Foyer (10.5..18)
	add_wall_with_doorway(Vector3(4.5, 0.0, 2.0), Vector3(4.5, 0.0, 14.0), WALL_H, WALL_T, 0.35, DOOR_W, DOOR_H, "wallpaper_blue")
	add_wall_with_doorway(Vector3(10.5, 0.0, 2.0), Vector3(10.5, 0.0, 14.0), WALL_H, WALL_T, 0.58, DOOR_W, DOOR_H, "kitchen_tile")

	# 5. Authentic Soviet Furniture & Tactical Cover Props
	# Hallway cover: concrete elevator/stair pillars aligned away from doorways
	add_box(Vector3(-10.5, 0.60, 0.0), Vector3(1.0, 1.20, 1.0), "concrete_panel", Vector3(0.5, 0.5, 0.5), true)
	add_box(Vector3(0.0, 0.72, 0.0), Vector3(1.3, 1.44, 1.0), "concrete_panel", Vector3(0.5, 0.5, 0.5), true)
	add_box(Vector3(10.5, 0.60, 0.0), Vector3(1.0, 1.20, 1.0), "concrete_panel", Vector3(0.5, 0.5, 0.5), true)
	# Mailboxes at West & East hallway ends
	add_box(Vector3(-17.7, 1.45, 0.0), Vector3(0.24, 1.0, 2.2), "metal_green", Vector3.ONE, false)
	add_box(Vector3(17.7, 1.45, 0.0), Vector3(0.24, 1.0, 2.2), "metal_green", Vector3.ONE, false)

	# Apt 12 (NW) Furniture: Kitchen table + fridge, Living room Soviet rug + sofa + cabinet
	_add_kitchen_set(Vector3(-14.5, 0.0, -11.5), 0.0)
	_add_living_room_set(Vector3(-7.5, 0.0, -12.6), 0.0)
	add_box(Vector3(-2.2, 0.45, -12.4), Vector3(2.2, 0.90, 1.4), "wood_worn", Vector3.ONE, true)

	# Apt 13 (NE) Furniture
	_add_kitchen_set(Vector3(14.5, 0.0, -11.5), 0.0)
	_add_living_room_set(Vector3(7.5, 0.0, -12.6), 0.0)
	add_box(Vector3(2.2, 0.45, -6.2), Vector3(1.5, 0.90, 2.0), "wood_worn", Vector3.ONE, true)

	# Apt 14 (SW) Furniture
	_add_kitchen_set(Vector3(-14.5, 0.0, 11.5), 180.0)
	_add_living_room_set(Vector3(-7.5, 0.0, 12.6), 180.0)
	add_box(Vector3(-2.2, 0.45, 5.2), Vector3(1.5, 0.90, 2.0), "wood_worn", Vector3.ONE, true)

	# Apt 15 (SE) Furniture
	_add_kitchen_set(Vector3(14.5, 0.0, 11.5), 180.0)
	_add_living_room_set(Vector3(7.5, 0.0, 12.6), 180.0)
	add_box(Vector3(2.2, 0.45, 12.4), Vector3(2.2, 0.90, 1.4), "wood_worn", Vector3.ONE, true)

	# 6. Lighting: Cool greenish-white fluorescent corridor + warm dim apartment bulbs
	for hx: float in [-14.0, -5.0, 5.0, 14.0]:
		add_omni_lamp(Vector3(hx, 2.95, 0.0), Color(0.84, 0.95, 0.88), 1.65, 11.5, Vector3(1.2, 0.08, 0.22))

	var room_lights: Array[Vector3] = [
		Vector3(-14.2, 2.85, -8.0), Vector3(-7.5, 2.85, -8.0), Vector3(-2.2, 2.85, -8.0),
		Vector3(2.2, 2.85, -8.0), Vector3(7.5, 2.85, -8.0), Vector3(14.2, 2.85, -8.0),
		Vector3(-14.2, 2.85, 8.0), Vector3(-7.5, 2.85, 8.0), Vector3(-2.2, 2.85, 8.0),
		Vector3(2.2, 2.85, 8.0), Vector3(7.5, 2.85, 8.0), Vector3(14.2, 2.85, 8.0),
	]
	for lp: Vector3 in room_lights:
		add_omni_lamp(lp, Color(1.0, 0.83, 0.56), 1.35, 10.5, Vector3(0.28, 0.14, 0.28))


func _add_kitchen_set(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)

	var fridge_mat := TextureFactory.make_solid_material(Color(0.82, 0.84, 0.80), 0.42, 0.15)
	var wood := TextureFactory.get_material("wood_worn")
	var stove := TextureFactory.make_solid_material(Color(0.76, 0.75, 0.72), 0.5, 0.2)

	# Tall vintage ZIL refrigerator (corner cover) + stove counter + small kitchen table
	_add_local_box(root, Vector3(-2.4, 0.95, -1.6), Vector3(0.95, 1.9, 0.95), fridge_mat, true)
	_add_local_box(root, Vector3(-0.7, 0.45, -1.7), Vector3(1.6, 0.90, 0.85), stove, true)
	_add_local_box(root, Vector3(1.4, 0.42, 0.8), Vector3(1.5, 0.84, 1.0), wood, true)


func _add_living_room_set(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)

	var sofa_mat := TextureFactory.make_solid_material(Color(0.46, 0.24, 0.18), 0.9, 0.0)
	var rug_mat := TextureFactory.get_material("soviet_rug")
	var wood := TextureFactory.get_material("wood_worn")

	# Iconic Soviet hanging wall carpet (Kover) above sofa!
	_add_local_box(root, Vector3(0.0, 1.85, -1.20), Vector3(2.8, 1.55, 0.05), rug_mat, false)
	# Sofa against wall (crouch cover)
	_add_local_box(root, Vector3(0.0, 0.36, -0.75), Vector3(2.4, 0.72, 0.95), sofa_mat, true)
	_add_local_box(root, Vector3(0.0, 0.72, -1.12), Vector3(2.4, 0.56, 0.22), sofa_mat, true)
	# Coffee table in front
	_add_local_box(root, Vector3(0.0, 0.30, 1.3), Vector3(1.3, 0.58, 0.8), wood, true)


func _define_spawns_and_nav() -> void:
	# TDM Spawns: Russian Cops breach from West Flats/Landing; Gopniks defend from East Flats/Landing
	cop_spawns = [
		make_spawn(Vector3(-16.0, 0.2, 0.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-14.5, 0.2, -5.0), Vector3(0.0, 0.2, -5.0)),
		make_spawn(Vector3(-14.5, 0.2, 5.0), Vector3(0.0, 0.2, 5.0)),
		make_spawn(Vector3(-12.5, 0.2, 0.0), Vector3(0.0, 0.2, 0.0)),
	]
	gopnik_spawns = [
		make_spawn(Vector3(16.0, 0.2, 0.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(14.5, 0.2, -5.0), Vector3(0.0, 0.2, -5.0)),
		make_spawn(Vector3(14.5, 0.2, 5.0), Vector3(0.0, 0.2, 5.0)),
		make_spawn(Vector3(12.5, 0.2, 0.0), Vector3(0.0, 0.2, 0.0)),
	]

	# FFA Spawns: 8 spread across all 4 apartments & hallway ends
	ffa_spawns = [
		make_spawn(Vector3(-15.5, 0.2, -6.5), Vector3(-7.0, 0.2, -6.5)),
		make_spawn(Vector3(-7.5, 0.2, -7.5), Vector3(0.0, 0.2, -7.5)),
		make_spawn(Vector3(7.5, 0.2, -7.5), Vector3(0.0, 0.2, -7.5)),
		make_spawn(Vector3(15.5, 0.2, -6.5), Vector3(7.0, 0.2, -6.5)),
		make_spawn(Vector3(15.5, 0.2, 6.5), Vector3(7.0, 0.2, 6.5)),
		make_spawn(Vector3(7.5, 0.2, 7.5), Vector3(0.0, 0.2, 7.5)),
		make_spawn(Vector3(-7.5, 0.2, 7.5), Vector3(0.0, 0.2, 7.5)),
		make_spawn(Vector3(-15.5, 0.2, 6.5), Vector3(-7.0, 0.2, 6.5)),
	]

	# Random Weapon Pickup Spawn Points (8 high-flow interior spots)
	weapon_spawn_points = [
		Vector3(-3.5, 0.2, 0.0),      # Hallway west-center
		Vector3(3.5, 0.2, 0.0),       # Hallway east-center
		Vector3(-7.5, 0.2, -8.0),     # Apt 12 living room
		Vector3(7.5, 0.2, -8.0),      # Apt 13 living room
		Vector3(-7.5, 0.2, 8.0),      # Apt 14 living room
		Vector3(7.5, 0.2, 8.0),       # Apt 15 living room
		Vector3(-2.2, 0.2, -10.0),    # North adjoining bedroom
		Vector3(2.2, 0.2, 10.0),      # South adjoining bedroom
	]

	# Random Consumable (Cigarettes & Vodka) Spawn Points (6 kitchen/room spots)
	consumable_spawn_points = [
		Vector3(-14.2, 0.2, -8.2),    # Apt 12 kitchen
		Vector3(14.2, 0.2, -8.2),     # Apt 13 kitchen
		Vector3(-14.2, 0.2, 8.2),     # Apt 14 kitchen
		Vector3(14.2, 0.2, 8.2),      # Apt 15 kitchen
		Vector3(2.2, 0.2, -10.5),     # Apt 13 adjoining room
		Vector3(-2.2, 0.2, 10.5),     # Apt 14 adjoining room
	]

	# Precise AStar3D Waypoint Graph threaded directly through every doorway!
	# Central hallway spine (z = 0)
	var h0 := add_waypoint(Vector3(-14.25, 0.2, 0.0))
	var h1 := add_waypoint(Vector3(-7.2, 0.2, 0.0))
	var h2 := add_waypoint(Vector3(-3.0, 0.2, 0.0))
	var h3 := add_waypoint(Vector3(3.0, 0.2, 0.0))
	var h4 := add_waypoint(Vector3(7.2, 0.2, 0.0))
	var h5 := add_waypoint(Vector3(14.25, 0.2, 0.0))
	connect_waypoints(h0, h1)
	connect_waypoints(h1, h2)
	connect_waypoints(h2, h3)
	connect_waypoints(h3, h4)
	connect_waypoints(h4, h5)

	# North Apartments (Apt 12 & Apt 13)
	var n_k1 := add_waypoint(Vector3(-14.25, 0.2, -6.5))
	var n_d_k1_l1 := add_waypoint(Vector3(-10.5, 0.2, -7.0))
	var n_l1 := add_waypoint(Vector3(-7.5, 0.2, -7.5))
	var n_l1_hall := add_waypoint(Vector3(-7.2, 0.2, -3.5))
	var n_d_l1_b1 := add_waypoint(Vector3(-4.5, 0.2, -10.1))
	var n_b1 := add_waypoint(Vector3(-2.2, 0.2, -10.2))
	var n_d_mid := add_waypoint(Vector3(0.0, 0.2, -10.6))
	var n_b2 := add_waypoint(Vector3(2.2, 0.2, -9.8))
	var n_d_b2_l2 := add_waypoint(Vector3(4.5, 0.2, -6.2))
	var n_l2 := add_waypoint(Vector3(7.5, 0.2, -7.5))
	var n_l2_hall := add_waypoint(Vector3(7.2, 0.2, -3.5))
	var n_d_l2_k2 := add_waypoint(Vector3(10.5, 0.2, -8.9))
	var n_k2 := add_waypoint(Vector3(14.25, 0.2, -6.5))

	# North doorway links
	connect_waypoints(h0, n_k1)          # Apt 12 kitchen hallway door
	connect_waypoints(n_k1, n_d_k1_l1)
	connect_waypoints(n_d_k1_l1, n_l1)
	connect_waypoints(n_l1, n_l1_hall)
	connect_waypoints(n_l1_hall, h1)     # Apt 12 living room hallway door
	connect_waypoints(n_l1, n_d_l1_b1)
	connect_waypoints(n_d_l1_b1, n_b1)
	connect_waypoints(n_b1, n_d_mid)     # Prokhodnaya link Apt 12 <-> Apt 13!
	connect_waypoints(n_d_mid, n_b2)
	connect_waypoints(n_b2, n_d_b2_l2)
	connect_waypoints(n_d_b2_l2, n_l2)
	connect_waypoints(n_l2, n_l2_hall)
	connect_waypoints(n_l2_hall, h4)     # Apt 13 living room hallway door
	connect_waypoints(n_l2, n_d_l2_k2)
	connect_waypoints(n_d_l2_k2, n_k2)
	connect_waypoints(n_k2, h5)          # Apt 13 kitchen hallway door

	# South Apartments (Apt 14 & Apt 15)
	var s_k1 := add_waypoint(Vector3(-14.25, 0.2, 6.5))
	var s_d_k1_l1 := add_waypoint(Vector3(-10.5, 0.2, 7.4))
	var s_l1 := add_waypoint(Vector3(-7.5, 0.2, 7.5))
	var s_l1_hall := add_waypoint(Vector3(-7.2, 0.2, 3.5))
	var s_d_l1_b1 := add_waypoint(Vector3(-4.5, 0.2, 10.4))
	var s_b1 := add_waypoint(Vector3(-2.2, 0.2, 10.4))
	var s_d_mid := add_waypoint(Vector3(0.0, 0.2, 10.6))
	var s_b2 := add_waypoint(Vector3(2.2, 0.2, 9.5))
	var s_d_b2_l2 := add_waypoint(Vector3(4.5, 0.2, 6.2))
	var s_l2 := add_waypoint(Vector3(7.5, 0.2, 7.5))
	var s_l2_hall := add_waypoint(Vector3(7.2, 0.2, 3.5))
	var s_d_l2_k2 := add_waypoint(Vector3(10.5, 0.2, 8.9))
	var s_k2 := add_waypoint(Vector3(14.25, 0.2, 6.5))

	# South doorway links
	connect_waypoints(h0, s_k1)          # Apt 14 kitchen hallway door
	connect_waypoints(s_k1, s_d_k1_l1)
	connect_waypoints(s_d_k1_l1, s_l1)
	connect_waypoints(s_l1, s_l1_hall)
	connect_waypoints(s_l1_hall, h1)     # Apt 14 living room hallway door
	connect_waypoints(s_l1, s_d_l1_b1)
	connect_waypoints(s_d_l1_b1, s_b1)
	connect_waypoints(s_b1, s_d_mid)     # Prokhodnaya link Apt 14 <-> Apt 15!
	connect_waypoints(s_d_mid, s_b2)
	connect_waypoints(s_b2, s_d_b2_l2)
	connect_waypoints(s_d_b2_l2, s_l2)
	connect_waypoints(s_l2, s_l2_hall)
	connect_waypoints(s_l2_hall, h4)     # Apt 15 living room hallway door
	connect_waypoints(s_l2, s_d_l2_k2)
	connect_waypoints(s_d_l2_k2, s_k2)
	connect_waypoints(s_k2, h5)          # Apt 15 kitchen hallway door
