class_name MainMenu
extends Control
## Soviet PS2 Crime-Dossier & CCTV Main Menu for Pristuplenie.
## - Background: Live PS2-shaded 3D diorama of two Gopniks outside a Soviet Khrushchevka,
##   framed in the right two-thirds with a subtle CCTV viewfinder overlay.
## - Title Screen: Asymmetric left-hand Soviet Militsiya command rail with numbered operations
##   (Deploy Solo, LAN Multiplayer, Gameplay Rules, Video & CRT, Audio Mixer, Controls, Quit),
##   live hover briefing readout, and a bottom-right quick-deploy operative dossier badge.
## - Sub-Screens: Singleplayer Setup, LAN Lobby, Gameplay Settings, Video Settings,
##   Sound Settings, and Keybind Rebinding.

enum Screen {
	HOME,
	SINGLEPLAYER,
	LAN,
	GAMEPLAY,
	VIDEO,
	SOUND,
	CONTROLS,
}

const DISPATCH_LINES: Array[String] = [
	"DISPATCH // 9 SECTORS ACTIVE — DVOR TO MEGACORP TOWER",
	"INTEL // NO HEALTH REGEN — SCAVENGE CIGARETTES & VODKA",
	"INTEL // CHECK THE 4X LIMINAL OFFICE & 3-FLOOR BASSEYN",
	"ALERT // MILITSIYA PATROLS REPORTED NEAR KHRUSHCHEVKA",
	"NOTICE // LAN MULTIPLAYER READY ON PORT 7777",
	"REMINDER // ONE FIREARM AT A TIME — WATCH YOUR AMMO",
]

# 3D Background Picture Nodes
var _bg_cam: Camera3D
var _bg_ps2_rect: ColorRect
var _scrim: ColorRect
var _bg_time: float = 0.0

# Home HUD & Dossier Widgets
var _rec_dot_lbl: Label
var _cam_clock_lbl: Label
var _dispatch_lbl: Label
var _dispatch_idx: int = 0
var _dispatch_timer: float = 0.0
var _hover_hint_lbl: Label
var _footer_callsign_lbl: Label
var _quick_op_lbl: Label

# Screens map: Screen -> Control
var _screens: Dictionary = {}
var _current_screen: Screen = Screen.HOME

# Shared Callsign Inputs
var _sp_name_input: LineEdit
var _lan_name_input: LineEdit

# Singleplayer widgets
var _mode_option: OptionButton
var _team_row: HBoxContainer
var _team_option: OptionButton
var _sp_bot_diff_option: OptionButton
var _sp_bot_count_spin: SpinBox
var _mode_desc: Label
var _map_buttons: Dictionary = {}
var _map_detail_title: Label
var _map_detail_desc: Label
var _settings_summary_lbl: Label

# LAN widgets
var _server_name_input: LineEdit
var _host_port_input: SpinBox
var _join_ip_input: LineEdit
var _join_port_input: SpinBox
var _lan_status_lbl: Label
var _lan_servers_box: VBoxContainer
var _lan_roster_box: VBoxContainer
var _btn_launch_lan: Button
var _btn_leave_lan: Button
var _lan_team_option: OptionButton
var _lan_bot_count_spin: SpinBox

# Gameplay Settings widgets
var _gameplay_controls: Dictionary = {}

# Video Settings widgets
var _video_ps2_check: CheckButton
var _video_res_option: OptionButton
var _video_mode_option: OptionButton
var _video_status_lbl: Label

# Sound Settings widgets
var _sound_master_slider: HSlider
var _sound_music_slider: HSlider
var _sound_fx_slider: HSlider
var _sound_status_lbl: Label

# Keybind Rebinding widgets
var _keybind_buttons: Dictionary = {}
var _rebinding_action: String = ""
var _rebind_hint_lbl: Label


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	MusicPlayer.play_track("menu")
	_build_gopnik_khrushchevka_backdrop()
	_build_ui_screens()

	NetworkManager.lobby_updated.connect(_refresh_lan_ui)
	NetworkManager.lan_servers_updated.connect(_refresh_lan_server_list)
	NetworkManager.connection_status_changed.connect(_on_lan_status_changed)
	GameState.keybinds_changed.connect(_refresh_keybind_buttons)
	NetworkManager.start_lan_discovery()

	_show_screen(Screen.HOME)
	_sync_singleplayer_ui()
	_refresh_lan_ui()
	_refresh_keybind_buttons()


func _exit_tree() -> void:
	NetworkManager.stop_lan_discovery()


func _process(delta: float) -> void:
	_bg_time += delta
	# Subtle handheld CCTV breathing framed to showcase the two Gopniks on the right side
	if _bg_cam != null:
		_bg_cam.position.x = -1.35 + sin(_bg_time * 0.28) * 0.14
		_bg_cam.position.y = 1.66 + cos(_bg_time * 0.22) * 0.04

	# Blinking CCTV REC indicator & ticking 1999 VHS timecode
	if _rec_dot_lbl != null and _rec_dot_lbl.visible:
		_rec_dot_lbl.modulate.a = 1.0 if fmod(_bg_time, 1.2) < 0.65 else 0.22
	if _cam_clock_lbl != null and _cam_clock_lbl.visible:
		var total_s := 18 * 3600 + 42 * 60 + 14 + int(_bg_time)
		@warning_ignore("integer_division")
		var hh := (total_s / 3600) % 24
		@warning_ignore("integer_division")
		var mm := (total_s / 60) % 60
		var ss := total_s % 60
		_cam_clock_lbl.text = "1999-10-24  %02d:%02d:%02d  //  CH-04 DVOR" % [hh, mm, ss]

	# Cycle Soviet terminal dispatch line every 5.5s
	if _dispatch_lbl != null:
		_dispatch_timer += delta
		if _dispatch_timer >= 5.5:
			_dispatch_timer = 0.0
			_dispatch_idx = (_dispatch_idx + 1) % DISPATCH_LINES.size()
			_dispatch_lbl.text = DISPATCH_LINES[_dispatch_idx]


func _input(event: InputEvent) -> void:
	if _rebinding_action.is_empty():
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed or ke.echo:
			return
		var code := ke.physical_keycode if ke.physical_keycode != KEY_NONE else ke.keycode
		if code == KEY_ESCAPE:
			_cancel_rebind()
		else:
			var target_act := _rebinding_action
			_rebinding_action = ""
			GameState.set_action_bind(target_act, ke)
			_rebind_hint_lbl.text = "Rebound '%s' -> [%s] (Saved)" % [target_act, GameState.get_action_bind_label(target_act)]
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed:
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			return
		var target_act := _rebinding_action
		_rebinding_action = ""
		GameState.set_action_bind(target_act, mb)
		_rebind_hint_lbl.text = "Rebound '%s' -> [%s] (Saved)" % [target_act, GameState.get_action_bind_label(target_act)]
		get_viewport().set_input_as_handled()


# ============================================================================
# PS2-STYLE BACKGROUND PICTURE: TWO GOPNIKS IN FRONT OF A KHRUSHCHEVKA
# ============================================================================

