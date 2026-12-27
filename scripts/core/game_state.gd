extends Node
## Autoload singleton ("GameState").
## Holds match configuration, Main Menu gameplay settings (synced across LAN),
## persistent user preferences & rebindable keybinds (saved to user://settings.cfg),
## and weapon/consumable/map registries.

signal keybinds_changed()

const SETTINGS_PATH: String = "user://pristuplenie_settings.cfg"

var selected_mode: GameConfig.GameMode = GameConfig.GameMode.FREE_FOR_ALL
var selected_map_id: String = "courtyard"
var player_team: GameConfig.Team = GameConfig.Team.GOPNIKS
var player_name: String = "Player"

# User local preferences (saved automatically to user://pristuplenie_settings.cfg)
var mouse_sensitivity: float = 0.0024
var ps2_filter_enabled: bool = true
var resolution_index: int = 2 # Default 1280x720
var display_mode: GameConfig.DisplayMode = GameConfig.DisplayMode.WINDOWED
var master_volume: float = 0.80 # Linear 0.0 .. 1.0
var music_volume: float = 0.65  # Linear 0.0 .. 1.0
var fx_volume: float = 0.85     # Linear 0.0 .. 1.0

# Gameplay settings (altered ONLY from Main Menu -> Gameplay Settings tab;
# broadcast by the Host to all LAN peers when launching a match).
var weapon_respawn_time: float = GameConfig.WEAPON_RESPAWN_BASE
var consumable_respawn_time: float = GameConfig.CONSUMABLE_RESPAWN_BASE
var pickup_spawn_density: float = GameConfig.PICKUP_SPAWN_DENSITY
var ammo_multiplier: float = GameConfig.AMMO_MULTIPLIER
var max_players: int = GameConfig.MAX_PLAYERS
var bot_count: int = GameConfig.DEFAULT_BOT_COUNT
var starting_health: float = GameConfig.MAX_HEALTH
var ffa_match_duration: float = GameConfig.FFA_MATCH_DURATION
var ffa_respawn_time: float = GameConfig.FFA_RESPAWN_TIME
var tdm_round_duration: float = GameConfig.TDM_ROUND_DURATION
var tdm_rounds_to_win: int = GameConfig.TDM_ROUNDS_TO_WIN
var fill_empty_slots_with_bots: bool = true
var bot_difficulty: GameConfig.BotDifficulty = GameConfig.DEFAULT_BOT_DIFFICULTY

# Data registries (populated once in _ready)
var weapons: Dictionary = {}       # GameConfig.WeaponId -> WeaponData
var consumables: Dictionary = {}   # GameConfig.ConsumableId -> ConsumableData
var maps: Array[Dictionary] = []   # List of registered map descriptors
var _title_font: Font = null
var _mono_font: Font = null

# Rebindable action definitions (order displayed in the Main Menu Controls tab)
const REBINDABLE_ACTIONS: Array[Dictionary] = [
	{"action": "move_forward", "label": "Move Forward", "type": "key", "code": KEY_W},
	{"action": "move_back", "label": "Move Backward", "type": "key", "code": KEY_S},
	{"action": "move_left", "label": "Strafe Left", "type": "key", "code": KEY_A},
	{"action": "move_right", "label": "Strafe Right", "type": "key", "code": KEY_D},
	{"action": "jump", "label": "Jump", "type": "key", "code": KEY_SPACE},
	{"action": "sprint", "label": "Sprint", "type": "key", "code": KEY_SHIFT},
	{"action": "crouch", "label": "Crouch (Slav Squat)", "type": "key", "code": KEY_CTRL},
	{"action": "fire", "label": "Fire / Melee Slash", "type": "mouse", "code": MOUSE_BUTTON_LEFT},
	{"action": "zoom", "label": "Zoom In / Aim", "type": "mouse", "code": MOUSE_BUTTON_RIGHT},
	{"action": "reload", "label": "Reload Weapon", "type": "key", "code": KEY_R},
	{"action": "interact", "label": "Swap Firearm / Interact", "type": "key", "code": KEY_E},
	{"action": "slot_melee", "label": "Equip Melee Weapon", "type": "key", "code": KEY_1},
	{"action": "slot_primary", "label": "Equip Picked-Up Firearm", "type": "key", "code": KEY_2},
	{"action": "use_consumable", "label": "Use Cigarette / Vodka", "type": "key", "code": KEY_C},
	{"action": "scoreboard", "label": "Scoreboard (Hold)", "type": "key", "code": KEY_TAB},
]

