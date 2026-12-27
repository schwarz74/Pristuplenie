class_name MapBackrooms
extends MapBase
## Map 5: "Zakulisye" (The Backrooms — Level 0 Liminal Maze)
## A 48m x 48m (8x8 architectural grid, ceiling 3.4m) liminal Level 0 labyrinth
## soaked in sickly mono-yellow patterned wallpaper, damp stained mustard carpet,
## grimy acoustic drop-ceiling tiles, buzzing fluorescent troffers (with live
## flickering & dead bulbs), central & NE pillar halls, offset corridors,
## wide pass-through archways, and waist-high partition cover — zero dead-ends.

const GRID_N: int = 8
const CELL: float = 6.0
const HALF_EXT: float = 24.0   # 8 * 6.0 / 2
const WALL_H: float = 3.4
const WALL_T: float = 0.34
const ARCH_W: float = 3.2
const ARCH_H: float = 2.75

# 0 = open, 1 = solid wall, 2 = wide Backrooms archway (passable)
var _h_walls: Array[Array] = []   # [row 1..7][col 0..7]
var _v_walls: Array[Array] = []   # [row 0..7][col 1..7]

# Live flickering fluorescent lights for eerie Level 0 atmosphere
var _flicker_lights: Array[Dictionary] = []
var _flicker_time: float = 0.0


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.24, 0.22, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.68, 0.44)
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_light_color = Color(0.54, 0.50, 0.30)
	env.fog_density = 0.024

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)


