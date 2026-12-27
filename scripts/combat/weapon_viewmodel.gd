class_name WeaponViewmodel
extends Node3D
## First-person PS2-style weapon & consumable viewmodel controller.
## Features articulated moving gun parts:
##   - Mosin-Nagant: full 4-phase bolt-action rechambering between shots + bolt reload
##   - M9 Beretta: reciprocating slide blowback + drop/insert magazine reload
##   - AK-47: reciprocating charging handle + rock-and-lock banana mag reload
##   - Sawed-Off Shotgun: hinged break-action barrel opening + twin shell ejection reload
##   - Spinning low-poly brass/shotgun shell casing ejection & snappy equip draw arcs.

var _item_root: Node3D
var _muzzle_flash: MeshInstance3D
var _muzzle_light: OmniLight3D
var _current_weapon_id: GameConfig.WeaponId = GameConfig.WeaponId.BUTTERFLY_KNIFE
var _showing_consumable: bool = false
var _current_consumable_id: GameConfig.ConsumableId = GameConfig.ConsumableId.CIGARETTE

# Articulated weapon sub-part references (resolved on mesh rebuild)
var _bolt_pivot: Node3D = null        # Mosin bolt handle + body
var _bolt_base_z: float = -0.04
var _slide_node: Node3D = null        # M9 slide
var _carrier_node: Node3D = null      # AK-47 charging handle / bolt carrier
var _mag_pivot: Node3D = null         # M9 or AK-47 detachable magazine
var _barrel_pivot: Node3D = null      # Sawed-Off break-action hinged barrels
var _shells_node: Node3D = null       # Sawed-Off chambered shells

# Procedural animation state
var _base_pos: Vector3 = Vector3(0.24, -0.24, -0.44)
var _recoil_offset: Vector3 = Vector3.ZERO
var _recoil_rot: Vector3 = Vector3.ZERO
var _sway_offset: Vector2 = Vector2.ZERO
var _bob_time: float = 0.0
var _melee_anim: float = 0.0
var _draw_anim: float = 0.0
var _flash_timer: float = 0.0
var _use_progress: float = 0.0
var _zoom_factor: float = 0.0

# Mechanical cycle timers
var _slide_kick: float = 0.0          # M9 slide / AK bolt carrier blowback
var _bolt_cycle_active: bool = false  # Mosin between-shot rechamber cycle
var _bolt_cycle_t: float = 0.0        # 0.0 .. 1.0 progress
var _bolt_cycle_dur: float = 0.82
var _bolt_ejected_shell: bool = false
var _bolt_sound_played: bool = false

# Reload animation tracking
var _is_reloading: bool = false
var _reload_elapsed: float = 0.0
var _reload_duration: float = 1.5
var _reload_ejected_shells: bool = false


func _ready() -> void:
	_item_root = Node3D.new()
	_item_root.name = "ItemRoot"
	add_child(_item_root)

	# Muzzle flash (unshaded yellow-orange star/box)
	_muzzle_flash = MeshInstance3D.new()
	var flash_mesh := BoxMesh.new()
	flash_mesh.size = Vector3(0.11, 0.11, 0.14)
	_muzzle_flash.mesh = flash_mesh
	var flash_mat := StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.albedo_color = Color(1.0, 0.85, 0.35)
	_muzzle_flash.material_override = flash_mat
	_muzzle_flash.visible = false
	_item_root.add_child(_muzzle_flash)

	_muzzle_light = OmniLight3D.new()
	_muzzle_light.light_color = Color(1.0, 0.78, 0.35)
	_muzzle_light.light_energy = 2.8
	_muzzle_light.omni_range = 7.0
	_muzzle_light.visible = false
	_item_root.add_child(_muzzle_light)

	show_weapon(_current_weapon_id)


func show_weapon(weapon_id: GameConfig.WeaponId) -> void:
	var changed := _showing_consumable or _current_weapon_id != weapon_id
	_showing_consumable = false
	_current_weapon_id = weapon_id
	_bolt_cycle_active = false
	_slide_kick = 0.0
	if changed:
		_draw_anim = 1.0
	_rebuild_mesh()


func show_consumable(consumable_id: GameConfig.ConsumableId) -> void:
	_showing_consumable = true
	_current_consumable_id = consumable_id
	_use_progress = 0.0
	_bolt_cycle_active = false
	_draw_anim = 0.75
	_rebuild_mesh()


func set_reloading(reloading: bool) -> void:
	if reloading and not _is_reloading:
		_reload_elapsed = 0.0
		_reload_ejected_shells = false
		_bolt_cycle_active = false
		var w_data := GameState.get_weapon(_current_weapon_id)
		_reload_duration = maxf(0.4, w_data.reload_time)
	_is_reloading = reloading
	if not reloading:
		_reset_mechanical_parts()


func set_use_progress(progress: float) -> void:
	_use_progress = clampf(progress, 0.0, 1.0)


func set_zoom_factor(zoom_t: float) -> void:
	_zoom_factor = clampf(zoom_t, 0.0, 1.0)


func _get_ads_pos() -> Vector3:
	match _current_weapon_id:
		GameConfig.WeaponId.M9_BERETTA:
			return Vector3(0.0, -0.095, -0.34)
		GameConfig.WeaponId.MP38:
			return Vector3(0.0, -0.108, -0.35)
		GameConfig.WeaponId.AK47:
			return Vector3(0.0, -0.115, -0.36)
		GameConfig.WeaponId.SAWED_OFF:
			return Vector3(0.0, -0.095, -0.36)
		GameConfig.WeaponId.MOSIN:
			return Vector3(0.0, -0.125, -0.38)
		_:
			# Tuck melee slightly down-right while focus-zooming so view stays clear
			return Vector3(0.28, -0.30, -0.44)