const PICKUP_WEAPON_POOL: Array[GameConfig.WeaponId] = [
	GameConfig.WeaponId.M9_BERETTA,
	GameConfig.WeaponId.MP38,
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
	_apply_default_input_actions()
	_ensure_audio_buses()
	load_user_settings()
	apply_video_settings()
	apply_audio_settings()
	_register_weapons()
	_register_consumables()
	_register_maps()


func _ensure_audio_buses() -> void:
	if AudioServer.get_bus_index("FX") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "FX")
		AudioServer.set_bus_send(idx, "Master")


func apply_audio_settings() -> void:
	_ensure_audio_buses()
	master_volume = clampf(master_volume, 0.0, 1.0)
	music_volume = clampf(music_volume, 0.0, 1.0)
	fx_volume = clampf(fx_volume, 0.0, 1.0)

	# Master bus (bus 0) scales both music and sound effects
	AudioServer.set_bus_mute(0, master_volume <= 0.001)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0005, master_volume)))

	# FX bus scales all 2D & 3D synthesized sound effects
	var fx_idx := AudioServer.get_bus_index("FX")
	if fx_idx != -1:
		AudioServer.set_bus_mute(fx_idx, fx_volume <= 0.001)
		AudioServer.set_bus_volume_db(fx_idx, linear_to_db(maxf(0.0005, fx_volume)))

	# MusicPlayer handles its own smooth crossfade volume
	var mp := get_tree().root.get_node_or_null("MusicPlayer") if get_tree() != null else null
	if mp != null and mp.has_method("set_music_volume"):
		mp.call("set_music_volume", music_volume)


func reset_audio_defaults() -> void:
	master_volume = 0.80
	music_volume = 0.65
	fx_volume = 0.85
	apply_audio_settings()
	save_user_settings()


func apply_video_settings() -> void:
	var idx := clampi(resolution_index, 0, GameConfig.VIDEO_RESOLUTIONS.size() - 1)
	resolution_index = idx
	var res: Vector2i = GameConfig.VIDEO_RESOLUTIONS[idx]
	var win := get_window()
	if win == null:
		return

	match display_mode:
		GameConfig.DisplayMode.WINDOWED:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(res)
			var screen_idx := DisplayServer.window_get_current_screen()
			var screen_pos := DisplayServer.screen_get_position(screen_idx)
			var screen_sz := DisplayServer.screen_get_size(screen_idx)
			var centered := screen_pos + (screen_sz - res) / 2
			DisplayServer.window_set_position(Vector2i(maxi(screen_pos.x, centered.x), maxi(screen_pos.y + 30, centered.y)))
		GameConfig.DisplayMode.BORDERLESS_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		GameConfig.DisplayMode.FULLSCREEN:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)


func reset_gameplay_defaults() -> void:
	weapon_respawn_time = GameConfig.WEAPON_RESPAWN_BASE
	consumable_respawn_time = GameConfig.CONSUMABLE_RESPAWN_BASE
	pickup_spawn_density = GameConfig.PICKUP_SPAWN_DENSITY
	ammo_multiplier = GameConfig.AMMO_MULTIPLIER
	max_players = GameConfig.MAX_PLAYERS
	bot_count = GameConfig.DEFAULT_BOT_COUNT
	starting_health = GameConfig.MAX_HEALTH
	ffa_match_duration = GameConfig.FFA_MATCH_DURATION
	ffa_respawn_time = GameConfig.FFA_RESPAWN_TIME
	tdm_round_duration = GameConfig.TDM_ROUND_DURATION
	tdm_rounds_to_win = GameConfig.TDM_ROUNDS_TO_WIN
	fill_empty_slots_with_bots = true
	bot_difficulty = GameConfig.DEFAULT_BOT_DIFFICULTY


