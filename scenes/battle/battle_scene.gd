extends Node2D

signal battle_started(ally_general: General, enemy_general: General)
signal unit_collided(unit_a: General, unit_b: General)
signal damage_dealt(target: General, damage: int)
signal general_defeated(unit: General)
signal battle_ended(winner: int)
signal egg_summoned(summoner: General, monster: EggMonster)

const GeneralScene = preload("res://scenes/units/general.tscn")
const EggMonsterScene = preload("res://scenes/units/egg_monster.tscn")

# Battle field boundaries
const LEFT_WALL: float = 100.0
const RIGHT_WALL: float = 1180.0
const BASE_KNOCKBACK: float = 200.0

# Battle modes
enum BattleMode { MODE_SELECT, NORMAL, EGG_BATTLE }
var current_mode: BattleMode = BattleMode.MODE_SELECT

# Control modes
var is_auto_battle: bool = false

@onready var ally_spawn: Marker2D = $BattleField/AllySpawnPoint
@onready var enemy_spawn: Marker2D = $BattleField/EnemySpawnPoint
@onready var units_container: Node2D = $BattleField/Units
@onready var monsters_container: Node2D = $BattleField/Monsters
@onready var ally_status: Control = $UI/AllyStatus
@onready var enemy_status: Control = $UI/EnemyStatus
@onready var monster_status: Control = $UI/MonsterStatus
@onready var mash_indicator: ProgressBar = $UI/MashIndicator
@onready var mash_label: Label = $UI/MashLabel
@onready var battle_log: Label = $UI/BattleLog
@onready var command_ui: CommandUI = $UI/CommandUI
@onready var mode_select_ui: ModeSelectUI = $UI/ModeSelectUI
@onready var ally_ai: GeneralAIBrain = $AllyAI
@onready var enemy_ai: GeneralAIBrain = $EnemyAI

var ally_general: General
var enemy_general: General
var battle_active: bool = false
var collision_cooldown: float = 0.0

# Battle setup data
var ally_data: Dictionary = {}
var enemy_data: Dictionary = {}
var ally_egg_data: Dictionary = {}
var enemy_egg_data: Dictionary = {}
var battle_setup_type: String = "random"
var battle_preset_name: String = ""

# Egg battle state
var active_monster: EggMonster = null
var monster_summoner: General = null
var monster_target: General = null
var is_player_turn: bool = true
var enemy_used_egg: bool = false
var player_egg_freshness: int = 3
var summoning_in_progress: bool = false

# Battle BGM
var _battle_bgm_player: AudioStreamPlayer = null

# Battle background image (null = use procedural _draw())
var _bg_sprite: Sprite2D = null


func _ready() -> void:
	# Try to load battle background PNG, fallback to procedural drawing
	_setup_battle_background()

	command_ui.command_selected.connect(_on_command_selected)
	mode_select_ui.mode_selected.connect(_on_mode_selected)
	mode_select_ui.battle_setup_selected.connect(_on_battle_setup_selected)
	mash_indicator.max_value = 120

	# Check if battle was triggered from world map
	if GameManager.has_battle_data():
		_start_from_world_map()
	else:
		mode_select_ui.show_selection()
		_log("Select Battle Setup")


