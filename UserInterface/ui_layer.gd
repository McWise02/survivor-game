extends CanvasLayer

@export var PLAYER : CharacterBody2D

@onready var actions_list: Control = $ActionsList
@onready var chat_root: VBoxContainer = $ChatRoot



signal actionAccepted
signal actionDenied
signal conversationAccepted
signal conversationRejected
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass
		


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func initialize_player(player : CharacterBody2D):
	PLAYER = player
	PLAYER.showActions.connect(displayActions)
	PLAYER.conversation_request_received.connect(_create_convo_request_buttons)
	PLAYER.conversation_request_accepted.connect(_initiate_conversation)
	PLAYER.not_actionable.connect(_object_not_actionable)
	conversationAccepted.connect(PLAYER._convo_accepted)
	conversationRejected.connect(PLAYER._convo_rejected)
	actionDenied.connect(PLAYER.reject_action)
	actionAccepted.connect(PLAYER.accept_action)
	
	
func displayActions(actions : Array, meta_data : Dictionary):
	for action in actions:
		var new_action = actions_list.add_action(action)
		if meta_data:
			new_action.meta_data = meta_data
			if meta_data.has('player_id'):
				new_action.OWNER = meta_data.player_id
			if meta_data.has('name'):
				new_action.OWNER = meta_data.name
		#connect button signals
		new_action._yes_pressed.connect(_action_accepted)
		new_action._no_pressed.connect(_action_denied)
		
	return
		
func _action_accepted(action : String, meta_data : Dictionary):
	actionAccepted.emit(action, meta_data)
	
	return
	
func _action_denied(action : String, meta_data : Dictionary):
	actionDenied.emit(action, meta_data)
	return
	
	
func _request_conversation():
	pass


func _create_convo_request_buttons(id : int):
	print("Request from " + str(id))
	actions_list.remove_owner_actions(id)
	var accept_reject_convo = actions_list.add_action('Accept convo from: ' + GameManager.player_list[id])
	accept_reject_convo.OWNER = id
	accept_reject_convo.meta_data = {'player_id' : id}
	accept_reject_convo._yes_pressed.connect(_accept_conversation)
	accept_reject_convo._no_pressed.connect(_reject_conversation)
	return
	
func _accept_conversation(action : String, meta_data : Dictionary):
	conversationAccepted.emit(meta_data) # Replace with function body.
	if meta_data.has('player_id'):
		chat_root._initialize_player(meta_data.player_id)
	
	return


func _reject_conversation(action : String, meta_data : Dictionary):
	conversationRejected.emit(meta_data) # Replace with function body.
	return
	
func _initiate_conversation(id : int):
	print("STARTING CONVO WITH " + GameManager.player_list[id])
	chat_root._initialize_player(id)

func _object_not_actionable(name_id):
	actions_list.remove_owner_actions(name_id)
	chat_root.check_player_gone(name_id)
	return
