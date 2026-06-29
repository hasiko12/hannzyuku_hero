extends Node2D

## World map controller — Region 1: Pacifica.
## TileMapLayer-based map with 5 castles, Code of Planet content.
## Manages castles, roads, units, and map-to-battle transitions.

# ============================================================
# Tile Constants
# ============================================================

const TILE_SIZE := 16
const MAP_W := 80   # tiles (80 × 16 = 1280 px)
const MAP_H := 45   # tiles (45 × 16 = 720 px)

const T_ROAD     := Vector2i(0, 0)
const T_PLAIN    := Vector2i(1, 0)
const T_MOUNTAIN := Vector2i(2, 0)
const T_WATER    := Vector2i(3, 0)
const T_NEON     := Vector2i(4, 0)
const T_SHRINE   := Vector2i(5, 0)
const T_BRIDGE   := Vector2i(6, 0)

# ============================================================
# Road Network
# ============================================================

const CASTLE_POSITIONS := {
	"player_castle_1": Vector2(200, 560),
	"player_castle_2": Vector2(1060, 560),
	"enemy_castle_1":  Vector2(200, 150),
	"enemy_castle_2":  Vector2(1060, 150),
	"enemy_castle_3":  Vector2(640, 120),
}

const WAYPOINTS := {
	"player_castle_1": Vector2(200, 560),
	"player_castle_2": Vector2(1060, 560),
	"enemy_castle_1":  Vector2(200, 150),
	"enemy_castle_2":  Vector2(1060, 150),
	"enemy_castle_3":  Vector2(640, 120),
	"bridge_s": Vector2(640, 430),
	"bridge_n": Vector2(640, 290),
}

const ROAD_EDGES := [
	["player_castle_1", "bridge_s"],
	["bridge_s", "player_castle_2"],
	["player_castle_1", "enemy_castle_1"],
	["player_castle_2", "enemy_castle_2"],
	["enemy_castle_1", "bridge_n"],
	["bridge_n", "enemy_castle_2"],
	["enemy_castle_1", "enemy_castle_3"],
	["enemy_castle_3", "enemy_castle_2"],
	["bridge_s", "bridge_n"],
]

# Castle display names: {castle_id: {0: player_name, 1: enemy_name}}
const CASTLE_NAMES := {
	"player_castle_1": {0: "自城1", 1: "敵城1"},
	"player_castle_2": {0: "自城2", 1: "敵城2"},
	"enemy_castle_1":  {0: "自城3", 1: "敵城1"},
	"enemy_castle_2":  {0: "自城4", 1: "敵城2"},
	"enemy_castle_3":  {0: "自城5", 1: "本拠地"},
}

# Enemy general definitions (fixed parameters — deployed immediately)
const ENEMY_DEFINITIONS := [
	{"id": "off_haguruma", "egg": "normal_egg", "start_wp": "enemy_castle_1"},
	{"id": "off_yakihara", "egg": "dark_egg", "start_wp": "enemy_castle_2"},
	{"id": "off_neongeisha", "egg": "gold_egg", "start_wp": "bridge_n"},
]

# Enemy garrison definitions (start inside castles, deployed by StrategyAI)
const ENEMY_GARRISON_DEFINITIONS := [
	{"id": "boss_zenkai", "egg": "fire_egg", "castle": "enemy_castle_3"},
]

# Ally general definitions
const ALLY_DEFINITIONS := [
	{"id": "rio", "egg": "gold_egg", "home_castle": "player_castle_1", "deployed": true},
	{"id": "off_kirisame", "egg": "ice_egg", "home_castle": "player_castle_1", "deployed": false},
]

const CASTLE_CAPTURE_RADIUS := 50.0
const UNIT_COLLISION_RADIUS := 35.0
const UNIT_SELECT_RADIUS := 30.0

# Terrain speed multipliers (higher = faster)
const TERRAIN_SPEED := {
	"road": 1.3,
	"plain": 1.0,
	"mountain": 0.5,
	"water": 0.3,
	"neon": 1.1,
	"shrine": 1.0,
	"bridge": 1.0,
}

# ============================================================
# State
# ============================================================

var adjacency: Dictionary = {}
var castles: Dictionary = {}
var map_units: Array = []  # all units on map (both teams)
var player_units: Array = []  # deployed ally MapGenerals
var selected_units: Array = []  # currently selected ally MapGenerals
var game_over: bool = false

# TileMapLayer terrain reference
var _terrain_layer: TileMapLayer = null

# UI
var info_label: Label = null
var instruction_label: Label = null
var garrison_panel: Panel = null
var garrison_container: VBoxContainer = null
var garrison_castle_id: String = ""  # which castle's garrison panel is open
var date_label: Label = null

# First load flag
var _is_first_load: bool = true

# Map BGM
var _bgm_player: AudioStreamPlayer = null

# Tactical brain scene for enemy units
var _tactical_brain_scene: PackedScene = null

# Strategy AI node
var _strategy_ai: Node = null


func _ready() -> void:
	_create_tilemap()
	_build_graph()
	_create_castles()
	_create_ui()
	_load_tactical_brain()

	# Handle returning from battle
	if GameManager.last_battle_winner >= 0:
		_is_first_load = false
		_restore_castle_owners()
		_deploy_allies()
		_deploy_enemies()
		_init_enemy_garrisons()
		_handle_battle_result()
	else:
		# First load or fresh start
		if not GameManager.world_castle_owners.is_empty():
			_is_first_load = false
		_init_castle_owners()
		_restore_castle_owners()
		_deploy_allies()
		_deploy_enemies()
		_init_enemy_garrisons()
		_update_info("ワールドマップ - ユニットをクリックで選択")

	_update_enemy_count()
	_setup_bgm()
	_setup_calendar()
	_setup_strategy_ai()

	# Resume calendar (paused during battle or events)
	GameCalendar.resume()


# ============================================================
# Terrain System (TileMapLayer-based)
# ============================================================

func get_terrain_at(pos: Vector2) -> String:
	if _terrain_layer == null:
		return "plain"
	var tile_coords := Vector2i(int(pos.x / TILE_SIZE), int(pos.y / TILE_SIZE))
	var tile_data := _terrain_layer.get_cell_tile_data(tile_coords)
	if tile_data == null:
		return "plain"
	return tile_data.get_custom_data("terrain_type")


func get_terrain_speed_modifier(pos: Vector2) -> float:
	var terrain := get_terrain_at(pos)
	return TERRAIN_SPEED.get(terrain, 1.0)


func _update_terrain_modifiers() -> void:
	for unit in map_units:
		if is_instance_valid(unit):
			unit.terrain_speed_modifier = get_terrain_speed_modifier(unit.global_position)


# ============================================================
# TileMapLayer Creation
# ============================================================

