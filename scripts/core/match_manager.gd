class_name MatchManager
extends Node3D
## Core match controller for Pristuplenie (Offline Solo + LAN Multiplayer).
## Loads the selected map, builds combatants (local Player, remote LAN players,
## and AI Bots), runs authoritative FFA / TDM rules on the Host, and synchronizes
## snapshots, shots, pickups, killfeeds, and round transitions to all LAN Clients.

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
var _peer_to_combatant: Dictionary = {} # peer_id (int) -> Combatant

# Timers & TDM round tracking
var time_remaining: float = 0.0
var round_transition_timer: float = 0.0
var current_round: int = 1
var gopnik_round_wins: int = 0
var cop_round_wins: int = 0
var match_result_title: String = ""
var match_result_subtitle: String = ""

# Network sync timers (20 Hz)
var _net_tick_timer: float = 0.0
const NET_TICK_INTERVAL: float = 0.05
var _next_drop_id: int = 10000

# UI & post-process references
var hud: GameHUD = null
var pause_menu: PauseMenu = null
var _ps2_rect: ColorRect = null
var _is_paused: bool = false


func _ready() -> void:
	mode = GameState.selected_mode
	MusicPlayer.play_track(GameState.selected_map_id)
	_setup_ps2_overlay()
	_setup_ui()
	_load_selected_map()
	_spawn_lobby_combatants()
	NetworkManager.disconnected_from_server.connect(_on_lan_disconnected)

	if NetworkManager.is_host():
		_start_match()
	else:
		# LAN Client waits briefly for Host's initial snapshot & spawns
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		hud.show_banner("JOINED LAN MATCH", "Syncing with Host...", 2.2)
		_rpc_client_ready.rpc_id(1)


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

	if NetworkManager.is_online() and NetworkManager.is_host():
		for p: PickupItem in current_map.active_pickups:
			p.state_changed.connect(_on_pickup_state_changed)
		current_map.dropped_weapon_removed.connect(_on_dropped_weapon_removed)


