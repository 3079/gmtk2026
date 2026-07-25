extends Node

@onready var grid_manager : GridManager = get_node("../HexGrid/GridManager")

# time in ms
@export var total_time : float = 60000
@export var tile_time : float = 100
var timer : float
@export var level_radius_list : Array[int] = [5,10,15]
var curr_level : int = 1
var curr_segment : int = 0
var curr_ring : int = 0
var curr_tile : int = 0
var num_segments : int = 6
var segment_hex_count : int
var hex_count : int
var inner_radius_hex_count : int
var outer_radius : int
var radius : int
var inner_radius : int
var time_to_add : float = 0
var center_hexes : int

# total number of hexes N = 3 * R * (R + 1) + 1 - always odd 1, 7, 19, 37, 61, 91 etc
# total number of hexes in the inner radius n = 3 * r * (r + 1) + 1
# total number of outer segments k = 6
# total number of hexes in a segment s = (N - n) / k = (R * (R + 1) - r * (r + 1)) / 2

func _unhandled_input(event):
	if event is InputEventKey:
		if event.pressed and event.keycode == KEY_E:
			if !grid_manager.selected_hex:
				grid_manager.select_hex(curr_segment, calculate_current_tile())
			add_tile()
			grid_manager.activate_hex(curr_segment, calculate_current_tile())
			print("current level: %d, current segment: %d, current ring: %d, current tile: %d" % [curr_level, curr_segment, curr_ring, curr_tile])
		if event.pressed and event.keycode == KEY_Q:
			if !grid_manager.selected_hex:
				grid_manager.select_hex(curr_segment, calculate_current_tile())
			remove_tile()
			grid_manager.deactivate_hex(curr_segment, calculate_current_tile())
			print("current level: %d, current segment: %d, current ring: %d, current tile: %d" % [curr_level, curr_segment, curr_ring, curr_tile])
			# step()

#.../4\...level
#../.3.\..segment
#./..2..\.ring
#/___1___\tile
var ring_sign : int = -1

func add_tile():
	# we go down 1 within the current ring, if we're at the beginning of the ring, we shift 1 up to the outer ring
	curr_tile += 1
	if curr_level >= 0 and curr_tile == curr_ring + 1:
		print("Current tile reached current ring. Ring shifted up one to %d." % [curr_ring + 1])
		shif_ring(+1)
		curr_tile = 1
	elif curr_level < 0 and curr_tile == center_hexes:
		shift_level(+1)
		curr_tile = 1

func remove_tile():
	# we go 1 up within the current ring, if we're at the beginning of the ring, we shift 1 down to the inner ring
	curr_tile -= 1
	if curr_level >= 0 and curr_tile == 0:
		print("Current tile reached 0. Ring shifted down one to %d." % [curr_ring - 1])
		shif_ring(-1)
		curr_tile = center_hexes - 1 if curr_level < 0 else curr_ring
	elif curr_level < 0:
		# GAME OVER
		pass

func shif_ring(value : int):
	curr_ring += value
	ring_sign *= -1
	if curr_ring == outer_radius + 1:
		print("Current ring exceeded outer radius. Segment shifted one to %d." % [curr_segment + 1])
		shift_segment(+1)
		curr_ring = inner_radius + 1
		ring_sign = -1**((outer_radius - inner_radius) % 2)
	elif curr_ring == inner_radius:
		print("Current ring reached inner radius. Segment shifted one to %d." % [curr_segment - 1])
		shift_segment(-1)
		curr_ring = curr_ring - value if curr_level < 0 else outer_radius
		ring_sign = -ring_sign if curr_level < 0 else -1


func shift_segment(value : int):
	curr_segment += value
	# curr_ring = outer_radius
	# curr_tile = curr_ring
	if curr_segment >= num_segments:
		print("Current segment reached upper bound. Level increased by one to %d." % [curr_level + 1])
		shift_level(+1)
		curr_segment = (curr_segment + num_segments) % num_segments
	elif curr_segment < 0:
		print("Current segment reached lower bound. Level decreased by one to %d." % [curr_level - 1])
		shift_level(-1)
		curr_segment = (curr_segment - value + num_segments) % num_segments if curr_level < 0 else (curr_segment + num_segments) % num_segments

func shift_level(value : int):
	curr_level += value
	grid_manager.curr_level = curr_level

	inner_radius = level_radius_list[curr_level]
	outer_radius = level_radius_list[curr_level + 1]


func calculate_current_tile() -> int:
	if curr_level >= 0:
		var ring_start = 3 * curr_ring * (curr_ring - 1) / 6
		var ring_start_id = ring_start if ring_sign == -1 else ring_start + curr_ring + 1
		# print("current level: %d, current segment: %d, current ring: %d, ring_sign: %d, current tile: %d" % [curr_level, curr_segment, curr_ring, ring_sign, curr_tile])
		# print("ring start %d" % [ring_start])
		var global_segment_id = ring_start_id - ring_sign * curr_tile
		# print("global tile id %d" % [global_segment_id])
		return global_segment_id
	else:
		return curr_tile

func _ready():
	timer = tile_time
	# segment_hex_count = (outer_radius * (outer_radius + 1) - inner_radius * (inner_radius + 1)) / 2
	hex_count = 3 * outer_radius * (outer_radius + 1) + 1
	inner_radius_hex_count = 3 * inner_radius * (inner_radius + 1) + 1
	segment_hex_count = (hex_count - inner_radius_hex_count) / 6

	curr_level = 0
	inner_radius = level_radius_list[curr_level]
	outer_radius = level_radius_list[curr_level + 1]
	curr_segment = 5
	ring_sign = -1
	curr_ring = outer_radius
	curr_tile = curr_ring

	var innermost_radius = level_radius_list[0]
	center_hexes = 3 * innermost_radius * (innermost_radius + 1) + 1

# func _process(delta : float):
# 	var time_to_remove = -delta * 1000
# 	total_time += time_to_add + time_to_remove
# 	# signal that timer has been modified
# 	timer += time_to_remove
# 	if timer <= 0:
# 		timer += tile_time
# 		step()

func add_hexes(num_hexes : int):
		# signal that time was added
		pass

func step():
	# var global_segment_id = curr_tile + inner_radius_hex_count / 6 + 1
	# print("current segment: %d, current tile: %d, global segment id: %d" % [curr_segment, curr_tile, global_segment_id])
	# grid_manager.select_hex(curr_segment, global_segment_id)
	# curr_tile += 1
	# if curr_tile == segment_hex_count:
	# 	curr_segment = (curr_segment + 1) % num_segments
	# 	curr_tile = 0
	
	# var ring_start = 3 * curr_ring * (curr_ring + 1) / 6
	# var ring_start_id = ring_start if ring_sign == -1 else ring_start - curr_ring + 1
	var ring_start = 3 * curr_ring * (curr_ring - 1) / 6

	# var global_segment_id = ring_start_id + ring_sign * curr_tile
	var global_segment_id = ring_start - ring_sign * curr_tile
	# print("current segment: %d, current ring: %d, ring_sign: %d, current tile: %d" % [curr_segment, curr_ring, ring_sign, curr_tile])
	# print("global tile id %d" % [global_segment_id])
	grid_manager.select_hex(curr_segment, global_segment_id)

	curr_tile += 1
	if curr_tile == curr_ring:
		curr_tile = 0
		curr_ring -= 1
		ring_sign *= -1
	if curr_ring == inner_radius:
		curr_ring = outer_radius
		curr_segment = (curr_segment + 1) % num_segments