func _create_tilemap() -> void:
	var img := _create_tileset_image()
	var tileset := _create_tileset_resource(img)

	# Generate terrain grid
	var grid := []
	grid.resize(MAP_W)
	for x in MAP_W:
		grid[x] = []
		grid[x].resize(MAP_H)
		for y in MAP_H:
			grid[x][y] = _classify_tile(x, y)

	# Overlay road tiles
	_paint_road_tiles(grid)

	# Create and populate TileMapLayer
	_terrain_layer = TileMapLayer.new()
	_terrain_layer.name = "TerrainLayer"
	_terrain_layer.tile_set = tileset
	_terrain_layer.z_index = -1
	add_child(_terrain_layer)
	for x in MAP_W:
		for y in MAP_H:
			_terrain_layer.set_cell(Vector2i(x, y), 0, grid[x][y])

	_update_season_tint()


func _create_tileset_image() -> Image:
	# Try to load shared tileset PNG (7 columns × N rows, each 16×16px)
	var region_id: String = GameManager.current_region if "current_region" in GameManager else "r1_pacifica"
	var tileset_tex: Texture2D = SpriteLoader.load_tileset_image()
	if tileset_tex:
		var full_img: Image = tileset_tex.get_image()
		var row: int = SpriteLoader.get_tileset_row(region_id)
		var row_y: int = row * TILE_SIZE
		# Check image has enough rows
		if row_y + TILE_SIZE <= full_img.get_height():
			var strip := Image.create(7 * TILE_SIZE, TILE_SIZE, false, full_img.get_format())
			strip.blit_rect(full_img, Rect2i(0, row_y, 7 * TILE_SIZE, TILE_SIZE), Vector2i.ZERO)
			print("[RegionController] Loaded tileset row ", row, " for ", region_id)
			return strip
		else:
			print("[RegionController] Tileset has no row ", row, " for ", region_id, ", falling back to row 0")
			var strip := Image.create(7 * TILE_SIZE, TILE_SIZE, false, full_img.get_format())
			strip.blit_rect(full_img, Rect2i(0, 0, 7 * TILE_SIZE, TILE_SIZE), Vector2i.ZERO)
			return strip

	# Fallback: procedural generation
	print("[RegionController] Tileset PNG not found, using procedural generation")
	return _create_procedural_tileset_image()


func _create_procedural_tileset_image() -> Image:
	var tile_colors := {
		0: Color("6B7280"),  # road grey
		1: Color("166534"),  # plain dark green
		2: Color("9CA3AF"),  # mountain grey
		3: Color("3B82F6"),  # water blue
		4: Color("EC4899"),  # neon pink
		5: Color("DC2626"),  # shrine red
		6: Color("92400E"),  # bridge brown
	}
	var w := 7 * TILE_SIZE
	var img := Image.create(w, TILE_SIZE, false, Image.FORMAT_RGBA8)
	for ti in 7:
		var c: Color = tile_colors[ti]
		var xo := ti * TILE_SIZE
		for px in TILE_SIZE:
			for py in TILE_SIZE:
				img.set_pixel(xo + px, py, c)
		match ti:
			0:  # Road — dashed centre line
				for px in range(2, 14, 4):
					img.set_pixel(xo + px, 8, c.lightened(0.3))
					img.set_pixel(xo + px + 1, 8, c.lightened(0.3))
			1:  # Plain — grass tufts
				for p in [Vector2i(4, 9), Vector2i(4, 10), Vector2i(11, 11), Vector2i(11, 12)]:
					img.set_pixel(xo + p.x, p.y, c.lightened(0.25))
			2:  # Mountain — peak + snow cap
				for i in range(5):
					img.set_pixel(xo + 8 - i, 4 + i, c.darkened(0.25))
					img.set_pixel(xo + 8 + i, 4 + i, c.darkened(0.25))
				img.set_pixel(xo + 8, 3, Color.WHITE)
			3:  # Water — wave
				for px in range(2, 14, 3):
					img.set_pixel(xo + px, 7, c.lightened(0.3))
					img.set_pixel(xo + px + 1, 8, c.lightened(0.3))
			4:  # Neon — glow dots
				img.set_pixel(xo + 4, 4, Color("FF69B4"))
				img.set_pixel(xo + 12, 12, Color("00FFFF"))
				img.set_pixel(xo + 8, 8, Color("FFFF00"))
			5:  # Shrine — torii gate
				for py in range(4, 12):
					img.set_pixel(xo + 5, py, Color("FFD700"))
					img.set_pixel(xo + 11, py, Color("FFD700"))
				for px in range(4, 13):
					img.set_pixel(xo + px, 4, Color("FFD700"))
					img.set_pixel(xo + px, 6, Color("FFD700"))
			6:  # Bridge — planks
				for py in range(0, TILE_SIZE, 4):
					for px in TILE_SIZE:
						img.set_pixel(xo + px, py, c.lightened(0.25))
	return img


func _create_tileset_resource(img: Image) -> TileSet:
	var tile_meta := {
		0: {"move_cost": 1.0,  "terrain_type": "road",     "element_bonus": ""},
		1: {"move_cost": 1.5,  "terrain_type": "plain",    "element_bonus": ""},
		2: {"move_cost": 3.0,  "terrain_type": "mountain", "element_bonus": ""},
		3: {"move_cost": 99.0, "terrain_type": "water",    "element_bonus": ""},
		4: {"move_cost": 1.0,  "terrain_type": "neon",     "element_bonus": "tech"},
		5: {"move_cost": 1.0,  "terrain_type": "shrine",   "element_bonus": "wind"},
		6: {"move_cost": 1.0,  "terrain_type": "bridge",   "element_bonus": ""},
	}
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "move_cost")
	ts.set_custom_data_layer_type(0, TYPE_FLOAT)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(1, "terrain_type")
	ts.set_custom_data_layer_type(1, TYPE_STRING)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(2, "element_bonus")
	ts.set_custom_data_layer_type(2, TYPE_STRING)
	var tex := ImageTexture.create_from_image(img)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = tex
	atlas.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	ts.add_source(atlas, 0)
	for ti in 7:
		var coords := Vector2i(ti, 0)
		atlas.create_tile(coords)
		var td := atlas.get_tile_data(coords, 0)
		var d: Dictionary = tile_meta[ti]
		td.set_custom_data("move_cost", d.move_cost)
		td.set_custom_data("terrain_type", d.terrain_type)
		td.set_custom_data("element_bonus", d.element_bonus)
	return ts


func _classify_tile(x: int, y: int) -> Vector2i:
	# River — horizontal at y=22,23 (gap at edges for flank roads)
	if (y == 22 or y == 23) and x >= 8 and x <= 72:
		return T_WATER
	# Coast — bottom edge
	if y >= 43:
		return T_WATER
	# Mountains — left cluster
	if x >= 28 and x <= 35 and y >= 11 and y <= 16:
		return T_MOUNTAIN
	# Mountains — centre cluster
	if x >= 38 and x <= 45 and y >= 10 and y <= 15:
		return T_MOUNTAIN
	# Mountains — right cluster
	if x >= 48 and x <= 53 and y >= 12 and y <= 17:
		return T_MOUNTAIN
	# Neon district — player side south
	if x >= 3 and x <= 15 and y >= 30 and y <= 38:
		return T_NEON
	# Shrine area
	if x >= 35 and x <= 37 and y >= 27 and y <= 29:
		return T_SHRINE
	return T_PLAIN


