extends HBoxContainer

var letters := ['A', 'A', 'A']
var index := 0

@export var shrink_on_press := 0.8
@export var font_size := 10

func _input(event):
	if event.is_action_just_pressed("ui_up"):
		letters[index] += 1
		$Name/SelectUp.scale = shrink_on_press
		if letters[index] > 'Z':
			letters[index] = 'A'
	if event.is_action_released("ui_up"):
		$Name/SelectUp.scale = 1.0
	if event.is_action_pressed("ui_down"):
		letters[index] -= 1
		$Name/SelectDown.scale = shrink_on_press
		if letters[index] < 'A':
			letters[index] = 'Z'
	if event.is_action_released("ui_down"):
		$Name/SelectDown.scale = 1.0
	if event.is_action_pressed("ui_right"):
		index = (index + 1) % 3
	if event.is_action_pressed("ui_left"):
		index = (index + 2) % 3
	$Name/SelectUp.position.x =font_size * index
	$Name/SelectDown.position.x = font_size * index
