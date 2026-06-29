@tool
class_name MoveToTargetAction
extends ActionLeaf

## Moves the unit towards the target castle set in blackboard.


func tick(_actor: Node, blackboard: Blackboard) -> int:
	var unit: MapGeneral = blackboard.get_value("unit")
	var region: Node2D = blackboard.get_value("region")
	var target_id = blackboard.get_value("target_castle_id", "")

	if unit == null or region == null or target_id == "":
		return FAILURE

	if not region.CASTLE_POSITIONS.has(target_id):
		return FAILURE

	var target_pos: Vector2 = region.CASTLE_POSITIONS[target_id]
	var dist: float = unit.global_position.distance_to(target_pos)

	# Close enough — castle interaction is handled by region_controller
	if dist < 40.0:
		return SUCCESS

	if unit.current_state != MapGeneral.State.MOVING:
		unit.set_move_path([target_pos])

	return RUNNING
