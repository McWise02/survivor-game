extends Node2D

@export var PlayerScene : PackedScene

@onready var ui_layer: CanvasLayer = $UILayer
@onready var camera: Camera2D = $Camera



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var index = 0
	var spawn_points = get_tree().get_nodes_in_group("PlayerSpawnPoint")
	for key in GameManager.player_list.keys():
		if check_on_my_team(key):
			var newPlayer = PlayerScene.instantiate()
			newPlayer.MULTIPLAYER_ID = key
			newPlayer.name = GameManager.player_list[key]
			newPlayer.global_position = spawn_points[index].global_position
			add_child(newPlayer)
			if key == multiplayer.get_unique_id():
				newPlayer.initializeCamera(camera.get_path())
				ui_layer.initialize_player(newPlayer)
				
			index += 1
		else:
			continue
			
	


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func check_on_my_team(player_id : int):
	if GameManager.team_list[player_id] == \
	GameManager.team_list[multiplayer.get_unique_id()]:
		return true
	return true # CHANGE TO FALSE
