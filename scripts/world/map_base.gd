class_name MapBase
extends Node3D
## Base class for all Pristuplenie maps.
## Provides modular PS2-styled geometry builders, spawn point registries,
## random pickup spawners, and an AStar3D waypoint graph for bot navigation.

var ffa_spawns: Array[Transform3D] = []
var gopnik_spawns: Array[Transform3D] = []
var cop_spawns: Array[Transform3D] = []
var weapon_spawn_points: Array[Vector3] = []
var consumable_spawn_points: Array[Vector3] = []
var active_pickups: Array[Node] = []

var astar: AStar3D = AStar3D.new()
var _waypoint_positions: Array[Vector3] = []
var _geo_root: Node3D
var _pickup_root: Node3D


func _ready() -> void:
	_geo_root = Node3D.new()
	_geo_root.name = "Geometry"
	add_child(_geo_root)

	_pickup_root = Node3D.new()
	_pickup_root.name = "Pickups"
	add_child(_pickup_root)

	_build_environment()
	_build_map_geometry()
	_define_spawns_and_nav()
	_spawn_all_pickups()


# Override in concrete maps
func _build_environment() -> void:
	pass

func _build_map_geometry() -> void:
	pass

func _define_spawns_and_nav() -> void:
	pass


# ============================================================================
# SPAWN & NAVIGATION QUERIES (Used by MatchManager & BotController)
# ============================================================================

func get_spawn_transform(team: GameConfig.Team, slot_index: int) -> Transform3D:
	var list: Array[Transform3D] = ffa_spawns
	if team == GameConfig.Team.GOPNIKS and not gopnik_spawns.is_empty():
		list = gopnik_spawns
	elif team == GameConfig.Team.COPS and not cop_spawns.is_empty():
		list = cop_spawns
	if list.is_empty():
		return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.2, 0.0))
	return list[slot_index % list.size()]


func get_safest_ffa_spawn(combatants: Array[Combatant]) -> Transform3D:
	if ffa_spawns.is_empty():
		return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.2, 0.0))
	var best_spawn := ffa_spawns[0]
	var best_min_dist := -1.0
	for sp: Transform3D in ffa_spawns:
		var min_d := 9999.0
		for c: Combatant in combatants:
			if is_instance_valid(c) and c.is_alive:
				min_d = minf(min_d, sp.origin.distance_to(c.global_position))
		# Add tiny randomness so spawns don't become totally predictable
		min_d += randf_range(0.0, 2.5)
		if min_d > best_min_dist:
			best_min_dist = min_d
			best_spawn = sp
	return best_spawn


func reset_pickups_for_round() -> void:
	for p: Node in active_pickups:
		if is_instance_valid(p) and p.has_method("reset_for_round"):
			p.call("reset_for_round")


func _spawn_all_pickups() -> void:
	active_pickups.clear()
	for pos: Vector3 in weapon_spawn_points:
		var pickup := PickupItem.new()
		pickup.is_weapon_pickup = true
		pickup.position = pos
		_pickup_root.add_child(pickup)
		active_pickups.append(pickup)

	for pos: Vector3 in consumable_spawn_points:
		var pickup := PickupItem.new()
		pickup.is_weapon_pickup = false
		pickup.position = pos
		_pickup_root.add_child(pickup)
		active_pickups.append(pickup)


func add_waypoint(pos: Vector3) -> int:
	var id := _waypoint_positions.size()
	_waypoint_positions.append(pos)
	astar.add_point(id, pos)
	return id


func connect_waypoints(id_a: int, id_b: int) -> void:
	if astar.has_point(id_a) and astar.has_point(id_b):
		astar.connect_points(id_a, id_b, true)


func find_nav_path(from_pos: Vector3, to_pos: Vector3) -> PackedVector3Array:
	if _waypoint_positions.is_empty():
		return PackedVector3Array([to_pos])
	var start_id := astar.get_closest_point(from_pos)
	var end_id := astar.get_closest_point(to_pos)
	if start_id == -1 or end_id == -1:
		return PackedVector3Array([to_pos])
	var path := astar.get_point_path(start_id, end_id)
	path.append(to_pos)
	return path


func get_random_waypoint() -> Vector3:
	if _waypoint_positions.is_empty():
		return Vector3.ZERO
	return _waypoint_positions[randi() % _waypoint_positions.size()]


func make_spawn(pos: Vector3, look_at_pos: Vector3) -> Transform3D:
	var dir := Vector3(look_at_pos.x - pos.x, 0.0, look_at_pos.z - pos.z)
	var yaw := atan2(-dir.x, -dir.z) if dir.length_squared() > 0.001 else 0.0
	return Transform3D(Basis.from_euler(Vector3(0.0, yaw, 0.0)), pos)


# ============================================================================
# MODULAR PS2 GEOMETRY & PROP HELPERS
# ============================================================================

func add_box(center: Vector3, size: Vector3, mat_name: String, uv_scale: Vector3 = Vector3.ONE, with_collision: bool = true) -> StaticBody3D:
	var mat := TextureFactory.get_material(mat_name, uv_scale)
	return add_box_mat(center, size, mat, with_collision)


func add_box_mat(center: Vector3, size: Vector3, mat: Material, with_collision: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = GameConfig.LAYER_WORLD if with_collision else 0
	body.collision_mask = 0
	body.position = center

	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	body.add_child(mi)

	if with_collision:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)

	_geo_root.add_child(body)
	return body