func _build_map_geometry() -> void:
	_init_maze_layout()

	# 1. Damp Stained Carpet Floor & Suspended Acoustic Drop-Ceiling (48m x 48m)
	add_box(Vector3(0.0, -0.20, 0.0), Vector3(48.8, 0.4, 48.8), "backrooms_carpet", Vector3(0.28, 0.28, 0.28), true)
	add_box(Vector3(0.0, WALL_H + 0.20, 0.0), Vector3(48.8, 0.4, 48.8), "backrooms_ceiling", Vector3(0.32, 0.32, 0.32), true)

	# 2. Enclosing Perimeter Walls + Baseboard Trim
	add_box(Vector3(0.0, WALL_H * 0.5, -HALF_EXT), Vector3(48.6, WALL_H, WALL_T), "backrooms_wallpaper", Vector3(0.32, 0.32, 0.32), true)
	add_box(Vector3(0.0, WALL_H * 0.5, HALF_EXT), Vector3(48.6, WALL_H, WALL_T), "backrooms_wallpaper", Vector3(0.32, 0.32, 0.32), true)
	add_box(Vector3(-HALF_EXT, WALL_H * 0.5, 0.0), Vector3(WALL_T, WALL_H, 48.6), "backrooms_wallpaper", Vector3(0.32, 0.32, 0.32), true)
	add_box(Vector3(HALF_EXT, WALL_H * 0.5, 0.0), Vector3(WALL_T, WALL_H, 48.6), "backrooms_wallpaper", Vector3(0.32, 0.32, 0.32), true)

	add_box(Vector3(0.0, 0.09, -HALF_EXT + 0.19), Vector3(48.0, 0.18, 0.05), "backrooms_trim", Vector3(0.5, 0.5, 0.5), false)
	add_box(Vector3(0.0, 0.09, HALF_EXT - 0.19), Vector3(48.0, 0.18, 0.05), "backrooms_trim", Vector3(0.5, 0.5, 0.5), false)
	add_box(Vector3(-HALF_EXT + 0.19, 0.09, 0.0), Vector3(0.05, 0.18, 48.0), "backrooms_trim", Vector3(0.5, 0.5, 0.5), false)
	add_box(Vector3(HALF_EXT - 0.19, 0.09, 0.0), Vector3(0.05, 0.18, 48.0), "backrooms_trim", Vector3(0.5, 0.5, 0.5), false)

	# 3. Build Internal Horizontal & Vertical Backrooms Walls + Wide Archways
	for r in range(1, GRID_N):
		var z_wall := -HALF_EXT + float(r) * CELL
		for c in range(GRID_N):
			var wall_type: int = _h_walls[r][c]
			if wall_type == 0:
				continue
			var x0 := -HALF_EXT + float(c) * CELL
			var x1 := x0 + CELL
			if wall_type == 1:
				add_box(Vector3((x0 + x1) * 0.5, WALL_H * 0.5, z_wall), Vector3(CELL + WALL_T, WALL_H, WALL_T), "backrooms_wallpaper", Vector3(0.32, 0.32, 0.32), true)
				add_box(Vector3((x0 + x1) * 0.5, 0.09, z_wall), Vector3(CELL + WALL_T, 0.18, WALL_T + 0.06), "backrooms_trim", Vector3(0.5, 0.5, 0.5), false)
			elif wall_type == 2:
				_add_backrooms_archway(Vector3(x0, 0.0, z_wall), Vector3(x1, 0.0, z_wall))

	for r in range(GRID_N):
		var z0 := -HALF_EXT + float(r) * CELL
		var z1 := z0 + CELL
		for c in range(1, GRID_N):
			var wall_type: int = _v_walls[r][c]
			if wall_type == 0:
				continue
			var x_wall := -HALF_EXT + float(c) * CELL
			if wall_type == 1:
				add_box(Vector3(x_wall, WALL_H * 0.5, (z0 + z1) * 0.5), Vector3(WALL_T, WALL_H, CELL + WALL_T), "backrooms_wallpaper", Vector3(0.32, 0.32, 0.32), true)
				add_box(Vector3(x_wall, 0.09, (z0 + z1) * 0.5), Vector3(WALL_T + 0.06, 0.18, CELL + WALL_T), "backrooms_trim", Vector3(0.5, 0.5, 0.5), false)
			elif wall_type == 2:
				_add_backrooms_archway(Vector3(x_wall, 0.0, z0), Vector3(x_wall, 0.0, z1))

	# 4. Iconic Backrooms Structural Pillars (placed cleanly on grid vertices, never blocking cell paths!)
	var pillar_spots: Array[Vector3] = [
		# Central Open Pillar Hall (c=3..4, r=3..4)
		Vector3(0.0, 0.0, 0.0),
		Vector3(-6.0, 0.0, 0.0),
		Vector3(6.0, 0.0, 0.0),
		Vector3(0.0, 0.0, -6.0),
		Vector3(0.0, 0.0, 6.0),
		# North-East "Endless Pillar Forest" (c=5..7, r=0..2)
		Vector3(12.0, 0.0, -18.0),
		Vector3(18.0, 0.0, -18.0),
		Vector3(12.0, 0.0, -12.0),
		Vector3(18.0, 0.0, -12.0),
		Vector3(6.0, 0.0, -18.0),
		Vector3(6.0, 0.0, -12.0),
		# South-West & South-East room corners
		Vector3(-12.0, 0.0, 12.0),
		Vector3(-18.0, 0.0, 18.0),
		Vector3(12.0, 0.0, 12.0),
		Vector3(18.0, 0.0, 6.0),
		Vector3(-12.0, 0.0, -6.0),
	]
	for pp: Vector3 in pillar_spots:
		_add_backrooms_pillar(pp)

	# 5. Waist-High Yellow Partition Half-Walls (offset off-axis from cell spines for crisp crouch cover!)
	_add_half_partition(Vector3(-1.4, 0.0, -1.5), Vector3(1.8, 1.32, 0.28))
	_add_half_partition(Vector3(1.4, 0.0, 1.5), Vector3(1.8, 1.32, 0.28))
	_add_half_partition(Vector3(13.6, 0.0, -13.6), Vector3(0.28, 1.32, 1.8))
	_add_half_partition(Vector3(7.6, 0.0, -16.5), Vector3(1.8, 1.32, 0.28))
	_add_half_partition(Vector3(-13.6, 0.0, 10.6), Vector3(0.28, 1.32, 1.8))
	_add_half_partition(Vector3(10.6, 0.0, 10.6), Vector3(1.8, 1.32, 0.28))
	_add_half_partition(Vector3(-10.6, 0.0, -13.6), Vector3(1.8, 1.32, 0.28))
	_add_half_partition(Vector3(16.6, 0.0, 16.6), Vector3(0.28, 1.32, 1.8))

	# 6. Sparse Uncanny Liminal Details (damp carpet blotches, breaker boxes, lone forgotten desk/chair)
	var damp_spots: Array[Vector3] = [
		Vector3(-3.0, 0.012, -3.0),
		Vector3(15.0, 0.012, -21.0),
		Vector3(-21.0, 0.012, 15.0),
		Vector3(9.0, 0.012, 15.0),
		Vector3(-15.0, 0.012, -9.0),
		Vector3(21.0, 0.012, -3.0),
	]
	for ds: Vector3 in damp_spots:
		add_box(ds, Vector3(3.4, 0.02, 2.8), "backrooms_damp_patch", Vector3(0.5, 0.5, 0.5), false)

	# Humming metal electrical junction boxes mounted on a few pillars
	add_box(Vector3(0.0, 1.55, -0.58), Vector3(0.55, 0.72, 0.14), "metal_rust", Vector3.ONE, false)
	add_box(Vector3(12.0, 1.55, -12.58), Vector3(0.55, 0.72, 0.14), "metal_rust", Vector3.ONE, false)
	add_box(Vector3(-12.0, 1.55, 11.42), Vector3(0.55, 0.72, 0.14), "metal_rust", Vector3.ONE, false)

	# Lone uncanny forgotten office desk & crooked chair in an outer alcove (SW & NE corners)
	_add_forgotten_desk(Vector3(-22.2, 0.0, 21.8), 16.0)
	_add_forgotten_desk(Vector3(22.2, 0.0, -21.8), -162.0)

	# 7. Buzzing Fluorescent Ceiling Troffer Grid (mix of lit, dim/dead, and live flickering tubes!)
	_build_fluorescent_ceiling_grid()