func add_mouse_sway(delta_mouse: Vector2) -> void:
	_sway_offset.x = clampf(_sway_offset.x - delta_mouse.x * 0.0008, -0.05, 0.05)
	_sway_offset.y = clampf(_sway_offset.y + delta_mouse.y * 0.0008, -0.04, 0.04)


func trigger_fire(weapon_data: WeaponData) -> void:
	if weapon_data.is_melee:
		_melee_anim = 1.0
		return

	_recoil_offset.z += weapon_data.recoil_kick
	_recoil_offset.y += weapon_data.recoil_kick * 0.28
	_recoil_rot.x += deg_to_rad(weapon_data.recoil_pitch * 4.0)
	_recoil_rot.z += randf_range(-0.08, 0.08)
	_flash_timer = 0.048
	_muzzle_flash.visible = true
	_muzzle_flash.rotation.z = randf_range(0.0, TAU)
	_muzzle_light.visible = true

	match weapon_data.id:
		GameConfig.WeaponId.M9_BERETTA:
			_slide_kick = 1.0
			_spawn_shell_casing(Vector3(0.03, 0.06, -0.06), false)
		GameConfig.WeaponId.MP38:
			_slide_kick = 1.0
			_spawn_shell_casing(Vector3(0.035, 0.06, -0.05), false)
		GameConfig.WeaponId.AK47:
			_slide_kick = 1.0
			_spawn_shell_casing(Vector3(0.04, 0.06, -0.04), false)
		GameConfig.WeaponId.MOSIN:
			# Begin full 4-phase bolt-action rechambering animation!
			_bolt_cycle_active = true
			_bolt_cycle_t = 0.0
			_bolt_cycle_dur = maxf(0.55, weapon_data.fire_interval - 0.16)
			_bolt_ejected_shell = false
			_bolt_sound_played = false


func update_motion(delta: float, move_speed_ratio: float, on_floor: bool) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_muzzle_flash.visible = false
			_muzzle_light.visible = false

	# Smooth recovery of recoil, slide blowback, draw arc & sway
	_recoil_offset = _recoil_offset.lerp(Vector3.ZERO, minf(1.0, delta * 13.0))
	_recoil_rot = _recoil_rot.lerp(Vector3.ZERO, minf(1.0, delta * 11.5))
	_sway_offset = _sway_offset.lerp(Vector2.ZERO, minf(1.0, delta * 10.0))
	_slide_kick = maxf(0.0, _slide_kick - delta * 14.0)
	_draw_anim = maxf(0.0, _draw_anim - delta * 3.6)

	if on_floor and move_speed_ratio > 0.08:
		_bob_time += delta * (7.5 + move_speed_ratio * 4.5)
	else:
		_bob_time += delta * 1.4

	var effective_zoom := 0.0 if (_is_reloading or _showing_consumable or _bolt_cycle_active or _draw_anim > 0.25) else _zoom_factor
	var sway_bob_scale := lerpf(1.0, 0.22, effective_zoom)
	var recoil_vis_scale := lerpf(1.0, 0.55, effective_zoom)

	var bob_amp := (0.014 * move_speed_ratio if on_floor else 0.003) * sway_bob_scale
	var bob_vec := Vector3(
		cos(_bob_time) * bob_amp,
		absf(sin(_bob_time)) * bob_amp * 1.2,
		0.0
	)

	var rest_pos := _base_pos.lerp(_get_ads_pos(), effective_zoom)
	var target_pos := rest_pos + bob_vec + _recoil_offset * recoil_vis_scale + Vector3(_sway_offset.x, _sway_offset.y, 0.0) * sway_bob_scale
	var target_rot := _recoil_rot * recoil_vis_scale

	# Equip / draw swing-up animation
	if _draw_anim > 0.0:
		var d_ease := _draw_anim * _draw_anim
		target_pos += Vector3(0.04 * d_ease, -0.22 * d_ease, 0.08 * d_ease)
		target_rot += Vector3(-0.75 * d_ease, 0.25 * d_ease, -0.35 * d_ease)
		if _current_weapon_id == GameConfig.WeaponId.BUTTERFLY_KNIFE and not _showing_consumable:
			target_rot.z += sin(_draw_anim * PI * 2.0) * 0.95

	# Melee slash / baton whack arc
	if _melee_anim > 0.0:
		_melee_anim = maxf(0.0, _melee_anim - delta * 3.4)
		var swing := sin(_melee_anim * PI)
		if _current_weapon_id == GameConfig.WeaponId.POLICE_BATON:
			target_pos += Vector3(-0.18 * swing, -0.02 * swing, -0.22 * swing)
			target_rot += Vector3(-0.95 * swing, 0.45 * swing, 0.65 * swing)
		else:
			target_pos += Vector3(-0.24 * swing, -0.06 * swing, -0.20 * swing)
			target_rot += Vector3(-0.55 * swing, 0.92 * swing, 0.62 * swing)

	# Reset per-part offsets before applying active mechanical animations
	_apply_blowback_parts()

	# Mosin-Nagant between-shot bolt rechambering animation!
	if _bolt_cycle_active and not _is_reloading and not _showing_consumable and _current_weapon_id == GameConfig.WeaponId.MOSIN:
		var bolt_xform := _tick_mosin_bolt_cycle(delta)
		target_pos += bolt_xform["pos"]
		target_rot += bolt_xform["rot"]

	# Multi-stage weapon-specific reload animations!
	if _is_reloading and not _showing_consumable:
		_reload_elapsed += delta
		var p := clampf(_reload_elapsed / _reload_duration, 0.0, 1.0)
		var rel_xform := _animate_weapon_reload(p)
		target_pos += rel_xform["pos"]
		target_rot += rel_xform["rot"]

	# Consumable usage animation
	if _showing_consumable:
		if _current_consumable_id == GameConfig.ConsumableId.CIGARETTE:
			var drag := sin(_use_progress * PI)
			target_pos = Vector3(0.14 - 0.10 * drag, -0.20 + 0.07 * drag, -0.34 + 0.08 * drag)
			target_rot = Vector3(0.15 * drag, 0.35 * drag, 0.12)
		else:
			var glug := sin(_use_progress * PI * 9.0) * 0.04
			var tilt := clampf(_use_progress * 3.0, 0.0, 1.0)
			target_pos = Vector3(0.16 - 0.14 * tilt, -0.22 + 0.11 * tilt + glug, -0.36 + 0.07 * tilt)
			target_rot = Vector3(1.15 * tilt, 0.2 * tilt, 0.35 * tilt)

	_item_root.position = _item_root.position.lerp(target_pos, minf(1.0, delta * 24.0))
	_item_root.rotation = _item_root.rotation.lerp(target_rot, minf(1.0, delta * 24.0))