func add_wall_with_doorway(
	start: Vector3,
	end: Vector3,
	height: float,
	thickness: float,
	door_t: float,
	door_width: float,
	door_height: float,
	mat_name: String
) -> void:
	## Builds a wall segment from `start` to `end` along XZ with a cleanly framed doorway at `door_t` (0..1).
	var delta_v := end - start
	var length := Vector2(delta_v.x, delta_v.z).length()
	if length < 0.2:
		return
	var dir := Vector3(delta_v.x, 0.0, delta_v.z).normalized()
	var yaw := atan2(dir.x, dir.z)
	var uv := Vector3(0.35, 0.35, 0.35)
	var mat := TextureFactory.get_material(mat_name, uv)

	var door_center := length * clampf(door_t, 0.1, 0.9)
	var left_len := maxf(0.0, door_center - door_width * 0.5)
	var right_start := minf(length, door_center + door_width * 0.5)
	var right_len := maxf(0.0, length - right_start)
	var lintel_h := maxf(0.0, height - door_height)

	var parent := Node3D.new()
	parent.position = Vector3(start.x, start.y, start.z)
	parent.rotation.y = yaw
	_geo_root.add_child(parent)

	if left_len > 0.05:
		_add_local_box(parent, Vector3(0.0, height * 0.5, left_len * 0.5), Vector3(thickness, height, left_len), mat, true)
	if right_len > 0.05:
		_add_local_box(parent, Vector3(0.0, height * 0.5, right_start + right_len * 0.5), Vector3(thickness, height, right_len), mat, true)
	if lintel_h > 0.05:
		_add_local_box(parent, Vector3(0.0, door_height + lintel_h * 0.5, door_center), Vector3(thickness, lintel_h, door_width), mat, true)

	# Wooden doorframe trim
	var trim_mat := TextureFactory.get_material("wood_worn")
	_add_local_box(parent, Vector3(0.0, door_height * 0.5, door_center - door_width * 0.5 + 0.04), Vector3(thickness + 0.06, door_height, 0.08), trim_mat, false)
	_add_local_box(parent, Vector3(0.0, door_height * 0.5, door_center + door_width * 0.5 - 0.04), Vector3(thickness + 0.06, door_height, 0.08), trim_mat, false)
	_add_local_box(parent, Vector3(0.0, door_height - 0.04, door_center), Vector3(thickness + 0.06, 0.08, door_width), trim_mat, false)


func _add_local_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, with_collision: bool) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = GameConfig.LAYER_WORLD if with_collision else 0
	body.collision_mask = 0
	body.position = pos

	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	body.add_child(mi)

	if with_collision:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)

	parent.add_child(body)


func add_soviet_car(pos: Vector3, yaw_deg: float, mat_name: String = "car_blue") -> void:
	## Iconic boxy Lada/Zhiguli parked car (great waist + chest cover in the courtyard).
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)

	var paint := TextureFactory.get_material(mat_name)
	var glass := TextureFactory.get_material("glass_dark")
	var tire := TextureFactory.make_solid_material(Color(0.08, 0.08, 0.09), 0.9, 0.0)
	var bumper := TextureFactory.make_solid_material(Color(0.55, 0.56, 0.58), 0.4, 0.5)

	# Lower body + cabin (solid cover)
	_add_local_box(root, Vector3(0.0, 0.62, 0.0), Vector3(1.85, 0.72, 4.15), paint, true)
	_add_local_box(root, Vector3(0.0, 1.24, 0.12), Vector3(1.64, 0.56, 2.05), glass, true)
	_add_local_box(root, Vector3(0.0, 1.54, 0.12), Vector3(1.66, 0.08, 2.06), paint, false)
	# Chrome bumpers
	_add_local_box(root, Vector3(0.0, 0.36, -2.12), Vector3(1.82, 0.14, 0.12), bumper, false)
	_add_local_box(root, Vector3(0.0, 0.36, 2.12), Vector3(1.82, 0.14, 0.12), bumper, false)
	# 4 Wheels
	for wx: float in [-0.88, 0.88]:
		for wz: float in [-1.28, 1.28]:
			_add_local_box(root, Vector3(wx, 0.30, wz), Vector3(0.24, 0.58, 0.58), tire, false)


func add_bench(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)

	var wood := TextureFactory.get_material("metal_green")
	var iron := TextureFactory.get_material("metal_rust")
	_add_local_box(root, Vector3(0.0, 0.48, 0.0), Vector3(2.1, 0.10, 0.52), wood, true)
	_add_local_box(root, Vector3(0.0, 0.84, 0.22), Vector3(2.1, 0.42, 0.08), wood, true)
	_add_local_box(root, Vector3(-0.85, 0.24, 0.0), Vector3(0.12, 0.48, 0.48), iron, false)
	_add_local_box(root, Vector3(0.85, 0.24, 0.0), Vector3(0.12, 0.48, 0.48), iron, false)


func add_omni_lamp(pos: Vector3, color: Color, energy: float, light_range: float, bulb_size: Vector3 = Vector3(0.35, 0.12, 0.35)) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = light_range
	lamp.shadow_enabled = false
	_geo_root.add_child(lamp)

	if bulb_size.length_squared() > 0.001:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = bulb_size
		mi.mesh = box
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color.lightened(0.35)
		mi.material_override = mat
		mi.position = pos + Vector3(0.0, 0.12, 0.0)
		_geo_root.add_child(mi)
	return lamp