func _draw() -> void:
	# Skip procedural drawing if background image is loaded
	if _bg_sprite != null:
		return

	var terrain: String = GameManager.battle_terrain
	var ground_y: float = 360.0  # BattleField y position

	match terrain:
		"mountain":
			# Sky
			draw_rect(Rect2(0, 0, 1280, ground_y), Color(0.4, 0.45, 0.55))
			# Ground
			draw_rect(Rect2(0, ground_y, 1280, 360), Color(0.35, 0.28, 0.2))
			# Mountain silhouettes (background)
			_draw_battle_triangle(Vector2(100, ground_y), Vector2(0, ground_y - 120), Vector2(200, ground_y), Color(0.3, 0.25, 0.2))
			_draw_battle_triangle(Vector2(350, ground_y), Vector2(250, ground_y - 180), Vector2(500, ground_y), Color(0.28, 0.22, 0.18))
			_draw_battle_triangle(Vector2(700, ground_y), Vector2(600, ground_y - 150), Vector2(850, ground_y), Color(0.3, 0.25, 0.2))
			_draw_battle_triangle(Vector2(1000, ground_y), Vector2(900, ground_y - 200), Vector2(1180, ground_y), Color(0.28, 0.22, 0.18))
			# Snow caps
			_draw_battle_triangle(Vector2(250, ground_y - 180), Vector2(230, ground_y - 140), Vector2(270, ground_y - 140), Color(0.85, 0.85, 0.9, 0.7))
			_draw_battle_triangle(Vector2(900, ground_y - 200), Vector2(875, ground_y - 155), Vector2(925, ground_y - 155), Color(0.85, 0.85, 0.9, 0.7))
			# Rocky ground details
			draw_rect(Rect2(50, ground_y + 20, 120, 8), Color(0.4, 0.32, 0.25, 0.5))
			draw_rect(Rect2(400, ground_y + 40, 80, 6), Color(0.4, 0.32, 0.25, 0.5))
			draw_rect(Rect2(900, ground_y + 15, 100, 7), Color(0.4, 0.32, 0.25, 0.5))
		"river":
			# Sky
			draw_rect(Rect2(0, 0, 1280, ground_y), Color(0.55, 0.7, 0.85))
			# Water ground
			draw_rect(Rect2(0, ground_y, 1280, 360), Color(0.15, 0.35, 0.6))
			# Water wave lines
			for i in range(5):
				var wy: float = ground_y + 30 + i * 50
				draw_line(Vector2(0, wy), Vector2(1280, wy), Color(0.2, 0.45, 0.7, 0.4), 2.0)
			# Riverbank strips
			draw_rect(Rect2(0, ground_y - 5, 1280, 10), Color(0.3, 0.5, 0.3))
		"bridge":
			# Sky
			draw_rect(Rect2(0, 0, 1280, ground_y - 40), Color(0.55, 0.7, 0.85))
			# Water underneath
			draw_rect(Rect2(0, ground_y - 40, 1280, 400), Color(0.15, 0.35, 0.6))
			# Water wave lines
			for i in range(4):
				var wy: float = ground_y + 40 + i * 60
				draw_line(Vector2(0, wy), Vector2(1280, wy), Color(0.2, 0.45, 0.7, 0.4), 2.0)
			# Bridge platform
			draw_rect(Rect2(0, ground_y - 20, 1280, 40), Color(0.5, 0.32, 0.15))
			draw_rect(Rect2(0, ground_y - 20, 1280, 40), Color(0.6, 0.42, 0.25), false, 3.0)
			# Bridge planks
			for i in range(20):
				var px: float = i * 66.0
				draw_line(Vector2(px, ground_y - 18), Vector2(px, ground_y + 18), Color(0.45, 0.28, 0.12, 0.4), 2.0)
			# Bridge rails
			draw_rect(Rect2(0, ground_y - 24, 1280, 6), Color(0.55, 0.35, 0.18))
			draw_rect(Rect2(0, ground_y + 18, 1280, 6), Color(0.55, 0.35, 0.18))
		"road":
			# Sky
			draw_rect(Rect2(0, 0, 1280, ground_y), Color(0.55, 0.7, 0.85))
			# Ground
			draw_rect(Rect2(0, ground_y, 1280, 360), Color(0.45, 0.38, 0.25))
			# Road surface
			draw_rect(Rect2(0, ground_y - 8, 1280, 16), Color(0.55, 0.45, 0.3))
			draw_line(Vector2(0, ground_y), Vector2(1280, ground_y), Color(0.65, 0.55, 0.4), 2.0)
			# Grass edges
			draw_rect(Rect2(0, ground_y + 50, 1280, 310), Color(0.2, 0.35, 0.15, 0.3))
		_:  # grass (default)
			# Sky
			draw_rect(Rect2(0, 0, 1280, ground_y), Color(0.55, 0.75, 0.9))
			# Ground
			draw_rect(Rect2(0, ground_y, 1280, 360), Color(0.25, 0.45, 0.2))
			# Gentle hills (background)
			_draw_battle_triangle(Vector2(200, ground_y), Vector2(100, ground_y - 50), Vector2(350, ground_y), Color(0.22, 0.42, 0.18, 0.5))
			_draw_battle_triangle(Vector2(800, ground_y), Vector2(650, ground_y - 40), Vector2(950, ground_y), Color(0.22, 0.42, 0.18, 0.5))
			# Cloud hints
			draw_circle(Vector2(300, 100), 30.0, Color(1, 1, 1, 0.3))
			draw_circle(Vector2(330, 95), 25.0, Color(1, 1, 1, 0.3))
			draw_circle(Vector2(900, 130), 35.0, Color(1, 1, 1, 0.25))
			draw_circle(Vector2(940, 125), 28.0, Color(1, 1, 1, 0.25))