func _apply_blowback_parts() -> void:
	if _slide_node != null and is_instance_valid(_slide_node) and not _is_reloading:
		_slide_node.position.z = _slide_kick * 0.058
	if _carrier_node != null and is_instance_valid(_carrier_node) and not _is_reloading:
		_carrier_node.position.z = _slide_kick * 0.068


func _reset_mechanical_parts() -> void:
	if _bolt_pivot != null and is_instance_valid(_bolt_pivot):
		_bolt_pivot.position.z = _bolt_base_z
		_bolt_pivot.rotation.z = 0.0
	if _slide_node != null and is_instance_valid(_slide_node):
		_slide_node.position.z = 0.0
	if _carrier_node != null and is_instance_valid(_carrier_node):
		_carrier_node.position.z = 0.0
	if _mag_pivot != null and is_instance_valid(_mag_pivot):
		_mag_pivot.position = Vector3.ZERO
		_mag_pivot.rotation = Vector3.ZERO
	if _barrel_pivot != null and is_instance_valid(_barrel_pivot):
		_barrel_pivot.rotation = Vector3.ZERO
	if _shells_node != null and is_instance_valid(_shells_node):
		_shells_node.visible = true
		_shells_node.position.z = 0.0


func _tick_mosin_bolt_cycle(delta: float) -> Dictionary:
	## 4-phase bolt-action rechamber sequence after firing a Mosin shot:
	##   0.00..0.14: recoil settle
	##   0.14..0.34: unlock & lift bolt handle UP (+68 deg)
	##   0.34..0.58: pull bolt BACK (+0.105m) & eject brass casing
	##   0.58..0.80: slam bolt FORWARD chambering next round
	##   0.80..1.00: lock bolt handle DOWN (0 deg) & settle rifle
	_bolt_cycle_t += delta / _bolt_cycle_dur
	if _bolt_cycle_t >= 1.0:
		_bolt_cycle_active = false
		_reset_mechanical_parts()
		return {"pos": Vector3.ZERO, "rot": Vector3.ZERO}

	var t := _bolt_cycle_t
	var lift := 0.0       # 0..1 bolt handle angle
	var pull := 0.0       # 0..1 bolt slide-back travel
	var cant := 0.0       # 0..1 rifle roll/cant so bolt is showcased clearly
	var nudge_z := 0.0    # Subtle rifle push/pull reaction to working the bolt

	if t < 0.14:
		cant = t / 0.14
	elif t < 0.34:
		cant = 1.0
		lift = (t - 0.14) / 0.20
		if not _bolt_sound_played:
			_bolt_sound_played = true
			AudioSynth.play_2d("mosin_bolt", -3.0, 0.03)
	elif t < 0.58:
		cant = 1.0
		lift = 1.0
		pull = (t - 0.34) / 0.24
		nudge_z = 0.035 * pull
		if pull >= 0.65 and not _bolt_ejected_shell:
			_bolt_ejected_shell = true
			_spawn_shell_casing(Vector3(0.03, 0.09, -0.02), false)
	elif t < 0.80:
		cant = 1.0
		lift = 1.0
		pull = 1.0 - (t - 0.58) / 0.22
		nudge_z = -0.025 * (1.0 - pull)
	else:
		var fin := (t - 0.80) / 0.20
		lift = 1.0 - fin
		cant = 1.0 - fin

	if _bolt_pivot != null and is_instance_valid(_bolt_pivot):
		_bolt_pivot.rotation.z = deg_to_rad(68.0) * lift
		_bolt_pivot.position.z = _bolt_base_z + 0.105 * pull

	return {
		"pos": Vector3(-0.045 * cant, -0.035 * cant, 0.055 * cant + nudge_z),
		"rot": Vector3(0.14 * cant, 0.22 * cant, 0.34 * cant),
	}