func _paint_road_tiles(grid: Array) -> void:
	var road_set := {}
	for edge in ROAD_EDGES:
		var a_pos: Vector2 = WAYPOINTS[edge[0]]
		var b_pos: Vector2 = WAYPOINTS[edge[1]]
		var a := Vector2i(int(a_pos.x / TILE_SIZE), int(a_pos.y / TILE_SIZE))
		var b := Vector2i(int(b_pos.x / TILE_SIZE), int(b_pos.y / TILE_SIZE))
		_bresenham(a, b, road_set)
	for cell in road_set:
		if cell.x < 0 or cell.x >= MAP_W or cell.y < 0 or cell.y >= MAP_H:
			continue
		if grid[cell.x][cell.y] == T_WATER:
			grid[cell.x][cell.y] = T_BRIDGE
		elif grid[cell.x][cell.y] != T_MOUNTAIN:
			grid[cell.x][cell.y] = T_ROAD


func _bresenham(from: Vector2i, to: Vector2i, out: Dictionary) -> void:
	var dx := absi(to.x - from.x)
	var dy := absi(to.y - from.y)
	var sx := 1 if from.x < to.x else -1
	var sy := 1 if from.y < to.y else -1
	var err := dx - dy
	var cx := from.x
	var cy := from.y
	while true:
		out[Vector2i(cx, cy)] = true
		if cx == to.x and cy == to.y:
			break
		var e2 := 2 * err
		if e2 > -dy:
			err -= dy
			cx += sx
		if e2 < dx:
			err += dx
			cy += sy


func _update_season_tint() -> void:
	if _terrain_layer == null or SeasonManager == null:
		return
	var season: int = SeasonManager.current_season
	match season:
		SeasonManager.Season.SPRING:
			_terrain_layer.modulate = Color(1.1, 0.95, 0.95)
		SeasonManager.Season.SUMMER:
			_terrain_layer.modulate = Color(0.95, 1.1, 0.9)
		SeasonManager.Season.AUTUMN:
			_terrain_layer.modulate = Color(1.1, 1.0, 0.85)
		SeasonManager.Season.WINTER:
			_terrain_layer.modulate = Color(0.85, 0.9, 1.1)
		_:
			_terrain_layer.modulate = Color.WHITE


# ============================================================
# Setup
# ============================================================

func _build_graph() -> void:
	for wp_id in WAYPOINTS:
		adjacency[wp_id] = []
	for edge in ROAD_EDGES:
		adjacency[edge[0]].append(edge[1])
		adjacency[edge[1]].append(edge[0])


func _init_castle_owners() -> void:
	# Only initialize if not already set
	if GameManager.world_castle_owners.is_empty():
		GameManager.world_castle_owners = {
			"player_castle_1": 0,
			"player_castle_2": 0,
			"enemy_castle_1": 1,
			"enemy_castle_2": 1,
			"enemy_castle_3": 1,
		}


func _restore_castle_owners() -> void:
	for castle_id in castles:
		var owner_team: int = GameManager.world_castle_owners.get(castle_id, 0)
		var castle: Castle = castles[castle_id]
		if owner_team == 0:
			castle.team = Castle.Team.PLAYER
		else:
			castle.team = Castle.Team.ENEMY
		castle.queue_redraw()


func _create_castles() -> void:
	for castle_id in CASTLE_POSITIONS:
		var castle := Castle.new()
		castle.position = CASTLE_POSITIONS[castle_id]

		if castle_id.begins_with("player"):
			castle.team = Castle.Team.PLAYER
		else:
			castle.team = Castle.Team.ENEMY

		var team_idx: int = 0 if castle.team == Castle.Team.PLAYER else 1
		castle.castle_name = CASTLE_NAMES[castle_id][team_idx]

		add_child(castle)
		castles[castle_id] = castle


func _create_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "UI"
	add_child(canvas)

	# Info label (top-left)
	info_label = Label.new()
	info_label.position = Vector2(20, 16)
	info_label.add_theme_font_size_override("font_size", 18)
	info_label.add_theme_color_override("font_color", Color.WHITE)
	canvas.add_child(info_label)

	# Instructions (bottom)
	instruction_label = Label.new()
	instruction_label.position = Vector2(20, 688)
	instruction_label.text = "左クリック: ユニット選択(複数可)/移動 / 右クリック: 全選択解除"
	instruction_label.add_theme_font_size_override("font_size", 13)
	instruction_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	canvas.add_child(instruction_label)

	# Date label (top-center)
	date_label = Label.new()
	date_label.name = "DateLabel"
	date_label.position = Vector2(500, 16)
	date_label.size = Vector2(280, 30)
	date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	date_label.add_theme_font_size_override("font_size", 16)
	date_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.6))
	var _season_suffix := ""
	if SeasonManager:
		_season_suffix = " 【" + SeasonManager.get_season_name() + "】"
	date_label.text = GameCalendar.get_date_string() + _season_suffix
	canvas.add_child(date_label)

	# Enemy count
	var enemy_count_label := Label.new()
	enemy_count_label.name = "EnemyCount"
	enemy_count_label.position = Vector2(1050, 16)
	enemy_count_label.add_theme_font_size_override("font_size", 16)
	enemy_count_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.5))
	canvas.add_child(enemy_count_label)

	# Garrison panel (hidden by default)
	_create_garrison_panel(canvas)


func _create_garrison_panel(canvas: CanvasLayer) -> void:
	garrison_panel = Panel.new()
	garrison_panel.name = "GarrisonPanel"
	garrison_panel.position = Vector2(440, 200)
	garrison_panel.size = Vector2(400, 320)
	garrison_panel.visible = false

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.2, 0.92)
	style.border_color = Color(0.5, 0.5, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	garrison_panel.add_theme_stylebox_override("panel", style)

	# Title label
	var title := Label.new()
	title.name = "Title"
	title.position = Vector2(16, 10)
	title.text = "駐屯部隊"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color.WHITE)
	garrison_panel.add_child(title)

	# Close button
	var close_btn := Button.new()
	close_btn.name = "CloseBtn"
	close_btn.text = "✕"
	close_btn.position = Vector2(360, 8)
	close_btn.size = Vector2(30, 30)
	close_btn.pressed.connect(_close_garrison_panel)
	garrison_panel.add_child(close_btn)

	# Scroll container for garrison list
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(16, 44)
	scroll.size = Vector2(368, 260)
	garrison_panel.add_child(scroll)

	garrison_container = VBoxContainer.new()
	garrison_container.name = "GarrisonList"
	garrison_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(garrison_container)

	canvas.add_child(garrison_panel)


func _load_tactical_brain() -> void:
	if ResourceLoader.exists("res://scenes/ai/tactical_brain.tscn"):
		_tactical_brain_scene = load("res://scenes/ai/tactical_brain.tscn")


