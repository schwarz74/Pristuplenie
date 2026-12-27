class_name GameHUD
extends Control
## Retro PS2-styled FPS HUD for Pristuplenie.
## Displays health, consumables (Cigarettes & Vodka), active weapon/ammo,
## pickup swap prompt, consumption progress bar, timer, FFA/TDM match info,
## killfeed, hitmarker, damage flash, death/respawn overlay, and Tab scoreboard.

signal play_again_requested()
signal main_menu_requested()

var _match: MatchManager = null
var _player: PlayerController = null

# Core UI nodes
var _damage_flash: ColorRect
var _crosshair_box: Control
var _crosshair_bars: Array[ColorRect] = []
var _hitmarker_label: Label
var _timer_label: Label
var _mode_strip_label: Label
var _health_label: Label
var _health_bar: ProgressBar
var _consumables_label: Label
var _weapon_name_label: Label
var _ammo_label: Label
var _slots_label: Label
var _prompt_label: Label
var _toast_label: Label
var _speed_label: Label

# Consumable progress widget
var _consume_panel: PanelContainer
var _consume_title: Label
var _consume_bar: ProgressBar

# Announcements & Death/Respawn overlay
var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _death_label: Label
var _respawn_hint_panel: PanelContainer
var _respawn_hint_label: Label

# Killfeed
var _killfeed_box: VBoxContainer
var _killfeed_entries: Array[Dictionary] = []

# Scoreboard & Match Over
var _scoreboard_panel: PanelContainer
var _scoreboard_title: Label
var _scoreboard_rows: VBoxContainer
var _match_over_buttons: HBoxContainer

var _hitmarker_timer: float = 0.0
var _banner_timer: float = 0.0
var _toast_timer: float = 0.0
var _match_over_visible: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud_layout()


func bind_match(match_mgr: MatchManager, player: PlayerController) -> void:
	_match = match_mgr
	_player = player


func trigger_hitmarker(is_crit: bool) -> void:
	_hitmarker_timer = 0.16
	_hitmarker_label.visible = true
	_hitmarker_label.modulate = Color(1.0, 0.25, 0.20) if is_crit else Color(1.0, 0.96, 0.80)


func show_banner(title: String, subtitle: String, duration: float) -> void:
	_banner_title.text = title
	_banner_sub.text = subtitle
	_banner_panel.visible = true
	_banner_timer = duration


func show_status_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_label.visible = true
	_toast_timer = 2.6


