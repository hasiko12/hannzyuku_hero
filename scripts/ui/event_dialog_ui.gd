class_name EventDialogUI
extends CanvasLayer

## Full-screen event dialog that covers the map view.
## Uses Godot built-in StyleBoxFlat for SFC-style visuals.

signal choice_selected(choice_index: int)
signal closed()

const SEASON_ACCENT := {
	"春": Color(0.95, 0.65, 0.75),
	"夏": Color(0.35, 0.8, 0.45),
	"秋": Color(0.9, 0.55, 0.2),
	"冬": Color(0.55, 0.72, 0.92),
}

const SEASON_BG := {
	"春": Color(0.12, 0.06, 0.09),
	"夏": Color(0.04, 0.1, 0.06),
	"秋": Color(0.1, 0.06, 0.03),
	"冬": Color(0.05, 0.07, 0.13),
}

var _main_panel: Panel = null


func _init() -> void:
	layer = 101
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "EventDialogUI"


func show_event(season_name: String, event: Dictionary) -> void:
	var accent: Color = SEASON_ACCENT.get(season_name, Color(0.7, 0.7, 0.7))
	var bg_tint: Color = SEASON_BG.get(season_name, Color(0.05, 0.05, 0.1))

	# === Full-screen background (covers the map) ===
	var bg := ColorRect.new()
	bg.color = Color(bg_tint.r, bg_tint.g, bg_tint.b, 0.97)
	bg.position = Vector2.ZERO
	bg.size = Vector2(1280, 720)
	bg.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(bg)

	# === Season accent lines (top / bottom) ===
	var top_line := ColorRect.new()
	top_line.color = Color(accent.r, accent.g, accent.b, 0.25)
	top_line.position = Vector2(0, 0)
	top_line.size = Vector2(1280, 4)
	add_child(top_line)

	var bottom_line := ColorRect.new()
	bottom_line.color = Color(accent.r, accent.g, accent.b, 0.25)
	bottom_line.position = Vector2(0, 716)
	bottom_line.size = Vector2(1280, 4)
	add_child(bottom_line)

	# === Outer decorative frame ===
	var frame := Panel.new()
	frame.position = Vector2(60, 40)
	frame.size = Vector2(1160, 640)
	frame.process_mode = Node.PROCESS_MODE_ALWAYS
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0, 0, 0, 0)
	frame_style.border_color = Color(accent.r, accent.g, accent.b, 0.25)
	frame_style.set_border_width_all(1)
	frame_style.set_corner_radius_all(4)
	frame.add_theme_stylebox_override("panel", frame_style)
	add_child(frame)

	# === Main panel ===
	_main_panel = Panel.new()
	_main_panel.position = Vector2(340, 110)
	_main_panel.size = Vector2(600, 500)
	_main_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.06, 0.06, 0.15, 0.96)
	panel_style.border_color = Color(0.75, 0.6, 0.2)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(8)
	_main_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_main_panel)

	# === Header bar (season-colored gradient) ===
	var header := Panel.new()
	header.position = Vector2(3, 3)
	header.size = Vector2(594, 52)
	var h_style := StyleBoxFlat.new()
	h_style.bg_color = Color(accent.r * 0.25, accent.g * 0.25, accent.b * 0.25, 0.7)
	h_style.set_corner_radius_all(6)
	h_style.corner_radius_bottom_left = 0
	h_style.corner_radius_bottom_right = 0
	header.add_theme_stylebox_override("panel", h_style)
	_main_panel.add_child(header)

	# === Title ===
	var title := Label.new()
	title.text = "【" + season_name + "】" + event.title
	title.position = Vector2(20, 10)
	title.size = Vector2(560, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	_main_panel.add_child(title)

	# === Separator ===
	var sep := ColorRect.new()
	sep.color = Color(0.75, 0.6, 0.2, 0.4)
	sep.position = Vector2(30, 60)
	sep.size = Vector2(540, 2)
	_main_panel.add_child(sep)

	# === Description ===
	var desc := RichTextLabel.new()
	desc.text = event.description
	desc.position = Vector2(35, 74)
	desc.size = Vector2(530, 90)
	desc.bbcode_enabled = false
	desc.scroll_active = false
	desc.add_theme_font_size_override("normal_font_size", 17)
	desc.add_theme_color_override("default_color", Color(0.9, 0.9, 0.9))
	_main_panel.add_child(desc)

	# === Choices ===
	var choices: Array = event.choices
	for i in choices.size():
		var choice: Dictionary = choices[i]
		var y: float = 185.0 + i * 95.0
		_create_choice_row(choice, i, y, accent)

	# === Footer hint ===
	var hint := Label.new()
	hint.text = "-- 選択肢を選んでください --"
	hint.position = Vector2(20, 465)
	hint.size = Vector2(560, 25)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.45, 0.45, 0.55))
	_main_panel.add_child(hint)


