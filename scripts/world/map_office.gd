class_name MapOffice
extends MapBase
## Map 9: "MegaCorp" (Liminal American Big Office — MASSIVE 4X SCALE)
## Colossal 144m x 112m after-hours American corporate floor (x: -72..+72, z: -56..+56)
## plus a 2nd-floor Executive Mezzanine Gallery & Cross-Atrium Skybridge (~20,200 m^2 total
## — roughly 4x the playable scale of Aeroport and 9x Dvor!).
## Zones (all interconnected, zero dead-ends):
##   - Central 2-Story Reception Atrium (x: -24..+24, z: -24..+24, ceiling 8.6m):
##       Terrazzo lobby floor, angular reception desk, corporate monolith wall, faux ficus
##       planters, 4 broad staircases ascending to the 2nd-floor Mezzanine Gallery & Skybridge.
##   - West Cubicle Sea — Sector A: Accounting (x: -72..-24, z: -24..+24):
##       Endless rows of acoustic fabric cubicle pods with 90s beige CRT monitors, office chairs,
##       structural columns, copy/printer island, watercoolers & flickering fluorescent troffers.
##   - East Cubicle Sea — Sector B: Sales & Claims (x: +24..+72, z: -24..+24):
##       Slate-teal corporate carpet, staggered cubicle pods, manager offices & central bullpen hub.
##   - North Wing — Executive Suites, Glass Boardrooms & Elevator Bank (z: -56..-24):
##       6 brushed-steel corporate elevators, 2 pass-through glass conference rooms with mahogany
##       tables, and 2 corner executive suites with venetian-blind night windows.
##   - South Wing — Cafeteria, Archive Filing Maze & Data Server Vault (z: +24..+56):
##       SW checkered-tile breakroom & glowing vending machines, South-Center steel filing
##       archive labyrinth, and SE dark raised-floor Server Room with humming LED racks.

const WING_CEIL_H: float = 3.8
const ATRIUM_CEIL_H: float = 8.6
const MEZZ_Y: float = 4.2
const HALF_X: float = 72.0
const HALF_Z: float = 56.0

# Live flickering fluorescent ceiling lights for unsettling after-hours liminal dread
var _flicker_lights: Array[Dictionary] = []
var _flicker_time: float = 0.0


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.12, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.64, 0.68, 0.70)
	env.ambient_light_energy = 0.66
	env.fog_enabled = true
	env.fog_light_color = Color(0.42, 0.46, 0.47)
	env.fog_density = 0.0112

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)


func _process(delta: float) -> void:
	if _flicker_lights.is_empty():
		return
	_flicker_time += delta
	for entry: Dictionary in _flicker_lights:
		var lamp: OmniLight3D = entry["lamp"]
		var bulb: MeshInstance3D = entry["bulb"]
		var phase: float = entry["phase"]
		var base_e: float = entry["base_energy"]
		var wave := sin(_flicker_time * 16.0 + phase) * sin(_flicker_time * 3.1 + phase * 1.9)
		var is_dip := wave < -0.64
		if is_instance_valid(lamp):
			lamp.light_energy = base_e * (0.20 if is_dip else 1.0)
		if is_instance_valid(bulb):
			bulb.visible = not is_dip


func _build_map_geometry() -> void:
	# ========================================================================
	# 1. FLOORS, ZONE CARPETING & CEILING SHELL (144m x 112m)
	# ========================================================================
	# Solid base floor across the entire 144x112m corporate floorplate
	add_box(Vector3(0.0, -0.25, 0.0), Vector3(145.0, 0.5, 113.0), "office_carpet_beige", Vector3(0.16, 0.16, 0.16), true)

	# Distinct thin visual floor inlays so each sector is immediately recognizable
	# Central Reception Atrium polished terrazzo
	add_box(Vector3(0.0, 0.012, 0.0), Vector3(48.0, 0.024, 48.0), "airport_floor", Vector3(0.18, 0.18, 0.18), false)
	# West Cubicle Sea (Sector A) blue-grey corporate carpet
	add_box(Vector3(-48.0, 0.012, 0.0), Vector3(47.6, 0.024, 48.0), "office_carpet_grey", Vector3(0.18, 0.18, 0.18), false)
	# East Cubicle Sea (Sector B) slate-teal corporate carpet
	add_box(Vector3(48.0, 0.012, 0.0), Vector3(47.6, 0.024, 48.0), "office_carpet_teal", Vector3(0.18, 0.18, 0.18), false)
	# North Elevator Lobby marble/granite inlay
	add_box(Vector3(0.0, 0.012, -46.0), Vector3(34.0, 0.024, 19.6), "airport_floor", Vector3(0.18, 0.18, 0.18), false)
	# SW Breakroom & Cafeteria checkered linoleum
	add_box(Vector3(-47.0, 0.012, 45.5), Vector3(49.6, 0.024, 20.6), "linoleum", Vector3(0.24, 0.24, 0.24), false)
	# SE Data / Server Room dark anti-static raised floor
	add_box(Vector3(47.0, 0.012, 45.5), Vector3(49.6, 0.024, 20.6), "office_server_floor", Vector3(0.24, 0.24, 0.24), false)

	# 4 Wing Ceilings at y = 3.8m (leaving the 48x48m central atrium open up to 8.6m!)
	add_box(Vector3(0.0, WING_CEIL_H + 0.20, -40.0), Vector3(145.0, 0.4, 32.4), "office_ceiling", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(0.0, WING_CEIL_H + 0.20, 40.0), Vector3(145.0, 0.4, 32.4), "office_ceiling", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(-48.0, WING_CEIL_H + 0.20, 0.0), Vector3(48.4, 0.4, 48.4), "office_ceiling", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(48.0, WING_CEIL_H + 0.20, 0.0), Vector3(48.4, 0.4, 48.4), "office_ceiling", Vector3(0.22, 0.22, 0.22), true)

	# Tall 2-Story Central Atrium Ceiling (y = 8.6m) + Upper Atrium Bulkhead Walls (y = 3.8..8.6m)
	add_box(Vector3(0.0, ATRIUM_CEIL_H + 0.25, 0.0), Vector3(49.4, 0.5, 49.4), "office_ceiling", Vector3(0.18, 0.18, 0.18), true)
	var upper_h := ATRIUM_CEIL_H - WING_CEIL_H
	var upper_y := WING_CEIL_H + upper_h * 0.5
	add_box(Vector3(0.0, upper_y, -24.0), Vector3(48.6, upper_h, 0.45), "office_drywall", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(0.0, upper_y, 24.0), Vector3(48.6, upper_h, 0.45), "office_drywall", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(-24.0, upper_y, 0.0), Vector3(0.45, upper_h, 48.6), "office_drywall", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(24.0, upper_y, 0.0), Vector3(0.45, upper_h, 48.6), "office_drywall", Vector3(0.22, 0.22, 0.22), true)

	# ========================================================================
	# 2. OUTER PERIMETER SKYSCRAPER WALLS WITH NIGHT-TIME VENETIAN BLINDS
	# ========================================================================
	add_box(Vector3(0.0, WING_CEIL_H * 0.5, -HALF_Z), Vector3(144.8, WING_CEIL_H, 0.5), "office_drywall", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(0.0, WING_CEIL_H * 0.5, HALF_Z), Vector3(144.8, WING_CEIL_H, 0.5), "office_drywall", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(-HALF_X, WING_CEIL_H * 0.5, 0.0), Vector3(0.5, WING_CEIL_H, 112.8), "office_drywall", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(HALF_X, WING_CEIL_H * 0.5, 0.0), Vector3(0.5, WING_CEIL_H, 112.8), "office_drywall", Vector3(0.22, 0.22, 0.22), true)

	# Repeating night skyscraper blind-covered window bays along West, East, North & South exteriors
	for wz: float in [-44.0, -28.0, -12.0, 4.0, 20.0, 44.0]:
		add_box(Vector3(-HALF_X + 0.30, 2.05, wz), Vector3(0.12, 2.2, 8.8), "office_blinds", Vector3(0.35, 0.35, 0.35), false)
		add_box(Vector3(HALF_X - 0.30, 2.05, wz), Vector3(0.12, 2.2, 8.8), "office_blinds", Vector3(0.35, 0.35, 0.35), false)
	for wx: float in [-60.0, -40.0, -24.0, 24.0, 40.0, 60.0]:
		add_box(Vector3(wx, 2.05, -HALF_Z + 0.30), Vector3(9.6, 2.2, 0.12), "office_blinds", Vector3(0.35, 0.35, 0.35), false)
		add_box(Vector3(wx, 2.05, HALF_Z - 0.30), Vector3(9.6, 2.2, 0.12), "office_blinds", Vector3(0.35, 0.35, 0.35), false)

	# ========================================================================
	# 3. CENTRAL 2-STORY RECEPTION ATRIUM & 2ND-FLOOR EXECUTIVE MEZZANINE
	# ========================================================================
	_build_central_atrium_and_mezzanine()

	# ========================================================================
	# 4. WEST & EAST CUBICLE SEAS (ENDLESS LIMINAL CUBICLE FARMS!)
	# ========================================================================
	_build_cubicle_wings()

	# ========================================================================
	# 5. NORTH WING: ELEVATOR BANK, GLASS BOARDROOMS & EXECUTIVE SUITES
	# ========================================================================
	_build_north_executive_wing()

	# ========================================================================
	# 6. SOUTH WING: CAFETERIA/BREAKROOM, ARCHIVE FILING MAZE & SERVER VAULT
	# ========================================================================
	_build_south_operations_wing()

	# ========================================================================
	# 7. GLOWING RED EXIT SIGNS & LIMINAL FLUORESCENT LIGHTING GRID
	# ========================================================================
	_build_exit_signs_and_lighting()


