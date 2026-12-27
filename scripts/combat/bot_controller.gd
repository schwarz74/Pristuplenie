class_name BotController
extends Combatant
## AI Bot controller for Pristuplenie (populates the 8-player lobby).
## Features strict player-model vision (FOV cone + unobstructed line of sight),
## intelligent map roaming, visible weapon & healing pickup pursuit,
## melee pursuit of visible enemies, and dynamic tactical cover combat
## (half-height crouch cover, full-height corner peeking, and incoming fire reaction).

enum AIState {
	PATROL,
	SEEK_PICKUP,
	MELEE_CHASE,
	COMBAT,
	TAKE_COVER,
	HEAL,
}

enum CoverPhase {
	NONE,
	MOVING,
	DUCKING,
	PEEKING,
}

# Vision constants (matched to human 16:9 FPS screen cone: ~116 deg horizontal)
const VISION_FOV_COS: float = 0.50          # cos(60 deg) -> 120 deg horizontal cone
const VISION_MAX_PITCH_UP: float = 0.72
const VISION_MAX_PITCH_DOWN: float = -0.92
const ENEMY_VISION_RANGE: float = 58.0
const PICKUP_VISION_RANGE: float = 42.0

var _state: AIState = AIState.PATROL
var _map_ref: Node = null
var _all_combatants_ref: Array[Combatant] = []
var _all_pickups_ref: Array[PickupItem] = []

# Navigation & roaming
var _path: PackedVector3Array = PackedVector3Array()
var _path_idx: int = 0
var _recent_waypoint_indices: Array[int] = []
var _ignored_pickups: Dictionary = {}       # int (instance_id) -> float (expiry time)
var _elapsed_time: float = 0.0

# Active targets (only acquired/pursued when actually visible to the bot's model)
var _target_enemy: Combatant = null
var _target_aim_point: Vector3 = Vector3.ZERO
var _target_pickup: PickupItem = null

# Head scanning while roaming
var _head_look_yaw: float = 0.0
var _scan_phase: float = 0.0
var _scan_speed: float = 1.65

# Tactical cover state
var _cover_phase: CoverPhase = CoverPhase.NONE
var _cover_pos: Vector3 = Vector3.ZERO
var _cover_peek_pos: Vector3 = Vector3.ZERO
var _cover_is_half: bool = false
var _cover_has_peek: bool = false
var _cover_timer: float = 0.0
var _cover_search_cooldown: float = 0.0
var _cover_move_timer: float = 0.0
var _cover_peek_move_timer: float = 0.0
var _cover_no_sight_timer: float = 0.0
var _cover_enter_time: float = 0.0
var _bad_cover_spots: Array[Dictionary] = [] # {"pos": Vector3, "expiry": float}
var _peek_threat_pos: Vector3 = Vector3.ZERO
var _peek_lost_sight_timer: float = 0.0
var _just_took_hit: bool = false

# Incoming fire awareness (sound/impact direction only — never grants wallhack pursuit)
var _under_fire_timer: float = 0.0
var _last_threat_pos: Vector3 = Vector3.ZERO
var _last_threat_dir: Vector3 = Vector3.FORWARD

# Timers, movement & stuck recovery
var _think_timer: float = 0.0
var _shot_reaction_timer: float = 0.0
var _easy_shot_pace_timer: float = 0.0
var _strafe_dir: float = 1.0
var _strafe_timer: float = 0.0
var _stuck_check_timer: float = 0.0
var _stuck_check_pos: Vector3 = Vector3.ZERO
var _stuck_strikes: int = 0
var _long_stuck_timer: float = 0.0
var _long_stuck_pos: Vector3 = Vector3.ZERO
var _unstuck_timer: float = 0.0
var _unstuck_dir: Vector3 = Vector3.ZERO
var _avoid_turn_sign: float = 1.0
var _avoid_sign_timer: float = 0.0
var _waypoint_stall_timer: float = 0.0
var _last_path_idx: int = -1
var _aim_error_rad: float = 0.052


func _is_easy_ai() -> bool:
	return GameState.bot_difficulty == GameConfig.BotDifficulty.EASY


func _arm_easy_reaction_delay(is_melee: bool = false) -> void:
	if not _is_easy_ai():
		return
	var delay := randf_range(0.24, 0.42) if is_melee else randf_range(0.38, 0.68)
	_shot_reaction_timer = maxf(_shot_reaction_timer, delay)


func configure_ai(map_node: Node, combatants: Array[Combatant], pickups: Array[PickupItem]) -> void:
	_map_ref = map_node
	_all_combatants_ref = combatants
	_all_pickups_ref = pickups
	_aim_error_rad = randf_range(0.088, 0.135) if _is_easy_ai() else randf_range(0.038, 0.072)
	_scan_speed = randf_range(1.15, 1.75) if _is_easy_ai() else randf_range(1.35, 2.05)

	# Listen for enemy gunfire whizzing near this bot so it reacts & takes cover when shot at
	for other: Combatant in _all_combatants_ref:
		if is_instance_valid(other) and other != self:
			if not other.shot_visualized.is_connected(_on_other_shot_visualized):
				other.shot_visualized.connect(_on_other_shot_visualized)


func _on_spawned() -> void:
	_state = AIState.PATROL
	_target_enemy = null
	_target_aim_point = Vector3.ZERO
	_target_pickup = null
	_path = PackedVector3Array()
	_path_idx = 0
	_recent_waypoint_indices.clear()
	_ignored_pickups.clear()
	_cover_phase = CoverPhase.NONE
	_cover_timer = 0.0
	_cover_search_cooldown = 0.0
	_cover_move_timer = 0.0
	_cover_peek_move_timer = 0.0
	_cover_no_sight_timer = 0.0
	_cover_enter_time = 0.0
	_bad_cover_spots.clear()
	_peek_lost_sight_timer = 0.0
	_under_fire_timer = 0.0
	_just_took_hit = false
	_head_look_yaw = 0.0
	_scan_phase = randf_range(0.0, TAU)
	_think_timer = randf_range(0.05, 0.20)
	_shot_reaction_timer = 0.0
	_easy_shot_pace_timer = 0.0
	_strafe_timer = randf_range(0.4, 1.0)
	_stuck_check_timer = 0.0
	_stuck_check_pos = global_position
	_stuck_strikes = 0
	_long_stuck_timer = 0.0
	_long_stuck_pos = global_position
	_unstuck_timer = 0.0
	_unstuck_dir = Vector3.ZERO
	_avoid_turn_sign = 1.0 if randf() < 0.5 else -1.0
	_avoid_sign_timer = 0.0
	_waypoint_stall_timer = 0.0
	_last_path_idx = -1
	is_crouching = false
	if visuals != null:
		visuals.set_head_look_yaw(0.0)


func take_damage(amount: float, attacker: Combatant, weapon_name: String, is_headshot: bool) -> bool:
	var killed := super.take_damage(amount, attacker, weapon_name, is_headshot)
	if not killed and attacker != null and is_instance_valid(attacker) and attacker != self:
		_register_incoming_fire(attacker.global_position, true)
	return killed


func _on_other_shot_visualized(
	shooter: Combatant,
	weapon_id: GameConfig.WeaponId,
	start_pos: Vector3,
	hit_positions: PackedVector3Array,
	_flesh_flags: PackedByteArray
) -> void:
	if not is_alive or shooter == null or not is_instance_valid(shooter) or not is_enemy_of(shooter):
		return
	var w_data := GameState.get_weapon(weapon_id)
	if w_data.is_melee or hit_positions.is_empty():
		return

	# Check if any bullet trajectory passed close to this bot (suppression / near miss)
	var my_center := global_position + Vector3(0.0, 1.1, 0.0)
	for hit_pos: Vector3 in hit_positions:
		var closest := Geometry3D.get_closest_point_to_segment(my_center, start_pos, hit_pos)
		if closest.distance_squared_to(my_center) <= 3.0 * 3.0:
			_register_incoming_fire(start_pos, false)
			return


func _register_incoming_fire(source_pos: Vector3, was_hit: bool) -> void:
	var to_src := Vector3(source_pos.x - global_position.x, 0.0, source_pos.z - global_position.z)
	if to_src.length_squared() > 0.01:
		_last_threat_dir = to_src.normalized()
	_last_threat_pos = source_pos
	_under_fire_timer = maxf(_under_fire_timer, 3.0 if was_hit else 2.2)
	if was_hit:
		_just_took_hit = true
		# Wake up decision loop promptly on damage
		_think_timer = minf(_think_timer, 0.06)