func _create_choice_row(choice: Dictionary, index: int, y: float, accent: Color) -> void:
	# --- Button (full-width, styled for SFC menu feel) ---
	var btn := Button.new()
	btn.text = "  >  " + choice.label
	btn.position = Vector2(30, y)
	btn.custom_minimum_size = Vector2(540, 65)
	btn.size = Vector2(540, 65)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.process_mode = Node.PROCESS_MODE_ALWAYS
	btn.add_theme_font_size_override("font_size", 19)
	btn.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))

	# Normal
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.1, 0.1, 0.22, 0.85)
	normal.border_color = Color(0.35, 0.35, 0.55)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	normal.set_content_margin(SIDE_LEFT, 8)
	btn.add_theme_stylebox_override("normal", normal)

	# Hover
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.14, 0.14, 0.32, 0.95)
	hover.border_color = Color(accent.r, accent.g, accent.b, 0.8)
	hover.set_border_width_all(2)
	hover.set_corner_radius_all(6)
	hover.set_content_margin(SIDE_LEFT, 8)
	btn.add_theme_stylebox_override("hover", hover)

	# Pressed
	var pressed_style := StyleBoxFlat.new()
	pressed_style.bg_color = Color(0.18, 0.18, 0.38, 1.0)
	pressed_style.border_color = Color(1.0, 0.85, 0.3)
	pressed_style.set_border_width_all(2)
	pressed_style.set_corner_radius_all(6)
	pressed_style.set_content_margin(SIDE_LEFT, 8)
	btn.add_theme_stylebox_override("pressed", pressed_style)

	# Focus (match hover for keyboard nav)
	btn.add_theme_stylebox_override("focus", hover.duplicate())

	btn.pressed.connect(func(): choice_selected.emit(index))
	_main_panel.add_child(btn)

	# --- Effect description (overlaid right side, passes through clicks) ---
	var effect_lbl := Label.new()
	effect_lbl.text = "[" + choice.description + "]"
	effect_lbl.position = Vector2(350, y + 20)
	effect_lbl.size = Vector2(210, 25)
	effect_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	effect_lbl.add_theme_font_size_override("font_size", 15)
	effect_lbl.add_theme_color_override("font_color", Color(0.6, 0.82, 1.0))
	effect_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_panel.add_child(effect_lbl)


func show_result(result_text: String) -> void:
	# Clear main panel children
	for child in _main_panel.get_children():
		child.queue_free()

	# Result title
	var title := Label.new()
	title.text = "══  結  果  ══"
	title.position = Vector2(20, 80)
	title.size = Vector2(560, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	_main_panel.add_child(title)

	# Separator
	var sep := ColorRect.new()
	sep.color = Color(0.75, 0.6, 0.2, 0.4)
	sep.position = Vector2(60, 130)
	sep.size = Vector2(480, 2)
	_main_panel.add_child(sep)

	# Result text
	var result := RichTextLabel.new()
	result.text = result_text
	result.position = Vector2(50, 155)
	result.size = Vector2(500, 160)
	result.bbcode_enabled = false
	result.scroll_active = false
	result.add_theme_font_size_override("normal_font_size", 19)
	result.add_theme_color_override("default_color", Color(0.92, 0.95, 1.0))
	_main_panel.add_child(result)

	# Closing hint
	var hint := Label.new()
	hint.text = "..."
	hint.position = Vector2(20, 400)
	hint.size = Vector2(560, 25)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.4, 0.4, 0.5))
	_main_panel.add_child(hint)

	# Auto-close after delay
	await get_tree().create_timer(1.5).timeout
	if is_inside_tree():
		closed.emit()