func _build_central_atrium_and_mezzanine() -> void:
	# 4 Grand 2-Story Structural Columns framing the Atrium Ring
	for cx: float in [-16.0, 16.0]:
		for cz: float in [-16.0, 16.0]:
			add_box(Vector3(cx, ATRIUM_CEIL_H * 0.5, cz), Vector3(1.5, ATRIUM_CEIL_H, 1.5), "airport_marble", Vector3(0.35, 0.35, 0.35), true)

	# Ground-Floor Reception Desk Island (center x: -6..+6, z: -2.2..+2.2) — clean tactical cover!
	add_box(Vector3(0.0, 0.56, 0.0), Vector3(9.6, 1.12, 2.4), "office_wood_mahogany", Vector3(0.35, 0.35, 0.35), true)
	add_box(Vector3(0.0, 1.18, -0.95), Vector3(9.8, 0.14, 0.72), "airport_marble", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(-4.6, 0.56, 1.4), Vector3(0.65, 1.12, 2.4), "office_wood_mahogany", Vector3(0.35, 0.35, 0.35), true)
	add_box(Vector3(4.6, 0.56, 1.4), Vector3(0.65, 1.12, 2.4), "office_wood_mahogany", Vector3(0.35, 0.35, 0.35), true)
	# Twin beige CRT terminals on reception counter
	_add_crt_monitor(Vector3(-2.4, 1.12, 0.1), 15.0)
	_add_crt_monitor(Vector3(2.4, 1.12, 0.1), -15.0)

	# Illuminated Corporate Monolith Logo Pillars flanking North & South Reception
	add_box(Vector3(0.0, 1.85, -8.5), Vector3(5.6, 3.7, 0.75), "office_logo_wall", Vector3(1.0, 1.0, 1.0), true)
	add_box(Vector3(0.0, 1.85, 8.5), Vector3(5.6, 3.7, 0.75), "office_logo_wall", Vector3(1.0, 1.0, 1.0), true)

	# Decorative Indoor Corporate Planters + Leather Waiting Benches (crouch cover!)
	for px: float in [-8.0, 8.0]:
		for pz: float in [-5.5, 5.5]:
			_add_office_planter(Vector3(px, 0.0, pz))
	for bx: float in [-18.5, 18.5]:
		_add_lobby_sofa(Vector3(bx, 0.0, -7.5), 90.0)
		_add_lobby_sofa(Vector3(bx, 0.0, 7.5), -90.0)

	# 2nd-Floor Mezzanine Perimeter Gallery (y = 4.2m, 8m wide walkways all around atrium)
	add_box(Vector3(0.0, MEZZ_Y - 0.15, -20.0), Vector3(48.0, 0.30, 8.0), "office_carpet_grey", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(0.0, MEZZ_Y - 0.15, 20.0), Vector3(48.0, 0.30, 8.0), "office_carpet_grey", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(-20.0, MEZZ_Y - 0.15, 0.0), Vector3(8.0, 0.30, 32.0), "office_carpet_grey", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(20.0, MEZZ_Y - 0.15, 0.0), Vector3(8.0, 0.30, 32.0), "office_carpet_grey", Vector3(0.22, 0.22, 0.22), true)

	# Cross-Atrium Skybridge connecting West & East Mezzanine Galleries (y = 4.2m, z: -2.4..+2.4)
	add_box(Vector3(0.0, MEZZ_Y - 0.15, 0.0), Vector3(32.4, 0.30, 4.8), "airport_floor", Vector3(0.24, 0.24, 0.24), true)
	# Skybridge waist-high glass/steel railings (provide crouch cover overlooking ground reception!)
	add_box(Vector3(0.0, MEZZ_Y + 0.56, -2.32), Vector3(31.2, 1.12, 0.16), "office_glass", Vector3.ONE, true)
	add_box(Vector3(0.0, MEZZ_Y + 0.56, 2.32), Vector3(31.2, 1.12, 0.16), "office_glass", Vector3.ONE, true)
	add_box(Vector3(0.0, MEZZ_Y + 1.14, -2.32), Vector3(31.6, 0.10, 0.22), "gun_metal", Vector3.ONE, true)
	add_box(Vector3(0.0, MEZZ_Y + 1.14, 2.32), Vector3(31.6, 0.10, 0.22), "gun_metal", Vector3.ONE, true)
	# Two decorative planters on the skybridge for solid crouch/peek cover
	_add_office_planter(Vector3(-6.0, MEZZ_Y, 0.0))
	_add_office_planter(Vector3(6.0, MEZZ_Y, 0.0))

	# Mezzanine Balustrade Railings (leaving clean 4.0m openings at all 4 stair tops & skybridge!)
	# North & South railings along z = ±16.1 (open at x: -14..-10 and x: +10..+14)
	for rz: float in [-16.1, 16.1]:
		add_box(Vector3(0.0, MEZZ_Y + 0.56, rz), Vector3(19.4, 1.12, 0.22), "office_glass", Vector3.ONE, true)
		add_box(Vector3(0.0, MEZZ_Y + 1.14, rz), Vector3(19.6, 0.10, 0.26), "gun_metal", Vector3.ONE, true)
		add_box(Vector3(-15.0, MEZZ_Y + 0.56, rz), Vector3(1.6, 1.12, 0.22), "office_glass", Vector3.ONE, true)
		add_box(Vector3(15.0, MEZZ_Y + 0.56, rz), Vector3(1.6, 1.12, 0.22), "office_glass", Vector3.ONE, true)
	# West & East railings along x = ±16.1 (open at z: -2.4..+2.4 for skybridge)
	for rx: float in [-16.1, 16.1]:
		add_box(Vector3(rx, MEZZ_Y + 0.56, -9.2), Vector3(0.22, 1.12, 13.0), "office_glass", Vector3.ONE, true)
		add_box(Vector3(rx, MEZZ_Y + 1.14, -9.2), Vector3(0.26, 0.10, 13.2), "gun_metal", Vector3.ONE, true)
		add_box(Vector3(rx, MEZZ_Y + 0.56, 9.2), Vector3(0.22, 1.12, 13.0), "office_glass", Vector3.ONE, true)
		add_box(Vector3(rx, MEZZ_Y + 1.14, 9.2), Vector3(0.26, 0.10, 13.2), "gun_metal", Vector3.ONE, true)

	# Mezzanine Cover Props (Executive Lounge Chairs, Planters & Low Filing Credenzas)
	for mx: float in [-20.0, 20.0]:
		add_box(Vector3(mx, MEZZ_Y + 0.55, -10.5), Vector3(2.4, 1.10, 0.85), "office_wood_mahogany", Vector3(0.4, 0.4, 0.4), true)
		add_box(Vector3(mx, MEZZ_Y + 0.55, 10.5), Vector3(2.4, 1.10, 0.85), "office_wood_mahogany", Vector3(0.4, 0.4, 0.4), true)
	for mz: float in [-20.5, 20.5]:
		add_box(Vector3(-4.5, MEZZ_Y + 0.55, mz), Vector3(3.2, 1.10, 0.85), "office_wood_mahogany", Vector3(0.4, 0.4, 0.4), true)
		add_box(Vector3(4.5, MEZZ_Y + 0.55, mz), Vector3(3.2, 1.10, 0.85), "office_wood_mahogany", Vector3(0.4, 0.4, 0.4), true)

	# 4 Broad Corporate Staircases ascending from Atrium Floor (y=0) to Mezzanine (y=4.2)
	add_staircase(Vector3(-12.0, 0.0, -8.2), Vector3(-12.0, MEZZ_Y, -16.0), 3.4, "airport_floor", 14, true, "gun_metal")
	add_staircase(Vector3(12.0, 0.0, -8.2), Vector3(12.0, MEZZ_Y, -16.0), 3.4, "airport_floor", 14, true, "gun_metal")
	add_staircase(Vector3(-12.0, 0.0, 8.2), Vector3(-12.0, MEZZ_Y, 16.0), 3.4, "airport_floor", 14, true, "gun_metal")
	add_staircase(Vector3(12.0, 0.0, 8.2), Vector3(12.0, MEZZ_Y, 16.0), 3.4, "airport_floor", 14, true, "gun_metal")

	# Atrium Portal Pillars framing the 4 massive open transitions into the Wings (no narrow choke!)
	for px: float in [-24.0, 24.0]:
		for pz: float in [-22.0, -8.0, 8.0, 22.0]:
			add_box(Vector3(px, WING_CEIL_H * 0.5, pz), Vector3(1.1, WING_CEIL_H, 1.1), "office_drywall", Vector3(0.35, 0.35, 0.35), true)
	for pz: float in [-24.0, 24.0]:
		for px: float in [-8.0, 8.0]:
			add_box(Vector3(px, WING_CEIL_H * 0.5, pz), Vector3(1.1, WING_CEIL_H, 1.1), "office_drywall", Vector3(0.35, 0.35, 0.35), true)