func _build_gopnik_khrushchevka_backdrop() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)

	var vp := SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.size = Vector2i(960, 540)
	svc.add_child(vp)

	var root := Node3D.new()
	vp.add_child(root)

	# Overcast Soviet late-afternoon dusk atmosphere
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.15, 0.19, 0.26)
	sky_mat.sky_horizon_color = Color(0.42, 0.39, 0.38)
	sky_mat.ground_bottom_color = Color(0.11, 0.11, 0.12)
	sky_mat.ground_horizon_color = Color(0.24, 0.24, 0.25)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.43, 0.46)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.28, 0.30, 0.33)
	env.fog_density = 0.022

	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28.0, 24.0, 0.0)
	sun.light_color = Color(0.94, 0.85, 0.72)
	sun.light_energy = 0.92
	root.add_child(sun)

	# Courtyard Asphalt, Concrete Sidewalk Curb & Grass Strip
	_bg_box(root, Vector3(0.0, -0.25, 0.0), Vector3(44.0, 0.5, 36.0), "asphalt", Vector3(0.25, 0.25, 0.25))
	_bg_box(root, Vector3(0.0, 0.08, -6.2), Vector3(36.0, 0.16, 4.4), "concrete_panel", Vector3(0.35, 0.35, 0.35))
	_bg_box(root, Vector3(-9.5, 0.03, -2.5), Vector3(9.0, 0.08, 4.0), "dirt_grass", Vector3(0.3, 0.3, 0.3))
	_bg_box(root, Vector3(9.5, 0.03, -2.5), Vector3(9.0, 0.08, 4.0), "dirt_grass", Vector3(0.3, 0.3, 0.3))

	# Iconic 5-Story Soviet Khrushchevka Panel Apartment Building directly behind them!
	_bg_box(root, Vector3(0.0, 2.0, -9.8), Vector3(34.0, 4.0, 3.6), "concrete_panel", Vector3(0.26, 0.26, 0.26))
	_bg_box(root, Vector3(0.0, 10.5, -9.8), Vector3(34.0, 13.0, 3.6), "panel_facade_windows", Vector3(0.22, 0.22, 0.22))
	_bg_box(root, Vector3(0.0, 17.3, -9.8), Vector3(34.6, 0.7, 4.0), "concrete_panel", Vector3(0.3, 0.3, 0.3))

	# Protruding Soviet Balconies across upper floors
	for bx: float in [-11.0, -5.5, 0.0, 5.5, 11.0]:
		for fy: float in [5.4, 8.8, 12.2]:
			_bg_box(root, Vector3(bx, fy, -7.65), Vector3(3.1, 1.1, 0.85), "panel_ochre", Vector3(0.45, 0.45, 0.45))

	# Concrete Podyezd (Entrance Porch) with battered wooden door & awning
	_bg_box(root, Vector3(0.0, 0.22, -7.2), Vector3(3.8, 0.44, 2.2), "concrete_panel", Vector3(0.4, 0.4, 0.4))
	_bg_box(root, Vector3(-1.75, 1.55, -7.2), Vector3(0.30, 2.6, 1.9), "concrete_panel", Vector3(0.4, 0.4, 0.4))
	_bg_box(root, Vector3(1.75, 1.55, -7.2), Vector3(0.30, 2.6, 1.9), "concrete_panel", Vector3(0.4, 0.4, 0.4))
	_bg_box(root, Vector3(0.0, 2.95, -7.1), Vector3(4.1, 0.24, 2.3), "concrete_panel", Vector3(0.4, 0.4, 0.4))
	_bg_box(root, Vector3(0.0, 1.45, -7.95), Vector3(1.7, 2.4, 0.18), "door_wood", Vector3.ONE)

	# Courtyard details: Green bench, parked blue Lada, birch tree & warm sodium lamp
	_bg_box(root, Vector3(-4.2, 0.50, -5.6), Vector3(2.2, 0.12, 0.55), "metal_green", Vector3.ONE)
	_bg_box(root, Vector3(-4.2, 0.84, -5.85), Vector3(2.2, 0.42, 0.10), "metal_green", Vector3.ONE)
	_bg_box(root, Vector3(6.8, 0.62, -5.4), Vector3(1.85, 0.72, 4.15), "car_blue", Vector3.ONE)
	_bg_box(root, Vector3(6.8, 1.24, -5.3), Vector3(1.64, 0.56, 2.05), "glass_dark", Vector3.ONE)
	_bg_box(root, Vector3(-7.4, 2.8, -5.4), Vector3(0.22, 5.6, 0.22), "metal_rust", Vector3.ONE)
	_bg_box(root, Vector3(9.4, 2.4, -3.2), Vector3(0.45, 4.8, 0.45), "birch_bark", Vector3.ONE)
	_bg_box(root, Vector3(9.4, 5.2, -3.2), Vector3(2.8, 2.4, 2.8), "birch_leaves", Vector3.ONE)

	# Warm amber sodium streetlamp & porch light illuminating the two Gopniks
	var street_lamp := OmniLight3D.new()
	street_lamp.position = Vector3(-5.8, 4.8, -4.6)
	street_lamp.light_color = Color(1.0, 0.76, 0.40)
	street_lamp.light_energy = 3.2
	street_lamp.omni_range = 18.0
	root.add_child(street_lamp)

	var porch_lamp := OmniLight3D.new()
	porch_lamp.position = Vector3(0.0, 2.7, -6.5)
	porch_lamp.light_color = Color(1.0, 0.84, 0.52)
	porch_lamp.light_energy = 1.9
	porch_lamp.omni_range = 10.0
	root.add_child(porch_lamp)

	# ========================================================================
	# TWO GOPNIKS FRAMED IN FRONT OF THE KHRUSHCHEVKA (Right Two-Thirds Composition!)
	# ========================================================================
	# Gopnik #1 (Left): Standing tall in classic black 3-stripe tracksuit + flat cap holding AK-47
	var gopnik_left := CharacterVisuals.new()
	gopnik_left.position = Vector3(-1.35, 0.0, -1.65)
	gopnik_left.rotation_degrees.y = -26.0
	root.add_child(gopnik_left)
	gopnik_left.build(GameConfig.Team.GOPNIKS, 0, "", false)
	gopnik_left.set_held_weapon(GameConfig.WeaponId.AK47)

	# Gopnik #2 (Right): Slav-squatting in burgundy 3-stripe tracksuit + beanie holding Vodka bottle!
	var gopnik_right := CharacterVisuals.new()
	gopnik_right.position = Vector3(1.55, 0.0, -1.35)
	gopnik_right.rotation_degrees.y = 22.0
	root.add_child(gopnik_right)
	gopnik_right.build(GameConfig.Team.GOPNIKS, 2, "", false)
	gopnik_right.set_held_consumable(GameConfig.ConsumableId.VODKA)
	gopnik_right.update_animation(1.0, 0.0, true) # Iconic Slav squat!

	# Offset camera so the two Gopniks & Khrushchevka porch sit dead-center in the open right viewport!
	_bg_cam = Camera3D.new()
	_bg_cam.position = Vector3(-1.35, 1.66, 3.65)
	_bg_cam.rotation_degrees = Vector3(4.0, 2.0, 0.0)
	_bg_cam.fov = 62.0
	_bg_cam.current = true
	root.add_child(_bg_cam)

	# Exact same PS2 post-process shader used in gameplay
	_bg_ps2_rect = ColorRect.new()
	_bg_ps2_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_ps2_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := load("res://assets/shaders/ps2_postprocess.gdshader") as Shader
	if shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("enabled", GameState.ps2_filter_enabled)
		_bg_ps2_rect.material = mat
	add_child(_bg_ps2_rect)

	# Dynamic scrim (light on Home screen so the two Gopniks pop; darker in sub-menus)
	_scrim = ColorRect.new()
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.color = Color(0.03, 0.04, 0.05, 0.24)
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scrim)


