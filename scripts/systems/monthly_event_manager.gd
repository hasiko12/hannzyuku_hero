extends Node

## Manages monthly events. Pauses the game at month end and shows a report UI.
## Future: will trigger random events, reinforcements, etc.

signal monthly_report_opened(month: int, year: int)
signal monthly_report_closed()


func _init() -> void:
	# Allow this manager to process while game is paused
	process_mode = Node.PROCESS_MODE_ALWAYS

# Reference to the instantiated UI
var _report_ui: Control = null
var _report_ui_scene: PackedScene = null

# Current month/year when report opened
var _report_month: int = 0
var _report_year: int = 0

# Flag to prevent double-triggering
var _is_showing_report: bool = false


func _ready() -> void:
	# Load the UI scene
	if ResourceLoader.exists("res://scenes/ui/monthly_event_ui.tscn"):
		_report_ui_scene = load("res://scenes/ui/monthly_event_ui.tscn")

	# Connect to calendar signal
	if GameCalendar:
		GameCalendar.month_ended.connect(_on_month_ended)


func _on_month_ended(month: int) -> void:
	if _is_showing_report:
		return

	# Don't show report during battle
	if GameManager.from_world_map or not GameManager.battle_ally_general.is_empty():
		return

	# Only show on world map scene
	var current_scene := get_tree().current_scene
	if current_scene == null or not current_scene.name.contains("RegionMap"):
		return

	_report_month = month
	_report_year = GameCalendar.current_year

	# Small delay to ensure UI is ready
	await get_tree().create_timer(0.1).timeout
	show_monthly_report()


func show_monthly_report() -> void:
	if _is_showing_report:
		return

	_is_showing_report = true

	# Pause game time
	GameCalendar.pause()
	get_tree().paused = true

	# Instantiate and show UI
	if _report_ui_scene:
		_report_ui = _report_ui_scene.instantiate()
		_report_ui.process_mode = Node.PROCESS_MODE_ALWAYS  # Work while paused

		# Find a CanvasLayer to add to, or create one
		var canvas := _get_or_create_canvas()
		canvas.add_child(_report_ui)

		# Initialize UI with current data
		if _report_ui.has_method("initialize"):
			_report_ui.initialize(_report_month, _report_year, _gather_report_data())

		# Connect close signal
		if _report_ui.has_signal("report_closed"):
			_report_ui.report_closed.connect(_on_report_closed)

		monthly_report_opened.emit(_report_month, _report_year)
	else:
		# No UI scene, just resume
		push_warning("MonthlyEventManager: UI scene not found, resuming game")
		_resume_game()


func _gather_report_data() -> Dictionary:
	## Collect current game state for the report
	var data := {}

	# Castle ownership
	var player_castles := 0
	var enemy_castles := 0
	for castle_id in GameManager.world_castle_owners:
		if GameManager.world_castle_owners[castle_id] == 0:
			player_castles += 1
		else:
			enemy_castles += 1
	data["player_castles"] = player_castles
	data["enemy_castles"] = enemy_castles

	# Defeated counts
	data["defeated_enemies"] = GameManager.world_defeated_enemies.size()
	data["defeated_allies"] = GameManager.world_defeated_allies.size()

	# Deployed ally count
	data["deployed_allies"] = GameManager.world_ally_deployed.size()

	return data


func _on_report_closed() -> void:
	_resume_game()


func _resume_game() -> void:
	# Clean up UI
	if _report_ui and is_instance_valid(_report_ui):
		_report_ui.queue_free()
		_report_ui = null

	# Resume game
	get_tree().paused = false
	GameCalendar.resume()

	_is_showing_report = false
	monthly_report_closed.emit()


func _get_or_create_canvas() -> CanvasLayer:
	# Try to find existing UI canvas in current scene
	var root := get_tree().current_scene
	if root:
		var canvas := root.get_node_or_null("UI")
		if canvas is CanvasLayer:
			return canvas

	# Create a new canvas layer for the report
	var new_canvas := CanvasLayer.new()
	new_canvas.name = "MonthlyEventCanvas"
	new_canvas.layer = 100  # Above other UI
	new_canvas.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(new_canvas)
	return new_canvas


## Force close the report (e.g., when leaving the map scene)
func force_close() -> void:
	if _is_showing_report:
		_resume_game()