func _spawn_lobby_combatants() -> void:
	combatants.clear()
	_peer_to_combatant.clear()
	var container := Node3D.new()
	container.name = "Combatants"
	add_child(container)

	# Build deterministic human peer entries sorted by peer_id so Host & Clients match 1:1
	var human_entries: Array[Dictionary] = []
	if NetworkManager.is_online():
		var peer_ids: Array = NetworkManager.lobby_players.keys()
		peer_ids.sort()
		for pid_v: Variant in peer_ids:
			var pid := int(pid_v)
			var info: Dictionary = NetworkManager.lobby_players[pid]
			human_entries.append({
				"peer_id": pid,
				"name": str(info.get("name", "Player")),
				"team": int(info.get("team", int(GameConfig.Team.GOPNIKS))),
			})
	else:
		human_entries.append({
			"peer_id": 1,
			"name": GameState.player_name,
			"team": int(GameState.player_team),
		})

	var local_peer_id := NetworkManager.get_local_peer_id()
	var gopnik_count := 0
	var cop_count := 0
	var slot_id := 0

	# 1. Spawn all human players (local PlayerController + LAN RemoteCombatants)
	for entry: Dictionary in human_entries:
		var pid := int(entry["peer_id"])
		var p_name := str(entry["name"])
		var p_team: GameConfig.Team = int(entry["team"]) as GameConfig.Team
		var p_variant: int
		if p_team == GameConfig.Team.COPS:
			p_variant = cop_count
			cop_count += 1
		else:
			p_team = GameConfig.Team.GOPNIKS
			p_variant = gopnik_count
			gopnik_count += 1

		var is_local := (pid == local_peer_id)
		var c: Combatant
		if is_local:
			human_player = PlayerController.new()
			human_player.set_match_bridge(self)
			c = human_player
		else:
			c = RemoteCombatant.new()

		c.name = "Combatant_%d" % slot_id
		container.add_child(c)
		c.setup(slot_id, p_name, p_team, p_variant, is_local, mode, pid)
		combatants.append(c)
		_peer_to_combatant[pid] = c
		slot_id += 1

	# 2. Spawn configured number of AI Bots (default 7 -> 8 total in solo; customizable 0..23)
	# In FFA, alternate Gopnik & Cop models for visual variety while keeping pure FFA rules!
	var bot_target := clampi(GameState.bot_count, GameConfig.MIN_BOT_COUNT, GameConfig.MAX_BOT_COUNT)
	if NetworkManager.is_online() and not GameState.fill_empty_slots_with_bots:
		bot_target = 0
	var target_total := human_entries.size() + bot_target
	var half_team := maxi(1, int(ceilf(float(target_total) * 0.5)))

	while slot_id < target_total:
		var bot_team: GameConfig.Team
		var bot_name: String
		var bot_variant: int
		var pick_gopnik: bool = (gopnik_count <= cop_count) if mode == GameConfig.GameMode.FREE_FOR_ALL else (gopnik_count < half_team)
		if pick_gopnik:
			bot_team = GameConfig.Team.GOPNIKS
			var g_base: String = GameConfig.GOPNIK_NAMES[gopnik_count % GameConfig.GOPNIK_NAMES.size()]
			@warning_ignore("integer_division")
			var g_cycle := gopnik_count / GameConfig.GOPNIK_NAMES.size()
			bot_name = g_base if g_cycle == 0 else "%s #%d" % [g_base, g_cycle + 1]
			bot_variant = gopnik_count
			gopnik_count += 1
		else:
			bot_team = GameConfig.Team.COPS
			var c_base: String = GameConfig.COP_NAMES[cop_count % GameConfig.COP_NAMES.size()]
			@warning_ignore("integer_division")
			var c_cycle := cop_count / GameConfig.COP_NAMES.size()
			bot_name = c_base if c_cycle == 0 else "%s #%d" % [c_base, c_cycle + 1]
			bot_variant = cop_count
			cop_count += 1

		var c: Combatant
		if NetworkManager.is_host():
			c = BotController.new()
		else:
			c = RemoteCombatant.new()

		c.name = "Combatant_%d" % slot_id
		container.add_child(c)
		c.setup(slot_id, bot_name, bot_team, bot_variant, false, mode, 0)
		combatants.append(c)
		slot_id += 1

	# Wire combatant references & signals
	if human_player != null:
		human_player.set_combatants_list(combatants)
		human_player.hit_confirmed.connect(_on_local_hit_confirmed)
		human_player.status_message.connect(_on_player_status_message)

	for c: Combatant in combatants:
		if NetworkManager.is_host():
			c.died.connect(_on_combatant_died)
			c.shot_visualized.connect(_on_combatant_shot_visualized)
			c.shouted.connect(_on_combatant_shouted)
			if c.owner_peer_id > 1:
				c.hit_confirmed.connect(_on_remote_peer_hit_confirmed.bind(c.owner_peer_id))
				c.status_message.connect(_on_remote_peer_status_msg.bind(c.owner_peer_id))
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
		time_remaining = GameState.ffa_match_duration
		for i in range(combatants.size()):
			var c := combatants[i]
			if c.owner_peer_id >= 1:
				_randomize_ffa_faction(c)
			var sp := current_map.get_spawn_transform(GameConfig.Team.NONE, i)
			c.spawn_at(sp.origin, sp.basis.get_euler().y)
		_broadcast_banner("FREE FOR ALL - FIGHT!", "Most kills when timer ends wins!", 3.2)
	else:
		time_remaining = GameState.tdm_round_duration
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
		_broadcast_banner("ROUND %d - FIGHT!" % current_round, "Eliminate the enemy team! No respawns.", 3.2)

	AudioSynth.play_2d("round_horn", -5.0, 0.02)
	_sync_all_pickups_to_clients()
	if NetworkManager.is_online():
		_rpc_clear_dropped_weapons.rpc()
		_rpc_sync_round_info.rpc(current_round, gopnik_round_wins, cop_round_wins, int(phase))
		_broadcast_world_snapshot()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if phase == MatchPhase.MATCH_OVER:
			return
		_set_paused(not _is_paused)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	# Network tick (20 Hz)
	if NetworkManager.is_online():
		_net_tick_timer += delta
		if _net_tick_timer >= NET_TICK_INTERVAL:
			_net_tick_timer = 0.0
			if NetworkManager.is_host():
				_broadcast_world_snapshot()
			elif human_player != null and human_player.is_alive:
				_rpc_client_pose.rpc_id(1, human_player.global_position, human_player.rotation.y, human_player.is_crouching)

	if _is_paused and not NetworkManager.is_online():
		return

	if not NetworkManager.is_host():
		return

	if phase == MatchPhase.PLAYING:
		time_remaining = maxf(0.0, time_remaining - delta)

		# FFA respawn handling (uses Main Menu Gameplay Settings value)
		if mode == GameConfig.GameMode.FREE_FOR_ALL:
			for c: Combatant in combatants:
				if not c.is_alive and c.respawn_timer > 0.0:
					c.respawn_timer -= delta
					if c.respawn_timer <= 0.0:
						_respawn_ffa_combatant(c)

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
	# Drop the weapon the dead player/bot last used (if carrying a firearm with ammo)
	if victim != null and is_instance_valid(victim) and current_map != null:
		var drop_info := victim.get_death_drop_info()
		if bool(drop_info.get("has_drop", false)):
			var drop_pos := _find_grounded_drop_position(victim.global_position)
			_spawn_host_dropped_weapon(drop_info["weapon_id"] as GameConfig.WeaponId, int(drop_info["ammo"]), drop_pos)

	if killer != null and killer != victim and killer.is_enemy_of(victim):
		killer.kills += 1
		if randf() < 0.42:
			killer.try_faction_shout()

	var killer_name := killer.display_name if killer != null else "Environment"
	var killer_color := GameConfig.team_color(killer.team) if killer != null else Color.WHITE
	var victim_color := GameConfig.team_color(victim.team)
	hud.add_killfeed(killer_name, killer_color, weapon_name, victim.display_name, victim_color, is_headshot)
	if NetworkManager.is_online():
		_rpc_killfeed.rpc(killer_name, killer_color, weapon_name, victim.display_name, victim_color, is_headshot)

	if phase != MatchPhase.PLAYING:
		return

	if mode == GameConfig.GameMode.FREE_FOR_ALL:
		victim.respawn_timer = GameState.ffa_respawn_time
	else:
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

	if gopnik_round_wins >= GameState.tdm_rounds_to_win:
		_finish_match("GOPNIKS WIN THE MATCH!", "Final Rounds: Gopniks %d - %d Cops" % [gopnik_round_wins, cop_round_wins])
	elif cop_round_wins >= GameState.tdm_rounds_to_win:
		_finish_match("RUSSIAN COPS WIN THE MATCH!", "Final Rounds: Cops %d - %d Gopniks" % [cop_round_wins, gopnik_round_wins])
	else:
		phase = MatchPhase.ROUND_OVER
		round_transition_timer = GameConfig.TDM_ROUND_END_DELAY
		_broadcast_banner(banner_title, banner_sub, GameConfig.TDM_ROUND_END_DELAY)
		if NetworkManager.is_online():
			_rpc_sync_round_info.rpc(current_round, gopnik_round_wins, cop_round_wins, int(phase))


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
	if NetworkManager.is_online() and NetworkManager.is_host():
		_rpc_match_over.rpc(title, subtitle)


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