func _build_cubicle_wings() -> void:
	# Regular structural office columns across both 48x48m Cubicle Seas
	for side: float in [-1.0, 1.0]:
		for cx_local: float in [34.0, 50.0, 66.0]:
			for cz: float in [-18.0, 0.0, 18.0]:
				# Keep center hub intersections (50, 0) open for the Copy/Watercooler Island
				if is_equal_approx(cx_local, 50.0) and is_equal_approx(cz, 0.0):
					continue
				add_box(Vector3(side * cx_local, WING_CEIL_H * 0.5, cz), Vector3(1.05, WING_CEIL_H, 1.05), "office_drywall", Vector3(0.35, 0.35, 0.35), true)

	# 8 Large 2x2 Cubicle Quads (4 in West Sector A, 4 in East Sector B)
	# Each quad occupies ~12m x 10m with generous 5-6m main aisles around every single quad!
	var quad_centers: Array[Vector3] = [
		# West Wing (Accounting)
		Vector3(-37.0, 0.0, -11.0),
		Vector3(-58.0, 0.0, -11.0),
		Vector3(-37.0, 0.0, 11.0),
		Vector3(-58.0, 0.0, 11.0),
		# East Wing (Sales & Claims)
		Vector3(37.0, 0.0, -11.0),
		Vector3(58.0, 0.0, -11.0),
		Vector3(37.0, 0.0, 11.0),
		Vector3(58.0, 0.0, 11.0),
	]
	for q_pos: Vector3 in quad_centers:
		_build_cubicle_quad(q_pos)

	# Central Copy / Printer / Watercooler Hub Islands in the middle of both Cubicle Seas
	_build_copy_hub(Vector3(-48.0, 0.0, 0.0))
	_build_copy_hub(Vector3(48.0, 0.0, 0.0))

	# Pass-through Glass Supervisor Offices tucked along far West & East wing centers (x = ±68)
	_build_glass_pod_office(Vector3(-67.5, 0.0, 0.0), true)
	_build_glass_pod_office(Vector3(67.5, 0.0, 0.0), false)


func _build_cubicle_quad(center: Vector3) -> void:
	## Builds a classic 2x2 American corporate cubicle cluster:
	## 1.44m tall fabric spine walls (full crouch cover + standing peek!) with 4 corner desks & CRTs.
	var part_h := 1.44
	var part_t := 0.18
	# Central cross-shaped spine dividing the 4 workstations
	add_box(center + Vector3(0.0, part_h * 0.5, 0.0), Vector3(10.8, part_h, part_t), "office_cubicle", Vector3(0.45, 0.45, 0.45), true)
	add_box(center + Vector3(0.0, part_h * 0.5, 0.0), Vector3(part_t, part_h, 8.8), "office_cubicle", Vector3(0.45, 0.45, 0.45), true)

	# Outer partial wing walls leaving wide 2.4m walk-in doorways into every cubicle bay
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var bay_x := center.x + sx * 2.7
			var bay_z := center.z + sz * 2.2
			# Side privacy wing
			add_box(Vector3(center.x + sx * 5.3, part_h * 0.5, center.z + sz * 1.4), Vector3(part_t, part_h, 2.8), "office_cubicle", Vector3(0.45, 0.45, 0.45), true)
			# L-desk surface + pedestal drawers inside each bay
			add_box(Vector3(bay_x, 0.74, center.z + sz * 0.65), Vector3(3.6, 0.10, 1.05), "wood_worn", Vector3(0.5, 0.5, 0.5), true)
			add_box(Vector3(center.x + sx * 0.65, 0.36, center.z + sz * 0.65), Vector3(0.72, 0.72, 0.96), "gun_metal", Vector3.ONE, true)
			# Retro 90s beige boxy CRT monitor & keyboard
			_add_crt_monitor(Vector3(bay_x + sx * 0.3, 0.79, center.z + sz * 0.65), 180.0 if sz < 0.0 else 0.0)
			# Low office chair visual
			_add_office_chair(Vector3(bay_x - sx * 0.2, 0.0, bay_z + sz * 0.3))


func _build_copy_hub(center: Vector3) -> void:
	## Mid-cubicle-sea copy/printer station & glowing watercooler island.
	add_box(center + Vector3(0.0, 0.52, 0.0), Vector3(4.2, 1.04, 2.2), "office_drywall", Vector3(0.4, 0.4, 0.4), true)
	# Chunky 90s beige Xerox copier machine on top
	var beige := TextureFactory.make_solid_material(Color(0.76, 0.74, 0.66), 0.72, 0.05)
	var dark := TextureFactory.make_solid_material(Color(0.14, 0.15, 0.17), 0.65, 0.15)
	add_box_mat(center + Vector3(-0.9, 1.38, 0.0), Vector3(1.5, 0.72, 1.2), beige, true)
	add_box_mat(center + Vector3(-0.9, 1.76, 0.0), Vector3(1.4, 0.08, 1.1), dark, false)
	# Corporate watercooler with translucent blue 5-gallon jug
	_add_watercooler(center + Vector3(1.4, 0.0, 0.0))


func _build_glass_pod_office(center: Vector3, faces_east: bool) -> void:
	## Pass-through manager glass office against West/East outer walls (open North & South doors!).
	var dir_x := 1.0 if faces_east else -1.0
	var front_x := center.x + dir_x * 4.2
	# Front tinted glass wall with wide center portal
	add_box(Vector3(front_x, 0.55, center.z - 4.2), Vector3(0.24, 1.1, 3.6), "office_drywall", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(front_x, 2.45, center.z - 4.2), Vector3(0.16, 2.7, 3.6), "office_glass", Vector3.ONE, true)
	add_box(Vector3(front_x, 0.55, center.z + 4.2), Vector3(0.24, 1.1, 3.6), "office_drywall", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(front_x, 2.45, center.z + 4.2), Vector3(0.16, 2.7, 3.6), "office_glass", Vector3.ONE, true)
	# Side walls with wide pass-through doorways (zero dead-end!)
	add_wall_with_doorway(Vector3(center.x - dir_x * 4.2, 0.0, center.z - 6.0), Vector3(front_x, 0.0, center.z - 6.0), WING_CEIL_H, 0.28, 0.55, 3.0, 2.8, "office_drywall")
	add_wall_with_doorway(Vector3(center.x - dir_x * 4.2, 0.0, center.z + 6.0), Vector3(front_x, 0.0, center.z + 6.0), WING_CEIL_H, 0.28, 0.55, 3.0, 2.8, "office_drywall")
	# Manager mahogany desk inside
	add_box(center + Vector3(-dir_x * 0.6, 0.42, 0.0), Vector3(1.5, 0.84, 3.6), "office_wood_mahogany", Vector3(0.4, 0.4, 0.4), true)
	_add_crt_monitor(center + Vector3(-dir_x * 0.6, 0.84, 0.4), 90.0 if faces_east else -90.0)


