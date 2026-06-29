class_name General
extends CharacterBody2D

signal unit_damaged(attacker: General, damage: int)
signal troops_depleted(unit: General)
signal general_defeated(unit: General)
signal collision_started(other: General)
signal wall_hit(unit: General)

const TEAM_ALLY: int = 0
const TEAM_ENEMY: int = 1

@export var team: int = TEAM_ALLY
@export var general_name: String = "General"

# Parameters
var attack: int = 50
var defense: int = 30
var hp: int = 100
var max_hp: int = 100
var max_troops: int = 30
var current_troops: int = 30
var charge_speed: float = 150.0
var egg_luck: float = 0.0

# Code of Planet: Store full general_data for code type system
var general_data: Dictionary = {}

# Combat state
var mash_rate: float = 0.0
var is_defeated: bool = false

# Movement state
enum State { IDLE, CHARGING, KNOCKBACK, RECOVERING }
var current_state: State = State.IDLE
var move_direction: int = 1  # 1 = right, -1 = left
var knockback_velocity: float = 0.0
var recovery_timer: float = 0.0
const RECOVERY_TIME: float = 0.5
const KNOCKBACK_FRICTION: float = 300.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hitbox: Area2D = $Hitbox


func _ready() -> void:
	print("[READY] ", general_name, " team=", team)
	_setup_direction()
	call_deferred("_connect_hitbox_signals")


func _connect_hitbox_signals() -> void:
	hitbox.body_entered.connect(_on_hitbox_body_entered)


func _setup_direction() -> void:
	if team == TEAM_ENEMY:
		move_direction = -1
		sprite.flip_h = true
	else:
		move_direction = 1
		sprite.flip_h = false


func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	match current_state:
		State.IDLE:
			velocity.x = 0
		State.CHARGING:
			velocity.x = move_direction * charge_speed
		State.KNOCKBACK:
			# Apply friction to knockback
			if abs(knockback_velocity) > 10:
				knockback_velocity = move_toward(knockback_velocity, 0, KNOCKBACK_FRICTION * delta)
				velocity.x = knockback_velocity
			else:
				# Start recovery
				current_state = State.RECOVERING
				recovery_timer = RECOVERY_TIME
				velocity.x = 0
		State.RECOVERING:
			recovery_timer -= delta
			velocity.x = 0
			if recovery_timer <= 0:
				current_state = State.CHARGING

	move_and_slide()


func calculate_push_force() -> float:
	# Attack and troops both contribute; attack is the primary factor
	return (attack * 1.0) + (current_troops * 0.8) + (mash_rate * 10.0)


func apply_knockback(force: float) -> void:
	# Negative force = knocked back (opposite to move direction)
	knockback_velocity = -move_direction * force
	current_state = State.KNOCKBACK
	print(general_name, " knocked back with force ", force)


func calculate_collision_damage(other: General) -> int:
	# Attack vs defense is the primary factor, troops add bonus
	var atk_power: float = attack * 1.5 + current_troops * 0.5
	var def_reduction: float = other.defense * 0.8
	var base_damage := int(maxf(atk_power - def_reduction, 5.0))
	return maxi(5, base_damage)


func take_damage(damage: int, from_wall: bool = false) -> void:
	var source := "WALL" if from_wall else "collision"
	print(general_name, " takes ", damage, " damage from ", source)

	if current_troops > 0:
		var troop_damage := maxi(1, damage / 10)
		current_troops -= troop_damage
		print("  Troops: ", current_troops + troop_damage, " -> ", current_troops)
		if current_troops <= 0:
			current_troops = 0
			troops_depleted.emit(self)
	else:
		hp -= damage
		print("  HP: ", hp + damage, " -> ", hp)
		if hp <= 0:
			hp = 0
			is_defeated = true
			general_defeated.emit(self)

	unit_damaged.emit(self, damage)


func on_wall_hit() -> void:
	# Big damage from wall
	var wall_damage := 30
	take_damage(wall_damage, true)
	wall_hit.emit(self)
	# Stop and recover
	knockback_velocity = 0
	current_state = State.RECOVERING
	recovery_timer = RECOVERY_TIME


func set_mash_rate(rate: float) -> void:
	mash_rate = clamp(rate, 0.0, 2.4)


## Initialize general stats from data dictionary
func initialize_from_data(data: Dictionary) -> void:
	# Store full general_data for code type system
	general_data = data.duplicate(true)  # Deep copy

	if data.has("name_ja"):
		general_name = data.name_ja
	elif data.has("name"):
		general_name = data.name

	if data.has("attack"):
		attack = data.attack
	if data.has("defense"):
		defense = data.defense
	if data.has("hp"):
		max_hp = data.hp
		hp = data.get("current_hp", data.hp)
	if data.has("max_troops"):
		max_troops = data.max_troops
		current_troops = data.get("current_troops", data.max_troops)
	if data.has("speed"):
		charge_speed = data.speed
	if data.has("egg_luck"):
		egg_luck = data.egg_luck

	print("[INIT] ", general_name, " ATK:", attack, " DEF:", defense, " HP:", hp, " Troops:", max_troops, " Luck:", egg_luck)

	# Try to load sprite PNG if available
	_setup_sprite()


func _setup_sprite() -> void:
	## Load PNG sprite if available, otherwise keep placeholder
	if not sprite:
		return

	# Get sprite_id and role from general_data
	var sprite_id: String = general_data.get("sprite_id", general_data.get("id", ""))
	var role: String = general_data.get("role", "")
	var role_folder: String = SpriteLoader.get_role_folder(role)

	# Try to load texture
	var texture: Texture2D = SpriteLoader.load_character_sprite(sprite_id, role_folder)
	if texture:
		sprite.texture = texture
		# Ensure texture filtering is set to nearest (pixel art)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		print("[General] Loaded sprite for ", general_name, ": ", sprite_id)
	else:
		# No PNG available, keep placeholder (existing Sprite2D or ColorRect)
		print("[General] No sprite PNG for ", general_name, ", using placeholder")


func is_charging() -> bool:
	return current_state == State.CHARGING


func _on_hitbox_body_entered(body: Node2D) -> void:
	if body == self:
		return

	if body is General and body.team != team:
		if current_state == State.CHARGING and body.current_state == State.CHARGING:
			collision_started.emit(body)
