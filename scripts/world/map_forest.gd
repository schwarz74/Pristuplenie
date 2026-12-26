class_name MapForest
extends MapBase
## Map 3: "Les" (Russian Taiga Forest)
## A moody 56x56m autumn birch & pine forest enclosed by a Soviet perimeter fence
## and dense woodland edge. Features an abandoned hunting cabin (izbushka), a
## walkable wooden ranger lookout tower, a muddy logging road with a wrecked
## Soviet forestry truck, stacked timber logs, mossy boulders, and a campfire clearing.


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.27, 0.28)
	sky_mat.sky_horizon_color = Color(0.45, 0.48, 0.44)
	sky_mat.ground_bottom_color = Color(0.12, 0.14, 0.10)
	sky_mat.ground_horizon_color = Color(0.28, 0.30, 0.25)
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.40, 0.44, 0.38)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.36, 0.40, 0.36)
	env.fog_density = 0.017

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36.0, -28.0, 0.0)
	sun.light_color = Color(0.90, 0.88, 0.78)
	sun.light_energy = 0.90
	sun.shadow_enabled = true
	add_child(sun)


func _build_map_geometry() -> void:
	# 1. Forest floor + curving muddy logging track along East flank
	add_box(Vector3(0.0, -0.25, 0.0), Vector3(64.0, 0.5, 64.0), "forest_floor", Vector3(0.18, 0.18, 0.18), true)
	add_box(Vector3(14.5, 0.02, 0.0), Vector3(6.2, 0.05, 55.0), "mud_road", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(-2.0, 0.02, 10.0), Vector3(8.5, 0.05, 8.5), "dirt_grass", Vector3(0.28, 0.28, 0.28), false)

	# 2. Enclosing Soviet Concrete Slab Forest Perimeter Fence (PO-2 style) + outer tree wall
	add_box(Vector3(0.0, 2.0, -28.5), Vector3(58.0, 4.0, 0.6), "concrete_panel", Vector3(0.25, 0.25, 0.25), true)
	add_box(Vector3(0.0, 2.0, 28.5), Vector3(58.0, 4.0, 0.6), "concrete_panel", Vector3(0.25, 0.25, 0.25), true)
	add_box(Vector3(-28.5, 2.0, 0.0), Vector3(0.6, 4.0, 58.0), "concrete_panel", Vector3(0.25, 0.25, 0.25), true)
	add_box(Vector3(28.5, 2.0, 0.0), Vector3(0.6, 4.0, 58.0), "concrete_panel", Vector3(0.25, 0.25, 0.25), true)

	# Dense outer backdrop trees beyond the fence for authentic enclosed taiga horizon
	for i in range(-28, 29, 7):
		add_tree_pine(Vector3(float(i), 0.0, -31.5), 1.35)
		add_tree_pine(Vector3(float(i), 0.0, 31.5), 1.35)
		add_tree_pine(Vector3(-31.5, 0.0, float(i)), 1.30)
		add_tree_pine(Vector3(31.5, 0.0, float(i)), 1.30)

	# 3. Central Landmark: Abandoned Soviet Hunting Cabin / Dacha (Izbushka) with 3 open doorways!
	_build_hunting_cabin(Vector3(-1.0, 0.0, -4.5))

	# 4. West Landmark: Walkable Wooden Ranger Lookout Platform
	_build_lookout_platform(Vector3(-16.5, 0.0, -1.5))

	# 5. East Landmark: Wrecked Rusty Soviet Ural/Forestry Truck & Logging Timber Piles
	_build_forestry_truck(Vector3(14.5, 0.0, 2.5), -14.0)
	_build_log_pile(Vector3(13.8, 0.0, -13.0), 12.0)
	_build_log_pile(Vector3(14.2, 0.0, 15.0), -18.0)
	_build_log_pile(Vector3(-12.5, 0.0, -15.5), 42.0)
	_build_log_pile(Vector3(-13.0, 0.0, 14.5), -35.0)

	# 6. South-Center Landmark: Warm Campfire Clearing with Seating Logs
	_build_campfire(Vector3(-2.0, 0.0, 10.5))

	# 7. Organic Woodland Cover: Mossy Boulders, Fallen Logs, Crates & Birch/Pine Groves
	var boulders: Array[Vector4] = [
		Vector4(-10.5, 0.0, -7.0, 1.3),
		Vector4(7.2, 0.0, -8.5, 1.2),
		Vector4(6.5, 0.0, 6.2, 1.4),
		Vector4(-9.5, 0.0, 6.8, 1.25),
		Vector4(-20.5, 0.0, -12.5, 1.5),
		Vector4(21.5, 0.0, -6.0, 1.35),
		Vector4(21.0, 0.0, 9.5, 1.4),
		Vector4(-21.0, 0.0, 11.5, 1.5),
		Vector4(0.5, 0.0, -18.5, 1.35),
		Vector4(1.0, 0.0, 19.5, 1.35),
	]
	for b: Vector4 in boulders:
		_build_boulder(Vector3(b.x, b.y, b.z), b.w)

	# Fallen mossy logs as crouch cover across lanes
	add_box(Vector3(-7.5, 0.42, 0.5), Vector3(0.85, 0.84, 4.6), "pine_bark", Vector3.ONE, true)
	add_box(Vector3(6.8, 0.42, -1.0), Vector3(0.85, 0.84, 4.4), "pine_bark", Vector3.ONE, true)
	add_box(Vector3(-1.0, 0.42, -14.2), Vector3(4.8, 0.84, 0.85), "birch_bark", Vector3.ONE, true)
	add_box(Vector3(4.0, 0.42, 14.8), Vector3(4.6, 0.84, 0.85), "pine_bark", Vector3.ONE, true)

	# Supply crates near the truck and cabin
	add_crate_stack(Vector3(9.8, 0.0, 4.2), 20.0)
	add_crate_stack(Vector3(-8.2, 0.0, -11.5), -15.0)

	# Interior Playable Birch & Pine Trees (carefully placed clear of waypoints & spawns)
	var birch_spots: Array[Vector3] = [
		Vector3(-19.5, 0.0, -21.0), Vector3(-6.5, 0.0, -21.5), Vector3(8.0, 0.0, -20.5),
		Vector3(-22.5, 0.0, -5.0), Vector3(-11.0, 0.0, 2.0), Vector3(8.5, 0.0, -14.5),
		Vector3(22.0, 0.0, -18.5), Vector3(23.5, 0.0, 1.5), Vector3(22.5, 0.0, 18.0),
		Vector3(-22.5, 0.0, 20.0), Vector3(-8.5, 0.0, 21.0), Vector3(7.0, 0.0, 21.5),
		Vector3(-16.0, 0.0, 8.5), Vector3(4.0, 0.0, 1.5),
	]
	for i in range(birch_spots.size()):
		add_tree_birch(birch_spots[i], 0.92 + float(i % 3) * 0.14)

	var pine_spots: Array[Vector3] = [
		Vector3(-24.0, 0.0, -16.5), Vector3(-14.5, 0.0, -23.0), Vector3(3.5, 0.0, -23.5),
		Vector3(19.5, 0.0, -23.0), Vector3(24.5, 0.0, -11.0), Vector3(24.0, 0.0, 13.5),
		Vector3(17.5, 0.0, 23.0), Vector3(-2.5, 0.0, 23.5), Vector3(-16.5, 0.0, 22.5),
		Vector3(-24.5, 0.0, 4.5), Vector3(-5.0, 0.0, 4.0), Vector3(9.5, 0.0, 10.5),
		Vector3(-18.5, 0.0, -8.5), Vector3(20.0, 0.0, -2.5),
	]
	for i in range(pine_spots.size()):
		add_tree_pine(pine_spots[i], 0.95 + float(i % 3) * 0.16)


