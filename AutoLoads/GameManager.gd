extends Node

# ⚡ Game State
var player_list : Dictionary = {} # { peer_id: "Player Name" }
var team_list : Dictionary = {}   # { peer_id: team_number }
var scores : Dictionary = {}      # { team_number: score }

# Current Player Info
var my_team : int = -1
var my_player_name : String = ""

# Game Phases
enum GamePhase { LOBBY, IN_GAME, ENDED }
var current_phase : GamePhase = GamePhase.LOBBY

# SEVER INFO
var is_host : bool = false
const MAX_PLAYERS = 12
const MIN_PLAYERS = 2
var can_start_game : bool = false
signal game_can_start
signal player_count_changed(count : int)

# Helpers
func reset():
	player_list.clear()
	team_list.clear()
	scores.clear()
	my_team = -1
	my_player_name = ""
	current_phase = GamePhase.LOBBY


func _on_connection_failed():
	push_error("Host failed to connect as a client.")

func _on_server_disconnected():
	push_error("Host disconnected from its own server!")


func _on_peer_connected(id: int):
	if multiplayer.get_unique_id() == 1:
		print(" PLAYER %d CONNECTED" % id)
		_add_player(id, "Player %d" % id)
		_update_player_list()

func _on_peer_disconnected(id: int):
	if multiplayer.get_unique_id() == 1:
		print("👤 Player %d disconnected" % id)
		_remove_player(id)
		rpc('remove_player_from_game', id)
		_update_player_list()
	
@rpc("authority", "call_local")
func remove_player_from_game(id):
	var players = get_tree().get_nodes_in_group("Player")
	for player in players:
		if player.MULTIPLAYER_ID == id:
			var name = player.name
			player.queue_free()
			display_banner_message("%s left the game" % player.name)
			return

func _add_player(id: int, name: String):
	if multiplayer.get_unique_id()==1:
		is_host = true
		player_list[id] = name
		_update_player_list()
	
func _remove_player(id: int):
	player_list.erase(id)
	_update_player_list()


func _update_player_list():
	if is_host:
		_check_can_start_game()
		emit_signal("player_count_changed", player_list.size())
		rpc("update_player_list", player_list)

@rpc("authority", "call_remote")
func update_player_list(new_list: Dictionary):
	GameManager.player_list = new_list
	print(new_list.size())
	print("📝 Player list updated: %d players" % new_list.size())
	emit_signal("player_count_changed", new_list.size())

func _check_can_start_game():
	var size = multiplayer.get_peers().size() + 1 
	if size >= MIN_PLAYERS and size <= MAX_PLAYERS:
		if player_list.size() == size:
			can_start_game = true
			game_can_start.emit()
			return
	can_start_game = false

func display_banner_message(message : String):
	pass


	

	
	