func _process_combatant(delta: float) -> void:
	_elapsed_time += delta
	_think_timer -= delta
	_shot_reaction_timer = maxf(0.0, _shot_reaction_timer - delta)
	_easy_shot_pace_timer = maxf(0.0, _easy_shot_pace_timer - delta)
	_strafe_timer -= delta
	_cover_search_cooldown = maxf(0.0, _cover_search_cooldown - delta)
	_under_fire_timer = maxf(0.0, _under_fire_timer - delta)
	_avoid_sign_timer = maxf(0.0, _avoid_sign_timer - delta)

	if _think_timer <= 0.0:
		_think_timer = randf_range(0.24, 0.38) if _is_easy_ai() else randf_range(0.14, 0.24)
		_evaluate_state()

	var move_dir := Vector3.ZERO
	var speed := GameConfig.WALK_SPEED * 0.96 * get_move_speed_multiplier()
	var want_crouch := false
	var use_whiskers := true
	var desired_head_yaw := 0.0

	if _unstuck_timer > 0.0:
		# Active corner/cover escape maneuver overrides normal steering briefly
		_unstuck_timer = maxf(0.0, _unstuck_timer - delta)
		move_dir = _tick_unstuck_escape()
		speed = GameConfig.SPRINT_SPEED * 0.88 * get_move_speed_multiplier()
		want_crouch = false
		use_whiskers = false
		_face_direction(move_dir, delta * 9.0)
		if _unstuck_timer <= 0.0 and _state == AIState.PATROL:
			_pick_roam_destination()
	else:
		match _state:
			AIState.HEAL:
				var heal_result := _tick_heal_state(delta)
				move_dir = heal_result["move_dir"]
				speed = heal_result["speed"]
				want_crouch = heal_result["crouch"]
				use_whiskers = heal_result["whiskers"]

			AIState.COMBAT:
				var combat_result := _tick_ranged_combat_state(delta)
				move_dir = combat_result["move_dir"]
				speed = combat_result["speed"]
				want_crouch = combat_result["crouch"]
				use_whiskers = combat_result["whiskers"]

			AIState.MELEE_CHASE:
				var melee_result := _tick_melee_chase_state(delta)
				move_dir = melee_result["move_dir"]
				speed = melee_result["speed"]
				want_crouch = false
				desired_head_yaw = melee_result["head_yaw"]
				use_whiskers = melee_result["whiskers"]

			AIState.TAKE_COVER:
				var cover_result := _tick_take_cover_state(delta)
				move_dir = cover_result["move_dir"]
				speed = cover_result["speed"]
				want_crouch = cover_result["crouch"]
				desired_head_yaw = cover_result["head_yaw"]
				use_whiskers = cover_result["whiskers"]

			AIState.SEEK_PICKUP:
				var pickup_result := _tick_seek_pickup_state(delta)
				move_dir = pickup_result["move_dir"]
				speed = pickup_result["speed"]
				desired_head_yaw = pickup_result["head_yaw"]
				use_whiskers = pickup_result["whiskers"]

			AIState.PATROL:
				if _path.is_empty() or _path_idx >= _path.size():
					_pick_roam_destination()
				move_dir = _follow_path_dir(1.15)
				# Brisk roaming when unarmed so bots actively scour the map for firearms
				if not has_primary:
					speed = GameConfig.SPRINT_SPEED * 0.88 * get_move_speed_multiplier()
				else:
					speed = GameConfig.WALK_SPEED * 0.98 * get_move_speed_multiplier()
				# Natural left-right head scanning so the bot's vision cone sweeps rooms & lanes
				_scan_phase += delta * _scan_speed
				desired_head_yaw = sin(_scan_phase) * 0.44

	# Apply crouch and enforce crouch speed limit
	is_crouching = want_crouch
	if is_crouching:
		speed = minf(speed, GameConfig.CROUCH_SPEED * get_move_speed_multiplier())

	# Update head look rotation (matches player model's actual head orientation)
	_head_look_yaw = lerpf(_head_look_yaw, desired_head_yaw, minf(1.0, delta * 9.0))
	if visuals != null:
		visuals.set_head_look_yaw(_head_look_yaw)

	# Local obstacle avoidance whiskers so bots smoothly clear pillars, furniture & corners
	if use_whiskers and move_dir.length_squared() > 0.01:
		move_dir = _apply_obstacle_avoidance(move_dir)

	# Face movement direction in non-facing states
	if _unstuck_timer <= 0.0 and (_state == AIState.PATROL or _state == AIState.HEAL):
		if move_dir.length_squared() > 0.01:
			_face_direction(move_dir, delta * 7.5)

	# Apply horizontal velocity & gravity
	var accel := 11.0 if is_on_floor() else 4.5
	velocity.x = lerpf(velocity.x, move_dir.x * speed, minf(1.0, delta * accel))
	velocity.z = lerpf(velocity.z, move_dir.z * speed, minf(1.0, delta * accel))
	if not is_on_floor():
		velocity.y -= GameConfig.GRAVITY * delta
	move_and_slide_with_step_up(delta)

	# Rolling-window stuck detection (catches stalling, corner jittering, and cover deadlocks)
	_update_stuck_recovery(delta, move_dir)


# ============================================================================
# STATE EVALUATION (STRICT PLAYER-MODEL VISION RULES)
# ============================================================================

func _evaluate_state() -> void:
	# Always equip firearm if we have one with ammo
	if has_primary and get_primary_total_ammo() > 0 and not using_primary:
		select_primary()

	# If currently consuming Cigarettes or Vodka, finish unless an enemy is visible at close range
	if is_consuming:
		var close_threat := _find_visible_enemy(8.0)
		if close_threat["enemy"] == null and not (_just_took_hit and _under_fire_timer > 2.6):
			_state = AIState.HEAL
			return
		cancel_consumable()
		_just_took_hit = false

	# Scan environment using ONLY what the bot's player model can currently see
	var enemy_scan := _find_visible_enemy(ENEMY_VISION_RANGE)
	var seen_enemy: Combatant = enemy_scan["enemy"]
	var seen_enemy_pt: Vector3 = enemy_scan["point"]

	var has_ranged := has_primary and get_primary_total_ammo() > 0
	var low_health := health < max_health * 0.70
	var critical_health := health < max_health * 0.45

	var seen_weapon: PickupItem = null
	if not has_ranged:
		seen_weapon = _find_visible_pickup(true)
	else:
		var cur_w := GameState.get_weapon(primary_weapon_id)
		var max_ammo := GameState.get_scaled_max_ammo(cur_w)
		if get_primary_total_ammo() < max_ammo and get_primary_total_ammo() <= cur_w.mag_size:
			seen_weapon = _find_visible_pickup(true, primary_weapon_id)

	var seen_heal: PickupItem = null
	if low_health and not has_consumable:
		seen_heal = _find_visible_pickup(false)

	# Proactive reload when out of sight of enemies
	if has_ranged and seen_enemy == null and not is_reloading:
		var w_data := get_active_weapon_data()
		if primary_mag_ammo < int(ceilf(float(w_data.mag_size) * 0.5)) and primary_reserve_ammo > 0:
			start_reload()

	# 1. Use held consumable when injured (prefer ducking into cover if threatened)
	if has_consumable and health < max_health * 0.65:
		var enemy_too_close := seen_enemy != null and global_position.distance_to(seen_enemy.global_position) < 9.5
		if not enemy_too_close:
			if seen_enemy != null or _under_fire_timer > 0.0:
				var threat_p := seen_enemy.global_position if seen_enemy != null else _last_threat_pos
				_ensure_cover_spot(threat_p, false, 16.0)
			_state = AIState.HEAL
			return

	# 2. If critically injured and a consumable is visible right now (and no enemy point-blank), grab it
	if critical_health and seen_heal != null:
		var heal_dist := global_position.distance_to(seen_heal.global_position)
		var enemy_dist := global_position.distance_to(seen_enemy.global_position) if seen_enemy != null else 999.0
		if seen_enemy == null or (heal_dist < enemy_dist and enemy_dist > 6.5):
			_begin_seek_pickup(seen_heal)
			return

	# 3. MELEE-ONLY BEHAVIOR (no ranged weapon)
	if not has_ranged:
		# Grab a visible firearm if there's no enemy, or the gun is closer/safer to snatch first
		if seen_weapon != null:
			var gun_dist := global_position.distance_to(seen_weapon.global_position)
			var enemy_dist := global_position.distance_to(seen_enemy.global_position) if seen_enemy != null else 999.0
			if seen_enemy == null or gun_dist < enemy_dist * 0.85 or (gun_dist < 10.0 and enemy_dist > 5.5):
				_begin_seek_pickup(seen_weapon)
				return

		# Actively pursue any visible enemy with melee!
		if seen_enemy != null:
			var melee_new := (_state != AIState.MELEE_CHASE or _target_enemy != seen_enemy)
			_target_enemy = seen_enemy
			_target_aim_point = seen_enemy_pt
			_target_pickup = null
			_cover_phase = CoverPhase.NONE
			_state = AIState.MELEE_CHASE
			if melee_new:
				_arm_easy_reaction_delay(true)
			return

		# Pursue visible Cigarettes or Vodka if health is low
		if seen_heal != null:
			_begin_seek_pickup(seen_heal)
			return

		# Being shot at by an unseen enemy: take cover & turn toward incoming fire to scan
		if _under_fire_timer > 0.0:
			_enter_take_cover(false)
			return

		# Nothing visible -> roam the map to find firearms, meds, or enemies
		_enter_patrol()
		return

	# 4. RANGED WEAPON BEHAVIOR
	# If currently ducking behind cover mid-firefight, allow finishing the short duck-and-peek cycle
	# (never lock in DUCKING indefinitely if the enemy hasn't been seen recently or while escaping)
	if _unstuck_timer <= 0.0 and _state == AIState.COMBAT and _cover_phase == CoverPhase.DUCKING and _cover_no_sight_timer < 2.6 and _target_enemy != null and is_instance_valid(_target_enemy) and _target_enemy.is_alive:
		if seen_enemy != null:
			_target_enemy = seen_enemy
			_target_aim_point = seen_enemy_pt
			_peek_threat_pos = seen_enemy.global_position
			_cover_no_sight_timer = 0.0
		return

	# Engage any visible enemy using active cover tactics
	if seen_enemy != null:
		var enemy_changed := (_target_enemy != seen_enemy)
		_target_enemy = seen_enemy
		_target_aim_point = seen_enemy_pt
		_peek_threat_pos = seen_enemy.global_position
		_target_pickup = null
		_peek_lost_sight_timer = 0.0
		if _state != AIState.COMBAT or enemy_changed:
			_state = AIState.COMBAT
			_arm_easy_reaction_delay(false)
			if _cover_phase == CoverPhase.NONE or enemy_changed:
				var w_data := get_active_weapon_data()
				_ensure_cover_spot(seen_enemy.global_position, true, w_data.bot_preferred_range)
		return

	# If we were peeking from cover and briefly lost sight, let _tick_ranged_combat_state finish its short check
	if _state == AIState.COMBAT and _cover_phase == CoverPhase.PEEKING and _peek_lost_sight_timer < 0.70:
		return

	# Being shot at while no enemy is visible: seek cover and turn toward fire direction
	if _under_fire_timer > 0.0:
		_enter_take_cover(true)
		return

	# Low health & spotted Cigarettes or Vodka -> go pick it up
	if seen_heal != null:
		_begin_seek_pickup(seen_heal)
		return

	# Low ammo & spotted matching weapon drop -> top up ammo
	if seen_weapon != null:
		_begin_seek_pickup(seen_weapon)
		return

	# Otherwise roam the map actively
	_enter_patrol()


