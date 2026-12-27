class_name Combatant
extends CharacterBody3D
## Base 3D combatant shared by the human FPS Player, AI Bots, and LAN RemoteCombatants.
## Owns health, single-firearm + starter-melee inventory, Cigarettes/Vodka healing,
## hitscan/melee combat, and visual character representation.

signal died(victim: Combatant, killer: Combatant, weapon_name: String, is_headshot: bool)
signal damaged(victim: Combatant, attacker: Combatant, amount: float, is_headshot: bool)
signal hit_confirmed(target: Combatant, is_headshot: bool, is_kill: bool)
signal shot_visualized(shooter: Combatant, weapon_id: GameConfig.WeaponId, start_pos: Vector3, hit_positions: PackedVector3Array, flesh_flags: PackedByteArray)
signal shouted(combatant: Combatant, sound_key: String, phrase_text: String)
signal inventory_changed()
signal status_message(msg: String)

static var _last_global_shout_sec: float = -10.0

var combatant_id: int = 0
var owner_peer_id: int = 0   # 0 for AI bots, >= 1 for human peers (1 = host)
var display_name: String = "Gopnik"
var team: GameConfig.Team = GameConfig.Team.GOPNIKS
var variant_index: int = 0
var is_human: bool = false   # True only for the locally controlled PlayerController
var match_mode: GameConfig.GameMode = GameConfig.GameMode.FREE_FOR_ALL

# Vitals & score
var is_alive: bool = false
var health: float = GameConfig.MAX_HEALTH
var max_health: float = GameConfig.MAX_HEALTH
var kills: int = 0
var deaths: int = 0
var respawn_timer: float = 0.0

# Weapons: starter melee + at most ONE picked-up firearm with limited ammo
var melee_weapon_id: GameConfig.WeaponId = GameConfig.WeaponId.BUTTERFLY_KNIFE
var has_primary: bool = false
var primary_weapon_id: GameConfig.WeaponId = GameConfig.WeaponId.M9_BERETTA
var primary_mag_ammo: int = 0
var primary_reserve_ammo: int = 0
var using_primary: bool = false

# Fire & reload timers
var fire_cooldown: float = 0.0
var is_reloading: bool = false
var reload_timer: float = 0.0

# Single healing consumable slot: holds EITHER Cigarettes OR a Vodka bottle
var has_consumable: bool = false
var held_consumable_id: GameConfig.ConsumableId = GameConfig.ConsumableId.CIGARETTE
var is_consuming: bool = false
var consuming_id: GameConfig.ConsumableId = GameConfig.ConsumableId.CIGARETTE
var consume_timer: float = 0.0
var consume_duration: float = 0.0
var _consume_sound_timer: float = 0.0

# Movement & voice shout state
var is_crouching: bool = false
var _shout_timer: float = 12.0
var _footstep_timer: float = 0.0
var _was_grounded_audio: bool = true

const STAND_CAPSULE_HEIGHT: float = 1.78
const CROUCH_CAPSULE_HEIGHT: float = 1.24

# Child nodes
var collision_shape: CollisionShape3D
var visuals: CharacterVisuals


func _ready() -> void:
	collision_layer = GameConfig.LAYER_COMBATANT
	collision_mask = GameConfig.LAYER_WORLD | GameConfig.LAYER_COMBATANT

	collision_shape = CollisionShape3D.new()
	collision_shape.name = "BodyCollider"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.78
	collision_shape.shape = capsule
	collision_shape.position = Vector3(0.0, 0.89, 0.0)
	add_child(collision_shape)

	visuals = CharacterVisuals.new()
	visuals.name = "Visuals"
	add_child(visuals)


func setup(p_id: int, p_name: String, p_team: GameConfig.Team, p_variant: int, p_human: bool, p_mode: GameConfig.GameMode, p_peer_id: int = 0) -> void:
	combatant_id = p_id
	owner_peer_id = p_peer_id
	display_name = p_name
	team = p_team
	variant_index = p_variant
	is_human = p_human
	match_mode = p_mode
	max_health = GameState.starting_health
	health = max_health
	melee_weapon_id = GameState.get_starting_melee_for_team(team)

	if visuals != null:
		visuals.build(team, variant_index, display_name, not is_human)
		visuals.set_held_weapon(melee_weapon_id)


