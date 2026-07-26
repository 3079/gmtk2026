# res://Scripts/GridManager.gd
class_name GridManager
extends Node

@export_range(0, 180) var camera_x_angle : float = 90
var camera_scale : Vector3

var hex_mesh_generator : HexMeshGenerator
var hex_prefab = preload("res://Prefabs/hex.tscn")
@onready var grid_parent : Node3D = get_parent().get_node("Grid")
@onready var grid_collider : CollisionShape3D = get_parent().get_node("GridCollider/CollisionShape3D")
# @onready var oob_collider : CollisionShape3D = get_parent().get_node("OutOfBoundsArea/CollisionShape3D")

@export var level_radius_list : Array[int] = []
@export_range(1, 10) var border_radius : int = 3
var curr_level = 0
@export var hex_size : float = 1
@export_range(0, 1) var hex_mesh_size : float = 0.95
@export_range(0, 1) var oob_hex_size_modifier : float = 0.95
var num_segments : int = 6

@export var color_base : Color = Color.WHITE_SMOKE
@export var color_inner : Color = Color.LIGHT_GRAY
@export var color_border : Color = Color.DARK_GRAY
@export var color_select : Color = Color.RED
@export var color_segment_select : Color = Color.LIGHT_PINK

var grid : HexGrid
var border_hex_gird_coordinates : Array[Vector3i] = []
var border_faces := PackedVector3Array()
# var border_oob_faces := PackedVector3Array()

func _ready():
	init_grid()

func init_grid():
	camera_scale = Vector3.RIGHT + Vector3.UP + Vector3.BACK / sin(deg_to_rad(camera_x_angle))

	grid = HexGrid.new(hex_size, num_segments, camera_scale)

	hex_mesh_generator = HexMeshGenerator.new()
	var hex_mesh = hex_mesh_generator.generate_hex_mesh(hex_size, hex_mesh_size, camera_scale)

	var inner_radius = level_radius_list[curr_level]
	var radius = level_radius_list[curr_level + 1]
	var coord_range : int = level_radius_list[-1] + border_radius

	for s : int in range(-coord_range, coord_range + 1):
		for q : int in range(max(-coord_range, -s - coord_range), min(coord_range, -s + coord_range) + 1):
			var r : int = -s -q
			var hex_grid_coord : Vector3i = Vector3i(s, q, r)
			var coord : Vector3 = grid.get_hex_world_coord(hex_grid_coord)

			# add a few rings of padding to the outisde wall collider
			var border_grid_coord = coord_range - border_radius
			if s > border_grid_coord or s < -border_grid_coord or q > border_grid_coord or q < -border_grid_coord or r > border_grid_coord or r < -border_grid_coord:
				border_hex_gird_coordinates.append(hex_grid_coord)
				hex_mesh_generator.add_hex_faces(border_faces, grid.get_hex_world_coord(hex_grid_coord), hex_size, camera_scale)
				# hex_mesh_generator.add_hex_faces(border_oob_faces, grid.get_hex_world_coord(hex_grid_coord), hex_size * oob_hex_size_modifier, camera_scale)
				continue
			
			var hex_instance : HexTile = hex_prefab.instantiate()
			hex_instance.set_grid_coordinates(hex_grid_coord)
			hex_instance.position = coord
			hex_instance.set_mesh(hex_mesh)
			hex_instance.change_hex_color(color_base)

			grid.add_hex(hex_instance, hex_grid_coord)
			grid.activate_hex(hex_instance)
			grid_parent.add_child(hex_instance)

			var curr_level_bound = level_radius_list[curr_level + 1]
			if (s > curr_level_bound or s < -curr_level_bound or q > curr_level_bound or q < -curr_level_bound or r > curr_level_bound or r < -curr_level_bound):
				grid.deactivate_hex(hex_instance)

			# for debug purposes, remove later 
			# if (s <= inner_radius and s >= -inner_radius) and (q <= inner_radius and q >= -inner_radius) and (r <= inner_radius and r >= -inner_radius):
			# 	hex_instance.change_hex_color(color_inner)
			# else:
			# 	if s == 0 or q == 0 or r == 0:
			# 		hex_instance.change_hex_color(color_border)
			# 	else:
			# 		hex_instance.change_hex_color(color_base)
	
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
	# print("selected hex %d in segment %d" % [id, segment])
	selected_hex_color = selected_hex.get_color()
	selected_hex.change_hex_color(color_select)

func activate_hex(segment : int, id : int):
	select_hex(segment, id)
	grid.activate_hex(selected_hex)
	rebuild_collision()

func deactivate_hex(segment : int, id : int):
	select_hex(segment, id)
	grid.deactivate_hex(last_selected_hex)
	rebuild_collision()

var selected_segment : Array[HexTile] = []
var last_selected_segment : Array[HexTile] = []

func select_segment(segment : Array[HexTile]):
	print("select segment func called")
	if !selected_segment.is_empty():
		last_selected_segment = selected_segment
		for s in last_selected_segment:
			s.change_hex_color(color_base)

	selected_segment = segment
	for s in selected_segment:
		s.change_hex_color(color_segment_select)
	

func rebuild_collision():
	var collider_faces = border_faces.duplicate()
	# var oob_faces = border_oob_faces.duplicate()

	for hex : HexTile in grid.inactive_hexes:
		hex_mesh_generator.add_hex_faces(collider_faces, grid.get_hex_world_coord(hex.grid_coordinates), hex_size, camera_scale)
		# hex_mesh_generator.add_hex_faces(oob_faces, grid.get_hex_world_coord(hex.grid_coordinates), hex_size * oob_hex_size_modifier, camera_scale)

	var collider_shape := ConcavePolygonShape3D.new()
	collider_shape.set_faces(collider_faces)
	grid_collider.shape = collider_shape

	# var oob_shape := ConcavePolygonShape3D.new()
	# oob_shape.set_faces(oob_faces)
	# oob_collider.shape = oob_shape