func _begin_seek_pickup(pickup: PickupItem) -> void:
	if _state == AIState.SEEK_PICKUP and _target_pickup == pickup:
		return
	_target_pickup = pickup
	_target_enemy = null
	_cover_phase = CoverPhase.NONE
	_state = AIState.SEEK_PICKUP
	# Only compute an A* path if pickup is on another elevation or partially obstructed
	if absf(pickup.global_position.y - global_position.y) >= 0.75 or not _has_walk_clearance(pickup.global_position):
		_request_path(pickup.global_position)
	else:
		_path = PackedVector3Array()
		_path_idx = 0


func _enter_take_cover(want_peek: bool) -> void:
	_target_enemy = null
	_target_pickup = null
	if _state != AIState.TAKE_COVER:
		_state = AIState.TAKE_COVER
		_cover_phase = CoverPhase.NONE
		_cover_search_cooldown = 0.0
	if _cover_phase == CoverPhase.NONE and _cover_search_cooldown <= 0.0:
		_ensure_cover_spot(_last_threat_pos, want_peek, 18.0)


func _enter_patrol() -> void:
	_target_enemy = null
	_target_pickup = null
	_cover_phase = CoverPhase.NONE
	if _state != AIState.PATROL:
		_state = AIState.PATROL
		if _path.is_empty() or _path_idx >= _path.size():
			_pick_roam_destination()


# ============================================================================
# PER-FRAME STATE HANDLERS
# ============================================================================

func _tick_seek_pickup_state(delta: float) -> Dictionary:
	var result := {"move_dir": Vector3.ZERO, "speed": GameConfig.SPRINT_SPEED * 0.94 * get_move_speed_multiplier(), "head_yaw": 0.0, "whiskers": true}

	if _target_pickup == null or not is_instance_valid(_target_pickup) or not _target_pickup.is_available():
		_target_pickup = null
		_enter_patrol()
		return result

	# Enforce strict vision: only keep pursuing the pickup if our player model can actually see it
	if not _can_see_pickup(_target_pickup):
		_target_pickup = null
		_enter_patrol()
		return result

	var to_pickup := _target_pickup.global_position - global_position
	var flat_to := Vector3(to_pickup.x, 0.0, to_pickup.z)
	var flat_dist := flat_to.length()

	# Turn body toward pickup and keep head locked onto it while turning
	_face_direction(flat_to, delta * 9.5)
	if flat_dist > 0.2:
		var target_yaw := atan2(-flat_to.x, -flat_to.z)
		result["head_yaw"] = clampf(angle_difference(rotation.y, target_yaw), -0.65, 0.65)

	if not _path.is_empty() and _path_idx < _path.size() and flat_dist > 2.2:
		result["move_dir"] = _follow_path_dir(0.95)
	elif flat_dist > 0.15:
		result["move_dir"] = flat_to.normalized()

	# Disable whisker pushback when right on top of the pickup so we always touch its Area3D
	if flat_dist < 1.6:
		result["whiskers"] = false

	return result


func _tick_melee_chase_state(delta: float) -> Dictionary:
	var result := {"move_dir": Vector3.ZERO, "speed": GameConfig.SPRINT_SPEED * 0.96 * get_move_speed_multiplier(), "head_yaw": 0.0, "whiskers": true}

	if _target_enemy == null or not is_instance_valid(_target_enemy) or not _target_enemy.is_alive:
		_target_enemy = null
		_enter_patrol()
		return result

	# Strictly verify the bot's player model can still see the enemy before pursuing
	var vis := _get_visible_enemy_aim_point(_target_enemy, true)
	if not vis["visible"]:
		_target_enemy = null
		if _under_fire_timer > 0.0:
			_enter_take_cover(false)
		else:
			_enter_patrol()
		return result

	_target_aim_point = vis["point"]
	var to_enemy := _target_enemy.global_position - global_position
	var flat_to := Vector3(to_enemy.x, 0.0, to_enemy.z)
	var dist := flat_to.length()
	_face_direction(flat_to, delta * 11.5)
	if dist > 0.2:
		var target_yaw := atan2(-flat_to.x, -flat_to.z)
		result["head_yaw"] = clampf(angle_difference(rotation.y, target_yaw), -0.65, 0.65)

	var forward := flat_to.normalized() if dist > 0.1 else -global_transform.basis.z
	var right := forward.cross(Vector3.UP).normalized()

	if _strafe_timer <= 0.0:
		_strafe_timer = randf_range(0.45, 0.95)
		_strafe_dir = -1.0 if randf() < 0.5 else 1.0

	if dist > 4.2:
		# Weave slightly while sprinting in to make enemy shots harder to land
		var weave := 0.42 if (_under_fire_timer > 0.0 or _target_enemy.has_primary) else 0.22
		result["move_dir"] = (forward + right * _strafe_dir * weave).normalized()
	else:
		# Final lunge straight onto target
		result["move_dir"] = forward
		result["whiskers"] = false

	# Swing melee when inside reach
	var w_data := get_active_weapon_data()
	var eye := get_eye_position()
	var aim_vec := _target_aim_point - eye
	if (aim_vec.length() <= w_data.max_range * 0.98 or dist <= w_data.max_range * 0.92) and _shot_reaction_timer <= 0.0 and _easy_shot_pace_timer <= 0.0:
		var aim_dir := aim_vec.normalized()
		if try_fire(eye, aim_dir) and _is_easy_ai():
			_easy_shot_pace_timer = randf_range(0.18, 0.34)

	return result


