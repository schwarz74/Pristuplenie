class_name MapCourtyard
extends MapBase
## Map 1: "Dvor" (Soviet Courtyard)
## A compact 44x44m inner courtyard with a central playground, parked Lada cars,
## wooden gazebo, entrance porches, and benches — completely closed off by tall
## 6-story Soviet Khrushchevka/Brezhnevka panel apartment buildings.


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	# Overcast late-autumn Russian dusk sky
	sky_mat.sky_top_color = Color(0.20, 0.24, 0.30)
	sky_mat.sky_horizon_color = Color(0.46, 0.44, 0.42)
	sky_mat.ground_bottom_color = Color(0.16, 0.16, 0.16)
	sky_mat.ground_horizon_color = Color(0.34, 0.34, 0.34)
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.44, 0.48)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.34, 0.36, 0.39)
	env.fog_density = 0.012

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 32.0, 0.0)
	sun.light_color = Color(0.92, 0.86, 0.76)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	add_child(sun)


func _build_map_geometry() -> void:
	# 1. Ground: Asphalt perimeter + central dirt/grass playground island
	add_box(Vector3(0.0, -0.25, 0.0), Vector3(48.0, 0.5, 48.0), "asphalt", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(0.0, 0.02, 0.0), Vector3(24.0, 0.06, 24.0), "dirt_grass", Vector3(0.25, 0.25, 0.25), true)
	# Concrete curb framing the central playground
	add_box(Vector3(0.0, 0.10, -12.1), Vector3(24.4, 0.20, 0.35), "concrete_panel", Vector3(0.3, 0.3, 0.3), true)
	add_box(Vector3(0.0, 0.10, 12.1), Vector3(24.4, 0.20, 0.35), "concrete_panel", Vector3(0.3, 0.3, 0.3), true)
	add_box(Vector3(-12.1, 0.10, 0.0), Vector3(0.35, 0.20, 24.4), "concrete_panel", Vector3(0.3, 0.3, 0.3), true)
	add_box(Vector3(12.1, 0.10, 0.0), Vector3(0.35, 0.20, 24.4), "concrete_panel", Vector3(0.3, 0.3, 0.3), true)

	# 2. Enclosing tall Soviet panel apartment buildings on all 4 sides (closes off the courtyard)
	_build_soviet_block(Vector3(0.0, 0.0, -24.0), Vector3(52.0, 20.0, 4.0), "concrete_panel", true)
	_build_soviet_block(Vector3(0.0, 0.0, 24.0), Vector3(52.0, 22.0, 4.0), "panel_ochre", true)
	_build_soviet_block(Vector3(-24.0, 0.0, 0.0), Vector3(4.0, 18.0, 44.0), "panel_ochre", false)
	_build_soviet_block(Vector3(24.0, 0.0, 0.0), Vector3(4.0, 20.0, 44.0), "concrete_panel", false)

	# Building entrance porches (Podyezdy) with concrete awning roofs & side wing walls
	_build_porch(Vector3(-10.0, 0.0, -21.2), 0.0)
	_build_porch(Vector3(10.0, 0.0, -21.2), 0.0)
	_build_porch(Vector3(-10.0, 0.0, 21.2), 180.0)
	_build_porch(Vector3(10.0, 0.0, 21.2), 180.0)
	_build_porch(Vector3(-21.2, 0.0, 0.0), 90.0)
	_build_porch(Vector3(21.2, 0.0, 0.0), -90.0)

	# Blocked iron courtyard arch gates on North & South center
	add_box(Vector3(0.0, 1.9, -21.9), Vector3(4.2, 3.8, 0.4), "metal_rust", Vector3(0.5, 0.5, 0.5), true)
	add_box(Vector3(0.0, 1.9, 21.9), Vector3(4.2, 3.8, 0.4), "metal_rust", Vector3(0.5, 0.5, 0.5), true)

	# 3. Central Playground Features (high-action cover & sightline breaks)
	# Central Wooden Sandbox + Mushroom Canopy
	add_box(Vector3(0.0, 0.06, 0.0), Vector3(6.0, 0.14, 6.0), "sand", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(0.0, 0.35, -3.0), Vector3(6.2, 0.65, 0.35), "wood_worn", Vector3.ONE, true)
	add_box(Vector3(0.0, 0.35, 3.0), Vector3(6.2, 0.65, 0.35), "wood_worn", Vector3.ONE, true)
	add_box(Vector3(-3.0, 0.35, 0.0), Vector3(0.35, 0.65, 6.2), "wood_worn", Vector3.ONE, true)
	add_box(Vector3(3.0, 0.35, 0.0), Vector3(0.35, 0.65, 6.2), "wood_worn", Vector3.ONE, true)
	# Wooden mushroom shelter post in center of sandbox
	add_box(Vector3(0.0, 1.35, 0.0), Vector3(0.36, 2.7, 0.36), "wood_worn", Vector3.ONE, true)
	add_box(Vector3(0.0, 2.75, 0.0), Vector3(2.8, 0.28, 2.8), "playground_red", Vector3.ONE, true)

	# NW Playground: Metal Climbing Structure / Rocket Fort
	_build_climbing_fort(Vector3(-7.0, 0.0, -7.0))

	# NE Playground: Soviet Metal Swingset Frame + Concrete Cover Wall
	_build_swingset(Vector3(7.2, 0.0, -6.5))

	# SE Playground: Playground Slide + Carousel Base
	_build_slide(Vector3(7.0, 0.0, 6.8))

	# SW Playground: Classic Wooden Gopnik Gazebo (Besedka)
	_build_gazebo(Vector3(-7.5, 0.0, 7.2))

	# Mid-Playground Concrete Ping-Pong Table (East) & Low Brick Planter (West)
	add_box(Vector3(8.5, 0.45, 0.0), Vector3(1.8, 0.90, 3.0), "concrete_panel", Vector3.ONE, true)
	add_box(Vector3(8.5, 0.94, 0.0), Vector3(1.95, 0.10, 3.15), "metal_green", Vector3.ONE, true)
	add_box(Vector3(-8.5, 0.62, 0.0), Vector3(1.8, 1.24, 3.4), "brick_soviet", Vector3(0.4, 0.4, 0.4), true)

	# 4. Parked Soviet Lada/Zhiguli Cars on perimeter asphalt
	add_soviet_car(Vector3(-16.2, 0.0, -11.0), 12.0, "car_blue")
	add_soviet_car(Vector3(16.2, 0.0, 10.5), 172.0, "car_red")
	add_soviet_car(Vector3(15.8, 0.0, -12.5), -8.0, "car_blue")
	add_soviet_car(Vector3(-16.0, 0.0, 12.2), 186.0, "car_red")

	# Concrete Trash Dumpster Enclosure (Pomoyka) in NE & SW corners
	_build_dumpster_bay(Vector3(17.5, 0.0, -18.5), 0.0)
	_build_dumpster_bay(Vector3(-17.5, 0.0, 18.5), 180.0)

	# Courtyard Benches
	add_bench(Vector3(-4.0, 0.0, -13.3), 0.0)
	add_bench(Vector3(4.0, 0.0, -13.3), 0.0)
	add_bench(Vector3(-4.0, 0.0, 13.3), 180.0)
	add_bench(Vector3(4.0, 0.0, 13.3), 180.0)

	# Courtyard Sodium Streetlamps (warm amber pools against gloomy sky)
	_build_streetlamp(Vector3(-13.2, 0.0, -13.2))
	_build_streetlamp(Vector3(13.2, 0.0, -13.2))
	_build_streetlamp(Vector3(-13.2, 0.0, 13.2))
	_build_streetlamp(Vector3(13.2, 0.0, 13.2))