func set_faction_appearance(p_team: GameConfig.Team, p_variant: int) -> void:
	team = p_team
	variant_index = p_variant
	melee_weapon_id = GameState.get_starting_melee_for_team(team)
	if visuals != null:
		visuals.build(team, variant_index, display_name, not is_human)
		visuals.set_held_weapon(get_active_weapon_id())
		visuals.set_dead_pose(not is_alive)
		visuals.visible = (not is_human) or (not is_alive)
	_on_weapon_visual_changed()
	inventory_changed.emit()


func spawn_at(pos: Vector3, yaw: float) -> void:
	global_position = pos
	rotation = Vector3(0.0, yaw, 0.0)
	velocity = Vector3.ZERO
	max_health = GameState.starting_health
	health = max_health
	is_alive = true
	respawn_timer = 0.0
	is_crouching = false

	# Reset loadout to starter melee only (weapons & consumables are scavenged on the map)
	melee_weapon_id = GameState.get_starting_melee_for_team(team)
	has_primary = false
	primary_mag_ammo = 0
	primary_reserve_ammo = 0
	using_primary = false
	fire_cooldown = 0.25
	is_reloading = false
	reload_timer = 0.0

	has_consumable = false
	is_consuming = false
	consume_timer = 0.0
	_shout_timer = randf_range(5.0, 18.0)
	_footstep_timer = 0.20
	_was_grounded_audio = true

	collision_layer = GameConfig.LAYER_COMBATANT
	if collision_shape != null:
		collision_shape.disabled = false
		if collision_shape.shape is CapsuleShape3D:
			(collision_shape.shape as CapsuleShape3D).height = STAND_CAPSULE_HEIGHT
			collision_shape.position.y = STAND_CAPSULE_HEIGHT * 0.5
	if visuals != null:
		visuals.set_dead_pose(false)
		visuals.set_held_weapon(melee_weapon_id)
		visuals.visible = not is_human

	_on_spawned()
	inventory_changed.emit()


func _on_spawned() -> void:
	pass


func _physics_process(delta: float) -> void:
	if not is_alive:
		return

	if fire_cooldown > 0.0:
		fire_cooldown = maxf(0.0, fire_cooldown - delta)

	if is_reloading:
		reload_timer -= delta
		if reload_timer <= 0.0:
			_finish_reload()

	if is_consuming:
		_tick_consumable(delta)

	_tick_faction_shout(delta)
	_process_combatant(delta)
	_update_crouch_collider(delta)
	_tick_footsteps(delta, Vector2(velocity.x, velocity.z).length(), is_on_floor())

	if visuals != null:
		var horiz_speed := Vector2(velocity.x, velocity.z).length()
		visuals.update_animation(delta, horiz_speed, is_crouching)


func _tick_footsteps(delta: float, horiz_speed: float, grounded: bool) -> void:
	if not is_alive:
		return
	# Subtle landing boot/sneaker thump when touching down from a jump
	if grounded and not _was_grounded_audio and velocity.y <= 0.2:
		_play_footstep_sfx(true)
		_footstep_timer = 0.24
	_was_grounded_audio = grounded

	if not grounded or horiz_speed < 1.35:
		_footstep_timer = minf(_footstep_timer, 0.14)
		return

	_footstep_timer -= delta
	if _footstep_timer <= 0.0:
		_play_footstep_sfx(false)
		if is_crouching:
			_footstep_timer = 0.56
		elif horiz_speed >= GameConfig.SPRINT_SPEED * 0.90:
			_footstep_timer = 0.30
		else:
			_footstep_timer = 0.42


func _play_footstep_sfx(is_landing: bool) -> void:
	var step_key := AudioSynth.get_random_footstep_sound_key(team)
	var db_2d := -8.5 if is_landing else (-18.5 if is_crouching else -12.5)
	var db_3d := -5.5 if is_landing else (-17.5 if is_crouching else -8.5)
	if is_human:
		AudioSynth.play_2d(step_key, db_2d, 0.08)
	else:
		AudioSynth.play_3d(step_key, global_position + Vector3(0.0, 0.12, 0.0), db_3d, 20.0, 0.09)


