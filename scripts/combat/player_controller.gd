class_name PlayerController
extends Combatant
## Human first-person FPS controller.
## Works seamlessly in offline solo, LAN Host, and LAN Client modes (routing
## authoritative combat/inventory requests to MatchManager when running as a LAN client).

var head: Node3D
var camera: Camera3D
var viewmodel: WeaponViewmodel

var _pitch: float = 0.0
var _recoil_pitch_recover: float = 0.0
var _damage_vignette: float = 0.0
var _vodka_wobble: float = 0.0
var _nearby_pickup: PickupItem = null
var _spectate_target: Combatant = null
var _all_combatants_ref: Array[Combatant] = []
var _match_bridge: Node = null
var _net_consume_progress: float = 0.0
var _death_respawn_lockout: float = 0.0
var _jump_buffer_timer: float = 0.0
var _time_on_floor: float = 0.0
var _was_on_floor: bool = true
var bhop_streak: int = 0
var horizontal_speed: float = 0.0
var is_zooming: bool = false
var zoom_blend: float = 0.0
var input_enabled: bool = true


func _ready() -> void:
	super._ready()
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, GameConfig.STAND_EYE_HEIGHT, 0.0)
	add_child(head)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 82.0
	camera.near = 0.04
	camera.far = 260.0
	camera.current = true
	head.add_child(camera)

	viewmodel = WeaponViewmodel.new()
	viewmodel.name = "WeaponViewmodel"
	camera.add_child(viewmodel)


func set_combatants_list(list: Array[Combatant]) -> void:
	_all_combatants_ref = list


func set_match_bridge(mgr: Node) -> void:
	_match_bridge = mgr


func set_nearby_pickup(pickup_node: PickupItem) -> void:
	_nearby_pickup = pickup_node


func clear_nearby_pickup(pickup_node: PickupItem) -> void:
	if _nearby_pickup == pickup_node:
		_nearby_pickup = null


func get_interact_prompt() -> String:
	if not is_alive or _nearby_pickup == null or not is_instance_valid(_nearby_pickup):
		return ""
	return _nearby_pickup.get_prompt_text(self)


func get_damage_vignette() -> float:
	return _damage_vignette


func _is_lan_client() -> bool:
	return NetworkManager.is_online() and not NetworkManager.is_host()


func apply_authoritative_self_snapshot(state: Dictionary) -> void:
	## Synchronizes the local LAN client's authoritative health, ammo, consumables,
	## and alive state from the Host without overriding local smooth camera movement.
	var prev_hp := health
	var alive_flag: bool = bool(state["alive"])
	if state.has("team") and state.has("var"):
		var net_team: GameConfig.Team = int(state["team"]) as GameConfig.Team
		var net_var: int = int(state["var"])
		if net_team != team or net_var != variant_index:
			set_faction_appearance(net_team, net_var)
	health = float(state["hp"])
	kills = int(state["kills"])
	deaths = int(state["deaths"])
	respawn_timer = float(state["respawn"])

	if health < prev_hp - 0.5 and alive_flag:
		_damage_vignette = clampf(_damage_vignette + (prev_hp - health) * 0.015, 0.25, 0.92)
		AudioSynth.play_2d(AudioSynth.get_random_hurt_sound_key(team), -2.0, 0.05)

	var prev_wpn := get_active_weapon_id()
	var prev_cons := is_consuming
	var prev_reloading := is_reloading
	has_primary = bool(state["has_pri"])
	primary_weapon_id = int(state["pri_wpn"]) as GameConfig.WeaponId
	primary_mag_ammo = int(state["mag"])
	primary_reserve_ammo = int(state["res"])
	using_primary = bool(state["use_pri"])
	is_reloading = bool(state["reload"])
	has_consumable = bool(state["has_cons"])
	held_consumable_id = int(state["held_cons"]) as GameConfig.ConsumableId
	is_consuming = bool(state["consuming"])
	consuming_id = int(state["cons_id"]) as GameConfig.ConsumableId
	_net_consume_progress = float(state["cons_prog"])

	if is_reloading and not prev_reloading and alive_flag:
		AudioSynth.play_2d(AudioSynth.get_reload_sound_key(primary_weapon_id), -2.0, 0.03)

	if viewmodel != null:
		viewmodel.set_reloading(is_reloading)
		if is_consuming and not prev_cons:
			viewmodel.show_consumable(consuming_id)
		elif (not is_consuming and prev_cons) or (not is_consuming and get_active_weapon_id() != prev_wpn):
			viewmodel.show_weapon(get_active_weapon_id())

	if alive_flag != is_alive:
		if not alive_flag:
			is_alive = false
			AudioSynth.play_2d(AudioSynth.get_random_death_sound_key(team), -1.0, 0.04)
			collision_layer = 0
			if collision_shape != null:
				collision_shape.disabled = true
			if visuals != null:
				visuals.visible = true
				visuals.set_dead_pose(true)
			_on_died()
		else:
			spawn_at(state["pos"], float(state["yaw"]))