func _build_north_executive_wing() -> void:
	## z: -56..-24, x: -72..+72
	## Wide Executive Corridor along z = -30..-37 connecting:
	##   - Center Elevator Bank Lobby (x: -18..+18, z: -56..-38)
	##   - Two Glass Boardrooms (x: -44..-20 & +20..+44, z: -56..-38)
	##   - Two Corner Executive Suites (x: -72..-46 & +46..+72, z: -56..-38)

	# 1. Center Elevator Bank Lobby (6 brushed-steel corporate elevators along z = -55.4)
	for ex: float in [-12.5, -7.5, -2.5, 2.5, 7.5, 12.5]:
		add_box(Vector3(ex, 1.50, -55.45), Vector3(2.8, 3.0, 0.22), "office_elevator", Vector3(1.0, 1.0, 1.0), true)
		# Dim amber floor indicator panel above each elevator
		add_box(Vector3(ex, 3.25, -55.40), Vector3(1.1, 0.26, 0.16), "departure_board", Vector3.ONE, false)
	# Lobby marble divider benches & planters for cover
	_add_lobby_sofa(Vector3(-8.0, 0.0, -45.5), 0.0)
	_add_lobby_sofa(Vector3(8.0, 0.0, -45.5), 0.0)
	_add_office_planter(Vector3(0.0, 0.0, -46.0))
	# Portal walls flanking Elevator Lobby entrance along z = -37.5
	add_wall_with_doorway(Vector3(-19.0, 0.0, -56.0), Vector3(-19.0, 0.0, -37.5), WING_CEIL_H, 0.34, 0.50, 4.2, 2.9, "office_drywall")
	add_wall_with_doorway(Vector3(19.0, 0.0, -56.0), Vector3(19.0, 0.0, -37.5), WING_CEIL_H, 0.34, 0.50, 4.2, 2.9, "office_drywall")

	# 2. West & East Glass Conference Boardrooms (x: -45..-19 and +19..+45, z: -56..-37.5)
	for side: float in [-1.0, 1.0]:
		var cx := side * 32.0
		var inner_x := side * 19.0
		var outer_x := side * 45.0
		# Front glass-and-drywall wall along z = -37.5 with TWO wide doorways
		var w_start := Vector3(minf(inner_x, outer_x), 0.0, -37.5)
		var w_end := Vector3(maxf(inner_x, outer_x), 0.0, -37.5)
		var mid_x := (w_start.x + w_end.x) * 0.5
		add_wall_with_doorway(w_start, Vector3(mid_x, 0.0, -37.5), WING_CEIL_H, 0.30, 0.45, 3.4, 2.8, "office_drywall")
		add_wall_with_doorway(Vector3(mid_x, 0.0, -37.5), w_end, WING_CEIL_H, 0.30, 0.55, 3.4, 2.8, "office_drywall")
		# Partition between Boardroom and Corner Executive Suite (pass-through door!)
		add_wall_with_doorway(Vector3(outer_x, 0.0, -56.0), Vector3(outer_x, 0.0, -37.5), WING_CEIL_H, 0.32, 0.50, 3.8, 2.8, "office_drywall")
		# Giant Mahogany Boardroom Conference Table (solid crouch cover!)
		add_box(Vector3(cx, 0.44, -46.8), Vector3(13.5, 0.88, 3.6), "office_wood_mahogany", Vector3(0.32, 0.32, 0.32), true)
		# Executive chairs lining both sides of the boardroom table
		for chair_off: float in [-4.8, -1.6, 1.6, 4.8]:
			_add_office_chair(Vector3(cx + chair_off, 0.0, -49.5))
			_add_office_chair(Vector3(cx + chair_off, 0.0, -44.1))
		# Presentation credenza against north wall
		add_box(Vector3(cx, 0.52, -54.8), Vector3(8.0, 1.04, 1.0), "office_wood_mahogany", Vector3(0.4, 0.4, 0.4), true)

	# 3. NW & NE Corner Executive Suites (x: -72..-45 and +45..+72, z: -56..-37.5)
	for side: float in [-1.0, 1.0]:
		var suite_x := side * 58.5
		var inner_x := side * 45.0
		var wall_x := side * 72.0
		# Front corridor wall along z = -37.5 with wide double doorway
		add_wall_with_doorway(Vector3(minf(inner_x, wall_x), 0.0, -37.5), Vector3(maxf(inner_x, wall_x), 0.0, -37.5), WING_CEIL_H, 0.32, 0.45, 4.6, 2.9, "office_drywall")
		# Executive L-Desk, Bookcase & Leather Lounge Seating
		add_box(Vector3(suite_x, 0.44, -48.5), Vector3(4.8, 0.88, 1.8), "office_wood_mahogany", Vector3(0.38, 0.38, 0.38), true)
		_add_crt_monitor(Vector3(suite_x - side * 1.1, 0.88, -48.5), 0.0)
		add_box(Vector3(suite_x + side * 6.5, 1.15, -51.5), Vector3(1.1, 2.3, 5.2), "office_wood_mahogany", Vector3(0.4, 0.4, 0.4), true)
		_add_lobby_sofa(Vector3(suite_x - side * 5.2, 0.0, -43.5), 90.0 * side)
		_add_office_planter(Vector3(suite_x + side * 8.5, 0.0, -42.0))

	# 4. North Corridor Cover Pillars & Admin Kiosks (z = -29.0) breaking 144m corridor sniper lines!
	for kx: float in [-54.0, -28.0, 0.0, 28.0, 54.0]:
		add_box(Vector3(kx, 0.62, -29.2), Vector3(3.8, 1.24, 1.35), "office_cubicle", Vector3(0.45, 0.45, 0.45), true)
		add_box(Vector3(kx, WING_CEIL_H * 0.5, -35.8), Vector3(1.1, WING_CEIL_H, 1.1), "office_drywall", Vector3(0.35, 0.35, 0.35), true)


