class_name MapGeneral
extends Node2D

## A general unit on the world map. Moves along road paths.

enum State { IDLE, MOVING, IN_BATTLE }

var general_data: Dictionary = {}
var egg_data: Dictionary = {}
var current_state: State = State.IDLE
var team: int = 0  # 0=player, 1=enemy
var path: Array[Vector2] = []
var move_speed: float = 80.0
var display_name: String = ""
var home_castle_id: String = ""
var terrain_speed_modifier: float = 1.0
var has_moved: bool = false

# Directional sprite support
var current_direction: String = "down"  # down, up, left, right
var sprite_node: Sprite2D = null
var directional_sprites: Dictionary = {}  # Cache for directional sprites


func _ready() -> void:
	display_name = general_data.get("name_ja", "将軍")
	move_speed = general_data.get("speed", 100.0) * 1.2
	_setup_sprite()


func _process(delta: float) -> void:
	if current_state != State.MOVING:
		return

	if path.is_empty():
		current_state = State.IDLE
		return

	var target := path[0]
	var to_target := target - global_position
	var dist := to_target.length()

	if dist < 5.0:
		global_position = target
		path.remove_at(0)
		if path.is_empty():
			current_state = State.IDLE
		return

	# Update directional sprite based on movement direction
	_update_direction_sprite(to_target.normalized())

	global_position += to_target.normalized() * move_speed * terrain_speed_modifier * delta


func _draw() -> void:
	# Body circle
	var body_color: Color
	if team == 0:
		body_color = Color(0.2, 0.6, 1.0)
	else:
		body_color = Color(1.0, 0.3, 0.2)

	draw_circle(Vector2.ZERO, 18.0, body_color)
	draw_arc(Vector2.ZERO, 18.0, 0, TAU, 32, Color.WHITE, 2.0)

	# Inner highlight
	draw_circle(Vector2(-4, -4), 6.0, Color(1, 1, 1, 0.3))

	# Direction indicator when moving
	if current_state == State.MOVING and not path.is_empty():
		var dir := (path[0] - global_position).normalized()
		draw_line(Vector2.ZERO, dir * 24, Color.YELLOW, 2.0)

	# Name label
	var font := ThemeDB.fallback_font
	if font:
		var text_size := font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		draw_string(font, Vector2(-text_size.x / 2.0, 34), display_name,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)

		# Code type label (below name, only for player team)
		if team == 0 and general_data.has("code_type"):
			var code_label: String = SummonResolver.get_code_label_with_uses(general_data)
			var code_display: Dictionary = SummonResolver.get_code_display(general_data.get("code_type", "beta"))
			var code_color: Color = code_display.get("color", Color.WHITE)
			var code_size := font.get_string_size(code_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
			draw_string(font, Vector2(-code_size.x / 2.0, 46), code_label,
					HORIZONTAL_ALIGNMENT_LEFT, -1, 9, code_color)


func set_move_path(new_path: Array[Vector2]) -> void:
	path.clear()
	for p in new_path:
		path.append(p)
	if not path.is_empty():
		current_state = State.MOVING
		has_moved = true
		queue_redraw()


func stop() -> void:
	path.clear()
	current_state = State.IDLE
	queue_redraw()


func _update_direction_sprite(direction: Vector2) -> void:
	## Update sprite based on movement direction
	if not sprite_node or directional_sprites.is_empty():
		return

	# Determine direction string based on vector
	var new_direction: String = current_direction
	if abs(direction.x) > abs(direction.y):
		# Horizontal movement
		if direction.x > 0:
			new_direction = "right"
		else:
			new_direction = "left"
	else:
		# Vertical movement
		if direction.y > 0:
			new_direction = "down"
		else:
			new_direction = "up"

	# Only update if direction changed and sprite exists
	if new_direction != current_direction and directional_sprites.has(new_direction):
		current_direction = new_direction
		sprite_node.texture = directional_sprites[new_direction]


func _setup_sprite() -> void:
	## Load PNG sprite if available for world map generals
	## Try to load directional sprites (up, down, left, right)

	# Get sprite_id and role from general_data
	var sprite_id: String = general_data.get("sprite_id", general_data.get("id", ""))
	var role: String = general_data.get("role", "")
	var role_folder: String = SpriteLoader.get_role_folder(role)

	# Try to load directional sprites
	var directions: Array = ["down", "up", "left", "right"]
	for dir in directions:
		var texture: Texture2D = SpriteLoader.load_character_sprite_directional(sprite_id, role_folder, dir)
		if texture:
			directional_sprites[dir] = texture

	# If no directional sprites, try to load single sprite
	if directional_sprites.is_empty():
		var texture: Texture2D = SpriteLoader.load_character_sprite(sprite_id, role_folder)
		if texture:
			directional_sprites["default"] = texture

	# Create Sprite2D node if we have any sprites
	if not directional_sprites.is_empty():
		sprite_node = Sprite2D.new()
		sprite_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite_node.z_index = 1  # Above the drawn circle
		add_child(sprite_node)

		# Set initial sprite (prefer down, or default)
		if directional_sprites.has("down"):
			sprite_node.texture = directional_sprites["down"]
			current_direction = "down"
		elif directional_sprites.has("default"):
			sprite_node.texture = directional_sprites["default"]

		print("[MapGeneral] Loaded ", directional_sprites.keys().size(), " sprite(s) for ", display_name)
	else:
		# No PNG available, use procedural drawing (existing _draw())
		print("[MapGeneral] No sprite PNG for ", display_name, ", using procedural draw")
