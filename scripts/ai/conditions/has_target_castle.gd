@tool
class_name HasTargetCastleCondition
extends ConditionLeaf

## Returns SUCCESS if the blackboard has a valid target_castle_id.


func tick(_actor: Node, blackboard: Blackboard) -> int:
	var target_id = blackboard.get_value("target_castle_id")
	if target_id != null and target_id is String and target_id != "":
		return SUCCESS
	return FAILURE
