@tool
class_name ReturnToHomeAction
extends ActionLeaf

## Moves the unit back to the nearest friendly (enemy-team) castle.


func tick(_actor: Node, blackboard: Blackboard) -> int:
	var unit: MapGeneral = blackboard.get_value("unit")
	var region: Node2D = blackboard.get_value("region")
	if unit == null or region == null:
		return FAILURE

	# Find the nearest enemy-team castle
	var best_pos: Vector2 = Vector2.ZERO
	var best_dist := INF

	for castle_id in region.castles:
		var castle: Castle = region.castles[castle_id]
		if castle.team == Castle.Team.ENEMY:
			var dist: float = unit.global_position.distance_to(castle.position)
			if dist < best_dist:
				best_dist = dist
				best_pos = castle.position

	if best_dist == INF:
		return FAILURE

	# Arrived at castle
	if best_dist < 40.0:
		unit.stop()
		return SUCCESS

	# Start moving if idle
	if unit.current_state != MapGeneral.State.MOVING:
		unit.set_move_path([best_pos])

	return RUNNING