func _build_soviet_block(center: Vector3, size: Vector3, base_mat: String, along_x: bool) -> void:
	# Ground floor plinth
	add_box(center + Vector3(0.0, 2.0, 0.0), Vector3(size.x, 4.0, size.z), base_mat, Vector3(0.25, 0.25, 0.25), true)
	# Upper floors with window facade texture
	var upper_h := size.y - 4.0
	add_box(center + Vector3(0.0, 4.0 + upper_h * 0.5, 0.0), Vector3(size.x, upper_h, size.z), "panel_facade_windows", Vector3(0.22, 0.22, 0.22), true)
	# Roof cornice lip
	add_box(center + Vector3(0.0, size.y + 0.35, 0.0), Vector3(size.x + 0.5, 0.7, size.z + 0.5), "concrete_panel", Vector3(0.3, 0.3, 0.3), false)

	# Protruding Soviet balconies along the inner courtyard-facing facade
	var sign_in := -1.0 if (center.z > 0.0 or center.x > 0.0) else 1.0
	var count := 6
	for i in range(count):
		var offset := -15.0 + float(i) * 6.0
		for floor_idx in range(1, 5):
			var fy := 4.4 + float(floor_idx) * 3.4
			var b_pos: Vector3
			var b_size: Vector3
			if along_x:
				b_pos = Vector3(offset, fy, center.z + sign_in * (size.z * 0.5 + 0.45))
				b_size = Vector3(2.8, 1.05, 0.9)
			else:
				b_pos = Vector3(center.x + sign_in * (size.x * 0.5 + 0.45), fy, offset)
				b_size = Vector3(0.9, 1.05, 2.8)
			add_box(b_pos, b_size, "concrete_panel", Vector3(0.5, 0.5, 0.5), false)


