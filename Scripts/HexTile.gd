# res://Scripts/HexTile.gd
## A hexagonal grid data structure
class_name HexTile
extends Node3D

var mesh_instance : MeshInstance3D = null
var grid_coordinates : Vector3i

func set_grid_coordinates(coord : Vector3i):
	grid_coordinates = coord

func get_grid_coordinates() -> Vector3i:
	return grid_coordinates

func set_mesh(hex_mesh : Mesh):
	if !mesh_instance:
		mesh_instance = $MeshInstance3D
	mesh_instance.mesh = hex_mesh

func get_color() -> Color:
	if !mesh_instance:
		mesh_instance = $MeshInstance3D
	if !mesh_instance.material_override:
		mesh_instance.material_override = StandardMaterial3D.new()
	return mesh_instance.material_override.albedo_color

func change_hex_color(color : Color):
	if !mesh_instance:
		mesh_instance = $MeshInstance3D
	if !mesh_instance.material_override:
		mesh_instance.material_override = StandardMaterial3D.new()
	var mat : StandardMaterial3D = mesh_instance.material_override
	mat.albedo_color = color
	mesh_instance.material_override = mat
