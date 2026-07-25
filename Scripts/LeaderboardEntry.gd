extends HBoxContainer

@export var rank : int:
	set(value): 
		$Rank.text = str(value)
		rank = value
@export var player_name : String:
	set(value): 
		$Name.text = value
		player_name = value
@export var score : int:
	set(value): 
		$Score.text = str(value)
		score = value
