class_name EggData
extends RefCounted

# Egg freshness levels
const FRESHNESS_IKI: int = 3      # イキ (fresh)
const FRESHNESS_HANJUKU: int = 2  # 半熟 (half-cooked)
const FRESHNESS_KANJUKU: int = 1  # 完熟 (fully cooked)
const FRESHNESS_FUHAI: int = 0    # 腐敗 (rotten)

# Summon result probabilities by freshness
const EGG_PROBABILITY := {
	3: {"super": 0.3, "normal": 0.6, "fail": 0.1},  # イキ
	2: {"super": 0.1, "normal": 0.7, "fail": 0.2},  # 半熟
	1: {"super": 0.0, "normal": 0.5, "fail": 0.5},  # 完熟
	0: {"super": 0.0, "normal": 0.0, "fail": 1.0}   # 腐敗
}

# Region 1 Pacifica Legion database
const MONSTERS := {
	"r1_neon_fox": {
		"name": "ネオン狐",
		"hp": 120,
		"attack": 40,
		"defense": 15,
		"speed": 20,
		"tier": "normal",
		"element": "tech",
		"skills": [
			{"name": "ネオンスラッシュ", "power": 30, "accuracy": 95, "desc": "素早い斬撃。回避無視"},
			{"name": "データバイト", "power": 45, "accuracy": 85, "desc": "電脳の牙で噛みつく"},
			{"name": "コードラッシュ", "power": 60, "accuracy": 70, "desc": "高速連撃"}
		]
	},
	"r1_bamboo_blade": {
		"name": "竹林ブレードマン",
		"hp": 180,
		"attack": 55,
		"defense": 25,
		"speed": 15,
		"tier": "super",
		"element": "wind",
		"skills": [
			{"name": "竹刃斬り", "power": 35, "accuracy": 95, "desc": "鋭い竹の刃"},
			{"name": "疾風の太刀", "power": 55, "accuracy": 80, "desc": "風を纏う一閃"},
			{"name": "竹林乱舞", "power": 80, "accuracy": 60, "desc": "森林で攻撃力2倍"}
		]
	},
	"r1_dragon_drone": {
		"name": "龍灯ドローン",
		"hp": 80,
		"attack": 60,
		"defense": 5,
		"speed": 25,
		"tier": "normal",
		"element": "fire",
		"skills": [
			{"name": "提灯チャージ", "power": 25, "accuracy": 95, "desc": "突進攻撃"},
			{"name": "火炎噴射", "power": 45, "accuracy": 80, "desc": "炎を吐く"},
			{"name": "自爆特攻", "power": 90, "accuracy": 55, "desc": "即時大ダメージ。自滅"}
		]
	},
	"r1_jellyfish": {
		"name": "海霧クラゲ",
		"hp": 100,
		"attack": 20,
		"defense": 30,
		"speed": 5,
		"tier": "normal",
		"element": "water",
		"skills": [
			{"name": "霧散布", "power": 10, "accuracy": 100, "desc": "視界を奪う"},
			{"name": "触手ショック", "power": 30, "accuracy": 85, "desc": "麻痺効果"},
			{"name": "深海の霧", "power": 20, "accuracy": 90, "desc": "移動速度-30%"}
		]
	},
	"r1_taiko_golem": {
		"name": "祭り太鼓ゴーレム",
		"hp": 200,
		"attack": 30,
		"defense": 40,
		"speed": 5,
		"tier": "super",
		"element": "earth",
		"skills": [
			{"name": "太鼓の一撃", "power": 30, "accuracy": 90, "desc": "重い一打"},
			{"name": "祭囃子", "power": 15, "accuracy": 100, "desc": "味方ATK+15%"},
			{"name": "地響き乱打", "power": 60, "accuracy": 70, "desc": "範囲攻撃"}
		]
	},
	"broken_drone": {
		"name": "壊れたドローン",
		"hp": 40,
		"attack": 5,
		"defense": 5,
		"speed": 1,
		"tier": "fail",
		"element": "tech",
		"skills": [
			{"name": "スパーク", "power": 5, "accuracy": 100, "desc": "火花が散る"},
			{"name": "煙幕", "power": 10, "accuracy": 90, "desc": "煙を撒く"},
			{"name": "暴走自爆", "power": 30, "accuracy": 50, "desc": "制御不能で自爆"}
		]
	}
}


static func roll_summon(freshness: int, luck_bonus: float = 0.0) -> String:
	var probs: Dictionary = EGG_PROBABILITY.get(freshness, EGG_PROBABILITY[0])

	var roll := randf()
	var super_chance: float = probs.super + luck_bonus
	var normal_chance: float = probs.normal

	if roll < super_chance:
		return "super"
	elif roll < super_chance + normal_chance:
		return "normal"
	else:
		return "fail"


static func get_random_monster(tier: String) -> Dictionary:
	var candidates: Array = []

	for key in MONSTERS:
		var monster: Dictionary = MONSTERS[key]
		if monster.tier == tier:
			candidates.append(monster)

	if candidates.is_empty():
		return MONSTERS["broken_drone"].duplicate(true)  # Deep copy

	return candidates[randi() % candidates.size()].duplicate(true)  # Deep copy


static func summon_monster(freshness: int, luck_bonus: float = 0.0) -> Dictionary:
	var tier: String = roll_summon(freshness, luck_bonus)
	var monster: Dictionary = get_random_monster(tier)
	print("Egg summon! Freshness: ", freshness, " -> Tier: ", tier, " -> ", monster.name)
	return monster
