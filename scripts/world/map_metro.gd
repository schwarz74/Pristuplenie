class_name MapMetro
extends MapBase
## Map 8: "Metro" (Soviet Underground Metro Station — HUGE 116m x 52m Multi-Level Palace)
## Monumental Stalinist Moscow Metro underground station (x: -58..+58, z: -26..+26, vault 10.5m)
## — larger than Airport!
## Zones:
##   - Grand Central Pylon Hall (x: -38..+38, z: -7.5..+7.5): Burgundy & cream Soviet marble arches,
##     warm golden chandeliers, illuminated red "M" route signs, benches & security barricades.
##   - North & South Boarding Platforms + Enterable Soviet Metro Trains (z = ±15.3):
##     Two 3-car walk-through turquoise-blue Ezh3/81-717 Soviet metro trains with open sliding doors,
##     vintage interiors & glowing headlights facing dark cast-iron tunnels.
##   - Outer Cast-Iron Maintenance Tunnels (z = ±22.2): Gritty ribbed subway tubing corridors.
##   - Central Transfer Overpass Bridge (y = 4.2): Elevated marble bridge spanning the entire station
##     and both trains with 4 smooth marble staircases from the central hall & service tunnels.
##   - West Ticket/Turnstile Mezzanine & East Transfer Concourse (y = 3.6):
##     Connected down to platform level by 6 wide ribbed Soviet escalator banks!

const CEIL_Y: float = 10.5
const BRIDGE_Y: float = 4.2
const MEZZ_Y: float = 3.6
const TRACK_Y: float = -1.1


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.05, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.43, 0.38)
	env.ambient_light_energy = 0.68
	env.fog_enabled = true
	env.fog_light_color = Color(0.16, 0.16, 0.18)
	env.fog_density = 0.0115

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)


func _build_map_geometry() -> void:
	# 1. Non-Overlapping Station Floors, Track Pits & Vaulted Subterranean Ceiling (116m x 52m)
	# Central Grand Hall + North & South Boarding Platforms (x: -40..+40, z: -13.4..+13.4)
	add_box(Vector3(0.0, -0.25, 0.0), Vector3(80.0, 0.5, 26.8), "metro_granite_floor", Vector3(0.18, 0.18, 0.18), true)
	# Yellow/white tactile platform warning edges along z = ±13.1
	add_box(Vector3(0.0, 0.015, -13.0), Vector3(80.0, 0.03, 0.8), "metro_platform_edge", Vector3(0.35, 0.35, 0.35), false)
	add_box(Vector3(0.0, 0.015, 13.0), Vector3(80.0, 0.03, 0.8), "metro_platform_edge", Vector3(0.35, 0.35, 0.35), false)

	# West & East Vestibule Ground Floors (x: -58..-40 and +40..+58, z: -26..+26)
	add_box(Vector3(-49.0, -0.25, 0.0), Vector3(18.0, 0.5, 52.0), "metro_granite_floor", Vector3(0.18, 0.18, 0.18), true)
	add_box(Vector3(49.0, -0.25, 0.0), Vector3(18.0, 0.5, 52.0), "metro_granite_floor", Vector3(0.18, 0.18, 0.18), true)

	# Outer Cast-Iron Maintenance & Service Tunnel Floors (x: -40..+40, z: -26..-18.2 and +18.2..+26)
	add_box(Vector3(0.0, -0.25, -22.1), Vector3(80.0, 0.5, 7.8), "asphalt", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(0.0, -0.25, 22.1), Vector3(80.0, 0.5, 7.8), "asphalt", Vector3(0.22, 0.22, 0.22), true)

	# Sunken North & South Track Pits (x: -40..+40, z: -18.2..-13.4 and +13.4..+18.2, y = -1.1)
	add_box(Vector3(0.0, TRACK_Y - 0.25, -15.8), Vector3(80.0, 0.5, 4.8), "metro_ballast", Vector3(0.28, 0.28, 0.28), true)
	add_box(Vector3(0.0, TRACK_Y - 0.25, 15.8), Vector3(80.0, 0.5, 4.8), "metro_ballast", Vector3(0.28, 0.28, 0.28), true)
	# Platform pit vertical skirt walls
	add_box(Vector3(0.0, TRACK_Y * 0.5, -13.45), Vector3(80.0, absf(TRACK_Y), 0.18), "granite_black", Vector3(0.3, 0.3, 0.3), true)
	add_box(Vector3(0.0, TRACK_Y * 0.5, 13.45), Vector3(80.0, absf(TRACK_Y), 0.18), "granite_black", Vector3(0.3, 0.3, 0.3), true)
	add_box(Vector3(0.0, TRACK_Y * 0.5, -18.15), Vector3(80.0, absf(TRACK_Y), 0.18), "metro_tunnel_wall", Vector3(0.3, 0.3, 0.3), true)
	add_box(Vector3(0.0, TRACK_Y * 0.5, 18.15), Vector3(80.0, absf(TRACK_Y), 0.18), "metro_tunnel_wall", Vector3(0.3, 0.3, 0.3), true)
	# Easy track-pit climb-out ramps at all 4 track ends (so nobody ever gets trapped on the rails!)
	add_ramp(Vector3(-35.5, TRACK_Y, -15.8), Vector3(-40.0, 0.0, -15.8), 4.2, "concrete_panel", 0.24)
	add_ramp(Vector3(35.5, TRACK_Y, -15.8), Vector3(40.0, 0.0, -15.8), 4.2, "concrete_panel", 0.24)
	add_ramp(Vector3(-35.5, TRACK_Y, 15.8), Vector3(-40.0, 0.0, 15.8), 4.2, "concrete_panel", 0.24)
	add_ramp(Vector3(35.5, TRACK_Y, 15.8), Vector3(40.0, 0.0, 15.8), 4.2, "concrete_panel", 0.24)

	# Vaulted Subterranean Station Ceiling + Decorative Coffered Stalinist Ribs
	add_box(Vector3(0.0, CEIL_Y + 0.3, 0.0), Vector3(118.0, 0.6, 54.0), "metro_marble_cream", Vector3(0.14, 0.14, 0.14), true)
	for rx: int in range(-48, 49, 8):
		add_box(Vector3(float(rx), CEIL_Y - 0.35, 0.0), Vector3(0.85, 0.70, 27.0), "metro_marble_cream", Vector3(0.25, 0.25, 0.25), false)
		add_box(Vector3(float(rx), CEIL_Y - 0.72, 0.0), Vector3(0.95, 0.14, 26.8), "soviet_gold", Vector3(0.4, 0.4, 0.4), false)

	# 2. Enclosing Subterranean Perimeter Walls
	# North & South Ribbed Cast-Iron Subway Tunnel Outer Walls (z = ±26)
	add_box(Vector3(0.0, CEIL_Y * 0.5, -26.2), Vector3(117.0, CEIL_Y, 0.6), "metro_tunnel_wall", Vector3(0.20, 0.20, 0.20), true)
	add_box(Vector3(0.0, CEIL_Y * 0.5, 26.2), Vector3(117.0, CEIL_Y, 0.6), "metro_tunnel_wall", Vector3(0.20, 0.20, 0.20), true)
	# West & East Grand Stalinist Marble End Walls (x = ±58)
	add_box(Vector3(-58.2, CEIL_Y * 0.5, 0.0), Vector3(0.6, CEIL_Y, 53.0), "metro_marble_red", Vector3(0.18, 0.18, 0.18), true)
	add_box(Vector3(58.2, CEIL_Y * 0.5, 0.0), Vector3(0.6, CEIL_Y, 53.0), "metro_marble_red", Vector3(0.18, 0.18, 0.18), true)
	# Giant Soviet Propaganda Banners & Illuminated Metro "M" Emblems on West & East Grand Walls!
	add_box(Vector3(-57.8, 7.6, 0.0), Vector3(0.16, 4.8, 8.2), "soviet_banner", Vector3.ONE, false)
	add_box(Vector3(57.8, 7.6, 0.0), Vector3(0.16, 4.8, 8.2), "soviet_banner", Vector3.ONE, false)
	add_box(Vector3(-57.8, 7.6, -15.0), Vector3(0.16, 3.2, 3.2), "metro_sign_m", Vector3.ONE, false)
	add_box(Vector3(-57.8, 7.6, 15.0), Vector3(0.16, 3.2, 3.2), "metro_sign_m", Vector3.ONE, false)
	add_box(Vector3(57.8, 7.6, -15.0), Vector3(0.16, 3.2, 3.2), "metro_sign_m", Vector3.ONE, false)
	add_box(Vector3(57.8, 7.6, 15.0), Vector3(0.16, 3.2, 3.2), "metro_sign_m", Vector3.ONE, false)

	# 3. Grand Stalinist Marble Pylons & Arches framing the Central Hall (z = ±7.2)
	_build_grand_marble_pylons()

	# 4. Ribbed Cast-Iron Track-Tunnel Partition Walls (z = ±18.2, with glowing maintenance doors)
	_build_tunnel_separators()

	# 5. TWO ENTERABLE 3-CAR SOVIET METRO TRAINS (Turquoise-Blue 81-717 / Ezh3!)
	_build_soviet_metro_train(Vector3(0.0, 0.0, -15.3), true)   # North train, doors open South (+Z) to North platform
	_build_soviet_metro_train(Vector3(0.0, 0.0, 15.3), false)   # South train, doors open North (-Z) to South platform

	# 6. CENTRAL TRANSFER OVERPASS BRIDGE (y = 4.2) + 4 Smooth Marble Staircases!
	_build_central_overpass_bridge()

	# 7. WEST TICKET/TURNSTILE MEZZANINE & EAST TRANSFER MEZZANINE (y = 3.6) + 6 Soviet Escalators!
	_build_end_mezzanines_and_escalators()

	# 8. Station Tactical Cover: Soviet Metro Kiosks, Security Barricades, Benches & Tunnel Crates
	_build_station_cover_props()

	# 9. Dramatic Subterranean Lighting: Golden Palace Chandeliers + Cool Tunnel/Train Lights!
	_build_metro_lighting()