func _update_crouch_collider(delta: float) -> void:
	if collision_shape == null or not (collision_shape.shape is CapsuleShape3D):
		return
	var cap := collision_shape.shape as CapsuleShape3D
	var target_h := CROUCH_CAPSULE_HEIGHT if is_crouching else STAND_CAPSULE_HEIGHT
	if absf(cap.height - target_h) > 0.005:
		cap.height = lerpf(cap.height, target_h, minf(1.0, delta * 14.0))
		collision_shape.position.y = cap.height * 0.5


func _process_combatant(_delta: float) -> void:
	pass


func move_and_slide_with_step_up(delta: float) -> float:
	## Runs move_and_slide() and smoothly steps up onto tiny ledges (<= GameConfig.MAX_STEP_HEIGHT)
	## instead of hitting them and stopping. Returns the vertical step-up rise (0.0 if no step occurred).
	var pre_pos := global_position
	var pre_vel := velocity
	var was_on_floor := is_on_floor()

	move_and_slide()

	if not was_on_floor or pre_vel.y > 0.1:
		return 0.0

	var horiz_vel := Vector3(pre_vel.x, 0.0, pre_vel.z)
	var horiz_speed := horiz_vel.length()
	if horiz_speed < 0.15:
		return 0.0

	# Only attempt step-up when a non-combatant surface steeper than a walkable floor blocked us
	var hit_world_ledge := false
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		if col == null:
			continue
		var collider := col.get_collider()
		if collider is Combatant:
			continue
		if col.get_normal().y < 0.72:
			hit_world_ledge = true
			break
	if not hit_world_ledge:
		return 0.0

	var horiz_dir := horiz_vel / horiz_speed
	var slide_progress := Vector3(global_position.x - pre_pos.x, 0.0, global_position.z - pre_pos.z).dot(horiz_dir)
	var step_h := GameConfig.MAX_STEP_HEIGHT

	# 1. Test upward clearance from pre_pos up to MAX_STEP_HEIGHT
	var up_params := PhysicsTestMotionParameters3D.new()
	up_params.from = Transform3D(global_transform.basis, pre_pos)
	up_params.motion = Vector3(0.0, step_h, 0.0)
	up_params.margin = safe_margin
	var up_result := PhysicsTestMotionResult3D.new()
	var up_hit := PhysicsServer3D.body_test_motion(get_rid(), up_params, up_result)
	var up_dist := up_result.get_travel().y if up_hit else step_h
	if up_dist < 0.02:
		return 0.0

	var lifted_pos := pre_pos + Vector3(0.0, up_dist, 0.0)

	# 2. Test horizontal motion forward at the lifted height
	var probe_dist := maxf(horiz_speed * delta, 0.12)
	var fwd_params := PhysicsTestMotionParameters3D.new()
	fwd_params.from = Transform3D(global_transform.basis, lifted_pos)
	fwd_params.motion = horiz_dir * probe_dist
	fwd_params.margin = safe_margin
	var fwd_result := PhysicsTestMotionResult3D.new()
	var fwd_hit := PhysicsServer3D.body_test_motion(get_rid(), fwd_params, fwd_result)
	var fwd_travel := fwd_result.get_travel() if fwd_hit else (horiz_dir * probe_dist)
	var stepped_progress := Vector3(fwd_travel.x, 0.0, fwd_travel.z).dot(horiz_dir)
	if stepped_progress <= maxf(0.015, slide_progress + 0.005):
		return 0.0

	var over_ledge_pos := lifted_pos + Vector3(fwd_travel.x, 0.0, fwd_travel.z)

	# 3. Snap straight down from over_ledge_pos to find the exact top of the ledge
	var down_params := PhysicsTestMotionParameters3D.new()
	down_params.from = Transform3D(global_transform.basis, over_ledge_pos)
	down_params.motion = Vector3(0.0, -(up_dist + 0.08), 0.0)
	down_params.margin = safe_margin
	var down_result := PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(get_rid(), down_params, down_result):
		return 0.0

	if down_result.get_collider() is Combatant:
		return 0.0

	# Verify the ledge top is genuinely walkable (a capsule touching a sharp curb edge has a curved normal)
	var ledge_walkable := down_result.get_collision_normal().y >= 0.72
	if not ledge_walkable and down_result.get_collision_normal().y >= 0.45:
		var edge_pt := down_result.get_collision_point()
		var space := get_world_3d().direct_space_state
		var top_q := PhysicsRayQueryParameters3D.create(
			edge_pt + horiz_dir * 0.05 + Vector3(0.0, 0.10, 0.0),
			edge_pt + horiz_dir * 0.05 + Vector3(0.0, -0.15, 0.0),
			GameConfig.LAYER_WORLD,
			[get_rid()]
		)
		var top_hit := space.intersect_ray(top_q)
		if not top_hit.is_empty() and (top_hit["normal"] as Vector3).y >= 0.72:
			var top_y := (top_hit["position"] as Vector3).y
			if (top_y - pre_pos.y) <= step_h + 0.02:
				ledge_walkable = true
	if not ledge_walkable:
		return 0.0

	var final_pos := over_ledge_pos + down_result.get_travel()
	var rise := final_pos.y - pre_pos.y
	if rise <= 0.01 or rise > step_h + 0.02:
		return 0.0

	# Commit step-up position, settle floor state, and preserve horizontal momentum
	global_position = final_pos
	velocity = Vector3(0.0, -0.05, 0.0)
	move_and_slide()
	velocity = Vector3(pre_vel.x, 0.0, pre_vel.z)
	return rise


