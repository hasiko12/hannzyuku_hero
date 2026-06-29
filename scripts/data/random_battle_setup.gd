class_name RandomBattleSetup
extends RefCounted

## Utility class for generating random battle configurations
## Used for testing and quick play modes

# Category weights for random general selection (excluding player)
const CATEGORY_WEIGHTS := {
	"combat": 0.35,
	"summon": 0.25,
	"speed": 0.25,
	"boss": 0.15
}

# Generals by category with their stats — Code of Planet characters
const GENERALS := {
	"rio": {
		"id": "rio",
		"name": "Rio",
		"name_ja": "リオ",
		"category": "player",
		"type": "balance",
		"attack": 50, "defense": 40, "hp": 100,
		"max_troops": 30, "speed": 100.0, "egg_luck": 0.20
	},
	"off_kirisame": {
		"id": "off_kirisame",
		"name": "Kirisame",
		"name_ja": "キリサメ",
		"category": "speed",
		"type": "speed",
		"attack": 60, "defense": 30, "hp": 100,
		"max_troops": 25, "speed": 110.0, "egg_luck": 0.10
	},
	"boss_zenkai": {
		"id": "boss_zenkai",
		"name": "Zen-Kai",
		"name_ja": "ゼン＝カイ",
		"category": "boss",
		"type": "balance",
		"attack": 65, "defense": 45, "hp": 130,
		"max_troops": 40, "speed": 110.0, "egg_luck": 0.10
	},
	"off_haguruma": {
		"id": "off_haguruma",
		"name": "Haguruma",
		"name_ja": "ハグルマ",
		"category": "combat",
		"type": "combat",
		"attack": 55, "defense": 40, "hp": 110,
		"max_troops": 35, "speed": 100.0, "egg_luck": 0.0
	},
	"off_yakihara": {
		"id": "off_yakihara",
		"name": "Yakihara",
		"name_ja": "ヤキハラ",
		"category": "combat",
		"type": "combat",
		"attack": 80, "defense": 15, "hp": 90,
		"max_troops": 25, "speed": 100.0, "egg_luck": -0.10
	},
	"off_neongeisha": {
		"id": "off_neongeisha",
		"name": "Neon Geisha",
		"name_ja": "ネオン・ゲイシャ",
		"category": "summon",
		"type": "summon",
		"attack": 35, "defense": 35, "hp": 80,
		"max_troops": 20, "speed": 100.0, "egg_luck": 0.35
	}
}

const CATEGORY_MEMBERS := {
	"player": ["rio"],
	"speed": ["off_kirisame"],
	"combat": ["off_haguruma", "off_yakihara"],
	"summon": ["off_neongeisha"],
	"boss": ["boss_zenkai"]
}

# Egg types with their properties
const EGG_TYPES := {
	"normal_egg": {
		"id": "normal_egg",
		"name": "Normal Egg",
		"name_ja": "ノーマルエッグ",
		"monster_pool": "normal",
		"freshness": 3,
		"super_rate_bonus": 0.0,
		"fail_rate_modifier": 0.0
	},
	"fire_egg": {
		"id": "fire_egg",
		"name": "Fire Egg",
		"name_ja": "ファイアエッグ",
		"monster_pool": "fire",
		"freshness": 3,
		"super_rate_bonus": 0.05,
		"fail_rate_modifier": 0.0
	},
	"ice_egg": {
		"id": "ice_egg",
		"name": "Ice Egg",
		"name_ja": "アイスエッグ",
		"monster_pool": "ice",
		"freshness": 3,
		"super_rate_bonus": 0.05,
		"fail_rate_modifier": 0.0
	},
	"gold_egg": {
		"id": "gold_egg",
		"name": "Gold Egg",
		"name_ja": "ゴールドエッグ",
		"monster_pool": "gold",
		"freshness": 2,
		"super_rate_bonus": 0.2,
		"fail_rate_modifier": 0.0
	},
	"dark_egg": {
		"id": "dark_egg",
		"name": "Dark Egg",
		"name_ja": "ダークエッグ",
		"monster_pool": "dark",
		"freshness": 3,
		"super_rate_bonus": 0.15,
		"fail_rate_modifier": 0.15
	},
	"eggman_egg": {
		"id": "eggman_egg",
		"name": "Eggman's Egg",
		"name_ja": "エッグマンのたまご",
		"monster_pool": "eggman",
		"freshness": 1,
		"super_rate_bonus": -1.0,
		"fail_rate_modifier": 1.0
	}
}

# Egg weights for random selection (excluding eggman_egg from normal pool)
const EGG_WEIGHTS := {
	"normal_egg": 0.40,
	"fire_egg": 0.15,
	"ice_egg": 0.15,
	"gold_egg": 0.10,
	"dark_egg": 0.15,
	"eggman_egg": 0.05
}

