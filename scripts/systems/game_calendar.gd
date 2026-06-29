extends Node

## Manages in-game time. Emits signals on day/month/year transitions.

signal day_passed(day: int, month: int)
signal month_ended(month: int)
signal year_ended(year: int)

@export var seconds_per_day: float = 2.0  # 2 real seconds = 1 in-game day (5x speed)

var current_year: int = 1
var current_month: int = 1
var current_day: int = 1
var day_timer: float = 0.0

var is_paused: bool = false

const DAYS_PER_MONTH: int = 30


func _process(delta: float) -> void:
	if is_paused:
		return

	day_timer += delta
	if day_timer >= seconds_per_day:
		day_timer -= seconds_per_day
		_advance_day()


func _advance_day() -> void:
	current_day += 1
	day_passed.emit(current_day, current_month)

	if current_day > DAYS_PER_MONTH:
		current_day = 1
		_advance_month()


func _advance_month() -> void:
	var ended_month := current_month
	current_month += 1
	month_ended.emit(ended_month)

	if current_month > 12:
		current_month = 1
		current_year += 1
		year_ended.emit(current_year - 1)


func pause() -> void:
	is_paused = true


func resume() -> void:
	is_paused = false


func get_date_string() -> String:
	return "%d年 %d月 %d日" % [current_year, current_month, current_day]