func _animate_weapon_reload(p: float) -> Dictionary:
	var pos := Vector3.ZERO
	var rot := Vector3.ZERO

	match _current_weapon_id:
		GameConfig.WeaponId.M9_BERETTA:
			var tilt := sin(clampf(p * 1.15, 0.0, 1.0) * PI)
			pos = Vector3(-0.03 * tilt, -0.06 * tilt, 0.03 * tilt)
			rot = Vector3(0.18 * tilt, 0.28 * tilt, 0.45 * tilt)
			if _mag_pivot != null and is_instance_valid(_mag_pivot):
				if p < 0.18:
					_mag_pivot.position.y = 0.0
				elif p < 0.46:
					var drop := (p - 0.18) / 0.28
					_mag_pivot.position.y = -0.22 * drop
				elif p < 0.74:
					var ins := (p - 0.46) / 0.28
					_mag_pivot.position.y = -0.22 * (1.0 - ins)
				else:
					_mag_pivot.position.y = 0.0
			if _slide_node != null and is_instance_valid(_slide_node):
				if p >= 0.78 and p <= 0.94:
					var rack := sin(((p - 0.78) / 0.16) * PI)
					_slide_node.position.z = 0.062 * rack
					pos.z += 0.025 * rack
				else:
					_slide_node.position.z = 0.0

		GameConfig.WeaponId.MP38:
			# Straight vertical 32-round stick mag drop & insert + left-side bolt pull
			var cant := sin(clampf(p * 1.08, 0.0, 1.0) * PI)
			pos = Vector3(-0.04 * cant, -0.07 * cant, 0.03 * cant)
			rot = Vector3(0.16 * cant, 0.26 * cant, 0.36 * cant)
			if _mag_pivot != null and is_instance_valid(_mag_pivot):
				if p < 0.14:
					_mag_pivot.position = Vector3.ZERO
				elif p < 0.44:
					var out_t := (p - 0.14) / 0.30
					_mag_pivot.position = Vector3(0.0, -0.28 * out_t, 0.0)
				elif p < 0.72:
					var in_t := (p - 0.44) / 0.28
					_mag_pivot.position = Vector3(0.0, -0.28 * (1.0 - in_t), 0.0)
				else:
					_mag_pivot.position = Vector3.ZERO
			if _carrier_node != null and is_instance_valid(_carrier_node):
				if p >= 0.76 and p <= 0.94:
					var rack := sin(((p - 0.76) / 0.18) * PI)
					_carrier_node.position.z = 0.078 * rack
					pos.z += 0.024 * rack
				else:
					_carrier_node.position.z = 0.0

		GameConfig.WeaponId.AK47:
			var cant := sin(clampf(p * 1.08, 0.0, 1.0) * PI)
			pos = Vector3(-0.05 * cant, -0.09 * cant, 0.04 * cant)
			rot = Vector3(0.22 * cant, 0.32 * cant, 0.42 * cant)
			if _mag_pivot != null and is_instance_valid(_mag_pivot):
				if p < 0.12:
					_mag_pivot.position = Vector3.ZERO
					_mag_pivot.rotation = Vector3.ZERO
				elif p < 0.42:
					var out_t := (p - 0.12) / 0.30
					_mag_pivot.position = Vector3(0.0, -0.26 * out_t, -0.06 * out_t)
					_mag_pivot.rotation.x = deg_to_rad(-28.0) * out_t
				elif p < 0.72:
					var in_t := (p - 0.42) / 0.30
					_mag_pivot.position = Vector3(0.0, -0.26 * (1.0 - in_t), -0.06 * (1.0 - in_t))
					_mag_pivot.rotation.x = deg_to_rad(-28.0) * (1.0 - in_t)
				else:
					_mag_pivot.position = Vector3.ZERO
					_mag_pivot.rotation = Vector3.ZERO
			if _carrier_node != null and is_instance_valid(_carrier_node):
				if p >= 0.76 and p <= 0.94:
					var rack := sin(((p - 0.76) / 0.18) * PI)
					_carrier_node.position.z = 0.082 * rack
					pos.z += 0.03 * rack
				else:
					_carrier_node.position.z = 0.0

		GameConfig.WeaponId.SAWED_OFF:
			# Iconic break-action hinge open -> eject 2 red shells -> insert fresh shells -> snap shut!
			var open_amt := 0.0
			if p < 0.18:
				open_amt = p / 0.18
			elif p < 0.78:
				open_amt = 1.0
			elif p < 0.92:
				open_amt = 1.0 - (p - 0.78) / 0.14
			else:
				open_amt = 0.0

			if p >= 0.20 and not _reload_ejected_shells:
				_reload_ejected_shells = true
				_spawn_shell_casing(Vector3(-0.02, 0.05, -0.02), true)
				_spawn_shell_casing(Vector3(0.02, 0.05, -0.02), true)

			if _barrel_pivot != null and is_instance_valid(_barrel_pivot):
				_barrel_pivot.rotation.x = deg_to_rad(-44.0) * open_amt

			if _shells_node != null and is_instance_valid(_shells_node):
				if p >= 0.22 and p < 0.44:
					_shells_node.visible = false
				elif p >= 0.44 and p < 0.72:
					var push := (p - 0.44) / 0.28
					_shells_node.visible = true
					_shells_node.position.z = 0.09 * (1.0 - push)
				else:
					_shells_node.visible = true
					_shells_node.position.z = 0.0

			var snap_kick := sin(((p - 0.84) / 0.16) * PI) if p > 0.84 else 0.0
			pos = Vector3(-0.04 * open_amt, -0.06 * open_amt + 0.03 * snap_kick, 0.05 * open_amt)
			rot = Vector3(-0.22 * open_amt + 0.20 * snap_kick, 0.22 * open_amt, 0.28 * open_amt)

		GameConfig.WeaponId.MOSIN:
			# Open bolt -> load rounds into open breech -> slam bolt forward & lock down
			var cant := sin(clampf(p * 1.06, 0.0, 1.0) * PI)
			var lift := 0.0
			var pull := 0.0
			var feed_bob := 0.0
			if p < 0.12:
				lift = p / 0.12
			elif p < 0.24:
				lift = 1.0
				pull = (p - 0.12) / 0.12
			elif p < 0.76:
				lift = 1.0
				pull = 1.0
				feed_bob = sin((p - 0.24) * PI * 6.0) * 0.022
			elif p < 0.88:
				lift = 1.0
				pull = 1.0 - (p - 0.76) / 0.12
			else:
				lift = 1.0 - (p - 0.88) / 0.12

			if _bolt_pivot != null and is_instance_valid(_bolt_pivot):
				_bolt_pivot.rotation.z = deg_to_rad(68.0) * lift
				_bolt_pivot.position.z = _bolt_base_z + 0.105 * pull

			pos = Vector3(-0.05 * cant, -0.05 * cant + feed_bob, 0.06 * cant)
			rot = Vector3(0.18 * cant, 0.28 * cant, 0.42 * cant)

		_:
			pos = Vector3(0.0, -0.15, 0.04)
			rot = Vector3(-0.45, 0.25, -0.35)

	return {"pos": pos, "rot": rot}


