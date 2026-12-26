class_name CharacterVisuals
extends Node3D
## Procedural low-poly PS2 character model builder & animator.
## Builds distinct Gopnik (3-stripe tracksuit + flat cap/beanie) and
## Russian Cop (navy Militsiya uniform + red piping + peaked cap) silhouettes.

var _body_pivot: Node3D
var _head_pivot: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _hand_mount: Node3D
var _held_mesh: Node3D
var _nametag: Label3D

var _walk_cycle: float = 0.0
var _hit_flash_timer: float = 0.0
var _is_dead: bool = false
var _target_head_yaw: float = 0.0
var _mesh_instances: Array[MeshInstance3D] = []


func build(team: GameConfig.Team, variant_idx: int, display_name: String, show_nametag: bool = true) -> void:
	for child: Node in get_children():
		child.queue_free()
	_mesh_instances.clear()
	_is_dead = false

	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	add_child(_body_pivot)

	var is_cop := (team == GameConfig.Team.COPS)

	# Choose materials
	var outfit_mat: StandardMaterial3D
	var accent_mat: StandardMaterial3D
	var shoe_mat := TextureFactory.make_solid_material(Color(0.09, 0.09, 0.10), 0.85, 0.0)
	var skin_mat := TextureFactory.make_solid_material(Color(0.84, 0.68, 0.56), 0.88, 0.0)

	if is_cop:
		outfit_mat = TextureFactory.get_material("cop_uniform")
		accent_mat = TextureFactory.make_solid_material(Color(0.10, 0.12, 0.16), 0.75, 0.10)
	else:
		var tracksuits: Array[String] = [
			"tracksuit_black",
			"tracksuit_navy",
			"tracksuit_burgundy",
			"tracksuit_green",
		]
		outfit_mat = TextureFactory.get_material(tracksuits[variant_idx % tracksuits.size()])
		accent_mat = TextureFactory.make_solid_material(Color(0.92, 0.92, 0.92), 0.80, 0.0)

	# Legs (pivoted at hip y = 0.82)
	_left_leg = Node3D.new()
	_left_leg.position = Vector3(-0.14, 0.82, 0.0)
	_body_pivot.add_child(_left_leg)
	_make_part(_left_leg, Vector3(0.20, 0.70, 0.22), Vector3(0.0, -0.35, 0.0), outfit_mat)
	_make_part(_left_leg, Vector3(0.21, 0.14, 0.30), Vector3(0.0, -0.75, -0.04), shoe_mat)

	_right_leg = Node3D.new()
	_right_leg.position = Vector3(0.14, 0.82, 0.0)
	_body_pivot.add_child(_right_leg)
	_make_part(_right_leg, Vector3(0.20, 0.70, 0.22), Vector3(0.0, -0.35, 0.0), outfit_mat)
	_make_part(_right_leg, Vector3(0.21, 0.14, 0.30), Vector3(0.0, -0.75, -0.04), shoe_mat)

	# Torso
	_make_part(_body_pivot, Vector3(0.50, 0.62, 0.28), Vector3(0.0, 1.13, 0.0), outfit_mat)

	if is_cop:
		# Tactical belt, chest badge, and red collar/shoulder details
		var badge_mat := TextureFactory.make_solid_material(Color(0.88, 0.74, 0.22), 0.35, 0.65)
		var red_mat := TextureFactory.make_solid_material(Color(0.78, 0.14, 0.16), 0.70, 0.0)
		_make_part(_body_pivot, Vector3(0.52, 0.42, 0.31), Vector3(0.0, 1.14, 0.0), accent_mat)
		_make_part(_body_pivot, Vector3(0.09, 0.10, 0.03), Vector3(0.13, 1.24, -0.16), badge_mat)
		_make_part(_body_pivot, Vector3(0.16, 0.04, 0.10), Vector3(-0.20, 1.44, 0.0), red_mat)
		_make_part(_body_pivot, Vector3(0.16, 0.04, 0.10), Vector3(0.20, 1.44, 0.0), red_mat)
	else:
		# Gopnik zipper + white collar trim
		_make_part(_body_pivot, Vector3(0.04, 0.58, 0.02), Vector3(0.0, 1.13, -0.145), accent_mat)
		_make_part(_body_pivot, Vector3(0.26, 0.08, 0.24), Vector3(0.0, 1.44, 0.0), accent_mat)

	# Arms (pivoted at shoulder y = 1.38)
	_left_arm = Node3D.new()
	_left_arm.position = Vector3(-0.34, 1.38, 0.0)
	_body_pivot.add_child(_left_arm)
	_make_part(_left_arm, Vector3(0.16, 0.54, 0.18), Vector3(0.0, -0.24, 0.0), outfit_mat)
	_make_part(_left_arm, Vector3(0.13, 0.13, 0.14), Vector3(0.0, -0.54, 0.0), skin_mat)

	_right_arm = Node3D.new()
	_right_arm.position = Vector3(0.34, 1.38, 0.0)
	_body_pivot.add_child(_right_arm)
	_make_part(_right_arm, Vector3(0.16, 0.54, 0.18), Vector3(0.0, -0.24, -0.10), outfit_mat)
	_make_part(_right_arm, Vector3(0.13, 0.13, 0.14), Vector3(0.0, -0.26, -0.34), skin_mat)

	# Weapon hand mount
	_hand_mount = Node3D.new()
	_hand_mount.position = Vector3(0.0, -0.26, -0.38)
	_right_arm.add_child(_hand_mount)

	# Head
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0.0, 1.48, 0.0)
	_body_pivot.add_child(_head_pivot)
	_make_part(_head_pivot, Vector3(0.28, 0.30, 0.28), Vector3(0.0, 0.16, 0.0), skin_mat)
	# Low-poly eyes/shades
	var eye_mat := TextureFactory.make_solid_material(Color(0.08, 0.08, 0.10), 0.6, 0.0)
	_make_part(_head_pivot, Vector3(0.22, 0.05, 0.03), Vector3(0.0, 0.19, -0.14), eye_mat)

	if is_cop:
		# Peaked Russian police cap (furazhka)
		var cap_blue := TextureFactory.make_solid_material(Color(0.12, 0.18, 0.32), 0.72, 0.0)
		var cap_red := TextureFactory.make_solid_material(Color(0.80, 0.14, 0.16), 0.70, 0.0)
		var gold := TextureFactory.make_solid_material(Color(0.92, 0.76, 0.22), 0.35, 0.60)
		_make_part(_head_pivot, Vector3(0.34, 0.09, 0.34), Vector3(0.0, 0.35, 0.0), cap_blue)
		_make_part(_head_pivot, Vector3(0.30, 0.05, 0.30), Vector3(0.0, 0.30, 0.0), cap_red)
		_make_part(_head_pivot, Vector3(0.26, 0.03, 0.16), Vector3(0.0, 0.28, -0.18), shoe_mat)
		_make_part(_head_pivot, Vector3(0.05, 0.05, 0.03), Vector3(0.0, 0.35, -0.17), gold)
	else:
		# Gopnik flat cap (kepka) or dark beanie
		var hat_col := Color(0.14, 0.14, 0.15) if variant_idx % 2 == 0 else Color(0.26, 0.22, 0.18)
		var hat_mat := TextureFactory.make_solid_material(hat_col, 0.85, 0.0)
		_make_part(_head_pivot, Vector3(0.31, 0.10, 0.32), Vector3(0.0, 0.32, 0.01), hat_mat)
		if variant_idx % 2 == 0:
			# Kepka brim
			_make_part(_head_pivot, Vector3(0.26, 0.03, 0.14), Vector3(0.0, 0.28, -0.17), hat_mat)

	# Floating nametag
	if show_nametag:
		_nametag = Label3D.new()
		_nametag.text = display_name
		_nametag.position = Vector3(0.0, 2.08, 0.0)
		_nametag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_nametag.font = GameState.get_mono_font()
		_nametag.font_size = 24
		_nametag.pixel_size = 0.008
		_nametag.outline_size = 6
		_nametag.modulate = GameConfig.team_color(team)
		add_child(_nametag)