# Preferred eggs by general category
const CATEGORY_EGG_PREFERENCES := {
	"player": ["normal_egg", "fire_egg", "ice_egg", "gold_egg"],
	"speed": ["normal_egg", "ice_egg"],
	"combat": ["normal_egg", "fire_egg"],
	"summon": ["gold_egg", "normal_egg", "fire_egg", "ice_egg"],
	"boss": ["fire_egg", "dark_egg", "gold_egg"]
}


## Returns a random general based on category weights
## Excludes hero category by default (use include_hero=true for player)
static func get_random_general(include_hero: bool = false) -> Dictionary:
	var roll := randf()
	var cumulative := 0.0
	var selected_category := "balance"

	# Build category list
	var categories := CATEGORY_WEIGHTS.duplicate()
	if not include_hero:
		# Hero is always excluded from random enemy selection
		pass

	# Roll for category
	for category in categories:
		cumulative += categories[category]
		if roll < cumulative:
			selected_category = category
			break

	# Get random general from category
	var members: Array = CATEGORY_MEMBERS[selected_category]
	var selected_id: String = members[randi() % members.size()]

	return GENERALS[selected_id].duplicate()


## Returns the hero general (for player)
static func get_hero_general() -> Dictionary:
	return GENERALS["rio"].duplicate()


## Returns a general by ID with code type initialized
static func get_general_by_id(general_id: String) -> Dictionary:
	var gen_data: Dictionary
	if GENERALS.has(general_id):
		gen_data = GENERALS[general_id].duplicate(true)  # Deep copy
	else:
		gen_data = GENERALS["rio"].duplicate(true)  # Deep copy

	# Initialize code type if not already set
	if not gen_data.has("code_type"):
		SummonResolver.init_code_for_general(gen_data)

	return gen_data


## Returns a random egg for a general based on their category
## Egg-specialized generals get better eggs more often
static func get_random_egg_for_general(general: Dictionary) -> Dictionary:
	var category: String = general.get("category", "balance")
	var preferred_eggs: Array = CATEGORY_EGG_PREFERENCES.get(category, ["normal_egg"])

	# 70% chance to get a preferred egg, 30% any egg
	if randf() < 0.7:
		var egg_id: String = preferred_eggs[randi() % preferred_eggs.size()]
		return EGG_TYPES[egg_id].duplicate()
	else:
		return get_random_egg()


## Returns a completely random egg based on weights
static func get_random_egg() -> Dictionary:
	var roll := randf()
	var cumulative := 0.0
	var selected_egg := "normal_egg"

	for egg_id in EGG_WEIGHTS:
		cumulative += EGG_WEIGHTS[egg_id]
		if roll < cumulative:
			selected_egg = egg_id
			break

	return EGG_TYPES[selected_egg].duplicate()


## Returns an egg by ID
static func get_egg_by_id(egg_id: String) -> Dictionary:
	if EGG_TYPES.has(egg_id):
		return EGG_TYPES[egg_id].duplicate()
	return EGG_TYPES["normal_egg"].duplicate()


## Generates a random battle pair for testing
## Returns: {ally: {general, egg}, enemy: {general, egg}}
static func generate_random_battle_pair() -> Dictionary:
	var ally_general := get_hero_general()
	var ally_egg := get_random_egg_for_general(ally_general)

	var enemy_general := get_random_general(false)
	var enemy_egg := get_random_egg_for_general(enemy_general)

	return {
		"ally": {
			"general": ally_general,
			"egg": ally_egg
		},
		"enemy": {
			"general": enemy_general,
			"egg": enemy_egg
		}
	}


## Generates a random vs random battle (for AI vs AI testing)
static func generate_random_vs_random() -> Dictionary:
	var ally_general := get_random_general(true)
	var ally_egg := get_random_egg_for_general(ally_general)

	var enemy_general := get_random_general(false)
	# Ensure different generals
	while enemy_general.id == ally_general.id:
		enemy_general = get_random_general(false)
	var enemy_egg := get_random_egg_for_general(enemy_general)

	return {
		"ally": {
			"general": ally_general,
			"egg": ally_egg
		},
		"enemy": {
			"general": enemy_general,
			"egg": enemy_egg
		}
	}