func _spawn_shell_casing(local_port: Vector3, is_shotgun_shell: bool) -> void:
	var scene_root := get_tree().current_scene if get_tree() != null else null
	if scene_root == null or _item_root == null:
		return

	var casing := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.011 if is_shotgun_shell else 0.0055
	cyl.bottom_radius = cyl.top_radius
	cyl.height = 0.052 if is_shotgun_shell else 0.032
	cyl.radial_segments = 6
	casing.mesh = cyl
	casing.material_override = TextureFactory.make_solid_material(
		Color(0.76, 0.16, 0.14) if is_shotgun_shell else Color(0.86, 0.70, 0.26),
		0.35,
		0.65
	)
	scene_root.add_child(casing)
	casing.global_transform = _item_root.global_transform
	casing.global_position = _item_root.to_global(local_port)

	var basis_g := _item_root.global_transform.basis
	var eject_vel: Vector3
	if is_shotgun_shell:
		eject_vel = (basis_g.z * randf_range(1.6, 2.3) + basis_g.y * randf_range(1.0, 1.6) + basis_g.x * randf_range(-0.4, 0.4))
	else:
		eject_vel = (basis_g.x * randf_range(1.8, 2.7) + basis_g.y * randf_range(1.1, 1.8) + basis_g.z * randf_range(0.1, 0.6))

	var spin := Vector3(randf_range(10.0, 18.0), randf_range(8.0, 15.0), randf_range(10.0, 18.0))
	var start_pos := casing.global_position
	var tw := casing.create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(casing):
			return
		casing.global_position = start_pos + eject_vel * t + Vector3(0.0, -4.8 * t * t, 0.0)
		casing.rotation = spin * t
	, 0.0, 0.45, 0.45)
	tw.tween_callback(casing.queue_free)


func _rebuild_mesh() -> void:
	_bolt_pivot = null
	_slide_node = null
	_carrier_node = null
	_mag_pivot = null
	_barrel_pivot = null
	_shells_node = null

	for child: Node in _item_root.get_children():
		if child != _muzzle_flash and child != _muzzle_light:
			child.queue_free()

	if _showing_consumable:
		var item_mesh := build_consumable_mesh(_current_consumable_id)
		_item_root.add_child(item_mesh)
		_muzzle_flash.visible = false
		_muzzle_light.visible = false
		return

	var wpn_mesh := build_weapon_mesh(_current_weapon_id)
	_item_root.add_child(wpn_mesh)

	# Bind articulated sub-parts for live mechanical animations
	_bolt_pivot = wpn_mesh.get_node_or_null("BoltPivot") as Node3D
	if _bolt_pivot != null:
		_bolt_base_z = _bolt_pivot.position.z
	_slide_node = wpn_mesh.get_node_or_null("Slide") as Node3D
	_carrier_node = wpn_mesh.get_node_or_null("BoltCarrier") as Node3D
	_mag_pivot = wpn_mesh.get_node_or_null("MagPivot") as Node3D
	_barrel_pivot = wpn_mesh.get_node_or_null("BarrelPivot") as Node3D
	if _barrel_pivot != null:
		_shells_node = _barrel_pivot.get_node_or_null("Shells") as Node3D

	# Position muzzle flash based on weapon length
	var muzzle_z := -0.45
	match _current_weapon_id:
		GameConfig.WeaponId.M9_BERETTA:
			muzzle_z = -0.26
		GameConfig.WeaponId.MP38:
			muzzle_z = -0.62
		GameConfig.WeaponId.AK47:
			muzzle_z = -0.68
		GameConfig.WeaponId.SAWED_OFF:
			muzzle_z = -0.44
		GameConfig.WeaponId.MOSIN:
			muzzle_z = -0.84
	_muzzle_flash.position = Vector3(0.0, 0.05, muzzle_z)
	_muzzle_light.position = Vector3(0.0, 0.06, muzzle_z - 0.05)


# ============================================================================
# STATIC LOW-POLY PS2 MESH BUILDERS (Reused for Viewmodel, Pickups, & Bots)
# ============================================================================