func _tick_faction_shout(delta: float) -> void:
	if not is_alive or not NetworkManager.is_host():
		return
	_shout_timer -= delta
	if _shout_timer > 0.0:
		return
	_shout_timer = randf_range(11.0, 23.0)
	try_faction_shout()


func try_faction_shout(force: bool = false) -> bool:
	if not is_alive:
		return false
	var now_sec := float(Time.get_ticks_msec()) * 0.001
	if not force and (now_sec - _last_global_shout_sec) < 2.2:
		return false
	_last_global_shout_sec = now_sec
	var shout := AudioSynth.get_random_faction_shout(team)
	var key := str(shout["key"])
	var txt := str(shout["text"])
	play_shout_fx(key, txt)
	shouted.emit(self, key, txt)
	return true


func play_shout_fx(sound_key: String, phrase_text: String) -> void:
	if not is_alive:
		return
	if is_human:
		AudioSynth.play_2d(sound_key, -2.5, 0.04)
		status_message.emit("\"%s\"" % phrase_text)
	else:
		AudioSynth.play_3d(sound_key, get_eye_position(), -1.5, 44.0, 0.06)
		if visuals != null:
			visuals.show_shout_callout(phrase_text, GameConfig.team_color(team))


# ============================================================================
# WEAPON & CONSUMABLE INVENTORY
# ============================================================================

func get_active_weapon_id() -> GameConfig.WeaponId:
	if using_primary and has_primary:
		return primary_weapon_id
	return melee_weapon_id


func get_active_weapon_data() -> WeaponData:
	return GameState.get_weapon(get_active_weapon_id())


func get_primary_total_ammo() -> int:
	if not has_primary:
		return 0
	return primary_mag_ammo + primary_reserve_ammo


func get_death_drop_info() -> Dictionary:
	## Returns the firearm & remaining ammo to drop when this combatant dies.
	if has_primary and get_primary_total_ammo() > 0:
		var w_data := GameState.get_weapon(primary_weapon_id)
		if not w_data.is_melee:
			return {
				"has_drop": true,
				"weapon_id": primary_weapon_id,
				"ammo": get_primary_total_ammo(),
			}
	return {"has_drop": false}


func get_eye_position() -> Vector3:
	var h := GameConfig.CROUCH_EYE_HEIGHT if is_crouching else GameConfig.STAND_EYE_HEIGHT
	return global_position + Vector3(0.0, h, 0.0)


func is_enemy_of(other: Combatant) -> bool:
	if other == null or other == self:
		return false
	if match_mode == GameConfig.GameMode.FREE_FOR_ALL:
		return true
	return other.team != team


