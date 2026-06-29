@tool
extends EditorScript
## Region 1: Pacifica map generator.
## Creates tileset PNG, TileSet .tres, and scene .tscn.
## Run via Script > Run (Ctrl+Shift+X) in the Godot editor.

const TILE_SIZE := 16
const MAP_W := 40
const MAP_H := 30
const IMG_DIR := "res://assets/maps/region1_pacifica/"
const SCENE_DIR := "res://scenes/regions/"

# Atlas coordinates (column, row=0)
const T_ROAD     := Vector2i(0, 0)
const T_PLAIN    := Vector2i(1, 0)
const T_MOUNTAIN := Vector2i(2, 0)
const T_WATER    := Vector2i(3, 0)
const T_NEON     := Vector2i(4, 0)
const T_SHRINE   := Vector2i(5, 0)
const T_BRIDGE   := Vector2i(6, 0)

# Per-tile base colours
var tile_colors := {
	0: Color("6B7280"),  # road grey
	1: Color("166534"),  # plain dark green
	2: Color("9CA3AF"),  # mountain grey
	3: Color("3B82F6"),  # water blue
	4: Color("EC4899"),  # neon pink
	5: Color("DC2626"),  # shrine red
	6: Color("92400E"),  # bridge brown
}

# Per-tile CustomData values
var tile_meta := {
	0: {"move_cost": 1.0,  "terrain_type": "road",     "element_bonus": ""},
	1: {"move_cost": 1.5,  "terrain_type": "plain",    "element_bonus": ""},
	2: {"move_cost": 3.0,  "terrain_type": "mountain", "element_bonus": ""},
	3: {"move_cost": 99.0, "terrain_type": "water",    "element_bonus": ""},
	4: {"move_cost": 1.0,  "terrain_type": "neon",     "element_bonus": "tech"},
	5: {"move_cost": 1.0,  "terrain_type": "shrine",   "element_bonus": "wind"},
	6: {"move_cost": 1.0,  "terrain_type": "bridge",   "element_bonus": ""},
}

# Castle definitions — 5 castles (2 player, 3 enemy, 1 boss)
var castle_defs := [
	{"id": "player_castle_1", "pos": Vector2(100, 400), "team": "player", "boss": false},
	{"id": "player_castle_2", "pos": Vector2(250, 350), "team": "player", "boss": false},
	{"id": "enemy_castle_1",  "pos": Vector2(500, 80),  "team": "enemy",  "boss": false},
	{"id": "enemy_castle_2",  "pos": Vector2(400, 150), "team": "enemy",  "boss": false},
	{"id": "enemy_castle_3",  "pos": Vector2(550, 200), "team": "enemy",  "boss": true},
]

# Spire (tower) positions — 3 spires
var spire_positions := [Vector2(300, 260), Vector2(360, 180), Vector2(460, 110)]

# Road waypoints connecting castles (pixel coords)
var road_paths := [
	# PC1 → PC2
	[Vector2(100, 400), Vector2(175, 375), Vector2(250, 350)],
	# PC2 → bridge → EC2
	[Vector2(250, 350), Vector2(288, 300), Vector2(288, 250), Vector2(320, 200), Vector2(400, 150)],
	# EC2 → EC1
	[Vector2(400, 150), Vector2(450, 115), Vector2(500, 80)],
	# EC2 → EC3
	[Vector2(400, 150), Vector2(475, 175), Vector2(550, 200)],
]


# ═══════════════════════════════════════════════════════════════════════════════
#  Entry point
# ═══════════════════════════════════════════════════════════════════════════════