func _build_hunting_cabin(pos: Vector3) -> void:
	# 8m x 7m log cabin with 3 generous doorways (North, South, East) -> zero dead ends
	add_box(pos + Vector3(0.0, 0.08, 0.0), Vector3(8.2, 0.16, 7.2), "wood_worn", Vector3(0.4, 0.4, 0.4), true)
	add_wall_with_doorway(pos + Vector3(-4.0, 0.0, -3.5), pos + Vector3(4.0, 0.0, -3.5), 3.1, 0.30, 0.50, 2.2, 2.4, "cabin_logs")
	add_wall_with_doorway(pos + Vector3(-4.0, 0.0, 3.5), pos + Vector3(4.0, 0.0, 3.5), 3.1, 0.30, 0.50, 2.2, 2.4, "cabin_logs")
	add_wall_with_doorway(pos + Vector3(4.0, 0.0, -3.5), pos + Vector3(4.0, 0.0, 3.5), 3.1, 0.30, 0.50, 2.2, 2.4, "cabin_logs")
	# Solid West wall with small window visual
	add_box(pos + Vector3(-4.0, 1.55, 0.0), Vector3(0.30, 3.1, 7.2), "cabin_logs", Vector3(0.35, 0.35, 0.35), true)
	# Slanted roof + warm lantern inside
	add_box(pos + Vector3(0.0, 3.3, 0.0), Vector3(8.8, 0.34, 7.8), "metal_rust", Vector3(0.35, 0.35, 0.35), true)
	add_box(pos + Vector3(-2.4, 0.48, -1.6), Vector3(1.5, 0.96, 1.1), "wood_worn", Vector3.ONE, true)
	add_box(pos + Vector3(-2.5, 0.85, 1.8), Vector3(1.1, 1.7, 1.1), "brick_soviet", Vector3(0.5, 0.5, 0.5), true)
	add_omni_lamp(pos + Vector3(0.2, 2.75, 0.0), Color(1.0, 0.78, 0.42), 1.8, 11.0, Vector3(0.28, 0.22, 0.28))