func _build_south_operations_wing() -> void:
	## z: +24..+56, x: -72..+72
	## Wide South Spine Corridor along z = +28..+35 connecting:
	##   - SW Corporate Cafeteria & Breakroom (x: -72..-22, z: +36..+56)
	##   - South-Center Records & Filing Archive Maze (x: -22..+22, z: +36..+56)
	##   - SE Data Center / Server Vault (x: +22..+72, z: +36..+56)

	# South Corridor Structural Pillars & Planters breaking 144m E-W sightline
	for px: float in [-54.0, -28.0, 0.0, 28.0, 54.0]:
		add_box(Vector3(px, 0.62, 29.2), Vector3(3.8, 1.24, 1.35), "office_cubicle", Vector3(0.45, 0.45, 0.45), true)
		add_box(Vector3(px, WING_CEIL_H * 0.5, 34.8), Vector3(1.1, WING_CEIL_H, 1.1), "office_drywall", Vector3(0.35, 0.35, 0.35), true)

	# Partition walls separating the 3 South zones (with generous pass-through doorways!)
	add_wall_with_doorway(Vector3(-22.0, 0.0, 36.0), Vector3(-22.0, 0.0, 56.0), WING_CEIL_H, 0.34, 0.45, 4.4, 2.9, "office_drywall")
	add_wall_with_doorway(Vector3(22.0, 0.0, 36.0), Vector3(22.0, 0.0, 56.0), WING_CEIL_H, 0.34, 0.45, 4.4, 2.9, "office_drywall")

	# North façade walls of the 3 South zones along z = +36.0 (each with 2 wide entrances!)
	add_wall_with_doorway(Vector3(-72.0, 0.0, 36.0), Vector3(-47.0, 0.0, 36.0), WING_CEIL_H, 0.32, 0.52, 4.6, 2.9, "office_drywall")
	add_wall_with_doorway(Vector3(-47.0, 0.0, 36.0), Vector3(-22.0, 0.0, 36.0), WING_CEIL_H, 0.32, 0.48, 4.6, 2.9, "office_drywall")

	add_wall_with_doorway(Vector3(-22.0, 0.0, 36.0), Vector3(0.0, 0.0, 36.0), WING_CEIL_H, 0.32, 0.50, 4.4, 2.9, "office_drywall")
	add_wall_with_doorway(Vector3(0.0, 0.0, 36.0), Vector3(22.0, 0.0, 36.0), WING_CEIL_H, 0.32, 0.50, 4.4, 2.9, "office_drywall")

	add_wall_with_doorway(Vector3(22.0, 0.0, 36.0), Vector3(47.0, 0.0, 36.0), WING_CEIL_H, 0.32, 0.48, 4.6, 2.9, "office_drywall")
	add_wall_with_doorway(Vector3(47.0, 0.0, 36.0), Vector3(72.0, 0.0, 36.0), WING_CEIL_H, 0.32, 0.52, 4.6, 2.9, "office_drywall")

	# 1. SW CAFETERIA & BREAKROOM (x: -72..-22, z: +36..+56)
	# Row of glowing 90s Vending Machines along far South wall
	for vx: float in [-64.0, -59.5, -55.0, -50.5]:
		add_box(Vector3(vx, 1.15, 54.8), Vector3(1.55, 2.30, 1.15), "office_vending", Vector3(1.0, 1.0, 1.0), true)
	# Breakroom Kitchenette Counter & Microwave/Coffee Bar
	add_box(Vector3(-34.0, 0.50, 54.5), Vector3(14.0, 1.00, 1.4), "office_drywall", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(-34.0, 1.04, 54.5), Vector3(14.2, 0.08, 1.5), "granite_black", Vector3(0.4, 0.4, 0.4), true)
	_add_watercooler(Vector3(-44.0, 0.0, 54.4))
	_add_watercooler(Vector3(-25.5, 0.0, 54.4))
	# Two neat rows of American Cafeteria Lunch Tables (great crouch cover!)
	for tx: float in [-62.0, -51.0, -40.0, -30.0]:
		for tz: float in [42.0, 48.8]:
			add_box(Vector3(tx, 0.42, tz), Vector3(4.2, 0.84, 1.6), "airport_marble", Vector3(0.45, 0.45, 0.45), true)
			_add_office_chair(Vector3(tx - 1.1, 0.0, tz - 1.25))
			_add_office_chair(Vector3(tx + 1.1, 0.0, tz + 1.25))

	# 2. SOUTH-CENTER RECORDS & ARCHIVE FILING MAZE (x: -22..+22, z: +36..+56)
	# Tall grey steel filing cabinet banks with 3.5m walk-through flanking cross-aisles!
	var cabinet_mat := TextureFactory.make_solid_material(Color(0.46, 0.48, 0.49), 0.55, 0.25)
	for ax: float in [-15.0, -7.5, 0.0, 7.5, 15.0]:
		add_box_mat(Vector3(ax, 1.15, 42.2), Vector3(1.3, 2.30, 5.2), cabinet_mat, true)
		add_box_mat(Vector3(ax, 1.15, 50.8), Vector3(1.3, 2.30, 5.2), cabinet_mat, true)
	# Sorting table in the center cross-aisle
	add_box(Vector3(0.0, 0.45, 46.5), Vector3(4.6, 0.90, 1.5), "wood_worn", Vector3(0.4, 0.4, 0.4), true)

	# 3. SE DATA CENTER / SERVER ROOM VAULT (x: +22..+72, z: +36..+56)
	# Four long rows of humming black Server Racks with green/amber LED panels & wide cross-aisles!
	for sx: float in [30.0, 40.0, 50.0, 60.0, 67.5]:
		add_box(Vector3(sx, 1.25, 42.2), Vector3(1.6, 2.50, 5.6), "office_server_rack", Vector3(0.5, 0.5, 0.5), true)
		add_box(Vector3(sx, 1.25, 50.8), Vector3(1.6, 2.50, 5.6), "office_server_rack", Vector3(0.5, 0.5, 0.5), true)
	# Cold-aisle admin terminal console
	add_box(Vector3(45.0, 0.46, 46.5), Vector3(3.2, 0.92, 1.3), "gun_metal", Vector3.ONE, true)
	_add_crt_monitor(Vector3(45.0, 0.92, 46.5), 180.0)


func _build_exit_signs_and_lighting() -> void:
	# Glowing red American corporate EXIT signs mounted at major wing transitions
	var exit_spots: Array[Array] = [
		[Vector3(-23.7, 3.25, 0.0), Vector3(0.14, 0.44, 1.25)],
		[Vector3(23.7, 3.25, 0.0), Vector3(0.14, 0.44, 1.25)],
		[Vector3(0.0, 3.25, -23.7), Vector3(1.25, 0.44, 0.14)],
		[Vector3(0.0, 3.25, 23.7), Vector3(1.25, 0.44, 0.14)],
		[Vector3(-47.0, 3.25, 35.7), Vector3(1.25, 0.44, 0.14)],
		[Vector3(47.0, 3.25, 35.7), Vector3(1.25, 0.44, 0.14)],
		[Vector3(0.0, 3.25, -37.2), Vector3(1.25, 0.44, 0.14)],
	]
	for es: Array in exit_spots:
		add_box(es[0] as Vector3, es[1] as Vector3, "office_exit_sign", Vector3.ONE, false)

	# Visual 2x4 fluorescent troffer grid across all 4 wings (plus occasional dead/flickering tubes!)
	var troffer_idx := 0
	for gx in range(-64, 65, 16):
		for gz in range(-48, 49, 16):
			# Skip the tall 2-story central atrium (lit separately at y = 8.4m)
			if absf(float(gx)) < 24.0 and absf(float(gz)) < 24.0:
				continue
			troffer_idx += 1
			var pos := Vector3(float(gx), WING_CEIL_H - 0.05, float(gz))
			var is_dead := (troffer_idx % 11 == 0)
			var is_flicker := (not is_dead) and (troffer_idx % 7 == 0)
			if is_dead:
				add_box(pos, Vector3(2.4, 0.08, 1.1), "office_light_off", Vector3.ONE, false)
				continue

			var bulb_body := add_box(pos, Vector3(2.4, 0.08, 1.1), "office_light_on", Vector3.ONE, false)
			# Place OmniLights at balanced intervals (kept ~32 total lights for crisp PS2 performance)
			var place_lamp := ((absi(gx) % 32 == 16 or gx == 0) and (absi(gz) % 32 == 16 or gz == 0)) or is_flicker
			if place_lamp:
				var is_server_zone := gx >= 24 and gz >= 32
				var col := Color(0.76, 0.88, 1.0) if is_server_zone else Color(0.92, 0.96, 0.94)
				var energy := 1.65 if is_server_zone else 1.85
				var lamp := add_omni_lamp(Vector3(float(gx), WING_CEIL_H - 0.35, float(gz)), col, energy, 28.0, Vector3.ZERO)
				if is_flicker:
					var bulb_mi := bulb_body.get_child(0) as MeshInstance3D
					_flicker_lights.append({
						"lamp": lamp,
						"bulb": bulb_mi,
						"phase": float(troffer_idx) * 1.37,
						"base_energy": energy,
					})

	# Grand Central 2-Story Atrium Overhead Skylight Troffers & Warm-Cool Lobby Wash
	for ax: float in [-14.0, 0.0, 14.0]:
		for az: float in [-14.0, 0.0, 14.0]:
			add_box(Vector3(ax, ATRIUM_CEIL_H - 0.06, az), Vector3(5.4, 0.10, 5.4), "office_light_on", Vector3.ONE, false)
	add_omni_lamp(Vector3(0.0, ATRIUM_CEIL_H - 0.8, 0.0), Color(0.94, 0.96, 0.98), 2.5, 40.0, Vector3.ZERO)
	add_omni_lamp(Vector3(-16.0, ATRIUM_CEIL_H - 0.9, -16.0), Color(0.90, 0.95, 0.98), 1.8, 28.0, Vector3.ZERO)
	add_omni_lamp(Vector3(16.0, ATRIUM_CEIL_H - 0.9, 16.0), Color(0.90, 0.95, 0.98), 1.8, 28.0, Vector3.ZERO)
	add_omni_lamp(Vector3(-16.0, ATRIUM_CEIL_H - 0.9, 16.0), Color(0.90, 0.95, 0.98), 1.8, 28.0, Vector3.ZERO)
	add_omni_lamp(Vector3(16.0, ATRIUM_CEIL_H - 0.9, -16.0), Color(0.90, 0.95, 0.98), 1.8, 28.0, Vector3.ZERO)


# ============================================================================
# OFFICE PROP HELPERS
# ============================================================================