func _draw_battle_triangle(p1: Vector2, p2: Vector2, p3: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p1, p2, p3]), color)


func _setup_battle_background() -> void:
	# Hide placeholder Background node
	var bg := get_node_or_null("Background")
	if bg:
		bg.visible = false

	# Try to load terrain-specific background PNG
	var terrain: String = GameManager.battle_terrain
	if terrain == "":
		terrain = "grass"
	var texture: Texture2D = SpriteLoader.load_battle_background(terrain)
	if texture:
		_bg_sprite = Sprite2D.new()
		_bg_sprite.texture = texture
		_bg_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_bg_sprite.centered = false
		_bg_sprite.position = Vector2.ZERO
		_bg_sprite.z_index = -10
		add_child(_bg_sprite)
		print("[BattleScene] Battle background loaded for terrain: ", terrain)
	else:
		print("[BattleScene] No background PNG, using procedural drawing for: ", terrain)


func _start_from_world_map() -> void:
	mode_select_ui.hide()

	ally_data = GameManager.battle_ally_general.duplicate(true)  # Deep copy
	enemy_data = GameManager.battle_enemy_general.duplicate(true)  # Deep copy
	ally_egg_data = GameManager.battle_ally_egg.duplicate(true)  # Deep copy
	enemy_egg_data = GameManager.battle_enemy_egg.duplicate(true)  # Deep copy
	player_egg_freshness = ally_egg_data.get("freshness", 3)

	# Create ally general
	ally_general = GeneralScene.instantiate()
	ally_general.team = General.TEAM_ALLY
	ally_general.position = ally_spawn.position
	units_container.add_child(ally_general)
	ally_general.initialize_from_data(ally_data)

	# Create enemy general
	enemy_general = GeneralScene.instantiate()
	enemy_general.team = General.TEAM_ENEMY
	enemy_general.position = enemy_spawn.position
	units_container.add_child(enemy_general)
	enemy_general.initialize_from_data(enemy_data)

	_connect_general_signals(ally_general)
	_connect_general_signals(enemy_general)
	_setup_ai()

	# Manual battle from world map
	is_auto_battle = false
	_log(ally_general.general_name + " vs " + enemy_general.general_name + " [Space]=Mash [E]=Egg")
	_setup_battle_bgm()
	_start_battle()


func _spawn_generals() -> void:
	# Generate battle pair based on setup type
	var battle_pair: Dictionary
	if battle_setup_type == "fixed" and battle_preset_name != "":
		battle_pair = RandomBattleSetup.generate_preset_battle(battle_preset_name)
		print("[SETUP] Fixed battle: ", battle_preset_name)
	else:
		battle_pair = RandomBattleSetup.generate_random_battle_pair()
		print("[SETUP] Random battle")

	ally_data = battle_pair.ally.general.duplicate(true)  # Deep copy
	enemy_data = battle_pair.enemy.general.duplicate(true)  # Deep copy
	ally_egg_data = battle_pair.ally.egg.duplicate(true)  # Deep copy
	enemy_egg_data = battle_pair.enemy.egg.duplicate(true)  # Deep copy

	# Set initial egg freshness from egg data
	player_egg_freshness = ally_egg_data.get("freshness", 3)

	# Create ally general
	ally_general = GeneralScene.instantiate()
	ally_general.team = General.TEAM_ALLY
	ally_general.position = ally_spawn.position
	units_container.add_child(ally_general)
	ally_general.initialize_from_data(ally_data)

	# Create enemy general
	enemy_general = GeneralScene.instantiate()
	enemy_general.team = General.TEAM_ENEMY
	enemy_general.position = enemy_spawn.position
	units_container.add_child(enemy_general)
	enemy_general.initialize_from_data(enemy_data)

	_connect_general_signals(ally_general)
	_connect_general_signals(enemy_general)

	# Log the matchup
	print("=== BATTLE MATCHUP ===")
	print("ALLY: ", ally_data.get("name_ja", "???"), " (", ally_data.get("category", "???"), ")")
	print("  ATK:", ally_data.get("attack", 0), " DEF:", ally_data.get("defense", 0), " Luck:", ally_data.get("egg_luck", 0))
	print("  Egg: ", ally_egg_data.get("name_ja", "???"))
	print("ENEMY: ", enemy_data.get("name_ja", "???"), " (", enemy_data.get("category", "???"), ")")
	print("  ATK:", enemy_data.get("attack", 0), " DEF:", enemy_data.get("defense", 0), " Luck:", enemy_data.get("egg_luck", 0))
	print("  Egg: ", enemy_egg_data.get("name_ja", "???"))
	print("======================")