func _build_lookout_platform(pos: Vector3) -> void:
	# 4 corner posts + elevated deck (y = 2.1) + railings + walkable South ramp
	for px: float in [-2.0, 2.0]:
		for pz: float in [-2.0, 2.0]:
			add_box(pos + Vector3(px, 1.8, pz), Vector3(0.28, 3.6, 0.28), "pine_bark", Vector3.ONE, true)
	add_box(pos + Vector3(0.0, 2.05, 0.0), Vector3(4.4, 0.24, 4.4), "wood_worn", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(0.0, 2.75, -2.1), Vector3(4.4, 1.1, 0.22), "wood_worn", Vector3.ONE, true)
	add_box(pos + Vector3(-2.1, 2.75, 0.0), Vector3(0.22, 1.1, 4.4), "wood_worn", Vector3.ONE, true)
	add_box(pos + Vector3(2.1, 2.75, 0.0), Vector3(0.22, 1.1, 4.4), "wood_worn", Vector3.ONE, true)
	add_box(pos + Vector3(0.0, 4.1, 0.0), Vector3(4.8, 0.25, 4.8), "metal_rust", Vector3(0.4, 0.4, 0.4), false)
	# Walkable wooden ramp ascending from South
	var ramp := add_box(pos + Vector3(0.0, 1.0, 4.3), Vector3(2.0, 0.24, 5.1), "wood_worn", Vector3(0.4, 0.4, 0.4), true)
	ramp.rotation_degrees.x = -24.0


func _build_forestry_truck(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)
	var body_mat := TextureFactory.get_material("military_green")
	var wood := TextureFactory.get_material("wood_worn")
	var glass := TextureFactory.get_material("glass_dark")
	var tire := TextureFactory.make_solid_material(Color(0.08, 0.08, 0.09), 0.9, 0.0)
	# Cab + hood + cargo bed loaded with timber
	_add_local_box(root, Vector3(0.0, 1.35, -2.2), Vector3(2.3, 1.4, 1.8), body_mat, true)
	_add_local_box(root, Vector3(0.0, 1.85, -1.0), Vector3(2.2, 1.9, 1.6), body_mat, true)
	_add_local_box(root, Vector3(0.0, 2.1, -1.82), Vector3(1.8, 0.65, 0.08), glass, false)
	_add_local_box(root, Vector3(0.0, 1.55, 1.6), Vector3(2.4, 1.4, 3.6), wood, true)
	for wx: float in [-1.1, 1.1]:
		for wz: float in [-2.2, 0.8, 2.3]:
			_add_local_box(root, Vector3(wx, 0.50, wz), Vector3(0.36, 1.0, 1.0), tire, false)