func _build_grand_marble_pylons() -> void:
	# Iconic monumental Moscow Metro arch pylons at x = ±10, ±20, ±30 along z = ±7.2
	# (Leaves x = -10..+10 completely open for the Central Overpass Nave!)
	for px: float in [-30.0, -20.0, -10.0, 10.0, 20.0, 30.0]:
		for pz: float in [-7.2, 7.2]:
			# Black granite base plinth + thick burgundy marble pier + cream capital + gold trim
			add_box(Vector3(px, 0.55, pz), Vector3(3.6, 1.10, 2.2), "granite_black", Vector3(0.35, 0.35, 0.35), true)
			add_box(Vector3(px, 3.65, pz), Vector3(3.2, 5.10, 1.9), "metro_marble_red", Vector3(0.30, 0.30, 0.30), true)
			add_box(Vector3(px, 6.45, pz), Vector3(3.5, 0.50, 2.1), "soviet_gold", Vector3(0.4, 0.4, 0.4), false)
			add_box(Vector3(px, 8.60, pz), Vector3(3.6, 3.80, 2.1), "metro_marble_cream", Vector3(0.28, 0.28, 0.28), true)
	# Overhead vaulted arch beams linking the pylons along z = ±7.2
	for span_x: float in [-25.0, -15.0, 15.0, 25.0]:
		for pz2: float in [-7.2, 7.2]:
			add_box(Vector3(span_x, 8.4, pz2), Vector3(7.2, 4.2, 1.8), "metro_marble_cream", Vector3(0.25, 0.25, 0.25), false)
			add_box(Vector3(span_x, 6.25, pz2), Vector3(7.2, 0.22, 1.9), "soviet_gold", Vector3(0.4, 0.4, 0.4), false)
	# Illuminated station route & "M" signs suspended between pylons
	for sx: float in [-25.0, -15.0, 15.0, 25.0]:
		add_box(Vector3(sx, 5.4, -7.2), Vector3(3.2, 0.9, 0.30), "metro_sign_m", Vector3.ONE, false)
		add_box(Vector3(sx, 5.4, 7.2), Vector3(3.2, 0.9, 0.30), "metro_sign_m", Vector3.ONE, false)


func _build_tunnel_separators() -> void:
	# Ribbed cast-iron walls at z = ±18.4 separating the tracks from the outer maintenance tunnels
	# (with clean overhead arch openings at x = -5.5..+5.5 so the Overpass Bridge passes cleanly through!)
	for sign_z: float in [-1.0, 1.0]:
		var wz := sign_z * 18.35
		add_box(Vector3(-22.5, CEIL_Y * 0.5, wz), Vector3(34.0, CEIL_Y, 0.55), "metro_tunnel_wall", Vector3(0.22, 0.22, 0.22), true)
		add_box(Vector3(22.5, CEIL_Y * 0.5, wz), Vector3(34.0, CEIL_Y, 0.55), "metro_tunnel_wall", Vector3(0.22, 0.22, 0.22), true)
		# Lower wall below Overpass Bridge in center (z = ±18.35, y = 0..3.8)
		add_box(Vector3(0.0, 1.9, wz), Vector3(11.0, 3.8, 0.55), "metro_tunnel_wall", Vector3(0.22, 0.22, 0.22), true)
		# Glowing emergency red bulkhead strips inside the maintenance tunnels
		for bx: float in [-32.0, -16.0, 16.0, 32.0]:
			add_box(Vector3(bx, 3.1, sign_z * 18.72), Vector3(1.2, 0.28, 0.12), "metro_sign_m", Vector3.ONE, false)


