class_name MapCourtyard
extends MapBase
## Map 1: "Dvor" (Soviet Courtyard — Reworked with Heavy Tactical Cover)
## A compact 44x44m inner courtyard enclosed on all 4 sides by tall Soviet panel
## apartment buildings. Packed with layered cover throughout every lane:
## parked Lada cars, Soviet Gazelle/UAZ vans, corrugated metal garages (rakushki),
## brick substations, concrete pipe/crate repair stacks, carpet-beating rack,
## dense playground structures, flowerbeds, benches, and courtyard trees.


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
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
	add_box(Vector3(0.0, 0.10, -12.1), Vector3(24.4, 0.20, 0.35), "concrete_panel", Vector3(0.3, 0.3, 0.3), true)
	add_box(Vector3(0.0, 0.10, 12.1), Vector3(24.4, 0.20, 0.35), "concrete_panel", Vector3(0.3, 0.3, 0.3), true)
	add_box(Vector3(-12.1, 0.10, 0.0), Vector3(0.35, 0.20, 24.4), "concrete_panel", Vector3(0.3, 0.3, 0.3), true)
	add_box(Vector3(12.1, 0.10, 0.0), Vector3(0.35, 0.20, 24.4), "concrete_panel", Vector3(0.3, 0.3, 0.3), true)

	# 2. Enclosing tall Soviet panel apartment buildings on all 4 sides
	_build_soviet_block(Vector3(0.0, 0.0, -24.0), Vector3(52.0, 20.0, 4.0), "concrete_panel", true)
	_build_soviet_block(Vector3(0.0, 0.0, 24.0), Vector3(52.0, 22.0, 4.0), "panel_ochre", true)
	_build_soviet_block(Vector3(-24.0, 0.0, 0.0), Vector3(4.0, 18.0, 44.0), "panel_ochre", false)
	_build_soviet_block(Vector3(24.0, 0.0, 0.0), Vector3(4.0, 20.0, 44.0), "concrete_panel", false)

	# Building entrance porches (Podyezdy)
	_build_porch(Vector3(-10.0, 0.0, -21.2), 0.0)
	_build_porch(Vector3(10.0, 0.0, -21.2), 0.0)
	_build_porch(Vector3(-10.0, 0.0, 21.2), 180.0)
	_build_porch(Vector3(10.0, 0.0, 21.2), 180.0)
	_build_porch(Vector3(-21.2, 0.0, -7.0), 90.0)
	_build_porch(Vector3(21.2, 0.0, 7.0), -90.0)

	# Blocked iron courtyard arch gates on North & South center
	add_box(Vector3(0.0, 1.9, -21.9), Vector3(4.2, 3.8, 0.4), "metal_rust", Vector3(0.5, 0.5, 0.5), true)
	add_box(Vector3(0.0, 1.9, 21.9), Vector3(4.2, 3.8, 0.4), "metal_rust", Vector3(0.5, 0.5, 0.5), true)

	# 3. Central Playground Features + Dense Staggered Cover
	# Central Wooden Sandbox + Mushroom Canopy
	add_box(Vector3(0.0, 0.06, 0.0), Vector3(6.0, 0.14, 6.0), "sand", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(0.0, 0.42, -3.0), Vector3(6.2, 0.78, 0.35), "wood_worn", Vector3.ONE, true)
	add_box(Vector3(0.0, 0.42, 3.0), Vector3(6.2, 0.78, 0.35), "wood_worn", Vector3.ONE, true)
	add_box(Vector3(-3.0, 0.42, 0.0), Vector3(0.35, 0.78, 6.2), "wood_worn", Vector3.ONE, true)
	add_box(Vector3(3.0, 0.42, 0.0), Vector3(0.35, 0.78, 6.2), "wood_worn", Vector3.ONE, true)
	add_box(Vector3(0.0, 1.35, 0.0), Vector3(0.42, 2.7, 0.42), "wood_worn", Vector3.ONE, true)
	add_box(Vector3(0.0, 2.75, 0.0), Vector3(3.0, 0.28, 3.0), "playground_red", Vector3.ONE, true)

	# 4 Staggered Low Brick/Concrete Cover Walls around Sandbox quadrants (breaks open mid sightlines!)
	add_box(Vector3(-3.8, 0.75, -6.2), Vector3(2.8, 1.5, 0.45), "brick_soviet", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(3.8, 0.75, 6.2), Vector3(2.8, 1.5, 0.45), "brick_soviet", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(5.6, 0.65, -3.6), Vector3(0.45, 1.3, 2.6), "concrete_panel", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(-5.6, 0.65, 3.6), Vector3(0.45, 1.3, 2.6), "concrete_panel", Vector3(0.4, 0.4, 0.4), true)

	# Carpet-Beating Rack (Vybivalka) with hanging Soviet wall rug on North & South playground rims!
	_build_carpet_rack(Vector3(0.0, 0.0, -9.8), 0.0)
	_build_carpet_rack(Vector3(0.0, 0.0, 9.8), 180.0)

	# NW Playground: Metal Climbing Structure / Rocket Fort
	_build_climbing_fort(Vector3(-7.6, 0.0, -7.6))

	# NE Playground: Soviet Metal Swingset Frame + Concrete Cover Wall
	_build_swingset(Vector3(7.5, 0.0, -7.2))

	# SE Playground: Playground Slide + Wooden Playhouse Cover
	_build_slide(Vector3(7.4, 0.0, 7.2))
	add_box(Vector3(4.2, 0.95, 10.0), Vector3(2.0, 1.9, 1.6), "playground_blue", Vector3(0.5, 0.5, 0.5), true)

	# SW Playground: Classic Wooden Gopnik Gazebo (Besedka)
	_build_gazebo(Vector3(-7.8, 0.0, 7.5))

	# Mid-Playground Cover: Concrete Ping-Pong Table (East) + Brick Planter (West) + Tire Barriers
	add_box(Vector3(8.8, 0.50, 0.0), Vector3(1.9, 1.0, 3.2), "concrete_panel", Vector3.ONE, true)
	add_box(Vector3(8.8, 1.02, 0.0), Vector3(2.05, 0.10, 3.35), "metal_green", Vector3.ONE, true)
	add_box(Vector3(-8.8, 0.72, 0.0), Vector3(1.9, 1.44, 3.6), "brick_soviet", Vector3(0.4, 0.4, 0.4), true)
	add_crate_stack(Vector3(-4.0, 0.0, -10.5), 18.0)
	add_crate_stack(Vector3(4.0, 0.0, 10.5), -22.0)

	# 4. HEAVY PERIMETER COVER — Soviet Vans, Lada Cars, Garages (Rakushki), Substations & Pipes!
	# Two boxy Soviet Gazelle/UAZ vans breaking North & South spawn-to-spawn sightlines!
	add_soviet_van(Vector3(-6.8, 0.0, -15.8), 82.0, "van_white")
	add_soviet_van(Vector3(6.8, 0.0, 15.8), -98.0, "military_green")

	# 4 Parked Soviet Lada/Zhiguli Cars along East & West driveways
	add_soviet_car(Vector3(-16.2, 0.0, -10.5), 14.0, "car_blue")
	add_soviet_car(Vector3(16.2, 0.0, 10.5), 170.0, "car_red")
	add_soviet_car(Vector3(15.6, 0.0, -10.8), -10.0, "car_blue")
	add_soviet_car(Vector3(-15.6, 0.0, 10.8), 188.0, "car_red")

	# Two Iconic 90s Russian Metal Shell Garages ("Rakushki") on West & East mid-perimeter!
	_build_metal_garage(Vector3(-19.2, 0.0, 2.0), 90.0)
	_build_metal_garage(Vector3(19.2, 0.0, -2.0), -90.0)

	# Concrete Pipe Stacks & Utility Repair Barriers in North-East & South-West lanes
	_build_pipe_cover(Vector3(7.2, 0.0, -16.0), 12.0)
	_build_pipe_cover(Vector3(-7.2, 0.0, 16.0), -12.0)

	# Concrete Flowerbeds (Klumby) near North & South central approaches
	add_box(Vector3(0.0, 0.58, -16.2), Vector3(3.2, 1.16, 1.6), "concrete_panel", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(0.0, 0.58, 16.2), Vector3(3.2, 1.16, 1.6), "concrete_panel", Vector3(0.4, 0.4, 0.4), true)

	# Brick Electrical Substation (NW & SE corners) + Dumpster Enclosures (NE & SW corners)
	_build_substation(Vector3(-17.8, 0.0, -17.8))
	_build_substation(Vector3(17.8, 0.0, 17.8))
	_build_dumpster_bay(Vector3(17.8, 0.0, -18.2), 0.0)
	_build_dumpster_bay(Vector3(-17.8, 0.0, 18.2), 180.0)

	# Courtyard Benches & Trees (vertical visual break + trunk cover)
	add_bench(Vector3(-4.2, 0.0, -13.0), 0.0)
	add_bench(Vector3(4.2, 0.0, -13.0), 0.0)
	add_bench(Vector3(-4.2, 0.0, 13.0), 180.0)
	add_bench(Vector3(4.2, 0.0, 13.0), 180.0)

	add_tree_birch(Vector3(-11.0, 0.0, -11.0), 0.95)
	add_tree_birch(Vector3(11.0, 0.0, 11.0), 0.95)
	add_tree_pine(Vector3(11.0, 0.0, -11.0), 0.85)
	add_tree_pine(Vector3(-11.0, 0.0, 11.0), 0.85)

	# Sodium Streetlamps
	_build_streetlamp(Vector3(-12.6, 0.0, -12.6))
	_build_streetlamp(Vector3(12.6, 0.0, -12.6))
	_build_streetlamp(Vector3(-12.6, 0.0, 12.6))
	_build_streetlamp(Vector3(12.6, 0.0, 12.6))


