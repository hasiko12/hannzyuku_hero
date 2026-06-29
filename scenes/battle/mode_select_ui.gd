class_name ModeSelectUI
extends Control

signal mode_selected(is_auto: bool)
signal battle_setup_selected(setup_type: String, preset_name: String)

enum SetupType { RANDOM, FIXED }

@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/VBoxContainer/TitleLabel
@onready var setup_container: VBoxContainer = $Panel/VBoxContainer/SetupContainer
@onready var control_container: VBoxContainer = $Panel/VBoxContainer/ControlContainer

# Setup buttons
@onready var random_btn: Button = $Panel/VBoxContainer/SetupContainer/RandomButton
@onready var preset_option: OptionButton = $Panel/VBoxContainer/SetupContainer/PresetOption
@onready var fixed_btn: Button = $Panel/VBoxContainer/SetupContainer/FixedButton

# Control buttons
@onready var manual_btn: Button = $Panel/VBoxContainer/ControlContainer/ManualButton
@onready var auto_btn: Button = $Panel/VBoxContainer/ControlContainer/AutoButton

# Info label
@onready var info_label: Label = $Panel/VBoxContainer/InfoLabel

var current_setup: SetupType = SetupType.RANDOM
var selected_preset: String = "tutorial"


func _ready() -> void:
	# Setup buttons
	random_btn.pressed.connect(_on_random_pressed)
	fixed_btn.pressed.connect(_on_fixed_pressed)
	preset_option.item_selected.connect(_on_preset_selected)

	# Control buttons
	manual_btn.pressed.connect(_on_manual_pressed)
	auto_btn.pressed.connect(_on_auto_pressed)

	# Populate preset options
	_populate_presets()

	# Initial state
	control_container.hide()
	_update_info()


func _populate_presets() -> void:
	preset_option.clear()
	var presets := RandomBattleSetup.get_preset_list()
	for i in range(presets.size()):
		var preset_name: String = presets[i]
		var info: Dictionary = RandomBattleSetup.get_preset_info(preset_name)
		preset_option.add_item(info.get("name_ja", preset_name), i)
		preset_option.set_item_metadata(i, preset_name)

	if presets.size() > 0:
		selected_preset = presets[0]


func show_selection() -> void:
	title_label.text = "Battle Setup"
	setup_container.show()
	control_container.hide()
	_update_info()
	show()


func _on_random_pressed() -> void:
	current_setup = SetupType.RANDOM
	battle_setup_selected.emit("random", "")
	_show_control_selection()


func _on_fixed_pressed() -> void:
	current_setup = SetupType.FIXED
	battle_setup_selected.emit("fixed", selected_preset)
	_show_control_selection()


func _on_preset_selected(index: int) -> void:
	selected_preset = preset_option.get_item_metadata(index)
	_update_info()


func _show_control_selection() -> void:
	title_label.text = "Control Mode"
	setup_container.hide()
	control_container.show()
	_update_control_info()


func _update_info() -> void:
	if info_label == null:
		return

	var info_text := "Random: Enemy is randomly selected\n"
	info_text += "Fixed: Select a preset matchup\n\n"

	if selected_preset != "":
		var info: Dictionary = RandomBattleSetup.get_preset_info(selected_preset)
		if not info.is_empty():
			var ally := RandomBattleSetup.get_general_by_id(info.get("ally_id", ""))
			var enemy := RandomBattleSetup.get_general_by_id(info.get("enemy_id", ""))
			info_text += "Preset: " + info.get("name_ja", "") + "\n"
			info_text += ally.get("name_ja", "?") + " vs " + enemy.get("name_ja", "?")

	info_label.text = info_text


func _update_control_info() -> void:
	if info_label == null:
		return

	var setup_text := "Random" if current_setup == SetupType.RANDOM else selected_preset
	info_label.text = "Setup: " + setup_text + "\n\nManual: You control\nAuto: AI controls both"


func _on_manual_pressed() -> void:
	hide()
	mode_selected.emit(false)


func _on_auto_pressed() -> void:
	hide()
	mode_selected.emit(true)