static func build_weapon_mesh(weapon_id: GameConfig.WeaponId) -> Node3D:
	var root := Node3D.new()
	root.name = "WeaponMesh"

	var dark_metal := TextureFactory.make_solid_material(Color(0.16, 0.17, 0.19), 0.45, 0.45)
	var silver_metal := TextureFactory.make_solid_material(Color(0.72, 0.75, 0.78), 0.35, 0.65)
	var wood_mat := TextureFactory.make_solid_material(Color(0.42, 0.24, 0.12), 0.78, 0.05)
	var grip_black := TextureFactory.make_solid_material(Color(0.10, 0.10, 0.12), 0.85, 0.05)
	var brass_mat := TextureFactory.make_solid_material(Color(0.78, 0.64, 0.24), 0.38, 0.55)
	var shell_red := TextureFactory.make_solid_material(Color(0.76, 0.16, 0.14), 0.70, 0.05)

	match weapon_id:
		GameConfig.WeaponId.BUTTERFLY_KNIFE:
			_add_box(root, Vector3(0.018, 0.022, 0.13), Vector3(-0.011, -0.01, 0.03), dark_metal)
			_add_box(root, Vector3(0.018, 0.022, 0.13), Vector3(0.011, -0.01, 0.03), dark_metal)
			_add_box(root, Vector3(0.010, 0.024, 0.16), Vector3(0.0, 0.0, -0.11), silver_metal)
			_add_box(root, Vector3(0.038, 0.014, 0.018), Vector3(0.0, -0.005, -0.03), brass_mat)

		GameConfig.WeaponId.POLICE_BATON:
			_add_cyl(root, 0.020, 0.48, Vector3(0.0, 0.10, -0.08), Vector3(deg_to_rad(-55.0), 0.0, 0.0), grip_black)
			_add_cyl(root, 0.015, 0.13, Vector3(0.05, -0.01, -0.01), Vector3(0.0, 0.0, deg_to_rad(90.0)), grip_black)
			_add_cyl(root, 0.022, 0.03, Vector3(0.0, -0.03, 0.04), Vector3(deg_to_rad(-55.0), 0.0, 0.0), silver_metal)

		GameConfig.WeaponId.M9_BERETTA:
			# Fixed lower frame, exposed barrel, grip
			_add_box(root, Vector3(0.038, 0.022, 0.19), Vector3(0.0, 0.028, -0.06), dark_metal)
			_add_cyl(root, 0.011, 0.21, Vector3(0.0, 0.052, -0.105), Vector3(deg_to_rad(90.0), 0.0, 0.0), silver_metal)
			var grip := _add_box(root, Vector3(0.036, 0.115, 0.052), Vector3(0.0, -0.022, 0.015), grip_black)
			grip.rotation.x = deg_to_rad(14.0)

			# Articulated reciprocating slide
			var slide := Node3D.new()
			slide.name = "Slide"
			root.add_child(slide)
			_add_box(slide, Vector3(0.041, 0.034, 0.20), Vector3(0.0, 0.054, -0.065), dark_metal)
			_add_box(slide, Vector3(0.012, 0.014, 0.014), Vector3(0.0, 0.075, -0.155), silver_metal)
			_add_box(slide, Vector3(0.022, 0.010, 0.012), Vector3(0.0, 0.074, 0.025), silver_metal)

			# Articulated detachable magazine inside grip
			var mag := Node3D.new()
			mag.name = "MagPivot"
			root.add_child(mag)
			var mag_body := _add_box(mag, Vector3(0.028, 0.105, 0.040), Vector3(0.0, -0.032, 0.018), dark_metal)
			mag_body.rotation.x = deg_to_rad(14.0)
			_add_box(mag, Vector3(0.034, 0.014, 0.048), Vector3(0.0, -0.084, 0.030), grip_black)

		GameConfig.WeaponId.MP38:
			# Iconic WWII German MP-38: milled tubular steel receiver, reddish-brown Bakelite lower/grip,
			# folded steel wire stock, vertical 32-round stick magazine, left-side bolt handle & resting bar!
			var bakelite := TextureFactory.make_solid_material(Color(0.34, 0.14, 0.10), 0.62, 0.08)
			var blued_steel := TextureFactory.make_solid_material(Color(0.14, 0.16, 0.19), 0.40, 0.55)
			# Tubular upper steel receiver + rear cap
			_add_cyl(root, 0.021, 0.34, Vector3(0.0, 0.056, -0.05), Vector3(deg_to_rad(90.0), 0.0, 0.0), blued_steel)
			_add_cyl(root, 0.023, 0.032, Vector3(0.0, 0.056, 0.125), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)
			# Bakelite lower receiver & angled pistol grip
			_add_box(root, Vector3(0.036, 0.038, 0.24), Vector3(0.0, 0.024, -0.03), bakelite)
			var mp_grip := _add_box(root, Vector3(0.034, 0.105, 0.046), Vector3(0.0, -0.034, 0.058), bakelite)
			mp_grip.rotation.x = deg_to_rad(18.0)
			# Folded steel underfolder stock bars running neatly under receiver
			_add_cyl(root, 0.006, 0.24, Vector3(-0.020, 0.012, 0.04), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)
			_add_cyl(root, 0.006, 0.24, Vector3(0.020, 0.012, 0.04), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)
			_add_box(root, Vector3(0.048, 0.014, 0.024), Vector3(0.0, 0.012, 0.16), dark_metal)
			# Forward square magazine housing (magwell)
			_add_box(root, Vector3(0.042, 0.068, 0.052), Vector3(0.0, 0.014, -0.215), blued_steel)
			# Exposed slender steel barrel + barrel nut + signature under-barrel Bakelite resting bar
			_add_cyl(root, 0.019, 0.036, Vector3(0.0, 0.056, -0.235), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)
			_add_cyl(root, 0.011, 0.34, Vector3(0.0, 0.056, -0.42), Vector3(deg_to_rad(90.0), 0.0, 0.0), blued_steel)
			_add_box(root, Vector3(0.014, 0.018, 0.19), Vector3(0.0, 0.036, -0.38), bakelite)
			_add_box(root, Vector3(0.016, 0.022, 0.018), Vector3(0.0, 0.038, -0.475), dark_metal)
			# Rear flip sight & hooded front sight ring
			_add_box(root, Vector3(0.022, 0.016, 0.020), Vector3(0.0, 0.080, 0.075), dark_metal)
			_add_box(root, Vector3(0.020, 0.028, 0.018), Vector3(0.0, 0.078, -0.565), dark_metal)

			# Articulated left-side reciprocating bolt handle
			var mp_bolt := Node3D.new()
			mp_bolt.name = "BoltCarrier"
			root.add_child(mp_bolt)
			_add_box(mp_bolt, Vector3(0.032, 0.013, 0.018), Vector3(-0.028, 0.056, -0.095), silver_metal)
			_add_cyl(mp_bolt, 0.011, 0.018, Vector3(-0.044, 0.056, -0.095), Vector3(0.0, 0.0, deg_to_rad(90.0)), dark_metal)

			# Articulated long vertical 32-round straight stick magazine
			var mp_mag := Node3D.new()
			mp_mag.name = "MagPivot"
			root.add_child(mp_mag)
			_add_box(mp_mag, Vector3(0.026, 0.215, 0.038), Vector3(0.0, -0.105, -0.215), blued_steel)
			_add_box(mp_mag, Vector3(0.030, 0.014, 0.042), Vector3(0.0, -0.214, -0.215), dark_metal)

		GameConfig.WeaponId.AK47:
			# Wood stock, receiver, pistol grip, handguard, barrel, gas tube, front sight
			_add_box(root, Vector3(0.044, 0.085, 0.22), Vector3(0.0, 0.015, 0.18), wood_mat)
			_add_box(root, Vector3(0.048, 0.072, 0.25), Vector3(0.0, 0.040, -0.04), dark_metal)
			var pistol_grip := _add_box(root, Vector3(0.034, 0.10, 0.044), Vector3(0.0, -0.035, 0.03), wood_mat)
			pistol_grip.rotation.x = deg_to_rad(18.0)
			_add_box(root, Vector3(0.046, 0.058, 0.21), Vector3(0.0, 0.042, -0.26), wood_mat)
			_add_cyl(root, 0.013, 0.30, Vector3(0.0, 0.045, -0.49), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)
			_add_cyl(root, 0.011, 0.16, Vector3(0.0, 0.072, -0.35), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)
			_add_box(root, Vector3(0.014, 0.045, 0.018), Vector3(0.0, 0.075, -0.60), dark_metal)

			# Articulated reciprocating charging handle / bolt carrier
			var carrier := Node3D.new()
			carrier.name = "BoltCarrier"
			root.add_child(carrier)
			_add_box(carrier, Vector3(0.014, 0.022, 0.085), Vector3(0.024, 0.056, -0.08), silver_metal)
			_add_box(carrier, Vector3(0.036, 0.014, 0.018), Vector3(0.038, 0.056, -0.10), silver_metal)

			# Articulated curved banana magazine
			var mag_p := Node3D.new()
			mag_p.name = "MagPivot"
			root.add_child(mag_p)
			var mag1 := _add_box(mag_p, Vector3(0.034, 0.11, 0.056), Vector3(0.0, -0.045, -0.095), dark_metal)
			mag1.rotation.x = deg_to_rad(-16.0)
			var mag2 := _add_box(mag_p, Vector3(0.032, 0.10, 0.054), Vector3(0.0, -0.125, -0.135), dark_metal)
			mag2.rotation.x = deg_to_rad(-34.0)

		GameConfig.WeaponId.SAWED_OFF:
			# Fixed pistol grip & breech receiver
			var grip := _add_box(root, Vector3(0.044, 0.068, 0.18), Vector3(0.0, -0.012, 0.10), wood_mat)
			grip.rotation.x = deg_to_rad(24.0)
			_add_box(root, Vector3(0.056, 0.056, 0.10), Vector3(0.0, 0.035, -0.02), dark_metal)

			# Articulated hinged break-action barrels + forend + visible chambered red shells
			var barrel_p := Node3D.new()
			barrel_p.name = "BarrelPivot"
			barrel_p.position = Vector3(0.0, 0.032, -0.07)
			root.add_child(barrel_p)
			_add_box(barrel_p, Vector3(0.052, 0.036, 0.16), Vector3(0.0, -0.014, -0.09), wood_mat)
			_add_cyl(barrel_p, 0.017, 0.34, Vector3(-0.019, 0.020, -0.16), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)
			_add_cyl(barrel_p, 0.017, 0.34, Vector3(0.019, 0.020, -0.16), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)

			var shells := Node3D.new()
			shells.name = "Shells"
			barrel_p.add_child(shells)
			_add_cyl(shells, 0.013, 0.048, Vector3(-0.019, 0.020, 0.015), Vector3(deg_to_rad(90.0), 0.0, 0.0), shell_red)
			_add_cyl(shells, 0.013, 0.048, Vector3(0.019, 0.020, 0.015), Vector3(deg_to_rad(90.0), 0.0, 0.0), shell_red)
			_add_cyl(shells, 0.0135, 0.010, Vector3(-0.019, 0.020, 0.040), Vector3(deg_to_rad(90.0), 0.0, 0.0), brass_mat)
			_add_cyl(shells, 0.0135, 0.010, Vector3(0.019, 0.020, 0.040), Vector3(deg_to_rad(90.0), 0.0, 0.0), brass_mat)

		GameConfig.WeaponId.MOSIN:
			# Classic Soviet Mosin-Nagant M91/30 wood stock, receiver, exposed chamber & iron sights
			_add_box(root, Vector3(0.042, 0.078, 0.28), Vector3(0.0, 0.01, 0.18), wood_mat)
			_add_box(root, Vector3(0.044, 0.056, 0.54), Vector3(0.0, 0.036, -0.22), wood_mat)
			# Receiver & long barrel (split around open breech so bolt travel is clearly visible!)
			_add_box(root, Vector3(0.040, 0.036, 0.16), Vector3(0.0, 0.056, -0.05), dark_metal)
			_add_cyl(root, 0.015, 0.62, Vector3(0.0, 0.064, -0.47), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)
			# Visible brass cartridge resting inside magazine breech when bolt is pulled open
			_add_cyl(root, 0.008, 0.058, Vector3(0.0, 0.060, -0.05), Vector3(deg_to_rad(90.0), 0.0, 0.0), brass_mat)
			# Articulated BoltPivot (pivots around barrel axis to lift UP and slide BACK!)
			var bolt_p := Node3D.new()
			bolt_p.name = "BoltPivot"
			bolt_p.position = Vector3(0.0, 0.068, -0.04)
			root.add_child(bolt_p)
			# Polished steel bolt cylinder
			_add_cyl(bolt_p, 0.0135, 0.13, Vector3(0.0, 0.0, 0.01), Vector3(deg_to_rad(90.0), 0.0, 0.0), silver_metal)
			# Bolt handle stem sticking out to the right + round bolt knob
			_add_box(bolt_p, Vector3(0.062, 0.014, 0.016), Vector3(0.034, -0.004, 0.012), silver_metal)
			_add_cyl(bolt_p, 0.013, 0.022, Vector3(0.066, -0.006, 0.012), Vector3(0.0, 0.0, deg_to_rad(90.0)), silver_metal)
			# Rear sight leaf & hooded front sight
			_add_box(root, Vector3(0.022, 0.020, 0.038), Vector3(0.0, 0.082, -0.22), dark_metal)
			_add_box(root, Vector3(0.016, 0.036, 0.018), Vector3(0.0, 0.090, -0.75), dark_metal)

	return root