func _build_porch(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)
	var conc := TextureFactory.get_material("concrete_panel", Vector3(0.4, 0.4, 0.4))
	var door := TextureFactory.get_material("door_wood")
	# Raised concrete step + side cover walls + awning roof
	_add_local_box(root, Vector3(0.0, 0.15, 0.4), Vector3(3.4, 0.30, 2.0), conc, true)
	_add_local_box(root, Vector3(-1.6, 1.45, 0.4), Vector3(0.3, 2.6, 1.8), conc, true)
	_add_local_box(root, Vector3(1.6, 1.45, 0.4), Vector3(0.3, 2.6, 1.8), conc, true)
	_add_local_box(root, Vector3(0.0, 2.85, 0.5), Vector3(3.6, 0.24, 2.2), conc, true)
	_add_local_box(root, Vector3(0.0, 1.4, -0.55), Vector3(1.5, 2.4, 0.16), door, true)


func _build_climbing_fort(pos: Vector3) -> void:
	add_box(pos + Vector3(0.0, 0.85, 0.0), Vector3(2.6, 1.7, 2.6), "playground_blue", Vector3(0.5, 0.5, 0.5), true)
	add_box(pos + Vector3(0.0, 2.4, -1.1), Vector3(2.6, 1.4, 0.25), "playground_yellow", Vector3.ONE, true)
	add_box(pos + Vector3(-1.1, 2.4, 0.0), Vector3(0.25, 1.4, 2.6), "playground_yellow", Vector3.ONE, true)
	add_box(pos + Vector3(0.0, 3.2, 0.0), Vector3(3.0, 0.25, 3.0), "playground_red", Vector3.ONE, true)
	# Climbable step blocks on the east side
	add_box(pos + Vector3(1.8, 0.42, 0.0), Vector3(1.0, 0.84, 1.4), "wood_worn", Vector3.ONE, true)


func _build_swingset(pos: Vector3) -> void:
	# Metal A-frame posts + crossbar + low wooden guard barrier
	add_box(pos + Vector3(-2.4, 1.6, 0.0), Vector3(0.22, 3.2, 0.22), "playground_red", Vector3.ONE, true)
	add_box(pos + Vector3(2.4, 1.6, 0.0), Vector3(0.22, 3.2, 0.22), "playground_red", Vector3.ONE, true)
	add_box(pos + Vector3(0.0, 3.15, 0.0), Vector3(5.2, 0.22, 0.22), "playground_yellow", Vector3.ONE, false)
	add_box(pos + Vector3(-0.9, 0.72, 0.0), Vector3(0.75, 0.10, 0.45), "wood_worn", Vector3.ONE, false)
	add_box(pos + Vector3(0.9, 0.72, 0.0), Vector3(0.75, 0.10, 0.45), "wood_worn", Vector3.ONE, false)
	# Low concrete wall behind swings for tactical cover
	add_box(pos + Vector3(0.0, 0.68, -2.0), Vector3(4.2, 1.36, 0.45), "concrete_panel", Vector3(0.4, 0.4, 0.4), true)


func _build_slide(pos: Vector3) -> void:
	add_box(pos + Vector3(0.0, 1.1, 0.0), Vector3(2.0, 2.2, 2.0), "playground_yellow", Vector3(0.5, 0.5, 0.5), true)
	var chute := add_box(pos + Vector3(-2.0, 0.95, 0.0), Vector3(3.0, 0.24, 1.2), "metal_rust", Vector3.ONE, true)
	chute.rotation_degrees.z = 26.0
	add_box(pos + Vector3(1.5, 0.55, 0.0), Vector3(1.1, 1.1, 1.2), "playground_blue", Vector3.ONE, true)