func _process(delta: float) -> void:
	if _flicker_lights.is_empty():
		return
	_flicker_time += delta
	for entry: Dictionary in _flicker_lights:
		var lamp: OmniLight3D = entry["lamp"]
		var panel: MeshInstance3D = entry["panel"]
		var phase: float = entry["phase"]
		var base_energy: float = entry["base_energy"]
		var wave := sin(_flicker_time * 19.0 + phase) * sin(_flicker_time * 7.3 + phase * 1.7)
		var is_off := wave > 0.62
		var energy := base_energy * 0.12 if is_off else base_energy * (0.90 + 0.10 * sin(_flicker_time * 31.0 + phase))
		if is_instance_valid(lamp):
			lamp.light_energy = energy
		if is_instance_valid(panel):
			panel.material_override = TextureFactory.get_material("backrooms_light_off" if is_off else "backrooms_light")


func _init_maze_layout() -> void:
	_h_walls.clear()
	_v_walls.clear()
	for r in range(GRID_N + 1):
		var row_arr: Array = []
		for _c in range(GRID_N):
			row_arr.append(0)
		_h_walls.append(row_arr)
	for r in range(GRID_N):
		var row_arr: Array = []
		for _c in range(GRID_N + 1):
			row_arr.append(0)
		_v_walls.append(row_arr)

	# Carefully sculpted Level 0 wall plan (verified 100% connected, zero dead-ends, strong flanking loops)
	# Horizontal walls H[r][c] (r = 1..7, c = 0..7)
	var h_spec: Array[Array] = [
		[1, 1, 1], [1, 2, 2], [1, 4, 1],
		[2, 0, 2], [2, 1, 1], [2, 3, 2], [2, 5, 2], [2, 6, 1],
		[3, 1, 2], [3, 2, 1], [3, 3, 2], [3, 5, 1], [3, 7, 2],
		[4, 0, 1], [4, 2, 2], [4, 6, 2],
		[5, 1, 1], [5, 3, 1], [5, 4, 2], [5, 5, 2], [5, 6, 1],
		[6, 0, 2], [6, 2, 1], [6, 4, 1], [6, 5, 2], [6, 7, 1],
		[7, 1, 2], [7, 3, 2], [7, 5, 1], [7, 6, 2],
	]
	for item: Array in h_spec:
		_h_walls[int(item[0])][int(item[1])] = int(item[2])

	# Vertical walls V[r][c] (r = 0..7, c = 1..7)
	var v_spec: Array[Array] = [
		[0, 1, 2], [0, 3, 1], [0, 4, 2], [0, 6, 2],
		[1, 2, 2], [1, 3, 1], [1, 4, 1], [1, 7, 2],
		[2, 1, 1], [2, 2, 2], [2, 3, 2], [2, 5, 2],
		[3, 1, 2], [3, 5, 2], [3, 6, 1], [3, 7, 2],
		[4, 2, 1], [4, 3, 2], [4, 5, 1], [4, 6, 2], [4, 7, 1],
		[5, 1, 2], [5, 3, 2], [5, 4, 1], [5, 6, 1],
		[6, 1, 1], [6, 2, 2], [6, 4, 2], [6, 5, 1], [6, 7, 2],
		[7, 2, 2], [7, 3, 1], [7, 5, 2], [7, 6, 2],
	]
	for item: Array in v_spec:
		_v_walls[int(item[0])][int(item[1])] = int(item[2])


