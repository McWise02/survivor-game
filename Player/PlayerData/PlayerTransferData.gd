extends Resource
class_name TransferPlayerData

@export var position: Vector2
@export var inventory: Array[String] = []
@export var can_interact: bool = false

func to_dict() -> Dictionary:
	return {
		"position": position,
		"inventory": inventory,
		"can_interact": can_interact
	}

func from_dict(data: Dictionary):
	position = data.get("position", Vector2.ZERO)
	inventory = data.get("inventory", [])
	can_interact = data.get("can_interact", false)
