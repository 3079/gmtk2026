@tool
extends MeshInstance3D

@export var background_speed := 0.01

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	get_active_material(0).set_shader_parameter("time_val", Time.get_ticks_msec() * background_speed)

	pass