func _build_gazebo(pos: Vector3) -> void:
	# Iconic Soviet courtyard gazebo (Besedka) with half-walls & open entrances
	add_box(pos + Vector3(0.0, 0.10, 0.0), Vector3(4.6, 0.20, 4.6), "wood_worn", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(0.0, 0.65, 2.15), Vector3(4.4, 1.1, 0.26), "metal_green", Vector3.ONE, true)
	add_box(pos + Vector3(-2.15, 0.65, 0.0), Vector3(0.26, 1.1, 4.4), "metal_green", Vector3.ONE, true)
	# 4 Corner posts + roof
	for px: float in [-2.1, 2.1]:
		for pz: float in [-2.1, 2.1]:
			add_box(pos + Vector3(px, 1.5, pz), Vector3(0.24, 2.8, 0.24), "wood_worn", Vector3.ONE, true)
	add_box(pos + Vector3(0.0, 2.95, 0.0), Vector3(5.0, 0.28, 5.0), "metal_rust", Vector3(0.4, 0.4, 0.4), true)
	# Small table inside
	add_box(pos + Vector3(-0.3, 0.55, 0.3), Vector3(1.2, 0.85, 1.2), "wood_worn", Vector3.ONE, true)


func _build_dumpster_bay(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)
	var conc := TextureFactory.get_material("concrete_panel", Vector3(0.4, 0.4, 0.4))
	var bin := TextureFactory.get_material("metal_green")
	_add_local_box(root, Vector3(0.0, 0.9, -1.3), Vector3(3.4, 1.8, 0.3), conc, true)
	_add_local_box(root, Vector3(-1.6, 0.9, 0.0), Vector3(0.3, 1.8, 2.6), conc, true)
	_add_local_box(root, Vector3(1.6, 0.9, 0.0), Vector3(0.3, 1.8, 2.6), conc, true)
	_add_local_box(root, Vector3(0.0, 0.65, 0.0), Vector3(1.8, 1.25, 1.2), bin, true)


func _build_streetlamp(pos: Vector3) -> void:
	add_box(pos + Vector3(0.0, 2.8, 0.0), Vector3(0.22, 5.6, 0.22), "metal_rust", Vector3.ONE, true)
	add_omni_lamp(pos + Vector3(0.0, 5.4, 0.0), Color(1.0, 0.78, 0.44), 2.4, 19.0, Vector3(0.42, 0.16, 0.42))


