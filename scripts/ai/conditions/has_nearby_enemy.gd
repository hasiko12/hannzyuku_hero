@tool
class_name HasNearbyEnemyCondition
extends ConditionLeaf

## Returns SUCCESS if a player unit is within detection range.
## Sets "nearest_enemy" in blackboard.

const DETECTION_RANGE := 200.0


func tick(_actor: Node, blackboard: Blackboard) -> int:
	var unit: MapGeneral = blackboard.get_value("unit")
	var region: Node2D = blackboard.get_value("region")
	if unit == null or region == null:
		return FAILURE

	var nearest: MapGeneral = null
	var nearest_dist := INF

	for other in region.player_units:
		if not is_instance_valid(other):
			continue
		if other.current_state == MapGeneral.State.IN_BATTLE:
			continue
		var dist: float = unit.global_position.distance_to(other.global_position)
		if dist < DETECTION_RANGE and dist < nearest_dist:
			nearest_dist = dist
			nearest = other

	if nearest != null:
		blackboard.set_value("nearest_enemy", nearest)
		return SUCCESS

	return FAILURE
