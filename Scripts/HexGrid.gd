# res://Scripts/HexGrid.gd
## A hexagonal grid data structure
class_name HexGrid
extends Resource

const THREE_SQRT : float = sqrt(3)

var hex_size : float
var camera_scale : Vector3
var s : Vector3
var q : Vector3
var r : Vector3

var hexes : Dictionary[Vector3i, HexTile] = {}
var segment_ids : Array[Dictionary] = []
var spiral_ids : Dictionary[int, HexTile] = {}
var active_hexes : Array[HexTile] = []
var inactive_hexes : Array[HexTile] = []

var num_segments : int

var grid_transform : Transform3D

func _init(size: float, num_seg : int, cam_scale : Vector3):
	hex_size = size
	camera_scale = cam_scale
	grid_transform = Transform3D(
		Basis(Vector3(camera_scale.x, 0, 0), Vector3(0, camera_scale.y, 0), Vector3(0, 0, camera_scale.z)),
		Vector3.ZERO
	)
	s = (-Vector3.BACK * THREE_SQRT * 0.5 - Vector3.RIGHT * 0.5) * hex_size
	q = Vector3.RIGHT * hex_size
	r = (Vector3.BACK * THREE_SQRT * 0.5 - Vector3.RIGHT * 0.5) * hex_size
	num_segments = num_seg
	for i in range(num_segments):
		segment_ids.append({})

func add_hex(hex : HexTile, coord : Vector3i):
	hexes[coord] = hex

func get_hex_world_coord(coord : Vector3i) -> Vector3:
	var canonical = self.s * coord.x + self.q * coord.y + self.r * coord.z
	return canonical * grid_transform

func get_hex_from_world_coordinates(world_coordinates : Vector3) -> HexTile:
	var logical = grid_transform.inverse() * world_coordinates 
	return get_hex_from_logical_coordinates(logical)

func get_hex_from_logical_coordinates(logical_coordinates : Vector3) -> HexTile:
	var qHex : float = (2 * logical_coordinates.x / 3) / hex_size
	var rHex : float = (-1 * logical_coordinates.x / 3 - THREE_SQRT * logical_coordinates.z / 3) / hex_size
	var sHex : float = -qHex - rHex
	
	var rs : float = roundf(sHex)
	var rq : float = roundf(qHex)
	var rr : float = roundf(rHex)
	
	var s_diff : float = absf(rs - sHex)
	var q_diff : float = absf(rq - qHex)
	var r_diff : float = absf(rr - rHex)
	
	if (s_diff > q_diff and s_diff > r_diff):
		rs = -rq - rr
	elif (q_diff > r_diff):
		rq = -rs - rr
	else:
		rr = -rs - rq

	var finalS : int = int (rs)
	var finalQ : int = int (rq)
	var finalR : int = int (rr)

	var key : Vector3i = Vector3i(finalS, finalQ, finalR)
	
	return hexes.get(key)

# var segment_starts : Array[Vector3i] = [Vector3i.FORWARD, Vector3i.UP, Vector3i.LEFT, Vector3i.BACK, Vector3i.DOWN, Vector3i.RIGHT]
var segment_starts : Array[Vector3i] = [Vector3i.RIGHT, Vector3i.DOWN, Vector3i.BACK, Vector3i.LEFT, Vector3i.UP, Vector3i.FORWARD]
# var segment_dirs: Array[Vector3i] = [Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.UP, Vector3i.LEFT, Vector3i.BACK, Vector3i.DOWN]
var segment_dirs: Array[Vector3i] = [Vector3i.DOWN, Vector3i.BACK, Vector3i.LEFT, Vector3i.UP, Vector3i.FORWARD, Vector3i.RIGHT]
# var segment_third_coords : Array[Vector3i] = [Vector3i.UP, Vector3i.RIGHT, Vector3i.BACK, Vector3i.UP, Vector3i.RIGHT, Vector3i.BACK]
var segment_third_coords : Array[Vector3i] = [Vector3i.BACK, Vector3i.RIGHT, Vector3i.UP, Vector3i.BACK, Vector3i.RIGHT, Vector3i.UP]

func get_hex_from_segment_id(segment : int, index : int) -> HexTile:
	# print("segment start: %v" % [segment_starts[segment]])
	# print("segment dir: %v" % [segment_dirs[segment]])
	# print("segment third_coord: %v" % [segment_third_coords[segment]])
	# print("queried segment: %d, queried index: %d" % [segment, index])
	var seg_dict = segment_ids[segment]

	if seg_dict.has(index): 
		# print("seg dictionary entry at id: %s" % seg_dict[index])
		# print("cached hex")
		return seg_dict[index]

	if index == 0:
		# print("central hex")
		return hexes[Vector3i.ZERO]

	var i : int = 1
	var k : int = index - 1
	# var sign : int = 1
	while i <= k:
		k -= i
		i += 1
		# sign *= -1
	
	# print("i: %d, id: %d" % [i, k])
	var hex_coord : Vector3i = i * segment_starts[segment] + k * segment_dirs[segment]
	# print("hex coordinates: %v" % [hex_coord])
	var third_coord = -hex_coord.x - hex_coord.y - hex_coord.z
	# print("third coord: %d" % [third_coord])
	hex_coord += third_coord * segment_third_coords[segment]
	# print("hex coordinates: %v" % [hex_coord])
	var hex = hexes[hex_coord]

	seg_dict[index] = hex
	return hex

var spiral_start : Vector3i = Vector3i.RIGHT + Vector3i.FORWARD
var rotations : Array[Vector3i] = [Vector3i.UP + Vector3i.LEFT, Vector3i.LEFT + Vector3i.BACK, Vector3i.BACK + Vector3i.DOWN, Vector3i.DOWN + Vector3i.RIGHT, Vector3i.RIGHT + Vector3i.FORWARD, Vector3i.FORWARD + Vector3i.UP]
func get_hex_from_spiral_coord(index : int) -> HexTile:
	if spiral_ids.has(index): 
		return spiral_ids[index]

	if index == 0:
		return hexes[Vector3i.ZERO]

	var i : int = 1
	var k : int = index - 1
	while i * 6 <= k:
		k -= i * 6
		i += 1
	
	var hex_coord : Vector3i = i * spiral_start
	for a in range(k):
		hex_coord += rotations[(a / i) % num_segments]
		
	var hex = hexes[hex_coord]

	spiral_ids[index] = hex
	return hex


func activate_hex(hex : HexTile):
	if !active_hexes.has(hex):
		active_hexes.append(hex)
	inactive_hexes.erase(hex)
	hex.set_process(true)
	hex.show()

func deactivate_hex(hex : HexTile):
	active_hexes.erase(hex)
	if !inactive_hexes.has(hex):
		inactive_hexes.append(hex)
	hex.hide()
	hex.set_process(false)
