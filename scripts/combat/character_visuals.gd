class_name CharacterVisuals
extends Node3D
## Procedural PS2-era human character model builder & animator (~1,100 tris).
## Uses sculpted multi-ring anatomical loft meshes (tapered torso, shoulders,
## sculpted head/jaw/nose/ears, articulated thighs/knees/shins/boots,
## articulated upper arms/elbows/forearms/hands) while retaining crisp low-poly
## PS2 aesthetics and distinct Gopnik & Russian Cop silhouettes.

var _body_pivot: Node3D
var _torso_pivot: Node3D
var _head_pivot: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _left_knee: Node3D
var _right_knee: Node3D
var _left_foot: Node3D
var _right_foot: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_elbow: Node3D
var _right_elbow: Node3D
var _hand_mount: Node3D
var _held_mesh: Node3D
var _nametag: Label3D
var _shout_label: Label3D
var _shout_timer: float = 0.0

var _walk_cycle: float = 0.0
var _hit_flash_timer: float = 0.0
var _is_dead: bool = false
var _is_two_handed: bool = false
var _target_head_yaw: float = 0.0
var _mesh_instances: Array[MeshInstance3D] = []


func build(team: GameConfig.Team, variant_idx: int, display_name: String, show_nametag: bool = true) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_mesh_instances.clear()
	_held_mesh = null
	_is_dead = false
	_is_two_handed = false

	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	add_child(_body_pivot)

	var is_cop := (team == GameConfig.Team.COPS)

	# Materials (matte PS2 shading, nearest-filtered procedural textures)
	var outfit_mat: StandardMaterial3D
	var outfit_plain_mat: StandardMaterial3D
	var accent_mat: StandardMaterial3D
	var shoe_mat := TextureFactory.make_solid_material(Color(0.08, 0.08, 0.09), 0.78, 0.08)
	var sole_mat := TextureFactory.make_solid_material(Color(0.82, 0.80, 0.76), 0.86, 0.0)
	var skin_mat := TextureFactory.make_solid_material(Color(0.84, 0.67, 0.55), 0.88, 0.0)
	var skin_shade_mat := TextureFactory.make_solid_material(Color(0.72, 0.56, 0.45), 0.90, 0.0)

	if is_cop:
		outfit_mat = TextureFactory.get_material("cop_uniform")
		outfit_plain_mat = TextureFactory.make_solid_material(Color(0.14, 0.20, 0.34), 0.86, 0.0)
		accent_mat = TextureFactory.make_solid_material(Color(0.10, 0.12, 0.16), 0.76, 0.10)
	else:
		var tracksuits: Array[String] = [
			"tracksuit_black",
			"tracksuit_navy",
			"tracksuit_burgundy",
			"tracksuit_green",
		]
		var plain_cols: Array[Color] = [
			Color(0.11, 0.11, 0.13),
			Color(0.13, 0.19, 0.33),
			Color(0.38, 0.12, 0.15),
			Color(0.13, 0.28, 0.19),
		]
		outfit_mat = TextureFactory.get_material(tracksuits[variant_idx % tracksuits.size()])
		outfit_plain_mat = TextureFactory.make_solid_material(plain_cols[variant_idx % plain_cols.size()], 0.86, 0.0)
		accent_mat = TextureFactory.make_solid_material(Color(0.92, 0.92, 0.90), 0.82, 0.0)

	# ========================================================================
	# 1. PELVIS / HIPS (y = 0.82 .. 1.01)
	# ========================================================================
	var pelvis_rings: Array[Dictionary] = [
		{"y": 0.80, "rx": 0.135, "rzf": 0.095, "rzb": 0.105, "cz": 0.005},
		{"y": 0.86, "rx": 0.175, "rzf": 0.112, "rzb": 0.128, "cz": 0.010},
		{"y": 0.94, "rx": 0.178, "rzf": 0.118, "rzb": 0.122, "cz": 0.004},
		{"y": 1.01, "rx": 0.165, "rzf": 0.112, "rzb": 0.108, "cz": 0.000},
	]
	_add_loft(_body_pivot, pelvis_rings, 10, outfit_plain_mat, true, true, "side_mirror")

	# ========================================================================
	# 2. ARTICULATED LEGS (Hip y = 0.90 -> Knee y = 0.46 -> Foot y = 0.0)
	# ========================================================================
	var left_leg_nodes := _build_leg(_body_pivot, -0.108, outfit_mat, outfit_plain_mat, shoe_mat, sole_mat, is_cop, -1.0)
	_left_leg = left_leg_nodes["hip"]
	_left_knee = left_leg_nodes["knee"]
	_left_foot = left_leg_nodes["foot"]

	var right_leg_nodes := _build_leg(_body_pivot, 0.108, outfit_mat, outfit_plain_mat, shoe_mat, sole_mat, is_cop, 1.0)
	_right_leg = right_leg_nodes["hip"]
	_right_knee = right_leg_nodes["knee"]
	_right_foot = right_leg_nodes["foot"]

	# ========================================================================
	# 3. TORSO PIVOT (Waist y = 0.98 -> Shoulders y = 1.44 -> Neck Base y = 1.50)
	# ========================================================================
	_torso_pivot = Node3D.new()
	_torso_pivot.name = "TorsoPivot"
	_torso_pivot.position = Vector3(0.0, 0.98, 0.0)
	_body_pivot.add_child(_torso_pivot)

	# Anatomically tapered human torso (local y = 0.0 is waist, 0.50 is collar)
	var torso_rings: Array[Dictionary] = [
		{"y": -0.02, "rx": 0.168, "rzf": 0.112, "rzb": 0.108, "cz": 0.002},
		{"y": 0.07,  "rx": 0.162, "rzf": 0.114, "rzb": 0.105, "cz": 0.000},
		{"y": 0.18,  "rx": 0.194, "rzf": 0.128, "rzb": 0.118, "cz": -0.004},
		{"y": 0.30,  "rx": 0.228, "rzf": 0.144, "rzb": 0.124, "cz": -0.006},
		{"y": 0.40,  "rx": 0.236, "rzf": 0.130, "rzb": 0.118, "cz": -0.004},
		{"y": 0.46,  "rx": 0.175, "rzf": 0.102, "rzb": 0.098, "cz": -0.006},
		{"y": 0.51,  "rx": 0.088, "rzf": 0.078, "rzb": 0.076, "cz": -0.010},
	]
	_add_loft(_torso_pivot, torso_rings, 12, outfit_mat, true, true, "side_mirror")

	if is_cop:
		_add_cop_torso_details(_torso_pivot, accent_mat, shoe_mat)
	else:
		_add_gopnik_torso_details(_torso_pivot, outfit_plain_mat, accent_mat)

	# ========================================================================
	# 4. ARTICULATED ARMS (Shoulder -> Upper Arm -> Elbow -> Forearm -> Hand)
	# ========================================================================
	var left_arm_nodes := _build_arm(_torso_pivot, -0.242, 0.40, outfit_mat, outfit_plain_mat, skin_mat, -1.0)
	_left_arm = left_arm_nodes["shoulder"]
	_left_elbow = left_arm_nodes["elbow"]

	var right_arm_nodes := _build_arm(_torso_pivot, 0.242, 0.40, outfit_mat, outfit_plain_mat, skin_mat, 1.0)
	_right_arm = right_arm_nodes["shoulder"]
	_right_elbow = right_arm_nodes["elbow"]

	# Mount weapons & consumables right inside the sculpted right hand
	_hand_mount = Node3D.new()
	_hand_mount.name = "HandMount"
	_hand_mount.position = Vector3(0.0, -0.27, -0.04)
	_hand_mount.rotation.x = deg_to_rad(-84.0) # Counter-rotates arm+elbow pitch so weapon points straight forward (-Z)
	_right_elbow.add_child(_hand_mount)

	# ========================================================================
	# 5. NECK & SCULPTED PS2 HUMAN HEAD (_head_pivot at torso local y = 0.52)
	# ========================================================================
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 0.52, -0.010)
	_torso_pivot.add_child(_head_pivot)

	var face_key: String
	if is_cop:
		var cop_faces: Array[String] = ["face_cop_0", "face_cop_1"]
		face_key = cop_faces[variant_idx % cop_faces.size()]
	else:
		var gop_faces: Array[String] = ["face_gopnik_0", "face_gopnik_1", "face_gopnik_2"]
		face_key = gop_faces[variant_idx % gop_faces.size()]
	var face_mat := TextureFactory.get_material(face_key)

	_build_sculpted_head(_head_pivot, face_mat, skin_mat, skin_shade_mat, shoe_mat, is_cop, variant_idx)

	# ========================================================================
	# 6. FLOATING NAMETAG
	# ========================================================================
	if show_nametag:
		_nametag = Label3D.new()
		_nametag.text = display_name
		_nametag.position = Vector3(0.0, 2.04, 0.0)
		_nametag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_nametag.font = GameState.get_mono_font()
		_nametag.font_size = 24
		_nametag.pixel_size = 0.008
		_nametag.outline_size = 6
		_nametag.modulate = GameConfig.team_color(team)
		add_child(_nametag)

		_shout_label = Label3D.new()
		_shout_label.text = ""
		_shout_label.position = Vector3(0.0, 2.30, 0.0)
		_shout_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_shout_label.font = GameState.get_mono_font()
		_shout_label.font_size = 22
		_shout_label.pixel_size = 0.0072
		_shout_label.outline_size = 6
		_shout_label.visible = false
		add_child(_shout_label)


	# Apply natural standing ready pose immediately (important for static Menu showcase models)
	update_animation(1.0, 0.0, false)


