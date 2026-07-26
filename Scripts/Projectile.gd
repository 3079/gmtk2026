# res://Scripts/Projectile.gd
class_name Projectile
extends Area3D

var speed : float
var damage : int
var lifetime : float

var life : float

func initialize(position : Vector3, rotation : Vector3, speed : float, damage : int, lifetime : float, mask : int):
	self.position = position
	self.rotation = rotation
	self.speed = speed
	self.damage = damage
	self.lifetime = lifetime
	life = lifetime
	collision_mask = 1 << (mask - 1)

func _process(delta : float):
	if !GameManager.game_active:
		return

	life -= delta
	if life <= 0.0:
		on_destroy()

func _physics_process(delta : float):
	if !GameManager.game_active:
		return
		
	global_position -= transform.basis.z * speed * delta
	var overlaps = get_overlapping_areas()
	if !overlaps.is_empty():
		for other in overlaps:
			if on_area_entered(other):
				break


func on_area_entered(hurtbox : Area3D) -> bool:
	print("an area entered a projectile")
	if hurtbox.get_parent() is Enemy:
		hurtbox.get_parent().modify_hp(-damage)
		on_destroy()
		return true
	elif hurtbox.get_parent() is PlayerController:
		var player : PlayerController = hurtbox.get_parent()
		player.on_damage_received(damage)
		on_destroy()
		return true
	return false

func on_destroy():
	queue_free()
