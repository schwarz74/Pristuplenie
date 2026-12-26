extends Node
## Autoload singleton ("NetworkManager").
## Provides complete LAN multiplayer via ENetMultiplayerPeer plus automatic
## local-network server discovery over UDP broadcast (PacketPeerUDP).
##
## Lifecycle:
##   - Offline Solo: is_online() == false -> MatchManager runs locally with bots.
##   - Host LAN: host_lan_server() opens ENet server on port 7777 and broadcasts
##     UDP beacons on port 7778. Players join into `lobby_players` and Host calls
##     `launch_lan_match()` to transition every peer into `scenes/match.tscn`.
##   - Join LAN: start_lan_discovery() listens for beacons, and join_lan_server(ip)
##     connects as an ENet client.

signal lobby_updated()
signal lan_servers_updated(servers: Array[Dictionary])
signal connection_status_changed(status_text: String, is_connected: bool)
signal match_launch_received()
signal disconnected_from_server(reason: String)

var _peer: ENetMultiplayerPeer = null
var _udp_broadcaster: PacketPeerUDP = null
var _udp_listener: PacketPeerUDP = null

var is_lan_active: bool = false
var is_hosting: bool = false
var server_name: String = "Pristuplenie LAN"
var lan_port: int = GameConfig.DEFAULT_LAN_PORT

# Authoritative roster synced from Host -> all Clients:
# peer_id (int) -> { "name": String, "team": int }
var lobby_players: Dictionary = {}

# Discovered LAN servers keyed by "ip:port" -> Dictionary
var _discovered_servers: Dictionary = {}
var _broadcast_timer: float = 0.0
var _cleanup_timer: float = 0.0


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _process(delta: float) -> void:
	# Host periodically broadcasts LAN presence over UDP
	if is_lan_active and is_hosting and _udp_broadcaster != null:
		_broadcast_timer -= delta
		if _broadcast_timer <= 0.0:
			_broadcast_timer = 1.0
			_send_lan_beacon()

	# Client/Menu listens for UDP LAN beacons
	if _udp_listener != null:
		while _udp_listener.get_available_packet_count() > 0:
			var pkt := _udp_listener.get_packet()
			var sender_ip := _udp_listener.get_packet_ip()
			_parse_lan_beacon(pkt.get_string_from_utf8(), sender_ip)

		_cleanup_timer -= delta
		if _cleanup_timer <= 0.0:
			_cleanup_timer = 1.5
			_prune_stale_servers()


# ============================================================================
# PUBLIC API
# ============================================================================

func is_online() -> bool:
	return is_lan_active and _peer != null


func is_host() -> bool:
	return (not is_online()) or multiplayer.is_server()


func get_local_peer_id() -> int:
	if not is_online():
		return 1
	return multiplayer.get_unique_id()


func get_local_ipv4_addresses() -> Array[String]:
	var out: Array[String] = []
	for addr: String in IP.get_local_addresses():
		if addr.contains(".") and not addr.begins_with("127.") and not addr.begins_with("169.254."):
			out.append(addr)
	if out.is_empty():
		out.append("127.0.0.1")
	return out


func host_lan_server(p_server_name: String = "Pristuplenie LAN", port: int = GameConfig.DEFAULT_LAN_PORT) -> Error:
	leave_lan()
	stop_lan_discovery()

	lan_port = port
	server_name = p_server_name.strip_edges()
	if server_name.is_empty():
		server_name = "Pristuplenie LAN"

	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(lan_port, maxi(1, GameState.max_players - 1))
	if err != OK:
		_peer = null
		connection_status_changed.emit("Failed to open LAN server on port %d (err %d)" % [lan_port, err], false)
		return err

	multiplayer.multiplayer_peer = _peer
	is_lan_active = true
	is_hosting = true
	lobby_players.clear()
	lobby_players[1] = {
		"name": GameState.player_name,
		"team": int(GameState.player_team),
	}

	# Set up UDP LAN broadcaster
	_udp_broadcaster = PacketPeerUDP.new()
	_udp_broadcaster.set_broadcast_enabled(true)
	_udp_broadcaster.set_dest_address("255.255.255.255", GameConfig.LAN_DISCOVERY_PORT)
	_broadcast_timer = 0.05

	var ips := ", ".join(get_local_ipv4_addresses())
	connection_status_changed.emit("Hosting LAN on %s:%d" % [ips, lan_port], true)
	lobby_updated.emit()
	return OK


func join_lan_server(ip_address: String, port: int = GameConfig.DEFAULT_LAN_PORT) -> Error:
	leave_lan()
	var clean_ip := ip_address.strip_edges()
	if clean_ip.is_empty():
		clean_ip = "127.0.0.1"

	lan_port = port
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client(clean_ip, lan_port)
	if err != OK:
		_peer = null
		connection_status_changed.emit("Could not connect to %s:%d" % [clean_ip, lan_port], false)
		return err

	multiplayer.multiplayer_peer = _peer
	is_lan_active = true
	is_hosting = false
	lobby_players.clear()
	connection_status_changed.emit("Connecting to %s:%d..." % [clean_ip, lan_port], false)
	return OK


func leave_lan() -> void:
	if _udp_broadcaster != null:
		_udp_broadcaster.close()
		_udp_broadcaster = null
	if _peer != null:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	is_lan_active = false
	is_hosting = false
	lobby_players.clear()
	lobby_updated.emit()


