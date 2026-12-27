class_name MapBase
extends Node3D
## Base class for all Pristuplenie maps.
## Provides modular PS2-styled geometry & prop builders, spawn point registries,
## indexed random pickup spawners (LAN-compatible), and an AStar3D waypoint graph.

signal dropped_weapon_removed(drop_id: int)

var ffa_spawns: Array[Transform3D] = []
var gopnik_spawns: Array[Transform3D] = []
var cop_spawns: Array[Transform3D] = []
var weapon_spawn_points: Array[Vector3] = []
var consumable_spawn_points: Array[Vector3] = []
var active_pickups: Array[PickupItem] = []
var dropped_pickups: Dictionary = {}   # int (drop_id) -> PickupItem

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
# SPAWN & NAVIGATION QUERIES
# ============================================================================

func get_spawn_transform(team: GameConfig.Team, slot_index: int) -> Transform3D:
	var list: Array[Transform3D] = ffa_spawns
	if team == GameConfig.Team.GOPNIKS and not gopnik_spawns.is_empty():
		list = gopnik_spawns
	elif team == GameConfig.Team.COPS and not cop_spawns.is_empty():
		list = cop_spawns
	if list.is_empty():
		return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.2, 0.0))
	var base_sp := list[slot_index % list.size()]
	@warning_ignore("integer_division")
	var wrap_ring := slot_index / list.size()
	if wrap_ring <= 0:
		return base_sp
	# When high bot counts wrap past unique spawn count, spread slightly into clear floor space
	var ang := float(slot_index) * 2.3999632 # golden angle for even spread
	var radius := 1.05 + float(wrap_ring - 1) * 0.65
	var cand_origin := base_sp.origin + Vector3(cos(ang) * radius, 0.0, sin(ang) * radius)
	if _is_walk_segment_clear(base_sp.origin, cand_origin):
		return Transform3D(base_sp.basis, cand_origin)
	return base_sp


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
		min_d += randf_range(0.0, 2.5)
		if min_d > best_min_dist:
			best_min_dist = min_d
			best_spawn = sp
	return best_spawn


func reset_pickups_for_round() -> void:
	clear_dropped_pickups()
	for p: PickupItem in active_pickups:
		if is_instance_valid(p):
			p.reset_for_round()


func spawn_dropped_weapon(drop_id: int, weapon_id: GameConfig.WeaponId, ammo: int, world_pos: Vector3) -> PickupItem:
	remove_dropped_weapon(drop_id)
	var pickup := PickupItem.new()
	pickup.configure_as_drop(drop_id, weapon_id, ammo)
	pickup.position = world_pos
	pickup.dropped_consumed.connect(_on_dropped_weapon_consumed)
	dropped_pickups[drop_id] = pickup
	_pickup_root.add_child(pickup)
	return pickup


func _on_dropped_weapon_consumed(drop_id: int) -> void:
	dropped_pickups.erase(drop_id)
	dropped_weapon_removed.emit(drop_id)


func remove_dropped_weapon(drop_id: int) -> void:
	if not dropped_pickups.has(drop_id):
		return
	var pickup: PickupItem = dropped_pickups[drop_id]
	dropped_pickups.erase(drop_id)
	if is_instance_valid(pickup):
		pickup.queue_free()


func clear_dropped_pickups() -> void:
	for drop_id_v: Variant in dropped_pickups.keys():
		var pickup: PickupItem = dropped_pickups[drop_id_v]
		if is_instance_valid(pickup):
			pickup.queue_free()
	dropped_pickups.clear()


func get_dropped_pickup(drop_id: int) -> PickupItem:
	var p: Variant = dropped_pickups.get(drop_id, null)
	if p != null and is_instance_valid(p):
		return p as PickupItem
	return null


func get_all_pickups() -> Array[PickupItem]:
	var all_list: Array[PickupItem] = []
	for p: PickupItem in active_pickups:
		if is_instance_valid(p):
			all_list.append(p)
	for drop_id_v: Variant in dropped_pickups.keys():
		var dp: PickupItem = dropped_pickups[drop_id_v]
		if is_instance_valid(dp):
			all_list.append(dp)
	return all_list


