class_name SummonResolver
extends RefCounted

## Code of Planet Summon System
## Handles code type mechanics and monster summoning with degradation

# Code type definitions
enum CodeType {
	ALPHA,      # 最新鋭 - レア出やすい、すぐ劣化
	BETA,       # 安定版 - バランス良好
	LEGACY,     # レガシー - 確実だが平凡
	OVERCLOCK,  # 限界突破 - 超強力だが暴走リスク
	CORRUPT     # 壊れた - 弱体化、劣化終点
}

const CODE_TYPE_NAMES := {
	CodeType.ALPHA: "alpha",
	CodeType.BETA: "beta",
	CodeType.LEGACY: "legacy",
	CodeType.OVERCLOCK: "overclock",
	CodeType.CORRUPT: "corrupt"
}

const CODE_TYPE_FROM_STRING := {
	"alpha": CodeType.ALPHA,
	"beta": CodeType.BETA,
	"legacy": CodeType.LEGACY,
	"overclock": CodeType.OVERCLOCK,
	"corrupt": CodeType.CORRUPT
}

# Code type display info
const CODE_DISPLAY := {
	CodeType.ALPHA: {"label": "[α]", "color": Color.GREEN, "text_ja": "αコード展開…高精度スキャン！"},
	CodeType.BETA: {"label": "[β]", "color": Color.DODGER_BLUE, "text_ja": "βコード展開…安定スキャン"},
	CodeType.LEGACY: {"label": "[旧]", "color": Color.YELLOW, "text_ja": "レガシーコード起動…古いが確実だ"},
	CodeType.OVERCLOCK: {"label": "[OC]", "color": Color.RED, "text_ja": "オーバークロック！！限界突破スキャン！"},
	CodeType.CORRUPT: {"label": "[×]", "color": Color.GRAY, "text_ja": "コード破損…ノイズが…"}
}

# Initial code uses by type
const INITIAL_CODE_USES := {
	CodeType.ALPHA: 2,
	CodeType.BETA: 3,
	CodeType.LEGACY: 5,
	CodeType.OVERCLOCK: 1,
	CodeType.CORRUPT: 999  # Infinite, doesn't degrade further
}

# Base rarity rates (must sum to 1.0)
const BASE_RARITY_RATES := {
	"common": 0.60,
	"uncommon": 0.25,
	"rare": 0.12,
	"legendary": 0.03
}


## Initialize code type fields for a general based on their type
static func init_code_for_general(general_data: Dictionary) -> void:
	var general_type: String = general_data.get("type", "balance")
	var code_type: CodeType = _get_initial_code_type(general_type)

	general_data["code_type"] = CODE_TYPE_NAMES[code_type]
	general_data["code_uses"] = INITIAL_CODE_USES[code_type]
	general_data["code_original"] = CODE_TYPE_NAMES[code_type]

	# Rio (player) always gets beta
	if general_data.get("id") == "rio":
		general_data["code_type"] = "beta"
		general_data["code_uses"] = 3
		general_data["code_original"] = "beta"


## Determine initial code type based on general's type or category
static func _get_initial_code_type(general_type: String) -> CodeType:
	match general_type:
		"summon": return CodeType.ALPHA
		"balance": return CodeType.BETA
		"defense": return CodeType.LEGACY
		"combat": return CodeType.OVERCLOCK
		"speed": return CodeType.BETA
		"support": return CodeType.ALPHA
		"random": return [CodeType.ALPHA, CodeType.BETA, CodeType.LEGACY, CodeType.OVERCLOCK][randi() % 4]
		# Legacy category mappings (for compatibility)
		"player": return CodeType.BETA  # Rio uses beta
		"boss": return CodeType.BETA    # Bosses use beta by default
		_: return CodeType.BETA


## Main summon resolution function
## Returns: Dictionary with monster data or special results (failed, overclocked)
static func resolve_summon(region_id: String, general_data: Dictionary) -> Dictionary:
	var code_type_str: String = general_data.get("code_type", "beta")
	var code_type: CodeType = CODE_TYPE_FROM_STRING.get(code_type_str, CodeType.BETA)
	var summon_luck: float = general_data.get("egg_luck", 0.0)

	# 1. Get base rarity rates
	var rates: Dictionary = BASE_RARITY_RATES.duplicate(true)  # Deep copy

	# 2. Apply code type modifiers
	rates = apply_code_modifier(rates, code_type)

	# 3. Apply summon luck bonus
	rates = apply_luck_modifier(rates, summon_luck)

	# 4. Check for special conditions

	# CORRUPT: 50% chance to fail completely
	if code_type == CodeType.CORRUPT:
		if randf() < 0.5:
			return {
				"failed": true,
				"reason": "コード破損…召喚失敗",
				"code_type": code_type_str
			}

	# OVERCLOCK: 20% chance to go berserk
	if code_type == CodeType.OVERCLOCK:
		if randf() < 0.2:
			return {
				"overclocked": true,
				"reason": "警告！コード暴走！制御不能！",
				"code_type": code_type_str
			}

	# 5. Roll for rarity tier
	var rarity: String = roll_rarity(rates)

	# 6. Select monster from region pool
	var monster: Dictionary = pick_monster(region_id, rarity, general_data)

	# 7. Degrade code (reduce uses, potentially change type)
	degrade_code(general_data)

	monster["code_type"] = code_type_str
	monster["rarity_rolled"] = rarity

	return monster