func _build_soviet_metro_train(center: Vector3, open_south: bool) -> void:
	## Builds a 3-car enterable Soviet Moscow Metro train (46m total length, walk-through cars!).
	## open_south = true -> North train facing North platform (+Z); false -> South train facing South platform (-Z).
	var door_side := 1.0 if open_south else -1.0
	var far_side := -door_side
	var car_centers_x: Array[float] = [-15.5, 0.0, 15.5]
	var car_len := 14.8
	var car_w := 3.4
	var car_h := 3.25
	var floor_y := 0.05

	var seat_mat := TextureFactory.make_solid_material(Color(0.38, 0.21, 0.13), 0.78, 0.05)
	var headlight_mat := StandardMaterial3D.new()
	headlight_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	headlight_mat.albedo_color = Color(1.0, 0.94, 0.72)

	for ci in range(car_centers_x.size()):
		var cx := car_centers_x[ci]
		var car_pos := Vector3(cx, 0.0, center.z)

		# Walkable car floor + seamless threshold bridge extending to the platform edge (z = ±13.4)
		add_box(car_pos + Vector3(0.0, floor_y - 0.12, 0.0), Vector3(car_len, 0.24, car_w), "linoleum", Vector3(0.45, 0.45, 0.45), true)
		add_box(car_pos + Vector3(0.0, floor_y - 0.12, door_side * (car_w * 0.5 + 0.18)), Vector3(car_len - 0.6, 0.22, 0.42), "gun_metal", Vector3(0.5, 0.5, 0.5), true)
		# Car roof slab
		add_box(car_pos + Vector3(0.0, car_h, 0.0), Vector3(car_len + 0.1, 0.24, car_w + 0.1), "metro_train_blue", Vector3(0.3, 0.3, 0.3), true)
		# Lower undercarriage skirt down into the track pit
		add_box(car_pos + Vector3(0.0, TRACK_Y * 0.5, 0.0), Vector3(car_len - 0.4, absf(TRACK_Y) - 0.1, car_w - 0.4), "gun_metal", Vector3(0.4, 0.4, 0.4), true)

		# Far-side exterior/interior solid wall with Soviet window frames
		add_box(car_pos + Vector3(0.0, 0.65, far_side * (car_w * 0.5 - 0.10)), Vector3(car_len, 1.20, 0.20), "metro_train_blue", Vector3(0.35, 0.35, 0.35), true)
		add_box(car_pos + Vector3(0.0, 2.75, far_side * (car_w * 0.5 - 0.10)), Vector3(car_len, 0.85, 0.20), "metro_train_blue", Vector3(0.35, 0.35, 0.35), true)
		add_box(car_pos + Vector3(0.0, 1.80, far_side * (car_w * 0.5 - 0.10)), Vector3(car_len, 1.15, 0.12), "glass_dark", Vector3.ONE, true)
		# Vintage Soviet brown leatherette passenger bench along the far wall
		add_box_mat(car_pos + Vector3(0.0, 0.48, far_side * (car_w * 0.5 - 0.52)), Vector3(car_len - 1.6, 0.46, 0.62), seat_mat, true)

		# Platform-facing wall with 3 WIDE OPEN SLIDING DOORS per car (x offsets: -4.2, 0.0, +4.2, door width 2.2m)!
		var door_z := door_side * (car_w * 0.5 - 0.10)
		# Header lintel above all 3 open doors
		add_box(car_pos + Vector3(0.0, 2.75, door_z), Vector3(car_len, 0.86, 0.20), "metro_train_blue", Vector3(0.35, 0.35, 0.35), true)
		# 4 Solid wall piers between the 3 open doors (full-height cover + short interior seats!)
		for pier_x: float in [-6.35, -2.10, 2.10, 6.35]:
			var pier_w := 2.10 if absf(pier_x) > 4.0 else 2.00
			add_box(car_pos + Vector3(pier_x, 1.20, door_z), Vector3(pier_w, 2.30, 0.20), "metro_train_blue", Vector3(0.4, 0.4, 0.4), true)
			if absf(pier_x) < 4.0:
				add_box_mat(car_pos + Vector3(pier_x, 0.48, door_side * (car_w * 0.5 - 0.48)), Vector3(1.80, 0.46, 0.52), seat_mat, true)

		# Walk-through inter-car bulkhead doorways (open 2.0m gangway between cars!)
		if ci > 0:
			# Connect car to previous car seamlessly
			add_box(Vector3(cx - car_len * 0.5 - 0.35, floor_y - 0.12, center.z), Vector3(0.9, 0.24, 2.2), "gun_metal", Vector3.ONE, true)
			add_box(Vector3(cx - car_len * 0.5, 1.60, center.z - 1.32), Vector3(0.24, 3.1, 0.76), "metro_train_interior", Vector3(0.4, 0.4, 0.4), true)
			add_box(Vector3(cx - car_len * 0.5, 1.60, center.z + 1.32), Vector3(0.24, 3.1, 0.76), "metro_train_interior", Vector3(0.4, 0.4, 0.4), true)
			add_box(Vector3(cx - car_len * 0.5, 2.75, center.z), Vector3(0.24, 0.85, 2.0), "metro_train_interior", Vector3(0.4, 0.4, 0.4), true)
		else:
			# West Train Nose / Driver Cab Front + Twin Glowing Headlights!
			add_box(car_pos + Vector3(-car_len * 0.5, 1.60, 0.0), Vector3(0.32, 3.1, car_w), "metro_train_blue", Vector3(0.35, 0.35, 0.35), true)
			add_box(car_pos + Vector3(-car_len * 0.5 - 0.18, 1.95, 0.0), Vector3(0.10, 1.0, 2.6), "glass_dark", Vector3.ONE, false)
			add_box_mat(car_pos + Vector3(-car_len * 0.5 - 0.20, 0.85, -0.95), Vector3(0.12, 0.36, 0.36), headlight_mat, false)
			add_box_mat(car_pos + Vector3(-car_len * 0.5 - 0.20, 0.85, 0.95), Vector3(0.12, 0.36, 0.36), headlight_mat, false)
			add_omni_lamp(car_pos + Vector3(-car_len * 0.5 - 2.2, 1.3, 0.0), Color(1.0, 0.92, 0.68), 2.2, 16.0, Vector3.ZERO)

		if ci < car_centers_x.size() - 1:
			add_box(Vector3(cx + car_len * 0.5, 1.60, center.z - 1.32), Vector3(0.24, 3.1, 0.76), "metro_train_interior", Vector3(0.4, 0.4, 0.4), true)
			add_box(Vector3(cx + car_len * 0.5, 1.60, center.z + 1.32), Vector3(0.24, 3.1, 0.76), "metro_train_interior", Vector3(0.4, 0.4, 0.4), true)
			add_box(Vector3(cx + car_len * 0.5, 2.75, center.z), Vector3(0.24, 0.85, 2.0), "metro_train_interior", Vector3(0.4, 0.4, 0.4), true)
		else:
			# East Train Nose / Tail + Glowing Lamps!
			add_box(car_pos + Vector3(car_len * 0.5, 1.60, 0.0), Vector3(0.32, 3.1, car_w), "metro_train_blue", Vector3(0.35, 0.35, 0.35), true)
			add_box(car_pos + Vector3(car_len * 0.5 + 0.18, 1.95, 0.0), Vector3(0.10, 1.0, 2.6), "glass_dark", Vector3.ONE, false)
			add_box_mat(car_pos + Vector3(car_len * 0.5 + 0.20, 0.85, -0.95), Vector3(0.12, 0.36, 0.36), headlight_mat, false)
			add_box_mat(car_pos + Vector3(car_len * 0.5 + 0.20, 0.85, 0.95), Vector3(0.12, 0.36, 0.36), headlight_mat, false)
			add_omni_lamp(car_pos + Vector3(car_len * 0.5 + 2.2, 1.3, 0.0), Color(1.0, 0.92, 0.68), 2.2, 16.0, Vector3.ZERO)

		# Warm vintage interior carriage fluorescent lamp
		add_omni_lamp(car_pos + Vector3(0.0, 2.80, 0.0), Color(1.0, 0.90, 0.66), 1.45, 11.0, Vector3(2.4, 0.08, 0.32))


