extends Enemy

var movement_target : Vector3

func update_directions():
    # return
    movement_target = player.global_position
    direction = (movement_target - global_position).normalized()
    look_direction = direction