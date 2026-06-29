class_name MonthlyEventUI
extends Control

## Monthly report UI. Displays at the end of each month.
## Shows current game status and (future) random events.

signal report_closed()

@onready var title_label: Label = $Panel/TitleLabel
@onready var date_label: Label = $Panel/DateLabel
@onready var castle_label: Label = $Panel/StatusContainer/CastleLabel
@onready var enemy_label: Label = $Panel/StatusContainer/EnemyLabel
@onready var ally_label: Label = $Panel/StatusContainer/AllyLabel
@onready var event_label: Label = $Panel/EventContainer/EventLabel
@onready var close_button: Button = $Panel/CloseButton

var _month: int = 0
var _year: int = 0


func _ready() -> void:
	close_button.pressed.connect(_on_close_pressed)

	# Animate entrance
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.3)


func initialize(month: int, year: int, data: Dictionary) -> void:
	_month = month
	_year = year

	# Set title
	title_label.text = "月末報告"

	# Set date
	date_label.text = "%d年 %d月 終了" % [year, month]

	# Castle status
	var player_castles: int = data.get("player_castles", 0)
	var enemy_castles: int = data.get("enemy_castles", 0)
	castle_label.text = "城: 味方 %d / 敵 %d" % [player_castles, enemy_castles]

	# Enemy status
	var defeated_enemies: int = data.get("defeated_enemies", 0)
	enemy_label.text = "撃破した敵将: %d" % defeated_enemies

	# Ally status
	var deployed_allies: int = data.get("deployed_allies", 0)
	var defeated_allies: int = data.get("defeated_allies", 0)
	ally_label.text = "出撃中の味方: %d / 敗北: %d" % [deployed_allies, defeated_allies]

	# Event placeholder (future implementation)
	event_label.text = "（イベントなし）"

	# Play sound effect if available
	if SoundEffects and SoundEffects.has_method("play_ui_open"):
		SoundEffects.play_ui_open()


func _on_close_pressed() -> void:
	# Animate exit
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(_emit_close)


func _emit_close() -> void:
	report_closed.emit()


func _input(event: InputEvent) -> void:
	# Also close on Enter/Space/Escape
	if event is InputEventKey and event.pressed:
		if event.keycode in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
			_on_close_pressed()
			get_viewport().set_input_as_handled()
