class_name WeaponViewmodel
extends Node3D
## First-person PS2-style weapon & consumable viewmodel controller.
## Also provides static mesh builders reused by pickups and third-person characters.

var _item_root: Node3D
var _muzzle_flash: MeshInstance3D
var _muzzle_light: OmniLight3D
var _current_weapon_id: GameConfig.WeaponId = GameConfig.WeaponId.BUTTERFLY_KNIFE
var _showing_consumable: bool = false
var _current_consumable_id: GameConfig.ConsumableId = GameConfig.ConsumableId.CIGARETTE

# Procedural animation state
var _base_pos: Vector3 = Vector3(0.24, -0.24, -0.44)
var _recoil_offset: Vector3 = Vector3.ZERO
var _recoil_rot: Vector3 = Vector3.ZERO
var _sway_offset: Vector2 = Vector2.ZERO
var _bob_time: float = 0.0
var _melee_anim: float = 0.0
var _flash_timer: float = 0.0
var _use_progress: float = 0.0
var _is_reloading: bool = false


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
	_showing_consumable = false
	_current_weapon_id = weapon_id
	_rebuild_mesh()


func show_consumable(consumable_id: GameConfig.ConsumableId) -> void:
	_showing_consumable = true
	_current_consumable_id = consumable_id
	_use_progress = 0.0
	_rebuild_mesh()


func set_reloading(reloading: bool) -> void:
	_is_reloading = reloading


func set_use_progress(progress: float) -> void:
	_use_progress = clampf(progress, 0.0, 1.0)


func add_mouse_sway(delta_mouse: Vector2) -> void:
	_sway_offset.x = clampf(_sway_offset.x - delta_mouse.x * 0.0008, -0.05, 0.05)
	_sway_offset.y = clampf(_sway_offset.y + delta_mouse.y * 0.0008, -0.04, 0.04)


func trigger_fire(weapon_data: WeaponData) -> void:
	if weapon_data.is_melee:
		_melee_anim = 1.0
	else:
		_recoil_offset.z += weapon_data.recoil_kick
		_recoil_offset.y += weapon_data.recoil_kick * 0.25
		_recoil_rot.x += deg_to_rad(weapon_data.recoil_pitch * 3.8)
		_recoil_rot.z += randf_range(-0.08, 0.08)
		_flash_timer = 0.045
		_muzzle_flash.visible = true
		_muzzle_flash.rotation.z = randf_range(0.0, TAU)
		_muzzle_light.visible = true


func update_motion(delta: float, move_speed_ratio: float, on_floor: bool) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_muzzle_flash.visible = false
			_muzzle_light.visible = false

	# Smooth recovery of recoil and sway
	_recoil_offset = _recoil_offset.lerp(Vector3.ZERO, minf(1.0, delta * 14.0))
	_recoil_rot = _recoil_rot.lerp(Vector3.ZERO, minf(1.0, delta * 12.0))
	_sway_offset = _sway_offset.lerp(Vector2.ZERO, minf(1.0, delta * 10.0))

	if on_floor and move_speed_ratio > 0.08:
		_bob_time += delta * (7.5 + move_speed_ratio * 4.5)
	else:
		_bob_time += delta * 1.4

	var bob_amp := 0.014 * move_speed_ratio if on_floor else 0.003
	var bob_vec := Vector3(
		cos(_bob_time) * bob_amp,
		absf(sin(_bob_time)) * bob_amp * 1.2,
		0.0
	)

	var target_pos := _base_pos + bob_vec + _recoil_offset + Vector3(_sway_offset.x, _sway_offset.y, 0.0)
	var target_rot := _recoil_rot

	# Melee slash arc
	if _melee_anim > 0.0:
		_melee_anim = maxf(0.0, _melee_anim - delta * 3.4)
		var swing := sin(_melee_anim * PI)
		target_pos += Vector3(-0.22 * swing, -0.05 * swing, -0.18 * swing)
		target_rot += Vector3(-0.55 * swing, 0.85 * swing, 0.55 * swing)

	# Reload lower tilt
	if _is_reloading and not _showing_consumable:
		target_pos += Vector3(0.0, -0.15, 0.04)
		target_rot += Vector3(-0.45, 0.25, -0.35)

	# Consumable usage animation
	if _showing_consumable:
		if _current_consumable_id == GameConfig.ConsumableId.CIGARETTE:
			var drag := sin(_use_progress * PI)
			target_pos = Vector3(0.14 - 0.10 * drag, -0.20 + 0.07 * drag, -0.34 + 0.08 * drag)
			target_rot = Vector3(0.15 * drag, 0.35 * drag, 0.12)
		else:
			# Vodka bottle tilts sharply up to drink with subtle glug bobbing
			var glug := sin(_use_progress * PI * 9.0) * 0.04
			var tilt := clampf(_use_progress * 3.0, 0.0, 1.0)
			target_pos = Vector3(0.16 - 0.14 * tilt, -0.22 + 0.11 * tilt + glug, -0.36 + 0.07 * tilt)
			target_rot = Vector3(1.15 * tilt, 0.2 * tilt, 0.35 * tilt)

	_item_root.position = _item_root.position.lerp(target_pos, minf(1.0, delta * 22.0))
	_item_root.rotation = _item_root.rotation.lerp(target_rot, minf(1.0, delta * 22.0))