func _tick_ranged_combat_state(delta: float) -> Dictionary:
	var result := {
		"move_dir": Vector3.ZERO,
		"speed": GameConfig.WALK_SPEED * 0.96 * get_move_speed_multiplier(),
		"crouch": false,
		"whiskers": true,
	}

	if _target_enemy == null or not is_instance_valid(_target_enemy) or not _target_enemy.is_alive:
		_target_enemy = null
		_cover_phase = CoverPhase.NONE
		_enter_patrol()
		return result

	# Reload immediately if magazine is empty
	if has_primary and primary_mag_ammo <= 0 and primary_reserve_ammo > 0 and not is_reloading:
		start_reload()

	var w_data := get_active_weapon_data()
	var vis := _get_visible_enemy_aim_point(_target_enemy, true)
	var can_see: bool = vis["visible"]
	if w_data.is_melee:
		_cover_phase = CoverPhase.NONE
		if can_see:
			_target_aim_point = vis["point"]
			_state = AIState.MELEE_CHASE
		else:
			_target_enemy = null
			_enter_patrol()
		return result
	if can_see:
		_target_aim_point = vis["point"]
		_peek_threat_pos = _target_enemy.global_position
		_peek_lost_sight_timer = 0.0
		_cover_no_sight_timer = 0.0
	else:
		_cover_no_sight_timer += delta

	# Face enemy when visible, or last peek threat position when tucked behind cover
	var face_target := _target_enemy.global_position if can_see else _peek_threat_pos
	var flat_to := Vector3(face_target.x - global_position.x, 0.0, face_target.z - global_position.z)
	var dist := flat_to.length()
	_face_direction(flat_to, delta * 10.5)

	# Periodically look for cover if currently fighting in the open
	if _cover_phase == CoverPhase.NONE and can_see and _cover_search_cooldown <= 0.0:
		_ensure_cover_spot(_target_enemy.global_position, true, w_data.bot_preferred_range)

	# Safety valve: never camp the same cover spot indefinitely without seeing the enemy
	if _cover_phase != CoverPhase.NONE and not can_see and _cover_no_sight_timer >= 3.4:
		_blacklist_cover_spot(_cover_pos, 7.0)
		_cover_phase = CoverPhase.NONE
		_cover_search_cooldown = 2.0
		_target_enemy = null
		_enter_patrol()
		return result

	# Handle Cover Substates
	match _cover_phase:
		CoverPhase.MOVING:
			_cover_move_timer += delta
			if not can_see and _under_fire_timer <= 0.0:
				# Lost sight of enemy before even reaching cover -> don't chase through walls
				_target_enemy = null
				_cover_phase = CoverPhase.NONE
				_enter_patrol()
				return result

			var to_cov := Vector3(_cover_pos.x - global_position.x, 0.0, _cover_pos.z - global_position.z)
			if to_cov.length() <= 0.90:
				# Reached cover! Duck first if reloading/hit/low HP, otherwise peek & shoot
				_cover_move_timer = 0.0
				_cover_peek_move_timer = 0.0
				if is_reloading or _just_took_hit or health < max_health * 0.55:
					_cover_phase = CoverPhase.DUCKING
					_cover_timer = randf_range(0.60, 1.15)
					_just_took_hit = false
				else:
					_cover_phase = CoverPhase.PEEKING
					_cover_timer = _get_burst_duration(w_data)
			elif _cover_move_timer >= 2.8:
				# Could not reach cover cleanly -> abandon & blacklist this spot
				_blacklist_cover_spot(_cover_pos, 8.0)
				_cover_phase = CoverPhase.NONE
				_cover_search_cooldown = 2.2
			else:
				result["move_dir"] = to_cov.normalized()
				result["speed"] = GameConfig.SPRINT_SPEED * 0.90 * get_move_speed_multiplier()
				result["whiskers"] = to_cov.length() > 0.95
				# Suppress/return fire while moving into cover if enemy is visible & in range
				if can_see and dist <= w_data.max_range * 0.94:
					_fire_at_aim_point(_target_aim_point, 1.30)

		CoverPhase.DUCKING:
			_cover_timer -= delta
			var to_cov := Vector3(_cover_pos.x - global_position.x, 0.0, _cover_pos.z - global_position.z)
			if to_cov.length() > 0.48 and to_cov.length() < 2.2 and _cover_move_timer < 1.1 and _has_walk_clearance(_cover_pos):
				_cover_move_timer += delta
				result["move_dir"] = to_cov.normalized()
				result["whiskers"] = true
			result["crouch"] = true

			# If our cover got flanked (hit while ducking or enemy has clear shot at our crouched chest), relocate
			var chest_exposed := can_see and _has_ray_los(global_position + Vector3(0.0, 0.82, 0.0), _target_enemy.global_position + Vector3(0.0, 1.45, 0.0))
			if _just_took_hit or (chest_exposed and _cover_timer < 0.75):
				_just_took_hit = false
				if _cover_search_cooldown <= 0.0:
					var threat_ref := _target_enemy.global_position if can_see else _peek_threat_pos
					_blacklist_cover_spot(_cover_pos, 5.0)
					_cover_phase = CoverPhase.NONE
					_ensure_cover_spot(threat_ref, true, w_data.bot_preferred_range)
				return result

			# Done ducking & done reloading -> pop up / step out to peek!
			if _cover_timer <= 0.0 and not is_reloading:
				if _cover_has_peek:
					_cover_phase = CoverPhase.PEEKING
					_cover_timer = _get_burst_duration(w_data)
					_cover_peek_move_timer = 0.0
					_peek_lost_sight_timer = 0.0
					_arm_easy_reaction_delay(false)
				else:
					# Pure defensive cover with no peek -> re-evaluate
					_cover_phase = CoverPhase.NONE
					if not can_see:
						_target_enemy = null
						_enter_patrol()

		CoverPhase.PEEKING:
			_cover_timer -= delta
			result["crouch"] = false
			var to_peek := Vector3(_cover_peek_pos.x - global_position.x, 0.0, _cover_peek_pos.z - global_position.z)
			var at_peek := to_peek.length() <= 0.78

			if not at_peek:
				_cover_peek_move_timer += delta
				if _cover_peek_move_timer >= 1.25:
					# Snagged on corner trying to step out to peek -> drop this cover spot immediately!
					_blacklist_cover_spot(_cover_pos, 9.0)
					_blacklist_cover_spot(_cover_peek_pos, 9.0)
					_cover_phase = CoverPhase.NONE
					_cover_search_cooldown = 2.4
					if not can_see:
						_target_enemy = null
						_enter_patrol()
						_begin_unstuck_escape(Vector3.ZERO)
					return result
				result["move_dir"] = to_peek.normalized()
				result["speed"] = GameConfig.WALK_SPEED * 0.92 * get_move_speed_multiplier()
				result["whiskers"] = to_peek.length() > 0.85
			else:
				_cover_peek_move_timer = 0.0
				# Small micro-strafe while peeking so bot isn't frozen still
				if _strafe_timer <= 0.0:
					_strafe_timer = randf_range(0.35, 0.75)
					_strafe_dir = -1.0 if randf() < 0.5 else 1.0
				var right := flat_to.normalized().cross(Vector3.UP).normalized() if dist > 0.2 else Vector3.RIGHT
				if _cover_is_half:
					result["move_dir"] = right * _strafe_dir * 0.35
					result["whiskers"] = true

			if can_see:
				if dist <= w_data.max_range * 0.95:
					_fire_at_aim_point(_target_aim_point, 0.85)
				elif dist > w_data.bot_preferred_range * 1.45 and _cover_search_cooldown <= 0.0:
					# Enemy is too far for our weapon (e.g., Sawed-Off) -> bound forward to closer cover
					_cover_phase = CoverPhase.NONE
					_ensure_cover_spot(_target_enemy.global_position, true, w_data.bot_preferred_range)
					return result
			else:
				# Always advance lost-sight timer when enemy is unseen (prevents infinite DUCK<->PEEK loop!)
				if at_peek or _cover_peek_move_timer >= 0.45:
					_peek_lost_sight_timer += delta
				if _peek_lost_sight_timer >= 0.75:
					_target_enemy = null
					_cover_phase = CoverPhase.NONE
					_enter_patrol()
					return result

			# Duck back into cover on reload, taking a hit, or end of firing burst
			if is_reloading or _just_took_hit or _cover_timer <= 0.0:
				_just_took_hit = false
				if not can_see and _peek_lost_sight_timer >= 0.40:
					_target_enemy = null
					_cover_phase = CoverPhase.NONE
					_enter_patrol()
				else:
					_cover_phase = CoverPhase.DUCKING
					_cover_move_timer = 0.0
					_cover_timer = randf_range(0.55, 1.15)

		CoverPhase.NONE:
			# Open skirmish fallback when no cover is nearby
			if not can_see:
				_target_enemy = null
				if _under_fire_timer > 0.0:
					_enter_take_cover(true)
				else:
					_enter_patrol()
				return result

			if _strafe_timer <= 0.0:
				_strafe_timer = randf_range(0.50, 1.15)
				_strafe_dir = -1.0 if randf() < 0.5 else 1.0

			var forward := flat_to.normalized() if dist > 0.1 else -global_transform.basis.z
			var right := forward.cross(Vector3.UP).normalized()

			if dist > w_data.bot_preferred_range * 1.15:
				result["move_dir"] = (forward * 0.78 + right * _strafe_dir * 0.55).normalized()
			elif dist < w_data.bot_preferred_range * 0.45:
				result["move_dir"] = (-forward * 0.48 + right * _strafe_dir * 0.82).normalized()
			else:
				result["move_dir"] = right * _strafe_dir

			# Long-range weapons occasionally crouch briefly for stability
			if dist > 20.0 and w_data.id == GameConfig.WeaponId.MOSIN and _strafe_timer < 0.35:
				result["crouch"] = true

			if dist <= w_data.max_range * 0.95:
				var acc_mult := 0.78 if result["crouch"] else 1.05
				_fire_at_aim_point(_target_aim_point, acc_mult)

	return result