func _add_crt_monitor(base_pos: Vector3, yaw_deg: float) -> void:
	var beige := TextureFactory.make_solid_material(Color(0.78, 0.76, 0.68), 0.72, 0.05)
	var screen := TextureFactory.make_solid_material(Color(0.14, 0.24, 0.28), 0.30, 0.10)
	var root := Node3D.new()
	root.position = base_pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)
	_add_local_box(root, Vector3(0.0, 0.24, 0.0), Vector3(0.42, 0.38, 0.42), beige, false)
	_add_local_box(root, Vector3(0.0, 0.25, 0.215), Vector3(0.34, 0.28, 0.02), screen, false)
	_add_local_box(root, Vector3(0.0, 0.03, 0.34), Vector3(0.46, 0.04, 0.16), beige, false)


func _add_office_chair(pos: Vector3) -> void:
	var fabric := TextureFactory.make_solid_material(Color(0.16, 0.18, 0.22), 0.85, 0.05)
	var stem := TextureFactory.make_solid_material(Color(0.12, 0.12, 0.14), 0.55, 0.35)
	add_box_mat(pos + Vector3(0.0, 0.24, 0.0), Vector3(0.14, 0.48, 0.14), stem, false)
	add_box_mat(pos + Vector3(0.0, 0.50, 0.0), Vector3(0.56, 0.10, 0.56), fabric, false)
	add_box_mat(pos + Vector3(0.0, 0.80, -0.24), Vector3(0.54, 0.56, 0.10), fabric, false)


func _add_office_planter(pos: Vector3) -> void:
	add_box(pos + Vector3(0.0, 0.48, 0.0), Vector3(1.5, 0.96, 1.5), "airport_marble", Vector3(0.5, 0.5, 0.5), true)
	var trunk := TextureFactory.make_solid_material(Color(0.30, 0.20, 0.12), 0.85, 0.0)
	var foliage := TextureFactory.make_solid_material(Color(0.18, 0.34, 0.20), 0.82, 0.0)
	add_box_mat(pos + Vector3(0.0, 1.32, 0.0), Vector3(0.18, 0.80, 0.18), trunk, false)
	add_box_mat(pos + Vector3(0.0, 1.92, 0.0), Vector3(1.15, 0.95, 1.15), foliage, false)


func _add_lobby_sofa(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)
	var leather := TextureFactory.make_solid_material(Color(0.18, 0.19, 0.21), 0.58, 0.08)
	_add_local_box(root, Vector3(0.0, 0.28, 0.0), Vector3(3.4, 0.56, 1.15), leather, true)
	_add_local_box(root, Vector3(0.0, 0.72, -0.45), Vector3(3.4, 0.48, 0.25), leather, true)


func _add_watercooler(pos: Vector3) -> void:
	var body := TextureFactory.make_solid_material(Color(0.82, 0.83, 0.80), 0.65, 0.05)
	var jug := StandardMaterial3D.new()
	jug.albedo_color = Color(0.56, 0.82, 0.94, 0.72)
	jug.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jug.roughness = 0.18
	add_box_mat(pos + Vector3(0.0, 0.52, 0.0), Vector3(0.56, 1.04, 0.56), body, true)
	add_box_mat(pos + Vector3(0.0, 1.32, 0.0), Vector3(0.42, 0.56, 0.42), jug, false)


# ============================================================================
# SPAWNS, PICKUPS & FULL 4X A* WAYPOINT NETWORK
# ============================================================================