func request_instant_ffa_respawn(combatant: Combatant) -> void:
	if phase != MatchPhase.PLAYING or mode != GameConfig.GameMode.FREE_FOR_ALL:
		return
	if combatant == null or not is_instance_valid(combatant) or combatant.is_alive:
		return
	if NetworkManager.is_online() and not NetworkManager.is_host():
		client_send_action("instant_respawn", 0)
		return
	_respawn_ffa_combatant(combatant)


func _randomize_ffa_faction(c: Combatant) -> void:
	var rand_team := GameConfig.Team.GOPNIKS if randi() % 2 == 0 else GameConfig.Team.COPS
	var rand_variant := randi() % 4
	c.set_faction_appearance(rand_team, rand_variant)


func _respawn_ffa_combatant(c: Combatant) -> void:
	if c.owner_peer_id >= 1:
		_randomize_ffa_faction(c)
	var sp := current_map.get_safest_ffa_spawn(combatants)
	c.spawn_at(sp.origin, sp.basis.get_euler().y)
	if NetworkManager.is_online() and c.owner_peer_id > 1:
		_rpc_force_respawn.rpc_id(c.owner_peer_id, sp.origin, sp.basis.get_euler().y, int(c.team), c.variant_index)


func _find_grounded_drop_position(origin_pos: Vector3) -> Vector3:
	var w3d := get_world_3d()
	if w3d == null:
		return origin_pos
	var space := w3d.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(
		origin_pos + Vector3(0.0, 0.85, 0.0),
		origin_pos + Vector3(0.0, -20.0, 0.0),
		GameConfig.LAYER_WORLD
	)
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		return hit["position"] as Vector3
	return origin_pos