func _build_central_overpass_bridge() -> void:
	# Elevated Moscow Metro Transfer Overpass spanning North<->South right over the grand hall & trains!
	# Bridge deck: x in [-5.5, +5.5] (w=11.0), z in [-25.6, +25.6] (d=51.2), top surface at y = BRIDGE_Y = 4.2
	add_box(Vector3(0.0, BRIDGE_Y - 0.20, 0.0), Vector3(11.0, 0.40, 51.2), "metro_granite_floor", Vector3(0.24, 0.24, 0.24), true)
	# Ornate marble & gold bridge fascia trim
	add_box(Vector3(-5.55, BRIDGE_Y - 0.18, 0.0), Vector3(0.18, 0.55, 51.2), "metro_marble_red", Vector3(0.3, 0.3, 0.3), false)
	add_box(Vector3(5.55, BRIDGE_Y - 0.18, 0.0), Vector3(0.18, 0.55, 51.2), "metro_marble_red", Vector3(0.3, 0.3, 0.3), false)

	# Chest-high protective burgundy marble parapets on West & East sides of the Overpass
	# (leaving clean openings at z = 0 for Central stairs, z = -22.2 for North tunnel stair, z = +22.2 for South tunnel stair!)
	# West edge (x = -5.35): open at z = -1.9..+1.9 and z = -23.9..-20.5
	add_box(Vector3(-5.35, BRIDGE_Y + 0.58, -11.2), Vector3(0.34, 1.16, 18.2), "metro_marble_red", Vector3(0.35, 0.35, 0.35), true)
	add_box(Vector3(-5.35, BRIDGE_Y + 0.58, 13.7), Vector3(0.34, 1.16, 23.2), "metro_marble_red", Vector3(0.35, 0.35, 0.35), true)
	# East edge (x = +5.35): open at z = -1.9..+1.9 and z = +20.5..+23.9
	add_box(Vector3(5.35, BRIDGE_Y + 0.58, -13.7), Vector3(0.34, 1.16, 23.2), "metro_marble_red", Vector3(0.35, 0.35, 0.35), true)
	add_box(Vector3(5.35, BRIDGE_Y + 0.58, 11.2), Vector3(0.34, 1.16, 18.2), "metro_marble_red", Vector3(0.35, 0.35, 0.35), true)

	# Central Overpass Tactical Cover: Soviet Information Kiosk & Marble Dividers up on the bridge
	add_box(Vector3(0.0, BRIDGE_Y + 1.10, -11.0), Vector3(2.8, 2.20, 1.6), "metro_marble_cream", Vector3(0.35, 0.35, 0.35), true)
	add_box(Vector3(0.0, BRIDGE_Y + 1.10, 11.0), Vector3(2.8, 2.20, 1.6), "metro_marble_cream", Vector3(0.35, 0.35, 0.35), true)
	add_sandbag_wall(Vector3(0.0, BRIDGE_Y, 0.0), 90.0, 3.6, 1.15)

	# 4 Smooth Marble Staircases ascending from Ground Level (y = 0.0) up to Overpass Bridge (y = 4.2)!
	add_staircase(Vector3(-15.5, 0.0, 0.0), Vector3(-5.5, BRIDGE_Y, 0.0), 3.6, "metro_marble_cream", 15, true, "metro_marble_red")
	add_staircase(Vector3(15.5, 0.0, 0.0), Vector3(5.5, BRIDGE_Y, 0.0), 3.6, "metro_marble_cream", 15, true, "metro_marble_red")
	add_staircase(Vector3(-15.5, 0.0, -22.2), Vector3(-5.5, BRIDGE_Y, -22.2), 3.2, "concrete_panel", 15, true, "metal_rust")
	add_staircase(Vector3(15.5, 0.0, 22.2), Vector3(5.5, BRIDGE_Y, 22.2), 3.2, "concrete_panel", 15, true, "metal_rust")