func _bg_box(parent: Node3D, pos: Vector3, sz: Vector3, mat_name: String, uv: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = sz
	mi.mesh = box
	mi.material_override = TextureFactory.get_material(mat_name, uv)
	mi.position = pos
	parent.add_child(mi)


# ============================================================================
# SOVIET PS2 DOSSIER & CCTV TITLE SCREEN + SUB-SCREENS
# ============================================================================

func _build_ui_screens() -> void:
	_screens[Screen.HOME] = _build_home_screen()
	_screens[Screen.SINGLEPLAYER] = _build_singleplayer_screen()
	_screens[Screen.LAN] = _build_lan_screen()
	_screens[Screen.GAMEPLAY] = _build_gameplay_settings_screen()
	_screens[Screen.VIDEO] = _build_video_settings_screen()
	_screens[Screen.SOUND] = _build_sound_settings_screen()
	_screens[Screen.CONTROLS] = _build_controls_screen()


func _build_home_screen() -> Control:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)

	var title_font := GameState.get_title_font()
	var mono_font := GameState.get_mono_font()

	# ------------------------------------------------------------------------
	# LEFT SIDEBAR: SOVIET MILITSIYA DOSSIER COMMAND RAIL (Asymmetric PS2 FPS)
	# ------------------------------------------------------------------------
	var rail := PanelContainer.new()
	rail.anchor_left = 0.0
	rail.anchor_right = 0.0
	rail.anchor_top = 0.0
	rail.anchor_bottom = 1.0
	rail.offset_left = 0.0
	rail.offset_right = 408.0
	rail.offset_top = 0.0
	rail.offset_bottom = 0.0

	var rail_style := StyleBoxFlat.new()
	rail_style.bg_color = Color(0.05, 0.06, 0.07, 0.88)
	rail_style.border_color = Color(0.76, 0.18, 0.14, 0.96)
	rail_style.border_width_right = 4
	rail_style.content_margin_left = 28.0
	rail_style.content_margin_right = 24.0
	rail_style.content_margin_top = 24.0
	rail_style.content_margin_bottom = 20.0
	rail.add_theme_stylebox_override("panel", rail_style)
	layer.add_child(rail)

	var rail_v := VBoxContainer.new()
	rail_v.add_theme_constant_override("separation", 8)
	rail.add_child(rail_v)

	# Classified Soviet Case-File Header
	var stamp_row := HBoxContainer.new()
	stamp_row.add_theme_constant_override("separation", 8)
	rail_v.add_child(stamp_row)

	var stamp_tag := Label.new()
	stamp_tag.text = "FILE № 99-RUS"
	stamp_tag.add_theme_font_override("font", mono_font)
	stamp_tag.add_theme_font_size_override("font_size", 11)
	stamp_tag.modulate = Color(0.92, 0.78, 0.36)
	stamp_row.add_child(stamp_tag)

	var stamp_sep := Label.new()
	stamp_sep.text = "//  PS2 EDITION"
	stamp_sep.add_theme_font_override("font", mono_font)
	stamp_sep.add_theme_font_size_override("font_size", 11)
	stamp_sep.modulate = Color(0.62, 0.65, 0.64)
	stamp_row.add_child(stamp_sep)

	# Bold Soviet Poster Title Block (Left-aligned with hard crimson shadow!)
	var title_box := Control.new()
	title_box.custom_minimum_size = Vector2(0.0, 74.0)
	rail_v.add_child(title_box)

	var title_shadow := Label.new()
	title_shadow.text = "PRISTUPLENIE"
	title_shadow.position = Vector2(4.0, 5.0)
	title_shadow.add_theme_font_override("font", title_font)
	title_shadow.add_theme_font_size_override("font_size", 52)
	title_shadow.modulate = Color(0.42, 0.08, 0.08, 0.95)
	title_box.add_child(title_shadow)

	var title_main := Label.new()
	title_main.text = "PRISTUPLENIE"
	title_main.position = Vector2(0.0, 0.0)
	title_main.add_theme_font_override("font", title_font)
	title_main.add_theme_font_size_override("font_size", 52)
	title_main.modulate = Color(0.96, 0.88, 0.62)
	title_box.add_child(title_main)

	# Bold Crimson Cyrillic Banner Strip
	var cyr_bar := PanelContainer.new()
	var cyr_style := StyleBoxFlat.new()
	cyr_style.bg_color = Color(0.64, 0.13, 0.12, 0.94)
	cyr_style.content_margin_left = 10.0
	cyr_style.content_margin_right = 10.0
	cyr_style.content_margin_top = 4.0
	cyr_style.content_margin_bottom = 4.0
	cyr_bar.add_theme_stylebox_override("panel", cyr_style)
	rail_v.add_child(cyr_bar)

	var sub := Label.new()
	sub.text = "П Р Е С Т У П Л Е Н И Е   ★   MOSCOW '99"
	sub.add_theme_font_override("font", mono_font)
	sub.add_theme_font_size_override("font_size", 12)
	sub.modulate = Color(0.98, 0.92, 0.72)
	cyr_bar.add_child(sub)

	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0.0, 10.0)
	rail_v.add_child(spacer_top)

	# Section 1: OPERATIONS
	var ops_hdr := Label.new()
	ops_hdr.text = "[ OPERATIONS ]"
	ops_hdr.add_theme_font_override("font", mono_font)
	ops_hdr.add_theme_font_size_override("font_size", 11)
	ops_hdr.modulate = Color(0.68, 0.70, 0.66)
	rail_v.add_child(ops_hdr)

	var btn_sp := _make_rail_button("01", "SINGLEPLAYER", "Choose from 9 maps, FFA or Cops vs Gopniks TDM.", true)
	btn_sp.pressed.connect(func() -> void: _show_screen(Screen.SINGLEPLAYER))
	rail_v.add_child(btn_sp)

	var btn_lan := _make_rail_button("02", "LAN MULTIPLAYER", "Host a local room or join friends across your network.", false)
	btn_lan.pressed.connect(func() -> void: _show_screen(Screen.LAN))
	rail_v.add_child(btn_lan)

	var spacer_mid := Control.new()
	spacer_mid.custom_minimum_size = Vector2(0.0, 8.0)
	rail_v.add_child(spacer_mid)

	# Section 2: CONFIGURATION
	var cfg_hdr := Label.new()
	cfg_hdr.text = "[ SYSTEM & LOADOUT ]"
	cfg_hdr.add_theme_font_override("font", mono_font)
	cfg_hdr.add_theme_font_size_override("font_size", 11)
	cfg_hdr.modulate = Color(0.68, 0.70, 0.66)
	rail_v.add_child(cfg_hdr)

	var btn_gameplay := _make_rail_button("03", "GAMEPLAY RULES", "Tune spawn timers, starting HP, ammo multiplier & bots.", false)
	btn_gameplay.pressed.connect(func() -> void: _show_screen(Screen.GAMEPLAY))
	rail_v.add_child(btn_gameplay)

	var btn_video := _make_rail_button("04", "VIDEO & CRT FILTER", "Toggle PS2 640x360 dither shader, resolution & display mode.", false)
	btn_video.pressed.connect(func() -> void: _show_screen(Screen.VIDEO))
	rail_v.add_child(btn_video)

	var btn_sound := _make_rail_button("05", "SOUND MIXER", "Balance Master, Soviet synth ambience & weapon FX audio.", false)
	btn_sound.pressed.connect(func() -> void: _show_screen(Screen.SOUND))
	rail_v.add_child(btn_sound)

	var btn_controls := _make_rail_button("06", "CONTROLS & ARSENAL", "Rebind keys/mouse controls and inspect weapons & healing.", false)
	btn_controls.pressed.connect(func() -> void: _show_screen(Screen.CONTROLS))
	rail_v.add_child(btn_controls)

	var rail_fill := Control.new()
	rail_fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail_v.add_child(rail_fill)

	# Live Hover Briefing Readout Box
	var hint_panel := PanelContainer.new()
	var hint_style := StyleBoxFlat.new()
	hint_style.bg_color = Color(0.08, 0.09, 0.10, 0.90)
	hint_style.border_color = Color(0.45, 0.40, 0.26, 0.90)
	hint_style.border_width_left = 3
	hint_style.content_margin_left = 10.0
	hint_style.content_margin_right = 10.0
	hint_style.content_margin_top = 8.0
	hint_style.content_margin_bottom = 8.0
	hint_panel.add_theme_stylebox_override("panel", hint_style)
	rail_v.add_child(hint_panel)

	_hover_hint_lbl = Label.new()
	_hover_hint_lbl.text = "> Select an operation or adjust system settings."
	_hover_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hover_hint_lbl.add_theme_font_override("font", mono_font)
	_hover_hint_lbl.add_theme_font_size_override("font_size", 11)
	_hover_hint_lbl.modulate = Color(0.84, 0.86, 0.78)
	hint_panel.add_child(_hover_hint_lbl)

	# Quit Button at Bottom of Rail
	var btn_quit := _make_rail_button("00", "QUIT GAME", "Disconnect from LAN and exit Pristuplenie.", false)
	_style_rail_button(btn_quit, Color(0.24, 0.09, 0.09, 0.92), Color(0.42, 0.13, 0.13, 0.98), Color(0.76, 0.24, 0.20))
	btn_quit.pressed.connect(func() -> void:
		NetworkManager.leave_lan()
		get_tree().quit()
	)
	rail_v.add_child(btn_quit)

	# ------------------------------------------------------------------------
	# RIGHT VIEWPORT OVERLAY: LIVE CCTV FEED & OPERATIVE QUICK-DEPLOY CARD
	# ------------------------------------------------------------------------
	# Top-Right CCTV Surveillance Stamp
	var cctv_box := PanelContainer.new()
	cctv_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cctv_box.offset_left = -380.0
	cctv_box.offset_right = -22.0
	cctv_box.offset_top = 20.0
	cctv_box.offset_bottom = 68.0
	var cctv_style := StyleBoxFlat.new()
	cctv_style.bg_color = Color(0.04, 0.05, 0.06, 0.72)
	cctv_style.border_color = Color(0.36, 0.38, 0.36, 0.65)
	cctv_style.set_border_width_all(1)
	cctv_style.content_margin_left = 12.0
	cctv_style.content_margin_right = 12.0
	cctv_style.content_margin_top = 6.0
	cctv_style.content_margin_bottom = 6.0
	cctv_box.add_theme_stylebox_override("panel", cctv_style)
	layer.add_child(cctv_box)

	var cctv_v := VBoxContainer.new()
	cctv_v.add_theme_constant_override("separation", 2)
	cctv_box.add_child(cctv_v)

	var rec_row := HBoxContainer.new()
	rec_row.add_theme_constant_override("separation", 8)
	cctv_v.add_child(rec_row)

	_rec_dot_lbl = Label.new()
	_rec_dot_lbl.text = "● REC"
	_rec_dot_lbl.add_theme_font_override("font", mono_font)
	_rec_dot_lbl.add_theme_font_size_override("font_size", 12)
	_rec_dot_lbl.modulate = Color(0.96, 0.20, 0.18)
	rec_row.add_child(_rec_dot_lbl)

	var cam_loc := Label.new()
	cam_loc.text = "KHRUSHCHEVKA COURTYARD // LIVE FEED"
	cam_loc.add_theme_font_override("font", mono_font)
	cam_loc.add_theme_font_size_override("font_size", 11)
	cam_loc.modulate = Color(0.82, 0.84, 0.80)
	rec_row.add_child(cam_loc)

	_cam_clock_lbl = Label.new()
	_cam_clock_lbl.text = "1999-10-24  18:42:14  //  CH-04 DVOR"
	_cam_clock_lbl.add_theme_font_override("font", mono_font)
	_cam_clock_lbl.add_theme_font_size_override("font_size", 11)
	_cam_clock_lbl.modulate = Color(0.68, 0.78, 0.68)
	cctv_v.add_child(_cam_clock_lbl)

	# Bottom-Right Operative Dossier & Quick-Deploy Card
	var dossier := PanelContainer.new()
	dossier.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dossier.offset_left = -380.0
	dossier.offset_right = -22.0
	dossier.offset_top = -142.0
	dossier.offset_bottom = -20.0
	var dos_style := StyleBoxFlat.new()
	dos_style.bg_color = Color(0.05, 0.06, 0.07, 0.84)
	dos_style.border_color = Color(0.84, 0.68, 0.30, 0.90)
	dos_style.border_width_top = 3
	dos_style.border_width_left = 1
	dos_style.border_width_right = 1
	dos_style.border_width_bottom = 1
	dos_style.content_margin_left = 14.0
	dos_style.content_margin_right = 14.0
	dos_style.content_margin_top = 10.0
	dos_style.content_margin_bottom = 10.0
	dossier.add_theme_stylebox_override("panel", dos_style)
	layer.add_child(dossier)

	var dos_v := VBoxContainer.new()
	dos_v.add_theme_constant_override("separation", 6)
	dossier.add_child(dos_v)

	var dos_top := HBoxContainer.new()
	dos_v.add_child(dos_top)

	_footer_callsign_lbl = Label.new()
	_footer_callsign_lbl.text = "CALLSIGN: %s" % GameState.player_name.to_upper()
	_footer_callsign_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_callsign_lbl.add_theme_font_override("font", mono_font)
	_footer_callsign_lbl.add_theme_font_size_override("font_size", 13)
	_footer_callsign_lbl.modulate = Color(0.96, 0.84, 0.42)
	dos_top.add_child(_footer_callsign_lbl)

	var quick_btn := Button.new()
	quick_btn.text = "QUICK DEPLOY ›"
	quick_btn.custom_minimum_size = Vector2(128.0, 28.0)
	quick_btn.add_theme_font_override("font", mono_font)
	quick_btn.add_theme_font_size_override("font_size", 12)
	_style_mc_button(quick_btn, Color(0.62, 0.15, 0.13, 0.96), Color(0.78, 0.21, 0.17, 0.98), Color(0.96, 0.82, 0.36))
	quick_btn.pressed.connect(func() -> void:
		NetworkManager.leave_lan()
		get_tree().change_scene_to_file("res://scenes/match.tscn")
	)
	dos_top.add_child(quick_btn)

	_quick_op_lbl = Label.new()
	_quick_op_lbl.add_theme_font_override("font", mono_font)
	_quick_op_lbl.add_theme_font_size_override("font_size", 11)
	_quick_op_lbl.modulate = Color(0.84, 0.86, 0.82)
	dos_v.add_child(_quick_op_lbl)

	_dispatch_lbl = Label.new()
	_dispatch_lbl.text = DISPATCH_LINES[0]
	_dispatch_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dispatch_lbl.add_theme_font_override("font", mono_font)
	_dispatch_lbl.add_theme_font_size_override("font_size", 10)
	_dispatch_lbl.modulate = Color(0.68, 0.74, 0.64)
	dos_v.add_child(_dispatch_lbl)

	return layer


func _make_rail_button(num_tag: String, label_text: String, hint_text: String, is_primary: bool) -> Button:
	var btn := Button.new()
	btn.text = "  %s  //  %s" % [num_tag, label_text]
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(0.0, 44.0 if is_primary else 38.0)
	btn.add_theme_font_override("font", GameState.get_mono_font())
	btn.add_theme_font_size_override("font_size", 15 if is_primary else 13)
	if is_primary:
		_style_rail_button(btn, Color(0.56, 0.14, 0.12, 0.95), Color(0.74, 0.20, 0.16, 0.98), Color(0.96, 0.82, 0.36))
	else:
		_style_rail_button(btn, Color(0.11, 0.13, 0.15, 0.90), Color(0.19, 0.22, 0.25, 0.96), Color(0.78, 0.22, 0.18))
	btn.mouse_entered.connect(func() -> void:
		if _hover_hint_lbl != null:
			_hover_hint_lbl.text = "> %s" % hint_text
	)
	btn.focus_entered.connect(func() -> void:
		if _hover_hint_lbl != null:
			_hover_hint_lbl.text = "> %s" % hint_text
	)
	return btn