## Apply code type modifiers to rarity rates
static func apply_code_modifier(rates: Dictionary, code_type: CodeType) -> Dictionary:
	var modified := rates.duplicate(true)  # Deep copy

	match code_type:
		CodeType.ALPHA:
			# rare率 +10%, legendary率 +3%
			modified["rare"] += 0.10
			modified["legendary"] += 0.03

		CodeType.BETA:
			# uncommon率 +5%
			modified["uncommon"] += 0.05

		CodeType.LEGACY:
			# common率 +15%
			modified["common"] += 0.15

		CodeType.OVERCLOCK:
			# legendary率 +5%
			modified["legendary"] += 0.05

		CodeType.CORRUPT:
			# 全て半減
			for key in modified:
				modified[key] *= 0.5

	# Normalize to sum to 1.0
	var total := 0.0
	for key in modified:
		total += modified[key]

	if total > 0:
		for key in modified:
			modified[key] /= total

	return modified


## Apply summon luck bonus
static func apply_luck_modifier(rates: Dictionary, summon_luck: float) -> Dictionary:
	var modified := rates.duplicate(true)  # Deep copy

	# Positive luck boosts higher rarities
	# Negative luck boosts lower rarities
	if summon_luck > 0:
		modified["legendary"] += summon_luck * 0.02
		modified["rare"] += summon_luck * 0.05
		modified["uncommon"] += summon_luck * 0.03
	else:
		modified["common"] += abs(summon_luck) * 0.10

	# Normalize
	var total := 0.0
	for key in modified:
		total += modified[key]

	if total > 0:
		for key in modified:
			modified[key] /= total

	return modified


## Roll for rarity tier based on rates
static func roll_rarity(rates: Dictionary) -> String:
	var roll := randf()
	var cumulative := 0.0

	# Order: legendary, rare, uncommon, common
	var order := ["legendary", "rare", "uncommon", "common"]

	for rarity in order:
		cumulative += rates.get(rarity, 0.0)
		if roll < cumulative:
			return rarity

	return "common"


## Pick a monster from the region's pool based on rarity
static func pick_monster(region_id: String, rarity: String, general_data: Dictionary) -> Dictionary:
	# Use egg_data.gd for now (Region 1 only)
	# TODO: Expand to use monsters.json for all regions

	# Map rarity to egg_data tier
	var tier: String
	match rarity:
		"legendary", "rare":
			tier = "super"
		"uncommon", "common":
			tier = "normal"
		_:
			tier = "normal"

	# Use EggData for now (already returns deep copy)
	var monster := EggData.get_random_monster(tier)

	# If fail conditions, force broken_drone
	if rarity == "fail" or (general_data.get("code_type") == "corrupt" and randf() < 0.3):
		monster = EggData.MONSTERS.get("broken_drone", monster).duplicate(true)  # Deep copy

	return monster


## Degrade code: reduce uses, potentially change type
static func degrade_code(general_data: Dictionary) -> void:
	var code_type_str: String = general_data.get("code_type", "beta")
	var code_type: CodeType = CODE_TYPE_FROM_STRING.get(code_type_str, CodeType.BETA)
	var code_uses: int = general_data.get("code_uses", 1)

	# Reduce uses
	code_uses -= 1
	general_data["code_uses"] = code_uses

	# If uses depleted, degrade to next type
	if code_uses <= 0:
		var new_type: CodeType
		match code_type:
			CodeType.ALPHA:
				new_type = CodeType.BETA
			CodeType.BETA:
				new_type = CodeType.LEGACY
			CodeType.LEGACY:
				new_type = CodeType.CORRUPT
			CodeType.OVERCLOCK:
				new_type = CodeType.CORRUPT
			CodeType.CORRUPT:
				# Already at bottom, don't degrade further
				new_type = CodeType.CORRUPT

		general_data["code_type"] = CODE_TYPE_NAMES[new_type]
		general_data["code_uses"] = INITIAL_CODE_USES[new_type]

		print("Code degraded: ", code_type_str, " -> ", CODE_TYPE_NAMES[new_type])


## Restore code to original type (used for refresh events)
static func restore_code(general_data: Dictionary) -> void:
	var original_type: String = general_data.get("code_original", "beta")
	var code_type: CodeType = CODE_TYPE_FROM_STRING.get(original_type, CodeType.BETA)

	general_data["code_type"] = original_type
	general_data["code_uses"] = INITIAL_CODE_USES[code_type]

	print("Code restored: ", general_data.get("id", "unknown"), " -> ", original_type)


## Restore code for all generals in an array
static func restore_all_codes(general_list: Array) -> void:
	for general_data in general_list:
		if general_data is Dictionary:
			restore_code(general_data)


## Partially restore code uses (used for shrine/temple effects)
static func restore_code_uses(general_data: Dictionary, amount: int = 1) -> void:
	var code_type_str: String = general_data.get("code_type", "beta")
	var code_type: CodeType = CODE_TYPE_FROM_STRING.get(code_type_str, CodeType.BETA)
	var max_uses: int = INITIAL_CODE_USES[code_type]
	var current_uses: int = general_data.get("code_uses", 1)

	general_data["code_uses"] = mini(current_uses + amount, max_uses)


## Get display info for code type
static func get_code_display(code_type_str: String) -> Dictionary:
	var code_type: CodeType = CODE_TYPE_FROM_STRING.get(code_type_str, CodeType.BETA)
	return CODE_DISPLAY.get(code_type, CODE_DISPLAY[CodeType.BETA])


## Get code type label with uses count
static func get_code_label_with_uses(general_data: Dictionary) -> String:
	var code_type_str: String = general_data.get("code_type", "beta")
	var code_uses: int = general_data.get("code_uses", 0)
	var display: Dictionary = get_code_display(code_type_str)

	return "%s 残%d" % [display["label"], code_uses]