func try_pickup_weapon(weapon_id: GameConfig.WeaponId, force_swap: bool = false, ammo_override: int = -1) -> bool:
	if not is_alive:
		return false
	var w_data := GameState.get_weapon(weapon_id)
	if w_data.is_melee:
		return false

	var incoming_ammo := ammo_override if ammo_override > 0 else GameState.get_scaled_pickup_ammo(w_data)
	var max_ammo := GameState.get_scaled_max_ammo(w_data)

	# Touching a weapon drop of the same firearm adds ammo up to the weapon's cap.
	if has_primary and get_primary_total_ammo() > 0 and primary_weapon_id == weapon_id:
		var current_total := get_primary_total_ammo()
		if current_total >= max_ammo:
			if force_swap and is_human:
				status_message.emit("%s ammo full (%d/%d)" % [w_data.display_name, current_total, max_ammo])
			return false
		var space := max_ammo - current_total
		var added := mini(incoming_ammo, space)
		primary_reserve_ammo += added
		var new_total := get_primary_total_ammo()
		if is_human:
			AudioSynth.play_2d("pickup", -2.5)
		if new_total >= max_ammo:
			status_message.emit("+%d %s ammo (MAX %d/%d)" % [added, w_data.short_name, new_total, max_ammo])
		else:
			status_message.emit("+%d %s ammo (%d/%d)" % [added, w_data.short_name, new_total, max_ammo])
		inventory_changed.emit()
		return true

	# Players can only hold ONE picked-up firearm at a time.
	if has_primary and get_primary_total_ammo() > 0 and not force_swap:
		return false

	cancel_consumable()
	is_reloading = false
	has_primary = true
	primary_weapon_id = weapon_id
	var total_ammo := mini(incoming_ammo, max_ammo)
	primary_mag_ammo = mini(w_data.mag_size, total_ammo)
	primary_reserve_ammo = maxi(0, total_ammo - primary_mag_ammo)
	using_primary = true
	fire_cooldown = 0.20

	if visuals != null:
		visuals.set_held_weapon(primary_weapon_id)
	if is_human:
		AudioSynth.play_2d("pickup", -2.0)
	status_message.emit("Picked up %s (%d ammo)" % [w_data.display_name, total_ammo])
	_on_weapon_visual_changed()
	inventory_changed.emit()
	return true


func try_pickup_consumable(consumable_id: GameConfig.ConsumableId, force_swap: bool = false) -> bool:
	if not is_alive:
		return false
	# Player can only carry ONE consumable at a time (either Cigarette OR Vodka)
	if has_consumable:
		if not force_swap or held_consumable_id == consumable_id:
			return false
		cancel_consumable()

	has_consumable = true
	held_consumable_id = consumable_id
	var c_data := GameState.get_consumable(consumable_id)

	if is_human:
		AudioSynth.play_2d("pickup", -3.0)
	status_message.emit("Picked up %s" % c_data.display_name)
	inventory_changed.emit()
	return true


func select_melee() -> void:
	if not is_alive:
		return
	cancel_consumable()
	is_reloading = false
	using_primary = false
	if visuals != null:
		visuals.set_held_weapon(melee_weapon_id)
	_on_weapon_visual_changed()
	inventory_changed.emit()


func select_primary() -> void:
	if not is_alive or not has_primary or get_primary_total_ammo() <= 0:
		return
	cancel_consumable()
	using_primary = true
	if visuals != null:
		visuals.set_held_weapon(primary_weapon_id)
	_on_weapon_visual_changed()
	inventory_changed.emit()


func start_reload() -> void:
	if not is_alive or is_reloading or is_consuming:
		return
	if not using_primary or not has_primary:
		return
	var w_data := get_active_weapon_data()
	if primary_mag_ammo >= w_data.mag_size or primary_reserve_ammo <= 0:
		return
	is_reloading = true
	reload_timer = w_data.reload_time
	var rel_key := AudioSynth.get_reload_sound_key(primary_weapon_id)
	if is_human:
		AudioSynth.play_2d(rel_key, -2.0, 0.03)
	else:
		AudioSynth.play_3d(rel_key, get_eye_position(), -3.0, 24.0, 0.04)
	_on_reload_state_changed(true)
	inventory_changed.emit()


func _finish_reload() -> void:
	is_reloading = false
	if has_primary:
		var w_data := GameState.get_weapon(primary_weapon_id)
		var needed := w_data.mag_size - primary_mag_ammo
		var loaded := mini(needed, primary_reserve_ammo)
		primary_mag_ammo += loaded
		primary_reserve_ammo -= loaded
	_on_reload_state_changed(false)
	inventory_changed.emit()