func get_consumable_progress() -> float:
	if _is_lan_client():
		return _net_consume_progress if is_consuming else 0.0
	return super.get_consumable_progress()


func _on_spawned() -> void:
	_pitch = 0.0
	_spectate_target = null
	_jump_buffer_timer = 0.0
	_time_on_floor = 0.0
	_was_on_floor = true
	bhop_streak = 0
	horizontal_speed = 0.0
	is_zooming = false
	zoom_blend = 0.0
	if head != null:
		head.position = Vector3(0.0, GameConfig.STAND_EYE_HEIGHT, 0.0)
		head.rotation = Vector3.ZERO
	if camera != null:
		camera.current = true
		camera.fov = 82.0
		camera.rotation = Vector3.ZERO
	if viewmodel != null:
		viewmodel.visible = true
		viewmodel.set_reloading(false)
		viewmodel.set_zoom_factor(0.0)
		viewmodel.show_weapon(get_active_weapon_id())
	if match_mode == GameConfig.GameMode.FREE_FOR_ALL:
		var role_str := "RUSSIAN COP" if team == GameConfig.Team.COPS else "GOPNIK"
		status_message.emit("Spawned as %s" % role_str)


func _on_died() -> void:
	_death_respawn_lockout = 0.20
	is_zooming = false
	zoom_blend = 0.0
	if viewmodel != null:
		viewmodel.set_zoom_factor(0.0)
		viewmodel.visible = false
	_pick_next_spectate_target()


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return

	if not is_alive:
		if event.is_action_pressed("fire") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_pick_next_spectate_target()
		elif match_mode == GameConfig.GameMode.FREE_FOR_ALL and _death_respawn_lockout <= 0.0:
			var pressed_space := event.is_action_pressed("jump")
			if not pressed_space and event is InputEventKey:
				var ke := event as InputEventKey
				pressed_space = ke.pressed and not ke.echo and (ke.physical_keycode == KEY_SPACE or ke.keycode == KEY_SPACE)
			if pressed_space and _match_bridge != null and _match_bridge.has_method("request_instant_ffa_respawn"):
				_match_bridge.call("request_instant_ffa_respawn", self)
				get_viewport().set_input_as_handled()
		return

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var sens_scale := clampf(camera.fov / 82.0, 0.38, 1.0) if camera != null else 1.0
		var eff_sens := GameState.mouse_sensitivity * sens_scale
		rotate_y(-mm.relative.x * eff_sens)
		_pitch = clampf(_pitch - mm.relative.y * eff_sens, deg_to_rad(-84.0), deg_to_rad(84.0))
		head.rotation.x = _pitch
		if viewmodel != null:
			viewmodel.add_mouse_sway(mm.relative)
		return

	if event.is_action_pressed("slot_melee"):
		_request_or_exec_action("select_melee", 0)
	elif event.is_action_pressed("slot_primary"):
		_request_or_exec_action("select_primary", 0)
	elif event.is_action_pressed("reload"):
		_request_or_exec_action("reload", 0)
	elif event.is_action_pressed("use_consumable"):
		_request_or_exec_action("use_consumable", 0)
	elif event.is_action_pressed("interact"):
		if _nearby_pickup != null and is_instance_valid(_nearby_pickup):
			if _is_lan_client():
				_request_or_exec_action("pickup_swap", _nearby_pickup.pickup_index)
			else:
				_nearby_pickup.try_collect(self, true)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			if using_primary:
				_request_or_exec_action("select_melee", 0)
			elif has_primary and get_primary_total_ammo() > 0:
				_request_or_exec_action("select_primary", 0)


func _request_or_exec_action(action_name: String, arg: int) -> void:
	if _is_lan_client():
		if _match_bridge != null and _match_bridge.has_method("client_send_action"):
			_match_bridge.call("client_send_action", action_name, arg)
		return
	match action_name:
		"select_melee":
			select_melee()
		"select_primary":
			select_primary()
		"reload":
			start_reload()
		"use_consumable":
			start_held_consumable()


func _process(delta: float) -> void:
	if _damage_vignette > 0.0:
		_damage_vignette = maxf(0.0, _damage_vignette - delta * 1.8)

	if not is_alive:
		if _death_respawn_lockout > 0.0:
			_death_respawn_lockout = maxf(0.0, _death_respawn_lockout - delta)
		_update_spectator_camera(delta)


