class_name RemoteCombatant
extends Combatant
## Network-replicated combatant representing either another LAN human player
## (on Host or Client) or a Host-controlled AI Bot (viewed from a Client).
## Smoothly interpolates position, yaw, animations, and visual weapon state.

var _net_target_pos: Vector3 = Vector3.ZERO
var _net_target_yaw: float = 0.0
var _has_net_pose: bool = false
var _last_visual_weapon: int = -1
var _last_visual_consuming: bool = false


func _on_spawned() -> void:
	_net_target_pos = global_position
	_net_target_yaw = rotation.y
	_has_net_pose = true
	_last_visual_weapon = int(get_active_weapon_id())
	_last_visual_consuming = false


func apply_client_pose(pos: Vector3, yaw: float, crouching: bool) -> void:
	## Called on the Host when a LAN client sends its latest movement update.
	_net_target_pos = pos
	_net_target_yaw = yaw
	is_crouching = crouching
	_has_net_pose = true


func apply_snapshot(state: Dictionary) -> void:
	## Called on Clients from Host's 20 Hz world snapshot.
	var pos: Vector3 = state["pos"]
	var yaw: float = float(state["yaw"])
	var alive_flag: bool = bool(state["alive"])

	if state.has("team") and state.has("var"):
		var net_team: GameConfig.Team = int(state["team"]) as GameConfig.Team
		var net_var: int = int(state["var"])
		if net_team != team or net_var != variant_index:
			set_faction_appearance(net_team, net_var)
			_last_visual_weapon = -1
			_last_visual_consuming = false

	if not _has_net_pose:
		global_position = pos
		rotation.y = yaw
		_has_net_pose = true
	_net_target_pos = pos
	_net_target_yaw = yaw

	max_health = GameState.starting_health
	health = float(state["hp"])
	kills = int(state["kills"])
	deaths = int(state["deaths"])
	is_crouching = bool(state["crouch"])
	respawn_timer = float(state["respawn"])

	if alive_flag != is_alive:
		is_alive = alive_flag
		if not is_alive:
			AudioSynth.play_3d(AudioSynth.get_random_death_sound_key(team), get_eye_position(), -1.0, 38.0, 0.06)
		collision_layer = GameConfig.LAYER_COMBATANT if is_alive else 0
		if collision_shape != null:
			collision_shape.disabled = not is_alive
		if visuals != null:
			visuals.visible = true
			visuals.set_dead_pose(not is_alive)

	var was_reloading := is_reloading
	is_reloading = bool(state["reload"])
	primary_weapon_id = int(state["pri_wpn"]) as GameConfig.WeaponId
	if is_reloading and not was_reloading and is_alive:
		AudioSynth.play_3d(AudioSynth.get_reload_sound_key(primary_weapon_id), get_eye_position(), -3.0, 24.0, 0.04)

	var active_wpn := int(state["wpn"])
	var consuming_flag := bool(state["consuming"])
	var cons_id := int(state["cons_id"])

	if visuals != null and is_alive:
		if consuming_flag and not _last_visual_consuming:
			visuals.set_held_consumable(cons_id as GameConfig.ConsumableId)
		elif (not consuming_flag and _last_visual_consuming) or (not consuming_flag and active_wpn != _last_visual_weapon):
			visuals.set_held_weapon(active_wpn as GameConfig.WeaponId)
	_last_visual_weapon = active_wpn
	_last_visual_consuming = consuming_flag


func _physics_process(delta: float) -> void:
	# RemoteCombatant interpolates smoothly even if host/client state transitions
	if not is_alive:
		if visuals != null:
			visuals.update_animation(delta, 0.0, false)
		return

	if fire_cooldown > 0.0:
		fire_cooldown = maxf(0.0, fire_cooldown - delta)
	if is_reloading:
		reload_timer -= delta
		if reload_timer <= 0.0:
			_finish_reload()
	if is_consuming:
		_tick_consumable(delta)

	var prev_pos := global_position
	if _has_net_pose:
		if global_position.distance_to(_net_target_pos) > 5.0:
			global_position = _net_target_pos
		else:
			global_position = global_position.lerp(_net_target_pos, minf(1.0, delta * 18.0))
		rotation.y = lerp_angle(rotation.y, _net_target_yaw, minf(1.0, delta * 18.0))

	var move_delta := global_position - prev_pos
	var horiz_speed := Vector2(move_delta.x, move_delta.z).length() / maxf(delta, 0.001)
	_tick_footsteps(delta, horiz_speed, absf(move_delta.y) < 0.12)
	if visuals != null:
		visuals.update_animation(delta, horiz_speed, is_crouching)