func _rebuild_mesh() -> void:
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

	# Position muzzle flash based on weapon length
	var muzzle_z := -0.45
	match _current_weapon_id:
		GameConfig.WeaponId.M9_BERETTA:
			muzzle_z = -0.26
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
	var brass_mat := TextureFactory.make_solid_material(Color(0.74, 0.60, 0.24), 0.40, 0.50)

	match weapon_id:
		GameConfig.WeaponId.BUTTERFLY_KNIFE:
			# Twin split balisong handles + pointed steel blade
			_add_box(root, Vector3(0.018, 0.022, 0.13), Vector3(-0.011, -0.01, 0.03), dark_metal)
			_add_box(root, Vector3(0.018, 0.022, 0.13), Vector3(0.011, -0.01, 0.03), dark_metal)
			_add_box(root, Vector3(0.010, 0.024, 0.16), Vector3(0.0, 0.0, -0.11), silver_metal)
			_add_box(root, Vector3(0.038, 0.014, 0.018), Vector3(0.0, -0.005, -0.03), brass_mat)

		GameConfig.WeaponId.POLICE_BATON:
			# Iconic Soviet/Russian PR-73 black rubber police baton with side grip
			_add_cyl(root, 0.020, 0.48, Vector3(0.0, 0.10, -0.08), Vector3(deg_to_rad(-55.0), 0.0, 0.0), grip_black)
			_add_cyl(root, 0.015, 0.13, Vector3(0.05, -0.01, -0.01), Vector3(0.0, 0.0, deg_to_rad(90.0)), grip_black)
			_add_cyl(root, 0.022, 0.03, Vector3(0.0, -0.03, 0.04), Vector3(deg_to_rad(-55.0), 0.0, 0.0), silver_metal)

		GameConfig.WeaponId.M9_BERETTA:
			# Slide, frame, barrel tip, angled pistol grip
			_add_box(root, Vector3(0.040, 0.048, 0.22), Vector3(0.0, 0.045, -0.07), dark_metal)
			_add_box(root, Vector3(0.024, 0.022, 0.05), Vector3(0.0, 0.048, -0.19), silver_metal)
			var grip := _add_box(root, Vector3(0.036, 0.115, 0.052), Vector3(0.0, -0.022, 0.015), grip_black)
			grip.rotation.x = deg_to_rad(14.0)
			_add_box(root, Vector3(0.012, 0.014, 0.014), Vector3(0.0, 0.074, -0.16), silver_metal)

		GameConfig.WeaponId.AK47:
			# Wood stock, receiver, curved banana mag, handguard, gas tube, barrel, front sight
			_add_box(root, Vector3(0.044, 0.085, 0.22), Vector3(0.0, 0.015, 0.18), wood_mat)
			_add_box(root, Vector3(0.048, 0.072, 0.25), Vector3(0.0, 0.040, -0.04), dark_metal)
			var pistol_grip := _add_box(root, Vector3(0.034, 0.10, 0.044), Vector3(0.0, -0.035, 0.03), wood_mat)
			pistol_grip.rotation.x = deg_to_rad(18.0)
			# Curved magazine (2 angled segments)
			var mag1 := _add_box(root, Vector3(0.034, 0.11, 0.056), Vector3(0.0, -0.045, -0.095), dark_metal)
			mag1.rotation.x = deg_to_rad(-16.0)
			var mag2 := _add_box(root, Vector3(0.032, 0.10, 0.054), Vector3(0.0, -0.125, -0.135), dark_metal)
			mag2.rotation.x = deg_to_rad(-34.0)
			# Wooden handguard & barrel
			_add_box(root, Vector3(0.046, 0.058, 0.21), Vector3(0.0, 0.042, -0.26), wood_mat)
			_add_cyl(root, 0.013, 0.30, Vector3(0.0, 0.045, -0.49), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)
			_add_cyl(root, 0.011, 0.16, Vector3(0.0, 0.072, -0.35), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)
			_add_box(root, Vector3(0.014, 0.045, 0.018), Vector3(0.0, 0.075, -0.60), dark_metal)

		GameConfig.WeaponId.SAWED_OFF:
			# Short sawed-off double-barrel shotgun ("Obrez")
			var grip := _add_box(root, Vector3(0.044, 0.068, 0.18), Vector3(0.0, -0.012, 0.10), wood_mat)
			grip.rotation.x = deg_to_rad(24.0)
			_add_box(root, Vector3(0.056, 0.056, 0.10), Vector3(0.0, 0.035, -0.02), dark_metal)
			_add_box(root, Vector3(0.052, 0.036, 0.16), Vector3(0.0, 0.018, -0.16), wood_mat)
			# Twin side-by-side barrels
			_add_cyl(root, 0.017, 0.34, Vector3(-0.019, 0.052, -0.23), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)
			_add_cyl(root, 0.017, 0.34, Vector3(0.019, 0.052, -0.23), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)

		GameConfig.WeaponId.MOSIN:
			# Long classic Soviet bolt-action rifle
			_add_box(root, Vector3(0.042, 0.078, 0.28), Vector3(0.0, 0.01, 0.18), wood_mat)
			_add_box(root, Vector3(0.044, 0.056, 0.54), Vector3(0.0, 0.036, -0.22), wood_mat)
			_add_cyl(root, 0.015, 0.68, Vector3(0.0, 0.062, -0.44), Vector3(deg_to_rad(90.0), 0.0, 0.0), dark_metal)
			# Bolt handle
			_add_box(root, Vector3(0.065, 0.016, 0.020), Vector3(0.038, 0.064, -0.03), silver_metal)
			# Iron sight hood
			_add_box(root, Vector3(0.016, 0.034, 0.018), Vector3(0.0, 0.088, -0.75), dark_metal)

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

		# Pack of Soviet "Prima" cigarettes + sticking out lit cig
		_add_box(root, Vector3(0.072, 0.105, 0.030), Vector3(0.0, -0.02, 0.0), red_box)
		_add_box(root, Vector3(0.074, 0.036, 0.032), Vector3(0.0, 0.018, 0.0), white_mat)
		_add_cyl(root, 0.006, 0.095, Vector3(0.016, 0.068, 0.0), Vector3(0.0, 0.0, -0.15), white_mat)
		_add_cyl(root, 0.0065, 0.024, Vector3(0.012, 0.032, 0.0), Vector3(0.0, 0.0, -0.15), filter_mat)
		_add_box(root, Vector3(0.012, 0.012, 0.012), Vector3(0.023, 0.114, 0.0), ember_mat)
	else:
		# Classic Soviet Vodka bottle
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
	mesh.radial_segments = 8 # Authentic low-poly PS2 count
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi
