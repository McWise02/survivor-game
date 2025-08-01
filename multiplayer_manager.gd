extends Node
const PORT = 12345
const MAX_PLAYERS = 12
@export var MIN_PLAYERS = 2
var peer: ENetMultiplayerPeer
var udp_broadcaster: PacketPeerUDP

var udp_listener: PacketPeerUDP
const BROADCAST_PORT = 56789
var discovered_servers = {}  # Map: server_name -> ip_address

signal server_discovered
signal player_count_changed
signal connected_to_server

var is_host = false
var can_start_game : bool = false
const BROADCAST_INTERVAL = 1.0  # Send every second

var server_name = "Survivor Server"

var player_list : Dictionary = {} # Example {id : 'Player Username")}
var team_list : Dictionary = {}
var MY_TEAM : int
# Called when the node enters the scene tree for the first time.
func _ready():
	start_listening()
	pass


func _on_connection_failed():
	push_error("Host failed to connect as a client.")

func _on_server_disconnected():
	push_error("Host disconnected from its own server!")


func _on_peer_connected(id):
	print("Player %d connected" % id)
	add_player_to_list(id)
	


func _on_peer_disconnected(id):
	print("Player %d disconnected" % id)
	remove_player_from_list(id)
	remove_player_from_game(id)
	

func remove_player_from_game(id):
	var players = get_tree().get_nodes_in_group("Player")
	for player in players:
		if player.MULTIPLAYER_ID == id:
			var name = player.name
			player.queue_free()
			# rpc('display_player_left, name) ADD THIS LATER
			return

func add_player_to_list(id):
	if multiplayer.get_unique_id()==1:
		var count = multiplayer.get_peers().size() + 1  # +1 for server itself
		var list_count = player_list.size()
		var temp_player_name = "Player " + str(list_count)
		player_list[id] = temp_player_name
		_update_player_list(player_list)
		player_count_changed.emit(count)

func remove_player_from_list(id):
	if multiplayer.get_unique_id()==1:
		player_list.erase(id)
		var count = multiplayer.get_peers().size() + 1  # +1 for server itself
		player_count_changed.emit(count)
		_update_player_list(player_list)

func check_can_start_game():
	var size = multiplayer.get_peers().size() + 1 
	if size >= MIN_PLAYERS and size <= MAX_PLAYERS:
		if player_list.size() == size:
			can_start_game = true
			return
	can_start_game = false

func _update_player_list(new_player_list):
	player_count_changed.emit(new_player_list.size())
	check_can_start_game()
	rpc("update_player_list", new_player_list)
	
@rpc("authority", "call_remote")
func update_player_list(new_player_list: Dictionary):
	var count = new_player_list.size()
	player_list = new_player_list
	print("Players joined: %d/%d SERVER CALL ON ALL CLIENTS" % [count, MAX_PLAYERS])
	player_count_changed.emit(count)

func start_broadcast(name: String):
	server_name = name
	udp_broadcaster = PacketPeerUDP.new()
	udp_broadcaster.set_broadcast_enabled(true)
	udp_broadcaster.set_dest_address("255.255.255.255", BROADCAST_PORT)
	# Start a timer to repeatedly broadcast
	var timer = Timer.new()
	timer.wait_time = BROADCAST_INTERVAL
	timer.autostart = true
	timer.timeout.connect(_broadcast_server)
	add_child(timer)
	print("Broadcasting server name '%s'..." % server_name)

func _broadcast_server():
	var packet = server_name
	udp_broadcaster.put_packet(packet.to_utf8_buffer())

func host_server(server_name : String):
	peer = ENetMultiplayerPeer.new()
	var result = peer.create_server(PORT, MAX_PLAYERS)
	if result != OK:
		push_error("Failed to start server")
		return

	multiplayer.multiplayer_peer = peer
	print("Server started on port %d" % PORT)

	# Connect signals
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	
	start_broadcast(server_name)
	add_player_to_list(1)

func stop_server():
	print("🛑 Stopping server...")

	# Stop broadcasting
	if udp_broadcaster:
		udp_broadcaster.close()
		udp_broadcaster = null

	# Disconnect all clients
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null

	print("✅ Server stopped.")

func initialize_teams():
	var all_player_ids = player_list.keys()
	all_player_ids.shuffle()
	
	var player_teams = {} # Dictionary: player_id -> team_number
	
	var total_players = all_player_ids.size()
	var max_team_size = 4
	if total_players == 2:
		player_teams[all_player_ids[0]] = 0
		player_teams[all_player_ids[1]] = 1
		print("Special case: 2 players assigned to separate teams.")
		team_list = player_teams
		return
	# Calculate number of teams
	var num_teams = total_players / max_team_size
	if total_players % max_team_size != 0:
		num_teams += 1  # Add one more team for leftovers

	num_teams = int(num_teams)

	
	var team_index = 0
	
	for player_id in all_player_ids:
		player_teams[player_id] = team_index
		team_index = (team_index + 1) % num_teams  # Cycle through team numbers

	# Debug print
	for player_id in player_teams:
		print("Player ", player_id, " is on Team ", player_teams[player_id])

	team_list = player_teams
	return
		





#CLIENT SCRIPT
func start_listening():
	udp_listener = PacketPeerUDP.new()
	udp_listener.set_broadcast_enabled(true)

	var result = udp_listener.bind(BROADCAST_PORT, "0.0.0.0")
	if result != OK:
		push_error("Failed to bind UDP listener")
		return

	print("Listening for servers on LAN...")

func _process(delta):
	while udp_listener.get_available_packet_count() > 0:
		var packet = udp_listener.get_packet()
		var server_name = packet.get_string_from_utf8()
		var sender_ip = udp_listener.get_packet_ip()
		if !discovered_servers.has(server_name):
			print("added server to place")
			discovered_servers[server_name] = sender_ip
			server_discovered.emit(server_name, sender_ip)
		# Add to your server list UI
func join_game(server_ip: String):
	# Connect to host
	peer = ENetMultiplayerPeer.new()

	
	var result = peer.create_client(server_ip, PORT)
	if result != OK:
		push_error("Failed to connect to server")
		return

	multiplayer.multiplayer_peer = peer
	print("Connecting to server at %s:%d" % [server_ip, PORT])

		# Connect signals
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)




func _on_connected():
	connected_to_server.emit()
	print("Connected To Server")

func save_team_list(new_team_list : Dictionary):
	team_list = new_team_list
	return
	

	
	
