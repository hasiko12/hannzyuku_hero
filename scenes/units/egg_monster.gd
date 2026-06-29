class_name EggMonster
extends Node2D

signal monster_defeated(monster: EggMonster)
signal skill_used(monster: EggMonster, skill_name: String, damage: int)
signal turn_ended(monster: EggMonster)

@export var monster_name: String = "Test Monster"
@export var owner_team: int = 0  # Which team summoned this monster

# Stats
var max_hp: int = 100
var hp: int = 100
var attack: int = 40
var defense: int = 20
var speed: int = 10

# Skills: [name, power, accuracy, description]
var skills: Array = [
	{"name": "Tackle", "power": 30, "accuracy": 95, "desc": "Basic attack"},
	{"name": "Fire Breath", "power": 50, "accuracy": 80, "desc": "Fire damage"},
	{"name": "Mega Crush", "power": 80, "accuracy": 60, "desc": "Powerful but inaccurate"}
]

var is_defeated: bool = false
var current_turn: bool = false

# Sprite info for defeated state
var cached_monster_id: String = ""
var cached_region_folder: String = ""

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	pass


func initialize(data: Dictionary) -> void:
	if data.has("name"):
		monster_name = data.name
	if data.has("hp"):
		max_hp = data.hp
		hp = data.hp
	if data.has("attack"):
		attack = data.attack
	if data.has("defense"):
		defense = data.defense
	if data.has("speed"):
		speed = data.speed
	if data.has("skills"):
		skills = data.skills

	# Try to load sprite PNG if available
	_setup_sprite(data)


func use_skill(skill_index: int, target: General) -> Dictionary:
	skill_index = clampi(skill_index, 0, skills.size() - 1)
	if skills.is_empty():
		return {"skill_name": "None", "hit": false, "damage": 0, "critical": false}

	var skill: Dictionary = skills[skill_index]
	var result: Dictionary = {
		"skill_name": skill.name,
		"hit": false,
		"damage": 0,
		"critical": false
	}

	# Accuracy check
	var roll: int = randi() % 100
	if roll < skill.accuracy:
		result.hit = true
		# Damage calculation
		var base_damage: int = skill.power + attack
		var damage: int = maxi(1, base_damage - target.defense / 2)

		# Critical hit (10% chance)
		if randi() % 100 < 10:
			damage = int(damage * 1.5)
			result.critical = true

		result.damage = damage
		target.take_damage(damage, false)

	print(monster_name, " uses ", skill.name, "! ", "Hit: ", result.hit, " Damage: ", result.damage)
	skill_used.emit(self, skill.name, result.damage)
	return result


func take_damage(damage: int) -> void:
	var actual_damage: int = maxi(1, damage - defense / 3)
	hp -= actual_damage
	print(monster_name, " takes ", actual_damage, " damage! HP: ", hp, "/", max_hp)

	if hp <= 0:
		hp = 0
		is_defeated = true
		_switch_to_defeated_sprite()
		monster_defeated.emit(self)


func choose_ai_skill() -> int:
	# Simple AI: prefer stronger skills when HP is low
	if hp < max_hp * 0.3:
		# Desperate - use strongest skill
		return 2
	elif hp < max_hp * 0.6:
		# Use medium skill
		return 1
	else:
		# Use basic skill mostly, sometimes medium
		return 0 if randi() % 100 < 70 else 1


func get_skill_info(index: int) -> Dictionary:
	if index >= 0 and index < skills.size():
		return skills[index]
	return {}


func _setup_sprite(data: Dictionary) -> void:
	## Load PNG sprite if available for monster
	print("[EggMonster] _setup_sprite() called for monster: ", monster_name)

	# Get sprite node directly instead of relying on @onready
	var sprite_node: Sprite2D = get_node_or_null("Sprite2D")
	print("[EggMonster] sprite node exists: ", sprite_node != null)

	if not sprite_node:
		print("[EggMonster] ✗ sprite node is null, returning early")
		return

	# Try to get monster_id from data
	# For now, we use a name-to-id mapping since EggData doesn't have IDs
	var monster_id: String = _get_monster_id_from_name(monster_name)
	var region_id: String = data.get("region_id", "r1_pacifica")  # Default to region 1
	var region_folder: String = SpriteLoader.get_region_folder(region_id)

	# Cache for defeated sprite
	cached_monster_id = monster_id
	cached_region_folder = region_folder

	print("[EggMonster] About to call SpriteLoader with monster_id='", monster_id, "' region_id='", region_id, "'")

	# Try to load texture
	var texture: Texture2D = SpriteLoader.load_monster_sprite(monster_id, region_folder)
	if texture:
		sprite_node.texture = texture
		sprite_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		print("[EggMonster] ✓ Loaded sprite for ", monster_name, ": ", monster_id)
	else:
		# No PNG available, keep placeholder
		print("[EggMonster] ✗ No sprite PNG for ", monster_name, ", using placeholder")


func _switch_to_defeated_sprite() -> void:
	## Switch to defeated sprite when monster is defeated
	var sprite_node: Sprite2D = get_node_or_null("Sprite2D")
	if not sprite_node:
		return

	var defeated_texture: Texture2D = SpriteLoader.load_monster_sprite_defeated(cached_monster_id, cached_region_folder)
	if defeated_texture:
		sprite_node.texture = defeated_texture
		print("[EggMonster] Switched to defeated sprite for ", monster_name)
	else:
		# No defeated sprite available, maybe change modulate to show defeat
		sprite_node.modulate = Color(0.5, 0.5, 0.5, 0.7)  # Dim and semi-transparent
		print("[EggMonster] No defeated sprite, using visual effect")

	# Fade out animation
	var tween: Tween = create_tween()
	tween.tween_property(sprite_node, "modulate:a", 0.3, 1.2)  # Fade to 30% opacity over 1.2 seconds


func _get_monster_id_from_name(name: String) -> String:
	## Convert Japanese monster names to sprite IDs
	## This is a temporary solution until we add proper IDs to monster data
	var name_mapping: Dictionary = {
		"ネオン狐": "r1_neon_fox",
		"祭り太鼓ゴーレム": "r1_taiko_golem",
		"龍灯ドローン": "r1_dragon_drone",
		"海霧クラゲ": "r1_jellyfish",
		"竹林ブレードマン": "r1_bamboo_blade",
		"壊れたドローン": "broken_drone",
	}

	return name_mapping.get(name, "unknown_monster")