func _spawn_all_pickups() -> void:
	active_pickups.clear()
	for pos: Vector3 in weapon_spawn_points:
		var pickup := PickupItem.new()
		pickup.is_weapon_pickup = true
		pickup.pickup_index = active_pickups.size()
		pickup.position = pos
		_pickup_root.add_child(pickup)
		active_pickups.append(pickup)

	for pos: Vector3 in consumable_spawn_points:
		var pickup := PickupItem.new()
		pickup.is_weapon_pickup = false
		pickup.pickup_index = active_pickups.size()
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

	# Direct walk when unobstructed on the same elevation
	var flat_dist := Vector2(to_pos.x - from_pos.x, to_pos.z - from_pos.z).length()
	if flat_dist < 16.0 and absf(to_pos.y - from_pos.y) < 0.75 and _is_walk_segment_clear(from_pos, to_pos):
		return PackedVector3Array([to_pos])

	var start_id := _get_best_waypoint_id(from_pos)
	var end_id := _get_best_waypoint_id(to_pos)
	if start_id == -1 or end_id == -1:
		return PackedVector3Array([to_pos])

	var raw_path := astar.get_point_path(start_id, end_id)
	var pts: Array[Vector3] = []
	for p: Vector3 in raw_path:
		pts.append(p)
	if pts.is_empty() or pts[pts.size() - 1].distance_to(to_pos) > 0.65:
		pts.append(to_pos)

	# Avoid backtracking to the first waypoint if the second is already clearly reachable ahead
	while pts.size() >= 2:
		var p0 := pts[0]
		var p1 := pts[1]
		var to_p0 := Vector3(p0.x - from_pos.x, 0.0, p0.z - from_pos.z)
		var seg := Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
		var is_behind := to_p0.length() < 1.35 or to_p0.dot(seg) < 0.0
		if is_behind and absf(p1.y - from_pos.y) < 0.85 and _is_walk_segment_clear(from_pos, p1):
			pts.remove_at(0)
		else:
			break

	# Avoid overshooting past destination to the final waypoint
	while pts.size() >= 3:
		var prev_pt := pts[pts.size() - 3]
		var last_wp := pts[pts.size() - 2]
		var dest := pts[pts.size() - 1]
		var wp_to_dest := Vector3(dest.x - last_wp.x, 0.0, dest.z - last_wp.z)
		var wp_to_prev := Vector3(prev_pt.x - last_wp.x, 0.0, prev_pt.z - last_wp.z)
		if wp_to_dest.dot(wp_to_prev) > 0.0 and absf(dest.y - prev_pt.y) < 0.85 and _is_walk_segment_clear(prev_pt, dest):
			pts.remove_at(pts.size() - 2)
		else:
			break

	var out := PackedVector3Array()
	for p: Vector3 in pts:
		out.append(p)
	return out


func _get_best_waypoint_id(pos: Vector3) -> int:
	## Prefers the closest waypoint on roughly the same elevation with unobstructed walk clearance,
	## preventing bots near walls/corners from targeting a nearby waypoint on the other side of a wall.
	if _waypoint_positions.is_empty():
		return -1
	var candidates: Array[Dictionary] = []
	for i in range(_waypoint_positions.size()):
		var wp := _waypoint_positions[i]
		var dy := absf(wp.y - pos.y)
		var flat_d_sq := Vector2(wp.x - pos.x, wp.z - pos.z).length_squared()
		# Heavily weight vertical elevation differences so multi-floor maps stay on the right floor
		var weighted_d_sq := flat_d_sq + dy * dy * 16.0
		candidates.append({"id": i, "d": weighted_d_sq, "dy": dy})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["d"]) < float(b["d"])
	)
	var check_limit := mini(10, candidates.size())
	for k in range(check_limit):
		var cid: int = int(candidates[k]["id"])
		if float(candidates[k]["dy"]) <= 1.5 and _is_walk_segment_clear(pos, _waypoint_positions[cid]):
			return cid
	return int(candidates[0]["id"])


