@tool
class_name CanWinFightCondition
extends ConditionLeaf

## Returns SUCCESS if the unit's estimated power exceeds the nearest enemy by 20%.


func tick(_actor: Node, blackboard: Blackboard) -> int:
	var unit: MapGeneral = blackboard.get_value("unit")
	var enemy: MapGeneral = blackboard.get_value("nearest_enemy")

	if unit == null or enemy == null or not is_instance_valid(enemy):
		return FAILURE

	var my_power: float = unit.general_data.get("attack", 50) \
			+ unit.general_data.get("current_troops", unit.general_data.get("max_troops", 30)) * 2.0
	var enemy_power: float = enemy.general_data.get("attack", 50) \
			+ enemy.general_data.get("current_troops", enemy.general_data.get("max_troops", 30)) * 2.0

	if my_power > enemy_power * 1.2:
		return SUCCESS

	return FAILURE
