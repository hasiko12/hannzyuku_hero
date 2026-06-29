class_name SpriteLoader
extends Node

## Utility for dynamically loading sprite assets with fallback to placeholders.
## If PNG files exist, they will be loaded; otherwise, the existing placeholder system is used.

## Load character sprite (generals, bosses, player, npc)
## Tries single sprite first, then falls back to directional variants (_down, _right)
static func load_character_sprite(sprite_id: String, role: String) -> Texture2D:
	var path: String = "res://assets/characters/%s/%s.png" % [role, sprite_id]
	print("[SpriteLoader] Checking character sprite path: ", path)
	print("[SpriteLoader]   sprite_id='", sprite_id, "' role='", role, "'")
	if ResourceLoader.exists(path):
		var texture: Texture2D = load(path)
		if texture:
			print("[SpriteLoader] ✓ Loaded character sprite: ", path)
			return texture
		else:
			push_warning("[SpriteLoader] ✗ Failed to load character sprite (file exists but load failed): ", path)
	else:
		# Fallback: try directional sprites (_down first, then _right)
		for suffix in ["_down", "_right", "_left", "_up"]:
			var dir_path: String = "res://assets/characters/%s/%s%s.png" % [role, sprite_id, suffix]
			if ResourceLoader.exists(dir_path):
				var texture: Texture2D = load(dir_path)
				if texture:
					print("[SpriteLoader] ✓ Loaded character sprite (directional fallback): ", dir_path)
					return texture
		print("[SpriteLoader] ✗ Character sprite file does not exist: ", path)
	return null


## Load directional character sprite (up, down, left, right)
static func load_character_sprite_directional(sprite_id: String, role: String, direction: String) -> Texture2D:
	var path: String = "res://assets/characters/%s/%s_%s.png" % [role, sprite_id, direction]
	if ResourceLoader.exists(path):
		var texture: Texture2D = load(path)
		if texture:
			return texture
	return null


## Load monster sprite
static func load_monster_sprite(monster_id: String, region_folder: String) -> Texture2D:
	var path: String = "res://assets/monsters/%s/%s.png" % [region_folder, monster_id]
	print("[SpriteLoader] Checking monster sprite path: ", path)
	print("[SpriteLoader]   monster_id='", monster_id, "' region_folder='", region_folder, "'")
	if ResourceLoader.exists(path):
		var texture: Texture2D = load(path)
		if texture:
			print("[SpriteLoader] ✓ Loaded monster sprite: ", path)
			return texture
		else:
			push_warning("[SpriteLoader] ✗ Failed to load monster sprite (file exists but load failed): ", path)
	else:
		print("[SpriteLoader] ✗ Monster sprite file does not exist: ", path)
	return null


## Load defeated monster sprite
static func load_monster_sprite_defeated(monster_id: String, region_folder: String) -> Texture2D:
	var path: String = "res://assets/monsters/%s/%s_defeated.png" % [region_folder, monster_id]
	if ResourceLoader.exists(path):
		var texture: Texture2D = load(path)
		if texture:
			print("[SpriteLoader] ✓ Loaded defeated monster sprite: ", path)
			return texture
	return null


## Load portrait image for dialogue
static func load_portrait(character_id: String) -> Texture2D:
	var path: String = "res://assets/ui/portraits/%s_portrait.png" % character_id
	if ResourceLoader.exists(path):
		var texture: Texture2D = load(path)
		if texture:
			print("[SpriteLoader] Loaded portrait: ", path)
			return texture
		else:
			push_warning("[SpriteLoader] Failed to load portrait: ", path)
	return null


## Load shared tileset image.
## Format: 7 columns (tile types) × N rows (stages), each tile 16×16px.
## Column order: road(0), plain(1), mountain(2), water(3), neon(4), shrine(5), bridge(6).
## Row order: row 0=r1_pacifica, row 1=r2_eurozone, ...
## Path: res://assets/maps/tileset.png
static func load_tileset_image() -> Texture2D:
	var path: String = "res://assets/maps/tileset.png"
	if ResourceLoader.exists(path):
		var texture: Texture2D = load(path)
		if texture:
			print("[SpriteLoader] ✓ Loaded tileset: ", path)
			return texture
	print("[SpriteLoader] ✗ Tileset not found: ", path)
	return null


## Get tileset row index for a region_id
static func get_tileset_row(region_id: String) -> int:
	var row_map := {
		"r1_pacifica": 0, "r2_eurozone": 1, "r3_northrim": 2,
		"r4_southrim": 3, "r5_savanna": 4, "r6_desert": 5,
		"r7_indus": 6, "r8_oceanic": 7, "r9_nordglacial": 8,
		"r10_orbital": 9, "r11_nexal": 10,
	}
	return row_map.get(region_id, 0)


## Load battle background image (1280×720px single image per terrain type).
## Path: res://assets/maps/battle_bg/battle_bg_{terrain}.png
## terrain: "grass", "mountain", "river", "bridge", "road", "neon", "shrine", "plain"
static func load_battle_background(terrain: String) -> Texture2D:
	var path: String = "res://assets/maps/battle_bg/battle_bg_%s.png" % terrain
	if ResourceLoader.exists(path):
		var texture: Texture2D = load(path)
		if texture:
			print("[SpriteLoader] ✓ Loaded battle background: ", path)
			return texture
	# Fallback: try "grass" as default
	if terrain != "grass":
		var fallback_path: String = "res://assets/maps/battle_bg/battle_bg_grass.png"
		if ResourceLoader.exists(fallback_path):
			var texture: Texture2D = load(fallback_path)
			if texture:
				print("[SpriteLoader] ✓ Loaded battle background (fallback to grass): ", fallback_path)
				return texture
	print("[SpriteLoader] ✗ Battle background not found for terrain: ", terrain)
	return null


## Load castle sprite based on owner team
static func load_castle_sprite(owner_team: int) -> Texture2D:
	var suffix: String
	match owner_team:
		0: suffix = "player"
		1: suffix = "enemy"
		_: suffix = "neutral"

	var path: String = "res://assets/maps/castles/castle_%s.png" % suffix
	if ResourceLoader.exists(path):
		var texture: Texture2D = load(path)
		if texture:
			print("[SpriteLoader] Loaded castle sprite: ", path)
			return texture
		else:
			push_warning("[SpriteLoader] Failed to load castle sprite: ", path)
	return null


## Convert role string to folder name
static func get_role_folder(role: String) -> String:
	match role:
		"player": return "player"
		"boss": return "bosses"
		"boss_officer", "ally_general": return "generals"
		"npc": return "npc"
		_: return "generals"


## Convert region_id to folder name
static func get_region_folder(region_id: String) -> String:
	# "r1_pacifica" → "region1_pacifica"
	var parts: PackedStringArray = region_id.split("_")
	if parts.size() >= 2:
		var num: String = parts[0].substr(1)  # "r1" → "1"
		var name: String = parts[1]  # "pacifica"
		return "region%s_%s" % [num, name]
	return region_id


## Extract region name from region_id for tileset loading
static func get_region_name(region_id: String) -> String:
	# "r1_pacifica" → "1_pacifica"
	if region_id.begins_with("r"):
		return region_id.substr(1)  # Remove "r" prefix
	return region_id