func _build_soviet_block(center: Vector3, size: Vector3, base_mat: String, along_x: bool) -> void:
	add_box(center + Vector3(0.0, 2.0, 0.0), Vector3(size.x, 4.0, size.z), base_mat, Vector3(0.25, 0.25, 0.25), true)
	var upper_h := size.y - 4.0
	add_box(center + Vector3(0.0, 4.0 + upper_h * 0.5, 0.0), Vector3(size.x, upper_h, size.z), "panel_facade_windows", Vector3(0.22, 0.22, 0.22), true)
	add_box(center + Vector3(0.0, size.y + 0.35, 0.0), Vector3(size.x + 0.5, 0.7, size.z + 0.5), "concrete_panel", Vector3(0.3, 0.3, 0.3), false)

	var sign_in := -1.0 if (center.z > 0.0 or center.x > 0.0) else 1.0
	for i in range(6):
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
	_add_local_box(root, Vector3(0.0, 0.15, 0.4), Vector3(3.4, 0.30, 2.0), conc, true)
	_add_local_box(root, Vector3(-1.6, 1.45, 0.4), Vector3(0.3, 2.6, 1.8), conc, true)
	_add_local_box(root, Vector3(1.6, 1.45, 0.4), Vector3(0.3, 2.6, 1.8), conc, true)
	_add_local_box(root, Vector3(0.0, 2.85, 0.5), Vector3(3.6, 0.24, 2.2), conc, true)
	_add_local_box(root, Vector3(0.0, 1.4, -0.55), Vector3(1.5, 2.4, 0.16), door, true)


