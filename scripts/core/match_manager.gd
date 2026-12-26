class_name MatchManager
extends Node3D
## Core match controller for Pristuplenie.
## Loads the selected map, spawns 8 combatants (1 human + 7 AI bots),
## enforces Free For All (10s respawn, kill points, timer end) and
## Team Deathmatch (4v4 Cops vs Gopniks, no respawn per round, elimination/draw),
## and coordinates the PS2 post-process filter, HUD, and Pause Menu.

enum MatchPhase {
	PLAYING,
	ROUND_OVER,
	MATCH_OVER,
}

var mode: GameConfig.GameMode = GameConfig.GameMode.FREE_FOR_ALL
var phase: MatchPhase = MatchPhase.PLAYING

var current_map: MapBase = null
var combatants: Array[Combatant] = []
var human_player: PlayerController = null

# Timers & TDM round tracking
var time_remaining: float = 0.0
var round_transition_timer: float = 0.0
var current_round: int = 1
var gopnik_round_wins: int = 0
var cop_round_wins: int = 0
var match_result_title: String = ""
var match_result_subtitle: String = ""

# UI & post-process references
var hud: GameHUD = null
var pause_menu: PauseMenu = null
var _ps2_rect: ColorRect = null
var _is_paused: bool = false


func _ready() -> void:
	mode = GameState.selected_mode
	_setup_ps2_overlay()
	_setup_ui()
	_load_selected_map()
	_spawn_lobby_combatants()
	_start_match()


func _setup_ps2_overlay() -> void:
	var ps2_layer := CanvasLayer.new()
	ps2_layer.name = "PS2PostProcessLayer"
	ps2_layer.layer = 1
	add_child(ps2_layer)

	_ps2_rect = ColorRect.new()
	_ps2_rect.name = "PS2Overlay"
	_ps2_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ps2_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var shader := load("res://assets/shaders/ps2_postprocess.gdshader") as Shader
	if shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("enabled", GameState.ps2_filter_enabled)
		_ps2_rect.material = mat
	ps2_layer.add_child(_ps2_rect)


func _setup_ui() -> void:
	var ui_layer := CanvasLayer.new()
	ui_layer.name = "UILayer"
	ui_layer.layer = 2
	add_child(ui_layer)

	hud = GameHUD.new()
	hud.name = "GameHUD"
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(hud)
	hud.play_again_requested.connect(_on_restart_match)
	hud.main_menu_requested.connect(_on_return_to_menu)

	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	pause_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_menu.visible = false
	ui_layer.add_child(pause_menu)
	pause_menu.resume_requested.connect(_on_resume_game)
	pause_menu.restart_requested.connect(_on_restart_match)
	pause_menu.main_menu_requested.connect(_on_return_to_menu)
	pause_menu.ps2_filter_toggled.connect(_on_ps2_filter_toggled)


func _load_selected_map() -> void:
	var map_info := GameState.get_map_info(GameState.selected_map_id)
	var scene_path: String = map_info["scene_path"]
	var packed := load(scene_path) as PackedScene
	if packed != null:
		current_map = packed.instantiate() as MapBase
	else:
		current_map = MapCourtyard.new()
	current_map.name = "LoadedMap"
	add_child(current_map)


func _spawn_lobby_combatants() -> void:
	combatants.clear()
	var container := Node3D.new()
	container.name = "Combatants"
	add_child(container)

	var gopnik_names := GameConfig.GOPNIK_NAMES.duplicate()
	var cop_names := GameConfig.COP_NAMES.duplicate()
	gopnik_names.shuffle()
	cop_names.shuffle()

	# 1. Human Player (slot 0)
	human_player = PlayerController.new()
	human_player.name = "HumanPlayer"
	container.add_child(human_player)
	var p_team := GameConfig.Team.GOPNIKS if mode == GameConfig.GameMode.FREE_FOR_ALL else GameState.player_team
	human_player.setup(0, GameState.player_name, p_team, 0, true, mode)
	combatants.append(human_player)

	# 2. 7 AI Bots (total = 8 players)
	var gopnik_count := 1 if p_team == GameConfig.Team.GOPNIKS else 0
	var cop_count := 1 if p_team == GameConfig.Team.COPS else 0

	for i in range(1, GameConfig.MAX_PLAYERS):
		var bot := BotController.new()
		bot.name = "Bot_%d" % i
		container.add_child(bot)

		var bot_team: GameConfig.Team
		var bot_name: String
		if mode == GameConfig.GameMode.FREE_FOR_ALL:
			bot_team = GameConfig.Team.GOPNIKS
			bot_name = gopnik_names[(i - 1) % gopnik_names.size()]
		else:
			if gopnik_count < 4:
				bot_team = GameConfig.Team.GOPNIKS
				bot_name = gopnik_names[gopnik_count % gopnik_names.size()]
				gopnik_count += 1
			else:
				bot_team = GameConfig.Team.COPS
				bot_name = cop_names[cop_count % cop_names.size()]
				cop_count += 1

		bot.setup(i, bot_name, bot_team, i, false, mode)
		combatants.append(bot)

	# Wire combatant references & signals
	human_player.set_combatants_list(combatants)
	human_player.hit_confirmed.connect(_on_player_hit_confirmed)
	human_player.status_message.connect(_on_player_status_message)

	for c: Combatant in combatants:
		c.died.connect(_on_combatant_died)
		if c is BotController:
			(c as BotController).configure_ai(current_map, combatants, current_map.active_pickups)

	hud.bind_match(self, human_player)


