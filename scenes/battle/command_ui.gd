class_name CommandUI
extends Control

signal command_selected(command_index: int)

@onready var command_list: VBoxContainer = $Panel/VBoxContainer
@onready var panel: Panel = $Panel

var commands: Array = []
var selected_index: int = 0
var is_active: bool = false


func _ready() -> void:
	hide()


func _process(_delta: float) -> void:
	if not is_active or commands.is_empty():
		return

	if Input.is_action_just_pressed("ui_up"):
		selected_index = (selected_index - 1 + commands.size()) % commands.size()
		_update_selection()
	elif Input.is_action_just_pressed("ui_down"):
		selected_index = (selected_index + 1) % commands.size()
		_update_selection()
	elif Input.is_action_just_pressed("ui_accept"):
		var final_index := clampi(selected_index, 0, commands.size() - 1)
		is_active = false
		hide()
		command_selected.emit(final_index)


func show_commands(cmd_list: Array, title: String = "Command") -> void:
	commands = cmd_list
	selected_index = 0

	# Clear existing buttons
	for child in command_list.get_children():
		child.queue_free()

	# Add title
	var title_label := Label.new()
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 18)
	command_list.add_child(title_label)

	# Add command buttons
	for i in commands.size():
		var btn := Button.new()
		btn.text = commands[i]
		btn.pressed.connect(_on_button_pressed.bind(i))
		command_list.add_child(btn)

	_update_selection()
	show()
	is_active = true


func _update_selection() -> void:
	if commands.is_empty():
		return

	var children := command_list.get_children()
	var btn_index := 0
	for i in children.size():
		if i == 0:  # Skip title label
			continue
		if children[i] is Button:
			var btn: Button = children[i] as Button
			if btn_index < commands.size():
				if btn_index == selected_index:
					btn.text = "> " + commands[btn_index] + " <"
				else:
					btn.text = commands[btn_index]
			btn_index += 1


func _on_button_pressed(index: int) -> void:
	var final_index := clampi(index, 0, commands.size() - 1) if not commands.is_empty() else 0
	selected_index = final_index
	is_active = false
	hide()
	command_selected.emit(final_index)


func hide_commands() -> void:
	is_active = false
	hide()
