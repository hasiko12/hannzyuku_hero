@tool
class_name ShouldRetreatCondition
extends ConditionLeaf

## Returns SUCCESS if the unit's troops are below 30% of max.


func tick(_actor: Node, blackboard: Blackboard) -> int:
	var unit: MapGeneral = blackboard.get_value("unit")
	if unit == null or not is_instance_valid(unit):
		return FAILURE

	var gen: Dictionary = unit.general_data
	var max_troops: int = gen.get("max_troops", 30)
	var current: int = gen.get("current_troops", max_troops)

	if float(current) / float(max(1, max_troops)) < 0.3:
		return SUCCESS

	return FAILURE