func _build_carpet_rack(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)
	var rust := TextureFactory.get_material("metal_rust")
	var rug := TextureFactory.get_material("soviet_rug")
	_add_local_box(root, Vector3(-1.35, 1.15, 0.0), Vector3(0.14, 2.3, 0.14), rust, true)
	_add_local_box(root, Vector3(1.35, 1.15, 0.0), Vector3(0.14, 2.3, 0.14), rust, true)
	_add_local_box(root, Vector3(0.0, 2.25, 0.0), Vector3(2.85, 0.14, 0.14), rust, false)
	# Draped Soviet rug acting as chest-to-head visual/ballistic screen
	_add_local_box(root, Vector3(0.0, 1.45, 0.0), Vector3(2.35, 1.55, 0.16), rug, true)


func _build_metal_garage(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)
	var metal := TextureFactory.get_material("corrugated_metal", Vector3(0.6, 0.6, 0.6))
	var rust := TextureFactory.get_material("metal_rust")
	_add_local_box(root, Vector3(0.0, 1.25, 0.0), Vector3(3.0, 2.5, 4.6), metal, true)
	_add_local_box(root, Vector3(0.0, 2.58, 0.0), Vector3(3.2, 0.18, 4.8), rust, false)


func _build_substation(pos: Vector3) -> void:
	add_box(pos + Vector3(0.0, 1.65, 0.0), Vector3(3.8, 3.3, 3.8), "brick_soviet", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(0.0, 3.4, 0.0), Vector3(4.1, 0.26, 4.1), "concrete_panel", Vector3(0.4, 0.4, 0.4), false)
	add_box(pos + Vector3(0.0, 1.2, 1.92), Vector3(1.4, 2.2, 0.12), "metal_rust", Vector3.ONE, false)


