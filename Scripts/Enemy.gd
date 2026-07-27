# res://Scripts/Enemy.gd
class_name Enemy
extends CharacterBody3D

@export_range(0,200) var health : int
@export_range(0,50) var touch_damage : int
@export_range(0,20) var hex_reward : int

@export_group("Movement Settings")
@export_range(0,20) var move_speed : float
@export var rotation_speed : float = 10.0
@export_range(0,10) var repulsion_radius : float
@export var repulsion_force : float


@onready var collider : CollisionShape3D = $CollisionShape3D
@onready var near_enemy_detector : Area3D = $NearEnemyDetector
var player : PlayerController

var direction : Vector3 = Vector3.RIGHT
var look_direction : Vector3 = Vector3.RIGHT

signal death_signal(time_reward : int) 

var curr_health : int

func _ready():
	curr_health = health
	GameManager.register_enemy(self)
	# player = get_parent().get_node("Player")
	# player = get_node("../Player")
	near_enemy_detector.scale = repulsion_radius * Vector3.ONE


func modify_hp(value : int):
	curr_health = (curr_health + value) % health
	print("hp modified by %d, current hp: %d" % [value, curr_health])
	if curr_health <= 0:
		on_death()

func on_death():
	death_signal.emit(hex_reward)
	GameManager.deregister_enemy(self)
	queue_free()

func _process(delta : float):
	if !GameManager.game_active:
		return
	update_directions()
	calculate_movement()
	calculate_repulsion()

func _physics_process(delta : float):
	if !GameManager.game_active:
		return
	# apply_rotation(delta)
	move_and_slide()
	global_position.y = 0.0

func update_directions():
	pass

func calculate_movement():
	if direction:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)

func apply_rotation(delta : float):
	var target_angle = atan2(look_direction.x, look_direction.z) + PI
	rotation.y = rotate_toward(rotation.y, target_angle, rotation_speed * delta)

func calculate_repulsion():
	var near_enemies = near_enemy_detector.get_overlapping_bodies()
	if !near_enemies.is_empty():
		for e in near_enemies:
			if e is Enemy and e != self:
				var repulsion_dir = (e.global_position - global_position).normalized()
				velocity.x -= repulsion_dir.x * repulsion_force
				velocity.z -= repulsion_dir.z * repulsion_force