# ============================================================================
# ANATOMICAL BODY PART BUILDERS
# ============================================================================

func _build_leg(
	parent: Node3D,
	hip_x: float,
	outfit_mat: Material,
	plain_mat: Material,
	shoe_mat: Material,
	sole_mat: Material,
	is_cop: bool,
	side_sign: float
) -> Dictionary:
	var hip := Node3D.new()
	hip.position = Vector3(hip_x, 0.90, 0.0)
	parent.add_child(hip)

	# Upper thigh -> knee (local y = 0.03 down to -0.45)
	var thigh_rings: Array[Dictionary] = [
		{"y": 0.03,  "rx": 0.088, "rzf": 0.095, "rzb": 0.100, "cz": 0.005},
		{"y": -0.09, "rx": 0.092, "rzf": 0.100, "rzb": 0.096, "cz": 0.000},
		{"y": -0.25, "rx": 0.080, "rzf": 0.086, "rzb": 0.082, "cz": -0.004},
		{"y": -0.40, "rx": 0.068, "rzf": 0.074, "rzb": 0.068, "cz": -0.006},
		{"y": -0.45, "rx": 0.064, "rzf": 0.072, "rzb": 0.064, "cz": -0.005},
	]
	var uv_mode := "outer_right" if side_sign > 0.0 else "outer_left"
	_add_loft(hip, thigh_rings, 8, outfit_mat, true, true, uv_mode)

	# Knee joint at hip local y = -0.44
	var knee := Node3D.new()
	knee.position = Vector3(0.0, -0.44, 0.0)
	hip.add_child(knee)

	# Lower leg: knee cap -> muscular calf -> tapered ankle (local y = 0.02 down to -0.37)
	var shin_rings: Array[Dictionary] = [
		{"y": 0.02,  "rx": 0.063, "rzf": 0.070, "rzb": 0.062, "cz": -0.004},
		{"y": -0.09, "rx": 0.068, "rzf": 0.066, "rzb": 0.080, "cz": 0.008},
		{"y": -0.21, "rx": 0.060, "rzf": 0.058, "rzb": 0.070, "cz": 0.006},
		{"y": -0.33, "rx": 0.048, "rzf": 0.050, "rzb": 0.052, "cz": 0.002},
		{"y": -0.37, "rx": 0.050, "rzf": 0.052, "rzb": 0.052, "cz": 0.000},
	]
	_add_loft(knee, shin_rings, 8, outfit_mat, true, true, uv_mode)

	# Cop leather patrol boot cuff covering lower shin
	if is_cop:
		var boot_cuff_rings: Array[Dictionary] = [
			{"y": -0.22, "rx": 0.063, "rzf": 0.062, "rzb": 0.072, "cz": 0.005},
			{"y": -0.35, "rx": 0.055, "rzf": 0.057, "rzb": 0.058, "cz": 0.002},
		]
		_add_loft(knee, boot_cuff_rings, 8, shoe_mat, true, false, "wrap")
	else:
		# Tracksuit elasticated ankle cuff
		var cuff_rings: Array[Dictionary] = [
			{"y": -0.32, "rx": 0.054, "rzf": 0.056, "rzb": 0.058, "cz": 0.002},
			{"y": -0.365, "rx": 0.047, "rzf": 0.049, "rzb": 0.050, "cz": 0.000},
		]
		_add_loft(knee, cuff_rings, 8, plain_mat, true, true, "wrap")

	# Foot / Boot / Sneaker pivoted at ankle (knee local y = -0.36, sole sits at -0.10 => world y = 0.00)
	var foot := Node3D.new()
	foot.position = Vector3(0.0, -0.36, 0.0)
	knee.add_child(foot)

	# Sculpted shoe upper (rounded heel, sloped instep, forward toe box)
	var shoe_rings: Array[Dictionary] = [
		{"y": 0.00,  "rx": 0.050, "rzf": 0.058, "rzb": 0.058, "cz": -0.005},
		{"y": -0.04, "rx": 0.058, "rzf": 0.135, "rzb": 0.066, "cz": -0.025},
		{"y": -0.078, "rx": 0.060, "rzf": 0.165, "rzb": 0.068, "cz": -0.035},
	]
	_add_loft(foot, shoe_rings, 8, shoe_mat, true, true, "wrap")

	# Shoe sole (white trainer sole for Gopniks, heavy lugged black sole for Cops)
	var sole_rings: Array[Dictionary] = [
		{"y": -0.076, "rx": 0.062, "rzf": 0.168, "rzb": 0.070, "cz": -0.035},
		{"y": -0.100, "rx": 0.061, "rzf": 0.164, "rzb": 0.068, "cz": -0.034},
	]
	_add_loft(foot, sole_rings, 8, shoe_mat if is_cop else sole_mat, true, true, "wrap")

	return {"hip": hip, "knee": knee, "foot": foot}


