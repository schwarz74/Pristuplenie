extends Node
## Autoload singleton ("GameState").
## Holds match configuration, weapon/consumable/map registries, user settings,
## and guarantees all required InputMap actions exist at runtime.

var selected_mode: GameConfig.GameMode = GameConfig.GameMode.FREE_FOR_ALL
var selected_map_id: String = "courtyard"
var player_team: GameConfig.Team = GameConfig.Team.GOPNIKS
var player_name: String = "Player"

# User-configurable settings
var mouse_sensitivity: float = 0.0024
var ps2_filter_enabled: bool = true
var master_volume_db: float = -4.0

# Data registries (populated once in _ready)
var weapons: Dictionary = {}       # GameConfig.WeaponId -> WeaponData
var consumables: Dictionary = {}   # GameConfig.ConsumableId -> ConsumableData
var maps: Array[Dictionary] = []   # List of registered map descriptors

const PICKUP_WEAPON_POOL: Array[GameConfig.WeaponId] = [
	GameConfig.WeaponId.M9_BERETTA,
	GameConfig.WeaponId.AK47,
	GameConfig.WeaponId.SAWED_OFF,
	GameConfig.WeaponId.MOSIN,
]

const PICKUP_CONSUMABLE_POOL: Array[GameConfig.ConsumableId] = [
	GameConfig.ConsumableId.CIGARETTE,
	GameConfig.ConsumableId.CIGARETTE,
	GameConfig.ConsumableId.VODKA,
]


func _ready() -> void:
	_ensure_input_actions()
	_register_weapons()
	_register_consumables()
	_register_maps()
	AudioServer.set_bus_volume_db(0, master_volume_db)


func get_weapon(weapon_id: GameConfig.WeaponId) -> WeaponData:
	return weapons.get(weapon_id, weapons[GameConfig.WeaponId.BUTTERFLY_KNIFE])


func get_consumable(consumable_id: GameConfig.ConsumableId) -> ConsumableData:
	return consumables.get(consumable_id, consumables[GameConfig.ConsumableId.CIGARETTE])


func get_map_info(map_id: String) -> Dictionary:
	for entry: Dictionary in maps:
		if entry["id"] == map_id:
			return entry
	return maps[0]


func get_starting_melee_for_team(team: GameConfig.Team) -> GameConfig.WeaponId:
	if team == GameConfig.Team.COPS:
		return GameConfig.WeaponId.POLICE_BATON
	return GameConfig.WeaponId.BUTTERFLY_KNIFE


func _register_weapons() -> void:
	# 1. Butterfly Knife (Gopnik starter melee)
	var knife := WeaponData.new()
	knife.id = GameConfig.WeaponId.BUTTERFLY_KNIFE
	knife.display_name = "Butterfly Knife"
	knife.short_name = "BALISONG"
	knife.is_melee = true
	knife.is_automatic = false
	knife.damage = 42.0
	knife.headshot_multiplier = 1.4
	knife.max_range = 2.35
	knife.fire_interval = 0.42
	knife.recoil_pitch = 0.6
	knife.recoil_kick = 0.14
	knife.sound_key = "knife_swing"
	knife.pickup_color = Color(0.75, 0.78, 0.82)
	knife.bot_preferred_range = 2.0
	weapons[knife.id] = knife

	# 2. Police Baton PR-73 (Russian Cop starter melee)
	var baton := WeaponData.new()
	baton.id = GameConfig.WeaponId.POLICE_BATON
	baton.display_name = "Police Baton"
	baton.short_name = "BATON"
	baton.is_melee = true
	baton.is_automatic = false
	baton.damage = 48.0
	baton.headshot_multiplier = 1.35
	baton.max_range = 2.65
	baton.fire_interval = 0.54
	baton.recoil_pitch = 0.9
	baton.recoil_kick = 0.16
	baton.sound_key = "baton_swing"
	baton.pickup_color = Color(0.22, 0.24, 0.30)
	baton.bot_preferred_range = 2.2
	weapons[baton.id] = baton

	# 3. M9 Beretta Pistol (Pickup)
	var m9 := WeaponData.new()
	m9.id = GameConfig.WeaponId.M9_BERETTA
	m9.display_name = "M9 Beretta"
	m9.short_name = "M9"
	m9.is_melee = false
	m9.is_automatic = false
	m9.damage = 28.0
	m9.headshot_multiplier = 1.85
	m9.pellets = 1
	m9.spread_deg = 1.2
	m9.max_range = 75.0
	m9.fire_interval = 0.17
	m9.reload_time = 1.35
	m9.recoil_pitch = 1.4
	m9.recoil_kick = 0.08
	m9.mag_size = 15
	m9.pickup_total_ammo = 24
	m9.sound_key = "m9_shot"
	m9.pickup_color = Color(0.55, 0.65, 0.82)
	m9.tracer_color = Color(1.0, 0.92, 0.62)
	m9.bot_preferred_range = 16.0
	weapons[m9.id] = m9

	# 4. AK-47 Rifle (Pickup)
	var ak := WeaponData.new()
	ak.id = GameConfig.WeaponId.AK47
	ak.display_name = "AK-47"
	ak.short_name = "AK-47"
	ak.is_melee = false
	ak.is_automatic = true
	ak.damage = 24.0
	ak.headshot_multiplier = 1.8
	ak.pellets = 1
	ak.spread_deg = 2.4
	ak.max_range = 95.0
	ak.fire_interval = 0.105
	ak.reload_time = 2.0
	ak.recoil_pitch = 1.55
	ak.recoil_kick = 0.09
	ak.mag_size = 30
	ak.pickup_total_ammo = 36
	ak.sound_key = "ak47_shot"
	ak.pickup_color = Color(0.88, 0.62, 0.25)
	ak.tracer_color = Color(1.0, 0.84, 0.42)
	ak.bot_preferred_range = 20.0
	weapons[ak.id] = ak

	# 5. Sawed-Off Shotgun (Pickup)
	var shotty := WeaponData.new()
	shotty.id = GameConfig.WeaponId.SAWED_OFF
	shotty.display_name = "Sawed-Off Shotgun"
	shotty.short_name = "OBREZ"
	shotty.is_melee = false
	shotty.is_automatic = false
	shotty.damage = 14.5
	shotty.headshot_multiplier = 1.5
	shotty.pellets = 8
	shotty.spread_deg = 6.8
	shotty.max_range = 28.0
	shotty.fire_interval = 0.45
	shotty.reload_time = 1.75
	shotty.recoil_pitch = 4.2
	shotty.recoil_kick = 0.18
	shotty.mag_size = 2
	shotty.pickup_total_ammo = 6
	shotty.sound_key = "shotgun_shot"
	shotty.pickup_color = Color(0.86, 0.36, 0.24)
	shotty.tracer_color = Color(1.0, 0.72, 0.35)
	shotty.bot_preferred_range = 8.5
	weapons[shotty.id] = shotty

	# 6. Mosin-Nagant Rifle (Pickup)
	var mosin := WeaponData.new()
	mosin.id = GameConfig.WeaponId.MOSIN
	mosin.display_name = "Mosin-Nagant"
	mosin.short_name = "MOSIN"
	mosin.is_melee = false
	mosin.is_automatic = false
	mosin.damage = 76.0
	mosin.headshot_multiplier = 2.0
	mosin.pellets = 1
	mosin.spread_deg = 0.25
	mosin.max_range = 140.0
	mosin.fire_interval = 1.05
	mosin.reload_time = 2.2
	mosin.recoil_pitch = 4.6
	mosin.recoil_kick = 0.20
	mosin.mag_size = 5
	mosin.pickup_total_ammo = 6
	mosin.sound_key = "mosin_shot"
	mosin.pickup_color = Color(0.68, 0.84, 0.42)
	mosin.tracer_color = Color(1.0, 0.96, 0.78)
	mosin.bot_preferred_range = 26.0
	weapons[mosin.id] = mosin


