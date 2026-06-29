extends Node

## Manages scene transitions between world map and battle scene.
## Stores battle data and results that persist across scene changes.

# Battle data passed from world map to battle scene
var battle_ally_general: Dictionary = {}
var battle_ally_egg: Dictionary = {}
var battle_enemy_general: Dictionary = {}
var battle_enemy_egg: Dictionary = {}
var from_world_map: bool = false

# Battle result returned to world map
var last_battle_winner: int = -1  # -1=no result, 0=ally won, 1=enemy won
var defeated_enemy_id: String = ""

# Persistent world state (survives scene changes)
var world_defeated_enemies: Array[String] = []
var world_defeated_allies: Array[String] = []
var world_castle_owners: Dictionary = {}  # castle_id -> team (0=player, 1=enemy)
var world_ally_positions: Dictionary = {}  # general_id -> Vector2
var world_ally_deployed: Array[String] = []  # general IDs on map
var world_enemy_positions: Dictionary = {}  # enemy_id -> Vector2
var world_ally_stats: Dictionary = {}  # general_id -> {hp: int, current_troops: int}
var world_ally_event_bonuses: Dictionary = {}  # general_id -> {attack: int, defense: int}
var world_ally_garrisons: Dictionary = {}  # general_id -> castle_id (last garrisoned castle)
var world_egg_levels: Dictionary = {}  # general_id -> int (egg level, starts at 1)

# Battle result stats (set by battle scene before end_battle)
var battle_result_ally_hp: int = -1
var battle_result_ally_troops: int = -1
var battle_result_enemy_hp: int = -1
var battle_result_enemy_troops: int = -1

# Terrain where battle takes place (for battle background)
var battle_terrain: String = "plain"

# Which ally general is fighting (for identifying on return)
var battle_ally_id: String = ""
# Battle context: "field" or "siege"
var battle_context: String = "field"
# For siege battles: which castle is being attacked
var battle_siege_castle_id: String = ""
# For siege battles: who is the attacker (ally attacking enemy castle, or enemy attacking ally castle)
var battle_siege_attacker_team: int = -1  # 0=player attacking, 1=enemy attacking


func has_battle_data() -> bool:
	return not battle_ally_general.is_empty()


func start_battle(ally_gen: Dictionary, ally_egg: Dictionary,
		enemy_gen: Dictionary, enemy_egg: Dictionary,
		ally_id: String = "", context: String = "field") -> void:
	battle_ally_general = ally_gen.duplicate(true)
	battle_ally_egg = ally_egg.duplicate(true)
	battle_enemy_general = enemy_gen.duplicate(true)
	battle_enemy_egg = enemy_egg.duplicate(true)
	defeated_enemy_id = enemy_gen.get("id", "")
	battle_ally_id = ally_id
	battle_context = context
	from_world_map = true
	GameCalendar.pause()
	get_tree().change_scene_to_file("res://scenes/battle/battle_scene.tscn")


func end_battle(winner: int) -> void:
	last_battle_winner = winner
	# 0 = ally won (General.TEAM_ALLY)
	if winner == 0 and defeated_enemy_id != "":
		world_defeated_enemies.append(defeated_enemy_id)
	if winner == 1 and battle_ally_id != "":
		world_defeated_allies.append(battle_ally_id)
	battle_ally_general = {}
	battle_ally_egg = {}
	battle_enemy_general = {}
	battle_enemy_egg = {}
	from_world_map = false
	get_tree().change_scene_to_file("res://scenes/world/region_map.tscn")
	# battle_result_ally_hp/troops are read by region_controller, then cleared there
