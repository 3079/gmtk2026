extends Node

@onready var grid_manager : GridManager = $HexGrid/GridManager
@onready var player : PlayerController = $Player
var gamesong = preload("res://MusicManager/GameSong.tres")
# @onready var input_handler = $InputHandler
# @onready var grid_visualizer = $GridVisualizer

func _ready():
	GameManager.initialize(grid_manager, player)
	MusicManager.PlaySongNow(gamesong)
	# GridVisualizer.initialize(grid_manager, input_handler)