func _init_enemy_garrisons() -> void:
	for def in ENEMY_GARRISON_DEFINITIONS:
		var gen_id: String = def.id
		# Skip if already defeated
		if gen_id in GameManager.world_defeated_enemies:
			continue
		# Skip if already deployed on map
		var already_on_map := false
		for unit in map_units:
			if is_instance_valid(unit) and unit.team == 1:
				if unit.general_data.get("id", "") == gen_id:
					already_on_map = true
					break
		if already_on_map:
			continue
		# Skip if already in a castle garrison
		var already_garrisoned := false
		for castle_id in castles:
			var castle: Castle = castles[castle_id]
			for entry in castle.garrison:
				if entry.general.get("id", "") == gen_id:
					already_garrisoned = true
					break
			if already_garrisoned:
				break
		if already_garrisoned:
			continue
		# Add to castle garrison
		var castle_id: String = def.castle
		if castles.has(castle_id) and castles[castle_id].team == Castle.Team.ENEMY:
			var gen_data := RandomBattleSetup.get_general_by_id(gen_id)
			var egg := RandomBattleSetup.get_egg_by_id(def.egg)
			castles[castle_id].add_to_garrison(gen_data, egg)


func _setup_strategy_ai() -> void:
	var ai_script = load("res://scripts/ai/strategy_ai.gd")
	if ai_script:
		_strategy_ai = Node.new()
		_strategy_ai.set_script(ai_script)
		_strategy_ai.name = "StrategyAI"
		add_child(_strategy_ai)


func _deploy_allies() -> void:
	for ally_def in ALLY_DEFINITIONS:
		var gen_id: String = ally_def.id
		# Skip defeated allies
		if gen_id in GameManager.world_defeated_allies:
			continue

		var gen_data := RandomBattleSetup.get_general_by_id(gen_id)
		var egg := RandomBattleSetup.get_egg_by_id(ally_def.egg)
		var home_castle: String = ally_def.home_castle

		# Determine if this ally should be on the map
		var should_deploy: bool
		if _is_first_load and GameManager.world_ally_deployed.is_empty():
			# First time: use definition defaults
			should_deploy = ally_def.deployed
		else:
			should_deploy = gen_id in GameManager.world_ally_deployed

		if should_deploy:
			# Apply event bonuses (permanent ATK/DEF) then battle stats (HP/troops)
			_apply_event_bonuses(gen_data, gen_id)
			_apply_ally_stats(gen_data, gen_id)
			_apply_egg_level(egg, gen_id)
			# Deploy on map
			var pos: Vector2
			if GameManager.world_ally_positions.has(gen_id):
				pos = GameManager.world_ally_positions[gen_id]
			else:
				pos = CASTLE_POSITIONS[home_castle]
			var unit := _create_map_unit(gen_data, egg, 0, pos)
			unit.home_castle_id = home_castle
			player_units.append(unit)
			if gen_id not in GameManager.world_ally_deployed:
				GameManager.world_ally_deployed.append(gen_id)
		else:
			# Add to castle garrison (also apply event bonuses so stats are correct)
			_apply_event_bonuses(gen_data, gen_id)
			_apply_egg_level(egg, gen_id)
			var castle_id := _get_ally_garrison_castle(gen_id, home_castle)
			if castles.has(castle_id):
				castles[castle_id].add_to_garrison(gen_data, egg)


func _get_ally_garrison_castle(gen_id: String, home_castle: String) -> String:
	# Check saved garrison first (remembers where ally was actually stationed)
	if GameManager.world_ally_garrisons.has(gen_id):
		var saved_castle: String = GameManager.world_ally_garrisons[gen_id]
		var owner: int = GameManager.world_castle_owners.get(saved_castle, 0)
		if owner == 0:
			return saved_castle
	# If the home castle is still player-owned, use it
	var castle_owner: int = GameManager.world_castle_owners.get(home_castle, 0)
	if castle_owner == 0:
		return home_castle
	# Otherwise find any player castle
	for castle_id in GameManager.world_castle_owners:
		if GameManager.world_castle_owners[castle_id] == 0:
			return castle_id
	return home_castle


func _deploy_enemies() -> void:
	for enemy_def in ENEMY_DEFINITIONS:
		# Skip defeated enemies
		if enemy_def.id in GameManager.world_defeated_enemies:
			continue

		var gen_data := RandomBattleSetup.get_general_by_id(enemy_def.id)
		var egg := RandomBattleSetup.get_egg_by_id(enemy_def.egg)

		# Use saved position if available, otherwise starting waypoint
		var pos: Vector2
		if GameManager.world_enemy_positions.has(enemy_def.id):
			pos = GameManager.world_enemy_positions[enemy_def.id]
		else:
			pos = WAYPOINTS[enemy_def.start_wp]

		_create_map_unit(gen_data, egg, 1, pos)

	_update_enemy_count()


func _create_map_unit(gen_data: Dictionary, egg: Dictionary,
		unit_owner: int, pos: Vector2) -> MapGeneral:
	var unit := MapGeneral.new()
	unit.general_data = gen_data
	unit.egg_data = egg
	unit.team = unit_owner
	unit.global_position = pos
	add_child(unit)
	map_units.append(unit)

	# Attach tactical brain to enemy units
	if unit_owner == 1 and _tactical_brain_scene != null:
		var brain: Node = _tactical_brain_scene.instantiate()
		unit.add_child(brain)
		# Initialize blackboard with references
		brain.blackboard.set_value("unit", unit)
		brain.blackboard.set_value("region", self)

	return unit


# ============================================================
# Drawing (territory labels only — map rendered by TileMapLayer)
# ============================================================

func _draw() -> void:
	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(540, 520), "- 味方領 -",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.5, 0.7, 1.0, 0.5))
		draw_string(font, Vector2(540, 150), "- 敵領 -",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.5, 0.5, 0.5))


# ============================================================
# Game Loop
# ============================================================

func _process(_delta: float) -> void:
	if game_over:
		return

	_update_terrain_modifiers()
	_check_ally_castle_entry()
	_check_collisions()
	_check_castle_interactions()
	# Enemy movement is handled by TacticalBrain (Beehave) on each unit

	# Redraw moving units
	for unit in map_units:
		if is_instance_valid(unit) and unit.current_state == MapGeneral.State.MOVING:
			unit.queue_redraw()


func _check_collisions() -> void:
	# Check all player units against all enemy units
	for ally in player_units:
		if not is_instance_valid(ally) or ally.current_state == MapGeneral.State.IN_BATTLE:
			continue
		for unit in map_units:
			if not is_instance_valid(unit) or unit.team == 0:
				continue
			if unit.current_state == MapGeneral.State.IN_BATTLE:
				continue
			var dist: float = ally.global_position.distance_to(unit.global_position)
			if dist < UNIT_COLLISION_RADIUS:
				_trigger_field_battle(ally, unit)
				return


func _check_castle_interactions() -> void:
	# Player units near enemy castles
	for ally in player_units:
		if not is_instance_valid(ally) or ally.current_state != MapGeneral.State.MOVING:
			continue
		for castle_id in castles:
			var castle: Castle = castles[castle_id]
			if castle.team == Castle.Team.PLAYER:
				continue
			var dist: float = ally.global_position.distance_to(castle.position)
			if dist < CASTLE_CAPTURE_RADIUS:
				ally.stop()
				_trigger_siege_or_capture(ally, castle, castle_id, 0)
				return

	# Enemy units near player castles
	for unit in map_units:
		if not is_instance_valid(unit) or unit.team != 1:
			continue
		if unit.current_state != MapGeneral.State.MOVING:
			continue
		for castle_id in castles:
			var castle: Castle = castles[castle_id]
			if castle.team == Castle.Team.ENEMY:
				continue
			var dist: float = unit.global_position.distance_to(castle.position)
			if dist < CASTLE_CAPTURE_RADIUS:
				unit.stop()
				_trigger_siege_or_capture(unit, castle, castle_id, 1)
				return