func _physics_process(delta: float) -> void:
	if not is_alive:
		return
	if fire_cooldown > 0.0:
		fire_cooldown = maxf(0.0, fire_cooldown - delta)
	if not _is_lan_client():
		if is_reloading:
			reload_timer -= delta
			if reload_timer <= 0.0:
				_finish_reload()
		if is_consuming:
			_tick_consumable(delta)
		_tick_faction_shout(delta)
	_process_combatant(delta)
	_update_crouch_collider(delta)
	_tick_footsteps(delta, horizontal_speed, is_on_floor())


func _process_combatant(delta: float) -> void:
	if not input_enabled:
		is_zooming = false
		zoom_blend = lerpf(zoom_blend, 0.0, minf(1.0, delta * 14.0))
		if camera != null:
			camera.fov = lerpf(camera.fov, 82.0, minf(1.0, delta * 12.0))
		if viewmodel != null:
			viewmodel.set_zoom_factor(zoom_blend)
		velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 10.0))
		velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 10.0))
		if not is_on_floor():
			velocity.y -= GameConfig.GRAVITY * delta
		move_and_slide()
		return

	# Movement (Counter-Strike / Source-style Ground Friction + Air-Strafe Bunnyhopping!)
	is_crouching = Input.is_action_pressed("crouch")
	var wants_sprint := Input.is_action_pressed("sprint") and not is_crouching and not is_consuming

	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_dir := (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()

	var base_speed := GameConfig.WALK_SPEED
	if is_crouching:
		base_speed = GameConfig.CROUCH_SPEED
	elif wants_sprint and input_vec.y < -0.1:
		base_speed = GameConfig.SPRINT_SPEED
	base_speed *= get_move_speed_multiplier()

	# Buffer Jump presses slightly before touching the ground for crisp CS bhop timing
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = GameConfig.BHOP_JUMP_BUFFER
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	var on_floor_now := is_on_floor()
	var can_bhop := not is_consuming
	var jump_held := Input.is_action_pressed("jump")

	if on_floor_now:
		if not _was_on_floor:
			_time_on_floor = 0.0
		else:
			_time_on_floor += delta

		var timed_jump := _jump_buffer_timer > 0.0
		var auto_hop := can_bhop and jump_held and not is_crouching
		var wants_jump := timed_jump or auto_hop

		if wants_jump:
			var cur_horiz := Vector3(velocity.x, 0.0, velocity.z)
			var cur_spd := cur_horiz.length()
			var chained_hop := can_bhop and _time_on_floor <= GameConfig.BHOP_LAND_GRACE and cur_spd >= GameConfig.WALK_SPEED * 0.72
			if chained_hop:
				# Skip ground friction completely and preserve/boost bhop momentum!
				bhop_streak += 1
				var boost := 0.35 if timed_jump else 0.15
				var retain := 1.0 if timed_jump else 0.985
				var target_spd := minf(GameConfig.BHOP_MAX_SPEED, cur_spd * retain + boost)
				var vel_dir := cur_horiz / maxf(0.001, cur_spd)
				velocity.x = vel_dir.x * target_spd
				velocity.z = vel_dir.z * target_spd
			else:
				bhop_streak = 0
				_accelerate_ground(move_dir, base_speed, GameConfig.GROUND_ACCEL, delta)
			velocity.y = GameConfig.JUMP_VELOCITY
			_jump_buffer_timer = 0.0
			_time_on_floor = 0.0
		else:
			# Brief 50ms touchdown grace reduces friction so slightly late Space taps still carry bhop speed!
			var cur_spd_g := Vector2(velocity.x, velocity.z).length()
			var friction_mult := 0.22 if (can_bhop and _time_on_floor < 0.05 and cur_spd_g > GameConfig.WALK_SPEED * 0.90) else 1.0
			_apply_ground_friction(delta * friction_mult)
			_accelerate_ground(move_dir, base_speed, GameConfig.GROUND_ACCEL, delta)
			if _time_on_floor > GameConfig.BHOP_LAND_GRACE + 0.06:
				bhop_streak = 0
	else:
		_time_on_floor = 0.0
		velocity.y -= GameConfig.GRAVITY * delta
		if can_bhop:
			_accelerate_air(move_dir, base_speed, delta)
		else:
			_accelerate_ground(move_dir, base_speed, 3.5, delta)

	# Cap max speed (normal cap during consumable use; generous bhop cap otherwise)
	var max_allowed := base_speed if is_consuming else GameConfig.BHOP_MAX_SPEED
	var h_vel := Vector3(velocity.x, 0.0, velocity.z)
	var h_len := h_vel.length()
	if h_len > max_allowed and (is_consuming or not on_floor_now or bhop_streak > 0):
		var scale_f := max_allowed / h_len
		velocity.x *= scale_f
		velocity.z *= scale_f
		h_len = max_allowed

	_was_on_floor = on_floor_now
	var step_rise := move_and_slide_with_step_up(delta)
	if step_rise > 0.0 and head != null:
		# Offset camera down by the step rise so the existing eye-height lerp glides smoothly up!
		head.position.y = maxf(0.45, head.position.y - step_rise)
	horizontal_speed = Vector2(velocity.x, velocity.z).length()

	# Smooth eye height, Zoom In / ADS FOV + dynamic bhop FOV punch & subtle air-strafe roll
	var target_eye := GameConfig.CROUCH_EYE_HEIGHT if is_crouching else GameConfig.STAND_EYE_HEIGHT
	head.position.y = lerpf(head.position.y, target_eye, minf(1.0, delta * 12.0))

	is_zooming = (
		Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		and Input.is_action_pressed("zoom")
		and not is_consuming
		and not is_reloading
	)
	zoom_blend = lerpf(zoom_blend, 1.0 if is_zooming else 0.0, minf(1.0, delta * 14.0))

	if camera != null:
		var speed_excess := clampf((horizontal_speed - GameConfig.SPRINT_SPEED) / maxf(0.1, GameConfig.BHOP_MAX_SPEED - GameConfig.SPRINT_SPEED), 0.0, 1.0)
		var hip_fov := 82.0 + speed_excess * 10.0
		var zoom_fov := get_active_weapon_data().zoom_fov
		var target_fov := lerpf(hip_fov, zoom_fov, zoom_blend)
		camera.fov = lerpf(camera.fov, target_fov, minf(1.0, delta * 16.0))

	if is_consuming and consuming_id == GameConfig.ConsumableId.VODKA:
		_vodka_wobble += delta * 5.0
		camera.rotation.z = sin(_vodka_wobble) * 0.045
	else:
		var strafe_tilt := (-input_vec.x * 0.028 * lerpf(1.0, 0.25, zoom_blend)) if (not is_on_floor() and horizontal_speed > GameConfig.WALK_SPEED * 0.8) else 0.0
		camera.rotation.z = lerpf(camera.rotation.z, strafe_tilt, minf(1.0, delta * 8.5))

	# Firing (semi-auto on press, automatic on hold)
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var w_data := get_active_weapon_data()
		var wants_fire := Input.is_action_pressed("fire") if w_data.is_automatic else Input.is_action_just_pressed("fire")
		if wants_fire:
			var aim_origin := camera.global_position
			var aim_dir := -camera.global_transform.basis.z.normalized()
			if _is_lan_client():
				if fire_cooldown <= 0.0 and not is_reloading:
					if is_consuming:
						_request_or_exec_action("cancel_consume", 0)
					elif w_data.is_melee or primary_mag_ammo > 0:
						fire_cooldown = w_data.fire_interval
						AudioSynth.play_2d(w_data.sound_key, -2.0 if not w_data.is_melee else -4.0)
						_on_weapon_fired(w_data)
						if _match_bridge != null and _match_bridge.has_method("client_send_fire"):
							_match_bridge.call("client_send_fire", aim_origin, aim_dir, is_zooming)
			else:
				try_fire(aim_origin, aim_dir, is_zooming)

	# Smooth recoil recovery
	if _recoil_pitch_recover > 0.0:
		var step := minf(_recoil_pitch_recover, delta * 0.14)
		_recoil_pitch_recover -= step
		_pitch = clampf(_pitch - step, deg_to_rad(-84.0), deg_to_rad(84.0))
		head.rotation.x = _pitch

	# Update viewmodel motion
	if viewmodel != null:
		var speed_ratio := Vector2(velocity.x, velocity.z).length() / GameConfig.SPRINT_SPEED
		viewmodel.set_zoom_factor(zoom_blend)
		viewmodel.set_use_progress(get_consumable_progress())
		viewmodel.update_motion(delta, clampf(speed_ratio, 0.0, 1.0), is_on_floor())


func take_damage(amount: float, attacker: Combatant, weapon_name: String, is_headshot: bool) -> bool:
	_damage_vignette = clampf(_damage_vignette + amount * 0.015, 0.25, 0.92)
	return super.take_damage(amount, attacker, weapon_name, is_headshot)


func _on_weapon_visual_changed() -> void:
	if viewmodel != null:
		viewmodel.set_reloading(is_reloading)
		viewmodel.show_weapon(get_active_weapon_id())


func _on_weapon_fired(w_data: WeaponData) -> void:
	if viewmodel != null:
		viewmodel.trigger_fire(w_data)
	var kick := deg_to_rad(w_data.recoil_pitch) * lerpf(1.0, 0.72, zoom_blend)
	_pitch = clampf(_pitch + kick, deg_to_rad(-84.0), deg_to_rad(84.0))
	_recoil_pitch_recover += kick * 0.55
	head.rotation.x = _pitch


func _on_reload_state_changed(reloading: bool) -> void:
	if viewmodel != null:
		viewmodel.set_reloading(reloading)


func _on_consumable_started(consumable_id: GameConfig.ConsumableId) -> void:
	if viewmodel != null:
		viewmodel.show_consumable(consumable_id)


func _pick_next_spectate_target() -> void:
	var candidates: Array[Combatant] = []
	for c: Combatant in _all_combatants_ref:
		if not is_instance_valid(c) or c == self or not c.is_alive:
			continue
		if match_mode == GameConfig.GameMode.TEAM_DEATHMATCH and c.team != team:
			continue
		candidates.append(c)
	if candidates.is_empty():
		_spectate_target = null
		return
	var cur_idx := candidates.find(_spectate_target)
	_spectate_target = candidates[(cur_idx + 1) % candidates.size()]


func _update_spectator_camera(delta: float) -> void:
	if _spectate_target == null or not is_instance_valid(_spectate_target) or not _spectate_target.is_alive:
		_pick_next_spectate_target()

	if _spectate_target != null and is_instance_valid(_spectate_target):
		var back := _spectate_target.global_transform.basis.z.normalized()
		var desired := _spectate_target.global_position + Vector3(0.0, 2.35, 0.0) + back * 2.8
		head.global_position = head.global_position.lerp(desired, minf(1.0, delta * 6.0))
		var look_pt := _spectate_target.global_position + Vector3(0.0, 1.35, 0.0)
		if head.global_position.distance_to(look_pt) > 0.2:
			head.look_at(look_pt, Vector3.UP)
	else:
		head.position = head.position.lerp(Vector3(0.0, 2.6, 2.2), minf(1.0, delta * 3.0))
		var body_pt := global_position + Vector3(0.0, 0.4, 0.0)
		if head.global_position.distance_to(body_pt) > 0.2:
			head.look_at(body_pt, Vector3.UP)


func get_spectate_target() -> Combatant:
	if _spectate_target != null and is_instance_valid(_spectate_target) and _spectate_target.is_alive:
		return _spectate_target
	return null


func get_spectate_name() -> String:
	var target := get_spectate_target()
	if target != null:
		return target.display_name
	return ""


func _apply_ground_friction(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed < 0.001:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var control := maxf(speed, GameConfig.GROUND_STOP_SPEED)
	var drop := control * GameConfig.GROUND_FRICTION * delta
	var new_speed := maxf(0.0, speed - drop) / speed
	velocity.x *= new_speed
	velocity.z *= new_speed


func _accelerate_ground(wish_dir: Vector3, wish_speed: float, accel: float, delta: float) -> void:
	if wish_dir.length_squared() < 0.0001:
		return
	var current_speed := Vector3(velocity.x, 0.0, velocity.z).dot(wish_dir)
	var add_speed := wish_speed - current_speed
	if add_speed <= 0.0:
		return
	var accel_speed := minf(accel * delta * wish_speed, add_speed)
	velocity.x += wish_dir.x * accel_speed
	velocity.z += wish_dir.z * accel_speed


func _accelerate_air(wish_dir: Vector3, wish_speed: float, delta: float) -> void:
	## Authentic Counter-Strike / Quake air-strafe projection:
	## Projecting velocity onto wish_dir against a low speed cap lets perpendicular
	## A/D strafing synchronized with smooth mouse turns continuously gain speed!
	if wish_dir.length_squared() < 0.0001:
		return
	var capped_speed := minf(wish_speed, GameConfig.BHOP_AIR_SPEED_CAP)
	var current_speed := Vector3(velocity.x, 0.0, velocity.z).dot(wish_dir)
	var add_speed := capped_speed - current_speed
	if add_speed <= 0.0:
		return
	var accel_speed := minf(GameConfig.BHOP_AIR_ACCEL * delta * wish_speed, add_speed)
	velocity.x += wish_dir.x * accel_speed
	velocity.z += wish_dir.z * accel_speed