func _build_arm(
	parent: Node3D,
	shoulder_x: float,
	shoulder_y: float,
	outfit_mat: Material,
	plain_mat: Material,
	skin_mat: Material,
	side_sign: float
) -> Dictionary:
	var shoulder := Node3D.new()
	shoulder.position = Vector3(shoulder_x, shoulder_y, -0.005)
	parent.add_child(shoulder)

	var uv_mode := "outer_right" if side_sign > 0.0 else "outer_left"

	# Deltoid shoulder cap + sculpted upper arm (local y = 0.06 down to -0.28)
	var upper_rings: Array[Dictionary] = [
		{"y": 0.055, "rx": 0.048, "rzf": 0.050, "rzb": 0.050, "cx": -side_sign * 0.015},
		{"y": 0.015, "rx": 0.072, "rzf": 0.074, "rzb": 0.072, "cx": 0.0},
		{"y": -0.09, "rx": 0.064, "rzf": 0.068, "rzb": 0.066, "cx": side_sign * 0.005},
		{"y": -0.21, "rx": 0.056, "rzf": 0.058, "rzb": 0.058, "cx": side_sign * 0.004},
		{"y": -0.28, "rx": 0.052, "rzf": 0.054, "rzb": 0.054, "cx": 0.0},
	]
	_add_loft(shoulder, upper_rings, 8, outfit_mat, true, true, uv_mode)

	# Elbow pivot at shoulder local y = -0.27
	var elbow := Node3D.new()
	elbow.position = Vector3(0.0, -0.27, 0.0)
	shoulder.add_child(elbow)

	# Sculpted forearm tapering to sleeve cuff (local y = 0.02 down to -0.23)
	var forearm_rings: Array[Dictionary] = [
		{"y": 0.02,  "rx": 0.052, "rzf": 0.054, "rzb": 0.054},
		{"y": -0.07, "rx": 0.055, "rzf": 0.056, "rzb": 0.058},
		{"y": -0.17, "rx": 0.044, "rzf": 0.044, "rzb": 0.045},
		{"y": -0.225, "rx": 0.042, "rzf": 0.042, "rzb": 0.042},
	]
	_add_loft(elbow, forearm_rings, 8, outfit_mat, true, true, uv_mode)

	# Sleeve wrist cuff
	var cuff_rings: Array[Dictionary] = [
		{"y": -0.21, "rx": 0.046, "rzf": 0.046, "rzb": 0.046},
		{"y": -0.235, "rx": 0.039, "rzf": 0.039, "rzb": 0.039},
	]
	_add_loft(elbow, cuff_rings, 8, plain_mat, true, true, "wrap")

	# Sculpted low-poly human hand (wrist + palm + tapered fingers + thumb)
	var hand_rings: Array[Dictionary] = [
		{"y": -0.232, "rx": 0.034, "rzf": 0.032, "rzb": 0.032},
		{"y": -0.268, "rx": 0.036, "rzf": 0.046, "rzb": 0.038, "cz": -0.005},
		{"y": -0.312, "rx": 0.030, "rzf": 0.042, "rzb": 0.030, "cz": -0.008},
		{"y": -0.335, "rx": 0.022, "rzf": 0.026, "rzb": 0.020, "cz": -0.006},
	]
	_add_loft(elbow, hand_rings, 8, skin_mat, true, true, "wrap")

	# Thumb protruding slightly inward & forward
	var thumb_rings: Array[Dictionary] = [
		{"y": -0.258, "rx": 0.015, "rzf": 0.016, "rzb": 0.015, "cx": -side_sign * 0.028, "cz": -0.025},
		{"y": -0.292, "rx": 0.012, "rzf": 0.014, "rzb": 0.012, "cx": -side_sign * 0.036, "cz": -0.042},
	]
	_add_loft(elbow, thumb_rings, 6, skin_mat, true, true, "wrap")

	return {"shoulder": shoulder, "elbow": elbow}