func start_held_consumable() -> bool:
	if not is_alive or is_consuming or not has_consumable:
		return false
	if health >= max_health:
		if is_human:
			status_message.emit("Health is already full!")
		return false

	var c_data := GameState.get_consumable(held_consumable_id)
	is_reloading = false
	_on_reload_state_changed(false)
	is_consuming = true
	consuming_id = held_consumable_id
	consume_duration = c_data.use_duration
	consume_timer = 0.0
	_consume_sound_timer = 0.15

	if visuals != null:
		visuals.set_held_consumable(consuming_id)
	if is_human:
		AudioSynth.play_2d(c_data.sound_key, -2.0)
	else:
		AudioSynth.play_3d(c_data.sound_key, global_position, -4.0, 22.0)

	_on_consumable_started(consuming_id)
	inventory_changed.emit()
	return true


func cancel_consumable() -> void:
	if not is_consuming:
		return
	is_consuming = false
	consume_timer = 0.0
	if visuals != null:
		visuals.set_held_weapon(get_active_weapon_id())
	_on_weapon_visual_changed()
	inventory_changed.emit()


func _tick_consumable(delta: float) -> void:
	consume_timer += delta
	_consume_sound_timer -= delta
	if _consume_sound_timer <= 0.0:
		_consume_sound_timer = 1.1
		if consuming_id == GameConfig.ConsumableId.VODKA:
			if is_human:
				AudioSynth.play_2d("vodka", -3.0)
			else:
				AudioSynth.play_3d("vodka", global_position, -5.0, 20.0)
		else:
			TracerEffect.spawn_smoke(get_tree().current_scene, get_eye_position() + (-global_transform.basis.z * 0.4))

	if consume_timer >= consume_duration:
		var c_data := GameState.get_consumable(consuming_id)
		if consuming_id == GameConfig.ConsumableId.CIGARETTE:
			TracerEffect.spawn_smoke(get_tree().current_scene, get_eye_position() + (-global_transform.basis.z * 0.45))
		has_consumable = false

		var heal_amt := max_health if consuming_id == GameConfig.ConsumableId.VODKA else c_data.heal_amount
		health = minf(max_health, health + heal_amt)
		is_consuming = false
		consume_timer = 0.0

		if visuals != null:
			visuals.set_held_weapon(get_active_weapon_id())
		if is_human:
			AudioSynth.play_2d("pickup", -5.0)
			status_message.emit("%s restored HP to %d" % [c_data.display_name, int(health)])
		_on_weapon_visual_changed()
		inventory_changed.emit()


func get_consumable_progress() -> float:
	if not is_consuming or consume_duration <= 0.0:
		return 0.0
	return clampf(consume_timer / consume_duration, 0.0, 1.0)


func get_move_speed_multiplier() -> float:
	if is_consuming:
		return GameState.get_consumable(consuming_id).move_speed_multiplier
	return 1.0


func serialize_snapshot() -> Dictionary:
	return {
		"id": combatant_id,
		"team": int(team),
		"var": variant_index,
		"pos": global_position,
		"yaw": rotation.y,
		"alive": is_alive,
		"hp": health,
		"kills": kills,
		"deaths": deaths,
		"crouch": is_crouching,
		"respawn": respawn_timer,
		"wpn": int(get_active_weapon_id()),
		"has_pri": has_primary,
		"pri_wpn": int(primary_weapon_id),
		"mag": primary_mag_ammo,
		"res": primary_reserve_ammo,
		"use_pri": using_primary,
		"reload": is_reloading,
		"has_cons": has_consumable,
		"held_cons": int(held_consumable_id),
		"consuming": is_consuming,
		"cons_id": int(consuming_id),
		"cons_prog": get_consumable_progress(),
	}


# ============================================================================
# FIRING, MELEE & DAMAGE RESOLUTION
# ============================================================================