func _build_log_pile(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)
	var bark := TextureFactory.get_material("pine_bark")
	_add_local_box(root, Vector3(0.0, 0.42, -0.55), Vector3(4.4, 0.84, 0.86), bark, true)
	_add_local_box(root, Vector3(0.0, 0.42, 0.55), Vector3(4.4, 0.84, 0.86), bark, true)
	_add_local_box(root, Vector3(0.0, 1.18, 0.0), Vector3(4.2, 0.76, 0.84), bark, true)


func _build_campfire(pos: Vector3) -> void:
	var ember := StandardMaterial3D.new()
	ember.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember.albedo_color = Color(1.0, 0.45, 0.12)
	add_box_mat(pos + Vector3(0.0, 0.22, 0.0), Vector3(0.9, 0.44, 0.9), ember, false)
	add_omni_lamp(pos + Vector3(0.0, 1.1, 0.0), Color(1.0, 0.55, 0.20), 2.5, 14.0, Vector3.ZERO)
	# Seating logs around the fire (waist-high cover)
	add_box(pos + Vector3(-2.6, 0.36, 0.0), Vector3(0.65, 0.72, 2.8), "birch_bark", Vector3.ONE, true)
	add_box(pos + Vector3(2.6, 0.36, 0.0), Vector3(0.65, 0.72, 2.8), "birch_bark", Vector3.ONE, true)
	add_box(pos + Vector3(0.0, 0.36, 2.6), Vector3(2.8, 0.72, 0.65), "pine_bark", Vector3.ONE, true)


func _build_boulder(pos: Vector3, s: float) -> void:
	add_box(pos + Vector3(0.0, 0.75 * s, 0.0), Vector3(2.1 * s, 1.5 * s, 1.8 * s), "moss_rock", Vector3(0.5, 0.5, 0.5), true)
	add_box(pos + Vector3(0.35 * s, 1.25 * s, -0.2 * s), Vector3(1.3 * s, 0.9 * s, 1.2 * s), "moss_rock", Vector3(0.5, 0.5, 0.5), false)