func _add_backrooms_archway(start: Vector3, end: Vector3) -> void:
	# Wide yellow wallpapered pass-through opening (no wooden door frame — pure eerie Backrooms drywall!)
	var delta_v := end - start
	var length := Vector2(delta_v.x, delta_v.z).length()
	if length < 0.2:
		return
	var dir := Vector3(delta_v.x, 0.0, delta_v.z).normalized()
	var yaw := atan2(dir.x, dir.z)
	var mat := TextureFactory.get_material("backrooms_wallpaper", Vector3(0.32, 0.32, 0.32))
	var trim := TextureFactory.get_material("backrooms_trim", Vector3(0.5, 0.5, 0.5))

	var side_len := maxf(0.2, (length - ARCH_W) * 0.5)
	var lintel_h := maxf(0.1, WALL_H - ARCH_H)

	var parent := Node3D.new()
	parent.position = start
	parent.rotation.y = yaw
	_geo_root.add_child(parent)

	_add_local_box(parent, Vector3(0.0, WALL_H * 0.5, side_len * 0.5), Vector3(WALL_T, WALL_H, side_len), mat, true)
	_add_local_box(parent, Vector3(0.0, WALL_H * 0.5, length - side_len * 0.5), Vector3(WALL_T, WALL_H, side_len), mat, true)
	_add_local_box(parent, Vector3(0.0, ARCH_H + lintel_h * 0.5, length * 0.5), Vector3(WALL_T, lintel_h, ARCH_W + 0.04), mat, true)
	_add_local_box(parent, Vector3(0.0, 0.09, side_len * 0.5), Vector3(WALL_T + 0.05, 0.18, side_len), trim, false)
	_add_local_box(parent, Vector3(0.0, 0.09, length - side_len * 0.5), Vector3(WALL_T + 0.05, 0.18, side_len), trim, false)


func _add_backrooms_pillar(pos: Vector3) -> void:
	add_box(pos + Vector3(0.0, WALL_H * 0.5, 0.0), Vector3(1.05, WALL_H, 1.05), "backrooms_wallpaper", Vector3(0.35, 0.35, 0.35), true)
	add_box(pos + Vector3(0.0, 0.09, 0.0), Vector3(1.12, 0.18, 1.12), "backrooms_trim", Vector3(0.5, 0.5, 0.5), false)