func _define_spawns_and_nav() -> void:
	# 24 FFA spawns distributed across all 5 zones + Mezzanine (supports up to 24 combatants cleanly!)
	ffa_spawns = [
		# Central Atrium & Mezzanine
		make_spawn(Vector3(-8.5, 0.15, -13.5), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(8.5, 0.15, 13.5), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(-20.0, MEZZ_Y + 0.15, -18.0), Vector3(0.0, MEZZ_Y, 0.0)),
		make_spawn(Vector3(20.0, MEZZ_Y + 0.15, 18.0), Vector3(0.0, MEZZ_Y, 0.0)),
		make_spawn(Vector3(0.0, MEZZ_Y + 0.15, 0.0), Vector3(20.0, MEZZ_Y, 0.0)),
		make_spawn(Vector3(0.0, MEZZ_Y + 0.15, -20.0), Vector3(0.0, MEZZ_Y, 0.0)),
		# West Cubicle Sea (Sector A)
		make_spawn(Vector3(-48.0, 0.15, -21.0), Vector3(-48.0, 0.0, 0.0)),
		make_spawn(Vector3(-48.0, 0.15, 21.0), Vector3(-48.0, 0.0, 0.0)),
		make_spawn(Vector3(-68.0, 0.15, -12.0), Vector3(-48.0, 0.0, -12.0)),
		make_spawn(Vector3(-68.0, 0.15, 12.0), Vector3(-48.0, 0.0, 12.0)),
		make_spawn(Vector3(-28.0, 0.15, 0.0), Vector3(-48.0, 0.0, 0.0)),
		# East Cubicle Sea (Sector B)
		make_spawn(Vector3(48.0, 0.15, -21.0), Vector3(48.0, 0.0, 0.0)),
		make_spawn(Vector3(48.0, 0.15, 21.0), Vector3(48.0, 0.0, 0.0)),
		make_spawn(Vector3(68.0, 0.15, -12.0), Vector3(48.0, 0.0, -12.0)),
		make_spawn(Vector3(68.0, 0.15, 12.0), Vector3(48.0, 0.0, 12.0)),
		make_spawn(Vector3(28.0, 0.15, 0.0), Vector3(48.0, 0.0, 0.0)),
		# North Executive Wing
		make_spawn(Vector3(0.0, 0.15, -51.0), Vector3(0.0, 0.0, -34.0)),
		make_spawn(Vector3(-32.0, 0.15, -42.0), Vector3(-32.0, 0.0, -32.0)),
		make_spawn(Vector3(32.0, 0.15, -42.0), Vector3(32.0, 0.0, -32.0)),
		make_spawn(Vector3(-60.0, 0.15, -42.0), Vector3(-48.0, 0.0, -34.0)),
		make_spawn(Vector3(60.0, 0.15, -42.0), Vector3(48.0, 0.0, -34.0)),
		# South Operations Wing (Cafeteria, Archive, Server Vault)
		make_spawn(Vector3(-56.0, 0.15, 45.5), Vector3(-40.0, 0.0, 38.0)),
		make_spawn(Vector3(0.0, 0.15, 53.5), Vector3(0.0, 0.0, 38.0)),
		make_spawn(Vector3(55.0, 0.15, 46.5), Vector3(36.0, 0.0, 38.0)),
	]

	# 12 Gopnik spawns (West Cubicles + SW Cafeteria + NW Executive Suite)
	gopnik_spawns = [
		make_spawn(Vector3(-68.0, 0.15, -18.0), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(-68.0, 0.15, -6.0), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(-68.0, 0.15, 6.0), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(-68.0, 0.15, 18.0), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(-58.0, 0.15, -21.5), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(-58.0, 0.15, 21.5), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(-60.0, 0.15, -42.0), Vector3(0.0, 0.0, -34.0)),
		make_spawn(Vector3(-64.0, 0.15, -33.0), Vector3(0.0, 0.0, -33.0)),
		make_spawn(Vector3(-64.0, 0.15, 32.0), Vector3(0.0, 0.0, 32.0)),
		make_spawn(Vector3(-58.0, 0.15, 45.5), Vector3(-30.0, 0.0, 45.5)),
		make_spawn(Vector3(-48.0, 0.15, -21.0), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(-48.0, 0.15, 21.0), Vector3(0.0, 0.0, 0.0)),
	]

	# 12 Cop spawns (East Cubicles + SE Server Room + NE Executive Suite)
	cop_spawns = [
		make_spawn(Vector3(68.0, 0.15, -18.0), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(68.0, 0.15, -6.0), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(68.0, 0.15, 6.0), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(68.0, 0.15, 18.0), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(58.0, 0.15, -21.5), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(58.0, 0.15, 21.5), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(60.0, 0.15, -42.0), Vector3(0.0, 0.0, -34.0)),
		make_spawn(Vector3(64.0, 0.15, -33.0), Vector3(0.0, 0.0, -33.0)),
		make_spawn(Vector3(64.0, 0.15, 32.0), Vector3(0.0, 0.0, 32.0)),
		make_spawn(Vector3(56.0, 0.15, 46.5), Vector3(30.0, 0.0, 46.5)),
		make_spawn(Vector3(48.0, 0.15, -21.0), Vector3(0.0, 0.0, 0.0)),
		make_spawn(Vector3(48.0, 0.15, 21.0), Vector3(0.0, 0.0, 0.0)),
	]

	# 30 Weapon Spawn Points scaled for the massive 4X corporate floor + Mezzanine
	weapon_spawn_points = [
		# Central Atrium & Mezzanine
		Vector3(0.0, 0.0, -4.5),
		Vector3(0.0, 0.0, 4.5),
		Vector3(-18.5, 0.0, 0.0),
		Vector3(18.5, 0.0, 0.0),
		Vector3(0.0, MEZZ_Y, 0.0),
		Vector3(-20.0, MEZZ_Y, -18.0),
		Vector3(20.0, MEZZ_Y, 18.0),
		Vector3(0.0, MEZZ_Y, -19.5),
		Vector3(0.0, MEZZ_Y, 19.5),
		# West Cubicle Sea
		Vector3(-48.0, 0.0, -11.0),
		Vector3(-48.0, 0.0, 11.0),
		Vector3(-37.0, 0.0, 0.0),
		Vector3(-58.0, 0.0, 0.0),
		Vector3(-67.5, 0.0, -20.0),
		Vector3(-67.5, 0.0, 20.0),
		# East Cubicle Sea
		Vector3(48.0, 0.0, -11.0),
		Vector3(48.0, 0.0, 11.0),
		Vector3(37.0, 0.0, 0.0),
		Vector3(58.0, 0.0, 0.0),
		Vector3(67.5, 0.0, -20.0),
		Vector3(67.5, 0.0, 20.0),
		# North Executive Wing
		Vector3(0.0, 0.0, -50.5),
		Vector3(-32.0, 0.0, -51.5),
		Vector3(32.0, 0.0, -51.5),
		Vector3(-58.5, 0.0, -44.0),
		Vector3(58.5, 0.0, -44.0),
		# South Operations Wing
		Vector3(-46.0, 0.0, 45.5),
		Vector3(-11.0, 0.0, 46.5),
		Vector3(11.0, 0.0, 46.5),
		Vector3(45.0, 0.0, 46.5),
	]

	# 24 Consumable Spawn Points (Cigarettes & Vodka)
	consumable_spawn_points = [
		# Atrium & Mezzanine
		Vector3(-11.0, 0.0, 0.0),
		Vector3(11.0, 0.0, 0.0),
		Vector3(-20.0, MEZZ_Y, 0.0),
		Vector3(20.0, MEZZ_Y, 0.0),
		Vector3(-12.0, MEZZ_Y, 19.5),
		Vector3(12.0, MEZZ_Y, -19.5),
		# West Wing
		Vector3(-48.0, 0.0, -3.5),
		Vector3(-48.0, 0.0, 3.5),
		Vector3(-30.0, 0.0, -19.5),
		Vector3(-30.0, 0.0, 19.5),
		Vector3(-64.5, 0.0, 0.0),
		# East Wing
		Vector3(48.0, 0.0, -3.5),
		Vector3(48.0, 0.0, 3.5),
		Vector3(30.0, 0.0, -19.5),
		Vector3(30.0, 0.0, 19.5),
		Vector3(64.5, 0.0, 0.0),
		# North Wing
		Vector3(-11.0, 0.0, -49.5),
		Vector3(11.0, 0.0, -49.5),
		Vector3(-32.0, 0.0, -33.0),
		Vector3(32.0, 0.0, -33.0),
		# South Wing
		Vector3(-56.0, 0.0, 52.0),
		Vector3(-32.0, 0.0, 52.0),
		Vector3(0.0, 0.0, 53.5),
		Vector3(64.0, 0.0, 46.5),
	]

	# ========================================================================
	# INTERCONNECTED AStar3D WAYPOINT GRAPH ACROSS ALL 5 ZONES + MEZZANINE
	# ========================================================================
	# Atrium Ground Ring
	var at_n := add_waypoint(Vector3(0.0, 0.0, -14.0))
	var at_s := add_waypoint(Vector3(0.0, 0.0, 14.0))
	var at_w := add_waypoint(Vector3(-14.0, 0.0, 0.0))
	var at_e := add_waypoint(Vector3(14.0, 0.0, 0.0))
	var at_nw := add_waypoint(Vector3(-12.0, 0.0, -6.5))
	var at_ne := add_waypoint(Vector3(12.0, 0.0, -6.5))
	var at_sw := add_waypoint(Vector3(-12.0, 0.0, 6.5))
	var at_se := add_waypoint(Vector3(12.0, 0.0, 6.5))
	var at_wn := add_waypoint(Vector3(-21.0, 0.0, -14.0))
	var at_ws := add_waypoint(Vector3(-21.0, 0.0, 14.0))
	var at_en := add_waypoint(Vector3(21.0, 0.0, -14.0))
	var at_es := add_waypoint(Vector3(21.0, 0.0, 14.0))

	connect_waypoints(at_n, at_nw); connect_waypoints(at_n, at_ne)
	connect_waypoints(at_s, at_sw); connect_waypoints(at_s, at_se)
	connect_waypoints(at_w, at_nw); connect_waypoints(at_w, at_sw)
	connect_waypoints(at_e, at_ne); connect_waypoints(at_e, at_se)
	connect_waypoints(at_nw, at_wn); connect_waypoints(at_sw, at_ws)
	connect_waypoints(at_ne, at_en); connect_waypoints(at_se, at_es)
	connect_waypoints(at_wn, at_n); connect_waypoints(at_en, at_n)
	connect_waypoints(at_ws, at_s); connect_waypoints(at_es, at_s)
	connect_waypoints(at_wn, at_w); connect_waypoints(at_ws, at_w)
	connect_waypoints(at_en, at_e); connect_waypoints(at_es, at_e)

	# 2nd-Floor Mezzanine & Skybridge + 4 Staircase Connections
	var mz_nw := add_waypoint(Vector3(-12.0, MEZZ_Y, -19.5))
	var mz_ne := add_waypoint(Vector3(12.0, MEZZ_Y, -19.5))
	var mz_sw := add_waypoint(Vector3(-12.0, MEZZ_Y, 19.5))
	var mz_se := add_waypoint(Vector3(12.0, MEZZ_Y, 19.5))
	var mz_n := add_waypoint(Vector3(0.0, MEZZ_Y, -19.5))
	var mz_s := add_waypoint(Vector3(0.0, MEZZ_Y, 19.5))
	var mz_w := add_waypoint(Vector3(-20.0, MEZZ_Y, 0.0))
	var mz_e := add_waypoint(Vector3(20.0, MEZZ_Y, 0.0))
	var mz_wl := add_waypoint(Vector3(-20.0, MEZZ_Y, -19.5))
	var mz_el := add_waypoint(Vector3(20.0, MEZZ_Y, -19.5))
	var mz_wls := add_waypoint(Vector3(-20.0, MEZZ_Y, 19.5))
	var mz_els := add_waypoint(Vector3(20.0, MEZZ_Y, 19.5))
	var mz_mid := add_waypoint(Vector3(0.0, MEZZ_Y, 0.0))

	connect_waypoints(at_nw, mz_nw)
	connect_waypoints(at_ne, mz_ne)
	connect_waypoints(at_sw, mz_sw)
	connect_waypoints(at_se, mz_se)
	connect_waypoints(mz_nw, mz_n); connect_waypoints(mz_n, mz_ne)
	connect_waypoints(mz_sw, mz_s); connect_waypoints(mz_s, mz_se)
	connect_waypoints(mz_nw, mz_wl); connect_waypoints(mz_wl, mz_w); connect_waypoints(mz_w, mz_wls); connect_waypoints(mz_wls, mz_sw)
	connect_waypoints(mz_ne, mz_el); connect_waypoints(mz_el, mz_e); connect_waypoints(mz_e, mz_els); connect_waypoints(mz_els, mz_se)
	connect_waypoints(mz_w, mz_mid); connect_waypoints(mz_mid, mz_e)

	# West Cubicle Sea Grid (x: -28, -48, -68; z: -20, 0, +20)
	var w_n1 := add_waypoint(Vector3(-28.0, 0.0, -20.5))
	var w_n2 := add_waypoint(Vector3(-48.0, 0.0, -20.5))
	var w_n3 := add_waypoint(Vector3(-68.0, 0.0, -20.5))
	var w_m1 := add_waypoint(Vector3(-28.0, 0.0, 0.0))
	var w_m2n := add_waypoint(Vector3(-48.0, 0.0, -5.5))
	var w_m2s := add_waypoint(Vector3(-48.0, 0.0, 5.5))
	var w_m3n := add_waypoint(Vector3(-62.0, 0.0, -6.0))
	var w_m3s := add_waypoint(Vector3(-62.0, 0.0, 6.0))
	var w_pod := add_waypoint(Vector3(-66.5, 0.0, 0.0))
	var w_s1 := add_waypoint(Vector3(-28.0, 0.0, 20.5))
	var w_s2 := add_waypoint(Vector3(-48.0, 0.0, 20.5))
	var w_s3 := add_waypoint(Vector3(-68.0, 0.0, 20.5))

	connect_waypoints(at_wn, w_n1); connect_waypoints(at_w, w_m1); connect_waypoints(at_ws, w_s1)
	connect_waypoints(w_n1, w_n2); connect_waypoints(w_n2, w_n3)
	connect_waypoints(w_s1, w_s2); connect_waypoints(w_s2, w_s3)
	connect_waypoints(w_n1, w_m1); connect_waypoints(w_m1, w_s1)
	connect_waypoints(w_n2, w_m2n); connect_waypoints(w_m2n, w_m1); connect_waypoints(w_m1, w_m2s); connect_waypoints(w_m2s, w_s2)
	connect_waypoints(w_m2n, w_m3n); connect_waypoints(w_m2s, w_m3s)
	connect_waypoints(w_n3, w_m3n); connect_waypoints(w_s3, w_m3s)
	connect_waypoints(w_m3n, w_pod); connect_waypoints(w_m3s, w_pod)

	# East Cubicle Sea Grid (x: +28, +48, +68; z: -20, 0, +20)
	var e_n1 := add_waypoint(Vector3(28.0, 0.0, -20.5))
	var e_n2 := add_waypoint(Vector3(48.0, 0.0, -20.5))
	var e_n3 := add_waypoint(Vector3(68.0, 0.0, -20.5))
	var e_m1 := add_waypoint(Vector3(28.0, 0.0, 0.0))
	var e_m2n := add_waypoint(Vector3(48.0, 0.0, -5.5))
	var e_m2s := add_waypoint(Vector3(48.0, 0.0, 5.5))
	var e_m3n := add_waypoint(Vector3(62.0, 0.0, -6.0))
	var e_m3s := add_waypoint(Vector3(62.0, 0.0, 6.0))
	var e_pod := add_waypoint(Vector3(66.5, 0.0, 0.0))
	var e_s1 := add_waypoint(Vector3(28.0, 0.0, 20.5))
	var e_s2 := add_waypoint(Vector3(48.0, 0.0, 20.5))
	var e_s3 := add_waypoint(Vector3(68.0, 0.0, 20.5))

	connect_waypoints(at_en, e_n1); connect_waypoints(at_e, e_m1); connect_waypoints(at_es, e_s1)
	connect_waypoints(e_n1, e_n2); connect_waypoints(e_n2, e_n3)
	connect_waypoints(e_s1, e_s2); connect_waypoints(e_s2, e_s3)
	connect_waypoints(e_n1, e_m1); connect_waypoints(e_m1, e_s1)
	connect_waypoints(e_n2, e_m2n); connect_waypoints(e_m2n, e_m1); connect_waypoints(e_m1, e_m2s); connect_waypoints(e_m2s, e_s2)
	connect_waypoints(e_m2n, e_m3n); connect_waypoints(e_m2s, e_m3s)
	connect_waypoints(e_n3, e_m3n); connect_waypoints(e_s3, e_m3s)
	connect_waypoints(e_m3n, e_pod); connect_waypoints(e_m3s, e_pod)

	# North Executive Corridor & Rooms (z = -32.5 spine + Elevator Lobby + Boardrooms + Suites)
	var nc_w2 := add_waypoint(Vector3(-60.0, 0.0, -32.5))
	var nc_w1 := add_waypoint(Vector3(-36.0, 0.0, -32.5))
	var nc_mid := add_waypoint(Vector3(0.0, 0.0, -32.5))
	var nc_e1 := add_waypoint(Vector3(36.0, 0.0, -32.5))
	var nc_e2 := add_waypoint(Vector3(60.0, 0.0, -32.5))

	var n_elev := add_waypoint(Vector3(0.0, 0.0, -50.5))
	var n_elev_w := add_waypoint(Vector3(-14.0, 0.0, -47.0))
	var n_elev_e := add_waypoint(Vector3(14.0, 0.0, -47.0))
	var n_brd_w := add_waypoint(Vector3(-32.0, 0.0, -41.5))
	var n_brd_wn := add_waypoint(Vector3(-32.0, 0.0, -52.0))
	var n_brd_e := add_waypoint(Vector3(32.0, 0.0, -41.5))
	var n_brd_en := add_waypoint(Vector3(32.0, 0.0, -52.0))
	var n_ste_w := add_waypoint(Vector3(-56.0, 0.0, -43.5))
	var n_ste_e := add_waypoint(Vector3(56.0, 0.0, -43.5))

	connect_waypoints(nc_w2, nc_w1); connect_waypoints(nc_w1, nc_mid); connect_waypoints(nc_mid, nc_e1); connect_waypoints(nc_e1, nc_e2)
	connect_waypoints(at_n, nc_mid); connect_waypoints(w_n1, nc_w1); connect_waypoints(w_n2, nc_w2); connect_waypoints(w_n3, nc_w2)
	connect_waypoints(e_n1, nc_e1); connect_waypoints(e_n2, nc_e2); connect_waypoints(e_n3, nc_e2)
	connect_waypoints(nc_mid, n_elev); connect_waypoints(n_elev, n_elev_w); connect_waypoints(n_elev, n_elev_e)
	connect_waypoints(n_elev_w, n_brd_w); connect_waypoints(n_elev_e, n_brd_e)
	connect_waypoints(nc_w1, n_brd_w); connect_waypoints(n_brd_w, n_brd_wn); connect_waypoints(n_brd_w, n_ste_w); connect_waypoints(nc_w2, n_ste_w)
	connect_waypoints(nc_e1, n_brd_e); connect_waypoints(n_brd_e, n_brd_en); connect_waypoints(n_brd_e, n_ste_e); connect_waypoints(nc_e2, n_ste_e)

	# South Operations Spine & Rooms (z = +32.5 spine + Cafeteria + Archive Maze + Server Room)
	var sc_w2 := add_waypoint(Vector3(-60.0, 0.0, 32.5))
	var sc_w1 := add_waypoint(Vector3(-35.0, 0.0, 32.5))
	var sc_mid := add_waypoint(Vector3(0.0, 0.0, 32.5))
	var sc_e1 := add_waypoint(Vector3(35.0, 0.0, 32.5))
	var sc_e2 := add_waypoint(Vector3(60.0, 0.0, 32.5))

	var s_caf_w := add_waypoint(Vector3(-59.0, 0.0, 45.5))
	var s_caf_e := add_waypoint(Vector3(-34.0, 0.0, 45.5))
	var s_arc_w := add_waypoint(Vector3(-11.2, 0.0, 46.5))
	var s_arc_e := add_waypoint(Vector3(11.2, 0.0, 46.5))
	var s_arc_s := add_waypoint(Vector3(0.0, 0.0, 54.0))
	var s_srv_w := add_waypoint(Vector3(35.0, 0.0, 46.5))
	var s_srv_e := add_waypoint(Vector3(55.0, 0.0, 46.5))

	connect_waypoints(sc_w2, sc_w1); connect_waypoints(sc_w1, sc_mid); connect_waypoints(sc_mid, sc_e1); connect_waypoints(sc_e1, sc_e2)
	connect_waypoints(at_s, sc_mid); connect_waypoints(w_s1, sc_w1); connect_waypoints(w_s2, sc_w2); connect_waypoints(w_s3, sc_w2)
	connect_waypoints(e_s1, sc_e1); connect_waypoints(e_s2, sc_e2); connect_waypoints(e_s3, sc_e2)
	connect_waypoints(sc_w2, s_caf_w); connect_waypoints(sc_w1, s_caf_e); connect_waypoints(s_caf_w, s_caf_e)
	connect_waypoints(s_caf_e, s_arc_w); connect_waypoints(sc_mid, s_arc_w); connect_waypoints(sc_mid, s_arc_e)
	connect_waypoints(s_arc_w, s_arc_s); connect_waypoints(s_arc_e, s_arc_s); connect_waypoints(s_arc_e, s_srv_w)
	connect_waypoints(sc_e1, s_srv_w); connect_waypoints(sc_e2, s_srv_e); connect_waypoints(s_srv_w, s_srv_e)
