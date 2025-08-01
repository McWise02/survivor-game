extends HBoxContainer
@onready var server_name: Label = $ServerName

signal awaiting_connection
signal join_game

var server_ip : String
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func set_server_name(name : String):
	server_name.text = name
	return

func set_server_ip(ip : String):
	server_ip = ip


func _on_join_button_pressed() -> void:
	awaiting_connection.emit(server_ip, server_name.text)
	print('joining server')
	join_game.emit(server_ip)
	