func _add_cop_torso_details(torso: Node3D, vest_mat: Material, leather_mat: Material) -> void:
	var badge_mat := TextureFactory.make_solid_material(Color(0.90, 0.76, 0.22), 0.35, 0.65)
	var buckle_mat := TextureFactory.make_solid_material(Color(0.80, 0.80, 0.78), 0.35, 0.65)
	var red_mat := TextureFactory.make_solid_material(Color(0.80, 0.14, 0.16), 0.72, 0.0)

	# Sculpted tactical armor vest contoured over chest & upper back
	var vest_rings: Array[Dictionary] = [
		{"y": 0.08, "rx": 0.175, "rzf": 0.128, "rzb": 0.118, "cz": 0.000},
		{"y": 0.20, "rx": 0.204, "rzf": 0.144, "rzb": 0.132, "cz": -0.004},
		{"y": 0.33, "rx": 0.222, "rzf": 0.155, "rzb": 0.138, "cz": -0.006},
		{"y": 0.41, "rx": 0.195, "rzf": 0.136, "rzb": 0.124, "cz": -0.005},
	]
	_add_loft(torso, vest_rings, 10, vest_mat, true, true, "wrap")

	# Duty leather belt around waist + metallic buckle + holster pouch
	var belt_rings: Array[Dictionary] = [
		{"y": 0.00, "rx": 0.178, "rzf": 0.124, "rzb": 0.120},
		{"y": 0.055, "rx": 0.174, "rzf": 0.124, "rzb": 0.118},
	]
	_add_loft(torso, belt_rings, 10, leather_mat, true, true, "wrap")
	_make_box(torso, Vector3(0.065, 0.058, 0.025), Vector3(0.0, 0.028, -0.124), buckle_mat)
	_make_box(torso, Vector3(0.055, 0.105, 0.075), Vector3(0.185, 0.01, -0.02), leather_mat)
	_make_box(torso, Vector3(0.050, 0.095, 0.065), Vector3(-0.185, 0.02, 0.01), leather_mat)

	# Chest Militsiya gold badge + red shoulder boards (pogony)
	_make_box(torso, Vector3(0.068, 0.078, 0.022), Vector3(0.095, 0.31, -0.148), badge_mat)
	_make_box(torso, Vector3(0.11, 0.024, 0.065), Vector3(-0.165, 0.445, -0.005), red_mat, Vector3(0.0, 0.0, 0.22))
	_make_box(torso, Vector3(0.11, 0.024, 0.065), Vector3(0.165, 0.445, -0.005), red_mat, Vector3(0.0, 0.0, -0.22))

	# Crisp Militsiya uniform collar
	var collar_rings: Array[Dictionary] = [
		{"y": 0.46, "rx": 0.112, "rzf": 0.098, "rzb": 0.094, "cz": -0.008},
		{"y": 0.515, "rx": 0.096, "rzf": 0.086, "rzb": 0.084, "cz": -0.010},
	]
	_add_loft(torso, collar_rings, 10, red_mat, true, false, "wrap")


func _add_gopnik_torso_details(torso: Node3D, plain_mat: Material, stripe_mat: Material) -> void:
	# Elasticated tracksuit jacket hem at waist
	var hem_rings: Array[Dictionary] = [
		{"y": -0.01, "rx": 0.164, "rzf": 0.114, "rzb": 0.110},
		{"y": 0.045, "rx": 0.174, "rzf": 0.122, "rzb": 0.114},
	]
	_add_loft(torso, hem_rings, 10, plain_mat, true, false, "wrap")

	# Tracksuit front zipper & white athletic chest piping
	_make_box(torso, Vector3(0.022, 0.43, 0.022), Vector3(0.0, 0.24, -0.136), stripe_mat, Vector3(-0.04, 0.0, 0.0))
	_make_box(torso, Vector3(0.055, 0.022, 0.016), Vector3(-0.095, 0.32, -0.138), stripe_mat)

	# Iconic zipped-up high tracksuit collar with white rim
	var collar_rings: Array[Dictionary] = [
		{"y": 0.455, "rx": 0.112, "rzf": 0.096, "rzb": 0.092, "cz": -0.008},
		{"y": 0.525, "rx": 0.098, "rzf": 0.086, "rzb": 0.084, "cz": -0.010},
	]
	_add_loft(torso, collar_rings, 10, plain_mat, true, false, "wrap")
	var rim_rings: Array[Dictionary] = [
		{"y": 0.515, "rx": 0.100, "rzf": 0.088, "rzb": 0.086, "cz": -0.010},
		{"y": 0.532, "rx": 0.096, "rzf": 0.085, "rzb": 0.083, "cz": -0.010},
	]
	_add_loft(torso, rim_rings, 10, stripe_mat, true, false, "wrap")