func _spawn_host_dropped_weapon(weapon_id: GameConfig.WeaponId, ammo: int, world_pos: Vector3) -> void:
	if current_map == null or ammo <= 0:
		return
	var drop_id := _next_drop_id
	_next_drop_id += 1
	current_map.spawn_dropped_weapon(drop_id, weapon_id, ammo, world_pos)
	if NetworkManager.is_online() and NetworkManager.is_host():
		_rpc_spawn_dropped_weapon.rpc(drop_id, int(weapon_id), ammo, world_pos)


func _on_dropped_weapon_removed(drop_id: int) -> void:
	if NetworkManager.is_online() and NetworkManager.is_host():
		_rpc_remove_dropped_weapon.rpc(drop_id)


# ============================================================================
# LAN CLIENT -> HOST BRIDGE & AUTHORITATIVE RPCs
# ============================================================================

func client_send_fire(aim_origin: Vector3, aim_dir: Vector3, zoomed: bool = false) -> void:
	if NetworkManager.is_online() and not NetworkManager.is_host():
		_rpc_client_fire.rpc_id(1, aim_origin, aim_dir, zoomed)


func client_send_action(action_name: String, arg: int) -> void:
	if NetworkManager.is_online() and not NetworkManager.is_host():
		_rpc_client_action.rpc_id(1, action_name, arg)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_ready() -> void:
	if not NetworkManager.is_host():
		return
	var pid := multiplayer.get_remote_sender_id()
	_sync_all_pickups_to_peer(pid)
	_rpc_sync_round_info.rpc_id(pid, current_round, gopnik_round_wins, cop_round_wins, int(phase))
	_broadcast_world_snapshot()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_client_pose(pos: Vector3, yaw: float, crouching: bool) -> void:
	if not NetworkManager.is_host():
		return
	var pid := multiplayer.get_remote_sender_id()
	var c: Combatant = _peer_to_combatant.get(pid, null)
	if c is RemoteCombatant and c.is_alive:
		(c as RemoteCombatant).apply_client_pose(pos, yaw, crouching)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_fire(aim_origin: Vector3, aim_dir: Vector3, zoomed: bool = false) -> void:
	if not NetworkManager.is_host():
		return
	var pid := multiplayer.get_remote_sender_id()
	var c: Combatant = _peer_to_combatant.get(pid, null)
	if c != null and c.is_alive:
		c.try_fire(aim_origin, aim_dir.normalized(), zoomed)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_action(action_name: String, arg: int) -> void:
	if not NetworkManager.is_host():
		return
	var pid := multiplayer.get_remote_sender_id()
	var c: Combatant = _peer_to_combatant.get(pid, null)
	if c == null:
		return
	if action_name == "instant_respawn":
		if phase == MatchPhase.PLAYING and mode == GameConfig.GameMode.FREE_FOR_ALL and not c.is_alive:
			_respawn_ffa_combatant(c)
		return
	if not c.is_alive:
		return
	match action_name:
		"select_melee":
			c.select_melee()
		"select_primary":
			c.select_primary()
		"reload":
			c.start_reload()
		"use_consumable":
			c.start_held_consumable()
		"cancel_consume":
			c.cancel_consumable()
		"pickup_swap":
			var p: PickupItem = null
			if arg >= 10000:
				p = current_map.get_dropped_pickup(arg)
			elif arg >= 0 and arg < current_map.active_pickups.size():
				p = current_map.active_pickups[arg]
			if p != null and p.global_position.distance_to(c.global_position) <= 3.5:
				p.try_collect(c, true)