func get_nearest_clear_waypoint(pos: Vector3, min_dist: float = 1.2) -> Vector3:
	var best_pos := Vector3.ZERO
	var best_d_sq := INF
	var min_d_sq := min_dist * min_dist
	for wp: Vector3 in _waypoint_positions:
		if absf(wp.y - pos.y) > 1.5:
			continue
		var d_sq := Vector2(wp.x - pos.x, wp.z - pos.z).length_squared()
		if d_sq < min_d_sq or d_sq >= best_d_sq:
			continue
		if _is_walk_segment_clear(pos, wp):
			best_d_sq = d_sq
			best_pos = wp
	return best_pos


func _is_walk_segment_clear(a: Vector3, b: Vector3) -> bool:
	var w3d := get_world_3d()
	if w3d == null:
		return false
	var space := w3d.direct_space_state
	var delta_v := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if delta_v.length_squared() < 0.04:
		return true
	var right := delta_v.normalized().cross(Vector3.UP) * 0.36
	for h_y: float in [0.45, 0.95]:
		var h_off := Vector3(0.0, h_y, 0.0)
		for side_mult: float in [0.0, -1.0, 1.0]:
			var off := h_off + right * side_mult
			var q := PhysicsRayQueryParameters3D.create(a + off, b + off, GameConfig.LAYER_WORLD)
			if not space.intersect_ray(q).is_empty():
				return false
	return true


func get_random_waypoint() -> Vector3:
	if _waypoint_positions.is_empty():
		return Vector3.ZERO
	return _waypoint_positions[randi() % _waypoint_positions.size()]


func get_all_waypoints() -> Array[Vector3]:
	return _waypoint_positions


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


func add_cyl(center: Vector3, radius: float, height: float, mat_name: String, with_collision: bool = true, segments: int = 8) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = GameConfig.LAYER_WORLD if with_collision else 0
	body.collision_mask = 0
	body.position = center

	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = segments
	mi.mesh = cyl
	mi.material_override = TextureFactory.get_material(mat_name)
	body.add_child(mi)

	if with_collision:
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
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
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)

	var paint := TextureFactory.get_material(mat_name)
	var glass := TextureFactory.get_material("glass_dark")
	var tire := TextureFactory.make_solid_material(Color(0.08, 0.08, 0.09), 0.9, 0.0)
	var bumper := TextureFactory.make_solid_material(Color(0.55, 0.56, 0.58), 0.4, 0.5)

	_add_local_box(root, Vector3(0.0, 0.62, 0.0), Vector3(1.85, 0.72, 4.15), paint, true)
	_add_local_box(root, Vector3(0.0, 1.24, 0.12), Vector3(1.64, 0.56, 2.05), glass, true)
	_add_local_box(root, Vector3(0.0, 1.54, 0.12), Vector3(1.66, 0.08, 2.06), paint, false)
	_add_local_box(root, Vector3(0.0, 0.36, -2.12), Vector3(1.82, 0.14, 0.12), bumper, false)
	_add_local_box(root, Vector3(0.0, 0.36, 2.12), Vector3(1.82, 0.14, 0.12), bumper, false)
	for wx: float in [-0.88, 0.88]:
		for wz: float in [-1.28, 1.28]:
			_add_local_box(root, Vector3(wx, 0.30, wz), Vector3(0.24, 0.58, 0.58), tire, false)


func add_soviet_van(pos: Vector3, yaw_deg: float, mat_name: String = "van_white") -> void:
	## Boxy Russian UAZ Bukhanka / Gazelle van — tall full-body cover.
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)

	var paint := TextureFactory.get_material(mat_name)
	var glass := TextureFactory.get_material("glass_dark")
	var tire := TextureFactory.make_solid_material(Color(0.08, 0.08, 0.09), 0.9, 0.0)

	_add_local_box(root, Vector3(0.0, 1.28, 0.0), Vector3(2.1, 1.85, 4.7), paint, true)
	_add_local_box(root, Vector3(0.0, 1.65, -2.32), Vector3(1.85, 0.65, 0.08), glass, false)
	_add_local_box(root, Vector3(-1.06, 1.65, -1.2), Vector3(0.06, 0.58, 1.3), glass, false)
	_add_local_box(root, Vector3(1.06, 1.65, -1.2), Vector3(0.06, 0.58, 1.3), glass, false)
	for wx: float in [-0.98, 0.98]:
		for wz: float in [-1.45, 1.45]:
			_add_local_box(root, Vector3(wx, 0.36, wz), Vector3(0.28, 0.72, 0.72), tire, false)