func _trigger_field_battle(ally: MapGeneral, enemy: MapGeneral) -> void:
	ally.current_state = MapGeneral.State.IN_BATTLE
	enemy.current_state = MapGeneral.State.IN_BATTLE
	_update_info("野戦開始! " + ally.display_name + " vs " + enemy.display_name)

	_save_world_state()
	var battle_pos := (ally.global_position + enemy.global_position) / 2.0
	GameManager.battle_terrain = get_terrain_at(battle_pos)
	var ally_id: String = ally.general_data.get("id", "")
	var ally_gen_data := ally.general_data.duplicate(true)
	_apply_ally_stats(ally_gen_data, ally_id)
	var ally_egg := ally.egg_data.duplicate(true)
	_apply_egg_level(ally_egg, ally_id)
	GameManager.start_battle(
		ally_gen_data,
		ally_egg,
		enemy.general_data,
		enemy.egg_data,
		ally_id,
		"field"
	)


func _trigger_siege_or_capture(attacker: MapGeneral, castle: Castle,
		castle_id: String, attacker_team: int) -> void:
	if castle.has_garrison():
		# Siege battle against garrison defender
		var defender_entry: Dictionary = castle.get_first_defender()
		var def_general: Dictionary = defender_entry.general
		var def_egg: Dictionary = defender_entry.egg

		var atk_general: Dictionary = attacker.general_data.duplicate(true)
		var atk_egg: Dictionary = attacker.egg_data.duplicate(true)

		_save_world_state()
		GameManager.battle_siege_castle_id = castle_id
		GameManager.battle_siege_attacker_team = attacker_team
		GameManager.battle_terrain = get_terrain_at(castle.position)

		if attacker_team == 0:
			# Player attacking enemy castle
			var ally_id: String = atk_general.get("id", "")
			_apply_ally_stats(atk_general, ally_id)
			_apply_egg_level(atk_egg, ally_id)
			_update_info("攻城戦! " + attacker.display_name + " → " + castle.castle_name)
			GameManager.start_battle(
				atk_general, atk_egg,
				def_general, def_egg,
				ally_id, "siege"
			)
		else:
			# Enemy attacking player castle
			var def_gen_data := def_general.duplicate(true)
			var def_egg_data := def_egg.duplicate(true)
			var def_id: String = def_gen_data.get("id", "")
			_apply_ally_stats(def_gen_data, def_id)
			_apply_egg_level(def_egg_data, def_id)
			_update_info("防衛戦! " + castle.castle_name + " ← " + attacker.display_name)
			GameManager.start_battle(
				def_gen_data, def_egg_data,
				atk_general, atk_egg,
				def_id, "siege"
			)
	else:
		# Empty castle — capture it directly
		_capture_castle(castle, castle_id, attacker_team)
		if attacker_team == 0:
			_update_info(attacker.display_name + " が " + castle.castle_name + " を占領!")
		else:
			_update_info(castle.castle_name + " が敵に占領された!")
		_check_victory()


func _capture_castle(castle: Castle, castle_id: String, new_owner_team: int) -> void:
	if new_owner_team == 0:
		castle.capture(Castle.Team.PLAYER)
	else:
		castle.capture(Castle.Team.ENEMY)
	GameManager.world_castle_owners[castle_id] = new_owner_team
	SoundEffects.play_castle_capture()

	# Update castle name to reflect new owner
	if CASTLE_NAMES.has(castle_id):
		castle.castle_name = CASTLE_NAMES[castle_id][new_owner_team]
	castle.queue_redraw()


# ============================================================
# Enemy AI (StrategyAI handles deployment, TacticalBrain handles movement)
# ============================================================


# ============================================================
# Player Input
# ============================================================

func _unhandled_input(event: InputEvent) -> void:
	if game_over:
		return

	if event is InputEventMouseButton and event.pressed:
		var world_pos := get_global_mouse_position()

		if event.button_index == MOUSE_BUTTON_LEFT:
			_handle_left_click(world_pos)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_deselect_all_units()
			_close_garrison_panel()
			_update_info("選択解除")


func _handle_left_click(world_pos: Vector2) -> void:
	# If garrison panel is open, close it when clicking outside
	if garrison_panel.visible:
		_close_garrison_panel()
		return

	# 1. Check if clicking on an ally unit — select it
	var clicked_ally := _get_ally_at(world_pos)
	if clicked_ally != null:
		# Add to selection (don't clear previous — allows multi-select by clicking units)
		if clicked_ally not in selected_units:
			selected_units.append(clicked_ally)
		var spd: float = clicked_ally.general_data.get("speed", 100.0)
		_update_info("選択: " + clicked_ally.display_name + "  (速度:" + str(int(spd)) + ")")
		return

	# 2. Check if clicking on own castle
	var clicked_castle_id := _get_own_castle_at(world_pos)
	if clicked_castle_id != "":
		if not selected_units.is_empty():
			var castle: Castle = castles[clicked_castle_id]
			var names: PackedStringArray = []
			for unit in selected_units:
				if is_instance_valid(unit) and unit.current_state != MapGeneral.State.IN_BATTLE:
					unit.set_move_path([castle.position] as Array[Vector2])
					names.append(unit.display_name)
			if not names.is_empty():
				_update_info(", ".join(names) + " → " + castle.castle_name + "へ移動中")
			selected_units.clear()
			return
		_open_garrison_panel(clicked_castle_id)
		return

	# 3. Move all selected units to click position, then deselect
	if not selected_units.is_empty():
		var names: PackedStringArray = []
		for unit in selected_units:
			if is_instance_valid(unit) and unit.current_state != MapGeneral.State.IN_BATTLE:
				unit.set_move_path([world_pos] as Array[Vector2])
				names.append(unit.display_name)
		if not names.is_empty():
			var terrain := get_terrain_at(world_pos)
			var terrain_label: String = {"plain": "草原", "mountain": "山岳", "water": "河川",
					"bridge": "橋", "road": "街道", "neon": "ネオン街", "shrine": "神社"
					}.get(terrain, "")
			_update_info(", ".join(names) + " → " + terrain_label + "へ移動中")
		selected_units.clear()


func _get_ally_at(pos: Vector2) -> MapGeneral:
	var closest: MapGeneral = null
	var closest_dist := UNIT_SELECT_RADIUS
	for unit in player_units:
		if not is_instance_valid(unit):
			continue
		var dist := pos.distance_to(unit.global_position)
		if dist < closest_dist:
			closest_dist = dist
			closest = unit
	return closest


func _get_own_castle_at(pos: Vector2) -> String:
	for castle_id in castles:
		var castle: Castle = castles[castle_id]
		if castle.team != Castle.Team.PLAYER:
			continue
		var dist := pos.distance_to(castle.position)
		if dist < CASTLE_CAPTURE_RADIUS:
			return castle_id
	return ""