func set_held_weapon(weapon_id: GameConfig.WeaponId) -> void:
	if _hand_mount == null:
		return
	if _held_mesh != null:
		_held_mesh.queue_free()
		_held_mesh = null
	_held_mesh = WeaponViewmodel.build_weapon_mesh(weapon_id)
	_held_mesh.scale = Vector3(1.15, 1.15, 1.15)
	_hand_mount.add_child(_held_mesh)


func set_held_consumable(consumable_id: GameConfig.ConsumableId) -> void:
	if _hand_mount == null:
		return
	if _held_mesh != null:
		_held_mesh.queue_free()
		_held_mesh = null
	_held_mesh = WeaponViewmodel.build_consumable_mesh(consumable_id)
	_held_mesh.scale = Vector3(1.3, 1.3, 1.3)
	_hand_mount.add_child(_held_mesh)


func set_nametag_visible(is_visible: bool) -> void:
	if _nametag != null:
		_nametag.visible = is_visible


func set_head_look_yaw(yaw_rad: float) -> void:
	_target_head_yaw = clampf(yaw_rad, -0.75, 0.75)


func trigger_hit_flash() -> void:
	_hit_flash_timer = 0.12
	_apply_hit_tint(true)


func set_dead_pose(dead: bool) -> void:
	_is_dead = dead
	if _body_pivot == null:
		return
	if dead:
		_body_pivot.rotation = Vector3(deg_to_rad(-88.0), 0.0, deg_to_rad(15.0))
		_body_pivot.position = Vector3(0.0, 0.18, 0.0)
		if _nametag != null:
			_nametag.visible = false
	else:
		_body_pivot.rotation = Vector3.ZERO
		_body_pivot.position = Vector3.ZERO
		if _nametag != null:
			_nametag.visible = true


