@tool
class_name ChaseEnemyAction
extends ActionLeaf

## Moves the unit towards the nearest player unit (set in blackboard).


func tick(_actor: Node, blackboard: Blackboard) -> int:
	var unit: MapGeneral = blackboard.get_value("unit")
	var enemy: MapGeneral = blackboard.get_value("nearest_enemy")

	if unit == null or enemy == null or not is_instance_valid(enemy):
		return FAILURE

	unit.set_move_path([enemy.global_position])
	return SUCCESS