func _style_rail_button(btn: Button, normal_col: Color, hover_col: Color, accent_col: Color) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = normal_col
	n.border_color = accent_col
	n.border_width_left = 4
	n.border_width_top = 1
	n.border_width_right = 1
	n.border_width_bottom = 1
	n.content_margin_left = 8.0
	n.content_margin_right = 10.0
	n.content_margin_top = 6.0
	n.content_margin_bottom = 6.0

	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = hover_col
	h.border_color = Color(0.98, 0.86, 0.40)
	h.border_width_left = 7

	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = normal_col.darkened(0.25)
	p.border_width_left = 7

	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)


# ============================================================================
# SUB-SCREEN 1: SINGLEPLAYER MATCH SETUP
# ============================================================================

func _build_singleplayer_screen() -> Control:
	var shell := _build_subscreen_shell("SINGLEPLAYER — SELECT MAP & MODE", 880.0, 520.0)
	var body: VBoxContainer = shell["body"]

	var hbox := HBoxContainer.new()
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 18)
	body.add_child(hbox)

	# Left column: Callsign, Mode, Faction, Deploy
	var lv := VBoxContainer.new()
	lv.custom_minimum_size = Vector2(335.0, 0.0)
	lv.add_theme_constant_override("separation", 10)
	hbox.add_child(lv)

	var name_row := HBoxContainer.new()
	lv.add_child(name_row)
	var name_lbl := Label.new()
	name_lbl.text = "Callsign:"
	name_lbl.custom_minimum_size = Vector2(82.0, 0.0)
	name_row.add_child(name_lbl)
	_sp_name_input = LineEdit.new()
	_sp_name_input.text = GameState.player_name
	_sp_name_input.max_length = 18
	_sp_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sp_name_input.text_changed.connect(_on_callsign_edited)
	name_row.add_child(_sp_name_input)

	var mode_lbl := Label.new()
	mode_lbl.text = "GAME MODE"
	mode_lbl.modulate = Color(0.96, 0.82, 0.38)
	lv.add_child(mode_lbl)

	_mode_option = OptionButton.new()
	_mode_option.custom_minimum_size = Vector2(0.0, 34.0)
	_mode_option.add_item("Free For All (Respawn Timer)", GameConfig.GameMode.FREE_FOR_ALL)
	_mode_option.add_item("Team Deathmatch (Cops vs Gopniks)", GameConfig.GameMode.TEAM_DEATHMATCH)
	_mode_option.selected = 0 if GameState.selected_mode == GameConfig.GameMode.FREE_FOR_ALL else 1
	_mode_option.item_selected.connect(func(idx: int) -> void:
		GameState.selected_mode = _mode_option.get_item_id(idx) as GameConfig.GameMode
		_sync_singleplayer_ui()
		NetworkManager.broadcast_settings_from_host()
	)
	lv.add_child(_mode_option)

	_mode_desc = Label.new()
	_mode_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mode_desc.add_theme_font_size_override("font_size", 12)
	_mode_desc.modulate = Color(0.78, 0.80, 0.76)
	lv.add_child(_mode_desc)

	_team_row = HBoxContainer.new()
	lv.add_child(_team_row)
	var team_lbl := Label.new()
	team_lbl.text = "Faction:"
	team_lbl.custom_minimum_size = Vector2(82.0, 0.0)
	_team_row.add_child(team_lbl)
	_team_option = OptionButton.new()
	_team_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_team_option.add_item("Gopniks (Butterfly Knife)", GameConfig.Team.GOPNIKS)
	_team_option.add_item("Russian Cops (Police Baton)", GameConfig.Team.COPS)
	_team_option.selected = 0 if GameState.player_team == GameConfig.Team.GOPNIKS else 1
	_team_option.item_selected.connect(func(idx: int) -> void:
		var chosen := _team_option.get_item_id(idx) as GameConfig.Team
		NetworkManager.update_local_lobby_profile(GameState.player_name, chosen)
	)
	_team_row.add_child(_team_option)

	var diff_row := HBoxContainer.new()
	lv.add_child(diff_row)
	var diff_lbl := Label.new()
	diff_lbl.text = "AI Level:"
	diff_lbl.custom_minimum_size = Vector2(82.0, 0.0)
	diff_row.add_child(diff_lbl)
	_sp_bot_diff_option = OptionButton.new()
	_sp_bot_diff_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sp_bot_diff_option.add_item("Easy (Slower Reaction)", GameConfig.BotDifficulty.EASY)
	_sp_bot_diff_option.add_item("Normal (Standard AI)", GameConfig.BotDifficulty.NORMAL)
	_sp_bot_diff_option.selected = int(GameState.bot_difficulty)
	_sp_bot_diff_option.item_selected.connect(func(idx: int) -> void:
		GameState.bot_difficulty = _sp_bot_diff_option.get_item_id(idx) as GameConfig.BotDifficulty
		_on_gameplay_setting_changed()
	)
	diff_row.add_child(_sp_bot_diff_option)

	var bots_row := HBoxContainer.new()
	bots_row.add_theme_constant_override("separation", 6)
	lv.add_child(bots_row)
	var bots_lbl := Label.new()
	bots_lbl.text = "Bots:"
	bots_lbl.custom_minimum_size = Vector2(82.0, 0.0)
	bots_row.add_child(bots_lbl)

	var btn_bots_dec := Button.new()
	btn_bots_dec.text = "-"
	btn_bots_dec.custom_minimum_size = Vector2(32.0, 30.0)
	btn_bots_dec.pressed.connect(func() -> void:
		_set_bot_count(GameState.bot_count - 1)
	)
	bots_row.add_child(btn_bots_dec)

	_sp_bot_count_spin = SpinBox.new()
	_sp_bot_count_spin.min_value = GameConfig.MIN_BOT_COUNT
	_sp_bot_count_spin.max_value = GameConfig.MAX_BOT_COUNT
	_sp_bot_count_spin.step = 1
	_sp_bot_count_spin.value = GameState.bot_count
	_sp_bot_count_spin.suffix = " bots"
	_sp_bot_count_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sp_bot_count_spin.value_changed.connect(func(v: float) -> void:
		_set_bot_count(int(v))
	)
	bots_row.add_child(_sp_bot_count_spin)

	var btn_bots_inc := Button.new()
	btn_bots_inc.text = "+"
	btn_bots_inc.custom_minimum_size = Vector2(32.0, 30.0)
	btn_bots_inc.pressed.connect(func() -> void:
		_set_bot_count(GameState.bot_count + 1)
	)
	bots_row.add_child(btn_bots_inc)

	lv.add_child(HSeparator.new())

	_settings_summary_lbl = Label.new()
	_settings_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_summary_lbl.add_theme_font_size_override("font_size", 12)
	_settings_summary_lbl.modulate = Color(0.72, 0.82, 0.75)
	lv.add_child(_settings_summary_lbl)

	var sp_fill := Control.new()
	sp_fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(sp_fill)

	var btn_deploy := _make_mc_button("DEPLOY TO MATCH", true)
	btn_deploy.pressed.connect(func() -> void:
		NetworkManager.leave_lan()
		get_tree().change_scene_to_file("res://scenes/match.tscn")
	)
	lv.add_child(btn_deploy)

	# Right column: Scrollable 2-Column Map Cards (supports all 8+ maps cleanly)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 10)
	hbox.add_child(rv)

	var map_scroll := ScrollContainer.new()
	map_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_child(map_scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	map_scroll.add_child(grid)

	_map_buttons.clear()
	for entry: Dictionary in GameState.maps:
		var map_id: String = entry["id"]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 62.0)
		btn.text = "%s\n[%s]" % [entry["name"], entry["size_tag"]]
		btn.add_theme_font_size_override("font_size", 14)
		btn.pressed.connect(func() -> void:
			GameState.selected_map_id = map_id
			_sync_singleplayer_ui()
			NetworkManager.broadcast_settings_from_host()
		)
		grid.add_child(btn)
		_map_buttons[map_id] = btn

	var det := _make_card(Color(0.05, 0.06, 0.07, 0.92), Color(0.36, 0.34, 0.28))
	rv.add_child(det)
	var dv := VBoxContainer.new()
	det.add_child(dv)
	_map_detail_title = Label.new()
	_map_detail_title.add_theme_font_size_override("font_size", 15)
	_map_detail_title.modulate = Color(0.96, 0.82, 0.38)
	dv.add_child(_map_detail_title)
	_map_detail_desc = Label.new()
	_map_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_detail_desc.add_theme_font_size_override("font_size", 12)
	dv.add_child(_map_detail_desc)

	return shell["root"]


# ============================================================================
# SUB-SCREEN 2: LAN MULTIPLAYER
# ============================================================================