func _setup_ai() -> void:
	# Setup ally AI (used in auto mode)
	ally_ai.initialize(ally_general, enemy_general)
	ally_ai.ai_wants_mash.connect(_on_ally_ai_mash)
	ally_ai.ai_wants_egg.connect(_on_ally_ai_egg)
	ally_ai.ai_command_selected.connect(_on_ally_ai_command)
	ally_ai.set_process(false)  # Disabled until auto mode

	# Setup enemy AI (always active)
	enemy_ai.initialize(enemy_general, ally_general)
	enemy_ai.ai_wants_mash.connect(_on_enemy_ai_mash)
	enemy_ai.ai_wants_egg.connect(_on_enemy_ai_egg)
	enemy_ai.ai_command_selected.connect(_on_enemy_ai_command)


func _on_battle_setup_selected(setup_type: String, preset_name: String) -> void:
	battle_setup_type = setup_type
	battle_preset_name = preset_name

	# Spawn generals based on setup type
	_spawn_generals()
	_setup_ai()

	_log("Setup: " + setup_type.to_upper() + " - Select Control Mode")


func _on_mode_selected(is_auto: bool) -> void:
	is_auto_battle = is_auto
	ally_ai.set_process(is_auto)

	if is_auto:
		_log("AUTO BATTLE - " + ally_general.general_name + " vs " + enemy_general.general_name)
	else:
		_log(ally_general.general_name + " vs " + enemy_general.general_name + " [Space]=Mash [E]=Egg")

	_setup_battle_bgm()
	_start_battle()


func _connect_general_signals(general: General) -> void:
	general.general_defeated.connect(_on_general_defeated)
	general.collision_started.connect(_on_collision_started.bind(general))
	general.wall_hit.connect(_on_wall_hit)


func _start_battle() -> void:
	battle_active = true
	current_mode = BattleMode.NORMAL
	# Start generals moving
	ally_general.current_state = General.State.CHARGING
	enemy_general.current_state = General.State.CHARGING
	battle_started.emit(ally_general, enemy_general)


func _process(delta: float) -> void:
	if not battle_active:
		return

	match current_mode:
		BattleMode.MODE_SELECT:
			pass  # Waiting for selection
		BattleMode.NORMAL:
			_process_normal_battle(delta)
		BattleMode.EGG_BATTLE:
			_process_egg_battle(delta)

	_update_ui()

	if collision_cooldown > 0:
		collision_cooldown -= delta


func _process_normal_battle(delta: float) -> void:
	if not is_auto_battle:
		_handle_player_input(delta)

	_check_wall_collisions()


func _handle_player_input(delta: float) -> void:
	# Mash input (player can go up to 120% = 2.4)
	if Input.is_action_just_pressed("ui_accept"):
		ally_general.set_mash_rate(min(ally_general.mash_rate + 0.4, 2.4))

	# Progressive decay: faster decay above 100%
	var decay_rate := 0.3 + maxf(0.0, ally_general.mash_rate - 2.0) * 4.0
	ally_general.mash_rate = max(0.0, ally_general.mash_rate - delta * decay_rate)


func _input(event: InputEvent) -> void:
	if not battle_active or is_auto_battle:
		return

	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_E and current_mode == BattleMode.NORMAL and not summoning_in_progress:
			_player_summon_egg()


# AI Signal Handlers
func _on_ally_ai_mash() -> void:
	if is_auto_battle and current_mode == BattleMode.NORMAL:
		ally_general.set_mash_rate(min(ally_general.mash_rate + 0.4, 2.0))


func _on_ally_ai_egg() -> void:
	if is_auto_battle and current_mode == BattleMode.NORMAL:
		_ally_summon_egg()


func _on_ally_ai_command(index: int) -> void:
	if is_auto_battle and current_mode == BattleMode.EGG_BATTLE and is_player_turn:
		_handle_player_command(index)


func _on_enemy_ai_mash() -> void:
	if current_mode == BattleMode.NORMAL:
		enemy_general.set_mash_rate(min(enemy_general.mash_rate + 0.4, 2.0))


func _on_enemy_ai_egg() -> void:
	if current_mode == BattleMode.NORMAL and not enemy_used_egg:
		_enemy_summon_egg()


