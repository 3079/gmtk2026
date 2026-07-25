# res://Scripts/GridManager.gd
class_name GridManager
extends Node

var hex_mesh_generator : HexMeshGenerator
var hex_prefab = preload("res://Prefabs/hex.tscn")
@onready var grid_parent : Node3D = get_parent().get_node("Grid")
@onready var grid_collider : CollisionShape3D = get_parent().get_node("GridCollider/CollisionShape3D")

@export_range(1, 20) var radius : int = 3
@export_range(0, 19) var inner_radius : int = 3
@export var level_radius_list : Array[int] = [4,9,14]
var curr_level = 0
@export var hex_size : float = 1
@export_range(0, 1) var hex_mesh_size : float = 0.95
var num_segments : int = 6

@export var color_base : Color = Color.WHITE_SMOKE
@export var color_inner : Color = Color.LIGHT_GRAY
@export var color_border : Color = Color.DARK_GRAY
@export var color_select : Color = Color.RED

var grid : HexGrid

func _ready():
	init_grid()

func init_grid():
	grid = HexGrid.new(hex_size, num_segments)

	hex_mesh_generator = HexMeshGenerator.new()
	var hex_mesh = hex_mesh_generator.generate_hex_mesh(hex_size, hex_mesh_size)

	var coord_range = level_radius_list[-1]

	for s : int in range(-coord_range, coord_range + 1):
		for q : int in range(max(-coord_range, -s - coord_range), min(coord_range, -s + coord_range) + 1):
			var r : int = -s -q
			var hex_grid_coord : Vector3i = Vector3i(s, q, r)
			var coord : Vector3 = grid.get_hex_world_coord(hex_grid_coord)
			
			var hex_instance : HexTile = hex_prefab.instantiate()
			hex_instance.set_grid_coordinates(hex_grid_coord)
			hex_instance.position = coord
			hex_instance.set_mesh(hex_mesh)

			grid.add_hex(hex_instance, hex_grid_coord)
			grid.activate_hex(hex_instance)
			grid_parent.add_child(hex_instance)

			var curr_level_bound = level_radius_list[curr_level + 1]
			if (s > curr_level_bound or s < -curr_level_bound or q > curr_level_bound or q < -curr_level_bound or r > curr_level_bound or r < -curr_level_bound):
				grid.deactivate_hex(hex_instance)

			# for debug purposes, remove later 
			if (s <= inner_radius and s >= -inner_radius) and (q <= inner_radius and q >= -inner_radius) and (r <= inner_radius and r >= -inner_radius):
				hex_instance.change_hex_color(color_inner)
			else:
				if s == 0 or q == 0 or r == 0:
					hex_instance.change_hex_color(color_border)
				else:
					hex_instance.change_hex_color(color_base)
	
	rebuild_collision()

var last_selected_hex : HexTile = null
var selected_hex_color : Color
var selected_hex : HexTile = null

func select_hex(segment : int, id : int):
	if selected_hex:
		last_selected_hex = selected_hex
		last_selected_hex.change_hex_color(selected_hex_color)
	if curr_level >= 0:
		selected_hex = grid.get_hex_from_segment_id(segment, id)
	else:
		selected_hex = grid.get_hex_from_spiral_coord(id)
	selected_hex_color = selected_hex.get_color()
	selected_hex.change_hex_color(color_select)

func activate_hex(segment : int, id : int):
	grid.activate_hex(selected_hex)
	select_hex(segment, id)
	rebuild_collision()

func deactivate_hex(segment : int, id : int):
	grid.deactivate_hex(selected_hex)
	select_hex(segment, id)
	rebuild_collision()

func rebuild_collision():
	var faces := PackedVector3Array()

	for hex : HexTile in grid.active_hexes:
		hex_mesh_generator.add_hex_faces(faces, grid.get_hex_world_coord(hex.grid_coordinates), hex_size)

	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	grid_collider.shape = shape