func _build_lan_screen() -> Control:
	var shell := _build_subscreen_shell("LAN MULTIPLAYER LOBBY", 900.0, 540.0)
	var body: VBoxContainer = shell["body"]

	var hbox := HBoxContainer.new()
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 18)
	body.add_child(hbox)

	# Left: Host & Direct Connect
	var lv := VBoxContainer.new()
	lv.custom_minimum_size = Vector2(345.0, 0.0)
	lv.add_theme_constant_override("separation", 8)
	hbox.add_child(lv)

	var name_row := HBoxContainer.new()
	lv.add_child(name_row)
	var nl := Label.new()
	nl.text = "Callsign:"
	nl.custom_minimum_size = Vector2(88.0, 0.0)
	name_row.add_child(nl)
	_lan_name_input = LineEdit.new()
	_lan_name_input.text = GameState.player_name
	_lan_name_input.max_length = 18
	_lan_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_name_input.text_changed.connect(_on_callsign_edited)
	name_row.add_child(_lan_name_input)

	var ip_info := Label.new()
	ip_info.text = "Local IP: %s" % ", ".join(NetworkManager.get_local_ipv4_addresses())
	ip_info.add_theme_font_size_override("font_size", 12)
	ip_info.modulate = Color(0.65, 0.88, 0.72)
	lv.add_child(ip_info)

	var sn_row := HBoxContainer.new()
	lv.add_child(sn_row)
	var snl := Label.new()
	snl.text = "Room:"
	snl.custom_minimum_size = Vector2(88.0, 0.0)
	sn_row.add_child(snl)
	_server_name_input = LineEdit.new()
	_server_name_input.text = "Pristuplenie LAN"
	_server_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sn_row.add_child(_server_name_input)

	var hp_row := HBoxContainer.new()
	lv.add_child(hp_row)
	var hpl := Label.new()
	hpl.text = "Host Port:"
	hpl.custom_minimum_size = Vector2(88.0, 0.0)
	hp_row.add_child(hpl)
	_host_port_input = SpinBox.new()
	_host_port_input.min_value = 1024
	_host_port_input.max_value = 65535
	_host_port_input.value = GameConfig.DEFAULT_LAN_PORT
	_host_port_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_child(_host_port_input)

	var btn_host := _make_mc_button("HOST LAN SERVER", false)
	_style_mc_button(btn_host, Color(0.18, 0.40, 0.24, 0.96), Color(0.24, 0.52, 0.30, 0.98))
	btn_host.pressed.connect(func() -> void:
		NetworkManager.host_lan_server(_server_name_input.text, int(_host_port_input.value))
		_refresh_lan_ui()
	)
	lv.add_child(btn_host)

	lv.add_child(HSeparator.new())

	var dc_lbl := Label.new()
	dc_lbl.text = "DIRECT CONNECT BY IP"
	dc_lbl.modulate = Color(0.96, 0.82, 0.38)
	lv.add_child(dc_lbl)

	var ip_row := HBoxContainer.new()
	lv.add_child(ip_row)
	_join_ip_input = LineEdit.new()
	_join_ip_input.text = "127.0.0.1"
	_join_ip_input.placeholder_text = "192.168.1.x"
	_join_ip_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip_row.add_child(_join_ip_input)
	_join_port_input = SpinBox.new()
	_join_port_input.min_value = 1024
	_join_port_input.max_value = 65535
	_join_port_input.value = GameConfig.DEFAULT_LAN_PORT
	_join_port_input.custom_minimum_size = Vector2(88.0, 0.0)
	ip_row.add_child(_join_port_input)

	var btn_join := _make_mc_button("JOIN BY IP", false)
	_style_mc_button(btn_join, Color(0.18, 0.32, 0.52, 0.96), Color(0.24, 0.42, 0.66, 0.98))
	btn_join.pressed.connect(func() -> void:
		NetworkManager.join_lan_server(_join_ip_input.text, int(_join_port_input.value))
		_refresh_lan_ui()
	)
	lv.add_child(btn_join)

	_lan_status_lbl = Label.new()
	_lan_status_lbl.text = "Status: Scanning local network..."
	_lan_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lan_status_lbl.add_theme_font_size_override("font_size", 12)
	_lan_status_lbl.modulate = Color(0.95, 0.84, 0.42)
	lv.add_child(_lan_status_lbl)

	# Right: Discovered Servers & Active Lobby Roster
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 8)
	hbox.add_child(rv)

	var srv_hdr := Label.new()
	srv_hdr.text = "DISCOVERED LAN GAMES"
	srv_hdr.modulate = Color(0.96, 0.82, 0.38)
	rv.add_child(srv_hdr)

	var srv_scroll := ScrollContainer.new()
	srv_scroll.custom_minimum_size = Vector2(0.0, 120.0)
	rv.add_child(srv_scroll)
	_lan_servers_box = VBoxContainer.new()
	_lan_servers_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srv_scroll.add_child(_lan_servers_box)
	_refresh_lan_server_list([])

	rv.add_child(HSeparator.new())

	var lob_row := HBoxContainer.new()
	lob_row.add_theme_constant_override("separation", 8)
	rv.add_child(lob_row)
	var lob_hdr := Label.new()
	lob_hdr.text = "ACTIVE LOBBY ROSTER"
	lob_hdr.modulate = Color(0.96, 0.82, 0.38)
	lob_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lob_row.add_child(lob_hdr)

	var lan_bots_lbl := Label.new()
	lan_bots_lbl.text = "Bots:"
	lan_bots_lbl.add_theme_font_size_override("font_size", 12)
	lob_row.add_child(lan_bots_lbl)

	_lan_bot_count_spin = SpinBox.new()
	_lan_bot_count_spin.min_value = GameConfig.MIN_BOT_COUNT
	_lan_bot_count_spin.max_value = GameConfig.MAX_BOT_COUNT
	_lan_bot_count_spin.step = 1
	_lan_bot_count_spin.value = GameState.bot_count
	_lan_bot_count_spin.custom_minimum_size = Vector2(78.0, 0.0)
	_lan_bot_count_spin.value_changed.connect(func(v: float) -> void:
		_set_bot_count(int(v))
	)
	lob_row.add_child(_lan_bot_count_spin)

	_lan_team_option = OptionButton.new()
	_lan_team_option.add_item("Team: Gopniks", GameConfig.Team.GOPNIKS)
	_lan_team_option.add_item("Team: Cops", GameConfig.Team.COPS)
	_lan_team_option.selected = 0 if GameState.player_team == GameConfig.Team.GOPNIKS else 1
	_lan_team_option.item_selected.connect(func(idx: int) -> void:
		var chosen := _lan_team_option.get_item_id(idx) as GameConfig.Team
		NetworkManager.update_local_lobby_profile(GameState.player_name, chosen)
	)
	lob_row.add_child(_lan_team_option)

	var ros_scroll := ScrollContainer.new()
	ros_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(ros_scroll)
	_lan_roster_box = VBoxContainer.new()
	_lan_roster_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ros_scroll.add_child(_lan_roster_box)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 10)
	rv.add_child(act_row)

	_btn_launch_lan = _make_mc_button("LAUNCH LAN MATCH", true)
	_btn_launch_lan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_launch_lan.pressed.connect(func() -> void: NetworkManager.launch_lan_match())
	act_row.add_child(_btn_launch_lan)

	_btn_leave_lan = _make_mc_button("DISCONNECT", false)
	_btn_leave_lan.custom_minimum_size = Vector2(130.0, 44.0)
	_btn_leave_lan.pressed.connect(func() -> void:
		NetworkManager.leave_lan()
		NetworkManager.start_lan_discovery()
		_lan_status_lbl.text = "Status: Disconnected."
		_refresh_lan_ui()
	)
	act_row.add_child(_btn_leave_lan)

	return shell["root"]


# ============================================================================
# SUB-SCREEN 3: GAMEPLAY SETTINGS (MAIN MENU ONLY)
# ============================================================================

func _build_gameplay_settings_screen() -> Control:
	var shell := _build_subscreen_shell("GAMEPLAY SETTINGS (PRE-MATCH ONLY)", 860.0, 520.0)
	var body: VBoxContainer = shell["body"]

	var top := HBoxContainer.new()
	body.add_child(top)
	var note := Label.new()
	note.text = "Adjust spawn rates, timers, health & bot count. Synced automatically to LAN clients."
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.add_theme_font_size_override("font_size", 12)
	note.modulate = Color(0.78, 0.80, 0.76)
	top.add_child(note)

	var reset_btn := Button.new()
	reset_btn.text = "RESET DEFAULTS"
	reset_btn.custom_minimum_size = Vector2(140.0, 30.0)
	reset_btn.pressed.connect(_on_reset_gameplay_settings)
	top.add_child(reset_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)

	_add_setting_slider(grid, "weapon_respawn", "Weapon Respawn Delay", 10.0, 60.0, 2.0, GameState.weapon_respawn_time, "%.0fs", func(v: float) -> void:
		GameState.weapon_respawn_time = v
		_on_gameplay_setting_changed()
	)
	_add_setting_slider(grid, "consumable_respawn", "Consumable Respawn Delay", 10.0, 60.0, 2.0, GameState.consumable_respawn_time, "%.0fs", func(v: float) -> void:
		GameState.consumable_respawn_time = v
		_on_gameplay_setting_changed()
	)
	_add_setting_slider(grid, "pickup_density", "Initial Pickup Spawn Rate", 30.0, 100.0, 5.0, GameState.pickup_spawn_density * 100.0, "%.0f%%", func(v: float) -> void:
		GameState.pickup_spawn_density = v / 100.0
		_on_gameplay_setting_changed()
	)
	_add_setting_slider(grid, "ammo_mult", "Pickup Ammo Multiplier", 0.5, 2.0, 0.25, GameState.ammo_multiplier, "%.2fx", func(v: float) -> void:
		GameState.ammo_multiplier = v
		_on_gameplay_setting_changed()
	)
	_add_setting_slider(grid, "start_hp", "Starting Health (No Auto-Regen)", 50.0, 200.0, 10.0, GameState.starting_health, "%.0f HP", func(v: float) -> void:
		GameState.starting_health = v
		_on_gameplay_setting_changed()
	)
	_add_setting_slider(grid, "bot_count", "AI Bot Amount", float(GameConfig.MIN_BOT_COUNT), float(GameConfig.MAX_BOT_COUNT), 1.0, float(GameState.bot_count), "%.0f", func(v: float) -> void:
		_set_bot_count(int(v))
	)
	_add_setting_slider(grid, "max_players", "Max LAN Human Players", 2.0, 8.0, 1.0, float(GameState.max_players), "%.0f", func(v: float) -> void:
		GameState.max_players = int(v)
		_on_gameplay_setting_changed()
	)
	_add_setting_slider(grid, "ffa_dur", "FFA Match Duration", 60.0, 600.0, 30.0, GameState.ffa_match_duration, "%.0fs", func(v: float) -> void:
		GameState.ffa_match_duration = v
		_on_gameplay_setting_changed()
	)
	_add_setting_slider(grid, "ffa_respawn", "FFA Respawn Timer", 3.0, 20.0, 1.0, GameState.ffa_respawn_time, "%.0fs", func(v: float) -> void:
		GameState.ffa_respawn_time = v
		_on_gameplay_setting_changed()
	)
	_add_setting_slider(grid, "tdm_dur", "TDM Round Duration", 60.0, 300.0, 15.0, GameState.tdm_round_duration, "%.0fs", func(v: float) -> void:
		GameState.tdm_round_duration = v
		_on_gameplay_setting_changed()
	)
	_add_setting_slider(grid, "tdm_rounds", "TDM Rounds To Win", 1.0, 7.0, 1.0, float(GameState.tdm_rounds_to_win), "%.0f", func(v: float) -> void:
		GameState.tdm_rounds_to_win = int(v)
		_on_gameplay_setting_changed()
	)
	_add_setting_slider(grid, "mouse_sens", "Mouse Sensitivity", 0.8, 6.0, 0.2, GameState.mouse_sensitivity * 1000.0, "%.1f", func(v: float) -> void:
		GameState.mouse_sensitivity = v / 1000.0
		GameState.save_user_settings()
	)

	var bots_check := CheckButton.new()
	bots_check.text = "Fill Empty LAN Slots with AI Bots"
	bots_check.button_pressed = GameState.fill_empty_slots_with_bots
	bots_check.toggled.connect(func(on: bool) -> void:
		GameState.fill_empty_slots_with_bots = on
		_on_gameplay_setting_changed()
	)
	grid.add_child(bots_check)
	_gameplay_controls["fill_bots"] = bots_check

	var diff_box := VBoxContainer.new()
	diff_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diff_box.add_theme_constant_override("separation", 4)
	grid.add_child(diff_box)
	var gp_diff_lbl := Label.new()
	gp_diff_lbl.text = "AI Bot Difficulty"
	gp_diff_lbl.add_theme_font_size_override("font_size", 13)
	diff_box.add_child(gp_diff_lbl)
	var gp_diff_opt := OptionButton.new()
	gp_diff_opt.add_item("Easy (Reaction Delay + Wider Spread)", GameConfig.BotDifficulty.EASY)
	gp_diff_opt.add_item("Normal (Standard AI)", GameConfig.BotDifficulty.NORMAL)
	gp_diff_opt.selected = int(GameState.bot_difficulty)
	gp_diff_opt.item_selected.connect(func(idx: int) -> void:
		GameState.bot_difficulty = gp_diff_opt.get_item_id(idx) as GameConfig.BotDifficulty
		_on_gameplay_setting_changed()
	)
	diff_box.add_child(gp_diff_opt)
	_gameplay_controls["bot_difficulty"] = gp_diff_opt

	return shell["root"]