func _run() -> void:
	print("=== Generating Region 1: Pacifica ===")

	# 1. Tileset image (7-tile horizontal strip)
	var img := _create_tileset_image()
	DirAccess.make_dir_recursive_absolute(IMG_DIR)
	img.save_png(IMG_DIR + "tileset_pacifica.png")
	print("  OK  Tileset image: %stileset_pacifica.png" % IMG_DIR)

	# 2. TileSet resource with embedded texture
	var tileset := _create_tileset_resource(img)
	ResourceSaver.save(tileset, IMG_DIR + "tileset_pacifica.tres")
	print("  OK  TileSet resource: %stileset_pacifica.tres" % IMG_DIR)

	# 3. Generate terrain grid (2D array of atlas coords)
	var terrain := _generate_terrain_map()

	# 4. Build full scene and save
	_build_and_save_scene(tileset, terrain)

	print("=== Generation complete! ===")
	print("Output files:")
	print("  %stileset_pacifica.png" % IMG_DIR)
	print("  %stileset_pacifica.tres" % IMG_DIR)
	print("  %sregion1_pacifica.tscn" % SCENE_DIR)
	EditorInterface.get_resource_filesystem().scan()


# ═══════════════════════════════════════════════════════════════════════════════
#  Tileset Image (112 x 16 px, 7 tiles)
# ═══════════════════════════════════════════════════════════════════════════════

func _create_tileset_image() -> Image:
	var w := 7 * TILE_SIZE
	var img := Image.create(w, TILE_SIZE, false, Image.FORMAT_RGBA8)
	for ti in 7:
		var c: Color = tile_colors[ti]
		var xo := ti * TILE_SIZE
		# Fill base colour
		for px in TILE_SIZE:
			for py in TILE_SIZE:
				img.set_pixel(xo + px, py, c)
		# Per-tile decoration
		match ti:
			0:  # Road — dashed centre line
				for px in range(2, 14, 4):
					img.set_pixel(xo + px, 8, c.lightened(0.3))
					img.set_pixel(xo + px + 1, 8, c.lightened(0.3))
			1:  # Plain — grass tufts
				for p in [Vector2i(4, 9), Vector2i(4, 10), Vector2i(11, 11), Vector2i(11, 12)]:
					img.set_pixel(xo + p.x, p.y, c.lightened(0.25))
			2:  # Mountain — peak silhouette + snow cap
				for i in range(5):
					img.set_pixel(xo + 8 - i, 4 + i, c.darkened(0.25))
					img.set_pixel(xo + 8 + i, 4 + i, c.darkened(0.25))
				img.set_pixel(xo + 8, 3, Color.WHITE)
			3:  # Water — wave line
				for px in range(2, 14, 3):
					img.set_pixel(xo + px, 7, c.lightened(0.3))
					img.set_pixel(xo + px + 1, 8, c.lightened(0.3))
			4:  # Neon — coloured glow dots
				img.set_pixel(xo + 4, 4, Color("FF69B4"))
				img.set_pixel(xo + 12, 12, Color("00FFFF"))
				img.set_pixel(xo + 8, 8, Color("FFFF00"))
			5:  # Shrine — torii gate outline
				for py in range(4, 12):
					img.set_pixel(xo + 5, py, Color("FFD700"))
					img.set_pixel(xo + 11, py, Color("FFD700"))
				for px in range(4, 13):
					img.set_pixel(xo + px, 4, Color("FFD700"))
					img.set_pixel(xo + px, 6, Color("FFD700"))
			6:  # Bridge — plank lines
				for py in range(0, TILE_SIZE, 4):
					for px in TILE_SIZE:
						img.set_pixel(xo + px, py, c.lightened(0.25))
	return img


# ═══════════════════════════════════════════════════════════════════════════════
#  TileSet Resource
# ═══════════════════════════════════════════════════════════════════════════════

func _create_tileset_resource(img: Image) -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)

	# Custom data layers: move_cost (float), terrain_type (string), element_bonus (string)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "move_cost")
	ts.set_custom_data_layer_type(0, TYPE_FLOAT)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(1, "terrain_type")
	ts.set_custom_data_layer_type(1, TYPE_STRING)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(2, "element_bonus")
	ts.set_custom_data_layer_type(2, TYPE_STRING)

	# Atlas source with embedded ImageTexture
	var tex := ImageTexture.create_from_image(img)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = tex
	atlas.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	ts.add_source(atlas, 0)  # source_id = 0

	# Create 7 tiles and assign custom data
	for ti in 7:
		var coords := Vector2i(ti, 0)
		atlas.create_tile(coords)
		var td := atlas.get_tile_data(coords, 0)
		var d: Dictionary = tile_meta[ti]
		td.set_custom_data("move_cost", d.move_cost)
		td.set_custom_data("terrain_type", d.terrain_type)
		td.set_custom_data("element_bonus", d.element_bonus)

	return ts


