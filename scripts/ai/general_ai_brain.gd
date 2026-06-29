class_name GeneralAIBrain
extends Node

## AI brain for controlling a general in battle
## Uses simple state-based decision making

signal ai_wants_mash()
signal ai_wants_egg()
signal ai_command_selected(index: int)

enum AIState { IDLE, NORMAL_BATTLE, EGG_BATTLE }

@export var aggression: float = 0.5  # 0-1, higher = more aggressive
@export var egg_threshold: float = 0.4  # HP % to use egg

var controlled_general: General
var enemy_general: General
var current_state: AIState = AIState.IDLE
var mash_timer: float = 0.0
var decision_timer: float = 0.0
var has_used_egg: bool = false

const MASH_INTERVAL_MIN: float = 0.05
const MASH_INTERVAL_MAX: float = 0.2
const DECISION_INTERVAL: float = 0.5


func initialize(general: General, enemy: General) -> void:
	controlled_general = general
	enemy_general = enemy
	current_state = AIState.NORMAL_BATTLE
	print("[AI] Initialized for ", general.general_name)


func _process(delta: float) -> void:
	if controlled_general == null or controlled_general.is_defeated:
		return

	match current_state:
		AIState.NORMAL_BATTLE:
			_process_normal_battle(delta)
		AIState.EGG_BATTLE:
			_process_egg_battle(delta)


func _process_normal_battle(delta: float) -> void:
	mash_timer -= delta
	decision_timer -= delta

	# Mashing logic - mash faster when charging
	if controlled_general.is_charging() and mash_timer <= 0:
		var mash_speed: float = lerpf(MASH_INTERVAL_MAX, MASH_INTERVAL_MIN, aggression)
		mash_timer = mash_speed + randf() * 0.05
		ai_wants_mash.emit()

	# Decision making - check if should use egg
	if decision_timer <= 0:
		decision_timer = DECISION_INTERVAL
		_make_decision()


func _make_decision() -> void:
	if has_used_egg:
		return

	# Check if HP is low enough to summon egg
	var hp_ratio := float(controlled_general.current_troops) / float(controlled_general.max_troops)
	if hp_ratio < egg_threshold:
		# Random chance based on aggression
		if randf() < aggression:
			has_used_egg = true
			ai_wants_egg.emit()
			print("[AI] Decided to summon egg! HP ratio: ", hp_ratio)


func start_egg_battle(is_defending: bool) -> void:
	current_state = AIState.EGG_BATTLE
	# Wait a moment then make command decision
	await get_tree().create_timer(0.3).timeout
	_select_egg_command(is_defending)


func _process_egg_battle(_delta: float) -> void:
	# Egg battle is turn-based, decisions made via start_egg_battle
	pass


func _select_egg_command(is_defending: bool) -> void:
	var command_index: int = 0

	if is_defending:
		# Defending against enemy monster
		# 0 = Attack, 1 = Heavy Attack, 2 = Summon Egg
		if randf() < aggression * 0.5:
			# Use heavy attack sometimes
			command_index = 1
		else:
			command_index = 0
	else:
		# Controlling our monster
		# Choose skill based on situation
		if randf() < aggression * 0.3:
			# Use powerful skill
			command_index = 2
		elif randf() < 0.5:
			command_index = 1
		else:
			command_index = 0

	print("[AI] Selected command: ", command_index)
	ai_command_selected.emit(command_index)


func end_egg_battle() -> void:
	current_state = AIState.NORMAL_BATTLE


func set_aggression(value: float) -> void:
	aggression = clamp(value, 0.0, 1.0)