func _broadcast_world_snapshot() -> void:
	var states: Array = []
	for c: Combatant in combatants:
		states.append(c.serialize_snapshot())
	_rpc_world_snapshot.rpc(states, time_remaining)


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_world_snapshot(states: Array, server_time: float) -> void:
	time_remaining = server_time
	for s_v: Variant in states:
		var s: Dictionary = s_v as Dictionary
		var cid := int(s["id"])
		if cid < 0 or cid >= combatants.size():
			continue
		var c := combatants[cid]
		if c is PlayerController:
			(c as PlayerController).apply_authoritative_self_snapshot(s)
		elif c is RemoteCombatant:
			(c as RemoteCombatant).apply_snapshot(s)


@rpc("authority", "call_remote", "reliable")
func _rpc_force_respawn(pos: Vector3, yaw: float, team_int: int = -1, var_idx: int = -1) -> void:
	if human_player != null:
		if team_int >= 0:
			human_player.set_faction_appearance(team_int as GameConfig.Team, maxi(0, var_idx))
		human_player.spawn_at(pos, yaw)


@rpc("authority", "call_remote", "reliable")
func _rpc_sync_round_info(r_num: int, g_wins: int, c_wins: int, phase_int: int) -> void:
	current_round = r_num
	gopnik_round_wins = g_wins
	cop_round_wins = c_wins
	phase = phase_int as MatchPhase


@rpc("authority", "call_remote", "reliable")
func _rpc_banner(title: String, sub: String, dur: float) -> void:
	hud.show_banner(title, sub, dur)
	AudioSynth.play_2d("round_horn", -5.0, 0.02)


@rpc("authority", "call_remote", "reliable")
func _rpc_killfeed(k_name: String, k_col: Color, weapon: String, v_name: String, v_col: Color, hs: bool) -> void:
	hud.add_killfeed(k_name, k_col, weapon, v_name, v_col, hs)


@rpc("authority", "call_remote", "reliable")
func _rpc_match_over(title: String, subtitle: String) -> void:
	phase = MatchPhase.MATCH_OVER
	if human_player != null:
		human_player.input_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_match_over(title, subtitle)


@rpc("authority", "call_remote", "reliable")
func _rpc_hit_feedback(is_crit: bool) -> void:
	AudioSynth.play_2d("headshot" if is_crit else "hitmarker", -2.0, 0.04)
	hud.trigger_hitmarker(is_crit)


@rpc("authority", "call_remote", "reliable")
func _rpc_toast(msg: String) -> void:
	hud.show_status_toast(msg)


@rpc("authority", "call_remote", "reliable")
func _rpc_sync_pickup(idx: int, available: bool, item_id: int) -> void:
	if current_map != null and idx >= 0 and idx < current_map.active_pickups.size():
		current_map.active_pickups[idx].apply_network_state(available, item_id)


@rpc("authority", "call_remote", "reliable")
func _rpc_spawn_dropped_weapon(drop_id: int, weapon_id_int: int, ammo: int, pos: Vector3) -> void:
	if current_map != null:
		current_map.spawn_dropped_weapon(drop_id, weapon_id_int as GameConfig.WeaponId, ammo, pos)


@rpc("authority", "call_remote", "reliable")
func _rpc_remove_dropped_weapon(drop_id: int) -> void:
	if current_map != null:
		current_map.remove_dropped_weapon(drop_id)


@rpc("authority", "call_remote", "reliable")
func _rpc_clear_dropped_weapons() -> void:
	if current_map != null:
		current_map.clear_dropped_pickups()