# ============================================================================
# SUB-SCREEN 4: VIDEO SETTINGS (PS2 FILTER, RESOLUTION, DISPLAY MODE)
# ============================================================================

func _build_video_settings_screen() -> Control:
	var shell := _build_subscreen_shell("VIDEO SETTINGS", 600.0, 420.0)
	var body: VBoxContainer = shell["body"]

	# 1. PS2 Graphics Filter Toggle
	var ps2_row := HBoxContainer.new()
	body.add_child(ps2_row)
	var ps2_lbl := Label.new()
	ps2_lbl.text = "PS2 Graphics Filter (640x360 Dither & CRT)"
	ps2_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ps2_row.add_child(ps2_lbl)

	_video_ps2_check = CheckButton.new()
	_video_ps2_check.text = "ON" if GameState.ps2_filter_enabled else "OFF"
	_video_ps2_check.button_pressed = GameState.ps2_filter_enabled
	_video_ps2_check.toggled.connect(func(on: bool) -> void:
		GameState.ps2_filter_enabled = on
		_video_ps2_check.text = "ON" if on else "OFF"
		if _bg_ps2_rect != null and _bg_ps2_rect.material is ShaderMaterial:
			(_bg_ps2_rect.material as ShaderMaterial).set_shader_parameter("enabled", on)
		GameState.save_user_settings()
		_update_video_status("PS2 Filter set to %s" % ("ON" if on else "OFF"))
	)
	ps2_row.add_child(_video_ps2_check)

	body.add_child(HSeparator.new())

	# 2. Display Mode Dropdown (Windowed / Borderless Windowed / Fullscreen)
	var mode_row := HBoxContainer.new()
	body.add_child(mode_row)
	var ml := Label.new()
	ml.text = "Display Mode"
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_row.add_child(ml)

	_video_mode_option = OptionButton.new()
	_video_mode_option.custom_minimum_size = Vector2(240.0, 34.0)
	_video_mode_option.add_item("Windowed", GameConfig.DisplayMode.WINDOWED)
	_video_mode_option.add_item("Borderless Windowed", GameConfig.DisplayMode.BORDERLESS_WINDOWED)
	_video_mode_option.add_item("Fullscreen", GameConfig.DisplayMode.FULLSCREEN)
	_video_mode_option.selected = int(GameState.display_mode)
	_video_mode_option.item_selected.connect(func(idx: int) -> void:
		GameState.display_mode = _video_mode_option.get_item_id(idx) as GameConfig.DisplayMode
		_apply_and_save_video()
	)
	mode_row.add_child(_video_mode_option)

	# 3. Resolution Dropdown
	var res_row := HBoxContainer.new()
	body.add_child(res_row)
	var rl := Label.new()
	rl.text = "Window Resolution"
	rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_row.add_child(rl)

	_video_res_option = OptionButton.new()
	_video_res_option.custom_minimum_size = Vector2(240.0, 34.0)
	for i in range(GameConfig.VIDEO_RESOLUTIONS.size()):
		var r: Vector2i = GameConfig.VIDEO_RESOLUTIONS[i]
		var tag := " (4:3 Classic PS2)" if r == Vector2i(640, 480) else ""
		_video_res_option.add_item("%d x %d%s" % [r.x, r.y, tag], i)
	_video_res_option.selected = clampi(GameState.resolution_index, 0, GameConfig.VIDEO_RESOLUTIONS.size() - 1)
	_video_res_option.item_selected.connect(func(idx: int) -> void:
		GameState.resolution_index = idx
		_apply_and_save_video()
	)
	res_row.add_child(_video_res_option)

	var res_hint := Label.new()
	res_hint.text = "Note: Window Resolution resizes the game window in Windowed mode; Borderless Windowed and Fullscreen automatically match your display."
	res_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	res_hint.add_theme_font_size_override("font_size", 12)
	res_hint.modulate = Color(0.72, 0.74, 0.72)
	body.add_child(res_hint)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(spacer)

	_video_status_lbl = Label.new()
	_video_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_video_status_lbl.add_theme_font_size_override("font_size", 13)
	_video_status_lbl.modulate = Color(0.70, 0.90, 0.72)
	body.add_child(_video_status_lbl)
	_update_video_status("Video settings ready.")

	var apply_btn := _make_mc_button("APPLY VIDEO SETTINGS", true)
	apply_btn.pressed.connect(_apply_and_save_video)
	body.add_child(apply_btn)

	return shell["root"]


func _apply_and_save_video() -> void:
	GameState.apply_video_settings()
	GameState.save_user_settings()
	var r: Vector2i = GameConfig.VIDEO_RESOLUTIONS[GameState.resolution_index]
	var mode_names: Array[String] = ["Windowed", "Borderless Windowed", "Fullscreen"]
	_update_video_status("Applied: %s @ %dx%d (Saved)" % [mode_names[int(GameState.display_mode)], r.x, r.y])


func _update_video_status(txt: String) -> void:
	if _video_status_lbl != null:
		_video_status_lbl.text = txt


# ============================================================================
# SUB-SCREEN 5: SOUND SETTINGS (MASTER, MUSIC, FX)
# ============================================================================

func _build_sound_settings_screen() -> Control:
	var shell := _build_subscreen_shell("SOUND SETTINGS", 600.0, 420.0)
	var body: VBoxContainer = shell["body"]

	var note := Label.new()
	note.text = "Adjust overall volume, Soviet music & ambience, and weapon/combat sound effects."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	note.modulate = Color(0.78, 0.80, 0.76)
	body.add_child(note)

	body.add_child(HSeparator.new())

	_sound_master_slider = _add_sound_slider(body, "Master Volume", GameState.master_volume * 100.0, func(v: float) -> void:
		GameState.master_volume = v / 100.0
		GameState.apply_audio_settings()
		GameState.save_user_settings()
		_update_sound_status("Master Volume: %.0f%% (Saved)" % v)
	)

	_sound_music_slider = _add_sound_slider(body, "Music Volume", GameState.music_volume * 100.0, func(v: float) -> void:
		GameState.music_volume = v / 100.0
		GameState.apply_audio_settings()
		GameState.save_user_settings()
		_update_sound_status("Music Volume: %.0f%% (Saved)" % v)
	)

	_sound_fx_slider = _add_sound_slider(body, "FX Volume", GameState.fx_volume * 100.0, func(v: float) -> void:
		GameState.fx_volume = v / 100.0
		GameState.apply_audio_settings()
		GameState.save_user_settings()
		_update_sound_status("FX Volume: %.0f%% (Saved)" % v)
	)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(spacer)

	_sound_status_lbl = Label.new()
	_sound_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sound_status_lbl.add_theme_font_size_override("font_size", 13)
	_sound_status_lbl.modulate = Color(0.70, 0.90, 0.72)
	body.add_child(_sound_status_lbl)
	_update_sound_status("Audio settings saved automatically.")

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	body.add_child(btn_row)

	var test_fx_btn := _make_mc_button("TEST FX SOUND", false)
	test_fx_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_mc_button(test_fx_btn, Color(0.18, 0.36, 0.24, 0.96), Color(0.24, 0.48, 0.30, 0.98), Color(0.68, 0.84, 0.64))
	test_fx_btn.pressed.connect(func() -> void:
		AudioSynth.play_2d("ak47_shot", -4.0, 0.04)
		_update_sound_status("Playing FX preview...")
	)
	btn_row.add_child(test_fx_btn)

	var reset_btn := _make_mc_button("RESET AUDIO DEFAULTS", false)
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_mc_button(reset_btn, Color(0.42, 0.24, 0.12, 0.96), Color(0.56, 0.32, 0.16, 0.98), Color(0.95, 0.76, 0.34))
	reset_btn.pressed.connect(func() -> void:
		GameState.reset_audio_defaults()
		_sound_master_slider.set_value_no_signal(GameState.master_volume * 100.0)
		_sound_music_slider.set_value_no_signal(GameState.music_volume * 100.0)
		_sound_fx_slider.set_value_no_signal(GameState.fx_volume * 100.0)
		_sound_master_slider.value_changed.emit(_sound_master_slider.value)
		_sound_music_slider.value_changed.emit(_sound_music_slider.value)
		_sound_fx_slider.value_changed.emit(_sound_fx_slider.value)
		AudioSynth.play_2d("pickup", -5.0)
		_update_sound_status("Audio levels reset to default!")
	)
	btn_row.add_child(reset_btn)

	return shell["root"]


func _add_sound_slider(parent: VBoxContainer, title: String, initial_pct: float, on_change: Callable) -> HSlider:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	parent.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)

	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(lbl)

	var val_lbl := Label.new()
	val_lbl.text = "%.0f%%" % initial_pct
	val_lbl.add_theme_font_override("font", GameState.get_mono_font())
	val_lbl.add_theme_font_size_override("font_size", 15)
	val_lbl.modulate = Color(0.96, 0.84, 0.42)
	header.add_child(val_lbl)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = initial_pct
	slider.value_changed.connect(func(v: float) -> void:
		val_lbl.text = "%.0f%%" % v
		on_change.call(v)
	)
	box.add_child(slider)
	return slider


func _update_sound_status(txt: String) -> void:
	if _sound_status_lbl != null:
		_sound_status_lbl.text = txt


# ============================================================================
# SUB-SCREEN 5: CONTROLS & KEYBINDS
# ============================================================================

func _build_controls_screen() -> Control:
	var shell := _build_subscreen_shell("CONTROLS, KEYBINDS & ARSENAL", 880.0, 520.0)
	var body: VBoxContainer = shell["body"]

	var hbox := HBoxContainer.new()
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 18)
	body.add_child(hbox)

	# Left: Rebindable Keybinds list
	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 8)
	hbox.add_child(lv)

	var top_r := HBoxContainer.new()
	lv.add_child(top_r)
	_rebind_hint_lbl = Label.new()
	_rebind_hint_lbl.text = "Click any action to rebind to a key or mouse button (ESC cancels)."
	_rebind_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rebind_hint_lbl.add_theme_font_size_override("font_size", 12)
	_rebind_hint_lbl.modulate = Color(0.76, 0.84, 0.78)
	top_r.add_child(_rebind_hint_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(scroll)

	var bv := VBoxContainer.new()
	bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bv.add_theme_constant_override("separation", 6)
	scroll.add_child(bv)

	_keybind_buttons.clear()
	for item: Dictionary in GameState.REBINDABLE_ACTIONS:
		var act: String = item["action"]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		bv.add_child(row)

		var lbl := Label.new()
		lbl.text = str(item["label"])
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13)
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(150.0, 28.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_override("font", GameState.get_mono_font())
		btn.pressed.connect(func() -> void: _begin_rebind(act))
		row.add_child(btn)
		_keybind_buttons[act] = btn

	# Prominent Reset Keybinds to Default button right below the keybind list!
	var reset_btn := _make_mc_button("RESET KEYBINDS TO DEFAULT", false)
	reset_btn.custom_minimum_size = Vector2(0.0, 38.0)
	_style_mc_button(reset_btn, Color(0.42, 0.24, 0.12, 0.96), Color(0.56, 0.32, 0.16, 0.98), Color(0.95, 0.76, 0.34))
	reset_btn.pressed.connect(func() -> void:
		_cancel_rebind()
		GameState.reset_default_keybinds()
		AudioSynth.play_2d("pickup", -5.0)
		_rebind_hint_lbl.text = "All keybinds reset to default!"
	)
	lv.add_child(reset_btn)

	# Right: Arsenal & Single-Consumable Survival Summary
	var rv := VBoxContainer.new()
	rv.custom_minimum_size = Vector2(315.0, 0.0)
	rv.add_theme_constant_override("separation", 8)
	hbox.add_child(rv)

	var ars_hdr := Label.new()
	ars_hdr.text = "ARSENAL & SURVIVAL"
	ars_hdr.modulate = Color(0.96, 0.82, 0.38)
	rv.add_child(ars_hdr)

	var ars := Label.new()
	ars.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ars.add_theme_font_size_override("font_size", 13)
	ars.text = (
		"STARTER MELEE:\n"
		+ " • Gopniks: Butterfly Knife\n"
		+ " • Russian Cops: PR-73 Baton\n\n"
		+ "FIREARM PICKUPS (Hold 1 at a time):\n"
		+ " • M9 Beretta Pistol (Max 75 ammo)\n"
		+ " • MP-38 SMG — slow & low recoil (Max 128 ammo)\n"
		+ " • AK-47 Assault Rifle (Max 120 ammo)\n"
		+ " • Sawed-Off Shotgun (Max 18 ammo)\n"
		+ " • Mosin-Nagant Rifle (Max 20 ammo)\n"
		+ " • Fallen foes drop their firearm — walk over\n"
		+ "   a matching gun to add ammo up to its cap!\n"
		+ " • Hold Zoom (default RMB) to aim tighter.\n\n"
		+ "HEALING (Hold 1 item: Cigarette OR Vodka):\n"
		+ " • Cigarette: +25 HP (fast 1.5s smoke)\n"
		+ " • Vodka: Full Heal (slow 4.5s — vulnerable!)\n"
		+ " • Press Interact near another weapon or\n"
		+ "   healing item to swap!"
	)
	rv.add_child(ars)

	return shell["root"]


# ============================================================================
# SHARED HELPERS & STATE SYNC
# ============================================================================

func _build_subscreen_shell(title_text: String, width: float, height: float) -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)

	var card := _make_card(Color(0.06, 0.07, 0.08, 0.95), Color(0.74, 0.20, 0.16))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -width * 0.5
	card.offset_right = width * 0.5
	card.offset_top = -height * 0.5
	card.offset_bottom = height * 0.5
	root.add_child(card)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	card.add_child(outer)

	var hdr_bar := PanelContainer.new()
	var hdr_style := StyleBoxFlat.new()
	hdr_style.bg_color = Color(0.50, 0.12, 0.11, 0.92)
	hdr_style.border_color = Color(0.92, 0.78, 0.34)
	hdr_style.border_width_left = 5
	hdr_style.content_margin_left = 14.0
	hdr_style.content_margin_right = 14.0
	hdr_style.content_margin_top = 7.0
	hdr_style.content_margin_bottom = 7.0
	hdr_bar.add_theme_stylebox_override("panel", hdr_style)
	outer.add_child(hdr_bar)

	var hdr := Label.new()
	hdr.text = title_text
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hdr.add_theme_font_override("font", GameState.get_title_font())
	hdr.add_theme_font_size_override("font_size", 22)
	hdr.modulate = Color(0.98, 0.90, 0.64)
	hdr_bar.add_child(hdr)

	var body := VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	outer.add_child(body)

	var back_row := HBoxContainer.new()
	back_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	outer.add_child(back_row)

	var btn_back := _make_mc_button("‹ RETURN TO DOSSIER", false)
	btn_back.custom_minimum_size = Vector2(230.0, 38.0)
	btn_back.pressed.connect(func() -> void: _show_screen(Screen.HOME))
	back_row.add_child(btn_back)

	return {"root": root, "body": body}


func _show_screen(scr: Screen) -> void:
	_cancel_rebind()
	_current_screen = scr
	for k_v: Variant in _screens.keys():
		var k: Screen = int(k_v) as Screen
		(_screens[k] as Control).visible = (k == scr)
	# Keep Home screen crisp so the Khrushchevka CCTV feed pops; darken sub-menus for readability
	_scrim.color = Color(0.03, 0.04, 0.05, 0.16 if scr == Screen.HOME else 0.68)
	_update_home_dossier()


func _update_home_dossier() -> void:
	if _footer_callsign_lbl != null:
		_footer_callsign_lbl.text = "CALLSIGN: %s" % GameState.player_name.to_upper()
	if _quick_op_lbl != null:
		var map_info := GameState.get_map_info(GameState.selected_map_id)
		var mode_str := "FFA" if GameState.selected_mode == GameConfig.GameMode.FREE_FOR_ALL else "TDM"
		var ai_str := GameConfig.bot_difficulty_display_name(GameState.bot_difficulty)
		_quick_op_lbl.text = "NEXT OP: %s // %s // %d BOTS (%s)" % [str(map_info["name"]).to_upper(), mode_str, GameState.bot_count, ai_str]


func _set_bot_count(new_count: int) -> void:
	var clamped := clampi(new_count, GameConfig.MIN_BOT_COUNT, GameConfig.MAX_BOT_COUNT)
	if GameState.bot_count == clamped:
		# Still keep widgets synced in case user typed out-of-range
		if _sp_bot_count_spin != null and int(_sp_bot_count_spin.value) != clamped:
			_sp_bot_count_spin.set_value_no_signal(float(clamped))
		if _lan_bot_count_spin != null and int(_lan_bot_count_spin.value) != clamped:
			_lan_bot_count_spin.set_value_no_signal(float(clamped))
		return
	GameState.bot_count = clamped
	if _sp_bot_count_spin != null:
		_sp_bot_count_spin.set_value_no_signal(float(clamped))
	if _lan_bot_count_spin != null:
		_lan_bot_count_spin.set_value_no_signal(float(clamped))
	if _gameplay_controls.has("bot_count"):
		var s: HSlider = _gameplay_controls["bot_count"] as HSlider
		if int(s.value) != clamped:
			s.value = float(clamped)
	_on_gameplay_setting_changed()


func _on_callsign_edited(new_text: String) -> void:
	NetworkManager.update_local_lobby_profile(new_text, GameState.player_team)
	GameState.save_user_settings()
	if _sp_name_input != null and _sp_name_input.text != new_text:
		_sp_name_input.text = new_text
	if _lan_name_input != null and _lan_name_input.text != new_text:
		_lan_name_input.text = new_text
	_update_home_dossier()