func _tick_take_cover_state(delta: float) -> Dictionary:
	var result := {
		"move_dir": Vector3.ZERO,
		"speed": GameConfig.SPRINT_SPEED * 0.94 * get_move_speed_multiplier(),
		"crouch": false,
		"head_yaw": 0.0,
		"whiskers": true,
	}

	if _under_fire_timer <= 0.0:
		_cover_phase = CoverPhase.NONE
		_enter_patrol()
		return result

	# Always turn toward the incoming fire direction so the bot's eyes can spot the shooter if exposed
	_face_direction(_last_threat_dir, delta * 9.0)
	_scan_phase += delta * 2.6
	result["head_yaw"] = sin(_scan_phase) * 0.38

	if _cover_phase != CoverPhase.NONE:
		var to_cov := Vector3(_cover_pos.x - global_position.x, 0.0, _cover_pos.z - global_position.z)
		if to_cov.length() > 0.90:
			_cover_phase = CoverPhase.MOVING
			_cover_move_timer += delta
			if _cover_move_timer >= 2.6:
				_blacklist_cover_spot(_cover_pos, 8.0)
				_cover_phase = CoverPhase.NONE
				_cover_search_cooldown = 2.0
			else:
				result["move_dir"] = to_cov.normalized()
				result["whiskers"] = to_cov.length() > 0.95
		else:
			_cover_phase = CoverPhase.DUCKING
			_cover_move_timer = 0.0
			result["crouch"] = true
			result["whiskers"] = false
	else:
		# No cover found yet: evade laterally perpendicular to incoming fire while scanning
		if _strafe_timer <= 0.0:
			_strafe_timer = randf_range(0.45, 0.90)
			_strafe_dir = -1.0 if randf() < 0.5 else 1.0
		var perp := _last_threat_dir.cross(Vector3.UP).normalized()
		result["move_dir"] = (perp * _strafe_dir - _last_threat_dir * 0.35).normalized()
		if _cover_search_cooldown <= 0.0:
			_ensure_cover_spot(_last_threat_pos, has_primary, 18.0)

	return result


func _tick_heal_state(delta: float) -> Dictionary:
	var result := {
		"move_dir": Vector3.ZERO,
		"speed": GameConfig.WALK_SPEED * 0.88 * get_move_speed_multiplier(),
		"crouch": false,
		"whiskers": true,
	}

	if not is_consuming and not has_consumable:
		_cover_phase = CoverPhase.NONE
		_enter_patrol()
		return result

	# If we have a cover spot, retreat into it and crouch while healing
	if _cover_phase != CoverPhase.NONE:
		var to_cov := Vector3(_cover_pos.x - global_position.x, 0.0, _cover_pos.z - global_position.z)
		if to_cov.length() > 0.85:
			_cover_move_timer += delta
			if _cover_move_timer >= 2.4:
				_blacklist_cover_spot(_cover_pos, 8.0)
				_cover_phase = CoverPhase.NONE
				_cover_search_cooldown = 2.0
			else:
				result["move_dir"] = to_cov.normalized()
				result["speed"] = GameConfig.SPRINT_SPEED * 0.90 * get_move_speed_multiplier()
				result["whiskers"] = to_cov.length() > 0.95
				# Start smoking Cigarettes on the run; wait to reach cover for slow Vodka
				if not is_consuming and has_consumable and held_consumable_id == GameConfig.ConsumableId.CIGARETTE:
					start_held_consumable()
				return result
		else:
			_cover_move_timer = 0.0
			result["crouch"] = true
			result["whiskers"] = false
			if not is_consuming and has_consumable:
				start_held_consumable()
			return result

	# Safe healing without active cover
	if not is_consuming and has_consumable:
		start_held_consumable()
	if _path.is_empty() or _path_idx >= _path.size():
		_pick_roam_destination()
	result["move_dir"] = _follow_path_dir(1.05)
	return result


func _get_burst_duration(w_data: WeaponData) -> float:
	match w_data.id:
		GameConfig.WeaponId.MOSIN:
			return randf_range(0.55, 1.15)
		GameConfig.WeaponId.SAWED_OFF:
			return randf_range(0.65, 1.10)
		GameConfig.WeaponId.MP38:
			return randf_range(1.10, 1.85)
		GameConfig.WeaponId.AK47:
			return randf_range(0.85, 1.55)
		_:
			return randf_range(0.80, 1.45)


func _fire_at_aim_point(target_pt: Vector3, error_mult: float) -> void:
	if _shot_reaction_timer > 0.0 or _easy_shot_pace_timer > 0.0:
		return
	var aim_origin := get_eye_position()
	var aim_dir := (target_pt - aim_origin).normalized()
	var err := _aim_error_rad * error_mult
	aim_dir = (aim_dir + Vector3(
		randf_range(-err, err),
		randf_range(-err * 0.65, err * 0.65),
		randf_range(-err, err)
	)).normalized()
	if try_fire(aim_origin, aim_dir) and _is_easy_ai():
		var w_data := get_active_weapon_data()
		_easy_shot_pace_timer = randf_range(0.08, 0.16) if w_data.is_automatic else randf_range(0.20, 0.38)


# ============================================================================
# DYNAMIC GEOMETRY-AWARE COVER FINDER
# ============================================================================

func _ensure_cover_spot(threat_pos: Vector3, want_peek: bool, preferred_range: float) -> void:
	_cover_search_cooldown = randf_range(1.1, 1.8)
	var found := _find_cover_spot(threat_pos, want_peek, preferred_range)
	if found["found"]:
		_cover_pos = found["cover_pos"]
		_cover_peek_pos = found["peek_pos"]
		_cover_is_half = found["is_half_cover"]
		_cover_has_peek = found["has_peek"]
		_cover_phase = CoverPhase.MOVING
		_cover_move_timer = 0.0
		_cover_peek_move_timer = 0.0
		_cover_no_sight_timer = 0.0
		_cover_enter_time = _elapsed_time
	else:
		_cover_phase = CoverPhase.NONE


func _blacklist_cover_spot(pos: Vector3, duration: float = 8.0) -> void:
	_bad_cover_spots.append({"pos": pos, "expiry": _elapsed_time + duration})
	if _bad_cover_spots.size() > 12:
		_bad_cover_spots.pop_front()


func _is_cover_spot_blacklisted(pos: Vector3) -> bool:
	for i in range(_bad_cover_spots.size() - 1, -1, -1):
		if _elapsed_time >= float(_bad_cover_spots[i]["expiry"]):
			_bad_cover_spots.remove_at(i)
			continue
		if ( _bad_cover_spots[i]["pos"] as Vector3 ).distance_squared_to(pos) < 2.6 * 2.6:
			return true
	return false


func _has_capsule_clearance(space: PhysicsDirectSpaceState3D, pos: Vector3, radius: float = 0.48) -> bool:
	## Verifies a candidate stand/cover/peek position has enough horizontal clearance
	## for the bot's 0.38m capsule so it never wedges into a wall or tight corner.
	for h_y: float in [0.45, 1.25]:
		var center := pos + Vector3(0.0, h_y, 0.0)
		for k in range(6):
			var ang := TAU * float(k) / 6.0
			var edge := center + Vector3(cos(ang) * radius, 0.0, sin(ang) * radius)
			var q := PhysicsRayQueryParameters3D.create(center, edge, GameConfig.LAYER_WORLD, [get_rid()])
			if not space.intersect_ray(q).is_empty():
				return false
	return true