@rpc("authority", "call_remote", "unreliable")
func _rpc_shot_fx(shooter_id: int, weapon_id_int: int, start_pos: Vector3, hit_positions: PackedVector3Array, flesh_flags: PackedByteArray) -> void:
	var w_data := GameState.get_weapon(weapon_id_int as GameConfig.WeaponId)
	if human_player == null or shooter_id != human_player.combatant_id:
		AudioSynth.play_3d(w_data.sound_key, start_pos, -2.0, 56.0)
	for i in range(hit_positions.size()):
		var hp := hit_positions[i]
		var is_flesh := i < flesh_flags.size() and flesh_flags[i] == 1
		if not w_data.is_melee:
			TracerEffect.spawn_tracer(get_tree().current_scene, start_pos, hp, w_data.tracer_color)
		TracerEffect.spawn_impact(get_tree().current_scene, hp, is_flesh)


func _on_combatant_shot_visualized(shooter: Combatant, weapon_id: GameConfig.WeaponId, start_pos: Vector3, hit_positions: PackedVector3Array, flesh_flags: PackedByteArray) -> void:
	if NetworkManager.is_online() and NetworkManager.is_host():
		_rpc_shot_fx.rpc(shooter.combatant_id, int(weapon_id), start_pos, hit_positions, flesh_flags)


@rpc("authority", "call_remote", "unreliable")
func _rpc_faction_shout(cid: int, sound_key: String, phrase_text: String) -> void:
	if cid >= 0 and cid < combatants.size():
		combatants[cid].play_shout_fx(sound_key, phrase_text)


func _on_combatant_shouted(combatant: Combatant, sound_key: String, phrase_text: String) -> void:
	if NetworkManager.is_online() and NetworkManager.is_host():
		_rpc_faction_shout.rpc(combatant.combatant_id, sound_key, phrase_text)


func _on_pickup_state_changed(idx: int, available: bool, item_id: int) -> void:
	if NetworkManager.is_online() and NetworkManager.is_host():
		_rpc_sync_pickup.rpc(idx, available, item_id)


func _sync_all_pickups_to_clients() -> void:
	if not NetworkManager.is_online() or not NetworkManager.is_host():
		return
	for p: PickupItem in current_map.active_pickups:
		_rpc_sync_pickup.rpc(p.pickup_index, p.is_available(), p.get_current_item_id())


func _sync_all_pickups_to_peer(peer_id: int) -> void:
	for p: PickupItem in current_map.active_pickups:
		_rpc_sync_pickup.rpc_id(peer_id, p.pickup_index, p.is_available(), p.get_current_item_id())
	for drop_id_v: Variant in current_map.dropped_pickups.keys():
		var dp: PickupItem = current_map.dropped_pickups[drop_id_v]
		if is_instance_valid(dp) and dp.is_available():
			_rpc_spawn_dropped_weapon.rpc_id(peer_id, dp.pickup_index, int(dp.weapon_id), dp.get_weapon_ammo_amount(), dp.global_position)


func _broadcast_banner(title: String, sub: String, dur: float) -> void:
	hud.show_banner(title, sub, dur)
	if NetworkManager.is_online() and NetworkManager.is_host():
		_rpc_banner.rpc(title, sub, dur)


func _on_local_hit_confirmed(_target: Combatant, is_headshot: bool, is_kill: bool) -> void:
	AudioSynth.play_2d("headshot" if (is_headshot or is_kill) else "hitmarker", -2.0, 0.04)
	hud.trigger_hitmarker(is_headshot or is_kill)


func _on_remote_peer_hit_confirmed(_target: Combatant, is_headshot: bool, is_kill: bool, peer_id: int) -> void:
	if NetworkManager.is_online():
		_rpc_hit_feedback.rpc_id(peer_id, is_headshot or is_kill)


func _on_remote_peer_status_msg(msg: String, peer_id: int) -> void:
	if NetworkManager.is_online():
		_rpc_toast.rpc_id(peer_id, msg)


func _on_player_status_message(msg: String) -> void:
	hud.show_status_toast(msg)


func _set_paused(paused: bool) -> void:
	_is_paused = paused
	# Never freeze the SceneTree during live LAN matches!
	if not NetworkManager.is_online():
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
	if NetworkManager.is_online():
		if NetworkManager.is_host():
			NetworkManager.launch_lan_match()
	else:
		get_tree().reload_current_scene()


func _on_return_to_menu() -> void:
	get_tree().paused = false
	NetworkManager.leave_lan()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_lan_disconnected(_reason: String) -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