func _define_spawns_and_nav() -> void:
	# TDM: Russian Cops patrol from North Forest Road; Gopniks camp from South Woods
	cop_spawns = [
		make_spawn(Vector3(-12.0, 0.2, -24.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-2.0, 0.2, -24.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(12.0, 0.2, -24.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(17.0, 0.2, -22.0), Vector3(0.0, 0.2, 0.0)),
	]
	gopnik_spawns = [
		make_spawn(Vector3(-12.0, 0.2, 24.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-2.0, 0.2, 24.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(12.0, 0.2, 24.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(17.0, 0.2, 22.0), Vector3(0.0, 0.2, 0.0)),
	]

	ffa_spawns = [
		make_spawn(Vector3(-22.0, 0.2, -23.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(0.0, 0.2, -25.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(15.0, 0.2, -23.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(24.0, 0.2, -5.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(23.5, 0.2, 22.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(0.0, 0.2, 25.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-23.0, 0.2, 22.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-24.0, 0.2, -2.0), Vector3(0.0, 0.2, 0.0)),
	]

	weapon_spawn_points = [
		Vector3(0.5, 0.25, -4.5),     # Inside Hunting Cabin
		Vector3(-16.5, 2.25, -1.5),   # Top of Ranger Lookout Tower (Mosin nest!)
		Vector3(11.0, 0.2, 2.0),      # Beside wrecked forestry truck
		Vector3(-2.0, 0.2, 7.0),      # North of Campfire clearing
		Vector3(-15.5, 0.2, -19.5),   # NW woods
		Vector3(18.0, 0.2, -16.5),    # NE road bend
		Vector3(-16.5, 0.2, 18.0),    # SW timber pile
		Vector3(18.0, 0.2, 18.5),     # SE road
	]

	consumable_spawn_points = [
		Vector3(-2.0, 0.2, 13.5),     # Campfire Vodka/Cigs spot
		Vector3(2.2, 0.25, -5.2),     # Inside Hunting Cabin
		Vector3(-12.0, 0.2, 1.5),     # West clearing
		Vector3(17.5, 0.2, 4.5),      # East truck flank
		Vector3(-3.0, 0.2, -18.5),    # North boulder ridge
		Vector3(7.5, 0.2, 18.0),      # South pines
	]

	# Waypoint network covering all 3 forest lanes, lookout tower ramp + cabin pass-through
	var nw := add_waypoint(Vector3(-17.0, 0.2, -19.0))
	var n := add_waypoint(Vector3(-1.0, 0.2, -21.0))
	var ne := add_waypoint(Vector3(14.5, 0.2, -20.0))
	var w_mid_n := add_waypoint(Vector3(-16.5, 0.2, -10.0))
	var w_tower_bypass := add_waypoint(Vector3(-12.2, 0.2, -1.5))
	var w_mid_s := add_waypoint(Vector3(-16.5, 0.2, 7.2))
	var w_ramp_mid := add_waypoint(Vector3(-16.5, 1.15, 4.3))
	var w_tower_top := add_waypoint(Vector3(-16.5, 2.20, -1.2))
	var sw := add_waypoint(Vector3(-17.0, 0.2, 19.0))
	var s := add_waypoint(Vector3(-2.0, 0.2, 20.5))
	var se := add_waypoint(Vector3(14.5, 0.2, 20.0))
	var e_mid_n := add_waypoint(Vector3(14.5, 0.2, -7.5))
	var e_mid := add_waypoint(Vector3(10.5, 0.2, 2.0))
	var e_mid_s := add_waypoint(Vector3(14.5, 0.2, 10.5))

	# Cabin & Central Clearing nodes
	var cab_n := add_waypoint(Vector3(-1.0, 0.2, -10.5))
	var cab_in := add_waypoint(Vector3(-0.2, 0.2, -4.5))
	var cab_e := add_waypoint(Vector3(5.2, 0.2, -4.5))
	var cab_s := add_waypoint(Vector3(-1.0, 0.2, 1.5))
	var camp_n := add_waypoint(Vector3(-2.0, 0.2, 6.5))
	var camp_e := add_waypoint(Vector3(3.5, 0.2, 10.5))
	var camp_w := add_waypoint(Vector3(-7.5, 0.2, 10.5))

	connect_waypoints(nw, n)
	connect_waypoints(n, ne)
	connect_waypoints(nw, w_mid_n)
	connect_waypoints(w_mid_n, w_tower_bypass)
	connect_waypoints(w_tower_bypass, w_mid_s)
	connect_waypoints(w_mid_s, w_ramp_mid)
	connect_waypoints(w_ramp_mid, w_tower_top)
	connect_waypoints(w_mid_s, sw)
	connect_waypoints(sw, s)
	connect_waypoints(s, se)
	connect_waypoints(ne, e_mid_n)
	connect_waypoints(e_mid_n, e_mid)
	connect_waypoints(e_mid, e_mid_s)
	connect_waypoints(e_mid_s, se)

	# Cross-forest & cabin pass-through links
	connect_waypoints(n, cab_n)
	connect_waypoints(cab_n, cab_in)
	connect_waypoints(cab_in, cab_s)
	connect_waypoints(cab_in, cab_e)
	connect_waypoints(cab_e, e_mid_n)
	connect_waypoints(cab_e, e_mid)
	connect_waypoints(cab_n, w_mid_n)
	connect_waypoints(cab_s, camp_n)
	connect_waypoints(camp_n, camp_e)
	connect_waypoints(camp_n, camp_w)
	connect_waypoints(camp_w, w_mid_s)
	connect_waypoints(camp_w, sw)
	connect_waypoints(camp_e, e_mid_s)
	connect_waypoints(camp_e, s)
	connect_waypoints(camp_w, s)
