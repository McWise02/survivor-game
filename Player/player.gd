extends CharacterBody2D

@onready var multiplayer_synchronizer: MultiplayerSynchronizer = $MultiplayerSynchronizer
@onready var remote_transform_2d: RemoteTransform2D = $RemoteTransform2D


@export var SPEED = 200
@export var MULTIPLAYER_ID : int
@export var ACTIONS : Array = ['Start Conversation']


var syncPos = Vector2(0,0)


signal playerInitialized
signal showActions(actions : Array)
signal conversation_request_received(id: int)
signal conversation_request_accepted(id: int)
signal not_actionable(name_id)


func _ready():
	multiplayer_synchronizer.set_multiplayer_authority(MULTIPLAYER_ID)
	_initialize_player_collision()
	
func _physics_process(delta: float) -> void:
	if multiplayer_synchronizer.get_multiplayer_authority() == multiplayer.get_unique_id():
		var direction_x := Input.get_axis("ui_left", "ui_right")
		var direction_y := Input.get_axis("ui_up", "ui_down")
		if direction_x:
			velocity.x = direction_x * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)
		if direction_y:
			velocity.y = direction_y * SPEED
		else:
			velocity.y = move_toward(velocity.y, 0, SPEED)
		syncPos = global_position
		move_and_slide()
	else:
		global_position = global_position.lerp(syncPos, .5)
		
func _initialize_player_collision():
	set_collision_layer_value(1,1)
	if MULTIPLAYER_ID == multiplayer.get_unique_id():
		set_collision_layer_value(2,0)
		return
	set_collision_layer_value(2,1)
	return
	
	
func initializeCamera(cameraNode : NodePath):
	remote_transform_2d.remote_path = cameraNode
	return
	
func get_actions():
	return ACTIONS

func reject_action():
	pass

func accept_action(action : String, meta_data : Dictionary):
	match action:
		"Start Conversation":
			if meta_data.has('player_id'):

				rpc_id(meta_data.player_id, 'receive_conversation_request', multiplayer.get_unique_id())
				return
			else:
				print("NO PLAYER ID")
				return
	

func _convo_accepted(meta_data : Dictionary):
	var id = meta_data.player_id
	print("ACCEPTED_CONVERSATION")
	#friendliness increases
	rpc_id(id, 'accept_conversation_request', multiplayer.get_unique_id())
	#RPC call to update player stats
	return


func _convo_rejected():
	pass
	


@rpc("any_peer")
func receive_conversation_request(sender_peer_id : int):
	pass_signal_to_player(sender_peer_id, 'conversation_request_received')

@rpc("any_peer")
func accept_conversation_request(sender_peer_id : int):
	pass_signal_to_player(sender_peer_id, 'conversation_request_accepted')


func pass_signal_to_player(peer_id : int, _signal : String, data = null):
	var players = get_tree().get_nodes_in_group('Player')
	for player in players:
		if player.MULTIPLAYER_ID == multiplayer.get_unique_id():
			print("EMITTING SIGNAL")
			player.emit_signal(_signal, peer_id)
			return
	print("PLAYER WAS NOT FOUND TO PASS SIGNAL TO")
	return


func _on_action_box_body_entered(body: Node2D) -> void:
	var meta_data = {}
	if !body.has_method('get_type'):
		print("DETECTED OBJEC WITHOUT GET_TYPE FUNCTION")
	match body.get_type():
		'PLAYER':
			meta_data['player_id'] = body.MULTIPLAYER_ID
			print("PLAYER ENTERED BODY")
			
	var actions = body.get_actions()
	showActions.emit(actions, meta_data)
	return
	
#ALL OBJECTS THAT INTERACT WILL NEED THIS FUNCTION
func get_type():
	return 'PLAYER'


func _on_action_box_body_exited(body: Node2D) -> void:
	if !body.has_method('get_type'):
		print("DETECTED OBJEC WITHOUT GET_TYPE FUNCTION")
	match body.get_type():
		'PLAYER':
			not_actionable.emit(body.MULTIPLAYER_ID)
			return
		'OBJECT':
			not_actionable.emit(body.name)
			return
			
		