func _build_sculpted_head(
	head: Node3D,
	face_mat: Material,
	skin_mat: Material,
	skin_shade_mat: Material,
	shoe_mat: Material,
	is_cop: bool,
	variant_idx: int
) -> void:
	# Anatomically proportioned neck (local y = -0.035 .. 0.055)
	var neck_rings: Array[Dictionary] = [
		{"y": -0.035, "rx": 0.066, "rzf": 0.062, "rzb": 0.064, "cz": 0.006},
		{"y": 0.012,  "rx": 0.058, "rzf": 0.056, "rzb": 0.058, "cz": 0.002},
		{"y": 0.055,  "rx": 0.058, "rzf": 0.058, "rzb": 0.060, "cz": 0.000},
	]
	_add_loft(head, neck_rings, 10, skin_shade_mat, true, true, "wrap")

	# Clean, realistic PS2 human head silhouette (12 radial segments, mapped with crisp 64x64 PS2 face texture)
	var skull_rings: Array[Dictionary] = [
		{"y": 0.032, "rx": 0.046, "rzf": 0.066, "rzb": 0.044, "cz": -0.008},  # Rounded chin
		{"y": 0.060, "rx": 0.072, "rzf": 0.086, "rzb": 0.064, "cz": -0.004},  # Jawline
		{"y": 0.098, "rx": 0.082, "rzf": 0.094, "rzb": 0.082, "cz": -0.002},  # Lower face / mouth
		{"y": 0.138, "rx": 0.085, "rzf": 0.097, "rzb": 0.096, "cz": 0.000},   # Cheekbones / eyes
		{"y": 0.175, "rx": 0.086, "rzf": 0.096, "rzb": 0.104, "cz": 0.003},   # Brow / temples
		{"y": 0.212, "rx": 0.082, "rzf": 0.089, "rzb": 0.103, "cz": 0.005},   # Forehead
		{"y": 0.244, "rx": 0.062, "rzf": 0.066, "rzb": 0.078, "cz": 0.006},   # Upper cranium
		{"y": 0.262, "rx": 0.026, "rzf": 0.028, "rzb": 0.034, "cz": 0.006},   # Crown
	]
	_add_loft(head, skull_rings, 12, face_mat, true, true, "face")

	# Subtle sculpted low-poly nose ridge (tasteful 1.4cm projection, blended cleanly into the face)
	var st_nose := SurfaceTool.new()
	st_nose.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_top := Vector3(0.0, 0.156, -0.095)
	var n_tip := Vector3(0.0, 0.124, -0.111)
	var n_base := Vector3(0.0, 0.117, -0.095)
	var n_left := Vector3(-0.015, 0.123, -0.095)
	var n_right := Vector3(0.015, 0.123, -0.095)
	# Right slope, left slope, underside (CW outward)
	st_nose.add_vertex(n_top);  st_nose.add_vertex(n_tip);   st_nose.add_vertex(n_right)
	st_nose.add_vertex(n_top);  st_nose.add_vertex(n_left);  st_nose.add_vertex(n_tip)
	st_nose.add_vertex(n_tip);  st_nose.add_vertex(n_base);  st_nose.add_vertex(n_right)
	st_nose.add_vertex(n_tip);  st_nose.add_vertex(n_left);  st_nose.add_vertex(n_base)
	st_nose.generate_normals()
	var nose_mi := MeshInstance3D.new()
	nose_mi.mesh = st_nose.commit()
	nose_mi.material_override = skin_mat
	head.add_child(nose_mi)
	_mesh_instances.append(nose_mi)

	# Compact low-poly ears tucked neatly against the temples
	for ex: float in [-0.085, 0.085]:
		var ear_rings: Array[Dictionary] = [
			{"y": 0.116, "rx": 0.010, "rzf": 0.012, "rzb": 0.014, "cx": ex, "cz": 0.008},
			{"y": 0.140, "rx": 0.013, "rzf": 0.016, "rzb": 0.020, "cx": ex * 1.03, "cz": 0.012},
			{"y": 0.162, "rx": 0.009, "rzf": 0.012, "rzb": 0.016, "cx": ex, "cz": 0.010},
		]
		_add_loft(head, ear_rings, 6, skin_shade_mat, true, true, "wrap")

	# Clean, properly-fitted PS2 headwear seated cleanly above the brow
	if is_cop:
		# Russian Militsiya Peaked Cap (Furazhka): crisp red band + flared navy crown + sleek curved visor
		var cap_blue := TextureFactory.make_solid_material(Color(0.12, 0.18, 0.32), 0.76, 0.0)
		var cap_red := TextureFactory.make_solid_material(Color(0.80, 0.14, 0.16), 0.72, 0.0)
		var gold := TextureFactory.make_solid_material(Color(0.92, 0.76, 0.22), 0.35, 0.65)

		var band_rings: Array[Dictionary] = [
			{"y": 0.194, "rx": 0.089, "rzf": 0.097, "rzb": 0.107, "cz": 0.004},
			{"y": 0.228, "rx": 0.091, "rzf": 0.100, "rzb": 0.108, "cz": 0.003},
		]
		_add_loft(head, band_rings, 12, cap_red, true, false, "wrap")

		var crown_rings: Array[Dictionary] = [
			{"y": 0.226, "rx": 0.091, "rzf": 0.100, "rzb": 0.108, "cz": 0.003},
			{"y": 0.276, "rx": 0.124, "rzf": 0.136, "rzb": 0.126, "cz": -0.006},
			{"y": 0.292, "rx": 0.110, "rzf": 0.122, "rzb": 0.114, "cz": -0.006},
		]
		_add_loft(head, crown_rings, 12, cap_blue, true, true, "wrap")

		_add_curved_brim(head, 0.198, 0.088, 0.086, 0.058, -0.022, shoe_mat)
		_make_box(head, Vector3(0.030, 0.038, 0.014), Vector3(0.0, 0.252, -0.132), gold)
	else:
		var hat_col := Color(0.14, 0.14, 0.15) if variant_idx % 2 == 0 else Color(0.24, 0.19, 0.16)
		var hat_mat := TextureFactory.make_solid_material(hat_col, 0.88, 0.0)
		if variant_idx % 2 == 0:
			# Classic Gopnik Flat Cap (Kepka): low-profile sloped crown + sleek curved bill
			var kepka_rings: Array[Dictionary] = [
				{"y": 0.194, "rx": 0.089, "rzf": 0.096, "rzb": 0.108, "cz": 0.005},
				{"y": 0.232, "rx": 0.104, "rzf": 0.124, "rzb": 0.114, "cz": -0.006},
				{"y": 0.264, "rx": 0.086, "rzf": 0.106, "rzb": 0.096, "cz": -0.008},
				{"y": 0.274, "rx": 0.042, "rzf": 0.050, "rzb": 0.046, "cz": -0.005},
			]
			_add_loft(head, kepka_rings, 12, hat_mat, true, true, "wrap")
			_add_curved_brim(head, 0.198, 0.084, 0.084, 0.052, -0.016, hat_mat)
		else:
			# Snug Russian Knit Beanie (Shapka) with folded cuff
			var cuff_rings: Array[Dictionary] = [
				{"y": 0.186, "rx": 0.093, "rzf": 0.101, "rzb": 0.110, "cz": 0.005},
				{"y": 0.224, "rx": 0.094, "rzf": 0.100, "rzb": 0.110, "cz": 0.005},
			]
			_add_loft(head, cuff_rings, 12, hat_mat, true, false, "wrap")
			var dome_rings: Array[Dictionary] = [
				{"y": 0.222, "rx": 0.089, "rzf": 0.094, "rzb": 0.104, "cz": 0.005},
				{"y": 0.262, "rx": 0.072, "rzf": 0.076, "rzb": 0.086, "cz": 0.007},
				{"y": 0.288, "rx": 0.042, "rzf": 0.044, "rzb": 0.048, "cz": 0.008},
				{"y": 0.298, "rx": 0.014, "rzf": 0.014, "rzb": 0.016, "cz": 0.008},
			]
			_add_loft(head, dome_rings, 12, hat_mat, true, true, "wrap")