func serialize_match_settings() -> Dictionary:
	return {
		"mode": int(selected_mode),
		"map_id": selected_map_id,
		"weapon_respawn_time": weapon_respawn_time,
		"consumable_respawn_time": consumable_respawn_time,
		"pickup_spawn_density": pickup_spawn_density,
		"ammo_multiplier": ammo_multiplier,
		"max_players": max_players,
		"bot_count": bot_count,
		"starting_health": starting_health,
		"ffa_match_duration": ffa_match_duration,
		"ffa_respawn_time": ffa_respawn_time,
		"tdm_round_duration": tdm_round_duration,
		"tdm_rounds_to_win": tdm_rounds_to_win,
		"fill_bots": fill_empty_slots_with_bots,
		"bot_difficulty": int(bot_difficulty),
	}


func apply_match_settings(data: Dictionary) -> void:
	selected_mode = int(data.get("mode", int(GameConfig.GameMode.FREE_FOR_ALL))) as GameConfig.GameMode
	selected_map_id = str(data.get("map_id", "courtyard"))
	weapon_respawn_time = float(data.get("weapon_respawn_time", GameConfig.WEAPON_RESPAWN_BASE))
	consumable_respawn_time = float(data.get("consumable_respawn_time", GameConfig.CONSUMABLE_RESPAWN_BASE))
	pickup_spawn_density = float(data.get("pickup_spawn_density", GameConfig.PICKUP_SPAWN_DENSITY))
	ammo_multiplier = float(data.get("ammo_multiplier", GameConfig.AMMO_MULTIPLIER))
	max_players = int(data.get("max_players", GameConfig.MAX_PLAYERS))
	bot_count = clampi(int(data.get("bot_count", GameConfig.DEFAULT_BOT_COUNT)), GameConfig.MIN_BOT_COUNT, GameConfig.MAX_BOT_COUNT)
	starting_health = float(data.get("starting_health", GameConfig.MAX_HEALTH))
	ffa_match_duration = float(data.get("ffa_match_duration", GameConfig.FFA_MATCH_DURATION))
	ffa_respawn_time = float(data.get("ffa_respawn_time", GameConfig.FFA_RESPAWN_TIME))
	tdm_round_duration = float(data.get("tdm_round_duration", GameConfig.TDM_ROUND_DURATION))
	tdm_rounds_to_win = int(data.get("tdm_rounds_to_win", GameConfig.TDM_ROUNDS_TO_WIN))
	fill_empty_slots_with_bots = bool(data.get("fill_bots", true))
	var raw_diff := clampi(int(data.get("bot_difficulty", int(GameConfig.DEFAULT_BOT_DIFFICULTY))), 0, 1)
	bot_difficulty = raw_diff as GameConfig.BotDifficulty


# ============================================================================
# REBINDABLE KEYBINDS & PERSISTENT USER SETTINGS
# ============================================================================

func set_action_bind(action_name: String, event: InputEvent) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	InputMap.action_erase_events(action_name)

	if event is InputEventKey:
		var ev := InputEventKey.new()
		var src := event as InputEventKey
		ev.physical_keycode = src.physical_keycode if src.physical_keycode != KEY_NONE else src.keycode
		InputMap.action_add_event(action_name, ev)
	elif event is InputEventMouseButton:
		var ev := InputEventMouseButton.new()
		ev.button_index = (event as InputEventMouseButton).button_index
		InputMap.action_add_event(action_name, ev)

	save_user_settings()
	keybinds_changed.emit()


func reset_default_keybinds() -> void:
	_apply_default_input_actions()
	save_user_settings()
	keybinds_changed.emit()