func _deselect_all_units() -> void:
	selected_units.clear()


# ============================================================
# Garrison Panel
# ============================================================

func _open_garrison_panel(castle_id: String) -> void:
	garrison_castle_id = castle_id
	var castle: Castle = castles[castle_id]

	# Update title
	var title: Label = garrison_panel.get_node("Title")
	title.text = castle.castle_name + " - 駐屯部隊"

	# Clear old entries
	for child in garrison_container.get_children():
		child.queue_free()

	if castle.garrison.is_empty():
		var empty_label := Label.new()
		empty_label.text = "（駐屯部隊なし）"
		empty_label.add_theme_font_size_override("font_size", 16)
		empty_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
		garrison_container.add_child(empty_label)
	else:
		for i in castle.garrison.size():
			var entry: Dictionary = castle.garrison[i]
			var gen: Dictionary = entry.general
			var egg: Dictionary = entry.egg

			var row := HBoxContainer.new()
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

			var name_label := Label.new()
			name_label.text = gen.get("name_ja", "???") + "  [" + egg.get("name_ja", "?") + "]"
			name_label.add_theme_font_size_override("font_size", 15)
			name_label.add_theme_color_override("font_color", Color.WHITE)
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(name_label)

			var stats_label := Label.new()
			stats_label.text = "ATK:" + str(gen.get("attack", 0)) + " DEF:" + str(gen.get("defense", 0))
			stats_label.add_theme_font_size_override("font_size", 13)
			stats_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.9))
			row.add_child(stats_label)

			var deploy_btn := Button.new()
			deploy_btn.text = "出撃"
			deploy_btn.custom_minimum_size = Vector2(60, 30)
			var gen_id: String = gen.get("id", "")
			deploy_btn.pressed.connect(_on_deploy_pressed.bind(castle_id, gen_id))
			row.add_child(deploy_btn)

			garrison_container.add_child(row)

	garrison_panel.visible = true


func _close_garrison_panel() -> void:
	garrison_panel.visible = false
	garrison_castle_id = ""


func _on_deploy_pressed(castle_id: String, general_id: String) -> void:
	var castle: Castle = castles[castle_id]

	# Find and remove from garrison
	var deploy_entry: Dictionary = {}
	for i in castle.garrison.size():
		var entry: Dictionary = castle.garrison[i]
		if entry.general.get("id", "") == general_id:
			deploy_entry = entry
			castle.garrison.remove_at(i)
			castle.queue_redraw()
			break

	if deploy_entry.is_empty():
		return

	# Create map unit at castle position
	var unit := _create_map_unit(deploy_entry.general, deploy_entry.egg, 0, castle.position)
	unit.home_castle_id = castle_id
	player_units.append(unit)

	# Update deployed list and clear garrison assignment
	if general_id not in GameManager.world_ally_deployed:
		GameManager.world_ally_deployed.append(general_id)
	GameManager.world_ally_garrisons.erase(general_id)

	_update_info(deploy_entry.general.get("name_ja", "???") + " が出撃!")
	_close_garrison_panel()


# ============================================================
# Pathfinding (BFS)
# ============================================================

func _get_nearest_waypoint(pos: Vector2) -> String:
	var nearest := ""
	var min_dist := INF
	for id in WAYPOINTS:
		var dist := pos.distance_to(WAYPOINTS[id])
		if dist < min_dist:
			min_dist = dist
			nearest = id
	return nearest


func _find_path_positions(from_id: String, to_id: String) -> Array[Vector2]:
	if from_id == to_id:
		return [WAYPOINTS[to_id]] as Array[Vector2]

	# BFS
	var visited := {from_id: true}
	var queue: Array = [[from_id]]

	while not queue.is_empty():
		var current_path: Array = queue.pop_front()
		var current: String = current_path[-1]

		if current == to_id:
			# Convert node IDs to positions (skip starting point)
			var positions: Array[Vector2] = []
			for i in range(1, current_path.size()):
				positions.append(WAYPOINTS[current_path[i]])
			return positions

		for neighbor in adjacency.get(current, []):
			if not visited.has(neighbor):
				visited[neighbor] = true
				var new_path: Array = current_path.duplicate()
				new_path.append(neighbor)
				queue.append(new_path)

	return [] as Array[Vector2]


# ============================================================
# Save / Restore State
# ============================================================

func _save_world_state() -> void:
	# Save all ally positions
	GameManager.world_ally_positions.clear()
	GameManager.world_ally_deployed.clear()
	for unit in player_units:
		if is_instance_valid(unit):
			var gen_id: String = unit.general_data.get("id", "")
			GameManager.world_ally_positions[gen_id] = unit.global_position
			GameManager.world_ally_deployed.append(gen_id)

	# Save all enemy positions
	GameManager.world_enemy_positions.clear()
	for unit in map_units:
		if is_instance_valid(unit) and unit.team == 1:
			var gen_id: String = unit.general_data.get("id", "")
			GameManager.world_enemy_positions[gen_id] = unit.global_position

	# Save castle owners
	for castle_id in castles:
		var castle: Castle = castles[castle_id]
		GameManager.world_castle_owners[castle_id] = 0 if castle.team == Castle.Team.PLAYER else 1

	# Save garrison assignments for allies currently in castles
	for castle_id in castles:
		var castle: Castle = castles[castle_id]
		if castle.team == Castle.Team.PLAYER:
			for entry in castle.garrison:
				var gen_id: String = entry.general.get("id", "")
				if gen_id != "":
					GameManager.world_ally_garrisons[gen_id] = castle_id


# ============================================================
# Battle Result Handling
# ============================================================

func _handle_battle_result() -> void:
	var winner: int = GameManager.last_battle_winner
	var context: String = GameManager.battle_context
	var ally_id: String = GameManager.battle_ally_id
	var siege_castle_id: String = GameManager.battle_siege_castle_id
	var siege_attacker_team: int = GameManager.battle_siege_attacker_team

	if context == "field":
		_handle_field_result(winner, ally_id)
	elif context == "siege":
		_handle_siege_result(winner, ally_id, siege_castle_id, siege_attacker_team)

	# Clear battle state
	GameManager.last_battle_winner = -1
	GameManager.defeated_enemy_id = ""
	GameManager.battle_ally_id = ""
	GameManager.battle_context = "field"
	GameManager.battle_siege_castle_id = ""
	GameManager.battle_siege_attacker_team = -1

	_check_victory()


func _handle_field_result(winner: int, ally_id: String) -> void:
	if winner == 0:
		# Ally won field battle — enemy already added to defeated list by GameManager
		var enemy_name := GameManager.defeated_enemy_id
		var gen_info := RandomBattleSetup.get_general_by_id(enemy_name)
		_update_info("野戦勝利! " + gen_info.get("name_ja", enemy_name) + " を撃破!")
		# Save ally post-battle stats and level up egg
		_save_battle_result_stats(ally_id)
		_level_up_egg(ally_id)
	else:
		# Ally lost field battle — ally added to defeated list by GameManager
		var gen_info := RandomBattleSetup.get_general_by_id(ally_id)
		_update_info("野戦敗北... " + gen_info.get("name_ja", ally_id) + " が敗れた...")
		# Remove from deployed list
		GameManager.world_ally_deployed.erase(ally_id)
		GameManager.world_ally_positions.erase(ally_id)
		GameManager.world_ally_stats.erase(ally_id)