# ═══════════════════════════════════════════════════════════════════════════════
#  Terrain Map Generation
# ═══════════════════════════════════════════════════════════════════════════════

func _generate_terrain_map() -> Array:
	# 1. Classify each cell
	var grid := []
	grid.resize(MAP_W)
	for x in MAP_W:
		grid[x] = []
		grid[x].resize(MAP_H)
		for y in MAP_H:
			grid[x][y] = _classify_terrain(x, y)

	# 2. Overlay road tiles via Bresenham between waypoints
	var road_set := {}
	for path in road_paths:
		for i in range(path.size() - 1):
			var a := Vector2i(int(path[i].x / TILE_SIZE), int(path[i].y / TILE_SIZE))
			var b := Vector2i(int(path[i + 1].x / TILE_SIZE), int(path[i + 1].y / TILE_SIZE))
			_bresenham(a, b, road_set)

	for cell in road_set:
		if cell.x < 0 or cell.x >= MAP_W or cell.y < 0 or cell.y >= MAP_H:
			continue
		if grid[cell.x][cell.y] == T_WATER:
			grid[cell.x][cell.y] = T_BRIDGE
		elif grid[cell.x][cell.y] != T_MOUNTAIN:
			grid[cell.x][cell.y] = T_ROAD

	return grid


func _classify_terrain(x: int, y: int) -> Vector2i:
	# River — vertical at x=18, wider section x=19 for y 8..22
	if x == 18:
		return T_WATER
	if x == 19 and y >= 8 and y <= 22:
		return T_WATER
	# Coast / ocean — bottom edge
	if y >= 28:
		return T_WATER
	# Coast — right-bottom corner
	if x >= 38 and y >= 25:
		return T_WATER
	# Mountains — top-left cluster
	if x <= 3 and y <= 5:
		return T_MOUNTAIN
	# Mountains — top-right cluster
	if x >= 35 and y <= 4:
		return T_MOUNTAIN
	# Mountains — central range near river headwaters
	if x >= 15 and x <= 22 and y >= 3 and y <= 7:
		return T_MOUNTAIN
	# Neon district — player side, south
	if x >= 3 and x <= 9 and y >= 22 and y <= 27:
		return T_NEON
	# Shrine area
	if x >= 11 and x <= 12 and y >= 17 and y <= 18:
		return T_SHRINE
	# Default: grassland plain
	return T_PLAIN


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


# ═══════════════════════════════════════════════════════════════════════════════
#  Scene Building
# ═══════════════════════════════════════════════════════════════════════════════