func _build_pipe_cover(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)
	var conc := TextureFactory.get_material("concrete_panel", Vector3(0.5, 0.5, 0.5))
	var wood := TextureFactory.get_material("wood_worn")
	_add_local_box(root, Vector3(0.0, 0.52, -0.55), Vector3(3.4, 1.04, 0.95), conc, true)
	_add_local_box(root, Vector3(0.0, 0.52, 0.55), Vector3(3.4, 1.04, 0.95), conc, true)
	_add_local_box(root, Vector3(-0.3, 1.42, 0.0), Vector3(2.8, 0.84, 0.92), conc, true)
	_add_local_box(root, Vector3(1.8, 0.42, 0.0), Vector3(0.9, 0.84, 1.4), wood, true)


func _build_climbing_fort(pos: Vector3) -> void:
	add_box(pos + Vector3(0.0, 0.85, 0.0), Vector3(2.6, 1.7, 2.6), "playground_blue", Vector3(0.5, 0.5, 0.5), true)
	add_box(pos + Vector3(0.0, 2.4, -1.1), Vector3(2.6, 1.4, 0.25), "playground_yellow", Vector3.ONE, true)
	add_box(pos + Vector3(-1.1, 2.4, 0.0), Vector3(0.25, 1.4, 2.6), "playground_yellow", Vector3.ONE, true)
	add_box(pos + Vector3(0.0, 3.2, 0.0), Vector3(3.0, 0.25, 3.0), "playground_red", Vector3.ONE, true)
	add_box(pos + Vector3(1.8, 0.42, 0.0), Vector3(1.0, 0.84, 1.4), "wood_worn", Vector3.ONE, true)


func _build_swingset(pos: Vector3) -> void:
	add_box(pos + Vector3(-2.4, 1.6, 0.0), Vector3(0.22, 3.2, 0.22), "playground_red", Vector3.ONE, true)
	add_box(pos + Vector3(2.4, 1.6, 0.0), Vector3(0.22, 3.2, 0.22), "playground_red", Vector3.ONE, true)
	add_box(pos + Vector3(0.0, 3.15, 0.0), Vector3(5.2, 0.22, 0.22), "playground_yellow", Vector3.ONE, false)
	add_box(pos + Vector3(-0.9, 0.72, 0.0), Vector3(0.75, 0.10, 0.45), "wood_worn", Vector3.ONE, false)
	add_box(pos + Vector3(0.9, 0.72, 0.0), Vector3(0.75, 0.10, 0.45), "wood_worn", Vector3.ONE, false)
	add_box(pos + Vector3(0.0, 0.75, -2.0), Vector3(4.2, 1.5, 0.48), "concrete_panel", Vector3(0.4, 0.4, 0.4), true)


func _build_slide(pos: Vector3) -> void:
	add_box(pos + Vector3(0.0, 1.1, 0.0), Vector3(2.0, 2.2, 2.0), "playground_yellow", Vector3(0.5, 0.5, 0.5), true)
	var chute := add_box(pos + Vector3(-2.0, 0.95, 0.0), Vector3(3.0, 0.24, 1.2), "metal_rust", Vector3.ONE, true)
	chute.rotation_degrees.z = 26.0
	add_box(pos + Vector3(1.5, 0.55, 0.0), Vector3(1.1, 1.1, 1.2), "playground_blue", Vector3.ONE, true)


