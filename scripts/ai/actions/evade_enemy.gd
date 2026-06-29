@tool
class_name EvadeEnemyAction
extends ActionLeaf

## Moves the unit away from the nearest player unit.


func tick(_actor: Node, blackboard: Blackboard) -> int:
	var unit: MapGeneral = blackboard.get_value("unit")
	var enemy: MapGeneral = blackboard.get_value("nearest_enemy")

	if unit == null or enemy == null or not is_instance_valid(enemy):
		return FAILURE

	var away := (unit.global_position - enemy.global_position).normalized()
	var target := unit.global_position + away * 120.0
	target.x = clampf(target.x, 50.0, 1230.0)
	target.y = clampf(target.y, 50.0, 670.0)

	unit.set_move_path([target])
	return SUCCESS