func _add_curved_brim(
	parent: Node3D,
	base_y: float,
	inner_rx: float,
	inner_rz: float,
	brim_len: float,
	drop_y: float,
	mat: Material
) -> MeshInstance3D:
	## Builds a thin, smoothly curved front cap visor/bill extending from the front brow (-Z).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 8
	var thick := 0.010
	var inner_top: Array[Vector3] = []
	var outer_top: Array[Vector3] = []
	var inner_bot: Array[Vector3] = []
	var outer_bot: Array[Vector3] = []

	for i in range(segs + 1):
		var t := float(i) / float(segs)
		# Sweep from left temple (-72 deg) across front (0 deg) to right temple (+72 deg)
		var ang := lerpf(-1.25, 1.25, t)
		var sx := sin(ang)
		var cz := -cos(ang)
		var front_weight := cos(ang * 0.95)
		var p_in := Vector3(sx * inner_rx, base_y, cz * inner_rz)
		var p_out := Vector3(
			sx * (inner_rx + brim_len * 0.35 * front_weight),
			base_y + drop_y * front_weight,
			cz * (inner_rz + brim_len * front_weight)
		)
		inner_top.append(p_in + Vector3(0.0, thick * 0.5, 0.0))
		outer_top.append(p_out + Vector3(0.0, thick * 0.35, 0.0))
		inner_bot.append(p_in - Vector3(0.0, thick * 0.5, 0.0))
		outer_bot.append(p_out - Vector3(0.0, thick * 0.35, 0.0))

	for i in range(segs):
		# Top surface (outward normal +Y)
		st.add_vertex(inner_top[i]);     st.add_vertex(outer_top[i]);     st.add_vertex(outer_top[i + 1])
		st.add_vertex(inner_top[i]);     st.add_vertex(outer_top[i + 1]); st.add_vertex(inner_top[i + 1])
		# Bottom surface (outward normal -Y)
		st.add_vertex(inner_bot[i]);     st.add_vertex(outer_bot[i + 1]); st.add_vertex(outer_bot[i])
		st.add_vertex(inner_bot[i]);     st.add_vertex(inner_bot[i + 1]); st.add_vertex(outer_bot[i + 1])
		# Front rim edge
		st.add_vertex(outer_top[i]);     st.add_vertex(outer_bot[i]);     st.add_vertex(outer_bot[i + 1])
		st.add_vertex(outer_top[i]);     st.add_vertex(outer_bot[i + 1]); st.add_vertex(outer_top[i + 1])

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	_mesh_instances.append(mi)
	return mi


# ============================================================================
# PROCEDURAL PS2 ANATOMICAL LOFT MESH GENERATOR
# ============================================================================