func start_lan_discovery() -> void:
	stop_lan_discovery()
	_discovered_servers.clear()
	_udp_listener = PacketPeerUDP.new()
	var err := _udp_listener.bind(GameConfig.LAN_DISCOVERY_PORT)
	if err != OK:
		# Port may already be in use on the same machine (e.g. second local instance)
		_udp_listener.close()
		_udp_listener = null


func stop_lan_discovery() -> void:
	if _udp_listener != null:
		_udp_listener.close()
		_udp_listener = null


func update_local_lobby_profile(p_name: String, p_team: GameConfig.Team) -> void:
	GameState.player_name = p_name.strip_edges()
	if GameState.player_name.is_empty():
		GameState.player_name = "Player"
	GameState.player_team = p_team
	if not is_online():
		return
	if is_host():
		lobby_players[1] = {"name": GameState.player_name, "team": int(GameState.player_team)}
		_broadcast_lobby_state()
	else:
		_rpc_register_client_profile.rpc_id(1, GameState.player_name, int(GameState.player_team))


func broadcast_settings_from_host() -> void:
	if is_online() and is_host():
		_rpc_sync_lobby.rpc(lobby_players, GameState.serialize_match_settings())


func launch_lan_match() -> void:
	if not is_online() or not is_host():
		return
	var settings := GameState.serialize_match_settings()
	_rpc_start_match.rpc(lobby_players, settings)


# ============================================================================
# LOBBY RPCs
# ============================================================================

@rpc("any_peer", "call_remote", "reliable")
func _rpc_register_client_profile(p_name: String, p_team: int) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var safe_name := p_name.strip_edges()
	if safe_name.is_empty():
		safe_name = "Player_%d" % sender_id
	lobby_players[sender_id] = {
		"name": safe_name.substr(0, 18),
		"team": p_team,
	}
	_broadcast_lobby_state()


@rpc("authority", "call_local", "reliable")
func _rpc_sync_lobby(players: Dictionary, settings: Dictionary) -> void:
	lobby_players = players.duplicate(true)
	if not multiplayer.is_server():
		GameState.apply_match_settings(settings)
	lobby_updated.emit()


@rpc("authority", "call_local", "reliable")
func _rpc_start_match(players: Dictionary, settings: Dictionary) -> void:
	lobby_players = players.duplicate(true)
	GameState.apply_match_settings(settings)
	stop_lan_discovery()
	match_launch_received.emit()
	get_tree().change_scene_to_file("res://scenes/match.tscn")


func _broadcast_lobby_state() -> void:
	if is_online() and is_host():
		_rpc_sync_lobby.rpc(lobby_players, GameState.serialize_match_settings())


# ============================================================================
# MULTIPLAYER PEER CALLBACKS
# ============================================================================

func _on_peer_connected(id: int) -> void:
	if is_host():
		lobby_players[id] = {
			"name": "Player_%d" % id,
			"team": int(GameConfig.Team.COPS if lobby_players.size() % 2 == 1 else GameConfig.Team.GOPNIKS),
		}
		_broadcast_lobby_state()


func _on_peer_disconnected(id: int) -> void:
	if is_host():
		lobby_players.erase(id)
		_broadcast_lobby_state()


func _on_connected_to_server() -> void:
	connection_status_changed.emit("Connected to LAN server!", true)
	_rpc_register_client_profile.rpc_id(1, GameState.player_name, int(GameState.player_team))


func _on_connection_failed() -> void:
	leave_lan()
	connection_status_changed.emit("Connection failed. Check IP/Port & firewall.", false)


func _on_server_disconnected() -> void:
	leave_lan()
	connection_status_changed.emit("Host closed the server.", false)
	disconnected_from_server.emit("Host disconnected from LAN session.")


# ============================================================================
# UDP LAN DISCOVERY HELPERS
# ============================================================================

func _send_lan_beacon() -> void:
	var map_info := GameState.get_map_info(GameState.selected_map_id)
	var payload := {
		"magic": GameConfig.LAN_MAGIC_HEADER,
		"name": server_name,
		"port": lan_port,
		"map": map_info["name"],
		"mode": GameConfig.mode_display_name(GameState.selected_mode),
		"players": lobby_players.size(),
		"max_players": GameState.max_players,
	}
	var json_bytes := JSON.stringify(payload).to_utf8_buffer()
	_udp_broadcaster.put_packet(json_bytes)


func _parse_lan_beacon(text: String, sender_ip: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var dict := parsed as Dictionary
	if str(dict.get("magic", "")) != GameConfig.LAN_MAGIC_HEADER:
		return
	var port := int(dict.get("port", GameConfig.DEFAULT_LAN_PORT))
	var key := "%s:%d" % [sender_ip, port]
	_discovered_servers[key] = {
		"ip": sender_ip,
		"port": port,
		"name": str(dict.get("name", "LAN Match")),
		"map": str(dict.get("map", "Dvor")),
		"mode": str(dict.get("mode", "FFA")),
		"players": int(dict.get("players", 1)),
		"max_players": int(dict.get("max_players", 8)),
		"last_seen": Time.get_ticks_msec(),
	}
	_emit_server_list()


func _prune_stale_servers() -> void:
	var now := Time.get_ticks_msec()
	var changed := false
	for key: String in _discovered_servers.keys():
		var entry: Dictionary = _discovered_servers[key]
		if now - int(entry["last_seen"]) > 3500:
			_discovered_servers.erase(key)
			changed = true
	if changed:
		_emit_server_list()


func _emit_server_list() -> void:
	var out: Array[Dictionary] = []
	for key: String in _discovered_servers.keys():
		out.append(_discovered_servers[key])
	lan_servers_updated.emit(out)