func _build_gazebo(pos: Vector3) -> void:
	add_box(pos + Vector3(0.0, 0.10, 0.0), Vector3(4.6, 0.20, 4.6), "wood_worn", Vector3(0.4, 0.4, 0.4), true)
	add_box(pos + Vector3(0.0, 0.65, 2.15), Vector3(4.4, 1.1, 0.26), "metal_green", Vector3.ONE, true)
	add_box(pos + Vector3(-2.15, 0.65, 0.0), Vector3(0.26, 1.1, 4.4), "metal_green", Vector3.ONE, true)
	for px: float in [-2.1, 2.1]:
		for pz: float in [-2.1, 2.1]:
			add_box(pos + Vector3(px, 1.5, pz), Vector3(0.24, 2.8, 0.24), "wood_worn", Vector3.ONE, true)
	add_box(pos + Vector3(0.0, 2.95, 0.0), Vector3(5.0, 0.28, 5.0), "metal_rust", Vector3(0.4, 0.4, 0.4), true)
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
	cop_spawns = [
		make_spawn(Vector3(-12.5, 0.2, -19.2), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-3.5, 0.2, -19.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(3.5, 0.2, -19.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(12.5, 0.2, -19.2), Vector3(0.0, 0.2, 0.0)),
	]
	gopnik_spawns = [
		make_spawn(Vector3(-12.5, 0.2, 19.2), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-3.5, 0.2, 19.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(3.5, 0.2, 19.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(12.5, 0.2, 19.2), Vector3(0.0, 0.2, 0.0)),
	]

	ffa_spawns = [
		make_spawn(Vector3(-13.5, 0.2, -19.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(0.0, 0.2, -19.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(19.2, 0.2, -12.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(14.0, 0.2, -2.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(13.5, 0.2, 19.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(0.0, 0.2, 19.5), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-19.2, 0.2, 12.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-14.0, 0.2, 2.5), Vector3(0.0, 0.2, 0.0)),
	]

	weapon_spawn_points = [
		Vector3(0.0, 0.2, -4.8),
		Vector3(0.0, 0.2, 4.8),
		Vector3(-13.6, 0.2, 0.0),
		Vector3(13.6, 0.2, 0.0),
		Vector3(-19.2, 0.2, -4.5),
		Vector3(19.2, 0.2, 4.5),
		Vector3(-3.5, 0.2, -13.6),
		Vector3(3.5, 0.2, 13.6),
	]

	consumable_spawn_points = [
		Vector3(-6.4, 0.25, 6.2),
		Vector3(4.2, 0.2, -4.5),
		Vector3(-4.2, 0.2, -4.0),
		Vector3(10.8, 0.2, 11.2),
		Vector3(-13.2, 0.2, -15.2),
		Vector3(13.2, 0.2, 15.2),
	]

	# Clean waypoint grid weaving around the vans, garages, substations & playground cover
	var w_nw := add_waypoint(Vector3(-13.8, 0.2, -14.8))
	var w_n := add_waypoint(Vector3(0.0, 0.2, -13.5))
	var w_n_back := add_waypoint(Vector3(0.0, 0.2, -19.0))
	var w_ne := add_waypoint(Vector3(13.8, 0.2, -14.8))
	var w_e := add_waypoint(Vector3(13.8, 0.2, 0.0))
	var w_se := add_waypoint(Vector3(13.8, 0.2, 14.8))
	var w_s := add_waypoint(Vector3(0.0, 0.2, 13.5))
	var w_s_back := add_waypoint(Vector3(0.0, 0.2, 19.0))
	var w_sw := add_waypoint(Vector3(-13.8, 0.2, 14.8))
	var w_w := add_waypoint(Vector3(-13.8, 0.2, 0.0))

	var w_cn := add_waypoint(Vector3(0.0, 0.2, -5.0))
	var w_cs := add_waypoint(Vector3(0.0, 0.2, 5.0))
	var w_cw := add_waypoint(Vector3(-5.0, 0.2, 0.0))
	var w_ce := add_waypoint(Vector3(5.0, 0.2, 0.0))
	var w_cnw := add_waypoint(Vector3(-3.5, 0.2, -9.2))
	var w_cne := add_waypoint(Vector3(3.5, 0.2, -9.2))
	var w_csw := add_waypoint(Vector3(-3.5, 0.2, 9.2))
	var w_cse := add_waypoint(Vector3(3.5, 0.2, 9.2))

	connect_waypoints(w_nw, w_n)
	connect_waypoints(w_n, w_ne)
	connect_waypoints(w_nw, w_n_back)
	connect_waypoints(w_n_back, w_ne)
	connect_waypoints(w_ne, w_e)
	connect_waypoints(w_e, w_se)
	connect_waypoints(w_se, w_s)
	connect_waypoints(w_s, w_sw)
	connect_waypoints(w_se, w_s_back)
	connect_waypoints(w_s_back, w_sw)
	connect_waypoints(w_sw, w_w)
	connect_waypoints(w_w, w_nw)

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
