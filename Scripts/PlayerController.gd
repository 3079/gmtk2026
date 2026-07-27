# res://Scripts/PlayerController.gd
class_name PlayerController
extends CharacterBody3D

@export_category("Movement Settings")
@export var speed : float = 5.0
# @export var rotation_speed : float = 5.0

@export_category("Shooting Settings")
@export var shooting_speed : float = 0.25
@export var projectile_speed : float = 10.0
@export var projectile_damage : int = 1
@export var projectile_lifetime : float = 3.0
@export_range(1, 32) var projectile_collision_mask : int = 6
var projectile_prefab = preload("res://Prefabs/projectile.tscn")
var shot_timer : float = 0.0

@export_category("Other Settings")
@export_range(0.0, 5.0) var invulnurability_time : float = 1.0
var invulnerability_timer : float = 0.0
var invulnerable : bool = false 
@onready var shield_sprite : Sprite3D = $Shield
@onready var sprite : Sprite3D = $Sprite 

@onready var camera : Camera3D = get_parent().get_node("Camera3D")
@onready var hurtbox : Area3D = $Hurtbox

var prev_mouse_look_dir : Vector2 = Vector2.RIGHT
var look_dir : Vector2 = Vector2.UP
var look_direction := Vector3.ZERO

var game_active : bool

signal damage_received(value : int)
signal reward_pickup(value : int)

func _ready():
	GameManager.game_start.connect(on_game_start)
	GameManager.game_over.connect(on_game_over)
	GameManager.out_of_bounds.connect(on_out_of_bounds)
	# hurtbox.body.connect(on_hurtbox_entered)
	damage_received.connect(GameManager.on_player_hit)
	reward_pickup.connect(GameManager.on_add_score)
	disable_invulnurability()
	shot_timer = shooting_speed

func _physics_process(delta : float):
	if !game_active: 
		return

	# Add the gravity.
	# if not is_on_floor():
		# velocity += get_gravity() * delta

	var input_dir : Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction = Vector3(input_dir.x, 0, input_dir.y).normalized()

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		# velocity.x = move_toward(velocity.x, 0, speed)
		# velocity.z = move_toward(velocity.z, 0, speed)		
		velocity.x = 0
		velocity.z = 0		

	var gamepad_look_dir : Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")

	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_direction = camera.project_ray_normal(mouse_pos)
	var t = -ray_origin.y / ray_direction.y
	var mouse_dir = ray_origin + ray_direction * t
	var mouse_look_dir3 = mouse_dir - global_position
	var mouse_look_dir2 = Vector2(mouse_look_dir3.x, mouse_look_dir3.z)

	if gamepad_look_dir == Vector2.ZERO and !mouse_look_dir2 == prev_mouse_look_dir:
		prev_mouse_look_dir = look_dir
		look_dir = mouse_look_dir2
	elif gamepad_look_dir != Vector2.ZERO:
		look_dir = gamepad_look_dir

	if look_dir != Vector2.ZERO:
		var look_target = Vector3(look_dir.x, 0, look_dir.y).normalized()
		var target_angle = atan2(look_target.x, look_target.z) + PI
		look_direction.y = target_angle
		print("look angle: %f" % [rad_to_deg(target_angle)])
		if target_angle < PI:
			sprite.flip_h = true
		else:
			sprite.flip_h = false 
		# rotation.y = target_angle

	move_and_slide()
	check_collisions()

func _process(delta: float):
	if !game_active: 
		return

	shot_timer -= delta
	if shot_timer <= 0.0:
		shot_timer = shooting_speed
		shoot()

	if invulnerable:
		invulnerability_timer -= delta
		if invulnerability_timer <= 0:
			disable_invulnurability()
	
func shoot():
	var projectile : Projectile = projectile_prefab.instantiate()
	projectile.initialize(position - 0.075 * transform.basis.z, look_direction, projectile_speed, projectile_damage, projectile_lifetime, projectile_collision_mask)
	# trigger shoot signal
	get_parent().add_child(projectile)

# func on_hurtbox_entered(other : Node3D):
	# if other is Enemy:
		# on_damage_received(other.touch_damage)

func check_collisions():
	var bodies = hurtbox.get_overlapping_bodies()
	for other in bodies:
		if other is Enemy:
			on_damage_received(other.touch_damage)

func on_damage_received(value : int):
	if invulnerable:
		return
	
	trigger_invulnerability()
	damage_received.emit(value)

func on_game_start():
	game_active = true

func on_game_over():
	game_active = false

func on_out_of_bounds():
	# TODO respawn at the center, play animation, give invulnurability?
	reset_position()
	trigger_invulnerability()

func reset_position():
	global_position = Vector3.ZERO

func trigger_invulnerability():
	if !game_active or invulnerable:
		return
	
	invulnerable = true
	shield_sprite.show()
	invulnerability_timer = invulnurability_time

func disable_invulnurability():
	invulnerable = false
	shield_sprite.hide()