extends Node

## Strategic AI for the enemy team.
## Periodically evaluates game state and deploys enemy generals from castle garrisons.
## Priorities: 1) Defend threatened castles  2) Attack weak player castles  3) Random patrol

var _region: Node2D  # RegionController
var _timer: float = 0.0

const EVAL_INTERVAL: float = 5.0
const THREAT_RADIUS: float = 250.0


func _ready() -> void:
	_region = get_parent()


func _process(delta: float) -> void:
	if _region.game_over:
		return
	_timer += delta
	if _timer >= EVAL_INTERVAL:
		_timer = 0.0
		_evaluate()


func _evaluate() -> void:
	var enemy_castles := _get_enemy_castles_with_garrison()
	if enemy_castles.is_empty():
		return

	# Priority 1: Defend threatened castles
	if _try_defend(enemy_castles):
		return

	# Priority 2: Attack empty/weak player castles
	if _try_attack(enemy_castles):
		return

	# Priority 3: Random deployment (low chance)
	if randf() < 0.15:
		_try_patrol(enemy_castles)


func _get_enemy_castles_with_garrison() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for castle_id in _region.castles:
		var castle: Castle = _region.castles[castle_id]
		if castle.team == Castle.Team.ENEMY and castle.has_garrison():
			result.append({"id": castle_id, "castle": castle})
	return result


func _try_defend(enemy_castles: Array[Dictionary]) -> bool:
	# Check if any player unit is near an enemy castle
	for ec in enemy_castles:
		var castle: Castle = ec.castle
		for unit in _region.player_units:
			if not is_instance_valid(unit):
				continue
			if unit.current_state == MapGeneral.State.IN_BATTLE:
				continue
			var dist: float = unit.global_position.distance_to(castle.position)
			if dist < THREAT_RADIUS:
				# Deploy a defender — patrol near castle (no specific target)
				_deploy_from_castle(ec.id, ec.castle, "")
				return true
	return false


func _try_attack(enemy_castles: Array[Dictionary]) -> bool:
	# Find the most vulnerable player castle
	var target_id := ""
	var best_value := 0.0

	for castle_id in _region.castles:
		var castle: Castle = _region.castles[castle_id]
		if castle.team != Castle.Team.PLAYER:
			continue
		var garrison_size: int = castle.garrison.size()
		var value: float = 10.0 / maxf(1.0, float(garrison_size + 1))
		if garrison_size == 0:
			value += 5.0
		if value > best_value:
			best_value = value
			target_id = castle_id

	if target_id == "":
		return false

	# Deploy from the nearest enemy castle
	var target_pos: Vector2 = _region.CASTLE_POSITIONS[target_id]
	var nearest_ec: Dictionary = {}
	var nearest_dist := INF

	for ec in enemy_castles:
		var dist: float = ec.castle.position.distance_to(target_pos)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest_ec = ec

	if nearest_ec.is_empty():
		return false

	_deploy_from_castle(nearest_ec.id, nearest_ec.castle, target_id)
	return true


func _try_patrol(enemy_castles: Array[Dictionary]) -> void:
	if enemy_castles.is_empty():
		return
	var ec: Dictionary = enemy_castles[randi() % enemy_castles.size()]
	_deploy_from_castle(ec.id, ec.castle, "")


func _deploy_from_castle(castle_id: String, castle: Castle,
		target_castle_id: String) -> void:
	if not castle.has_garrison():
		return

	var entry: Dictionary = castle.remove_first_defender()
	var gen_data: Dictionary = entry.general
	var egg_data: Dictionary = entry.egg

	# Create unit on map at castle position
	var unit: MapGeneral = _region._create_map_unit(gen_data, egg_data, 1, castle.position)

	# Set target on the tactical brain blackboard
	if target_castle_id != "":
		_set_brain_target(unit, target_castle_id)
		var target_pos: Vector2 = _region.CASTLE_POSITIONS[target_castle_id]
		unit.set_move_path([target_pos])

	var gen_name: String = gen_data.get("name_ja", "敵将")
	_region._update_info("敵将 " + gen_name + " が出撃!")
	print("[STRATEGY_AI] Deployed ", gen_data.get("id", ""),
			" from ", castle_id, " target=", target_castle_id)


func _set_brain_target(unit: MapGeneral, target_castle_id: String) -> void:
	# Find the TacticalBrain child and set target in its blackboard
	for child in unit.get_children():
		if child is BeehaveTree:
			child.blackboard.set_value("target_castle_id", target_castle_id)
			return
