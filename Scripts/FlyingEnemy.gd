extends Enemy

@export_group("Movement Settings")
@export var movement_center : Vector3
@export var movement_radius : float

@export_group("Shooting Settings")
@export var shooting_speed : float = 0.25
@export var projectile_speed : float = 10.0
@export var projectile_damage : int = 1
@export var projectile_lead_time : float = 0.5
@export var projectile_lifetime : float = 3.0
@export_range(1, 32) var projectile_collision_mask : int = 7

var projectile_prefab = preload("res://Prefabs/projectile.tscn")
var shot_timer : float = 0.0

func _ready():
	super._ready()
	movement_radius = global_position.length()
	shot_timer = shooting_speed

func _process(delta : float):
	super._process(delta)
	shot_timer -= delta
	if shot_timer <= 0:
		shot_timer = shooting_speed
		shoot()
		pass

func update_directions():
	# return
	var center_dir = (movement_center - global_position).normalized()
	direction = center_dir.rotated(up_direction, PI * 0.5)
	
	look_direction = (player.global_position - global_position).normalized()

func calculate_shooting_target() -> Vector3:
	return player.global_position + player.velocity * projectile_lead_time

func shoot():
	var shooting_target : Vector3 = calculate_shooting_target()
	var shooting_dir = (shooting_target - global_position).normalized()
	var projectile_rotation = atan2(shooting_dir.x, shooting_dir.z) + PI

	var projectile : Projectile = projectile_prefab.instantiate()
	projectile.initialize(position - 0.075 * shooting_dir, Vector3(0, projectile_rotation, 0,), projectile_speed, projectile_damage, projectile_lifetime, projectile_collision_mask)
	# trigger shoot signal
	get_parent().add_child(projectile)
