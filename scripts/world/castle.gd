class_name Castle
extends Node2D

## A castle on the world map. Displays as a colored rectangle with turrets.
## Supports garrison (general + egg pairs) and team capture.

enum Team { PLAYER, ENEMY }

var castle_name: String = "城"
var team: Team = Team.PLAYER
var garrison: Array[Dictionary] = []  # [{general: Dict, egg: Dict}, ...]

# Optional sprite for castle
var sprite_node: Sprite2D = null


func _ready() -> void:
	_setup_sprite()


func _draw() -> void:
	# Skip procedural castle body if PNG sprite is loaded
	if sprite_node == null:
		var color: Color
		match team:
			Team.PLAYER:
				color = Color(0.2, 0.4, 0.9, 0.9)
			Team.ENEMY:
				color = Color(0.9, 0.2, 0.2, 0.9)

		# Main body
		draw_rect(Rect2(-32, -32, 64, 64), color)
		draw_rect(Rect2(-32, -32, 64, 64), Color.WHITE, false, 2.0)

		# Turrets (top)
		draw_rect(Rect2(-30, -44, 14, 12), color)
		draw_rect(Rect2(-30, -44, 14, 12), Color.WHITE, false, 1.5)
		draw_rect(Rect2(-5, -44, 14, 12), color)
		draw_rect(Rect2(-5, -44, 14, 12), Color.WHITE, false, 1.5)
		draw_rect(Rect2(18, -44, 14, 12), color)
		draw_rect(Rect2(18, -44, 14, 12), Color.WHITE, false, 1.5)

		# Gate
		draw_rect(Rect2(-8, 8, 16, 24), Color(0.15, 0.1, 0.05))

	var font := ThemeDB.fallback_font

	# Garrison count badge (always drawn)
	if not garrison.is_empty():
		var badge_pos := Vector2(28, -38)
		draw_circle(badge_pos, 10.0, Color(0.1, 0.1, 0.1, 0.8))
		draw_arc(badge_pos, 10.0, 0, TAU, 16, Color.WHITE, 1.5)
		if font:
			var count_str := str(garrison.size())
			var text_size := font.get_string_size(count_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			draw_string(font, badge_pos + Vector2(-text_size.x / 2.0, 5),
					count_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

	# Name label (always drawn)
	if font:
		var text_size := font.get_string_size(castle_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_string(font, Vector2(-text_size.x / 2.0, 52), castle_name,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)


func add_to_garrison(general: Dictionary, egg: Dictionary) -> void:
	garrison.append({"general": general, "egg": egg})
	queue_redraw()


func has_garrison() -> bool:
	return not garrison.is_empty()


func get_first_defender() -> Dictionary:
	if garrison.is_empty():
		return {}
	return garrison[0]


func remove_first_defender() -> Dictionary:
	if garrison.is_empty():
		return {}
	var defender: Dictionary = garrison.pop_front()
	queue_redraw()
	return defender


func capture(new_team: Team) -> void:
	team = new_team
	garrison.clear()
	_update_castle_sprite()  # Update sprite when team changes
	queue_redraw()


func _setup_sprite() -> void:
	## Load PNG sprite if available for castle
	var team_int: int = 0 if team == Team.PLAYER else 1
	var texture: Texture2D = SpriteLoader.load_castle_sprite(team_int)
	if texture:
		sprite_node = Sprite2D.new()
		sprite_node.texture = texture
		sprite_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite_node.z_index = -1  # Behind garrison badge and name
		add_child(sprite_node)
		print("[Castle] Loaded sprite for ", castle_name, " team: ", team)
	else:
		print("[Castle] No sprite PNG for ", castle_name, ", using procedural draw")


func _update_castle_sprite() -> void:
	## Update sprite when team changes
	var team_int: int = 0 if team == Team.PLAYER else 1
	if sprite_node:
		var texture: Texture2D = SpriteLoader.load_castle_sprite(team_int)
		if texture:
			sprite_node.texture = texture
