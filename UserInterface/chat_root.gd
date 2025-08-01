extends VBoxContainer


@onready var my_messages: VBoxContainer = $MessagePanel/ChatContainer/MyMessages
@onready var their_messages: VBoxContainer = $MessagePanel/ChatContainer/TheirMessages

@onready var message_panel: ScrollContainer = $MessagePanel

@onready var message_input: TextEdit = $InputBar/MessageInput
@onready var send_button: Button = $InputBar/SendButton

const CHAT_MESSAGE_BUBBLE = preload("res://UserInterface/chat_message_bubble.tscn")

@export var OTHER_PLAYER_ID : int

signal text_sub

func _ready():
	pass

func _on_send_pressed():
	var text = message_input.text.strip_edges()
	if text.is_empty():
		return
	
	# Add your message locally
	add_message(text, true)
	
	# TODO: Send to other player via RPC
	rpc_id(OTHER_PLAYER_ID, "receive_message", text)
	
	message_input.text = ""  # Clear input

func add_message(text: String, is_local: bool):
	print("ADDING MESSAGE")
	var chat_bubble = CHAT_MESSAGE_BUBBLE.instantiate()
	if is_local:
		my_messages.add_child(chat_bubble)
	else:
		their_messages.add_child(chat_bubble)
	chat_bubble.setup(text, is_local)
	await get_tree().process_frame  # Let layout settle
	
	var bubble_size = chat_bubble.size
	var spacer = _add_spacer(bubble_size)
	
	if is_local:
		their_messages.add_child(spacer)
	else:
		my_messages.add_child(spacer)
	
	message_panel.scroll_vertical = message_panel.get_v_scroll_bar().max_value
	
func _add_spacer(size: Vector2) -> Control:
	var spacer = Control.new()
	spacer.set_custom_minimum_size(Vector2(0, size.y))
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return spacer


@rpc("any_peer", "reliable")
func receive_message(message_text: String):
	print("RECEIVING MESSAGE")
	var sender_peer_id = multiplayer.get_remote_sender_id()
	add_message(message_text, false)

func _initialize_player(peer_id : int):
	OTHER_PLAYER_ID = peer_id
	print("SETTING PEER ID")
	print(peer_id)
	if GameManager.player_list.has(OTHER_PLAYER_ID):
		initialize_chatting()
	return

func initialize_chatting():
	print("INITIALIZING")
	message_input.editable = true
	send_button.disabled = false
	self.show()
	
func _reset_messages():
	for child in my_messages.get_children():
		child.queue_free()
	for child in their_messages.get_children():
		child.queue_free()
		
func check_player_gone(id):
	if id == OTHER_PLAYER_ID:
		_reset_messages()
		self.hide()
		return
		
	else:
		return
	


func _on_message_input_focus_entered() -> void:
	message_panel.custom_minimum_size.y = 100
	return


func _on_message_input_focus_exited() -> void:
	await get_tree().process_frame
	message_panel.custom_minimum_size.y = 535