static func build_consumable_mesh(consumable_id: GameConfig.ConsumableId) -> Node3D:
	var root := Node3D.new()
	root.name = "ConsumableMesh"

	if consumable_id == GameConfig.ConsumableId.CIGARETTE:
		var red_box := TextureFactory.make_solid_material(Color(0.78, 0.16, 0.14), 0.75, 0.0)
		var white_mat := TextureFactory.make_solid_material(Color(0.92, 0.90, 0.84), 0.80, 0.0)
		var filter_mat := TextureFactory.make_solid_material(Color(0.82, 0.56, 0.24), 0.85, 0.0)
		var ember_mat := StandardMaterial3D.new()
		ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ember_mat.albedo_color = Color(1.0, 0.42, 0.10)

		_add_box(root, Vector3(0.072, 0.105, 0.030), Vector3(0.0, -0.02, 0.0), red_box)
		_add_box(root, Vector3(0.074, 0.036, 0.032), Vector3(0.0, 0.018, 0.0), white_mat)
		_add_cyl(root, 0.006, 0.095, Vector3(0.016, 0.068, 0.0), Vector3(0.0, 0.0, -0.15), white_mat)
		_add_cyl(root, 0.0065, 0.024, Vector3(0.012, 0.032, 0.0), Vector3(0.0, 0.0, -0.15), filter_mat)
		_add_box(root, Vector3(0.012, 0.012, 0.012), Vector3(0.023, 0.114, 0.0), ember_mat)
	else:
		var glass_mat := StandardMaterial3D.new()
		glass_mat.albedo_color = Color(0.76, 0.92, 0.96, 0.82)
		glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass_mat.roughness = 0.18
		glass_mat.metallic = 0.10
		var label_mat := TextureFactory.make_solid_material(Color(0.88, 0.84, 0.72), 0.75, 0.0)
		var stripe_mat := TextureFactory.make_solid_material(Color(0.78, 0.14, 0.14), 0.70, 0.0)
		var cap_mat := TextureFactory.make_solid_material(Color(0.82, 0.82, 0.84), 0.35, 0.65)

		_add_cyl(root, 0.044, 0.18, Vector3(0.0, -0.02, 0.0), Vector3.ZERO, glass_mat)
		_add_cyl(root, 0.046, 0.08, Vector3(0.0, -0.02, 0.0), Vector3.ZERO, label_mat)
		_add_cyl(root, 0.047, 0.022, Vector3(0.0, -0.005, 0.0), Vector3.ZERO, stripe_mat)
		_add_cyl(root, 0.018, 0.09, Vector3(0.0, 0.11, 0.0), Vector3.ZERO, glass_mat)
		_add_cyl(root, 0.020, 0.024, Vector3(0.0, 0.16, 0.0), Vector3.ZERO, cap_mat)

	return root


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi
