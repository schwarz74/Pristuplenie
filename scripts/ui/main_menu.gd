class_name MainMenu
extends Control
## Main Menu for Pristuplenie.
## Lets the player choose Game Mode (FFA / TDM), Map (Dvor Courtyard / Khrushchevka Apartments),
## Team (Gopniks / Russian Cops in TDM), and PS2 Graphics Filter before launching.

var _mode_option: OptionButton
var _map_option: OptionButton
var _team_row: HBoxContainer
var _team_option: OptionButton
var _mode_desc: Label
var _map_desc: Label


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_ui()
	_sync_descriptions()


func _build_ui() -> void:
	# Gritty dark concrete backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.09, 0.10, 0.11)
	add_child(bg)

	# Accent Soviet red top stripe
	var stripe := ColorRect.new()
	stripe.set_anchors_preset(Control.PRESET_TOP_WIDE)
	stripe.offset_bottom = 8.0
	stripe.color = Color(0.72, 0.16, 0.14)
	add_child(stripe)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var main_hbox := HBoxContainer.new()
	main_hbox.add_theme_constant_override("separation", 28)
	center.add_child(main_hbox)

	# LEFT PANEL: Match Setup
	var left_panel := _make_card(440.0)
	main_hbox.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 12)
	left_panel.add_child(lv)

	var title := Label.new()
	title.text = "PRISTUPLENIE"
	title.add_theme_font_size_override("font_size", 38)
	title.modulate = Color(0.95, 0.80, 0.34)
	lv.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "PS2-Style Fast-Paced Russian FPS  |  8 Players"
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.modulate = Color(0.72, 0.74, 0.70)
	lv.add_child(subtitle)

	var sep := HSeparator.new()
	lv.add_child(sep)

	# Game Mode selector
	var mode_lbl := Label.new()
	mode_lbl.text = "GAME MODE"
	mode_lbl.modulate = Color(0.90, 0.82, 0.56)
	lv.add_child(mode_lbl)

	_mode_option = OptionButton.new()
	_mode_option.add_item("Free For All (8 Gopniks, 10s Respawn)", GameConfig.GameMode.FREE_FOR_ALL)
	_mode_option.add_item("Team Deathmatch (Cops vs Gopniks, Rounds)", GameConfig.GameMode.TEAM_DEATHMATCH)
	_mode_option.selected = 0 if GameState.selected_mode == GameConfig.GameMode.FREE_FOR_ALL else 1
	_mode_option.item_selected.connect(_on_mode_selected)
	lv.add_child(_mode_option)

	_mode_desc = Label.new()
	_mode_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mode_desc.add_theme_font_size_override("font_size", 13)
	_mode_desc.modulate = Color(0.76, 0.78, 0.76)
	lv.add_child(_mode_desc)

	# Team selector (TDM only)
	_team_row = HBoxContainer.new()
	_team_row.add_theme_constant_override("separation", 12)
	lv.add_child(_team_row)

	var team_lbl := Label.new()
	team_lbl.text = "YOUR TEAM:"
	team_lbl.modulate = Color(0.90, 0.82, 0.56)
	_team_row.add_child(team_lbl)

	_team_option = OptionButton.new()
	_team_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_team_option.add_item("Gopniks (Butterfly Knife)", GameConfig.Team.GOPNIKS)
	_team_option.add_item("Russian Cops (Police Baton)", GameConfig.Team.COPS)
	_team_option.selected = 0 if GameState.player_team == GameConfig.Team.GOPNIKS else 1
	_team_option.item_selected.connect(func(idx: int) -> void:
		GameState.player_team = _team_option.get_item_id(idx) as GameConfig.Team
	)
	_team_row.add_child(_team_option)

	# Map selector
	var map_lbl := Label.new()
	map_lbl.text = "MAP"
	map_lbl.modulate = Color(0.90, 0.82, 0.56)
	lv.add_child(map_lbl)

	_map_option = OptionButton.new()
	var selected_map_idx := 0
	for i in range(GameState.maps.size()):
		var entry: Dictionary = GameState.maps[i]
		_map_option.add_item(entry["name"], i)
		if entry["id"] == GameState.selected_map_id:
			selected_map_idx = i
	_map_option.selected = selected_map_idx
	_map_option.item_selected.connect(_on_map_selected)
	lv.add_child(_map_option)

	_map_desc = Label.new()
	_map_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_desc.add_theme_font_size_override("font_size", 13)
	_map_desc.modulate = Color(0.76, 0.78, 0.76)
	lv.add_child(_map_desc)

	# PS2 Filter toggle
	var ps2_toggle := CheckButton.new()
	ps2_toggle.text = "PS2 Retro Graphics Filter (640x360 + Dither)"
	ps2_toggle.button_pressed = GameState.ps2_filter_enabled
	ps2_toggle.toggled.connect(func(on: bool) -> void:
		GameState.ps2_filter_enabled = on
	)
	lv.add_child(ps2_toggle)

	# Action buttons
	var btn_start := Button.new()
	btn_start.text = "START MATCH"
	btn_start.custom_minimum_size = Vector2(0.0, 48.0)
	btn_start.add_theme_font_size_override("font_size", 20)
	btn_start.pressed.connect(_on_start_pressed)
	lv.add_child(btn_start)

	var btn_quit := Button.new()
	btn_quit.text = "QUIT"
	btn_quit.custom_minimum_size = Vector2(0.0, 34.0)
	btn_quit.pressed.connect(func() -> void: get_tree().quit())
	lv.add_child(btn_quit)

	# RIGHT PANEL: Controls & Loadout Briefing
	var right_panel := _make_card(370.0)
	main_hbox.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right_panel.add_child(rv)

	var info_title := Label.new()
	info_title.text = "CONTROLS & RULES"
	info_title.add_theme_font_size_override("font_size", 20)
	info_title.modulate = Color(0.95, 0.80, 0.34)
	rv.add_child(info_title)

	var rules := Label.new()
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.add_theme_font_size_override("font_size", 13)
	rules.modulate = Color(0.84, 0.84, 0.80)
	rules.text = (
		"MOVEMENT:  WASD  |  SHIFT Sprint  |  CTRL Crouch  |  SPACE Jump\n"
		+ "COMBAT:    LMB Fire/Slash  |  R Reload  |  1 Melee  |  2 Firearm\n"
		+ "PICKUPS:   Walk over to loot  |  E Swap carried firearm\n"
		+ "HEALING:   3 or C = Cigarette (+25 HP, quick 1.5s)\n"
		+ "           4 or V = Vodka (+100 HP, slow 4.5s — vulnerable!)\n"
		+ "MATCH:     TAB Scoreboard  |  ESC Pause / Settings\n\n"
		+ "WEAPONS (1 firearm at a time, limited ammo):\n"
		+ " - Starters: Butterfly Knife (Gopnik) / Police Baton (Cop)\n"
		+ " - Pickups: M9 Beretta, AK-47, Sawed-Off Shotgun, Mosin Rifle\n\n"
		+ "NO AUTO-REGEN: Start at 100 HP. Scavenge Cigarettes & Vodka!"
	)
	rv.add_child(rules)


func _on_mode_selected(index: int) -> void:
	GameState.selected_mode = _mode_option.get_item_id(index) as GameConfig.GameMode
	_sync_descriptions()


func _on_map_selected(index: int) -> void:
	var entry: Dictionary = GameState.maps[index]
	GameState.selected_map_id = entry["id"]
	_sync_descriptions()


func _sync_descriptions() -> void:
	if GameState.selected_mode == GameConfig.GameMode.FREE_FOR_ALL:
		_team_row.visible = false
		_mode_desc.text = "Everyone fights everyone! Kills give points. 10-second respawn timer. Most kills at 00:00 wins."
	else:
		_team_row.visible = true
		_mode_desc.text = "4v4 Russian Cops vs Gopniks. No respawn during rounds — eliminate the enemy team to win. Timer end = Draw."

	var map_info := GameState.get_map_info(GameState.selected_map_id)
	_map_desc.text = map_info["subtitle"]


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/match.tscn")


func _make_card(min_w: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(min_w, 0.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.13, 0.14, 0.96)
	style.border_color = Color(0.55, 0.48, 0.34)
	style.set_border_width_all(2)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	panel.add_theme_stylebox_override("panel", style)
	return panel
