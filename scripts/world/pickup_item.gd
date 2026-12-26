class_name PickupItem
extends Area3D
## World pickup for randomly spawned firearms (M9, AK-47, Sawed-Off, Mosin)
## or healing consumables (Cigarettes, Vodka). Respawns with a fresh random roll.

@export var is_weapon_pickup: bool = true

var weapon_id: GameConfig.WeaponId = GameConfig.WeaponId.AK47
var consumable_id: GameConfig.ConsumableId = GameConfig.ConsumableId.CIGARETTE

var _visual_pivot: Node3D
var _ring_mesh: MeshInstance3D
var _label: Label3D
var _available: bool = true
var _respawn_timer: float = 0.0
var _bob_time: float = 0.0


func _ready() -> void:
	collision_layer = GameConfig.LAYER_PICKUP
	collision_mask = GameConfig.LAYER_COMBATANT
	monitoring = true
	monitorable = false

	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.05
	col.shape = sphere
	col.position = Vector3(0.0, 0.55, 0.0)
	add_child(col)

	_visual_pivot = Node3D.new()
	_visual_pivot.position = Vector3(0.0, 0.65, 0.0)
	add_child(_visual_pivot)

	# Retro PS2 glowing pickup base ring
	_ring_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.55
	cyl.bottom_radius = 0.55
	cyl.height = 0.04
	cyl.radial_segments = 12
	_ring_mesh.mesh = cyl
	_ring_mesh.position = Vector3(0.0, 0.03, 0.0)
	add_child(_ring_mesh)

	_label = Label3D.new()
	_label.position = Vector3(0.0, 1.32, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 26
	_label.pixel_size = 0.0075
	_label.outline_size = 6
	add_child(_label)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_bob_time = randf_range(0.0, TAU)
	roll_random_item()


func roll_random_item() -> void:
	_available = true
	_respawn_timer = 0.0
	visible = true
	monitoring = true

	for child: Node in _visual_pivot.get_children():
		child.queue_free()

	var glow_color: Color
	if is_weapon_pickup:
		var pool := GameState.PICKUP_WEAPON_POOL
		weapon_id = pool[randi() % pool.size()]
		var w_data := GameState.get_weapon(weapon_id)
		var mesh_node := WeaponViewmodel.build_weapon_mesh(weapon_id)
		mesh_node.scale = Vector3(1.55, 1.55, 1.55)
		_visual_pivot.add_child(mesh_node)
		glow_color = w_data.pickup_color
		_label.text = "%s (%d)" % [w_data.short_name, w_data.pickup_total_ammo]
		_label.modulate = glow_color.lightened(0.2)
	else:
		var pool := GameState.PICKUP_CONSUMABLE_POOL
		consumable_id = pool[randi() % pool.size()]
		var c_data := GameState.get_consumable(consumable_id)
		var mesh_node := WeaponViewmodel.build_consumable_mesh(consumable_id)
		mesh_node.scale = Vector3(2.2, 2.2, 2.2)
		_visual_pivot.add_child(mesh_node)
		glow_color = c_data.pickup_color
		_label.text = c_data.short_name
		_label.modulate = glow_color.lightened(0.25)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = Color(glow_color.r, glow_color.g, glow_color.b, 0.55)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mesh.material_override = ring_mat


func reset_for_round() -> void:
	roll_random_item()


func _process(delta: float) -> void:
	if not _available:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			roll_random_item()
		return

	_bob_time += delta * 2.4
	_visual_pivot.rotation.y += delta * 1.65
	_visual_pivot.position.y = 0.68 + sin(_bob_time) * 0.12


func _on_body_entered(body: Node3D) -> void:
	if not _available or not (body is Combatant):
		return
	var combatant := body as Combatant
	if not combatant.is_alive:
		return

	if not try_collect(combatant, false):
		# Human already holds a loaded firearm -> allow [E] swap prompt
		if is_weapon_pickup and combatant is PlayerController:
			(combatant as PlayerController).set_nearby_weapon_pickup(self)


func _on_body_exited(body: Node3D) -> void:
	if body is PlayerController:
		(body as PlayerController).clear_nearby_weapon_pickup(self)


func get_prompt_text(player: PlayerController) -> String:
	if not _available or not is_weapon_pickup:
		return ""
	var w_data := GameState.get_weapon(weapon_id)
	if player.has_primary and player.get_primary_total_ammo() > 0:
		return "[E] Swap for %s (%d ammo)" % [w_data.display_name, w_data.pickup_total_ammo]
	return ""


func try_collect(combatant: Combatant, force_swap: bool) -> bool:
	if not _available or not combatant.is_alive:
		return false

	var collected := false
	if is_weapon_pickup:
		collected = combatant.try_pickup_weapon(weapon_id, force_swap)
	else:
		collected = combatant.try_pickup_consumable(consumable_id)

	if collected:
		if combatant is PlayerController:
			(combatant as PlayerController).clear_nearby_weapon_pickup(self)
		_consume_pickup()
		return true
	return false


func _consume_pickup() -> void:
	_available = false
	visible = false
	monitoring = false
	if is_weapon_pickup:
		_respawn_timer = randf_range(GameConfig.WEAPON_PICKUP_RESPAWN_MIN, GameConfig.WEAPON_PICKUP_RESPAWN_MAX)
	else:
		_respawn_timer = randf_range(GameConfig.CONSUMABLE_PICKUP_RESPAWN_MIN, GameConfig.CONSUMABLE_PICKUP_RESPAWN_MAX)