func _on_enemy_ai_command(index: int) -> void:
	# Enemy AI handles its own turns in egg battle
	pass


func _check_wall_collisions() -> void:
	_check_unit_wall(ally_general)
	_check_unit_wall(enemy_general)


func _check_unit_wall(unit: General) -> void:
	if unit.position.x <= LEFT_WALL:
		unit.position.x = LEFT_WALL + 1
		if unit.current_state == General.State.KNOCKBACK:
			unit.on_wall_hit()
	elif unit.position.x >= RIGHT_WALL:
		unit.position.x = RIGHT_WALL - 1
		if unit.current_state == General.State.KNOCKBACK:
			unit.on_wall_hit()


func _player_summon_egg() -> void:
	if active_monster != null or player_egg_freshness <= 0 or summoning_in_progress:
		return
	_ally_summon_egg()


func _ally_summon_egg() -> void:
	if active_monster != null or summoning_in_progress:
		return

	summoning_in_progress = true

	# Get code type display for flavor text
	var code_display: Dictionary = SummonResolver.get_code_display(ally_general.general_data.get("code_type", "beta"))
	_log(ally_general.general_name + " " + code_display.get("text_ja", "summons!"))

	# Use new code summon system
	var region_id: String = GameManager.current_region if "current_region" in GameManager else "r1_pacifica"
	print("[BattleScene] Calling resolve_summon with region_id=", region_id)
	var result: Dictionary = SummonResolver.resolve_summon(region_id, ally_general.general_data)
	print("[BattleScene] resolve_summon returned: ", result.keys())

	# Check for special results
	if result.has("failed"):
		_log(result.get("reason", "召喚失敗..."))
		player_egg_freshness = maxi(0, player_egg_freshness - 1)
		summoning_in_progress = false
		return

	if result.has("overclocked"):
		_log(result.get("reason", "コード暴走！"))
		# Overclock: damage ally or summon enemy monster
		if randf() < 0.5:
			# Damage ally
			ally_general.hp = maxi(1, ally_general.hp - 30)
			_log("暴走で味方にダメージ！")
		else:
			# Summon random enemy monster
			_log("敵モンスターが出現した！")
		player_egg_freshness = maxi(0, player_egg_freshness - 1)
		summoning_in_progress = false
		return

	# Normal summon
	await _spawn_monster(result, ally_general, enemy_general)
	player_egg_freshness = maxi(0, player_egg_freshness - 1)


func _enemy_summon_egg() -> void:
	if active_monster != null or summoning_in_progress:
		return

	summoning_in_progress = true
	enemy_used_egg = true

	# Get code type display for flavor text
	var code_display: Dictionary = SummonResolver.get_code_display(enemy_general.general_data.get("code_type", "beta"))
	_log(enemy_general.general_name + " " + code_display.get("text_ja", "summons!"))

	# Use new code summon system
	var region_id: String = GameManager.current_region if "current_region" in GameManager else "r1_pacifica"
	var result: Dictionary = SummonResolver.resolve_summon(region_id, enemy_general.general_data)

	# Check for special results
	if result.has("failed"):
		_log(result.get("reason", "召喚失敗..."))
		summoning_in_progress = false
		return

	if result.has("overclocked"):
		_log(result.get("reason", "コード暴走！"))
		# Overclock: damage enemy or summon ally monster
		if randf() < 0.5:
			enemy_general.hp = maxi(1, enemy_general.hp - 30)
			_log("暴走で敵にダメージ！")
		else:
			_log("味方モンスターが出現した！")
		summoning_in_progress = false
		return

	# Normal summon
	await _spawn_monster(result, enemy_general, ally_general)


func _spawn_monster(data: Dictionary, summoner: General, target: General) -> void:
	await _play_summon_cutscene()
	active_monster = EggMonsterScene.instantiate()
	monsters_container.add_child(active_monster)
	active_monster.initialize(data)
	active_monster.owner_team = summoner.team
	active_monster.position = Vector2(640, 0)

	monster_summoner = summoner
	monster_target = target

	# Stop and position generals at edges
	ally_general.current_state = General.State.RECOVERING
	enemy_general.current_state = General.State.RECOVERING
	ally_general.velocity = Vector2.ZERO
	enemy_general.velocity = Vector2.ZERO
	ally_general.position.x = LEFT_WALL + 80
	enemy_general.position.x = RIGHT_WALL - 80

	current_mode = BattleMode.EGG_BATTLE
	is_player_turn = (summoner.team == General.TEAM_ENEMY)
	print("[BattleScene] Monster summoned by team=", summoner.team, " is_player_turn=", is_player_turn)
	print("[BattleScene] monster_summoner team=", monster_summoner.team, " monster_target team=", monster_target.team)

	active_monster.monster_defeated.connect(_on_monster_defeated)

	monster_status.visible = true
	_log(active_monster.monster_name + " appears!")

	egg_summoned.emit(summoner, active_monster)

	# Notify AI about egg battle
	ally_ai.start_egg_battle(monster_target == ally_general)
	enemy_ai.start_egg_battle(monster_target == enemy_general)

	# Start the egg battle turn system
	_start_egg_turn()


