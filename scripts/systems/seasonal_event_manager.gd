extends Node

## Picks a random seasonal event after the monthly report closes,
## shows an EventDialogUI, and applies chosen effects to deployed allies.
## ATK/DEF bonuses are tracked permanently in GameManager.world_ally_event_bonuses.

var _dialog: EventDialogUI = null
var _current_event: Dictionary = {}
var _is_showing: bool = false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	if MonthlyEventManager:
		MonthlyEventManager.monthly_report_closed.connect(_on_monthly_report_closed)


func _on_monthly_report_closed() -> void:
	if _is_showing:
		return

	# Only show on world map scene
	var current_scene := get_tree().current_scene
	if current_scene == null or not current_scene.name.contains("RegionMap"):
		return

	var season_name: String = SeasonManager.get_season_name()
	if not MonthlyEventsData.EVENTS.has(season_name):
		return

	var events: Array = MonthlyEventsData.EVENTS[season_name]
	if events.is_empty():
		return

	var event: Dictionary = events[randi() % events.size()]
	_show_event(season_name, event)


func _show_event(season_name: String, event: Dictionary) -> void:
	_is_showing = true
	_current_event = event

	# Pause game
	GameCalendar.pause()
	get_tree().paused = true

	# Create and show dialog UI
	_dialog = EventDialogUI.new()
	get_tree().current_scene.add_child(_dialog)
	_dialog.show_event(season_name, event)
	_dialog.choice_selected.connect(_on_choice_selected)
	_dialog.closed.connect(_on_dialog_closed)


func _on_choice_selected(choice_index: int) -> void:
	var choice: Dictionary = _current_event.choices[choice_index]
	_apply_choice_effects(choice)
	_dialog.show_result(choice.result_text)


func _on_dialog_closed() -> void:
	if _dialog and is_instance_valid(_dialog):
		_dialog.queue_free()
		_dialog = null

	get_tree().paused = false
	GameCalendar.resume()
	_is_showing = false


# ============================================================
# Effect Application
# ============================================================

func _apply_choice_effects(choice: Dictionary) -> void:
	# Gather effect list — compound or single
	var effect_list: Array = []
	if choice.has("effects"):
		effect_list = choice.effects
	elif choice.has("effect"):
		effect_list = [{"effect": choice.effect, "value": choice.get("value", 0)}]

	# Get deployed ally units from the current scene
	var current_scene := get_tree().current_scene
	var player_units: Array = []
	if current_scene and "player_units" in current_scene:
		player_units = current_scene.player_units

	for fx in effect_list:
		var effect_type: String = fx.effect
		var value: int = fx.value

		match effect_type:
			"troops_all":
				for unit in player_units:
					if is_instance_valid(unit):
						var max_t: int = unit.general_data.get("max_troops", 30)
						var cur: int = unit.general_data.get("current_troops", max_t)
						unit.general_data["current_troops"] = mini(cur + value, max_t)
			"troops_loss_all":
				for unit in player_units:
					if is_instance_valid(unit):
						var cur: int = unit.general_data.get("current_troops", 1)
						unit.general_data["current_troops"] = maxi(cur - value, 1)
			"attack_all":
				_apply_permanent_bonus(player_units, "attack", value)
			"defense_all":
				_apply_permanent_bonus(player_units, "defense", value)
			"heal_all":
				for unit in player_units:
					if is_instance_valid(unit):
						var max_hp: int = unit.general_data.get("hp", 100)
						var cur_hp: int = unit.general_data.get("current_hp", max_hp)
						unit.general_data["current_hp"] = mini(cur_hp + value, max_hp)
			"code_refresh_all":
				# Restore all deployed ally codes to original state
				for unit in player_units:
					if is_instance_valid(unit):
						SummonResolver.restore_code(unit.general_data)
				# Also restore codes in garrison (stored in GameManager)
				for gen_id in GameManager.world_ally_garrisons:
					var gen_data := RandomBattleSetup.get_general_by_id(gen_id)
					SummonResolver.restore_code(gen_data)
					# Update persistent storage if needed
					if GameManager.world_ally_stats.has(gen_id):
						GameManager.world_ally_stats[gen_id]["code_type"] = gen_data.get("code_type", "beta")
						GameManager.world_ally_stats[gen_id]["code_uses"] = gen_data.get("code_uses", 3)
			"nothing":
				pass

	# Sync current HP/troops to world_ally_stats for persistence
	for unit in player_units:
		if is_instance_valid(unit):
			var gen_id: String = unit.general_data.get("id", "")
			if gen_id == "":
				continue
			var max_hp: int = unit.general_data.get("hp", 100)
			var max_t: int = unit.general_data.get("max_troops", 30)
			GameManager.world_ally_stats[gen_id] = {
				"hp": unit.general_data.get("current_hp", max_hp),
				"current_troops": unit.general_data.get("current_troops", max_t),
			}


func _apply_permanent_bonus(player_units: Array, stat_key: String, value: int) -> void:
	## Adds a permanent bonus to a stat for all deployed allies.
	## Updates both the live general_data and GameManager.world_ally_event_bonuses.
	for unit in player_units:
		if is_instance_valid(unit):
			var gen_id: String = unit.general_data.get("id", "")
			# Update live stat immediately
			var current: int = unit.general_data.get(stat_key, 0)
			unit.general_data[stat_key] = maxi(current + value, 1)
			# Store as cumulative permanent bonus
			if gen_id != "":
				if not GameManager.world_ally_event_bonuses.has(gen_id):
					GameManager.world_ally_event_bonuses[gen_id] = {}
				var bonuses: Dictionary = GameManager.world_ally_event_bonuses[gen_id]
				bonuses[stat_key] = bonuses.get(stat_key, 0) + value
