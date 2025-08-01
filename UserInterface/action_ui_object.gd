extends HBoxContainer

@onready var yes: Button = $YES
@onready var no: Button = $NO
@onready var action_name: Label = $ActionName

@export var meta_data : Dictionary
var OWNER
signal _no_pressed(action : String, data : Dictionary)
signal _yes_pressed(action : String, data : Dictionary)
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func initialize_action(action : String):
	self.name = action
	action_name.text = action
	return


func _on_yes_pressed() -> void:
	_yes_pressed.emit(self.name, meta_data)
	self.queue_free()

func _on_no_pressed() -> void:
	_no_pressed.emit(self.name, meta_data)
	self.queue_free()