func try_fire(aim_origin: Vector3, aim_dir: Vector3, zoomed: bool = false) -> bool:
	if not is_alive or fire_cooldown > 0.0 or is_reloading:
		return false
	if is_consuming:
		cancel_consumable()
		return false

	var w_data := get_active_weapon_data()

	if not w_data.is_melee:
		if primary_mag_ammo <= 0:
			if primary_reserve_ammo > 0:
				start_reload()
			else:
				if is_human:
					AudioSynth.play_2d("empty_click", -4.0)
					status_message.emit("Out of ammo! Switching to melee.")
				has_primary = false
				select_melee()
			return false
		primary_mag_ammo -= 1

	fire_cooldown = w_data.fire_interval

	# Audio
	if is_human:
		AudioSynth.play_2d(w_data.sound_key, -2.0 if not w_data.is_melee else -4.0)
	else:
		AudioSynth.play_3d(w_data.sound_key, get_eye_position(), -2.0, 56.0)

	_on_weapon_fired(w_data)

	if w_data.is_melee:
		_perform_melee_attack(aim_origin, aim_dir, w_data)
	else:
		var spread_mult := 0.45 if zoomed else 1.0
		_perform_firearm_attack(aim_origin, aim_dir, w_data, spread_mult)
		if primary_mag_ammo <= 0:
			if primary_reserve_ammo > 0:
				start_reload()
			else:
				has_primary = false
				using_primary = false
				if visuals != null:
					visuals.set_held_weapon(melee_weapon_id)
				_on_weapon_visual_changed()
				if is_human:
					status_message.emit("%s empty - back to %s" % [w_data.short_name, GameState.get_weapon(melee_weapon_id).display_name])
		elif w_data.id == GameConfig.WeaponId.MOSIN and not is_human:
			# Play 3D Mosin bolt rechamber click for bots/remote shooters
			var bolt_pos := get_eye_position()
			var tree := get_tree()
			if tree != null:
				tree.create_timer(0.24).timeout.connect(func() -> void:
					if is_instance_valid(self) and is_alive:
						AudioSynth.play_3d("mosin_bolt", global_position + Vector3(0.0, 1.4, 0.0), -3.5, 28.0, 0.04)
					else:
						AudioSynth.play_3d("mosin_bolt", bolt_pos, -6.0, 18.0, 0.04)
				)

	inventory_changed.emit()
	return true


func _perform_melee_attack(aim_origin: Vector3, aim_dir: Vector3, w_data: WeaponData) -> void:
	var space_state := get_world_3d().direct_space_state
	var hit_target: Combatant = null
	var hit_pos := aim_origin + aim_dir * w_data.max_range

	var offsets: Array[float] = [0.0, -5.0, 5.0]
	for deg_off: float in offsets:
		var dir := aim_dir.rotated(Vector3.UP, deg_to_rad(deg_off)).normalized()
		var query := PhysicsRayQueryParameters3D.create(
			aim_origin,
			aim_origin + dir * w_data.max_range,
			GameConfig.LAYER_WORLD | GameConfig.LAYER_COMBATANT,
			[get_rid()]
		)
		var result := space_state.intersect_ray(query)
		if result.is_empty():
			continue
		var col: Object = result["collider"]
		if col is Combatant and is_enemy_of(col as Combatant):
			hit_target = col as Combatant
			hit_pos = result["position"]
			break

	if hit_target != null:
		var head_thresh := 0.96 if hit_target.is_crouching else 1.34
		var is_head := hit_pos.y >= hit_target.global_position.y + head_thresh
		var dmg := w_data.damage * (w_data.headshot_multiplier if is_head else 1.0)
		AudioSynth.play_3d(AudioSynth.get_melee_hit_sound_key(w_data.id), hit_pos, -1.0, 24.0)
		TracerEffect.spawn_impact(get_tree().current_scene, hit_pos, true)
		var killed := hit_target.take_damage(dmg, self, w_data.short_name, is_head)
		hit_confirmed.emit(hit_target, is_head, killed)
		shot_visualized.emit(self, w_data.id, aim_origin, PackedVector3Array([hit_pos]), PackedByteArray([1]))
	else:
		shot_visualized.emit(self, w_data.id, aim_origin, PackedVector3Array(), PackedByteArray())