## Prints battle pair info (for debugging)
static func print_battle_pair(pair: Dictionary) -> void:
	print("=== Battle Setup ===")
	print("ALLY: ", pair.ally.general.name_ja, " (", pair.ally.general.category, ")")
	print("  ATK:", pair.ally.general.attack, " DEF:", pair.ally.general.defense)
	print("  Egg Luck:", pair.ally.general.egg_luck)
	print("  Egg: ", pair.ally.egg.name_ja)
	print("")
	print("ENEMY: ", pair.enemy.general.name_ja, " (", pair.enemy.general.category, ")")
	print("  ATK:", pair.enemy.general.attack, " DEF:", pair.enemy.general.defense)
	print("  Egg Luck:", pair.enemy.general.egg_luck)
	print("  Egg: ", pair.enemy.egg.name_ja)
	print("====================")


## Calculate effective super rate for an egg considering general's luck
static func calculate_super_rate(egg: Dictionary, general: Dictionary, freshness: int) -> float:
	var base_rates := {
		3: 0.30,  # Fresh
		2: 0.10,  # Half-cooked
		1: 0.00,  # Fully cooked
		0: 0.00   # Rotten
	}

	var base_rate: float = base_rates.get(freshness, 0.0)
	var egg_bonus: float = egg.get("super_rate_bonus", 0.0)
	var luck_bonus: float = general.get("egg_luck", 0.0)

	return clampf(base_rate + egg_bonus + luck_bonus, 0.0, 0.9)


## Calculate effective fail rate for an egg
static func calculate_fail_rate(egg: Dictionary, freshness: int) -> float:
	var base_rates := {
		3: 0.10,  # Fresh
		2: 0.20,  # Half-cooked
		1: 0.50,  # Fully cooked
		0: 1.00   # Rotten
	}

	var base_rate: float = base_rates.get(freshness, 1.0)
	var fail_modifier: float = egg.get("fail_rate_modifier", 0.0)

	return clampf(base_rate + fail_modifier, 0.0, 1.0)


# ===========================================
# FIXED BATTLE PRESETS
# ===========================================

## Fixed pairings: general_id -> egg_id
const FIXED_GENERAL_EGGS := {
	"rio": "gold_egg",
	"off_kirisame": "ice_egg",
	"boss_zenkai": "fire_egg",
	"off_haguruma": "normal_egg",
	"off_yakihara": "dark_egg",
	"off_neongeisha": "gold_egg"
}

## Preset battle matchups for testing
const BATTLE_PRESETS := {
	"tutorial": {
		"name": "Tutorial",
		"name_ja": "チュートリアル",
		"ally_id": "rio",
		"enemy_id": "off_haguruma",
		"description": "Easy battle for beginners"
	},
	"combat_test": {
		"name": "Combat Test",
		"name_ja": "戦闘特化テスト",
		"ally_id": "rio",
		"enemy_id": "off_yakihara",
		"description": "Test against high ATK enemy"
	},
	"summon_test": {
		"name": "Summon Test",
		"name_ja": "召喚特化テスト",
		"ally_id": "rio",
		"enemy_id": "off_neongeisha",
		"description": "Test against high summon luck enemy"
	},
	"boss_battle": {
		"name": "Boss Battle",
		"name_ja": "ボス戦",
		"ally_id": "rio",
		"enemy_id": "boss_zenkai",
		"description": "Battle against Overseer Zen-Kai"
	},
	"officer_clash": {
		"name": "Officer Clash",
		"name_ja": "幹部対決",
		"ally_id": "off_kirisame",
		"enemy_id": "off_yakihara",
		"description": "Speed vs Firepower"
	}
}


## Generate a fixed battle pair with preset general and egg assignments
static func generate_fixed_battle_pair(ally_id: String, enemy_id: String) -> Dictionary:
	var ally_general := get_general_by_id(ally_id)
	var ally_egg := get_egg_by_id(FIXED_GENERAL_EGGS.get(ally_id, "normal_egg"))

	var enemy_general := get_general_by_id(enemy_id)
	var enemy_egg := get_egg_by_id(FIXED_GENERAL_EGGS.get(enemy_id, "normal_egg"))

	return {
		"ally": {
			"general": ally_general,
			"egg": ally_egg
		},
		"enemy": {
			"general": enemy_general,
			"egg": enemy_egg
		}
	}


## Generate battle from preset name
static func generate_preset_battle(preset_name: String) -> Dictionary:
	if not BATTLE_PRESETS.has(preset_name):
		return generate_random_battle_pair()

	var preset: Dictionary = BATTLE_PRESETS[preset_name]
	return generate_fixed_battle_pair(preset.ally_id, preset.enemy_id)


## Get list of available preset names
static func get_preset_list() -> Array:
	return BATTLE_PRESETS.keys()


## Get preset info by name
static func get_preset_info(preset_name: String) -> Dictionary:
	if BATTLE_PRESETS.has(preset_name):
		return BATTLE_PRESETS[preset_name].duplicate()
	return {}