func _sync_singleplayer_ui() -> void:
	if GameState.selected_mode == GameConfig.GameMode.FREE_FOR_ALL:
		_team_row.visible = false
		_mode_desc.text = "Everyone fights everyone! Kills give points. Respawn timer: %.0fs." % GameState.ffa_respawn_time
	else:
		_team_row.visible = true
		_mode_desc.text = "Russian Cops vs Gopniks. No respawn per round (First to %d). Timer end = Draw." % GameState.tdm_rounds_to_win

	for map_id: String in _map_buttons.keys():
		var btn: Button = _map_buttons[map_id]
		if map_id == GameState.selected_map_id:
			_style_mc_button(btn, Color(0.46, 0.30, 0.12, 0.96), Color(0.58, 0.38, 0.16, 0.98), Color(0.96, 0.80, 0.34))
		else:
			_style_mc_button(btn, Color(0.14, 0.16, 0.18, 0.92), Color(0.22, 0.24, 0.28, 0.96), Color(0.38, 0.40, 0.42))

	var map_info := GameState.get_map_info(GameState.selected_map_id)
	_map_detail_title.text = "%s  [%s]" % [map_info["name"], map_info["size_tag"]]
	_map_detail_desc.text = map_info["subtitle"]
	_settings_summary_lbl.text = "Rules: %d Bots (%s) | %d HP | Pickups %.0f%% | Wpn %.0fs | Med %.0fs" % [
		GameState.bot_count,
		GameConfig.bot_difficulty_display_name(GameState.bot_difficulty),
		int(GameState.starting_health),
		GameState.pickup_spawn_density * 100.0,
		GameState.weapon_respawn_time,
		GameState.consumable_respawn_time,
	]
	if _sp_bot_count_spin != null:
		_sp_bot_count_spin.set_value_no_signal(float(GameState.bot_count))
	if _lan_bot_count_spin != null:
		_lan_bot_count_spin.set_value_no_signal(float(GameState.bot_count))
	if _sp_bot_diff_option != null:
		_sp_bot_diff_option.selected = int(GameState.bot_difficulty)
	if _gameplay_controls.has("bot_difficulty"):
		(_gameplay_controls["bot_difficulty"] as OptionButton).selected = int(GameState.bot_difficulty)
	_update_home_dossier()


func _add_setting_slider(parent: GridContainer, key: String, title: String, min_v: float, max_v: float, step_v: float, initial: float, fmt: String, on_change: Callable) -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	parent.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(lbl)

	var val_lbl := Label.new()
	val_lbl.text = fmt % initial
	val_lbl.add_theme_font_size_override("font_size", 13)
	val_lbl.modulate = Color(0.96, 0.84, 0.42)
	header.add_child(val_lbl)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = initial
	slider.value_changed.connect(func(v: float) -> void:
		val_lbl.text = fmt % v
		on_change.call(v)
	)
	box.add_child(slider)
	_gameplay_controls[key] = slider


func _on_gameplay_setting_changed() -> void:
	_sync_singleplayer_ui()
	NetworkManager.broadcast_settings_from_host()


func _on_reset_gameplay_settings() -> void:
	GameState.reset_gameplay_defaults()
	(_gameplay_controls["weapon_respawn"] as HSlider).value = GameState.weapon_respawn_time
	(_gameplay_controls["consumable_respawn"] as HSlider).value = GameState.consumable_respawn_time
	(_gameplay_controls["pickup_density"] as HSlider).value = GameState.pickup_spawn_density * 100.0
	(_gameplay_controls["ammo_mult"] as HSlider).value = GameState.ammo_multiplier
	(_gameplay_controls["start_hp"] as HSlider).value = GameState.starting_health
	(_gameplay_controls["bot_count"] as HSlider).value = float(GameState.bot_count)
	(_gameplay_controls["max_players"] as HSlider).value = float(GameState.max_players)
	(_gameplay_controls["ffa_dur"] as HSlider).value = GameState.ffa_match_duration
	(_gameplay_controls["ffa_respawn"] as HSlider).value = GameState.ffa_respawn_time
	(_gameplay_controls["tdm_dur"] as HSlider).value = GameState.tdm_round_duration
	(_gameplay_controls["tdm_rounds"] as HSlider).value = float(GameState.tdm_rounds_to_win)
	(_gameplay_controls["fill_bots"] as CheckButton).button_pressed = GameState.fill_empty_slots_with_bots
	if _gameplay_controls.has("bot_difficulty"):
		(_gameplay_controls["bot_difficulty"] as OptionButton).selected = int(GameState.bot_difficulty)
	_on_gameplay_setting_changed()


func _begin_rebind(action_name: String) -> void:
	_rebinding_action = action_name
	_refresh_keybind_buttons()
	_rebind_hint_lbl.text = "Listening... Press any key or mouse button (ESC to cancel)."


func _cancel_rebind() -> void:
	if _rebinding_action.is_empty():
		return
	_rebinding_action = ""
	_refresh_keybind_buttons()
	_rebind_hint_lbl.text = "Rebind cancelled."


func _refresh_keybind_buttons() -> void:
	for act_v: Variant in _keybind_buttons.keys():
		var act := str(act_v)
		var btn: Button = _keybind_buttons[act]
		if act == _rebinding_action:
			btn.text = "[ PRESS KEY... ]"
			_style_mc_button(btn, Color(0.68, 0.20, 0.14, 0.96), Color(0.78, 0.26, 0.16, 0.98), Color(1.0, 0.85, 0.35))
		else:
			btn.text = "[ %s ]" % GameState.get_action_bind_label(act)
			_style_mc_button(btn, Color(0.16, 0.18, 0.21, 0.94), Color(0.24, 0.27, 0.32, 0.98), Color(0.46, 0.44, 0.38))


func _refresh_lan_ui() -> void:
	if _lan_roster_box == null:
		return
	for child: Node in _lan_roster_box.get_children():
		child.queue_free()

	if _lan_bot_count_spin != null:
		_lan_bot_count_spin.set_value_no_signal(float(GameState.bot_count))
		_lan_bot_count_spin.editable = NetworkManager.is_host() and GameState.fill_empty_slots_with_bots

	if not NetworkManager.is_online():
		var empty_lbl := Label.new()
		empty_lbl.text = "Not connected. Host a LAN server or join one above."
		empty_lbl.modulate = Color(0.66, 0.68, 0.70)
		_lan_roster_box.add_child(empty_lbl)
		_btn_launch_lan.disabled = true
		_btn_leave_lan.disabled = true
		return

	_btn_leave_lan.disabled = false
	_btn_launch_lan.disabled = not NetworkManager.is_host()
	_btn_launch_lan.text = "LAUNCH (%s)" % GameState.get_map_info(GameState.selected_map_id)["name"] if NetworkManager.is_host() else "WAITING FOR HOST..."

	var peer_ids: Array = NetworkManager.lobby_players.keys()
	peer_ids.sort()
	for pid_v: Variant in peer_ids:
		var pid := int(pid_v)
		var info: Dictionary = NetworkManager.lobby_players[pid]
		var team := int(info.get("team", int(GameConfig.Team.GOPNIKS))) as GameConfig.Team
		var role_tag := " [HOST]" if pid == 1 else ""
		var row := Label.new()
		row.text = " • %s%s   —   %s" % [str(info.get("name", "Player")), role_tag, GameConfig.team_display_name(team)]
		row.modulate = GameConfig.team_color(team)
		_lan_roster_box.add_child(row)


func _refresh_lan_server_list(servers: Array[Dictionary]) -> void:
	if _lan_servers_box == null:
		return
	for child: Node in _lan_servers_box.get_children():
		child.queue_free()

	if servers.is_empty():
		var lbl := Label.new()
		lbl.text = "No LAN servers detected yet."
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.modulate = Color(0.65, 0.68, 0.70)
		_lan_servers_box.add_child(lbl)
		return

	for srv: Dictionary in servers:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_lan_servers_box.add_child(row)

		var info_lbl := Label.new()
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.text = "%s | %s | %s | %d/%d (%s)" % [
			str(srv["name"]),
			str(srv["map"]),
			str(srv["mode"]),
			int(srv["players"]),
			int(srv["max_players"]),
			str(srv["ip"]),
		]
		row.add_child(info_lbl)

		var join_btn := Button.new()
		join_btn.text = "JOIN"
		join_btn.custom_minimum_size = Vector2(72.0, 26.0)
		var ip_str := str(srv["ip"])
		var port_num := int(srv["port"])
		join_btn.pressed.connect(func() -> void: NetworkManager.join_lan_server(ip_str, port_num))
		row.add_child(join_btn)


func _on_lan_status_changed(status_text: String, _is_connected: bool) -> void:
	if _lan_status_lbl != null:
		_lan_status_lbl.text = "Status: %s" % status_text
	_refresh_lan_ui()


func _make_mc_button(label_text: String, is_primary: bool) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0.0, 44.0)
	btn.add_theme_font_size_override("font_size", 16 if is_primary else 14)
	if is_primary:
		_style_mc_button(btn, Color(0.62, 0.16, 0.14, 0.95), Color(0.78, 0.22, 0.18, 0.98), Color(0.95, 0.80, 0.36))
	else:
		_style_mc_button(btn, Color(0.24, 0.25, 0.27, 0.92), Color(0.34, 0.36, 0.39, 0.96), Color(0.68, 0.68, 0.64))
	return btn


func _style_mc_button(btn: Button, normal_col: Color, hover_col: Color, border_col: Color = Color(0.68, 0.68, 0.64)) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = normal_col
	n.border_color = border_col
	n.border_width_left = 4
	n.border_width_top = 1
	n.border_width_right = 1
	n.border_width_bottom = 1
	n.content_margin_left = 10.0
	n.content_margin_right = 10.0
	n.content_margin_top = 6.0
	n.content_margin_bottom = 6.0

	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = hover_col
	h.border_color = Color(0.98, 0.86, 0.40)
	h.border_width_left = 6

	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = normal_col.darkened(0.25)

	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)


func _make_card(bg_col: Color, border_col: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = bg_col
	style.border_color = border_col
	style.border_width_left = 1
	style.border_width_top = 3
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 16.0
	panel.add_theme_stylebox_override("panel", style)
	return panel