func _build_and_save_scene(tileset: TileSet, terrain: Array) -> void:
	var root := Node2D.new()
	root.name = "Region1Pacifica"

	# --- TerrainLayer (all map tiles) ---
	var terrain_layer := TileMapLayer.new()
	terrain_layer.name = "TerrainLayer"
	terrain_layer.tile_set = tileset
	root.add_child(terrain_layer)
	terrain_layer.owner = root
	for x in MAP_W:
		for y in MAP_H:
			terrain_layer.set_cell(Vector2i(x, y), 0, terrain[x][y])

	# --- RoadLayer (reserved for road overlays / future use) ---
	var road_layer := TileMapLayer.new()
	road_layer.name = "RoadLayer"
	road_layer.tile_set = tileset
	root.add_child(road_layer)
	road_layer.owner = root

	# --- DecoLayer (reserved for decorations / future use) ---
	var deco_layer := TileMapLayer.new()
	deco_layer.name = "DecoLayer"
	deco_layer.tile_set = tileset
	root.add_child(deco_layer)
	deco_layer.owner = root

	# --- Castles (5 Area2D with placeholder visuals) ---
	var castles_node := Node2D.new()
	castles_node.name = "Castles"
	root.add_child(castles_node)
	castles_node.owner = root
	for def in castle_defs:
		_add_castle(def, castles_node, root)

	# --- Road Network (visual Line2D paths) ---
	var road_net := Node2D.new()
	road_net.name = "RoadNetwork"
	root.add_child(road_net)
	road_net.owner = root
	for i in road_paths.size():
		_add_road_line(road_paths[i], i, road_net, root)

	# --- Spires (3 tower placeholders) ---
	var spires_node := Node2D.new()
	spires_node.name = "Spires"
	root.add_child(spires_node)
	spires_node.owner = root
	for i in spire_positions.size():
		_add_spire(spire_positions[i], i, spires_node, root)

	# --- Units (empty runtime container) ---
	var units_node := Node2D.new()
	units_node.name = "Units"
	root.add_child(units_node)
	units_node.owner = root

	# --- UI (CanvasLayer for HUD) ---
	var ui := CanvasLayer.new()
	ui.name = "UI"
	root.add_child(ui)
	ui.owner = root

	# Pack and save
	var scene := PackedScene.new()
	var err := scene.pack(root)
	if err != OK:
		push_error("Failed to pack scene: %s" % str(err))
		root.queue_free()
		return

	DirAccess.make_dir_recursive_absolute(SCENE_DIR)
	err = ResourceSaver.save(scene, SCENE_DIR + "region1_pacifica.tscn")
	if err == OK:
		print("  OK  Scene: %sregion1_pacifica.tscn" % SCENE_DIR)
	else:
		push_error("Failed to save scene: %s" % str(err))

	root.queue_free()


# ═══════════════════════════════════════════════════════════════════════════════
#  Scene Helpers
# ═══════════════════════════════════════════════════════════════════════════════

func _add_castle(def: Dictionary, parent: Node2D, scene_root: Node) -> void:
	var castle := Area2D.new()
	castle.name = def.id
	castle.position = def.pos
	castle.set_meta("team", def.team)
	castle.set_meta("castle_id", def.id)
	castle.set_meta("is_boss", def.boss)
	parent.add_child(castle)
	castle.owner = scene_root

	# Placeholder visual — 64x64 coloured rectangle
	var rect := ColorRect.new()
	rect.name = "Visual"
	rect.size = Vector2(64, 64)
	rect.position = Vector2(-32, -32)
	if def.boss:
		rect.color = Color("7C3AED")   # purple for boss castle
	elif def.team == "player":
		rect.color = Color("3B82F6")   # blue for player
	else:
		rect.color = Color("EF4444")   # red for enemy
	castle.add_child(rect)
	rect.owner = scene_root

	# Name label above castle
	var label := Label.new()
	label.name = "NameLabel"
	label.text = def.id
	label.position = Vector2(-32, -48)
	label.add_theme_font_size_override("font_size", 10)
	castle.add_child(label)
	label.owner = scene_root

	# Collision shape for click / overlap detection
	var col := CollisionShape2D.new()
	col.name = "Collision"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(64, 64)
	col.shape = shape
	castle.add_child(col)
	col.owner = scene_root


func _add_spire(pos: Vector2, idx: int, parent: Node2D, scene_root: Node) -> void:
	var spire := Node2D.new()
	spire.name = "Spire_%d" % idx
	spire.position = pos
	parent.add_child(spire)
	spire.owner = scene_root

	# Placeholder — purple triangle
	var poly := Polygon2D.new()
	poly.name = "Visual"
	poly.polygon = PackedVector2Array([
		Vector2(0, -24), Vector2(-16, 16), Vector2(16, 16)
	])
	poly.color = Color("8B5CF6")
	spire.add_child(poly)
	poly.owner = scene_root


func _add_road_line(path: Array, idx: int, parent: Node2D, scene_root: Node) -> void:
	var line := Line2D.new()
	line.name = "Road_%d" % idx
	line.width = 3.0
	line.default_color = Color("92400E")
	for pt in path:
		line.add_point(pt)
	parent.add_child(line)
	line.owner = scene_root
