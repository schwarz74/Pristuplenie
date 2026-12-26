class_name PlayerController
extends Combatant
## Human first-person FPS controller.
## Handles mouse look, snappy movement, weapon viewmodel feedback, pickup swap prompts,
## and spectator camera cycling while waiting for respawn or round end.

var head: Node3D
var camera: Camera3D
var viewmodel: WeaponViewmodel

var _pitch: float = 0.0
var _recoil_pitch_recover: float = 0.0
var _damage_vignette: float = 0.0
var _vodka_wobble: float = 0.0
var _nearby_weapon_pickup: Node = null
var _spectate_target: Combatant = null
var _all_combatants_ref: Array[Combatant] = []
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
	camera.far = 220.0
	camera.current = true
	head.add_child(camera)

	viewmodel = WeaponViewmodel.new()
	viewmodel.name = "WeaponViewmodel"
	camera.add_child(viewmodel)


func set_combatants_list(list: Array[Combatant]) -> void:
	_all_combatants_ref = list


func set_nearby_weapon_pickup(pickup_node: Node) -> void:
	_nearby_weapon_pickup = pickup_node


func clear_nearby_weapon_pickup(pickup_node: Node) -> void:
	if _nearby_weapon_pickup == pickup_node:
		_nearby_weapon_pickup = null


func get_interact_prompt() -> String:
	if not is_alive or _nearby_weapon_pickup == null or not is_instance_valid(_nearby_weapon_pickup):
		return ""
	if not _nearby_weapon_pickup.has_method("get_prompt_text"):
		return ""
	return _nearby_weapon_pickup.call("get_prompt_text", self)


func get_damage_vignette() -> float:
	return _damage_vignette


func _on_spawned() -> void:
	_pitch = 0.0
	_spectate_target = null
	if head != null:
		head.position = Vector3(0.0, GameConfig.STAND_EYE_HEIGHT, 0.0)
		head.rotation = Vector3.ZERO
	if camera != null:
		camera.current = true
		camera.rotation = Vector3.ZERO
	if viewmodel != null:
		viewmodel.visible = true
		viewmodel.set_reloading(false)
		viewmodel.show_weapon(get_active_weapon_id())


func _on_died() -> void:
	if viewmodel != null:
		viewmodel.visible = false
	_pick_next_spectate_target()


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if is_alive:
			rotate_y(-mm.relative.x * GameState.mouse_sensitivity)
			_pitch = clampf(_pitch - mm.relative.y * GameState.mouse_sensitivity, deg_to_rad(-84.0), deg_to_rad(84.0))
			head.rotation.x = _pitch
			if viewmodel != null:
				viewmodel.add_mouse_sway(mm.relative)
		return

	if not is_alive:
		if event.is_action_pressed("fire"):
			_pick_next_spectate_target()
		return

	if event.is_action_pressed("slot_melee"):
		select_melee()
	elif event.is_action_pressed("slot_primary"):
		select_primary()
	elif event.is_action_pressed("reload"):
		start_reload()
	elif event.is_action_pressed("use_cigarette"):
		start_consumable(GameConfig.ConsumableId.CIGARETTE)
	elif event.is_action_pressed("use_vodka"):
		start_consumable(GameConfig.ConsumableId.VODKA)
	elif event.is_action_pressed("interact"):
		if _nearby_weapon_pickup != null and is_instance_valid(_nearby_weapon_pickup):
			if _nearby_weapon_pickup.has_method("try_collect"):
				_nearby_weapon_pickup.call("try_collect", self, true)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			if using_primary:
				select_melee()
			elif has_primary and get_primary_total_ammo() > 0:
				select_primary()


func _process(delta: float) -> void:
	if _damage_vignette > 0.0:
		_damage_vignette = maxf(0.0, _damage_vignette - delta * 1.8)

	if not is_alive:
		_update_spectator_camera(delta)


func _process_combatant(delta: float) -> void:
	if not input_enabled:
		velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 10.0))
		velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 10.0))
		if not is_on_floor():
			velocity.y -= GameConfig.GRAVITY * delta
		move_and_slide()
		return

	# Movement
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

	var accel := 14.0 if is_on_floor() else 4.2
	velocity.x = lerpf(velocity.x, move_dir.x * base_speed, minf(1.0, delta * accel))
	velocity.z = lerpf(velocity.z, move_dir.z * base_speed, minf(1.0, delta * accel))

	if not is_on_floor():
		velocity.y -= GameConfig.GRAVITY * delta
	elif Input.is_action_just_pressed("jump") and not is_crouching:
		velocity.y = GameConfig.JUMP_VELOCITY

	move_and_slide()

	# Smooth eye height & subtle vodka drinking sway
	var target_eye := GameConfig.CROUCH_EYE_HEIGHT if is_crouching else GameConfig.STAND_EYE_HEIGHT
	head.position.y = lerpf(head.position.y, target_eye, minf(1.0, delta * 12.0))

	if is_consuming and consuming_id == GameConfig.ConsumableId.VODKA:
		_vodka_wobble += delta * 5.0
		camera.rotation.z = sin(_vodka_wobble) * 0.045
	else:
		camera.rotation.z = lerpf(camera.rotation.z, 0.0, minf(1.0, delta * 8.0))

	# Firing (semi-auto on press, automatic on hold)
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var w_data := get_active_weapon_data()
		var wants_fire := Input.is_action_pressed("fire") if w_data.is_automatic else Input.is_action_just_pressed("fire")
		if wants_fire:
			var aim_origin := camera.global_position
			var aim_dir := -camera.global_transform.basis.z.normalized()
			try_fire(aim_origin, aim_dir)

	# Smooth recoil recovery
	if _recoil_pitch_recover > 0.0:
		var step := minf(_recoil_pitch_recover, delta * 0.14)
		_recoil_pitch_recover -= step
		_pitch = clampf(_pitch - step, deg_to_rad(-84.0), deg_to_rad(84.0))
		head.rotation.x = _pitch

	# Update viewmodel motion
	if viewmodel != null:
		var speed_ratio := Vector2(velocity.x, velocity.z).length() / GameConfig.SPRINT_SPEED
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
	var kick := deg_to_rad(w_data.recoil_pitch)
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
		# Overhead view of own body when nobody left to spectate
		head.position = head.position.lerp(Vector3(0.0, 2.6, 2.2), minf(1.0, delta * 3.0))
		var body_pt := global_position + Vector3(0.0, 0.4, 0.0)
		if head.global_position.distance_to(body_pt) > 0.2:
			head.look_at(body_pt, Vector3.UP)


func get_spectate_name() -> String:
	if _spectate_target != null and is_instance_valid(_spectate_target) and _spectate_target.is_alive:
		return _spectate_target.display_name
	return ""