func _define_spawns_and_nav() -> void:
	# TDM Spawns: Russian Cops (North side) vs Gopniks (South side)
	cop_spawns = [
		make_spawn(Vector3(-12.0, 0.2, -18.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-4.0, 0.2, -19.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(4.0, 0.2, -19.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(12.0, 0.2, -18.5), Vector3(0.0, 0.2, 0.0)),
	]
	gopnik_spawns = [
		make_spawn(Vector3(-12.0, 0.2, 18.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-4.0, 0.2, 19.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(4.0, 0.2, 19.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(12.0, 0.2, 18.5), Vector3(0.0, 0.2, 0.0)),
	]

	# FFA Spawns: 8 spread around the entire courtyard perimeter
	ffa_spawns = [
		make_spawn(Vector3(-18.5, 0.2, -18.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(0.0, 0.2, -19.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(18.5, 0.2, -14.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(19.0, 0.2, 0.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(18.5, 0.2, 18.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(0.0, 0.2, 19.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-18.5, 0.2, 14.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-19.0, 0.2, 0.0), Vector3(0.0, 0.2, 0.0)),
	]

	# Random Weapon Pickup Spawn Points (8 tactical spots)
	weapon_spawn_points = [
		Vector3(0.0, 0.2, -4.6),      # North of sandbox (hot contest!)
		Vector3(0.0, 0.2, 4.6),       # South of sandbox (hot contest!)
		Vector3(-13.5, 0.2, 0.0),     # West lane
		Vector3(13.5, 0.2, 0.0),      # East lane
		Vector3(-18.5, 0.2, -6.0),    # NW car flank
		Vector3(18.5, 0.2, 6.0),      # SE car flank
		Vector3(-6.0, 0.2, -15.5),    # North courtyard lane
		Vector3(6.0, 0.2, 15.5),      # South courtyard lane
	]

	# Random Consumable (Cigarettes & Vodka) Spawn Points (6 spots)
	consumable_spawn_points = [
		Vector3(-6.0, 0.25, 6.2),     # Inside Gopnik gazebo
		Vector3(4.5, 0.2, -4.5),      # Near swingset
		Vector3(-4.5, 0.2, -4.5),     # Near climbing fort
		Vector3(11.0, 0.2, 11.0),     # SE playground corner
		Vector3(-14.5, 0.2, -16.5),   # NW porch
		Vector3(14.5, 0.2, 16.5),     # SE porch
	]

	# AStar3D Waypoint Graph (clean grid covering perimeter ring & playground cross-paths)
	var w_nw := add_waypoint(Vector3(-14.5, 0.2, -15.5))
	var w_n := add_waypoint(Vector3(0.0, 0.2, -16.0))
	var w_ne := add_waypoint(Vector3(14.5, 0.2, -15.5))
	var w_e := add_waypoint(Vector3(14.5, 0.2, 0.0))
	var w_se := add_waypoint(Vector3(14.5, 0.2, 15.5))
	var w_s := add_waypoint(Vector3(0.0, 0.2, 16.0))
	var w_sw := add_waypoint(Vector3(-14.5, 0.2, 15.5))
	var w_w := add_waypoint(Vector3(-14.5, 0.2, 0.0))

	# Outer car-flank lanes
	var w_w_out_n := add_waypoint(Vector3(-19.0, 0.2, -7.0))
	var w_w_out_s := add_waypoint(Vector3(-19.0, 0.2, 7.0))
	var w_e_out_n := add_waypoint(Vector3(19.0, 0.2, -7.0))
	var w_e_out_s := add_waypoint(Vector3(19.0, 0.2, 7.0))

	# Playground interior nodes around sandbox
	var w_cn := add_waypoint(Vector3(0.0, 0.2, -5.2))
	var w_cs := add_waypoint(Vector3(0.0, 0.2, 5.2))
	var w_cw := add_waypoint(Vector3(-5.2, 0.2, 0.0))
	var w_ce := add_waypoint(Vector3(5.2, 0.2, 0.0))
	var w_cnw := add_waypoint(Vector3(-4.2, 0.2, -10.5))
	var w_cne := add_waypoint(Vector3(4.2, 0.2, -10.5))
	var w_csw := add_waypoint(Vector3(-4.2, 0.2, 10.5))
	var w_cse := add_waypoint(Vector3(4.2, 0.2, 10.5))

	# Ring connections
	connect_waypoints(w_nw, w_n)
	connect_waypoints(w_n, w_ne)
	connect_waypoints(w_ne, w_e)
	connect_waypoints(w_e, w_se)
	connect_waypoints(w_se, w_s)
	connect_waypoints(w_s, w_sw)
	connect_waypoints(w_sw, w_w)
	connect_waypoints(w_w, w_nw)

	# Outer alley connections
	connect_waypoints(w_nw, w_w_out_n)
	connect_waypoints(w_w_out_n, w_w)
	connect_waypoints(w_w, w_w_out_s)
	connect_waypoints(w_w_out_s, w_sw)
	connect_waypoints(w_ne, w_e_out_n)
	connect_waypoints(w_e_out_n, w_e)
	connect_waypoints(w_e, w_e_out_s)
	connect_waypoints(w_e_out_s, w_se)

	# Playground cross-links
	connect_waypoints(w_n, w_cnw)
	connect_waypoints(w_n, w_cne)
	connect_waypoints(w_cnw, w_cn)
	connect_waypoints(w_cne, w_cn)
	connect_waypoints(w_s, w_csw)
	connect_waypoints(w_s, w_cse)
	connect_waypoints(w_csw, w_cs)
	connect_waypoints(w_cse, w_cs)
	connect_waypoints(w_cn, w_cw)
	connect_waypoints(w_cn, w_ce)
	connect_waypoints(w_cs, w_cw)
	connect_waypoints(w_cs, w_ce)
	connect_waypoints(w_cw, w_w)
	connect_waypoints(w_ce, w_e)
	connect_waypoints(w_cnw, w_nw)
	connect_waypoints(w_cne, w_ne)
	connect_waypoints(w_csw, w_sw)
	connect_waypoints(w_cse, w_se)