func _has_walk_clearance_between(a: Vector3, b: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var delta_v := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if delta_v.length_squared() < 0.04:
		return true
	var right := delta_v.normalized().cross(Vector3.UP) * 0.38
	for h_y: float in [0.45, 1.05]:
		var h := Vector3(0.0, h_y, 0.0)
		for mult: float in [0.0, -1.0, 1.0]:
			var off := h + right * mult
			var q := PhysicsRayQueryParameters3D.create(a + off, b + off, GameConfig.LAYER_WORLD, [get_rid()])
			if not space.intersect_ray(q).is_empty():
				return false
	return true


func _find_cover_spot(threat_pos: Vector3, want_peek: bool, preferred_range: float) -> Dictionary:
	var best := {
		"found": false,
		"cover_pos": Vector3.ZERO,
		"peek_pos": Vector3.ZERO,
		"is_half_cover": false,
		"has_peek": false,
	}
	var best_score := -9999.0

	var space := get_world_3d().direct_space_state
	var threat_eye := threat_pos + Vector3(0.0, 1.50, 0.0)
	var threat_flat := Vector3(threat_pos.x - global_position.x, 0.0, threat_pos.z - global_position.z)
	if threat_flat.length_squared() < 0.04:
		return best
	var base_angle := atan2(threat_flat.z, threat_flat.x)

	# Build candidate positions: two rings around the bot + nearby map waypoints
	var candidates: Array[Vector3] = []
	for ring_idx in range(2):
		var radius := 3.2 if ring_idx == 0 else 6.8
		var count := 8 if ring_idx == 0 else 10
		for i in range(count):
			var ang := base_angle + (TAU * float(i) / float(count)) + (0.22 if ring_idx == 1 else 0.0)
			candidates.append(global_position + Vector3(cos(ang) * radius, 0.0, sin(ang) * radius))

	if _map_ref != null and _map_ref.has_method("get_all_waypoints"):
		var wps: Array[Vector3] = _map_ref.call("get_all_waypoints")
		var added_wp := 0
		for wp: Vector3 in wps:
			var d_sq := global_position.distance_squared_to(wp)
			if d_sq > 2.25 and d_sq < 121.0:
				candidates.append(wp)
				added_wp += 1
				if added_wp >= 4:
					break

	for raw_cand: Vector3 in candidates:
		# 1. Verify walkable floor at candidate
		var floor_q := PhysicsRayQueryParameters3D.create(
			raw_cand + Vector3(0.0, 1.4, 0.0),
			raw_cand + Vector3(0.0, -2.0, 0.0),
			GameConfig.LAYER_WORLD,
			[get_rid()]
		)
		var floor_hit := space.intersect_ray(floor_q)
		if floor_hit.is_empty():
			continue
		var p: Vector3 = floor_hit["position"]
		if absf(p.y - global_position.y) > 1.15:
			continue

		# 2. Skip recently failed/stuck cover spots and verify direct unobstructed path
		if _is_cover_spot_blacklisted(p):
			continue
		if not _has_walk_clearance(p):
			continue

		# 3. Verify candidate is NOT inside/wedged into geometry (head & capsule clearance)
		var head_q := PhysicsRayQueryParameters3D.create(
			p + Vector3(0.0, 0.35, 0.0),
			p + Vector3(0.0, 1.65, 0.0),
			GameConfig.LAYER_WORLD,
			[get_rid()]
		)
		if not space.intersect_ray(head_q).is_empty():
			continue
		if not _has_capsule_clearance(space, p, 0.48):
			continue

		# 4. Check cover protection against threat at crouched eye height (1.06m)
		var crouch_pt := p + Vector3(0.0, GameConfig.CROUCH_EYE_HEIGHT + 0.04, 0.0)
		var low_q := PhysicsRayQueryParameters3D.create(crouch_pt, threat_eye, GameConfig.LAYER_WORLD, [get_rid()])
		var low_hit := space.intersect_ray(low_q)
		if low_hit.is_empty():
			continue  # Exposed even while crouched -> not cover

		var blocker_dist := crouch_pt.distance_to(low_hit["position"])
		if blocker_dist > 8.5:
			continue  # Obstacle too far away to act as meaningful cover

		# 5. Distinguish half-height (crouch) cover vs full-height (corner/wall) cover
		var stand_pt := p + Vector3(0.0, 1.56, 0.0)
		var high_q := PhysicsRayQueryParameters3D.create(stand_pt, threat_eye, GameConfig.LAYER_WORLD, [get_rid()])
		var high_hit := space.intersect_ray(high_q)

		var is_half := high_hit.is_empty()
		var has_peek := is_half
		var peek_pos := p

		if not is_half and want_peek:
			# Test left & right lateral corner peek steps
			var to_th := Vector3(threat_pos.x - p.x, 0.0, threat_pos.z - p.z)
			if to_th.length_squared() > 0.04:
				var perp := to_th.normalized().cross(Vector3.UP).normalized()
				for step_dist: float in [1.35, 2.05]:
					for side: float in [-1.0, 1.0]:
						var test_peek := p + perp * (side * step_dist)
						if _is_valid_peek_point(space, p, test_peek, threat_eye):
							peek_pos = test_peek
							has_peek = true
							break
					if has_peek:
						break

		# 6. Score candidate
		var move_dist := global_position.distance_to(p)
		var threat_dist := p.distance_to(threat_pos)
		var score := 10.0 - move_dist * 0.85

		# Prefer hugging cover tightly
		if blocker_dist < 2.6:
			score += 3.8
		elif blocker_dist < 4.8:
			score += 1.6

		if want_peek:
			if is_half:
				score += 5.5
			elif has_peek:
				score += 6.5
			else:
				score -= 2.5
			score -= absf(threat_dist - preferred_range) * 0.22
		else:
			# Defensive cover (healing / under ambush fire): prefer full-body cover & distance
			score += 2.5 if is_half else 5.5
			score += minf(threat_dist, 22.0) * 0.22

		# Penalize spots already occupied by another living bot
		for other: Combatant in _all_combatants_ref:
			if other != self and is_instance_valid(other) and other.is_alive:
				if other.global_position.distance_squared_to(p) < 4.0:
					score -= 5.0
					break

		if score > best_score:
			best_score = score
			best["found"] = true
			best["cover_pos"] = p
			best["peek_pos"] = peek_pos
			best["is_half_cover"] = is_half
			best["has_peek"] = has_peek

	return best


func _is_valid_peek_point(space: PhysicsDirectSpaceState3D, from_cover: Vector3, test_pt: Vector3, threat_eye: Vector3) -> bool:
	# Must have clear floor
	var fl_q := PhysicsRayQueryParameters3D.create(
		test_pt + Vector3(0.0, 1.2, 0.0),
		test_pt + Vector3(0.0, -1.6, 0.0),
		GameConfig.LAYER_WORLD,
		[get_rid()]
	)
	var fl_hit := space.intersect_ray(fl_q)
	if fl_hit.is_empty():
		return false
	var grounded: Vector3 = fl_hit["position"]
	if absf(grounded.y - from_cover.y) > 0.75:
		return false

	# Clear capsule-width step from cover to peek spot & enough room to stand cleanly
	if _is_cover_spot_blacklisted(grounded):
		return false
	if not _has_capsule_clearance(space, grounded, 0.45):
		return false
	if not _has_walk_clearance_between(from_cover, grounded):
		return false

	# Clear line of sight from peek eye position to threat
	var los_q := PhysicsRayQueryParameters3D.create(
		grounded + Vector3(0.0, 1.56, 0.0),
		threat_eye,
		GameConfig.LAYER_WORLD,
		[get_rid()]
	)
	return space.intersect_ray(los_q).is_empty()


# ============================================================================
# STRICT PLAYER-MODEL VISION QUERIES (FOV CONE + LINE OF SIGHT)
# ============================================================================

func _get_look_forward() -> Vector3:
	var total_yaw := rotation.y + _head_look_yaw
	return Vector3(-sin(total_yaw), 0.0, -cos(total_yaw)).normalized()


func _is_point_in_fov(world_point: Vector3, max_dist: float) -> bool:
	var eye := get_eye_position()
	var delta_v := world_point - eye
	var dist_sq := delta_v.length_squared()
	if dist_sq > max_dist * max_dist:
		return false
	if dist_sq < 0.09:
		return true

	var dist := sqrt(dist_sq)
	var dir := delta_v / dist
	if dir.y > VISION_MAX_PITCH_UP or dir.y < VISION_MAX_PITCH_DOWN:
		return false

	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	if flat_dir.length_squared() < 0.001:
		return false

	return _get_look_forward().dot(flat_dir.normalized()) >= VISION_FOV_COS


func _has_ray_los(from: Vector3, to: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to, GameConfig.LAYER_WORLD, [get_rid()])
	return space.intersect_ray(query).is_empty()


func _get_visible_enemy_aim_point(other: Combatant, enforce_fov: bool) -> Dictionary:
	var eye := get_eye_position()
	var sample_heights: Array[float]
	if other.is_crouching:
		sample_heights = [0.82, 1.12]
	else:
		sample_heights = [1.18, 1.56, 0.68]

	for h: float in sample_heights:
		var pt := other.global_position + Vector3(0.0, h, 0.0)
		if enforce_fov:
			if not _is_point_in_fov(pt, ENEMY_VISION_RANGE):
				continue
		else:
			if eye.distance_squared_to(pt) > ENEMY_VISION_RANGE * ENEMY_VISION_RANGE:
				continue
		if _has_ray_los(eye, pt):
			return {"visible": true, "point": pt}

	return {"visible": false, "point": Vector3.ZERO}


func _find_visible_enemy(max_dist: float) -> Dictionary:
	var best_enemy: Combatant = null
	var best_point := Vector3.ZERO
	var best_dist := max_dist

	for other: Combatant in _all_combatants_ref:
		if not is_instance_valid(other) or not other.is_alive or not is_enemy_of(other):
			continue
		var d := global_position.distance_to(other.global_position)
		if d >= best_dist:
			continue
		var vis := _get_visible_enemy_aim_point(other, true)
		if vis["visible"]:
			best_dist = d
			best_enemy = other
			best_point = vis["point"]

	return {"enemy": best_enemy, "point": best_point}


func _can_see_pickup(pickup: PickupItem) -> bool:
	if pickup == null or not is_instance_valid(pickup) or not pickup.is_available():
		return false
	var pt := pickup.global_position + Vector3(0.0, 0.68, 0.0)
	if not _is_point_in_fov(pt, PICKUP_VISION_RANGE):
		return false
	return _has_ray_los(get_eye_position(), pt)


func _find_visible_pickup(want_weapon: bool, match_weapon_id: int = -1) -> PickupItem:
	var best: PickupItem = null
	var best_score := 99999.0

	var pickup_list: Array[PickupItem] = _all_pickups_ref
	if _map_ref != null and _map_ref.has_method("get_all_pickups"):
		pickup_list = _map_ref.call("get_all_pickups")

	for p: PickupItem in pickup_list:
		if not is_instance_valid(p) or not p.is_available() or p.is_weapon_pickup != want_weapon:
			continue
		if want_weapon and match_weapon_id >= 0 and int(p.weapon_id) != match_weapon_id:
			continue
		var pid := p.get_instance_id()
		if _ignored_pickups.has(pid) and _elapsed_time < float(_ignored_pickups[pid]):
			continue
		if not _can_see_pickup(p):
			continue
		var score := global_position.distance_to(p.global_position)
		# When very hurt, slightly favor Vodka over Cigarettes if both are visible nearby
		if not want_weapon and health < max_health * 0.45 and p.consumable_id == GameConfig.ConsumableId.VODKA:
			score -= 3.5
		if score < best_score:
			best_score = score
			best = p

	return best


# ============================================================================
# NAVIGATION, ROAMING, OBSTACLE AVOIDANCE & STUCK RECOVERY
# ============================================================================

func _has_walk_clearance(target_pos: Vector3) -> bool:
	return _has_walk_clearance_between(global_position, target_pos)


func _request_path(target_pos: Vector3) -> void:
	if _map_ref != null and _map_ref.has_method("find_nav_path"):
		_path = _map_ref.call("find_nav_path", global_position, target_pos)
		_path_idx = 0
	else:
		_path = PackedVector3Array([target_pos])
		_path_idx = 0
	_waypoint_stall_timer = 0.0
	_last_path_idx = -1


func _pick_roam_destination() -> void:
	if _map_ref == null:
		return

	if _map_ref.has_method("get_all_waypoints"):
		var wps: Array[Vector3] = _map_ref.call("get_all_waypoints")
		if not wps.is_empty():
			var best_idx := -1
			var best_score := -9999.0
			for i in range(wps.size()):
				var d := global_position.distance_to(wps[i])
				if d < 5.5:
					continue
				var score := minf(d, 34.0) * 0.35 + randf_range(0.0, 14.0)
				if _recent_waypoint_indices.has(i):
					score -= 18.0
				if score > best_score:
					best_score = score
					best_idx = i

			if best_idx == -1:
				best_idx = randi() % wps.size()

			_recent_waypoint_indices.append(best_idx)
			if _recent_waypoint_indices.size() > 5:
				_recent_waypoint_indices.pop_front()

			_request_path(wps[best_idx])
			return

	if _map_ref.has_method("get_random_waypoint"):
		var wp: Vector3 = _map_ref.call("get_random_waypoint")
		_request_path(wp)


func _follow_path_dir(reach_dist: float) -> Vector3:
	while not _path.is_empty() and _path_idx < _path.size():
		var target := _path[_path_idx]
		var to_pt := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
		if to_pt.length() < reach_dist and absf(target.y - global_position.y) < 1.45:
			_path_idx += 1
			_waypoint_stall_timer = 0.0
			continue
		return to_pt.normalized() if to_pt.length_squared() > 0.001 else Vector3.ZERO
	return Vector3.ZERO


func _cast_feeler_dist(space: PhysicsDirectSpaceState3D, dir: Vector3, max_len: float, mask: int) -> float:
	var min_d := max_len
	for h_y: float in [0.45, 1.08]:
		var orig := global_position + Vector3(0.0, h_y, 0.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(orig, orig + dir * max_len, mask, [get_rid()]))
		if not hit.is_empty():
			min_d = minf(min_d, orig.distance_to(hit["position"]))
	return min_d


func _apply_obstacle_avoidance(move_dir: Vector3) -> Vector3:
	var flat_dir := Vector3(move_dir.x, 0.0, move_dir.z)
	if flat_dir.length_squared() < 0.001:
		return move_dir
	flat_dir = flat_dir.normalized()

	var space := get_world_3d().direct_space_state
	var feeler_len := 1.40
	var wide_len := 1.55

	var dir_l := flat_dir.rotated(Vector3.UP, 0.58)
	var dir_r := flat_dir.rotated(Vector3.UP, -0.58)
	var dir_wl := flat_dir.rotated(Vector3.UP, 1.26)
	var dir_wr := flat_dir.rotated(Vector3.UP, -1.26)

	var d_c := _cast_feeler_dist(space, flat_dir, feeler_len, GameConfig.LAYER_WORLD | GameConfig.LAYER_COMBATANT)
	var d_l := _cast_feeler_dist(space, dir_l, feeler_len, GameConfig.LAYER_WORLD)
	var d_r := _cast_feeler_dist(space, dir_r, feeler_len, GameConfig.LAYER_WORLD)

	var right_vec := flat_dir.cross(Vector3.UP).normalized()
	var blocked_c := d_c < feeler_len - 0.02
	var blocked_l := d_l < feeler_len - 0.02
	var blocked_r := d_r < feeler_len - 0.02

	if blocked_c:
		var d_wl := _cast_feeler_dist(space, dir_wl, wide_len, GameConfig.LAYER_WORLD)
		var d_wr := _cast_feeler_dist(space, dir_wr, wide_len, GameConfig.LAYER_WORLD)
		var left_score := d_l + d_wl * 1.15
		var right_score := d_r + d_wr * 1.15

		# Commit consistently to one side for a brief window to prevent corner ping-pong jitter
		if _avoid_sign_timer <= 0.0:
			if left_score > right_score + 0.12:
				_avoid_turn_sign = -1.0
			elif right_score > left_score + 0.12:
				_avoid_turn_sign = 1.0
			else:
				_avoid_turn_sign = _strafe_dir
			_avoid_sign_timer = 0.55

		if blocked_l and blocked_r:
			# Concave corner pocket! Steer sharply out along the more open wide/rear side
			var back_diag := (-flat_dir * 0.45 + right_vec * _avoid_turn_sign * 0.90).normalized()
			var open_wide := dir_wr if _avoid_turn_sign > 0.0 else dir_wl
			if (d_wr if _avoid_turn_sign > 0.0 else d_wl) > 0.95:
				return open_wide
			return back_diag

		# Single wall / pillar ahead: slide cleanly tangent to it without pushing deep into the corner
		return (flat_dir * 0.12 + right_vec * _avoid_turn_sign * 0.98).normalized()

	if blocked_l and not blocked_r:
		return (flat_dir * 0.78 + right_vec * 0.62).normalized()
	if blocked_r and not blocked_l:
		return (flat_dir * 0.78 - right_vec * 0.62).normalized()
	if blocked_l and blocked_r and (d_l < 0.75 or d_r < 0.75):
		# Pinching through a tight gap or furniture snag: bias toward wider side
		var bias := -0.45 if d_l > d_r else 0.45
		return (flat_dir * 0.88 + right_vec * bias).normalized()

	return flat_dir


func _tick_unstuck_escape() -> Vector3:
	if _unstuck_dir.length_squared() < 0.01:
		_unstuck_dir = _find_best_escape_direction(Vector3.ZERO)
	# If current escape vector becomes blocked ahead, immediately rotate to an open direction
	var space := get_world_3d().direct_space_state
	if _cast_feeler_dist(space, _unstuck_dir, 0.95, GameConfig.LAYER_WORLD) < 0.68:
		_unstuck_dir = _find_best_escape_direction(-_unstuck_dir)
	return _unstuck_dir


func _find_best_escape_direction(wall_away_normal: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var clear_wp := Vector3.ZERO
	if _map_ref != null and _map_ref.has_method("get_nearest_clear_waypoint"):
		clear_wp = _map_ref.call("get_nearest_clear_waypoint", global_position, 1.6)
	var to_wp := Vector3(clear_wp.x - global_position.x, 0.0, clear_wp.z - global_position.z)
	var has_wp_hint := clear_wp != Vector3.ZERO and to_wp.length_squared() > 0.25
	var wp_dir := to_wp.normalized() if has_wp_hint else Vector3.ZERO

	var best_dir := -global_transform.basis.z
	best_dir.y = 0.0
	if best_dir.length_squared() < 0.01:
		best_dir = Vector3.FORWARD
	else:
		best_dir = (-best_dir).normalized()
	var best_score := -9999.0

	for i in range(12):
		var ang := TAU * float(i) / 12.0
		var cand := Vector3(cos(ang), 0.0, sin(ang))
		var clear_d := _cast_feeler_dist(space, cand, 4.5, GameConfig.LAYER_WORLD)
		if clear_d < 0.75:
			continue
		var score := clear_d * 2.0 + randf_range(0.0, 0.6)
		if wall_away_normal.length_squared() > 0.01:
			score += cand.dot(wall_away_normal.normalized()) * 2.2
		if has_wp_hint:
			score += cand.dot(wp_dir) * 2.6
		if score > best_score:
			best_score = score
			best_dir = cand

	return best_dir


func _begin_unstuck_escape(wall_away_normal: Vector3) -> void:
	_unstuck_dir = _find_best_escape_direction(wall_away_normal)
	_unstuck_timer = randf_range(0.55, 0.85)
	_avoid_turn_sign = -_avoid_turn_sign
	_avoid_sign_timer = 0.75
	_strafe_dir = -_strafe_dir


func _has_low_step_obstacle_ahead(move_dir: Vector3) -> bool:
	var flat_dir := Vector3(move_dir.x, 0.0, move_dir.z)
	if flat_dir.length_squared() < 0.01:
		return false
	flat_dir = flat_dir.normalized()
	var space := get_world_3d().direct_space_state
	var low_orig := global_position + Vector3(0.0, 0.42, 0.0)
	var high_orig := global_position + Vector3(0.0, 1.25, 0.0)
	var low_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(low_orig, low_orig + flat_dir * 1.15, GameConfig.LAYER_WORLD, [get_rid()]))
	var high_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(high_orig, high_orig + flat_dir * 1.25, GameConfig.LAYER_WORLD, [get_rid()]))
	return (not low_hit.is_empty()) and high_hit.is_empty()


