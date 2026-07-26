# res://Scripts/HexMeshGenerator.gd
class_name HexMeshGenerator
extends MeshInstance3D

const sin30 : float = 0.5
const cos30 : float = sqrt(3) * 0.5

var x := Vector3(sin30, 0, 0)
var z := Vector3(0, 0, cos30)
var offsets : Array[Vector3] = [x + z, 2 * x, x - z, -x - z, -2 * x, -x + z]

func generate_hex_mesh(hex_size : float, hex_mesh_size : float, camera_scale : Vector3) -> Mesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	st.add_vertex(Vector3(0,0,0))

	for offset in offsets:
		offset *= camera_scale
		offset *= hex_size * hex_mesh_size
		st.add_vertex(Vector3(offset))

	st.add_index(0)
	st.add_index(2)
	st.add_index(1)
	
	st.add_index(0)
	st.add_index(3)
	st.add_index(2)
	
	st.add_index(0)
	st.add_index(4)
	st.add_index(3)
	
	st.add_index(0)
	st.add_index(5)
	st.add_index(4)
	
	st.add_index(0)
	st.add_index(6)
	st.add_index(5)
	
	st.add_index(0)
	st.add_index(1)
	st.add_index(6)

	st.generate_normals()
	
	return st.commit()

func add_hex_faces(faces : PackedVector3Array, center : Vector3, hex_size : float, camera_scale : Vector3):
	var vertices : Array[Vector3] = []
	vertices.append(center)

	for offset in offsets:
		# vertices.append(center + offset * hex_size * camera_scale)
		vertices.append(center + offset * hex_size)

	for i in range(6):
		faces.append(vertices[0])
		faces.append(vertices[(i + 1) % 6 + 1])
		faces.append(vertices[i + 1])