func _perform_firearm_attack(aim_origin: Vector3, aim_dir: Vector3, w_data: WeaponData, spread_mult: float = 1.0) -> void:
	var space_state := get_world_3d().direct_space_state
	var any_hit_target: Combatant = null
	var any_headshot := false
	var any_kill := false

	var right_vec := aim_dir.cross(Vector3.UP)
	if right_vec.length_squared() < 0.001:
		right_vec = Vector3.RIGHT
	else:
		right_vec = right_vec.normalized()
	var up_vec := right_vec.cross(aim_dir).normalized()
	var tracer_start := aim_origin + right_vec * 0.16 - up_vec * 0.10 + aim_dir * 0.45

	var hit_points := PackedVector3Array()
	var flesh_flags := PackedByteArray()

	for _p in range(w_data.pellets):
		var spread_rad := deg_to_rad(w_data.spread_deg * spread_mult)
		var sx := randf_range(-spread_rad, spread_rad)
		var sy := randf_range(-spread_rad, spread_rad)
		var pellet_dir := (aim_dir + right_vec * sx + up_vec * sy).normalized()
		var end_pos := aim_origin + pellet_dir * w_data.max_range

		var query := PhysicsRayQueryParameters3D.create(
			aim_origin,
			end_pos,
			GameConfig.LAYER_WORLD | GameConfig.LAYER_COMBATANT,
			[get_rid()]
		)
		var result := space_state.intersect_ray(query)
		var hit_pos := end_pos
		var is_flesh_byte := 0

		if not result.is_empty():
			hit_pos = result["position"]
			var col: Object = result["collider"]
			if col is Combatant:
				var victim := col as Combatant
				if is_enemy_of(victim) and victim.is_alive:
					var head_thresh := 0.96 if victim.is_crouching else 1.34
					var is_head := hit_pos.y >= victim.global_position.y + head_thresh
					var dmg := w_data.damage * (w_data.headshot_multiplier if is_head else 1.0)
					var killed := victim.take_damage(dmg, self, w_data.short_name, is_head)
					any_hit_target = victim
					any_headshot = any_headshot or is_head
					any_kill = any_kill or killed
					is_flesh_byte = 1
					TracerEffect.spawn_impact(get_tree().current_scene, hit_pos, true)
			else:
				TracerEffect.spawn_impact(get_tree().current_scene, hit_pos, false)

		hit_points.append(hit_pos)
		flesh_flags.append(is_flesh_byte)
		TracerEffect.spawn_tracer(get_tree().current_scene, tracer_start, hit_pos, w_data.tracer_color)

	shot_visualized.emit(self, w_data.id, tracer_start, hit_points, flesh_flags)

	if any_hit_target != null:
		hit_confirmed.emit(any_hit_target, any_headshot, any_kill)


func take_damage(amount: float, attacker: Combatant, weapon_name: String, is_headshot: bool) -> bool:
	if not is_alive:
		return false

	health = maxf(0.0, health - amount)
	if visuals != null:
		visuals.trigger_hit_flash()

	var hurt_key := AudioSynth.get_random_hurt_sound_key(team)
	if is_human:
		AudioSynth.play_2d(hurt_key, -2.0, 0.05)
	else:
		AudioSynth.play_3d(hurt_key, get_eye_position(), -3.0, 26.0, 0.06)

	damaged.emit(self, attacker, amount, is_headshot)

	if health <= 0.0:
		_die(attacker, weapon_name, is_headshot)
		return true
	return false


func _die(killer: Combatant, weapon_name: String, is_headshot: bool) -> void:
	is_alive = false
	is_reloading = false
	is_consuming = false
	deaths += 1
	var death_key := AudioSynth.get_random_death_sound_key(team)
	if is_human:
		AudioSynth.play_2d(death_key, -1.0, 0.04)
	else:
		AudioSynth.play_3d(death_key, get_eye_position(), -1.0, 38.0, 0.06)
	collision_layer = 0
	if collision_shape != null:
		collision_shape.disabled = true
	if visuals != null:
		visuals.visible = true
		visuals.set_dead_pose(true)
	_on_died()
	died.emit(self, killer, weapon_name, is_headshot)


# Virtual hooks overridden by PlayerController
func _on_weapon_visual_changed() -> void:
	pass

func _on_weapon_fired(_w_data: WeaponData) -> void:
	pass

func _on_reload_state_changed(_reloading: bool) -> void:
	pass

func _on_consumable_started(_consumable_id: GameConfig.ConsumableId) -> void:
	pass

func _on_died() -> void:
	pass