func update_animation(delta: float, horiz_speed: float, is_crouching: bool) -> void:
	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		if _hit_flash_timer <= 0.0:
			_apply_hit_tint(false)

	if _is_dead or _body_pivot == null:
		return

	# Slav squat crouch
	var target_y := -0.34 if is_crouching else 0.0
	_body_pivot.position.y = lerpf(_body_pivot.position.y, target_y, minf(1.0, delta * 14.0))

	if _head_pivot != null:
		_head_pivot.rotation.y = lerp_angle(_head_pivot.rotation.y, _target_head_yaw, minf(1.0, delta * 8.0))

	if horiz_speed > 0.4:
		_walk_cycle += delta * (4.0 + horiz_speed * 1.1)
		var swing := sin(_walk_cycle) * 0.55
		_left_leg.rotation.x = swing
		_right_leg.rotation.x = -swing
		_left_arm.rotation.x = -swing * 0.55
		_right_arm.rotation.x = 0.25 + swing * 0.15
	else:
		_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, minf(1.0, delta * 10.0))
		_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, minf(1.0, delta * 10.0))
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, 0.0, minf(1.0, delta * 10.0))
		_right_arm.rotation.x = lerpf(_right_arm.rotation.x, 0.22, minf(1.0, delta * 10.0))


func _make_part(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	_mesh_instances.append(mi)
	return mi


func _apply_hit_tint(active: bool) -> void:
	var overlay: StandardMaterial3D = null
	if active:
		overlay = StandardMaterial3D.new()
		overlay.albedo_color = Color(1.0, 0.25, 0.20, 0.48)
		overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mi: MeshInstance3D in _mesh_instances:
		if is_instance_valid(mi):
			mi.material_overlay = overlay