func add_tree_pine(pos: Vector3, scale_factor: float = 1.0) -> void:
	## Low-poly PS2 Russian pine/spruce tree with solid collision trunk & tiered foliage.
	var s := scale_factor
	add_cyl(pos + Vector3(0.0, 2.2 * s, 0.0), 0.32 * s, 4.4 * s, "pine_bark", true, 7)
	var needles := TextureFactory.get_material("pine_needles")
	var tiers: Array[Vector3] = [
		Vector3(2.8 * s, 2.4 * s, 2.8 * s),
		Vector3(2.2 * s, 2.2 * s, 2.2 * s),
		Vector3(1.4 * s, 2.0 * s, 1.4 * s),
	]
	var heights: Array[float] = [3.6 * s, 5.4 * s, 7.0 * s]
	for i in range(tiers.size()):
		var mi := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.08 * s
		cone.bottom_radius = tiers[i].x * 0.65
		cone.height = tiers[i].y
		cone.radial_segments = 7
		mi.mesh = cone
		mi.material_override = needles
		mi.position = pos + Vector3(0.0, heights[i], 0.0)
		_geo_root.add_child(mi)


func add_tree_birch(pos: Vector3, scale_factor: float = 1.0) -> void:
	## Iconic Russian white-bark birch tree with golden-green canopy.
	var s := scale_factor
	add_cyl(pos + Vector3(0.0, 2.5 * s, 0.0), 0.26 * s, 5.0 * s, "birch_bark", true, 7)
	var leaves := TextureFactory.get_material("birch_leaves")
	add_box_mat(pos + Vector3(0.0, 5.4 * s, 0.0), Vector3(2.8 * s, 2.5 * s, 2.8 * s), leaves, false)
	add_box_mat(pos + Vector3(0.6 * s, 6.4 * s, -0.4 * s), Vector3(2.0 * s, 1.8 * s, 2.0 * s), leaves, false)


func add_crate_stack(pos: Vector3, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)
	var wood := TextureFactory.get_material("wood_worn")
	var metal := TextureFactory.get_material("metal_green")
	_add_local_box(root, Vector3(-0.65, 0.55, 0.0), Vector3(1.2, 1.1, 1.2), wood, true)
	_add_local_box(root, Vector3(0.62, 0.55, 0.15), Vector3(1.15, 1.1, 1.15), metal, true)
	_add_local_box(root, Vector3(-0.15, 1.55, 0.05), Vector3(1.05, 0.95, 1.05), wood, true)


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


func add_ramp(
	from_pos: Vector3,
	to_pos: Vector3,
	width: float,
	mat_name: String,
	thickness: float = 0.28,
	uv_scale: Vector3 = Vector3(0.35, 0.35, 0.35),
	visible_mesh: bool = true
) -> StaticBody3D:
	## Creates a seamless walkable sloped ramp whose top surface connects from_pos to to_pos.
	var d := to_pos - from_pos
	var slope_len := d.length()
	if slope_len < 0.2:
		return null

	var z_axis := (-d).normalized()
	var x_axis := Vector3.UP.cross(z_axis)
	if x_axis.length_squared() < 0.0001:
		x_axis = Vector3.RIGHT
	else:
		x_axis = x_axis.normalized()
	var y_axis := z_axis.cross(x_axis).normalized()
	var ramp_basis := Basis(x_axis, y_axis, z_axis)
	var center := (from_pos + to_pos) * 0.5 - y_axis * (thickness * 0.5)
	var box_size := Vector3(width, thickness, slope_len + 0.18)

	var body := StaticBody3D.new()
	body.collision_layer = GameConfig.LAYER_WORLD
	body.collision_mask = 0
	body.transform = Transform3D(ramp_basis, center)

	if visible_mesh:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = box_size
		mi.mesh = box
		mi.material_override = TextureFactory.get_material(mat_name, uv_scale)
		body.add_child(mi)

	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	cs.shape = shape
	body.add_child(cs)

	_geo_root.add_child(body)
	return body