func _register_consumables() -> void:
	var cigs := ConsumableData.new()
	cigs.id = GameConfig.ConsumableId.CIGARETTE
	cigs.display_name = "Cigarettes"
	cigs.short_name = "CIGS"
	cigs.heal_amount = 25.0
	cigs.use_duration = 1.5
	cigs.move_speed_multiplier = 0.82
	cigs.sound_key = "cigarette"
	cigs.pickup_color = Color(0.92, 0.34, 0.24)
	cigs.description = "Quick smoke (+25 HP in 1.5s)"
	consumables[cigs.id] = cigs

	var vodka := ConsumableData.new()
	vodka.id = GameConfig.ConsumableId.VODKA
	vodka.display_name = "Vodka"
	vodka.short_name = "VODKA"
	vodka.heal_amount = 100.0
	vodka.use_duration = 4.5
	vodka.move_speed_multiplier = 0.42
	vodka.sound_key = "vodka"
	vodka.pickup_color = Color(0.55, 0.88, 0.95)
	vodka.description = "Full heal (+100 HP in 4.5s, vulnerable)"
	consumables[vodka.id] = vodka


func _register_maps() -> void:
	maps = [
		{
			"id": "courtyard",
			"name": "Dvor (Courtyard)",
			"subtitle": "Soviet Playground Enclosed by Panel Blocks",
			"scene_path": "res://scenes/maps/map_courtyard.tscn",
		},
		{
			"id": "apartments",
			"name": "Khrushchevka (Interior)",
			"subtitle": "One-Story Soviet Flats with Prokhodnyye Rooms",
			"scene_path": "res://scenes/maps/map_apartments.tscn",
		},
	]


func _ensure_input_actions() -> void:
	_bind_key("move_forward", KEY_W)
	_bind_key("move_back", KEY_S)
	_bind_key("move_left", KEY_A)
	_bind_key("move_right", KEY_D)
	_bind_key("jump", KEY_SPACE)
	_bind_key("sprint", KEY_SHIFT)
	_bind_key("crouch", KEY_CTRL)
	_bind_key("reload", KEY_R)
	_bind_key("interact", KEY_E)
	_bind_key("slot_melee", KEY_1)
	_bind_key("slot_primary", KEY_2)
	_bind_key("use_cigarette", KEY_3)
	_bind_key("use_cigarette", KEY_C)
	_bind_key("use_vodka", KEY_4)
	_bind_key("use_vodka", KEY_V)
	_bind_key("scoreboard", KEY_TAB)
	_bind_key("pause", KEY_ESCAPE)
	_bind_mouse("fire", MOUSE_BUTTON_LEFT)
	_bind_mouse("alt_action", MOUSE_BUTTON_RIGHT)


func _bind_key(action_name: String, keycode: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for existing: InputEvent in InputMap.action_get_events(action_name):
		if existing is InputEventKey and (existing as InputEventKey).physical_keycode == keycode:
			return
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action_name, ev)


func _bind_mouse(action_name: String, button: MouseButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for existing: InputEvent in InputMap.action_get_events(action_name):
		if existing is InputEventMouseButton and (existing as InputEventMouseButton).button_index == button:
			return
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action_name, ev)
