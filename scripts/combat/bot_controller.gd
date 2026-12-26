class_name BotController
extends Combatant
## AI Bot controller for Pristuplenie (populates the 8-player lobby).
## Uses the map's AStar3D waypoint graph to roam, scavenge firearms & consumables,
## fight enemies with weapon-appropriate tactics, and retreat to smoke/drink when injured.

enum AIState {
	PATROL,
	SEEK_PICKUP,
	COMBAT,
	HEAL,
}

var _state: AIState = AIState.PATROL
var _map_ref: Node = null
var _all_combatants_ref: Array[Combatant] = []
var _all_pickups_ref: Array[Node] = []

var _path: PackedVector3Array = PackedVector3Array()
var _path_idx: int = 0
var _target_enemy: Combatant = null
var _target_pickup: Node3D = null

var _think_timer: float = 0.0
var _strafe_dir: float = 1.0
var _strafe_timer: float = 0.0
var _stuck_timer: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO
var _aim_error_rad: float = 0.055


func configure_ai(map_node: Node, combatants: Array[Combatant], pickups: Array[Node]) -> void:
	_map_ref = map_node
	_all_combatants_ref = combatants
	_all_pickups_ref = pickups
	_aim_error_rad = randf_range(0.042, 0.082)


func _on_spawned() -> void:
	_state = AIState.PATROL
	_target_enemy = null
	_target_pickup = null
	_path = PackedVector3Array()
	_path_idx = 0
	_think_timer = randf_range(0.05, 0.25)
	_last_pos = global_position


func _process_combatant(delta: float) -> void:
	_think_timer -= delta
	_strafe_timer -= delta

	if _think_timer <= 0.0:
		_think_timer = randf_range(0.18, 0.30)
		_evaluate_state()

	var move_dir := Vector3.ZERO
	var speed := GameConfig.WALK_SPEED * 0.92 * get_move_speed_multiplier()

	match _state:
		AIState.HEAL:
			move_dir = _follow_path_dir()
			speed *= 0.85
			if not is_consuming:
				if health <= 52.0 and vodka_count > 0:
					start_consumable(GameConfig.ConsumableId.VODKA)
				elif cigarettes_count > 0:
					start_consumable(GameConfig.ConsumableId.CIGARETTE)
				elif vodka_count > 0:
					start_consumable(GameConfig.ConsumableId.VODKA)
				else:
					_state = AIState.PATROL

		AIState.COMBAT:
			if _target_enemy == null or not is_instance_valid(_target_enemy) or not _target_enemy.is_alive:
				_target_enemy = null
				_state = AIState.PATROL
			else:
				var to_enemy := _target_enemy.global_position - global_position
				var flat_to := Vector3(to_enemy.x, 0.0, to_enemy.z)
				var dist := flat_to.length()
				_face_direction(flat_to, delta * 9.5)

				var w_data := get_active_weapon_data()
				var can_see := _has_line_of_sight(_target_enemy)

				if can_see:
					if _strafe_timer <= 0.0:
						_strafe_timer = randf_range(0.55, 1.35)
						_strafe_dir = -1.0 if randf() < 0.5 else 1.0

					var forward := flat_to.normalized() if dist > 0.1 else -global_transform.basis.z
					var right := forward.cross(Vector3.UP).normalized()

					if w_data.is_melee:
						move_dir = (forward + right * _strafe_dir * 0.25).normalized()
						speed = GameConfig.SPRINT_SPEED * 0.90 * get_move_speed_multiplier()
					elif dist > w_data.bot_preferred_range:
						move_dir = (forward * 0.75 + right * _strafe_dir * 0.55).normalized()
					elif dist < w_data.bot_preferred_range * 0.45:
						move_dir = (-forward * 0.45 + right * _strafe_dir * 0.80).normalized()
					else:
						move_dir = right * _strafe_dir

					# Fire when within effective range
					if dist <= w_data.max_range * 0.95:
						var aim_origin := get_eye_position()
						var target_aim := _target_enemy.global_position + Vector3(0.0, 1.18, 0.0)
						var aim_dir := (target_aim - aim_origin).normalized()
						# Human-like PS2 bot inaccuracy
						aim_dir = (aim_dir + Vector3(
							randf_range(-_aim_error_rad, _aim_error_rad),
							randf_range(-_aim_error_rad * 0.7, _aim_error_rad * 0.7),
							randf_range(-_aim_error_rad, _aim_error_rad)
						)).normalized()
						try_fire(aim_origin, aim_dir)
				else:
					# Chase along waypoints toward last known enemy position
					if _path.is_empty() or _path_idx >= _path.size():
						_request_path(_target_enemy.global_position)
					move_dir = _follow_path_dir()

		AIState.SEEK_PICKUP:
			if _target_pickup == null or not is_instance_valid(_target_pickup) or not _target_pickup.visible:
				_target_pickup = null
				_state = AIState.PATROL
			else:
				if _path.is_empty() or _path_idx >= _path.size():
					_request_path(_target_pickup.global_position)
				move_dir = _follow_path_dir()
				speed = GameConfig.WALK_SPEED * 1.02 * get_move_speed_multiplier()

		AIState.PATROL:
			if _path.is_empty() or _path_idx >= _path.size():
				_pick_random_patrol_path()
			move_dir = _follow_path_dir()

	if _state != AIState.COMBAT and move_dir.length_squared() > 0.01:
		_face_direction(move_dir, delta * 7.5)

	# Apply movement & gravity
	velocity.x = lerpf(velocity.x, move_dir.x * speed, minf(1.0, delta * 9.0))
	velocity.z = lerpf(velocity.z, move_dir.z * speed, minf(1.0, delta * 9.0))
	if not is_on_floor():
		velocity.y -= GameConfig.GRAVITY * delta
	move_and_slide()

	# Simple stuck recovery so bots never stall on corners or furniture
	if move_dir.length_squared() > 0.05 and not is_consuming:
		if global_position.distance_to(_last_pos) < 0.08 * delta * 60.0:
			_stuck_timer += delta
			if _stuck_timer > 0.85:
				_stuck_timer = 0.0
				if is_on_floor():
					velocity.y = GameConfig.JUMP_VELOCITY * 0.7
				_pick_random_patrol_path()
		else:
			_stuck_timer = 0.0
	_last_pos = global_position


