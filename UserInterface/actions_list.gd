extends Control

const ACTION_UI_OBJECT = preload("res://UserInterface/ActionUIObject.tscn")
@onready var action_list: VBoxContainer = $ActionList

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func add_action(action : String):
	var new_action = ACTION_UI_OBJECT.instantiate()
	action_list.add_child(new_action)
	new_action.initialize_action(action)
	return new_action
	
func remove_owner_actions(owner):
	for i in action_list.get_children():
		if i.OWNER == owner:
			i.queue_free()
	return