func _process_egg_battle(_delta: float) -> void:
	# Keep generals at edges during egg battle
	ally_general.velocity = Vector2.ZERO
	enemy_general.velocity = Vector2.ZERO
	ally_general.position.x = clampf(ally_general.position.x, LEFT_WALL + 80, LEFT_WALL + 160)
	enemy_general.position.x = clampf(enemy_general.position.x, RIGHT_WALL - 160, RIGHT_WALL - 80)


func _start_egg_turn() -> void:
	print("[BattleScene] _start_egg_turn() called. is_player_turn=", is_player_turn, " active_monster=", active_monster != null)
	if active_monster == null or active_monster.is_defeated:
		print("[BattleScene] Monster is null or defeated, ending egg battle")
		_end_egg_battle()
		return

	if is_player_turn:
		if is_auto_battle:
			# AI makes decision
			await get_tree().create_timer(0.5).timeout
			ally_ai._select_egg_command(monster_target == ally_general)
		else:
			# Show player commands
			var commands: Array = []
			if monster_target == ally_general:
				commands = ["Attack", "Heavy Attack", "Guard"]
			else:
				for skill in active_monster.skills:
					commands.append(skill.name)
			command_ui.show_commands(commands, "Your Turn")
	else:
		# Enemy turn (AI)
		await get_tree().create_timer(0.8).timeout
		_enemy_egg_turn()


func _on_command_selected(index: int) -> void:
	if not is_player_turn or active_monster == null or is_auto_battle:
		return
	_handle_player_command(index)


func _handle_player_command(index: int) -> void:
	if monster_target == ally_general:
		# Player defending against enemy's monster
		match index:
			0:  # Attack
				_player_attack_monster(false)
			1:  # Heavy Attack
				_player_attack_monster(true)
			_:  # Guard
				_log(ally_general.general_name + " guards!")
	else:
		# Player controlling their monster
		var skill_index := clampi(index, 0, active_monster.skills.size() - 1)
		var result: Dictionary = active_monster.use_skill(skill_index, monster_target)
		if result.hit:
			SoundEffects.play_monster_attack()
			_log(active_monster.monster_name + " hits for " + str(result.damage) + "!")
		else:
			_log(active_monster.monster_name + " missed!")

	is_player_turn = false
	await get_tree().create_timer(0.5).timeout
	if active_monster and not active_monster.is_defeated:
		_start_egg_turn()
	else:
		_end_egg_battle()


func _player_attack_monster(heavy: bool) -> void:
	var accuracy := 60 if heavy else 90
	var power_mult := 2.0 if heavy else 1.0

	if randi() % 100 < accuracy:
		var damage := int(ally_general.attack * power_mult)
		active_monster.take_damage(damage)
		if heavy:
			SoundEffects.play_attack_heavy()
		else:
			SoundEffects.play_attack_normal()
		_log(ally_general.general_name + " attacks for " + str(damage) + " damage!")
	else:
		_log(ally_general.general_name + "'s attack missed!")


func _enemy_egg_turn() -> void:
	if active_monster == null:
		return

	if monster_target == enemy_general:
		# Enemy defending against player's monster
		var heavy := randi() % 100 < 30
		var accuracy := 60 if heavy else 90
		var power_mult := 2.0 if heavy else 1.0

		if randi() % 100 < accuracy:
			var damage := int(enemy_general.attack * power_mult)
			active_monster.take_damage(damage)
			if heavy:
				SoundEffects.play_attack_heavy()
			else:
				SoundEffects.play_attack_normal()
			_log(enemy_general.general_name + " attacks for " + str(damage) + " damage!")
		else:
			_log(enemy_general.general_name + "'s attack missed!")
	else:
		# Enemy's monster attacking player
		var skill_index := active_monster.choose_ai_skill()
		var result: Dictionary = active_monster.use_skill(skill_index, monster_target)
		if result.hit:
			SoundEffects.play_monster_attack()
			_log(active_monster.monster_name + " hits for " + str(result.damage) + "!")
		else:
			_log(active_monster.monster_name + " missed!")

	is_player_turn = true
	await get_tree().create_timer(0.5).timeout
	if active_monster and not active_monster.is_defeated:
		_start_egg_turn()
	else:
		_end_egg_battle()