func _start_match() -> void:
	current_round = 1
	gopnik_round_wins = 0
	cop_round_wins = 0
	match_result_title = ""
	match_result_subtitle = ""
	for c: Combatant in combatants:
		c.kills = 0
		c.deaths = 0
	_set_paused(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_start_round()


func _start_round() -> void:
	phase = MatchPhase.PLAYING
	current_map.reset_pickups_for_round()

	if mode == GameConfig.GameMode.FREE_FOR_ALL:
		time_remaining = GameConfig.FFA_MATCH_DURATION
		for i in range(combatants.size()):
			var sp := current_map.get_spawn_transform(GameConfig.Team.NONE, i)
			combatants[i].spawn_at(sp.origin, sp.basis.get_euler().y)
		hud.show_banner("FREE FOR ALL - FIGHT!", "Most kills when timer ends wins!", 3.2)
	else:
		time_remaining = GameConfig.TDM_ROUND_DURATION
		var g_slot := 0
		var c_slot := 0
		for c: Combatant in combatants:
			var sp: Transform3D
			if c.team == GameConfig.Team.GOPNIKS:
				sp = current_map.get_spawn_transform(GameConfig.Team.GOPNIKS, g_slot)
				g_slot += 1
			else:
				sp = current_map.get_spawn_transform(GameConfig.Team.COPS, c_slot)
				c_slot += 1
			c.spawn_at(sp.origin, sp.basis.get_euler().y)
		hud.show_banner("ROUND %d - FIGHT!" % current_round, "Eliminate the enemy team! No respawns.", 3.2)

	AudioSynth.play_2d("round_horn", -5.0, 0.02)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if phase == MatchPhase.MATCH_OVER:
			return
		_set_paused(not _is_paused)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _is_paused:
		return

	if phase == MatchPhase.PLAYING:
		time_remaining = maxf(0.0, time_remaining - delta)

		# FFA 10-second respawn handling
		if mode == GameConfig.GameMode.FREE_FOR_ALL:
			for c: Combatant in combatants:
				if not c.is_alive and c.respawn_timer > 0.0:
					c.respawn_timer -= delta
					if c.respawn_timer <= 0.0:
						var sp := current_map.get_safest_ffa_spawn(combatants)
						c.spawn_at(sp.origin, sp.basis.get_euler().y)

		# Timer expiry check
		if time_remaining <= 0.0:
			if mode == GameConfig.GameMode.FREE_FOR_ALL:
				_finish_ffa_match()
			else:
				_end_tdm_round(GameConfig.Team.NONE)

	elif phase == MatchPhase.ROUND_OVER:
		round_transition_timer -= delta
		if round_transition_timer <= 0.0:
			current_round += 1
			_start_round()


func _on_combatant_died(victim: Combatant, killer: Combatant, weapon_name: String, is_headshot: bool) -> void:
	if killer != null and killer != victim and killer.is_enemy_of(victim):
		killer.kills += 1

	var killer_name := killer.display_name if killer != null else "Environment"
	var killer_color := GameConfig.team_color(killer.team) if killer != null else Color.WHITE
	var victim_color := GameConfig.team_color(victim.team)
	hud.add_killfeed(killer_name, killer_color, weapon_name, victim.display_name, victim_color, is_headshot)

	if phase != MatchPhase.PLAYING:
		return

	if mode == GameConfig.GameMode.FREE_FOR_ALL:
		victim.respawn_timer = GameConfig.FFA_RESPAWN_TIME
	else:
		# TDM: No respawn during the round; check for full team elimination
		var alive_gopniks := get_alive_count(GameConfig.Team.GOPNIKS)
		var alive_cops := get_alive_count(GameConfig.Team.COPS)
		if alive_gopniks <= 0 and alive_cops <= 0:
			_end_tdm_round(GameConfig.Team.NONE)
		elif alive_cops <= 0:
			_end_tdm_round(GameConfig.Team.GOPNIKS)
		elif alive_gopniks <= 0:
			_end_tdm_round(GameConfig.Team.COPS)


func _end_tdm_round(winning_team: GameConfig.Team) -> void:
	if phase != MatchPhase.PLAYING:
		return
	AudioSynth.play_2d("round_horn", -3.0, 0.02)

	var banner_title := "ROUND DRAW"
	var banner_sub := "Timer expired — no team eliminated."

	if winning_team == GameConfig.Team.GOPNIKS:
		gopnik_round_wins += 1
		banner_title = "GOPNIKS WIN ROUND %d!" % current_round
		banner_sub = "All Russian Cops eliminated."
	elif winning_team == GameConfig.Team.COPS:
		cop_round_wins += 1
		banner_title = "RUSSIAN COPS WIN ROUND %d!" % current_round
		banner_sub = "All Gopniks eliminated."

	if gopnik_round_wins >= GameConfig.TDM_ROUNDS_TO_WIN:
		_finish_match("GOPNIKS WIN THE MATCH!", "Final Rounds: Gopniks %d - %d Cops" % [gopnik_round_wins, cop_round_wins])
	elif cop_round_wins >= GameConfig.TDM_ROUNDS_TO_WIN:
		_finish_match("RUSSIAN COPS WIN THE MATCH!", "Final Rounds: Cops %d - %d Gopniks" % [cop_round_wins, gopnik_round_wins])
	else:
		phase = MatchPhase.ROUND_OVER
		round_transition_timer = GameConfig.TDM_ROUND_END_DELAY
		hud.show_banner(banner_title, banner_sub, GameConfig.TDM_ROUND_END_DELAY)


func _finish_ffa_match() -> void:
	var sorted := get_sorted_combatants()
	if sorted.is_empty():
		_finish_match("MATCH OVER", "")
		return
	var top := sorted[0]
	var tied := sorted.size() > 1 and sorted[1].kills == top.kills
	if tied:
		_finish_match("MATCH DRAW!", "Top players tied with %d kills!" % top.kills)
	else:
		_finish_match("%s WINS!" % top.display_name.to_upper(), "Victory with %d kills!" % top.kills)


func _finish_match(title: String, subtitle: String) -> void:
	phase = MatchPhase.MATCH_OVER
	match_result_title = title
	match_result_subtitle = subtitle
	if human_player != null:
		human_player.input_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_match_over(title, subtitle)


func get_alive_count(team: GameConfig.Team) -> int:
	var count := 0
	for c: Combatant in combatants:
		if is_instance_valid(c) and c.is_alive and c.team == team:
			count += 1
	return count


func get_sorted_combatants() -> Array[Combatant]:
	var copy: Array[Combatant] = combatants.duplicate()
	copy.sort_custom(func(a: Combatant, b: Combatant) -> bool:
		if a.kills != b.kills:
			return a.kills > b.kills
		return a.deaths < b.deaths
	)
	return copy


func _on_player_hit_confirmed(_target: Combatant, is_headshot: bool, is_kill: bool) -> void:
	AudioSynth.play_2d("headshot" if (is_headshot or is_kill) else "hitmarker", -2.0, 0.04)
	hud.trigger_hitmarker(is_headshot or is_kill)


func _on_player_status_message(msg: String) -> void:
	hud.show_status_toast(msg)


func _set_paused(paused: bool) -> void:
	_is_paused = paused
	get_tree().paused = paused
	pause_menu.visible = paused
	if human_player != null:
		human_player.input_enabled = not paused
	if paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_resume_game() -> void:
	_set_paused(false)


func _on_restart_match() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_return_to_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_ps2_filter_toggled(enabled: bool) -> void:
	GameState.ps2_filter_enabled = enabled
	if _ps2_rect != null and _ps2_rect.material is ShaderMaterial:
		(_ps2_rect.material as ShaderMaterial).set_shader_parameter("enabled", enabled)