func _add_loft(
	parent: Node3D,
	rings: Array[Dictionary],
	segments: int,
	mat: Material,
	cap_bottom: bool,
	cap_top: bool,
	uv_mode: String
) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var ring_count := rings.size()
	if ring_count < 2 or segments < 3:
		return MeshInstance3D.new()

	var y_min := float(rings[0]["y"])
	var y_max := float(rings[ring_count - 1]["y"])
	var y_span := maxf(0.001, absf(y_max - y_min))

	var pts: Array[Array] = []
	var uvs: Array[Array] = []
	for r_idx in range(ring_count):
		var r: Dictionary = rings[r_idx]
		var y := float(r["y"])
		var rx := float(r["rx"])
		var rzf := float(r["rzf"])
		var rzb := float(r["rzb"])
		var cx := float(r.get("cx", 0.0))
		var cz := float(r.get("cz", 0.0))
		var v_coord := clampf((y_max - y) / y_span, 0.0, 1.0) if uv_mode == "face" else clampf(absf(y - y_min) / y_span, 0.0, 1.0)

		var ring_pts: Array[Vector3] = []
		var ring_uvs: Array[Vector2] = []
		for s in range(segments + 1):
			var frac := float(s) / float(segments)
			# For "face", start at +Z (back of skull) so u=0.5 lands dead-center on front face (-Z)
			var ang := (frac - 0.5) * TAU if uv_mode == "face" else frac * TAU
			# ang = 0 -> -Z (front), PI/2 -> +X (right), PI -> +Z (back), 3*PI/2 -> -X (left)
			var sx := sin(ang)
			var cz_unit := -cos(ang)
			var rz := rzf if cz_unit <= 0.0 else rzb
			ring_pts.append(Vector3(cx + sx * rx, y, cz + cz_unit * rz))

			var u_coord := frac
			match uv_mode:
				"side_mirror":
					# Places texture center (u=0.5, 3 stripes / red piping) on both outer flanks
					u_coord = absf(sx) * 0.5
				"outer_right":
					# Places texture center (u=0.5) on +X outer face of right arm/leg
					u_coord = 0.5 - (0.5 - sx * 0.5) * 0.5 if sx > 0.0 else 0.08
				"outer_left":
					# Places texture center (u=0.5) on -X outer face of left arm/leg
					u_coord = 0.5 - (0.5 + sx * 0.5) * 0.5 if sx < 0.0 else 0.08
				"face":
					u_coord = frac
			ring_uvs.append(Vector2(u_coord, v_coord))

		pts.append(ring_pts)
		uvs.append(ring_uvs)

	# Determine winding direction based on whether rings go bottom->top or top->bottom
	var ascending := y_max >= y_min

	for r_idx in range(ring_count - 1):
		var cur_p: Array = pts[r_idx]
		var nxt_p: Array = pts[r_idx + 1]
		var cur_u: Array = uvs[r_idx]
		var nxt_u: Array = uvs[r_idx + 1]
		for s in range(segments):
			var p00: Vector3 = cur_p[s]
			var p10: Vector3 = cur_p[s + 1]
			var p01: Vector3 = nxt_p[s]
			var p11: Vector3 = nxt_p[s + 1]
			var u00: Vector2 = cur_u[s]
			var u10: Vector2 = cur_u[s + 1]
			var u01: Vector2 = nxt_u[s]
			var u11: Vector2 = nxt_u[s + 1]

			if ascending:
				st.set_uv(u00); st.add_vertex(p00)
				st.set_uv(u10); st.add_vertex(p10)
				st.set_uv(u11); st.add_vertex(p11)

				st.set_uv(u00); st.add_vertex(p00)
				st.set_uv(u11); st.add_vertex(p11)
				st.set_uv(u01); st.add_vertex(p01)
			else:
				st.set_uv(u00); st.add_vertex(p00)
				st.set_uv(u11); st.add_vertex(p11)
				st.set_uv(u10); st.add_vertex(p10)

				st.set_uv(u00); st.add_vertex(p00)
				st.set_uv(u01); st.add_vertex(p01)
				st.set_uv(u11); st.add_vertex(p11)

	# Optional end caps
	if cap_bottom:
		var r0: Dictionary = rings[0]
		var center0 := Vector3(float(r0.get("cx", 0.0)), float(r0["y"]), float(r0.get("cz", 0.0)))
		var rp0: Array = pts[0]
		for s in range(segments):
			if ascending:
				st.set_uv(Vector2(0.05, 0.0)); st.add_vertex(center0)
				st.set_uv(Vector2(0.05, 0.0)); st.add_vertex(rp0[s + 1])
				st.set_uv(Vector2(0.05, 0.0)); st.add_vertex(rp0[s])
			else:
				st.set_uv(Vector2(0.05, 0.0)); st.add_vertex(center0)
				st.set_uv(Vector2(0.05, 0.0)); st.add_vertex(rp0[s])
				st.set_uv(Vector2(0.05, 0.0)); st.add_vertex(rp0[s + 1])

	if cap_top:
		var r_end: Dictionary = rings[ring_count - 1]
		var center_end := Vector3(float(r_end.get("cx", 0.0)), float(r_end["y"]), float(r_end.get("cz", 0.0)))
		var rp_end: Array = pts[ring_count - 1]
		for s in range(segments):
			if ascending:
				st.set_uv(Vector2(0.05, 1.0)); st.add_vertex(center_end)
				st.set_uv(Vector2(0.05, 1.0)); st.add_vertex(rp_end[s])
				st.set_uv(Vector2(0.05, 1.0)); st.add_vertex(rp_end[s + 1])
			else:
				st.set_uv(Vector2(0.05, 1.0)); st.add_vertex(center_end)
				st.set_uv(Vector2(0.05, 1.0)); st.add_vertex(rp_end[s + 1])
				st.set_uv(Vector2(0.05, 1.0)); st.add_vertex(rp_end[s])

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	_mesh_instances.append(mi)
	return mi


func _make_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	_mesh_instances.append(mi)
	return mi


# ============================================================================
# EQUIPMENT, POSES & ARTICULATED ANIMATION
# ============================================================================

func set_held_weapon(weapon_id: GameConfig.WeaponId) -> void:
	if _hand_mount == null:
		return
	if _held_mesh != null:
		_held_mesh.queue_free()
		_held_mesh = null
	_held_mesh = WeaponViewmodel.build_weapon_mesh(weapon_id)
	_held_mesh.scale = Vector3(1.12, 1.12, 1.12)
	_hand_mount.add_child(_held_mesh)
	_is_two_handed = (
		weapon_id == GameConfig.WeaponId.MP38
		or weapon_id == GameConfig.WeaponId.AK47
		or weapon_id == GameConfig.WeaponId.SAWED_OFF
		or weapon_id == GameConfig.WeaponId.MOSIN
	)
	_snap_arm_pose()


func set_held_consumable(consumable_id: GameConfig.ConsumableId) -> void:
	if _hand_mount == null:
		return
	if _held_mesh != null:
		_held_mesh.queue_free()
		_held_mesh = null
	_held_mesh = WeaponViewmodel.build_consumable_mesh(consumable_id)
	_held_mesh.scale = Vector3(1.25, 1.25, 1.25)
	_hand_mount.add_child(_held_mesh)
	_is_two_handed = false
	_snap_arm_pose()


func _snap_arm_pose() -> void:
	if _right_arm == null or _right_elbow == null or _left_arm == null or _left_elbow == null:
		return
	_right_arm.rotation.x = 0.42 if _is_two_handed else 0.28
	_right_arm.rotation.z = -0.06
	_right_elbow.rotation.x = 1.05 if _is_two_handed else 1.18
	if _is_two_handed:
		_left_arm.rotation.x = 0.56
		_left_arm.rotation.z = 0.26
		_left_elbow.rotation.x = 1.02
	else:
		_left_arm.rotation.x = 0.06
		_left_arm.rotation.z = 0.06
		_left_elbow.rotation.x = 0.24


