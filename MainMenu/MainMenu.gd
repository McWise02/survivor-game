extends Control

# UI Nodes
@onready var player_count_label = $PlayerCount
@onready var server_name_label = $CurrentGame/ServerName
@onready var player_total_label = $CurrentGame/PlayerTotal
@onready var host_button: Button = $HostGame/HostButton
@onready var host_server_name_input: TextEdit = $HostGame/ServerName
@onready var current_game_ui: Control = $CurrentGame
@onready var host_game_ui: HBoxContainer = $HostGame
@onready var start_game_button: Button = $StartGameButton
@onready var server_list = $ServerList
@onready var stop_hosting_button: Button = $StopHosting

# Multiplayer Constants
const MAX_PLAYERS = 12
const MIN_PLAYERS = 2
const PORT = 12345
const BROADCAST_PORT = 56789
const BROADCAST_INTERVAL = 1.0

# Multiplayer Variables
var peer: ENetMultiplayerPeer
var udp_broadcaster: PacketPeerUDP
var udp_listener: PacketPeerUDP
var discovered_servers = {} # {server_name: ip}
var is_host = false
var can_start_game = false

signal server_discovered(name: String, ip: String)
signal server_removed(name : String)

func _ready():
	_connect_ui_signals()
	_setup_udp_listener()
	player_count_label.text = "Players Joined: 0 / %d" % MAX_PLAYERS
	

func _process(delta):
	if udp_listener and udp_listener.get_available_packet_count() > 0:
		var packet = udp_listener.get_packet()
		var server_name = packet.get_string_from_utf8()
		var sender_ip = udp_listener.get_packet_ip()

		var current_time = Time.get_ticks_msec()

		if discovered_servers.has(server_name):
			discovered_servers[server_name].last_seen = current_time
		else:
			discovered_servers[server_name] = {
				"ip": sender_ip,
				"last_seen": current_time
			}
			emit_signal("server_discovered", server_name, sender_ip)
			

func _setup_udp_listener():
	if udp_listener:
		print("🟡 UDP listener already running.")
		return # Avoid setting up twice

	udp_listener = PacketPeerUDP.new()
	udp_listener.set_broadcast_enabled(true)

	var result = udp_listener.bind(BROADCAST_PORT, "0.0.0.0")
	if result != OK:
		push_error("❌ Failed to bind UDP listener on port %d" % BROADCAST_PORT)
		return

	print("✅ Listening for server broadcasts on port %d..." % BROADCAST_PORT)
	var timer = Timer.new()
	timer.wait_time = 3
	timer.autostart = true
	timer.timeout.connect(check_server_timeout)
	add_child(timer)

func check_server_timeout():
	for name in discovered_servers.keys():
		var expiration_time = 3000
		var current_time = Time.get_ticks_msec()
		if current_time - discovered_servers[name].last_seen > expiration_time:
			print("❌ Removing inactive server: %s" % name)
			remove_server_from_list(name)
			# Optionally: emit a "server_removed" signal

func remove_server_from_list(server_name : String):
	server_list.remove_server(discovered_servers[server_name]['ip'])
	discovered_servers.erase(server_name)
	


func _connect_ui_signals():
	server_discovered.connect(_add_server_to_list)
	GameManager.player_count_changed.connect(_update_player_count_ui)
	GameManager.game_can_start.connect(_on_game_can_start)
	server_list.awaiting_connection.connect(_awaiting_server_connection)
	server_list.join_game.connect(_join_server)

# === UI FUNCTIONS ===
func _add_server_to_list(name: String, ip: String):
	server_list.add_item(name, ip)

func _update_player_count_ui(count: int):
	if is_host:
		player_count_label.text = "Players Joined: %d / %d" % [count, MAX_PLAYERS]
	else:
		player_total_label.text = str(count)

func _on_connected_to_server():
	print("✅ Connected successfully to server!")
	server_name_label.text = server_name_label.text.replace("Awaiting Connection to: ", "Connected To: ")
	host_game_ui.hide()

func _on_game_can_start():
	start_game_button.disabled = false
	start_game_button.show()

func _awaiting_server_connection(ip: String, name: String):
	print("⏳ Awaiting connection to %s (%s)" % [name, ip])
	server_list.hide()
	current_game_ui.show()
	server_name_label.text = "Awaiting Connection to: %s" % name

# === HOSTING ===
func _on_HostButton_pressed():
	if _check_server_name_valid():
		_host_server(host_server_name_input.text)
	else:
		print("❌ Server name is invalid or taken!")

func _check_server_name_valid() -> bool:
	var name = host_server_name_input.text.strip_edges()
	return name != "" and !discovered_servers.has(name)

func _host_server(name: String):
	peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_PLAYERS) != OK:
		push_error("🚨 Failed to start server!")
		return

	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(GameManager._on_peer_connected)
	multiplayer.peer_disconnected.connect(GameManager._on_peer_disconnected)
	is_host = true
	host_button.disabled = true
	player_count_label.show()
	current_game_ui.hide()
	_start_udp_broadcast(name)
	print("✅ Hosting game '%s'..." % name)
	GameManager._add_player(peer.get_unique_id(), "Host")

func _start_udp_broadcast(name: String):
	udp_broadcaster = PacketPeerUDP.new()
	udp_broadcaster.set_broadcast_enabled(true)
	udp_broadcaster.set_dest_address("255.255.255.255", BROADCAST_PORT)
	var timer = Timer.new()
	timer.wait_time = BROADCAST_INTERVAL
	timer.autostart = true
	timer.timeout.connect(func(): if udp_broadcaster: udp_broadcaster.put_packet(name.to_utf8_buffer()))
	add_child(timer)

# === JOINING ===


func _join_server(ip: String):
	peer = ENetMultiplayerPeer.new()
	if peer.create_client(ip, PORT) != OK:
		push_error("🚨 Failed to connect to server!")
		return

	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(GameManager._on_peer_connected)
	multiplayer.peer_disconnected.connect(GameManager._on_peer_disconnected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	print("🔌 Connecting to server at %s:%d..." % [ip, PORT])

# === PLAYER MANAGEMENT ===
func _on_connection_failed():
	push_error("Host failed to connect as a client.")
	



# === STARTING THE GAME ===
func _on_StartGameButton_pressed():
	if GameManager.is_host and GameManager.can_start_game:
		print("🚀 Starting game for all players...")
		_initialize_teams()
		rpc("start_game", GameManager.team_list)

func _initialize_teams():
	var ids = GameManager.player_list.keys()
	ids.shuffle()
	var teams = {}
	for i in ids.size():
		teams[ids[i]] = i % 2 # Simple 2-team split
	GameManager.team_list = teams

@rpc("any_peer", "call_local")
func start_game(team_list: Dictionary):
	if is_host:
		_stop_udp_broadcast()
	_stop_udp_listening()
	GameManager.team_list = team_list
	GameManager.current_phase = GameManager.GamePhase.IN_GAME
	var next_scene = load("res://Island/TeamIsland.tscn").instantiate()
	get_tree().change_scene_to_file("res://Island/TeamIsland.tscn")

# === CLEANUP ===
func _stop_udp_broadcast():
	if udp_broadcaster:
		udp_broadcaster.close()
		udp_broadcaster = null
		
func _stop_udp_listening():
	if udp_listener:
		udp_listener.close()
		udp_listener = null