func _collect_wall_away_normal() -> Vector3:
	var away := Vector3.ZERO
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		if col == null:
			continue
		var n := col.get_normal()
		if absf(n.y) < 0.65:
			away += Vector3(n.x, 0.0, n.z)
	return away.normalized() if away.length_squared() > 0.01 else Vector3.ZERO


func _update_stuck_recovery(delta: float, move_dir: Vector3) -> void:
	# Track stalled patrol waypoint progress even if bot orbits around a waypoint
	if _state == AIState.PATROL and not _path.is_empty() and _path_idx < _path.size():
		if _path_idx != _last_path_idx:
			_last_path_idx = _path_idx
			_waypoint_stall_timer = 0.0
		else:
			_waypoint_stall_timer += delta
			if _waypoint_stall_timer >= 4.5:
				_waypoint_stall_timer = 0.0
				_pick_roam_destination()
	else:
		_waypoint_stall_timer = 0.0

	# Only treat as intentionally stationary during active stationary healing or brief, settled cover crouch
	var holding_cover_cleanly := (
		(_state == AIState.COMBAT and _cover_phase == CoverPhase.DUCKING and move_dir.length_squared() < 0.04 and _cover_no_sight_timer < 2.2)
		or (_state == AIState.TAKE_COVER and _cover_phase == CoverPhase.DUCKING and is_crouching and _under_fire_timer > 0.0)
	)
	var intentionally_stationary := (is_consuming and move_dir.length_squared() < 0.04) or holding_cover_cleanly
	if intentionally_stationary:
		_stuck_check_timer = 0.0
		_stuck_check_pos = global_position
		_long_stuck_timer = 0.0
		_long_stuck_pos = global_position
		_stuck_strikes = 0
		return

	# 1. Medium-window displacement check: catches bots oscillating/jittering in place at corners or cover!
	_long_stuck_timer += delta
	if _long_stuck_timer >= 2.1:
		var net_moved := Vector2(global_position.x - _long_stuck_pos.x, global_position.z - _long_stuck_pos.z).length()
		_long_stuck_timer = 0.0
		_long_stuck_pos = global_position
		if net_moved < 1.25 and move_dir.length_squared() >= 0.04:
			_trigger_stuck_recovery(move_dir, true)
			return

	if move_dir.length_squared() < 0.04:
		_stuck_check_timer = 0.0
		_stuck_check_pos = global_position
		return

	# 2. Short-window stall check
	_stuck_check_timer += delta
	if _stuck_check_timer < 0.62:
		return

	var moved_flat := Vector2(global_position.x - _stuck_check_pos.x, global_position.z - _stuck_check_pos.z).length()
	_stuck_check_timer = 0.0
	_stuck_check_pos = global_position

	if moved_flat < 0.48:
		_trigger_stuck_recovery(move_dir, false)
	else:
		_stuck_strikes = 0