func get_action_bind_label(action_name: String) -> String:
	if not InputMap.has_action(action_name):
		return "?"
	var events := InputMap.action_get_events(action_name)
	if events.is_empty():
		return "UNBOUND"
	var first := events[0]
	if first is InputEventKey:
		var k := first as InputEventKey
		var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		return OS.get_keycode_string(code).to_upper()
	if first is InputEventMouseButton:
		match (first as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				return "LMB"
			MOUSE_BUTTON_RIGHT:
				return "RMB"
			MOUSE_BUTTON_MIDDLE:
				return "MMB"
			MOUSE_BUTTON_XBUTTON1:
				return "MOUSE4"
			MOUSE_BUTTON_XBUTTON2:
				return "MOUSE5"
			_:
				return "MOUSE%d" % int((first as InputEventMouseButton).button_index)
	return "?"


func save_user_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("user", "player_name", player_name)
	cfg.set_value("user", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "fx_volume", fx_volume)
	cfg.set_value("video", "ps2_filter_enabled", ps2_filter_enabled)
	cfg.set_value("video", "resolution_index", resolution_index)
	cfg.set_value("video", "display_mode", int(display_mode))

	for item: Dictionary in REBINDABLE_ACTIONS:
		var act: String = item["action"]
		if not InputMap.has_action(act):
			continue
		var evs := InputMap.action_get_events(act)
		if evs.is_empty():
			continue
		var first := evs[0]
		if first is InputEventKey:
			var k := first as InputEventKey
			var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
			cfg.set_value("keybinds", act, "key:%d" % int(code))
		elif first is InputEventMouseButton:
			cfg.set_value("keybinds", act, "mouse:%d" % int((first as InputEventMouseButton).button_index))

	cfg.save(SETTINGS_PATH)


func load_user_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	player_name = str(cfg.get_value("user", "player_name", player_name))
	mouse_sensitivity = float(cfg.get_value("user", "mouse_sensitivity", mouse_sensitivity))
	master_volume = clampf(float(cfg.get_value("audio", "master_volume", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", cfg.get_value("user", "music_volume", music_volume))), 0.0, 1.0)
	fx_volume = clampf(float(cfg.get_value("audio", "fx_volume", fx_volume)), 0.0, 1.0)
	ps2_filter_enabled = bool(cfg.get_value("video", "ps2_filter_enabled", cfg.get_value("user", "ps2_filter_enabled", ps2_filter_enabled)))
	resolution_index = clampi(int(cfg.get_value("video", "resolution_index", resolution_index)), 0, GameConfig.VIDEO_RESOLUTIONS.size() - 1)
	display_mode = clampi(int(cfg.get_value("video", "display_mode", int(display_mode))), 0, 2) as GameConfig.DisplayMode

	if cfg.has_section("keybinds"):
		for item: Dictionary in REBINDABLE_ACTIONS:
			var act: String = item["action"]
			if not cfg.has_section_key("keybinds", act):
				continue
			var raw := str(cfg.get_value("keybinds", act, ""))
			var parts := raw.split(":")
			if parts.size() != 2:
				continue
			var kind := parts[0]
			var code := int(parts[1])
			InputMap.action_erase_events(act)
			if kind == "key":
				var ev := InputEventKey.new()
				ev.physical_keycode = code as Key
				InputMap.action_add_event(act, ev)
			elif kind == "mouse":
				var ev := InputEventMouseButton.new()
				ev.button_index = code as MouseButton
				InputMap.action_add_event(act, ev)


func _apply_default_input_actions() -> void:
	for item: Dictionary in REBINDABLE_ACTIONS:
		var act: String = item["action"]
		if not InputMap.has_action(act):
			InputMap.add_action(act)
		InputMap.action_erase_events(act)
		if item["type"] == "key":
			var ev := InputEventKey.new()
			ev.physical_keycode = int(item["code"]) as Key
			InputMap.action_add_event(act, ev)
		else:
			var ev := InputEventMouseButton.new()
			ev.button_index = int(item["code"]) as MouseButton
			InputMap.action_add_event(act, ev)

	# Non-rebindable system actions
	if not InputMap.has_action("pause"):
		InputMap.add_action("pause")
	InputMap.action_erase_events("pause")
	_append_key("pause", KEY_ESCAPE)


func _append_key(action_name: String, keycode: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action_name, ev)


# ============================================================================
# DATA QUERIES & REGISTRIES
# ============================================================================

func get_title_font() -> Font:
	## Heavy Soviet-poster / PS2 cover-art condensed display font (supports Latin + Cyrillic).
	if _title_font == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Impact", "Bahnschrift", "Arial Black", "Consolas"])
		sf.font_weight = 800
		sf.font_stretch = 80
		sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		var fv := FontVariation.new()
		fv.base_font = sf
		fv.spacing_glyph = 3
		_title_font = fv
	return _title_font


func get_mono_font() -> Font:
	## Crisp retro PS2 military/terminal monospace font for HUD counters & keybind badges.
	if _mono_font == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Consolas", "Lucida Console", "Courier New"])
		sf.font_weight = 700
		sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		var fv := FontVariation.new()
		fv.base_font = sf
		fv.spacing_glyph = 1
		_mono_font = fv
	return _mono_font


func get_scaled_pickup_ammo(w_data: WeaponData) -> int:
	if w_data.is_melee:
		return 0
	return maxi(1, int(roundf(float(w_data.pickup_total_ammo) * ammo_multiplier)))


func get_scaled_max_ammo(w_data: WeaponData) -> int:
	if w_data.is_melee:
		return 0
	var scaled_pickup := get_scaled_pickup_ammo(w_data)
	return maxi(scaled_pickup, int(roundf(float(w_data.max_total_ammo) * ammo_multiplier)))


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
	knife.zoom_fov = 58.0
	weapons[knife.id] = knife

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
	baton.zoom_fov = 58.0
	weapons[baton.id] = baton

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
	m9.max_range = 85.0
	m9.fire_interval = 0.17
	m9.reload_time = 1.35
	m9.recoil_pitch = 1.4
	m9.recoil_kick = 0.08
	m9.mag_size = 15
	m9.pickup_total_ammo = 24
	m9.max_total_ammo = 75
	m9.zoom_fov = 60.0
	m9.sound_key = "m9_shot"
	m9.pickup_color = Color(0.55, 0.65, 0.82)
	m9.tracer_color = Color(1.0, 0.92, 0.62)
	m9.bot_preferred_range = 18.0
	weapons[m9.id] = m9

	var mp38 := WeaponData.new()
	mp38.id = GameConfig.WeaponId.MP38
	mp38.display_name = "MP-38"
	mp38.short_name = "MP-38"
	mp38.is_melee = false
	mp38.is_automatic = true
	mp38.damage = 22.0
	mp38.headshot_multiplier = 1.75
	mp38.pellets = 1
	mp38.spread_deg = 1.05
	mp38.max_range = 92.0
	mp38.fire_interval = 0.145
	mp38.reload_time = 1.85
	mp38.recoil_pitch = 0.50
	mp38.recoil_kick = 0.040
	mp38.mag_size = 32
	mp38.pickup_total_ammo = 40
	mp38.max_total_ammo = 128
	mp38.zoom_fov = 58.0
	mp38.sound_key = "mp38_shot"
	mp38.pickup_color = Color(0.48, 0.78, 0.72)
	mp38.tracer_color = Color(1.0, 0.90, 0.56)
	mp38.bot_preferred_range = 20.0
	weapons[mp38.id] = mp38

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
	ak.max_range = 115.0
	ak.fire_interval = 0.105
	ak.reload_time = 2.0
	ak.recoil_pitch = 1.55
	ak.recoil_kick = 0.09
	ak.mag_size = 30
	ak.pickup_total_ammo = 36
	ak.max_total_ammo = 120
	ak.zoom_fov = 54.0
	ak.sound_key = "ak47_shot"
	ak.pickup_color = Color(0.88, 0.62, 0.25)
	ak.tracer_color = Color(1.0, 0.84, 0.42)
	ak.bot_preferred_range = 24.0
	weapons[ak.id] = ak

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
	shotty.max_range = 30.0
	shotty.fire_interval = 0.45
	shotty.reload_time = 1.75
	shotty.recoil_pitch = 4.2
	shotty.recoil_kick = 0.18
	shotty.mag_size = 2
	shotty.pickup_total_ammo = 6
	shotty.max_total_ammo = 18
	shotty.zoom_fov = 64.0
	shotty.sound_key = "shotgun_shot"
	shotty.pickup_color = Color(0.86, 0.36, 0.24)
	shotty.tracer_color = Color(1.0, 0.72, 0.35)
	shotty.bot_preferred_range = 8.5
	weapons[shotty.id] = shotty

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
	mosin.max_range = 180.0
	mosin.fire_interval = 1.05
	mosin.reload_time = 2.2
	mosin.recoil_pitch = 4.6
	mosin.recoil_kick = 0.20
	mosin.mag_size = 5
	mosin.pickup_total_ammo = 6
	mosin.max_total_ammo = 20
	mosin.zoom_fov = 36.0
	mosin.sound_key = "mosin_shot"
	mosin.pickup_color = Color(0.68, 0.84, 0.42)
	mosin.tracer_color = Color(1.0, 0.96, 0.78)
	mosin.bot_preferred_range = 34.0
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
			"size_tag": "SMALL",
			"subtitle": "Dense Soviet courtyard with playground, vans, garages & panel blocks.",
			"scene_path": "res://scenes/maps/map_courtyard.tscn",
		},
		{
			"id": "apartments",
			"name": "Khrushchevka (Interior)",
			"size_tag": "SMALL CQB",
			"subtitle": "One-story Soviet apartment building with adjoining prokhodnyye rooms.",
			"scene_path": "res://scenes/maps/map_apartments.tscn",
		},
		{
			"id": "forest",
			"name": "Les (Taiga Forest)",
			"size_tag": "MEDIUM",
			"subtitle": "Misty Russian birch & pine woods with hunting cabin, timber piles & truck.",
			"scene_path": "res://scenes/maps/map_forest.tscn",
		},
		{
			"id": "airport",
			"name": "Aeroport (Terminal)",
			"size_tag": "LARGE (2X)",
			"subtitle": "Huge Soviet airport terminal: Check-In, Baggage Claim, Duty-Free, VIP & Gates.",
			"scene_path": "res://scenes/maps/map_airport.tscn",
		},
		{
			"id": "backrooms",
			"name": "Zakulisye (Backrooms)",
			"size_tag": "MEDIUM MAZE",
			"subtitle": "Liminal Level 0 maze of buzzing yellow wallpaper corridors, damp carpet & pillar halls.",
			"scene_path": "res://scenes/maps/map_backrooms.tscn",
		},
		{
			"id": "red_square",
			"name": "Krasnaya Ploshchad",
			"size_tag": "HUGE (2.5X)",
			"subtitle": "Soviet Moscow Red Square: Kremlin wall, Mausoleum tribunes, GUM arcade, St. Basil's & parade convoy cover.",
			"scene_path": "res://scenes/maps/map_red_square.tscn",
		},
		{
			"id": "poolrooms",
			"name": "Basseyn (Poolrooms)",
			"size_tag": "HUGE 3-FLOOR",
			"subtitle": "Liminal 3-story Soviet indoor swimming pool complex with flooded basins, tiled arches, skybridges & 10 stairs.",
			"scene_path": "res://scenes/maps/map_poolrooms.tscn",
		},
		{
			"id": "metro",
			"name": "Metro (Soviet Station)",
			"size_tag": "HUGE (2.5X)",
			"subtitle": "Grand Stalinist underground metro station with marble arches, enterable Soviet trains, overpass, tunnels & escalators.",
			"scene_path": "res://scenes/maps/map_metro.tscn",
		},
		{
			"id": "office",
			"name": "MegaCorp (Liminal Office)",
			"size_tag": "MASSIVE (4X)",
			"subtitle": "After-hours liminal American corporate floor (4x scale): endless cubicle farms, 2-story atrium & mezzanine, boardrooms, cafeteria, archive maze & server vault.",
			"scene_path": "res://scenes/maps/map_office.tscn",
		},
	]