func _add_half_partition(pos: Vector3, sz: Vector3) -> void:
	add_box(pos + Vector3(0.0, sz.y * 0.5, 0.0), sz, "backrooms_wallpaper", Vector3(0.35, 0.35, 0.35), true)
	add_box(pos + Vector3(0.0, sz.y + 0.04, 0.0), Vector3(sz.x + 0.06, 0.08, sz.z + 0.06), "backrooms_trim", Vector3(0.5, 0.5, 0.5), false)
	add_box(pos + Vector3(0.0, 0.09, 0.0), Vector3(sz.x + 0.05, 0.18, sz.z + 0.05), "backrooms_trim", Vector3(0.5, 0.5, 0.5), false)


func _add_forgotten_desk(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)
	var wood := TextureFactory.get_material("wood_worn")
	var metal := TextureFactory.get_material("metal_rust")
	_add_local_box(root, Vector3(0.0, 0.78, 0.0), Vector3(1.6, 0.10, 0.85), wood, true)
	_add_local_box(root, Vector3(-0.70, 0.39, 0.0), Vector3(0.12, 0.76, 0.78), wood, true)
	_add_local_box(root, Vector3(0.70, 0.39, 0.0), Vector3(0.12, 0.76, 0.78), wood, true)
	_add_local_box(root, Vector3(0.15, 0.44, 0.75), Vector3(0.46, 0.07, 0.46), metal, false)
	_add_local_box(root, Vector3(0.15, 0.72, 0.96), Vector3(0.46, 0.48, 0.07), metal, false)


func _build_fluorescent_ceiling_grid() -> void:
	_flicker_lights.clear()
	var lit_mat := TextureFactory.get_material("backrooms_light")
	var off_mat := TextureFactory.get_material("backrooms_light_off")

	# Deliberately dark/burned-out cells for eerie shadow pockets
	var dead_cells := {
		Vector2i(1, 5): true,
		Vector2i(0, 6): true,
		Vector2i(6, 1): true,
		Vector2i(5, 6): true,
		Vector2i(2, 2): true,
	}
	# Flickering cells with unstable fluorescent ballasts
	var flicker_cells := {
		Vector2i(3, 3): 0.0,
		Vector2i(1, 1): 1.7,
		Vector2i(6, 5): 3.2,
		Vector2i(2, 6): 4.8,
	}

	for r in range(GRID_N):
		for c in range(GRID_N):
			var center := _cell_center(c, r)
			var key := Vector2i(c, r)
			var is_dead := dead_cells.has(key)
			var is_flicker := flicker_cells.has(key)

			# Recessed ceiling troffer mesh in every cell
			var panel_mi := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.85, 0.06, 0.95)
			panel_mi.mesh = box
			panel_mi.material_override = off_mat if is_dead else lit_mat
			panel_mi.position = Vector3(center.x, WALL_H - 0.03, center.z)
			_geo_root.add_child(panel_mi)

			if is_dead:
				continue

			# Place OmniLights in a clean staggered density so lighting is rich, evenly yellow, and fast
			if is_flicker or ((r + c) % 2 == 0):
				var lamp := OmniLight3D.new()
				lamp.position = Vector3(center.x, WALL_H - 0.35, center.z)
				lamp.light_color = Color(0.98, 0.93, 0.64)
				var base_e := 1.45 if is_flicker else 1.35
				lamp.light_energy = base_e
				lamp.omni_range = 12.5
				lamp.shadow_enabled = false
				_geo_root.add_child(lamp)

				if is_flicker:
					_flicker_lights.append({
						"lamp": lamp,
						"panel": panel_mi,
						"phase": float(flicker_cells[key]),
						"base_energy": base_e,
					})


