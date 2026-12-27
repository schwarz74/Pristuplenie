class_name PickupItem
extends Area3D
## World pickup for randomly spawned firearms (M9, AK-47, Sawed-Off, Mosin)
## or healing consumables (Cigarettes, Vodka).
## Respawn intervals and initial spawn density are driven by GameState gameplay
## settings (configured from the Main Menu) and replicated over LAN by the Host.

signal state_changed(pickup_index: int, available: bool, item_id: int)
signal dropped_consumed(drop_id: int)

@export var is_weapon_pickup: bool = true

var pickup_index: int = -1
var weapon_id: GameConfig.WeaponId = GameConfig.WeaponId.AK47
var consumable_id: GameConfig.ConsumableId = GameConfig.ConsumableId.CIGARETTE
var is_dropped_weapon: bool = false
var custom_ammo: int = -1

var _visual_pivot: Node3D
var _ring_mesh: MeshInstance3D
var _label: Label3D
var _available: bool = true
var _respawn_timer: float = 0.0
var _drop_lifetime: float = 0.0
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
	_label.font = GameState.get_mono_font()
	_label.font_size = 26
	_label.pixel_size = 0.0075
	_label.outline_size = 6
	add_child(_label)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_bob_time = randf_range(0.0, TAU)
	if is_dropped_weapon:
		_apply_available_visual()
	elif NetworkManager.is_host():
		reset_for_round()
	else:
		_set_unavailable_visual()


func configure_as_drop(p_drop_id: int, p_weapon_id: GameConfig.WeaponId, p_ammo: int, lifetime: float = 40.0) -> void:
	is_weapon_pickup = true
	is_dropped_weapon = true
	pickup_index = p_drop_id
	weapon_id = p_weapon_id
	custom_ammo = maxi(1, p_ammo)
	_drop_lifetime = lifetime


func get_weapon_ammo_amount() -> int:
	if custom_ammo > 0:
		return custom_ammo
	return GameState.get_scaled_pickup_ammo(GameState.get_weapon(weapon_id))


func reset_for_round() -> void:
	if not NetworkManager.is_host():
		return
	# Apply configured spawn density so maps feel scarcer and more tactical
	if randf() <= GameState.pickup_spawn_density:
		roll_random_item()
	else:
		_set_unavailable_visual()
		var base_t := GameState.weapon_respawn_time if is_weapon_pickup else GameState.consumable_respawn_time
		_respawn_timer = randf_range(base_t * 0.35, base_t * 0.95)
		state_changed.emit(pickup_index, false, get_current_item_id())


func roll_random_item() -> void:
	if is_weapon_pickup:
		var pool := GameState.PICKUP_WEAPON_POOL
		weapon_id = pool[randi() % pool.size()]
	else:
		var pool := GameState.PICKUP_CONSUMABLE_POOL
		consumable_id = pool[randi() % pool.size()]
	_apply_available_visual()
	state_changed.emit(pickup_index, true, get_current_item_id())


func apply_network_state(available: bool, item_id: int) -> void:
	if available:
		if is_weapon_pickup:
			weapon_id = item_id as GameConfig.WeaponId
		else:
			consumable_id = item_id as GameConfig.ConsumableId
		_apply_available_visual()
	else:
		_set_unavailable_visual()


func get_current_item_id() -> int:
	return int(weapon_id) if is_weapon_pickup else int(consumable_id)


func is_available() -> bool:
	return _available


func _apply_available_visual() -> void:
	_available = true
	_respawn_timer = 0.0
	visible = true
	set_deferred("monitoring", true)

	for child: Node in _visual_pivot.get_children():
		child.queue_free()

	var glow_color: Color
	if is_weapon_pickup:
		var w_data := GameState.get_weapon(weapon_id)
		var mesh_node := WeaponViewmodel.build_weapon_mesh(weapon_id)
		mesh_node.scale = Vector3(1.55, 1.55, 1.55)
		_visual_pivot.add_child(mesh_node)
		glow_color = w_data.pickup_color
		_label.text = "%s (%d)" % [w_data.short_name, get_weapon_ammo_amount()]
		_label.modulate = glow_color.lightened(0.2)
	else:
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


func _set_unavailable_visual() -> void:
	_available = false
	visible = false
	set_deferred("monitoring", false)


func _process(delta: float) -> void:
	if not _available:
		if not is_dropped_weapon and NetworkManager.is_host() and _respawn_timer > 0.0:
			_respawn_timer -= delta
			if _respawn_timer <= 0.0:
				roll_random_item()
		return

	if is_dropped_weapon and NetworkManager.is_host() and _drop_lifetime > 0.0:
		_drop_lifetime -= delta
		if _drop_lifetime <= 0.0:
			_consume_pickup()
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

	# On a LAN client, track swap prompt locally; Host runs authoritative pickup collection
	if NetworkManager.is_online() and not NetworkManager.is_host():
		if combatant is PlayerController:
			(combatant as PlayerController).set_nearby_pickup(self)
		return

	if not try_collect(combatant, false):
		if combatant is PlayerController:
			(combatant as PlayerController).set_nearby_pickup(self)


func _on_body_exited(body: Node3D) -> void:
	if body is PlayerController:
		(body as PlayerController).clear_nearby_pickup(self)


func get_prompt_text(player: PlayerController) -> String:
	if not _available:
		return ""
	var key := GameState.get_action_bind_label("interact")
	if is_weapon_pickup:
		var w_data := GameState.get_weapon(weapon_id)
		if player.has_primary and player.get_primary_total_ammo() > 0:
			if player.primary_weapon_id == weapon_id:
				var max_ammo := GameState.get_scaled_max_ammo(w_data)
				if player.get_primary_total_ammo() >= max_ammo:
					return "%s AMMO FULL (%d/%d)" % [w_data.short_name, player.get_primary_total_ammo(), max_ammo]
				return "[%s] Take %s ammo (+%d)" % [key, w_data.short_name, get_weapon_ammo_amount()]
			return "[%s] Swap for %s (%d ammo)" % [
				key,
				w_data.display_name,
				get_weapon_ammo_amount(),
			]
	else:
		if player.has_consumable and player.held_consumable_id != consumable_id:
			var c_data := GameState.get_consumable(consumable_id)
			return "[%s] Swap for %s" % [key, c_data.display_name]
	return ""


func try_collect(combatant: Combatant, force_swap: bool) -> bool:
	if not _available or not combatant.is_alive:
		return false
	if NetworkManager.is_online() and not NetworkManager.is_host():
		return false

	var collected := false
	if is_weapon_pickup:
		collected = combatant.try_pickup_weapon(weapon_id, force_swap, custom_ammo)
	else:
		collected = combatant.try_pickup_consumable(consumable_id, force_swap)

	if collected:
		if combatant is PlayerController:
			(combatant as PlayerController).clear_nearby_pickup(self)
		_consume_pickup()
		return true
	return false


func _consume_pickup() -> void:
	_set_unavailable_visual()
	if is_dropped_weapon:
		dropped_consumed.emit(pickup_index)
		queue_free()
		return
	var base_t := GameState.weapon_respawn_time if is_weapon_pickup else GameState.consumable_respawn_time
	_respawn_timer = randf_range(base_t * 0.80, base_t * 1.25)
	state_changed.emit(pickup_index, false, get_current_item_id())