func _build_end_mezzanines_and_escalators() -> void:
	# WEST TICKET / TURNSTILE MEZZANINE (x: -58..-48, z: -25.8..+25.8, y = MEZZ_Y = 3.6)
	add_box(Vector3(-53.0, MEZZ_Y - 0.20, 0.0), Vector3(10.0, 0.40, 51.6), "metro_granite_floor", Vector3(0.22, 0.22, 0.22), true)
	# EAST TRANSFER CONCOURSE MEZZANINE (x: +48..+58, z: -25.8..+25.8, y = MEZZ_Y = 3.6)
	add_box(Vector3(53.0, MEZZ_Y - 0.20, 0.0), Vector3(10.0, 0.40, 51.6), "metro_granite_floor", Vector3(0.22, 0.22, 0.22), true)

	# 6 Iconic Soviet Ribbed Escalator Banks (3 on West, 3 on East, at z = -11.0, 0.0, +11.0 — aligned cleanly with platforms!)
	for ez: float in [-11.0, 0.0, 11.0]:
		add_staircase(Vector3(-40.0, 0.0, ez), Vector3(-48.0, MEZZ_Y, ez), 3.4, "escalator_steps", 14, true, "granite_black")
		add_staircase(Vector3(40.0, 0.0, ez), Vector3(48.0, MEZZ_Y, ez), 3.4, "escalator_steps", 14, true, "granite_black")

	# Protective Marble Balustrades between the 3 Escalator Openings on both Mezzanines
	for mz_spec: Array in [[-19.5, 12.2], [-5.5, 7.2], [5.5, 7.2], [19.5, 12.2]]:
		var mz: float = float(mz_spec[0])
		var seg_len: float = float(mz_spec[1])
		add_box(Vector3(-48.15, MEZZ_Y + 0.58, mz), Vector3(0.32, 1.16, seg_len), "metro_marble_red", Vector3(0.35, 0.35, 0.35), true)
		add_box(Vector3(48.15, MEZZ_Y + 0.58, mz), Vector3(0.32, 1.16, seg_len), "metro_marble_red", Vector3(0.35, 0.35, 0.35), true)

	# Classic Soviet Metro Coin-Op Turnstile Barriers & Ticket Booths on West & East Mezzanines!
	for mx_side: float in [-1.0, 1.0]:
		var tx := mx_side * 52.8
		# Two manned Soviet ticket / militsiya glass booths
		add_box(Vector3(tx, MEZZ_Y + 1.25, -19.5), Vector3(3.2, 2.5, 4.0), "metro_marble_cream", Vector3(0.4, 0.4, 0.4), true)
		add_box(Vector3(tx, MEZZ_Y + 1.25, 19.5), Vector3(3.2, 2.5, 4.0), "metro_marble_cream", Vector3(0.4, 0.4, 0.4), true)
		# Row of Soviet green-metal turnstile islands (waist-high crouch cover with generous walk-through lanes!)
		for tz: float in [-9.0, -4.5, 4.5, 9.0]:
			add_box(Vector3(mx_side * 51.8, MEZZ_Y + 0.52, tz), Vector3(1.6, 1.04, 1.4), "metal_green", Vector3(0.5, 0.5, 0.5), true)
		# Central mezzanine banner pillar
		add_box(Vector3(mx_side * 54.0, MEZZ_Y + 1.45, 0.0), Vector3(1.8, 2.9, 3.2), "metro_marble_red", Vector3(0.35, 0.35, 0.35), true)


func _build_station_cover_props() -> void:
	# Central Grand Hall Cover (breaks the 76m hall into rich CQB/mid-range skirmish pockets!)
	# Soviet Newspaper/Token Kiosks at x = ±25, z = 0
	for kx: float in [-25.0, 25.0]:
		add_box(Vector3(kx, 1.25, 0.0), Vector3(3.8, 2.5, 2.8), "metro_marble_red", Vector3(0.4, 0.4, 0.4), true)
		add_box(Vector3(kx, 2.65, 0.0), Vector3(4.2, 0.35, 3.2), "soviet_gold", Vector3(0.4, 0.4, 0.4), false)
		add_box(Vector3(kx, 1.45, -1.44), Vector3(2.4, 0.95, 0.08), "window_lit", Vector3.ONE, false)
		add_box(Vector3(kx, 1.45, 1.44), Vector3(2.4, 0.95, 0.08), "window_lit", Vector3.ONE, false)

	# Militsiya Underground Checkpoint Sandbag Emplacements & Benches
	add_sandbag_wall(Vector3(-34.5, 0.0, -3.2), 78.0, 3.6, 1.20)
	add_sandbag_wall(Vector3(-34.5, 0.0, 3.2), -78.0, 3.6, 1.20)
	add_sandbag_wall(Vector3(34.5, 0.0, -3.2), -78.0, 3.6, 1.20)
	add_sandbag_wall(Vector3(34.5, 0.0, 3.2), 78.0, 3.6, 1.20)
	add_sandbag_wall(Vector3(-18.5, 0.0, -3.6), 14.0, 3.2, 1.18)
	add_sandbag_wall(Vector3(18.5, 0.0, 3.6), -14.0, 3.2, 1.18)

	# Classic Soviet Metro Platform Benches & Marble Bollards
	for bx: float in [-25.0, -15.0, 0.0, 15.0, 25.0]:
		add_bench(Vector3(bx, 0.0, -10.5), 0.0)
		add_bench(Vector3(bx, 0.0, 10.5), 180.0)
	# Cover crate stacks in the North & South Cast-Iron Maintenance Tunnels & Vestibules
	add_crate_stack(Vector3(-28.0, 0.0, -22.8), 16.0)
	add_crate_stack(Vector3(18.0, 0.0, -21.4), -22.0)
	add_crate_stack(Vector3(30.0, 0.0, -23.0), 10.0)
	add_crate_stack(Vector3(-18.0, 0.0, 21.4), 24.0)
	add_crate_stack(Vector3(-30.0, 0.0, 23.0), -12.0)
	add_crate_stack(Vector3(28.0, 0.0, 22.8), -18.0)
	add_crate_stack(Vector3(-42.5, 0.0, -7.2), 20.0)
	add_crate_stack(Vector3(-42.5, 0.0, 7.2), -20.0)
	add_crate_stack(Vector3(42.5, 0.0, -7.2), -20.0)
	add_crate_stack(Vector3(42.5, 0.0, 7.2), 20.0)