func _cell_center(c: int, r: int) -> Vector3:
	return Vector3(-HALF_EXT + (float(c) + 0.5) * CELL, 0.2, -HALF_EXT + (float(r) + 0.5) * CELL)


func _define_spawns_and_nav() -> void:
	# TDM Spawns: Russian Cops breach from North-West labyrinth; Gopniks start in South-East maze
	cop_spawns = [
		make_spawn(_cell_center(0, 0), _cell_center(1, 0)),
		make_spawn(_cell_center(2, 0), _cell_center(2, 1)),
		make_spawn(_cell_center(0, 2), _cell_center(0, 3)),
		make_spawn(_cell_center(1, 1), _cell_center(2, 1)),
	]
	gopnik_spawns = [
		make_spawn(_cell_center(7, 7), _cell_center(6, 7)),
		make_spawn(_cell_center(5, 7), _cell_center(5, 6)),
		make_spawn(_cell_center(7, 5), _cell_center(6, 5)),
		make_spawn(_cell_center(6, 6), _cell_center(5, 6)),
	]

	# FFA Spawns: 8 spread evenly across perimeter & distinct rooms
	ffa_spawns = [
		make_spawn(_cell_center(0, 0), _cell_center(1, 0)),
		make_spawn(_cell_center(4, 0), _cell_center(5, 0)),
		make_spawn(_cell_center(7, 1), _cell_center(6, 1)),
		make_spawn(_cell_center(7, 4), _cell_center(7, 3)),
		make_spawn(_cell_center(7, 7), _cell_center(6, 7)),
		make_spawn(_cell_center(3, 7), _cell_center(3, 6)),
		make_spawn(_cell_center(0, 6), _cell_center(0, 5)),
		make_spawn(_cell_center(0, 3), _cell_center(1, 3)),
	]

	# 10 Weapon Pickups across central pillar hall, pillar forest, and key corridors
	weapon_spawn_points = [
		_cell_center(3, 3),   # Central Pillar Hall NW
		_cell_center(4, 4),   # Central Pillar Hall SE
		_cell_center(6, 1),   # NE Pillar Forest
		_cell_center(5, 0),   # North Hallway
		_cell_center(1, 2),   # NW Corridor
		_cell_center(1, 5),   # SW Dim Zone
		_cell_center(2, 7),   # South-West Wing
		_cell_center(6, 4),   # East Mid Maze
		_cell_center(5, 6),   # SE Partitioned Room
		_cell_center(2, 4),   # West Mid Passage
	]

	# 6 Healing Consumable Pickups (Cigarettes & Vodka)
	consumable_spawn_points = [
		_cell_center(3, 4),   # Central Pillar Hall SW
		_cell_center(7, 0),   # NE Corner Alcove
		_cell_center(0, 4),   # West Corridor
		_cell_center(4, 6),   # South-Center Maze
		_cell_center(7, 3),   # East Passage
		_cell_center(3, 1),   # North-Center Alcove
	]

	# Exact AStar3D Waypoint Graph: 1 waypoint per cell, connected ONLY across open edges & archways!
	var wp_ids: Array[Array] = []
	for r in range(GRID_N):
		var row_ids: Array = []
		for c in range(GRID_N):
			row_ids.append(add_waypoint(_cell_center(c, r)))
		wp_ids.append(row_ids)

	for r in range(GRID_N):
		for c in range(GRID_N):
			# Connect South if no solid horizontal wall between (c, r) and (c, r+1)
			if r + 1 < GRID_N and int(_h_walls[r + 1][c]) != 1:
				connect_waypoints(int(wp_ids[r][c]), int(wp_ids[r + 1][c]))
			# Connect East if no solid vertical wall between (c, r) and (c+1, r)
			if c + 1 < GRID_N and int(_v_walls[r][c + 1]) != 1:
				connect_waypoints(int(wp_ids[r][c]), int(wp_ids[r][c + 1]))