func _on_monster_defeated(monster: EggMonster) -> void:
	_log(monster.monster_name + " was defeated!")
	# Wait to show defeated sprite before ending battle
	await get_tree().create_timer(1.5).timeout
	_end_egg_battle()


func _end_egg_battle() -> void:
	if active_monster != null:
		active_monster.queue_free()
		active_monster = null

	monster_summoner = null
	monster_target = null
	monster_status.visible = false
	command_ui.hide_commands()
	summoning_in_progress = false

	current_mode = BattleMode.NORMAL
	_log("Resume battle!")

	# Notify AI
	ally_ai.end_egg_battle()
	enemy_ai.end_egg_battle()

	# Resume normal battle
	ally_general.current_state = General.State.CHARGING
	enemy_general.current_state = General.State.CHARGING


func _on_collision_started(other: General, source: General) -> void:
	if collision_cooldown > 0 or current_mode != BattleMode.NORMAL:
		return
	collision_cooldown = 0.3

	var ally_force := ally_general.calculate_push_force()
	var enemy_force := enemy_general.calculate_push_force()
	var force_diff := ally_force - enemy_force

	SoundEffects.play_collision()
	_log("CRASH! Force: " + str(int(ally_force)) + " vs " + str(int(enemy_force)))

	var ally_damage := ally_general.calculate_collision_damage(enemy_general)
	var enemy_damage := enemy_general.calculate_collision_damage(ally_general)

	enemy_general.take_damage(ally_damage, false)
	ally_general.take_damage(enemy_damage, false)

	var ally_knockback := BASE_KNOCKBACK - force_diff * 3
	var enemy_knockback := BASE_KNOCKBACK + force_diff * 3

	ally_knockback = maxf(50.0, ally_knockback)
	enemy_knockback = maxf(50.0, enemy_knockback)

	ally_general.apply_knockback(ally_knockback)
	enemy_general.apply_knockback(enemy_knockback)

	unit_collided.emit(ally_general, enemy_general)


func _on_wall_hit(unit: General) -> void:
	SoundEffects.play_wall_slam()
	_log(unit.general_name + " WALL HIT!")


func _on_general_defeated(unit: General) -> void:
	battle_active = false
	var winner: General = enemy_general if unit.team == General.TEAM_ALLY else ally_general
	_log(winner.general_name + " WINS!")

	var winner_team := General.TEAM_ALLY if unit.team == General.TEAM_ENEMY else General.TEAM_ENEMY
	battle_ended.emit(winner_team)
	general_defeated.emit(unit)

	# Save post-battle stats for persistence
	if GameManager.from_world_map:
		GameManager.battle_result_ally_hp = ally_general.hp
		GameManager.battle_result_ally_troops = ally_general.current_troops
		GameManager.battle_result_enemy_hp = enemy_general.hp
		GameManager.battle_result_enemy_troops = enemy_general.current_troops

	# Stop battle BGM
	if _battle_bgm_player:
		_battle_bgm_player.stop()

	# Return to world map after delay if launched from map
	if GameManager.from_world_map:
		_log(winner.general_name + " WINS! - マップに戻ります...")
		await get_tree().create_timer(2.5).timeout
		GameManager.end_battle(winner_team)


func _log(message: String) -> void:
	print(message)
	if battle_log:
		battle_log.text = message


func _update_ui() -> void:
	if ally_status:
		_update_status_panel(ally_status, ally_general)
	if enemy_status:
		_update_status_panel(enemy_status, enemy_general)
	if mash_indicator:
		mash_indicator.value = ally_general.mash_rate / 2.4 * 120
	if monster_status and active_monster:
		_update_monster_status()

	if mash_label:
		if current_mode == BattleMode.NORMAL:
			if is_auto_battle:
				mash_label.text = "AUTO: " + ally_general.general_name + " vs " + enemy_general.general_name
			else:
				mash_label.text = "[Space]=Mash / [E]=Egg"
		else:
			if is_auto_battle:
				mash_label.text = "EGG BATTLE (AUTO)"
			else:
				mash_label.text = "EGG BATTLE - Select Command"


