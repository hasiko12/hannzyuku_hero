@tool
class_name IsChargingCondition
extends ConditionLeaf

## Checks if the general is in charging state


func tick(_actor: Node, blackboard: Blackboard) -> int:
	var general: General = blackboard.get_value("general")
	if general and general.is_charging():
		return SUCCESS
	return FAILURE