func _evaluate_state() -> void:
	# If currently drinking/smoking and not immediately flanked at point-blank, finish healing
	if is_consuming:
		var danger := _find_visible_enemy(6.0)
		if danger == null:
			_state = AIState.HEAL
			return
		cancel_consumable()

	# 1. Check for visible enemies
	var seen_enemy := _find_visible_enemy(42.0)

	# 2. Heal if hurt and holding consumables (and no enemy right in our face)
	var has_heal := (cigarettes_count > 0 or vodka_count > 0)
	if has_heal and health < 62.0 and (seen_enemy == null or global_position.distance_to(seen_enemy.global_position) > 12.0):
		_state = AIState.HEAL
		_pick_random_patrol_path()
		return

	# 3. Engage visible enemy (unless unarmed & a gun is super close)
	if seen_enemy != null:
		if not has_primary:
			var close_gun := _find_nearest_pickup(true, 7.5)
			if close_gun != null and global_position.distance_to(seen_enemy.global_position) > 7.0:
				_target_pickup = close_gun
				_request_path(close_gun.global_position)
				_state = AIState.SEEK_PICKUP
				return
		_target_enemy = seen_enemy
		_state = AIState.COMBAT
		return

	# 4. Scavenge a firearm if only holding melee
	if not has_primary:
		var gun := _find_nearest_pickup(true, 45.0)
		if gun != null:
			_target_pickup = gun
			_request_path(gun.global_position)
			_state = AIState.SEEK_PICKUP
			return

	# 5. Scavenge Cigarettes/Vodka if injured
	if health < 72.0 and (cigarettes_count < GameConfig.MAX_CIGARETTES or vodka_count < GameConfig.MAX_VODKA):
		var med := _find_nearest_pickup(false, 38.0)
		if med != null:
			_target_pickup = med
			_request_path(med.global_position)
			_state = AIState.SEEK_PICKUP
			return

	# 6. Patrol & hunt
	_state = AIState.PATROL


func _find_visible_enemy(max_dist: float) -> Combatant:
	var best: Combatant = null
	var best_dist := max_dist
	for other: Combatant in _all_combatants_ref:
		if not is_instance_valid(other) or not other.is_alive or not is_enemy_of(other):
			continue
		var d := global_position.distance_to(other.global_position)
		if d < best_dist and _has_line_of_sight(other):
			best_dist = d
			best = other
	return best


func _has_line_of_sight(other: Combatant) -> bool:
	var space := get_world_3d().direct_space_state
	var from := get_eye_position()
	var to := other.global_position + Vector3(0.0, 1.25, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, to, GameConfig.LAYER_WORLD, [get_rid()])
	var hit := space.intersect_ray(query)
	return hit.is_empty()


func _find_nearest_pickup(want_weapon: bool, max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_dist := max_dist
	for p: Node in _all_pickups_ref:
		if not is_instance_valid(p) or not (p is PickupItem):
			continue
		var pickup := p as PickupItem
		if not pickup.visible or pickup.is_weapon_pickup != want_weapon:
			continue
		var d := global_position.distance_to(pickup.global_position)
		if d < best_dist:
			best_dist = d
			best = pickup
	return best


func _request_path(target_pos: Vector3) -> void:
	if _map_ref != null and _map_ref.has_method("find_nav_path"):
		_path = _map_ref.call("find_nav_path", global_position, target_pos)
		_path_idx = 0
	else:
		_path = PackedVector3Array([target_pos])
		_path_idx = 0


func _pick_random_patrol_path() -> void:
	if _map_ref != null and _map_ref.has_method("get_random_waypoint"):
		var wp: Vector3 = _map_ref.call("get_random_waypoint")
		_request_path(wp)


func _follow_path_dir() -> Vector3:
	if _path.is_empty() or _path_idx >= _path.size():
		return Vector3.ZERO
	var target := _path[_path_idx]
	var to_pt := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if to_pt.length() < 1.1:
		_path_idx += 1
		if _path_idx >= _path.size():
			return Vector3.ZERO
		target = _path[_path_idx]
		to_pt = Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	return to_pt.normalized() if to_pt.length_squared() > 0.001 else Vector3.ZERO


func _face_direction(dir: Vector3, weight: float) -> void:
	if dir.length_squared() < 0.001:
		return
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, weight))