func _update_status_panel(panel: Control, general: General) -> void:
	var name_label := panel.get_node_or_null("NameLabel") as Label
	var hp_bar := panel.get_node_or_null("HPBar") as ProgressBar
	var troop_label := panel.get_node_or_null("TroopLabel") as Label

	if name_label:
		name_label.text = general.general_name
	if hp_bar:
		hp_bar.value = float(general.hp) / float(general.max_hp) * 100
	if troop_label:
		troop_label.text = "Troops: %d/%d" % [general.current_troops, general.max_troops]


func _update_monster_status() -> void:
	var name_label := monster_status.get_node_or_null("NameLabel") as Label
	var hp_bar := monster_status.get_node_or_null("HPBar") as ProgressBar

	if name_label:
		name_label.text = active_monster.monster_name
	if hp_bar:
		hp_bar.value = float(active_monster.hp) / float(active_monster.max_hp) * 100


# ============================================================
# Battle BGM
# ============================================================

func _setup_battle_bgm() -> void:
	var bgm_path: String
	if GameManager.battle_context == "siege":
		bgm_path = "res://assets/audio/battle_siege_bgm.mp3"
	else:
		bgm_path = "res://assets/audio/battle_field_bgm.mp3"

	if ResourceLoader.exists(bgm_path):
		var stream = load(bgm_path)
		if stream:
			stream.loop = true
			_battle_bgm_player = AudioStreamPlayer.new()
			_battle_bgm_player.stream = stream
			_battle_bgm_player.volume_db = -8.0
			add_child(_battle_bgm_player)
			_battle_bgm_player.play()


# ============================================================
# Summon Cutscene
# ============================================================

func _play_summon_cutscene() -> void:
	# Pause battle BGM
	if _battle_bgm_player and _battle_bgm_player.playing:
		_battle_bgm_player.stream_paused = true

	# Create dark overlay
	var canvas := get_node_or_null("UI") as CanvasLayer
	if canvas == null:
		return

	var overlay := ColorRect.new()
	overlay.name = "SummonOverlay"
	overlay.color = Color(0, 0, 0, 0.75)
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(1280, 720)
	canvas.add_child(overlay)

	# Summon text
	var summon_label := Label.new()
	summon_label.name = "SummonLabel"
	summon_label.text = "たまご召喚中..."
	summon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summon_label.position = Vector2(0, 300)
	summon_label.size = Vector2(1280, 100)
	summon_label.add_theme_font_size_override("font_size", 36)
	summon_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	canvas.add_child(summon_label)

	# Try summon video
	var video_player: VideoStreamPlayer = null
	if ResourceLoader.exists("res://assets/video/summon.ogv"):
		var video_stream = load("res://assets/video/summon.ogv")
		if video_stream:
			video_player = VideoStreamPlayer.new()
			video_player.stream = video_stream
			video_player.position = Vector2(340, 110)
			video_player.size = Vector2(600, 400)
			canvas.add_child(video_player)
			video_player.play()

	# Try summon BGM, fallback to procedural sound
	var summon_audio: AudioStreamPlayer = null
	if ResourceLoader.exists("res://assets/audio/summon_bgm.mp3"):
		var audio_stream = load("res://assets/audio/summon_bgm.mp3")
		if audio_stream:
			summon_audio = AudioStreamPlayer.new()
			summon_audio.stream = audio_stream
			summon_audio.volume_db = -6.0
			add_child(summon_audio)
			summon_audio.play()
	else:
		SoundEffects.play_summon()

	# Flashing animation for text
	var flash_time := 0.0
	var total_time := 3.0
	while flash_time < total_time:
		var dt := get_process_delta_time()
		flash_time += dt
		if is_instance_valid(summon_label):
			summon_label.modulate.a = 0.5 + 0.5 * sin(flash_time * 6.0)
		await get_tree().process_frame

	# Clean up
	if is_instance_valid(overlay):
		overlay.queue_free()
	if is_instance_valid(summon_label):
		summon_label.queue_free()
	if video_player and is_instance_valid(video_player):
		video_player.stop()
		video_player.queue_free()
	if summon_audio and is_instance_valid(summon_audio):
		summon_audio.stop()
		summon_audio.queue_free()

	# Resume battle BGM
	if _battle_bgm_player:
		_battle_bgm_player.stream_paused = false
