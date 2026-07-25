# res://Scripts/InputHandler.gd
class_name InputHandler
extends Node

func _process(delta):
	var mouse_pos : Vector2 = get_viewport().get_mouse_position()