func _build_metro_lighting() -> void:
	# 1. Grand Stalinist Palace Chandeliers hanging along the Central Hall & Overpass!
	for cx: float in [-32.0, -20.0, -8.0, 8.0, 20.0, 32.0]:
		add_box(Vector3(cx, CEIL_Y - 1.1, 0.0), Vector3(0.24, 1.8, 0.24), "soviet_gold", Vector3.ONE, false)
		add_box(Vector3(cx, CEIL_Y - 2.0, 0.0), Vector3(2.4, 0.28, 2.4), "soviet_gold", Vector3.ONE, false)
		add_box(Vector3(cx, CEIL_Y - 2.25, 0.0), Vector3(1.8, 0.36, 1.8), "metro_chandelier_glow", Vector3.ONE, false)
		add_omni_lamp(Vector3(cx, CEIL_Y - 2.6, 0.0), Color(1.0, 0.85, 0.56), 2.5, 24.0, Vector3.ZERO)

	# 2. Platform Overhead Cove Lighting (warm-white Soviet station sconces along z = ±10.8)
	for px: float in [-34.0, -18.0, 0.0, 18.0, 34.0]:
		add_omni_lamp(Vector3(px, 6.8, -10.8), Color(0.95, 0.90, 0.78), 1.9, 20.0, Vector3(1.8, 0.14, 0.45))
		add_omni_lamp(Vector3(px, 6.8, 10.8), Color(0.95, 0.90, 0.78), 1.9, 20.0, Vector3(1.8, 0.14, 0.45))

	# 3. Gritty Cool-Greenish Industrial Lamps in the Outer Cast-Iron Maintenance Tunnels!
	for tx: float in [-36.0, -22.0, -8.0, 8.0, 22.0, 36.0]:
		add_omni_lamp(Vector3(tx, 5.2, -22.2), Color(0.68, 0.86, 0.78), 1.45, 16.0, Vector3(1.2, 0.12, 0.28))
		add_omni_lamp(Vector3(tx, 5.2, 22.2), Color(0.68, 0.86, 0.78), 1.45, 16.0, Vector3(1.2, 0.12, 0.28))

	# 4. West & East Escalator Concourse & Mezzanine Lamps
	for mx: float in [-52.0, 52.0]:
		for mz: float in [-16.0, 0.0, 16.0]:
			add_omni_lamp(Vector3(mx, CEIL_Y - 1.4, mz), Color(1.0, 0.86, 0.62), 2.3, 22.0, Vector3(1.4, 0.18, 1.4))