func _handle_siege_result(winner: int, ally_id: String,
		siege_castle_id: String, siege_attacker_team: int) -> void:
	if siege_attacker_team == 0:
		# Player was attacking enemy castle
		if winner == 0:
			# Player won siege — remove defender from garrison, check if castle should be captured
			_update_info("攻城戦勝利! ")
			_save_battle_result_stats(ally_id)
			_level_up_egg(ally_id)
			# Update live unit's data so consecutive siege uses damaged stats
			_sync_live_unit_stats(ally_id)
			if castles.has(siege_castle_id):
				var castle: Castle = castles[siege_castle_id]
				castle.remove_first_defender()
				if not castle.has_garrison():
					_capture_castle(castle, siege_castle_id, 0)
					_update_info("攻城戦勝利! " + castle.castle_name + " を占領!")
				else:
					_update_info("攻城戦勝利! 守備隊が残っている...")
					# Consecutive siege: auto-start next battle after delay
					_start_consecutive_siege(ally_id, castle, siege_castle_id)
		else:
			# Player lost siege — ally defeated
			var gen_info := RandomBattleSetup.get_general_by_id(ally_id)
			_update_info("攻城戦敗北... " + gen_info.get("name_ja", ally_id) + " が敗れた...")
			GameManager.world_ally_deployed.erase(ally_id)
			GameManager.world_ally_positions.erase(ally_id)
			GameManager.world_ally_stats.erase(ally_id)
	else:
		# Enemy was attacking player castle
		if winner == 0:
			# Defender (ally) won — enemy defeated (already handled by GameManager)
			var enemy_name := GameManager.defeated_enemy_id
			var gen_info := RandomBattleSetup.get_general_by_id(enemy_name)
			_update_info("防衛成功! " + gen_info.get("name_ja", enemy_name) + " を撃退!")
			_level_up_egg(ally_id)
			# Garrison defender stays in castle = full recovery, don't save damaged stats
			_clear_battle_result_stats()
		else:
			# Defender (ally) lost — remove from garrison, castle may be captured
			_update_info("防衛失敗...")
			if castles.has(siege_castle_id):
				var castle: Castle = castles[siege_castle_id]
				castle.remove_first_defender()
				# Ally defender is added to defeated_allies by GameManager
				GameManager.world_ally_deployed.erase(ally_id)
				GameManager.world_ally_stats.erase(ally_id)
				if not castle.has_garrison():
					_capture_castle(castle, siege_castle_id, 1)
					_update_info("防衛失敗... " + castle.castle_name + " が敵に占領された!")
				else:
					_update_info("防衛失敗... 次の守備隊が迎撃!")
					# Consecutive defense: enemy continues attacking
					_start_consecutive_defense(siege_castle_id, castle)


func _check_victory() -> void:
	var player_castle_count := 0
	var enemy_castle_count := 0
	for castle_id in GameManager.world_castle_owners:
		if GameManager.world_castle_owners[castle_id] == 0:
			player_castle_count += 1
		else:
			enemy_castle_count += 1

	if enemy_castle_count == 0:
		_show_result_panel(true)
	elif player_castle_count == 0:
		_show_result_panel(false)

	_update_enemy_count()


func _show_result_panel(is_victory: bool) -> void:
	game_over = true

	var canvas := get_node_or_null("UI")
	if canvas == null:
		return

	# Dark overlay
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.7)
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(1280, 720)
	canvas.add_child(overlay)

	# Result title
	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 240)
	title.size = Vector2(1280, 100)
	if is_victory:
		title.text = "勝  利  !"
		title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	else:
		title.text = "敗  北  ..."
		title.add_theme_color_override("font_color", Color(0.8, 0.2, 0.2))
	title.add_theme_font_size_override("font_size", 64)
	canvas.add_child(title)

	# Subtitle
	var subtitle := Label.new()
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.position = Vector2(0, 340)
	subtitle.size = Vector2(1280, 50)
	if is_victory:
		subtitle.text = "全ての敵城を占領した！"
	else:
		subtitle.text = "全ての自城を失った..."
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	canvas.add_child(subtitle)

	_update_info("GAME OVER")


func _update_enemy_count() -> void:
	var total := ENEMY_DEFINITIONS.size() + ENEMY_GARRISON_DEFINITIONS.size()
	var remaining := 0
	for enemy_def in ENEMY_DEFINITIONS:
		if enemy_def.id not in GameManager.world_defeated_enemies:
			remaining += 1
	for enemy_def in ENEMY_GARRISON_DEFINITIONS:
		if enemy_def.id not in GameManager.world_defeated_enemies:
			remaining += 1

	var canvas := get_node_or_null("UI")
	if canvas:
		var label := canvas.get_node_or_null("EnemyCount") as Label
		if label:
			label.text = "残り敵将軍: " + str(remaining) + "/" + str(total)


# ============================================================
# Ally Stats Persistence
# ============================================================

func _apply_ally_stats(gen_data: Dictionary, gen_id: String) -> void:
	## Restores battle-damage state (HP, troops) and code state from world_ally_stats.
	if GameManager.world_ally_stats.has(gen_id):
		var stats: Dictionary = GameManager.world_ally_stats[gen_id]
		gen_data["current_hp"] = stats.hp
		gen_data["current_troops"] = stats.current_troops
		# Restore code state if saved
		if stats.has("code_type"):
			gen_data["code_type"] = stats.code_type
		if stats.has("code_uses"):
			gen_data["code_uses"] = stats.code_uses


func _apply_egg_level(egg_data: Dictionary, gen_id: String) -> void:
	## Applies egg level bonus to super_rate_bonus. Each level adds +0.02.
	var level: int = GameManager.world_egg_levels.get(gen_id, 1)
	if level > 1:
		var bonus: float = (level - 1) * 0.02
		egg_data["super_rate_bonus"] = egg_data.get("super_rate_bonus", 0.0) + bonus


func _level_up_egg(gen_id: String) -> void:
	## Increments the egg level for a general after a battle win.
	if gen_id == "":
		return
	var current_level: int = GameManager.world_egg_levels.get(gen_id, 1)
	GameManager.world_egg_levels[gen_id] = current_level + 1
	print("[EGG] %s egg leveled up to %d" % [gen_id, current_level + 1])


func _apply_event_bonuses(gen_data: Dictionary, gen_id: String) -> void:
	## Adds permanent event bonuses (ATK, DEF) on top of base stats.
	if GameManager.world_ally_event_bonuses.has(gen_id):
		var bonuses: Dictionary = GameManager.world_ally_event_bonuses[gen_id]
		for stat_key in bonuses:
			if gen_data.has(stat_key):
				gen_data[stat_key] = maxi(gen_data.get(stat_key, 0) + bonuses[stat_key], 1)


