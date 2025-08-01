extends Control
const SERVER_ITEM = preload("res://MainMenu/ServerList/ServerItem.tscn")

@onready var list: VBoxContainer = $List

signal awaiting_connection
signal join_game
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func add_item(name : String, ip : String):
	var new_item = SERVER_ITEM.instantiate()
	list.add_child(new_item)
	new_item.set_server_ip(ip)
	new_item.set_server_name(name)
	new_item.awaiting_connection.connect(awaiting_server_connection)
	new_item.join_game.connect(_join_game)
	return
	
func awaiting_server_connection(ip : String, name : String):
	awaiting_connection.emit(ip, name)
	return
	
func _join_game(ip : String):
	join_game.emit(ip)
	return

func remove_server(server_ip : String):
	for server in list.get_children():
		if server.server_ip == server_ip:
			server.queue_free()
	return