func _define_spawns_and_nav() -> void:
	# TDM: Russian Cops breach from West Ticket/Turnstile Mezzanine; Gopniks defend from East Transfer Concourse
	cop_spawns = [
		make_spawn(Vector3(-54.5, MEZZ_Y + 0.2, -14.0), Vector3(0.0, MEZZ_Y + 0.2, 0.0)),
		make_spawn(Vector3(-50.5, MEZZ_Y + 0.2, -4.0), Vector3(0.0, MEZZ_Y + 0.2, 0.0)),
		make_spawn(Vector3(-50.5, MEZZ_Y + 0.2, 4.0), Vector3(0.0, MEZZ_Y + 0.2, 0.0)),
		make_spawn(Vector3(-54.5, MEZZ_Y + 0.2, 14.0), Vector3(0.0, MEZZ_Y + 0.2, 0.0)),
	]
	gopnik_spawns = [
		make_spawn(Vector3(54.5, MEZZ_Y + 0.2, -14.0), Vector3(0.0, MEZZ_Y + 0.2, 0.0)),
		make_spawn(Vector3(50.5, MEZZ_Y + 0.2, -4.0), Vector3(0.0, MEZZ_Y + 0.2, 0.0)),
		make_spawn(Vector3(50.5, MEZZ_Y + 0.2, 4.0), Vector3(0.0, MEZZ_Y + 0.2, 0.0)),
		make_spawn(Vector3(54.5, MEZZ_Y + 0.2, 14.0), Vector3(0.0, MEZZ_Y + 0.2, 0.0)),
	]

	ffa_spawns = [
		make_spawn(Vector3(-54.0, MEZZ_Y + 0.2, -14.0), Vector3(0.0, MEZZ_Y + 0.2, 0.0)),
		make_spawn(Vector3(-54.0, MEZZ_Y + 0.2, 14.0), Vector3(0.0, MEZZ_Y + 0.2, 0.0)),
		make_spawn(Vector3(54.0, MEZZ_Y + 0.2, -14.0), Vector3(0.0, MEZZ_Y + 0.2, 0.0)),
		make_spawn(Vector3(54.0, MEZZ_Y + 0.2, 14.0), Vector3(0.0, MEZZ_Y + 0.2, 0.0)),
		make_spawn(Vector3(-34.0, 0.2, -22.2), Vector3(0.0, 0.2, -22.2)),
		make_spawn(Vector3(34.0, 0.2, 22.2), Vector3(0.0, 0.2, 22.2)),
		make_spawn(Vector3(-25.0, 0.2, -10.5), Vector3(0.0, 0.2, -10.5)),
		make_spawn(Vector3(25.0, 0.2, 10.5), Vector3(0.0, 0.2, 10.5)),
		make_spawn(Vector3(0.0, BRIDGE_Y + 0.2, -16.0), Vector3(0.0, BRIDGE_Y + 0.2, 0.0)),
		make_spawn(Vector3(0.0, BRIDGE_Y + 0.2, 16.0), Vector3(0.0, BRIDGE_Y + 0.2, 0.0)),
		make_spawn(Vector3(-15.5, 0.25, -15.3), Vector3(0.0, 0.25, -15.3)),
		make_spawn(Vector3(15.5, 0.25, 15.3), Vector3(0.0, 0.25, 15.3)),
	]

	# 14 Weapon Pickups across Trains, Central Hall, Overpass Bridge, Tunnels & Mezzanines!
	weapon_spawn_points = [
		Vector3(0.0, BRIDGE_Y + 0.2, -4.5),     # Central Overpass North
		Vector3(0.0, BRIDGE_Y + 0.2, 4.5),      # Central Overpass South
		Vector3(0.0, 0.25, -15.3),              # Inside North Metro Train middle car!
		Vector3(0.0, 0.25, 15.3),               # Inside South Metro Train middle car!
		Vector3(-20.0, 0.2, 0.0),               # Central Hall West
		Vector3(20.0, 0.2, 0.0),                # Central Hall East
		Vector3(-25.0, 0.2, -10.2),             # North Platform West
		Vector3(25.0, 0.2, 10.2),               # South Platform East
		Vector3(-24.0, 0.2, -22.2),             # North Maintenance Tunnel
		Vector3(24.0, 0.2, 22.2),               # South Maintenance Tunnel
		Vector3(-51.0, MEZZ_Y + 0.2, 0.0),      # West Turnstile Mezzanine
		Vector3(51.0, MEZZ_Y + 0.2, 0.0),       # East Transfer Mezzanine
		Vector3(-42.0, 0.2, -14.0),             # West Escalator Base North
		Vector3(42.0, 0.2, 14.0),               # East Escalator Base South
	]

	# 10 Consumable Pickups (Vodka & Cigarettes)
	consumable_spawn_points = [
		Vector3(-15.5, 0.25, -15.3),            # North Train West Car
		Vector3(15.5, 0.25, 15.3),              # South Train East Car
		Vector3(-25.0, 0.2, -3.5),              # West Kiosk flank
		Vector3(25.0, 0.2, 3.5),                # East Kiosk flank
		Vector3(0.0, BRIDGE_Y + 0.2, -21.5),    # Overpass North Landing
		Vector3(0.0, BRIDGE_Y + 0.2, 21.5),     # Overpass South Landing
		Vector3(12.0, 0.2, -22.2),              # North Tunnel East
		Vector3(-12.0, 0.2, 22.2),              # South Tunnel West
		Vector3(-53.0, MEZZ_Y + 0.2, -10.5),    # West Mezzanine
		Vector3(53.0, MEZZ_Y + 0.2, 10.5),      # East Mezzanine
	]

	# =========================================================================
	# MULTI-LEVEL ASTAR3D WAYPOINT GRAPH (Hall, Platforms, Trains, Tunnels, Overpass & Mezzanines!)
	# =========================================================================

	# 1. West Mezzanine (y = 3.8) + 3 Escalators down to West Vestibule (x = -39.5, aligned with z = ±11, 0)
	var my := MEZZ_Y + 0.2
	var wm_n := add_waypoint(Vector3(-50.5, my, -11.0))
	var wm_c := add_waypoint(Vector3(-50.5, my, 0.0))
	var wm_s := add_waypoint(Vector3(-50.5, my, 11.0))
	connect_waypoints(wm_n, wm_c)
	connect_waypoints(wm_c, wm_s)

	var we_n_m := add_waypoint(Vector3(-44.0, my * 0.5, -11.0))
	var we_c_m := add_waypoint(Vector3(-44.0, my * 0.5, 0.0))
	var we_s_m := add_waypoint(Vector3(-44.0, my * 0.5, 11.0))
	var wv_n := add_waypoint(Vector3(-39.0, 0.2, -11.0))
	var wv_nt_turn := add_waypoint(Vector3(-41.5, 0.2, -11.0))
	var wv_nt := add_waypoint(Vector3(-41.5, 0.2, -22.2))
	var wv_c := add_waypoint(Vector3(-39.0, 0.2, 0.0))
	var wv_s := add_waypoint(Vector3(-39.0, 0.2, 11.0))
	var wv_st_turn := add_waypoint(Vector3(-41.5, 0.2, 11.0))
	var wv_st := add_waypoint(Vector3(-41.5, 0.2, 22.2))
	connect_waypoints(wm_n, we_n_m)
	connect_waypoints(we_n_m, wv_n)
	connect_waypoints(wm_c, we_c_m)
	connect_waypoints(we_c_m, wv_c)
	connect_waypoints(wm_s, we_s_m)
	connect_waypoints(we_s_m, wv_s)
	connect_waypoints(wv_nt, wv_nt_turn)
	connect_waypoints(wv_nt_turn, wv_n)
	connect_waypoints(wv_n, wv_c)
	connect_waypoints(wv_c, wv_s)
	connect_waypoints(wv_s, wv_st_turn)
	connect_waypoints(wv_st_turn, wv_st)

	# 2. East Mezzanine (y = 3.8) + 3 Escalators down to East Vestibule (x = +39.0)
	var em_n := add_waypoint(Vector3(50.5, my, -11.0))
	var em_c := add_waypoint(Vector3(50.5, my, 0.0))
	var em_s := add_waypoint(Vector3(50.5, my, 11.0))
	connect_waypoints(em_n, em_c)
	connect_waypoints(em_c, em_s)

	var ee_n_m := add_waypoint(Vector3(44.0, my * 0.5, -11.0))
	var ee_c_m := add_waypoint(Vector3(44.0, my * 0.5, 0.0))
	var ee_s_m := add_waypoint(Vector3(44.0, my * 0.5, 11.0))
	var ev_n := add_waypoint(Vector3(39.0, 0.2, -11.0))
	var ev_nt_turn := add_waypoint(Vector3(41.5, 0.2, -11.0))
	var ev_nt := add_waypoint(Vector3(41.5, 0.2, -22.2))
	var ev_c := add_waypoint(Vector3(39.0, 0.2, 0.0))
	var ev_s := add_waypoint(Vector3(39.0, 0.2, 11.0))
	var ev_st_turn := add_waypoint(Vector3(41.5, 0.2, 11.0))
	var ev_st := add_waypoint(Vector3(41.5, 0.2, 22.2))
	connect_waypoints(em_n, ee_n_m)
	connect_waypoints(ee_n_m, ev_n)
	connect_waypoints(em_c, ee_c_m)
	connect_waypoints(ee_c_m, ev_c)
	connect_waypoints(em_s, ee_s_m)
	connect_waypoints(ee_s_m, ev_s)
	connect_waypoints(ev_nt, ev_nt_turn)
	connect_waypoints(ev_nt_turn, ev_n)
	connect_waypoints(ev_n, ev_c)
	connect_waypoints(ev_c, ev_s)
	connect_waypoints(ev_s, ev_st_turn)
	connect_waypoints(ev_st_turn, ev_st)

	# 3. Central Grand Hall Spine (z = 0 & ±3.6 around kiosks)
	var ch_w := add_waypoint(Vector3(-30.0, 0.2, 0.0))
	var ch_wn := add_waypoint(Vector3(-25.0, 0.2, -3.8))
	var ch_ws := add_waypoint(Vector3(-25.0, 0.2, 3.8))
	var ch_m_w := add_waypoint(Vector3(-16.5, 0.2, 0.0))   # Foot of West Overpass stair
	var ch_cn := add_waypoint(Vector3(0.0, 0.2, -4.5))     # Under Overpass North
	var ch_cs := add_waypoint(Vector3(0.0, 0.2, 4.5))      # Under Overpass South
	var ch_m_e := add_waypoint(Vector3(16.5, 0.2, 0.0))    # Foot of East Overpass stair
	var ch_en := add_waypoint(Vector3(25.0, 0.2, -3.8))
	var ch_es := add_waypoint(Vector3(25.0, 0.2, 3.8))
	var ch_e := add_waypoint(Vector3(30.0, 0.2, 0.0))

	connect_waypoints(wv_c, ch_w)
	connect_waypoints(ch_w, ch_wn)
	connect_waypoints(ch_w, ch_ws)
	connect_waypoints(ch_wn, ch_m_w)
	connect_waypoints(ch_ws, ch_m_w)
	connect_waypoints(ch_m_w, ch_cn)
	connect_waypoints(ch_m_w, ch_cs)
	connect_waypoints(ch_cn, ch_cs)
	connect_waypoints(ch_cn, ch_m_e)
	connect_waypoints(ch_cs, ch_m_e)
	connect_waypoints(ch_m_e, ch_en)
	connect_waypoints(ch_m_e, ch_es)
	connect_waypoints(ch_en, ch_e)
	connect_waypoints(ch_es, ch_e)
	connect_waypoints(ch_e, ev_c)

	# 4. North & South Boarding Platforms (z = ±12.0 clear of benches) + Pylon Arch Crossings
	var np0 := add_waypoint(Vector3(-25.0, 0.2, -12.0))
	var np1 := add_waypoint(Vector3(-15.5, 0.2, -12.0))
	var np2 := add_waypoint(Vector3(0.0, 0.2, -12.0))
	var np3 := add_waypoint(Vector3(15.5, 0.2, -12.0))
	var np4 := add_waypoint(Vector3(25.0, 0.2, -12.0))
	connect_waypoints(wv_n, np0)
	connect_waypoints(np0, np1)
	connect_waypoints(np1, np2)
	connect_waypoints(np2, np3)
	connect_waypoints(np3, np4)
	connect_waypoints(np4, ev_n)
	connect_waypoints(ch_wn, np0)
	connect_waypoints(ch_m_w, np1)
	connect_waypoints(ch_cn, np2)
	connect_waypoints(ch_m_e, np3)
	connect_waypoints(ch_en, np4)

	var sp0 := add_waypoint(Vector3(-25.0, 0.2, 12.0))
	var sp1 := add_waypoint(Vector3(-15.5, 0.2, 12.0))
	var sp2 := add_waypoint(Vector3(0.0, 0.2, 12.0))
	var sp3 := add_waypoint(Vector3(15.5, 0.2, 12.0))
	var sp4 := add_waypoint(Vector3(25.0, 0.2, 12.0))
	connect_waypoints(wv_s, sp0)
	connect_waypoints(sp0, sp1)
	connect_waypoints(sp1, sp2)
	connect_waypoints(sp2, sp3)
	connect_waypoints(sp3, sp4)
	connect_waypoints(sp4, ev_s)
	connect_waypoints(ch_ws, sp0)
	connect_waypoints(ch_m_w, sp1)
	connect_waypoints(ch_cs, sp2)
	connect_waypoints(ch_m_e, sp3)
	connect_waypoints(ch_es, sp4)

	# 5. Inside the Two 3-Car Enterable Soviet Metro Trains (linked straight through their open doors!)
	var nt_w := add_waypoint(Vector3(-15.5, 0.25, -15.3))
	var nt_c := add_waypoint(Vector3(0.0, 0.25, -15.3))
	var nt_e := add_waypoint(Vector3(15.5, 0.25, -15.3))
	connect_waypoints(np1, nt_w)
	connect_waypoints(np2, nt_c)
	connect_waypoints(np3, nt_e)
	connect_waypoints(nt_w, nt_c)
	connect_waypoints(nt_c, nt_e)

	var st_w := add_waypoint(Vector3(-15.5, 0.25, 15.3))
	var st_c := add_waypoint(Vector3(0.0, 0.25, 15.3))
	var st_e := add_waypoint(Vector3(15.5, 0.25, 15.3))
	connect_waypoints(sp1, st_w)
	connect_waypoints(sp2, st_c)
	connect_waypoints(sp3, st_e)
	connect_waypoints(st_w, st_c)
	connect_waypoints(st_c, st_e)

	# 6. North & South Cast-Iron Maintenance Tunnels (z = ±22.2)
	var tn_w := add_waypoint(Vector3(-16.5, 0.2, -22.2))   # Foot of North Tunnel Overpass stair
	var tn_c := add_waypoint(Vector3(0.0, 0.2, -22.2))
	var tn_e := add_waypoint(Vector3(24.0, 0.2, -22.2))
	connect_waypoints(wv_nt, tn_w)
	connect_waypoints(tn_w, tn_c)
	connect_waypoints(tn_c, tn_e)
	connect_waypoints(tn_e, ev_nt)

	var ts_w := add_waypoint(Vector3(-24.0, 0.2, 22.2))
	var ts_c := add_waypoint(Vector3(0.0, 0.2, 22.2))
	var ts_e := add_waypoint(Vector3(16.5, 0.2, 22.2))     # Foot of South Tunnel Overpass stair
	connect_waypoints(wv_st, ts_w)
	connect_waypoints(ts_w, ts_c)
	connect_waypoints(ts_c, ts_e)
	connect_waypoints(ts_e, ev_st)

	# 7. Elevated Central Transfer Overpass Bridge (y = 4.4, routed cleanly around kiosks!) + All 4 Staircase Links!
	var by := BRIDGE_Y + 0.2
	var br_nt := add_waypoint(Vector3(-3.2, by, -22.2))
	var br_nw := add_waypoint(Vector3(-3.2, by, -11.0))
	var br_ne := add_waypoint(Vector3(3.2, by, -11.0))
	var br_cw := add_waypoint(Vector3(-3.2, by, 0.0))
	var br_ce := add_waypoint(Vector3(3.2, by, 0.0))
	var br_sw := add_waypoint(Vector3(-3.2, by, 11.0))
	var br_se := add_waypoint(Vector3(3.2, by, 11.0))
	var br_st := add_waypoint(Vector3(3.2, by, 22.2))

	connect_waypoints(br_nt, br_nw)
	connect_waypoints(br_nt, br_ne)
	connect_waypoints(br_nw, br_cw)
	connect_waypoints(br_ne, br_ce)
	connect_waypoints(br_cw, br_sw)
	connect_waypoints(br_ce, br_se)
	connect_waypoints(br_sw, br_st)
	connect_waypoints(br_se, br_st)
	connect_waypoints(br_nw, br_ne)
	connect_waypoints(br_sw, br_se)

	# Mid-stair nodes for all 4 Overpass stairs
	var st_cw := add_waypoint(Vector3(-10.5, by * 0.5, 0.0))
	connect_waypoints(ch_m_w, st_cw)
	connect_waypoints(st_cw, br_cw)

	var st_ce := add_waypoint(Vector3(10.5, by * 0.5, 0.0))
	connect_waypoints(ch_m_e, st_ce)
	connect_waypoints(st_ce, br_ce)

	var st_nt := add_waypoint(Vector3(-10.5, by * 0.5, -22.2))
	connect_waypoints(tn_w, st_nt)
	connect_waypoints(st_nt, br_nt)

	var st_st := add_waypoint(Vector3(10.5, by * 0.5, 22.2))
	connect_waypoints(ts_e, st_st)
	connect_waypoints(st_st, br_st)