func add_staircase(
	from_pos: Vector3,
	to_pos: Vector3,
	width: float,
	mat_name: String,
	step_count: int = 12,
	with_rails: bool = true,
	rail_mat: String = "metal_rust",
	uv_scale: Vector3 = Vector3(0.4, 0.4, 0.4)
) -> void:
	## Smooth-collision ramp overlaid with crisp PS2 visual steps + optional side balustrades.
	add_ramp(from_pos, to_pos, width, mat_name, 0.30, uv_scale, true)

	var d := to_pos - from_pos
	var horiz := Vector3(d.x, 0.0, d.z)
	var run := horiz.length()
	var rise := d.y
	if run < 0.2 or step_count < 2:
		return

	var fwd_flat := horiz / run
	var yaw := atan2(fwd_flat.x, fwd_flat.z)
	var step_depth := run / float(step_count)
	var step_rise := rise / float(step_count)
	var step_mat := TextureFactory.get_material(mat_name, uv_scale)

	var parent := Node3D.new()
	parent.position = from_pos
	parent.rotation.y = yaw
	_geo_root.add_child(parent)

	for i in range(step_count):
		var h := absf(step_rise)
		var y_top := step_rise * float(i + 1)
		var z_mid := step_depth * (float(i) + 0.5)
		_add_local_box(parent, Vector3(0.0, y_top - h * 0.5, z_mid), Vector3(width - 0.04, h + 0.04, step_depth + 0.04), step_mat, false)

	if with_rails:
		var side_offset := width * 0.5 + 0.08
		for side: float in [-1.0, 1.0]:
			var off := Vector3(fwd_flat.z, 0.0, -fwd_flat.x) * (side * side_offset)
			var rail_from := from_pos + off + Vector3(0.0, 0.92, 0.0)
			var rail_to := to_pos + off + Vector3(0.0, 0.92, 0.0)
			add_ramp(rail_from, rail_to, 0.16, rail_mat, 0.96, Vector3(0.4, 0.4, 0.4), true)


func add_soviet_truck(pos: Vector3, yaw_deg: float, mat_name: String = "military_green") -> void:
	## Heavy Soviet ZIL-131 / Ural military cargo truck — tall full-body cover.
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)

	var body_mat := TextureFactory.get_material(mat_name)
	var tarp := TextureFactory.get_material("tarp_olive", Vector3(0.4, 0.4, 0.4))
	var glass := TextureFactory.get_material("glass_dark")
	var tire := TextureFactory.make_solid_material(Color(0.08, 0.08, 0.09), 0.9, 0.0)
	var bumper := TextureFactory.make_solid_material(Color(0.24, 0.26, 0.22), 0.6, 0.3)

	# Hood, Cab, Windshield & Covered Canvas Cargo Bed
	_add_local_box(root, Vector3(0.0, 1.35, -3.1), Vector3(2.35, 1.25, 1.9), body_mat, true)
	_add_local_box(root, Vector3(0.0, 1.95, -1.65), Vector3(2.30, 1.95, 1.65), body_mat, true)
	_add_local_box(root, Vector3(0.0, 2.25, -2.50), Vector3(1.95, 0.68, 0.08), glass, false)
	_add_local_box(root, Vector3(0.0, 1.35, 1.45), Vector3(2.50, 1.15, 4.45), body_mat, true)
	_add_local_box(root, Vector3(0.0, 2.55, 1.45), Vector3(2.42, 1.40, 4.35), tarp, true)
	_add_local_box(root, Vector3(0.0, 0.65, -4.15), Vector3(2.42, 0.28, 0.24), bumper, false)
	for wx: float in [-1.12, 1.12]:
		for wz: float in [-2.8, 0.6, 2.3]:
			_add_local_box(root, Vector3(wx, 0.54, wz), Vector3(0.40, 1.08, 1.08), tire, false)


func add_sandbag_wall(pos: Vector3, yaw_deg: float, length: float = 3.8, height: float = 1.22) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	_geo_root.add_child(root)
	var bag := TextureFactory.get_material("sandbag", Vector3(0.45, 0.45, 0.45))
	_add_local_box(root, Vector3(0.0, height * 0.5, 0.0), Vector3(length, height, 0.72), bag, true)
	_add_local_box(root, Vector3(0.0, height * 0.28, 0.0), Vector3(length + 0.14, height * 0.55, 0.88), bag, false)