func _save_battle_result_stats(ally_id: String) -> void:
	if ally_id != "" and GameManager.battle_result_ally_hp >= 0:
		# Save HP and troops from battle result
		var saved_stats := {
			"hp": GameManager.battle_result_ally_hp,
			"current_troops": GameManager.battle_result_ally_troops,
		}
		# Also save code state from the current unit if available
		for unit in player_units:
			if is_instance_valid(unit) and unit.general_data.get("id") == ally_id:
				saved_stats["code_type"] = unit.general_data.get("code_type", "beta")
				saved_stats["code_uses"] = unit.general_data.get("code_uses", 3)
				break
		GameManager.world_ally_stats[ally_id] = saved_stats
	_clear_battle_result_stats()


func _sync_live_unit_stats(gen_id: String) -> void:
	## Updates the live MapGeneral's general_data with post-battle damage and code state.
	## Ensures consecutive siege uses damaged HP/troops and current code state.
	if not GameManager.world_ally_stats.has(gen_id):
		return
	var stats: Dictionary = GameManager.world_ally_stats[gen_id]
	for unit in player_units:
		if is_instance_valid(unit) and unit.general_data.get("id", "") == gen_id:
			unit.general_data["current_hp"] = stats.hp
			unit.general_data["current_troops"] = stats.current_troops
			# Sync code state
			if stats.has("code_type"):
				unit.general_data["code_type"] = stats.code_type
			if stats.has("code_uses"):
				unit.general_data["code_uses"] = stats.code_uses
			break


func _clear_battle_result_stats() -> void:
	GameManager.battle_result_ally_hp = -1
	GameManager.battle_result_ally_troops = -1
	GameManager.battle_result_enemy_hp = -1
	GameManager.battle_result_enemy_troops = -1


# ============================================================
# Ally Castle Entry
# ============================================================

func _check_ally_castle_entry() -> void:
	for ally in player_units.duplicate():
		if not is_instance_valid(ally):
			continue
		if not ally.has_moved:
			continue
		if ally.current_state == MapGeneral.State.IN_BATTLE:
			continue
		# Only check when idle (arrived at destination)
		if ally.current_state != MapGeneral.State.IDLE:
			continue
		for castle_id in castles:
			var castle: Castle = castles[castle_id]
			if castle.team != Castle.Team.PLAYER:
				continue
			var dist: float = ally.global_position.distance_to(castle.position)
			if dist < CASTLE_CAPTURE_RADIUS:
				_ally_enter_castle(ally, castle_id)
				break


func _ally_enter_castle(ally: MapGeneral, castle_id: String) -> void:
	var castle: Castle = castles[castle_id]
	var gen_id: String = ally.general_data.get("id", "")

	# Save garrison assignment (persists across scene changes)
	if gen_id != "":
		GameManager.world_ally_garrisons[gen_id] = castle_id

	# Add to garrison with full stats (recovery)
	castle.add_to_garrison(ally.general_data, ally.egg_data)

	# Deselect if selected
	selected_units.erase(ally)

	# Remove from tracking
	player_units.erase(ally)
	map_units.erase(ally)
	GameManager.world_ally_deployed.erase(gen_id)
	GameManager.world_ally_positions.erase(gen_id)
	GameManager.world_ally_stats.erase(gen_id)

	_update_info(ally.display_name + " が " + castle.castle_name + " に入城!")
	SoundEffects.play_castle_capture()
	ally.queue_free()


# ============================================================
# Consecutive Siege
# ============================================================

func _start_consecutive_siege(ally_id: String, castle: Castle, castle_id: String) -> void:
	await get_tree().create_timer(1.5).timeout
	if game_over:
		return
	# Find the ally unit on the map
	var ally_unit: MapGeneral = null
	for unit in player_units:
		if is_instance_valid(unit) and unit.general_data.get("id", "") == ally_id:
			ally_unit = unit
			break
	if ally_unit == null:
		return
	if not castle.has_garrison():
		_capture_castle(castle, castle_id, 0)
		_update_info("攻城戦勝利! " + castle.castle_name + " を占領!")
		_check_victory()
		return
	_update_info("次の守備隊と交戦!")
	_trigger_siege_or_capture(ally_unit, castle, castle_id, 0)


func _start_consecutive_defense(castle_id: String, castle: Castle) -> void:
	# Save enemy attacker's post-battle stats temporarily
	var enemy_hp := GameManager.battle_result_enemy_hp
	var enemy_troops := GameManager.battle_result_enemy_troops
	_clear_battle_result_stats()

	await get_tree().create_timer(1.5).timeout
	if game_over:
		return
	if not castle.has_garrison():
		_capture_castle(castle, castle_id, 1)
		_update_info("防衛失敗... " + castle.castle_name + " が敵に占領された!")
		_check_victory()
		return

	# Find the enemy attacker unit on the map
	var enemy_unit: MapGeneral = null
	for unit in map_units:
		if is_instance_valid(unit) and unit.team == 1:
			var dist: float = unit.global_position.distance_to(castle.position)
			if dist < CASTLE_CAPTURE_RADIUS + 20.0:
				enemy_unit = unit
				break

	if enemy_unit == null:
		# Enemy attacker no longer exists (defeated elsewhere)
		return

	# Apply enemy attacker's weakened stats for next battle
	if enemy_hp >= 0:
		enemy_unit.general_data["current_hp"] = enemy_hp
		enemy_unit.general_data["current_troops"] = enemy_troops

	_update_info("次の守備隊が迎撃!")
	_trigger_siege_or_capture(enemy_unit, castle, castle_id, 1)


# ============================================================
# Map BGM
# ============================================================

func _setup_bgm() -> void:
	if ResourceLoader.exists("res://assets/audio/map_bgm.mp3"):
		var stream = load("res://assets/audio/map_bgm.mp3")
		if stream:
			stream.loop = true
			_bgm_player = AudioStreamPlayer.new()
			_bgm_player.stream = stream
			_bgm_player.volume_db = -10.0
			add_child(_bgm_player)
			_bgm_player.play()


# ============================================================
# Calendar
# ============================================================

func _setup_calendar() -> void:
	GameCalendar.day_passed.connect(_on_day_passed)
	GameCalendar.month_ended.connect(_on_month_ended)
	GameCalendar.year_ended.connect(_on_year_ended)
	if SeasonManager:
		SeasonManager.season_changed.connect(_on_season_changed)


func _on_day_passed(_day: int, _month: int) -> void:
	_update_date_label()


func _on_season_changed(_new_season: int, _old_season: int) -> void:
	_update_season_tint()
	queue_redraw()
	_update_date_label()


func _update_date_label() -> void:
	if date_label:
		var season_text := ""
		if SeasonManager:
			season_text = " 【" + SeasonManager.get_season_name() + "】"
		date_label.text = GameCalendar.get_date_string() + season_text


func _on_month_ended(month: int) -> void:
	print("[CALENDAR] === MONTH %d ENDED ===" % month)
	_update_info("%d月が終了しました" % month)


func _on_year_ended(year: int) -> void:
	print("[CALENDAR] === YEAR %d ENDED ===" % year)


# ============================================================
# UI Helpers
# ============================================================

func _update_info(text: String) -> void:
	if info_label:
		info_label.text = text
	print("[MAP] ", text)