func set_nametag_visible(is_visible: bool) -> void:
	if _nametag != null:
		_nametag.visible = is_visible


func show_shout_callout(phrase: String, team_col: Color) -> void:
	if _shout_label == null or _is_dead:
		return
	_shout_label.text = "\"%s\"" % phrase
	_shout_label.modulate = team_col.lightened(0.35)
	_shout_label.visible = true
	_shout_timer = 2.2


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
		_body_pivot.position = Vector3(0.0, 0.16, 0.0)
		if _nametag != null:
			_nametag.visible = false
		if _shout_label != null:
			_shout_label.visible = false
			_shout_timer = 0.0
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

	if _shout_timer > 0.0:
		_shout_timer -= delta
		if _shout_label != null and is_instance_valid(_shout_label):
			if _shout_timer <= 0.0:
				_shout_label.visible = false
			elif _shout_timer < 0.5:
				_shout_label.modulate.a = clampf(_shout_timer / 0.5, 0.0, 1.0)

	if _is_dead or _body_pivot == null:
		return

	var blend := minf(1.0, delta * 14.0)
	var limb_blend := minf(1.0, delta * 12.0)

	# Walk cycle & subtle natural body bob
	var is_moving := horiz_speed > 0.4
	var swing := 0.0
	var bob_y := 0.0
	if is_moving:
		_walk_cycle += delta * (4.2 + horiz_speed * 1.1)
		swing = sin(_walk_cycle) * (0.34 if is_crouching else 0.56)
		bob_y = absf(sin(_walk_cycle)) * (0.015 if is_crouching else 0.032)

	# Authentic Slav Squat crouch: pelvis drops, knees bend deeply, heels stay flat on floor
	var target_pelvis_y := (-0.34 if is_crouching else 0.0) + bob_y
	_body_pivot.position.y = lerpf(_body_pivot.position.y, target_pelvis_y, blend)

	# Torso leans forward slightly in squat & twists subtly with stride
	var target_torso_pitch := -0.22 if is_crouching else (-0.04 if is_moving else 0.0)
	var target_torso_yaw := -swing * 0.16 if is_moving else 0.0
	if _torso_pivot != null:
		_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, target_torso_pitch, blend)
		_torso_pivot.rotation.y = lerpf(_torso_pivot.rotation.y, target_torso_yaw, limb_blend)

	# Head stays level (compensating torso lean) & tracks bot head-scan yaw
	if _head_pivot != null:
		_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, -target_torso_pitch * 0.85, blend)
		_head_pivot.rotation.y = lerp_angle(_head_pivot.rotation.y, _target_head_yaw, minf(1.0, delta * 8.0))

	# Articulated hips, knees, and feet
	var base_hip_x := 1.15 if is_crouching else 0.0
	var base_hip_y_splay := 0.16 if is_crouching else 0.0
	var base_knee_x := -1.75 if is_crouching else -0.06
	var base_foot_x := 0.60 if is_crouching else 0.06

	var l_hip_x := base_hip_x + swing
	var r_hip_x := base_hip_x - swing
	# Natural knee bend on the back-swing & lift of stride
	var l_knee_x := base_knee_x - (maxf(0.0, -swing) * 0.65 + maxf(0.0, swing) * 0.18 if not is_crouching else -swing * 0.35)
	var r_knee_x := base_knee_x - (maxf(0.0, swing) * 0.65 + maxf(0.0, -swing) * 0.18 if not is_crouching else swing * 0.35)

	_left_leg.rotation.x = lerpf(_left_leg.rotation.x, l_hip_x, limb_blend)
	_left_leg.rotation.y = lerpf(_left_leg.rotation.y, base_hip_y_splay, blend)
	_right_leg.rotation.x = lerpf(_right_leg.rotation.x, r_hip_x, limb_blend)
	_right_leg.rotation.y = lerpf(_right_leg.rotation.y, -base_hip_y_splay, blend)

	_left_knee.rotation.x = lerpf(_left_knee.rotation.x, l_knee_x, limb_blend)
	_right_knee.rotation.x = lerpf(_right_knee.rotation.x, r_knee_x, limb_blend)

	_left_foot.rotation.x = lerpf(_left_foot.rotation.x, base_foot_x, blend)
	_right_foot.rotation.x = lerpf(_right_foot.rotation.x, base_foot_x, blend)

	# Articulated shoulders & elbows
	# Right arm holds weapon/consumable ready in front
	var r_sh_x := (0.42 if _is_two_handed else 0.28) + swing * 0.12
	var r_el_x := 1.05 if _is_two_handed else 1.18
	_right_arm.rotation.x = lerpf(_right_arm.rotation.x, r_sh_x, limb_blend)
	_right_arm.rotation.z = lerpf(_right_arm.rotation.z, -0.06, blend)
	_right_elbow.rotation.x = lerpf(_right_elbow.rotation.x, r_el_x, limb_blend)

	# Left arm either supports two-handed firearm or swings naturally with stride
	var l_sh_x: float
	var l_sh_z: float
	var l_el_x: float
	if _is_two_handed:
		l_sh_x = 0.56 - swing * 0.08
		l_sh_z = 0.26
		l_el_x = 1.02
	else:
		l_sh_x = (-swing * 0.55) if is_moving else (0.28 if is_crouching else 0.06)
		l_sh_z = 0.06
		l_el_x = (0.36 + maxf(0.0, -swing) * 0.35) if is_moving else (0.62 if is_crouching else 0.24)

	_left_arm.rotation.x = lerpf(_left_arm.rotation.x, l_sh_x, limb_blend)
	_left_arm.rotation.z = lerpf(_left_arm.rotation.z, l_sh_z, blend)
	_left_elbow.rotation.x = lerpf(_left_elbow.rotation.x, l_el_x, limb_blend)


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