func add_killfeed(killer_name: String, killer_col: Color, weapon: String, victim_name: String, victim_col: Color, is_hs: bool) -> void:
	var row := RichTextLabel.new()
	row.bbcode_enabled = true
	row.fit_content = true
	row.scroll_active = false
	row.custom_minimum_size = Vector2(360.0, 22.0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hs_tag := " [color=#ff4433][HS][/color]" if is_hs else ""
	row.text = "[right][color=#%s]%s[/color]  [color=#d8c882][%s][/color]%s  [color=#%s]%s[/color][/right]" % [
		killer_col.to_html(false),
		killer_name,
		weapon,
		hs_tag,
		victim_col.to_html(false),
		victim_name,
	]
	_killfeed_box.add_child(row)
	_killfeed_entries.append({"node": row, "timer": 6.5})
	if _killfeed_entries.size() > 5:
		var oldest: Dictionary = _killfeed_entries.pop_front()
		var n: Node = oldest["node"]
		if is_instance_valid(n):
			n.queue_free()


func show_match_over(title: String, subtitle: String) -> void:
	_match_over_visible = true
	_scoreboard_title.text = "%s\n%s" % [title, subtitle]
	_scoreboard_panel.visible = true
	_match_over_buttons.visible = true
	_refresh_scoreboard()


func _process(delta: float) -> void:
	if _hitmarker_timer > 0.0:
		_hitmarker_timer -= delta
		if _hitmarker_timer <= 0.0:
			_hitmarker_label.visible = false

	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.visible = false

	# Expire killfeed entries
	for i in range(_killfeed_entries.size() - 1, -1, -1):
		_killfeed_entries[i]["timer"] = float(_killfeed_entries[i]["timer"]) - delta
		if float(_killfeed_entries[i]["timer"]) <= 0.0:
			var n: Node = _killfeed_entries[i]["node"]
			if is_instance_valid(n):
				n.queue_free()
			_killfeed_entries.remove_at(i)

	if _match == null or _player == null:
		return

	_update_top_bar()
	_update_player_vitals()
	_update_scoreboard_visibility()


@warning_ignore("integer_division")
func _update_top_bar() -> void:
	var secs := int(ceilf(_match.time_remaining))
	var mins := secs / 60
	var rem := secs % 60
	_timer_label.text = "%02d:%02d" % [mins, rem]
	_timer_label.modulate = Color(1.0, 0.35, 0.25) if secs <= 15 else Color(0.95, 0.90, 0.72)

	if _match.mode == GameConfig.GameMode.TEAM_DEATHMATCH:
		var g_alive := _match.get_alive_count(GameConfig.Team.GOPNIKS)
		var c_alive := _match.get_alive_count(GameConfig.Team.COPS)
		_mode_strip_label.text = "ROUND %d  |  COPS %d (%d alive)   vs   (%d alive) %d GOPNIKS" % [
			_match.current_round,
			_match.cop_round_wins,
			c_alive,
			g_alive,
			_match.gopnik_round_wins,
		]
	else:
		var sorted := _match.get_sorted_combatants()
		var leader_txt := ""
		if not sorted.is_empty():
			leader_txt = "1ST: %s (%d)" % [sorted[0].display_name, sorted[0].kills]
		_mode_strip_label.text = "FREE FOR ALL  |  %s  |  YOU: %d KILLS" % [leader_txt, _player.kills]


func _update_player_vitals() -> void:
	# Damage flash
	var vig := _player.get_damage_vignette()
	_damage_flash.color = Color(0.75, 0.06, 0.04, vig * 0.45)

	# Crosshair visibility & dynamic zoom tightening
	_crosshair_box.visible = _player.is_alive and not _player.is_consuming and not _match_over_visible
	if _crosshair_bars.size() == 4:
		var z := _player.zoom_blend
		var gap := lerpf(4.0, 1.5, z)
		var bar_len := lerpf(7.0, 5.0, z)
		var ch_col := Color(0.95, 0.95, 0.85, 0.90).lerp(Color(1.0, 0.92, 0.55, 0.95), z)
		_crosshair_bars[0].position = Vector2(-(gap + bar_len), -1.0)
		_crosshair_bars[0].size = Vector2(bar_len, 2.0)
		_crosshair_bars[1].position = Vector2(gap, -1.0)
		_crosshair_bars[1].size = Vector2(bar_len, 2.0)
		_crosshair_bars[2].position = Vector2(-1.0, -(gap + bar_len))
		_crosshair_bars[2].size = Vector2(2.0, bar_len)
		_crosshair_bars[3].position = Vector2(-1.0, gap)
		_crosshair_bars[3].size = Vector2(2.0, bar_len)
		for bar: ColorRect in _crosshair_bars:
			bar.color = ch_col

	# Health bar (shows spectated player's HP when spectating; scales to custom Starting Health)
	var hp_target: Combatant = _player
	if not _player.is_alive:
		var spec_target := _player.get_spectate_target()
		if spec_target != null:
			hp_target = spec_target

	var hp := int(ceilf(hp_target.health))
	_health_label.text = "+ %d HP" % hp
	_health_bar.max_value = hp_target.max_health
	_health_bar.value = hp_target.health
	var hp_ratio := hp_target.health / maxf(1.0, hp_target.max_health)
	if hp_ratio > 0.60:
		_health_label.modulate = Color(0.55, 0.92, 0.52)
	elif hp_ratio > 0.30:
		_health_label.modulate = Color(0.96, 0.76, 0.28)
	else:
		_health_label.modulate = Color(0.98, 0.28, 0.24)

	# Single healing item slot (either Cigarette OR Vodka, bound to one key)
	var heal_key := GameState.get_action_bind_label("use_consumable")
	if _player.has_consumable:
		var c_data := GameState.get_consumable(_player.held_consumable_id)
		var effect_txt := "+25 HP" if _player.held_consumable_id == GameConfig.ConsumableId.CIGARETTE else "FULL HEAL"
		_consumables_label.text = "[%s] HEAL: %s (%s)" % [heal_key, c_data.display_name.to_upper(), effect_txt]
		_consumables_label.modulate = c_data.pickup_color.lightened(0.25)
	else:
		_consumables_label.text = "[%s] HEAL: EMPTY" % heal_key
		_consumables_label.modulate = Color(0.68, 0.70, 0.68)

	# Active weapon & ammo
	var w_data := _player.get_active_weapon_data()
	_weapon_name_label.text = w_data.display_name.to_upper()
	if w_data.is_melee:
		_ammo_label.text = "MELEE"
	elif _player.is_reloading:
		_ammo_label.text = "RELOADING..."
	else:
		_ammo_label.text = "%d / %d" % [_player.primary_mag_ammo, _player.primary_reserve_ammo]

	var melee_name := GameState.get_weapon(_player.melee_weapon_id).short_name
	var primary_txt := "EMPTY"
	if _player.has_primary:
		primary_txt = "%s (%d)" % [GameState.get_weapon(_player.primary_weapon_id).short_name, _player.get_primary_total_ammo()]
	_slots_label.text = "[%s] %s   |   [%s] %s" % [
		GameState.get_action_bind_label("slot_melee"),
		melee_name,
		GameState.get_action_bind_label("slot_primary"),
		primary_txt,
	]

	# Interact / Swap prompt
	var prompt := _player.get_interact_prompt()
	_prompt_label.text = prompt
	_prompt_label.visible = not prompt.is_empty()

	# Counter-Strike style velocity & bhop streak readout
	if _player.is_alive and not _match_over_visible and (_player.horizontal_speed > GameConfig.WALK_SPEED + 0.5 or _player.bhop_streak > 0):
		_speed_label.visible = true
		var spd := _player.horizontal_speed
		if _player.bhop_streak > 0:
			_speed_label.text = "VEL %04.1f m/s  [BHOP x%d]" % [spd, _player.bhop_streak]
		else:
			_speed_label.text = "VEL %04.1f m/s" % spd
		if spd >= 13.5:
			_speed_label.modulate = Color(0.45, 0.96, 1.0)
		elif spd >= 10.5:
			_speed_label.modulate = Color(1.0, 0.86, 0.36)
		else:
			_speed_label.modulate = Color(0.84, 0.88, 0.84, 0.82)
	else:
		_speed_label.visible = false

	# Consumable usage progress bar
	if _player.is_consuming:
		var fire_key := GameState.get_action_bind_label("fire")
		_consume_panel.visible = true
		if _player.consuming_id == GameConfig.ConsumableId.VODKA:
			_consume_title.text = "CHUGGING VODKA (FULL HEAL) - VULNERABLE! [%s TO CANCEL]" % fire_key
			_consume_title.modulate = Color(0.55, 0.90, 1.0)
		else:
			_consume_title.text = "SMOKING CIGARETTE (+25 HP)... [%s TO CANCEL]" % fire_key
			_consume_title.modulate = Color(1.0, 0.72, 0.40)
		_consume_bar.value = _player.get_consumable_progress() * 100.0
	else:
		_consume_panel.visible = false

	# Death / Respawn / Spectate banner
	if not _player.is_alive and not _match_over_visible:
		_death_label.visible = true
		var spec_name := _player.get_spectate_name()
		var spec_hint := "\nSpectating: %s  [Left-Click: Next]" % spec_name if not spec_name.is_empty() else ""
		if _match.mode == GameConfig.GameMode.FREE_FOR_ALL:
			_death_label.text = "YOU WERE KILLED\nRESPAWNING IN %.1fs%s" % [maxf(0.0, _player.respawn_timer), spec_hint]
			_respawn_hint_panel.visible = true
		else:
			_death_label.text = "ELIMINATED — WAITING FOR NEXT ROUND%s" % spec_hint
			_respawn_hint_panel.visible = false
	else:
		_death_label.visible = false
		_respawn_hint_panel.visible = false


func _update_scoreboard_visibility() -> void:
	if _match_over_visible:
		return
	var held := Input.is_action_pressed("scoreboard")
	_scoreboard_panel.visible = held
	_match_over_buttons.visible = false
	if held:
		_scoreboard_title.text = "PRISTUPLENIE  —  %s" % GameConfig.mode_display_name(_match.mode)
		_refresh_scoreboard()


func _refresh_scoreboard() -> void:
	for child: Node in _scoreboard_rows.get_children():
		child.queue_free()

	_add_score_row("PLAYER", "TEAM", "KILLS", "DEATHS", "STATUS", Color(0.92, 0.84, 0.52))
	for c: Combatant in _match.get_sorted_combatants():
		var team_txt := "FFA" if _match.mode == GameConfig.GameMode.FREE_FOR_ALL else ("GOPNIK" if c.team == GameConfig.Team.GOPNIKS else "COP")
		var status_txt := "ALIVE" if c.is_alive else "DEAD"
		var col := Color(1.0, 0.98, 0.75) if c.is_human else (Color(0.86, 0.86, 0.82) if _match.mode == GameConfig.GameMode.FREE_FOR_ALL else GameConfig.team_color(c.team))
		_add_score_row(c.display_name, team_txt, str(c.kills), str(c.deaths), status_txt, col)


func _add_score_row(p_name: String, p_team: String, p_kills: String, p_deaths: String, p_status: String, col: Color) -> void:
	var hbox := HBoxContainer.new()
	hbox.custom_minimum_size = Vector2(540.0, 24.0)
	var widths: Array[float] = [190.0, 100.0, 75.0, 85.0, 90.0]
	var texts: Array[String] = [p_name, p_team, p_kills, p_deaths, p_status]
	for i in range(texts.size()):
		var lbl := Label.new()
		lbl.text = texts[i]
		lbl.custom_minimum_size = Vector2(widths[i], 22.0)
		lbl.modulate = col
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i < 2 else HORIZONTAL_ALIGNMENT_CENTER
		hbox.add_child(lbl)
	_scoreboard_rows.add_child(hbox)


func _build_hud_layout() -> void:
	# Fullscreen damage vignette
	_damage_flash = ColorRect.new()
	_damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_flash.color = Color(0.75, 0.05, 0.05, 0.0)
	_damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_damage_flash)

	# Top center timer + mode bar
	var top_panel := _make_panel()
	top_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top_panel.offset_left = -260.0
	top_panel.offset_right = 260.0
	top_panel.offset_top = 12.0
	top_panel.offset_bottom = 78.0
	add_child(top_panel)

	var top_vbox := VBoxContainer.new()
	top_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	top_panel.add_child(top_vbox)

	_timer_label = Label.new()
	_timer_label.text = "03:00"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.add_theme_font_override("font", GameState.get_mono_font())
	_timer_label.add_theme_font_size_override("font_size", 28)
	top_vbox.add_child(_timer_label)

	_mode_strip_label = Label.new()
	_mode_strip_label.text = "FREE FOR ALL"
	_mode_strip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mode_strip_label.add_theme_font_size_override("font_size", 14)
	_mode_strip_label.modulate = Color(0.84, 0.84, 0.80)
	top_vbox.add_child(_mode_strip_label)

	# Top-right killfeed
	_killfeed_box = VBoxContainer.new()
	_killfeed_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_killfeed_box.offset_left = -390.0
	_killfeed_box.offset_right = -16.0
	_killfeed_box.offset_top = 16.0
	_killfeed_box.offset_bottom = 170.0
	_killfeed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_killfeed_box)

	# Center Crosshair
	_crosshair_box = Control.new()
	_crosshair_box.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crosshair_box)
	_crosshair_bars.clear()
	_crosshair_bars.append(_add_crosshair_bar(_crosshair_box, Vector2(-11, -1), Vector2(7, 2)))
	_crosshair_bars.append(_add_crosshair_bar(_crosshair_box, Vector2(4, -1), Vector2(7, 2)))
	_crosshair_bars.append(_add_crosshair_bar(_crosshair_box, Vector2(-1, -11), Vector2(2, 7)))
	_crosshair_bars.append(_add_crosshair_bar(_crosshair_box, Vector2(-1, 4), Vector2(2, 7)))

	_hitmarker_label = Label.new()
	_hitmarker_label.text = "X"
	_hitmarker_label.set_anchors_preset(Control.PRESET_CENTER)
	_hitmarker_label.offset_left = -12.0
	_hitmarker_label.offset_right = 12.0
	_hitmarker_label.offset_top = -14.0
	_hitmarker_label.offset_bottom = 14.0
	_hitmarker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hitmarker_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hitmarker_label.add_theme_font_size_override("font_size", 22)
	_hitmarker_label.visible = false
	add_child(_hitmarker_label)

	# Pickup swap prompt (below crosshair)
	_prompt_label = Label.new()
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER)
	_prompt_label.offset_left = -220.0
	_prompt_label.offset_right = 220.0
	_prompt_label.offset_top = 42.0
	_prompt_label.offset_bottom = 72.0
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 18)
	_prompt_label.modulate = Color(1.0, 0.92, 0.45)
	_prompt_label.visible = false
	add_child(_prompt_label)

	# Toast status message
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER)
	_toast_label.offset_left = -260.0
	_toast_label.offset_right = 260.0
	_toast_label.offset_top = 78.0
	_toast_label.offset_bottom = 108.0
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 15)
	_toast_label.modulate = Color(0.86, 0.94, 0.82)
	_toast_label.visible = false
	add_child(_toast_label)

	# Retro PS2 Monospace Bhop Speedometer (bottom-center)
	_speed_label = Label.new()
	_speed_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_speed_label.offset_left = -180.0
	_speed_label.offset_right = 180.0
	_speed_label.offset_top = -54.0
	_speed_label.offset_bottom = -26.0
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_label.add_theme_font_override("font", GameState.get_mono_font())
	_speed_label.add_theme_font_size_override("font_size", 16)
	_speed_label.visible = false
	add_child(_speed_label)

	# Consumable Progress Bar (center bottom)
	_consume_panel = _make_panel()
	_consume_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_consume_panel.offset_left = -220.0
	_consume_panel.offset_right = 220.0
	_consume_panel.offset_top = -175.0
	_consume_panel.offset_bottom = -112.0
	_consume_panel.visible = false
	add_child(_consume_panel)

	var c_vbox := VBoxContainer.new()
	_consume_panel.add_child(c_vbox)
	_consume_title = Label.new()
	_consume_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_consume_title.add_theme_font_size_override("font_size", 14)
	c_vbox.add_child(_consume_title)
	_consume_bar = ProgressBar.new()
	_consume_bar.max_value = 100.0
	_consume_bar.show_percentage = false
	_consume_bar.custom_minimum_size = Vector2(380.0, 18.0)
	c_vbox.add_child(_consume_bar)

	# Announcement Banner (round start/end)
	_banner_panel = _make_panel()
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.offset_left = -290.0
	_banner_panel.offset_right = 290.0
	_banner_panel.offset_top = 110.0
	_banner_panel.offset_bottom = 190.0
	_banner_panel.visible = false
	add_child(_banner_panel)

	var b_vbox := VBoxContainer.new()
	b_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_panel.add_child(b_vbox)
	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.add_theme_font_override("font", GameState.get_title_font())
	_banner_title.add_theme_font_size_override("font_size", 28)
	_banner_title.modulate = Color(1.0, 0.84, 0.36)
	b_vbox.add_child(_banner_title)
	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.add_theme_font_size_override("font_size", 15)
	b_vbox.add_child(_banner_sub)

	# Death / Respawn / Spectate status
	_death_label = Label.new()
	_death_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_death_label.offset_left = -300.0
	_death_label.offset_right = 300.0
	_death_label.offset_top = -230.0
	_death_label.offset_bottom = -155.0
	_death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_label.add_theme_font_size_override("font_size", 20)
	_death_label.modulate = Color(1.0, 0.45, 0.35)
	_death_label.visible = false
	add_child(_death_label)

	# Bottom Death-Screen Hint for Instant FFA Respawn
	_respawn_hint_panel = _make_panel()
	_respawn_hint_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_respawn_hint_panel.offset_left = -220.0
	_respawn_hint_panel.offset_right = 220.0
	_respawn_hint_panel.offset_top = -64.0
	_respawn_hint_panel.offset_bottom = -20.0
	_respawn_hint_panel.visible = false
	add_child(_respawn_hint_panel)

	_respawn_hint_label = Label.new()
	_respawn_hint_label.text = "PRESS [SPACE] TO RESPAWN IMMEDIATELY"
	_respawn_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_respawn_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_respawn_hint_label.add_theme_font_override("font", GameState.get_mono_font())
	_respawn_hint_label.add_theme_font_size_override("font_size", 16)
	_respawn_hint_label.modulate = Color(1.0, 0.90, 0.42)
	_respawn_hint_panel.add_child(_respawn_hint_label)

	# Bottom-Left: Health & Consumables
	var bl_panel := _make_panel()
	bl_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl_panel.offset_left = 18.0
	bl_panel.offset_right = 340.0
	bl_panel.offset_top = -112.0
	bl_panel.offset_bottom = -18.0
	add_child(bl_panel)

	var bl_vbox := VBoxContainer.new()
	bl_panel.add_child(bl_vbox)
	_health_label = Label.new()
	_health_label.text = "+ 100 HP"
	_health_label.add_theme_font_override("font", GameState.get_mono_font())
	_health_label.add_theme_font_size_override("font_size", 26)
	bl_vbox.add_child(_health_label)

	_health_bar = ProgressBar.new()
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_health_bar.show_percentage = false
	_health_bar.custom_minimum_size = Vector2(280.0, 14.0)
	bl_vbox.add_child(_health_bar)

	_consumables_label = Label.new()
	_consumables_label.text = "[C] HEAL: EMPTY"
	_consumables_label.add_theme_font_size_override("font_size", 13)
	_consumables_label.modulate = Color(0.86, 0.84, 0.78)
	bl_vbox.add_child(_consumables_label)

	# Bottom-Right: Weapon & Ammo
	var br_panel := _make_panel()
	br_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br_panel.offset_left = -335.0
	br_panel.offset_right = -18.0
	br_panel.offset_top = -112.0
	br_panel.offset_bottom = -18.0
	add_child(br_panel)

	var br_vbox := VBoxContainer.new()
	br_panel.add_child(br_vbox)
	_weapon_name_label = Label.new()
	_weapon_name_label.text = "BUTTERFLY KNIFE"
	_weapon_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weapon_name_label.add_theme_font_size_override("font_size", 16)
	_weapon_name_label.modulate = Color(0.95, 0.84, 0.45)
	br_vbox.add_child(_weapon_name_label)

	_ammo_label = Label.new()
	_ammo_label.text = "MELEE"
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo_label.add_theme_font_override("font", GameState.get_mono_font())
	_ammo_label.add_theme_font_size_override("font_size", 28)
	br_vbox.add_child(_ammo_label)

	_slots_label = Label.new()
	_slots_label.text = "[1] BALISONG   |   [2] EMPTY"
	_slots_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_slots_label.add_theme_font_size_override("font_size", 13)
	_slots_label.modulate = Color(0.78, 0.80, 0.82)
	br_vbox.add_child(_slots_label)

	# Scoreboard / Match Over Overlay
	_scoreboard_panel = _make_panel()
	_scoreboard_panel.set_anchors_preset(Control.PRESET_CENTER)
	_scoreboard_panel.offset_left = -310.0
	_scoreboard_panel.offset_right = 310.0
	_scoreboard_panel.offset_top = -220.0
	_scoreboard_panel.offset_bottom = 220.0
	_scoreboard_panel.visible = false
	_scoreboard_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_scoreboard_panel)

	var sb_vbox := VBoxContainer.new()
	sb_vbox.add_theme_constant_override("separation", 10)
	_scoreboard_panel.add_child(sb_vbox)

	_scoreboard_title = Label.new()
	_scoreboard_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scoreboard_title.add_theme_font_override("font", GameState.get_title_font())
	_scoreboard_title.add_theme_font_size_override("font_size", 26)
	_scoreboard_title.modulate = Color(1.0, 0.82, 0.34)
	sb_vbox.add_child(_scoreboard_title)

	var sb_scroll := ScrollContainer.new()
	sb_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sb_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb_vbox.add_child(sb_scroll)

	_scoreboard_rows = VBoxContainer.new()
	_scoreboard_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb_scroll.add_child(_scoreboard_rows)

	_match_over_buttons = HBoxContainer.new()
	_match_over_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_match_over_buttons.add_theme_constant_override("separation", 18)
	_match_over_buttons.visible = false
	sb_vbox.add_child(_match_over_buttons)

	var btn_again := Button.new()
	btn_again.text = "PLAY AGAIN"
	btn_again.custom_minimum_size = Vector2(160.0, 40.0)
	btn_again.pressed.connect(func() -> void: play_again_requested.emit())
	_match_over_buttons.add_child(btn_again)

	var btn_menu := Button.new()
	btn_menu.text = "MAIN MENU"
	btn_menu.custom_minimum_size = Vector2(160.0, 40.0)
	btn_menu.pressed.connect(func() -> void: main_menu_requested.emit())
	_match_over_buttons.add_child(btn_menu)


func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.08, 0.78)
	style.border_color = Color(0.45, 0.43, 0.36, 0.90)
	style.set_border_width_all(2)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _add_crosshair_bar(parent: Control, pos: Vector2, sz: Vector2) -> ColorRect:
	var bar := ColorRect.new()
	bar.position = pos
	bar.size = sz
	bar.color = Color(0.95, 0.95, 0.85, 0.90)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bar)
	return bar