func _trigger_stuck_recovery(move_dir: Vector3, force_escape: bool) -> void:
	_stuck_strikes += 1
	var wall_away := _collect_wall_away_normal()

	# Jump ONLY if a low prop/curb is blocking our path (not against tall walls/corners)
	if is_on_floor() and _has_low_step_obstacle_ahead(move_dir):
		velocity.y = GameConfig.JUMP_VELOCITY * 0.82

	# If stuck trying to reach a specific pickup, temporarily ignore it and escape
	if _state == AIState.SEEK_PICKUP and _target_pickup != null and is_instance_valid(_target_pickup):
		_ignored_pickups[_target_pickup.get_instance_id()] = _elapsed_time + 6.0
		_target_pickup = null
		_enter_patrol()
		_begin_unstuck_escape(wall_away)
		_pick_roam_destination()
		return

	# If stuck in ANY cover phase (MOVING, PEEKING, or DUCKING), blacklist & abandon cover immediately!
	if _cover_phase != CoverPhase.NONE:
		_blacklist_cover_spot(_cover_pos, 9.0)
		_blacklist_cover_spot(_cover_peek_pos, 9.0)
		_cover_phase = CoverPhase.NONE
		_cover_search_cooldown = 2.4
		_begin_unstuck_escape(wall_away)
		if _state == AIState.TAKE_COVER or _state == AIState.PATROL:
			_enter_patrol()
			_pick_roam_destination()
		return

	# Actively steer out of the corner / snag and re-pick destination if persistent
	_begin_unstuck_escape(wall_away)
	if force_escape or _state == AIState.PATROL or _stuck_strikes >= 2:
		_stuck_strikes = 0
		if _state == AIState.PATROL:
			_pick_roam_destination()


func _face_direction(dir: Vector3, weight: float) -> void:
	if dir.length_squared() < 0.001:
		return
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, weight))
