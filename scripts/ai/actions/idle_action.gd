@tool
class_name IdleMapAction
extends ActionLeaf

## Default idle behavior: patrol randomly along roads, occasionally target player castles.


func tick(_actor: Node, blackboard: Blackboard) -> int:
	var unit: MapGeneral = blackboard.get_value("unit")
	var region: Node2D = blackboard.get_value("region")

	if unit == null or region == null:
		return SUCCESS

	if unit.current_state == MapGeneral.State.MOVING:
		return SUCCESS

	# Use a cooldown stored in blackboard to avoid constant re-pathing
	var now: int = Time.get_ticks_msec()
	var next_patrol: int = blackboard.get_value("next_patrol_time", 0)
	if now < next_patrol:
		return SUCCESS

	blackboard.set_value("next_patrol_time", now + randi_range(3000, 6000))

	# 30% chance: target a player castle
	if randf() < 0.3:
		var target_pos := _pick_random_player_castle(region)
		if target_pos != Vector2.ZERO:
			unit.set_move_path([target_pos])
			return SUCCESS

	# 70% chance: random waypoint patrol
	var nearest_wp: String = region._get_nearest_waypoint(unit.global_position)
	if nearest_wp == "":
		return SUCCESS

	var neighbors: Array = region.adjacency.get(nearest_wp, [])
	if neighbors.is_empty():
		return SUCCESS

	var target_wp: String = neighbors[randi() % neighbors.size()]
	var move_path: Array[Vector2] = region._find_path_positions(nearest_wp, target_wp)
	if not move_path.is_empty():
		unit.set_move_path(move_path)

	return SUCCESS


func _pick_random_player_castle(region: Node2D) -> Vector2:
	var player_positions: Array[Vector2] = []
	for castle_id in region.castles:
		var castle: Castle = region.castles[castle_id]
		if castle.team == Castle.Team.PLAYER:
			player_positions.append(castle.position)
	if player_positions.is_empty():
		return Vector2.ZERO
	return player_positions[randi() % player_positions.size()]
