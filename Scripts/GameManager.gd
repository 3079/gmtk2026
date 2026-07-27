extends Node

var grid_manager : GridManager

# time in ms
var total_time : float
@export var tile_time : float = 250.0
@export var oob_penalty : int = 3
@export var score_per_hex : int = 10
@export var score_per_second : int = 10
@export_range(-1, 1000) var score_multiplier_max : int = -1
@export var ground_enemy_respawn_time : float = 3000.0
@export var flying_enemy_respawn_time : float = 5000.0
var game_active : bool
var hex_timer : float = 0
var time_score_timer : float = 0
var score : int = 0
var score_to_add : int = 0
var score_multiplier : int = 1

var level_radius_list : Array[int] = []

var curr_level : int = 0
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

var endsong = preload("res://MusicManager/EndSong.tres")

var enemies : Array[Enemy] = []
var player : PlayerController

@onready var ground_enemy_prefab = preload("res://Prefabs/ground_enemy.tscn")
@onready var flying_enemy_prefab = preload("res://Prefabs/flying_enemy.tscn")

var ground_enemy_timer : float
var flying_enemy_timer : float

signal game_start
signal game_over
signal out_of_bounds
# signa score_modified(value : int, single_mode : bool)
signal score_modified(value : int)
signal hexes_added(num_hexes : int)
signal hexes_removed(num_hexes : int)

# TODO fix adding last hex selects hex that's out of bounds
# TODO add proper tile management logic
func _unhandled_input(event):
	if event is InputEventKey:
		if event.pressed and event.keycode == KEY_E:
			if !grid_manager.selected_hex:
				grid_manager.select_hex(curr_segment, calculate_current_tile())
			if add_tile():
				grid_manager.activate_hex(curr_segment, calculate_current_tile())
			# print("current level: %d, current segment: %d, current ring: %d, current tile: %d" % [curr_level, curr_segment, curr_ring, curr_tile])
		if event.pressed and event.keycode == KEY_Q:
			if !grid_manager.selected_hex:
				grid_manager.select_hex(curr_segment, calculate_current_tile())
			if remove_tile():
				grid_manager.deactivate_hex(curr_segment, calculate_current_tile())
			# print("current level: %d, current segment: %d, current ring: %d, current tile: %d" % [curr_level, curr_segment, curr_ring, curr_tile])
			# step()

#.../4\...level
#../.3.\..segment
#./..2..\.ring
#/___1___\tile
var ring_sign : int = -1

func add_hexes(num_hexes : int):
	for i in num_hexes:
		if add_tile():
			grid_manager.activate_hex(curr_segment, calculate_current_tile())
	hexes_added.emit(num_hexes)

func remove_hexes(num_hexes : int):
	for i in num_hexes:
		if remove_tile():
			grid_manager.deactivate_hex(curr_segment, calculate_current_tile())
	hexes_removed.emit(num_hexes)

func add_tile() -> bool:
	# we go down 1 within the current ring, if we're at the beginning of the ring, we shift 1 up to the outer ring
	curr_tile += 1
	# if curr_level >= 0 and curr_tile == curr_ring + 1:
	# 	print("Current tile reached current ring. Ring shifted up one to %d." % [curr_ring + 1])
	# 	shift_ring(+1)
	# 	curr_tile = 1
	# elif curr_level < 0 and curr_tile == center_hexes:
	# 	shift_level(+1)
	# 	curr_tile = 1
	if curr_level >= 0 and curr_tile == curr_ring + 1:
		if shift_ring(+1):
			curr_tile = 1
			return true
		else:
			curr_tile -= 1
			return false
	elif curr_level < 0 and curr_tile == center_hexes:
		if shift_ring(+1):
			curr_tile = 1
			return true
		else:
			curr_tile -= 1
			return false
	else:
		return true

func remove_tile() -> bool:
	# we go 1 up within the current ring, if we're at the beginning of the ring, we shift 1 down to the inner ring
	curr_tile -= 1
	# if curr_level >= 0 and curr_tile == 0:
	# 	print("Current tile reached 0. Ring shifted down one to %d." % [curr_ring - 1])
	# 	if shift_ring(-1):
	# 		curr_tile = curr_ring
	# 		return true
	# 	else:
	# 		curr_tile = center_hexes - 1
	# 		return false
	# 	curr_tile = center_hexes - 1 if curr_level < 0 else curr_ring
	# elif curr_level < 0:
	# 	if curr_tile < 0:
	# 		game_over()
	if curr_tile <= 0:
		if curr_level >= 0:
			if shift_ring(-1):
				# print("Current tile reached 0. Ring shifted down one to %d." % [curr_ring - 1])
				curr_tile = center_hexes - 1 if curr_level == -1 else curr_ring
				return true
			else:
				return false
		elif curr_tile < 0:
				if curr_tile == -1:
					on_game_over()
					return true
				else:
					return false
		else:
			return true
	else:
		return true
			

func shift_ring(value : int) -> bool:
	curr_ring += value
	ring_sign *= -1
	if curr_ring == outer_radius + 1:
		if shift_segment(+1):
			# print("Current ring exceeded outer radius. Segment shifted one to %d." % [curr_segment + 1])
			curr_ring = inner_radius + 1
			ring_sign = -1**((outer_radius - inner_radius) % 2)
			grid_manager.select_segment(get_segment_hexes())
			return true
		else:
			curr_ring -= value
			ring_sign *= -1
			return false
	elif curr_ring == inner_radius:
		if shift_segment(-1):
			# print("Current ring reached inner radius. Segment shifted one to %d." % [curr_segment - 1])
			curr_ring = outer_radius
			ring_sign = -1
			grid_manager.select_segment(get_segment_hexes())
			return true
		else:
			curr_ring -= value
			ring_sign *= -1
			return false
		# curr_ring = curr_ring - value if curr_level < 0 else outer_radius
		# ring_sign = -ring_sign if curr_level < 0 else -1
	else:
		return true


func shift_segment(value : int) -> bool:
	curr_segment += value
	# curr_ring = outer_radius
	# curr_tile = curr_ring
	if curr_segment >= num_segments:
		if shift_level(+1):
			# print("Current segment reached upper bound. Level increased by one to %d." % [curr_level + 1])
			curr_segment = (curr_segment + num_segments) % num_segments
			return true
		else:
			curr_segment = (curr_segment - value + num_segments) % num_segments
			return false
	elif curr_segment < 0:
		if shift_level(-1):
			# print("Current segment reached lower bound. Level decreased by one to %d." % [curr_level - 1])
			curr_segment = (curr_segment + num_segments) % num_segments
			return true
		else:
			curr_segment = (curr_segment - value + num_segments) % num_segments
			return false
	else:
		return true

func get_segment_hexes() -> Array[HexTile]:
	if curr_level >= 0:
		var segment_min_id : int = inner_radius * (inner_radius + 1) / 2 + 1
		# print("inner radius: %d, segment max id: %d" % [inner_radius, segment_min_id])
		var segment_max_id : int = (outer_radius) * (outer_radius + 1) / 2
		# print("outer radius: %d, segment max id: %d" % [outer_radius, segment_max_id])
		var ids : Array[HexTile] = []
		for i in range(segment_min_id, segment_max_id):
			ids.append(grid_manager.grid.get_hex_from_segment_id(curr_segment, i))
		return ids
	elif curr_level == -1:
		var segment_min_id : int = 0
		var segment_max_id : int = 3 * outer_radius * (outer_radius + 1) + 1 - segment_min_id
		# print("segment min id: %d, segment max id: %d" % [segment_min_id, segment_max_id])
		var ids : Array[HexTile] = []
		for i in range(segment_min_id, segment_max_id):
			ids.append(grid_manager.grid.get_hex_from_spiral_coord(i))
		return ids
	else:
		return []

func shift_level(value : int) -> bool:
	curr_level += value
	# print("current level: %d" % [curr_level])
	if curr_level < -1 or curr_level >= level_radius_list.size() - 1:
		# print("level bound reached, can't shift level")
		curr_level -= value 
		return false

	grid_manager.curr_level = curr_level

	inner_radius = level_radius_list[curr_level] if curr_level >= 0 and curr_level < level_radius_list.size() - 1 else -1
	outer_radius = level_radius_list[curr_level + 1] if curr_level < level_radius_list.size() - 1 and curr_level >= -1 else -1
	return true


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

func initialize(manager : GridManager, playr : PlayerController):
	player = playr

	grid_manager = manager
	level_radius_list = grid_manager.level_radius_list.duplicate()

	hex_timer = tile_time
	time_score_timer = 1000.0 / score_per_second

	curr_level = 0
	# print("number of levels: %d" % [level_radius_list.size()])
	inner_radius = level_radius_list[curr_level]
	outer_radius = level_radius_list[curr_level + 1]
	curr_segment = 5
	ring_sign = -1
	curr_ring = outer_radius
	curr_tile = curr_ring

	ground_enemy_timer = ground_enemy_respawn_time
	flying_enemy_timer = flying_enemy_respawn_time

	# segment_hex_count = (outer_radius * (outer_radius + 1) - inner_radius * (inner_radius + 1)) / 2
	hex_count = 3 * outer_radius * (outer_radius + 1) + 1
	total_time = hex_count * tile_time
	inner_radius_hex_count = 3 * inner_radius * (inner_radius + 1) + 1
	segment_hex_count = (hex_count - inner_radius_hex_count) / 6

	var innermost_radius = level_radius_list[0]
	center_hexes = 3 * innermost_radius * (innermost_radius + 1) + 1

	grid_manager.select_segment(get_segment_hexes())
	grid_manager.select_hex(curr_segment, calculate_current_tile())

	on_start_game()

func _process(delta : float):
	if !game_active:
		return

	calculate_time(delta)
	calculate_score()

func calculate_time(delta : float):
	var time_passed = delta * 1000.0
	 
	# signal that timer has been modified
	hex_timer -= time_passed
	if hex_timer <= 0.0:
		remove_hexes(1)
		hex_timer += tile_time
		
	time_score_timer -= time_passed
	if time_score_timer <= 0.0:
		time_score_timer += 1000.0 / score_per_second
		on_add_score(1)

	ground_enemy_timer -= time_passed
	if ground_enemy_timer <= 0:
		ground_enemy_timer += ground_enemy_respawn_time
		spawn_ground_enemy()

	flying_enemy_timer -= time_passed
	if flying_enemy_timer <= 0:
		flying_enemy_timer += flying_enemy_respawn_time
		spawn_flying_enemy()

	total_time += time_to_add - time_passed
	MusicManager.Intensity = 1.0 - total_time / (hex_count * tile_time)
	print_debug(MusicManager.Intensity)
	if total_time <= 0.0:
		pass
		# game over should be handled when the final tile is removed instead of checking the timer
		# game_over()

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

func register_enemy(e : Enemy):
	if !enemies.has(e):
		enemies.append(e)
	e.death_signal.connect(on_enemy_dead)

func deregister_enemy(e : Enemy):
	if e.death_signal.is_connected(on_enemy_dead):
		e.death_signal.disconnect(on_enemy_dead)
	enemies.erase(e)

func on_player_hit(damage : int):
	score_multiplier = 1
	remove_hexes(damage)

func on_enemy_dead(time_reward : int):
	var points = time_reward * score_per_hex * score_multiplier
	on_add_score(points)

	# print("added %d hexes, %d points per hex with score modifier %d" % [time_reward, score_per_hex, score_multiplier])
	# print("total points added: %d" % [points])

	if score_multiplier_max > 0:
		move_toward(score_multiplier, score_multiplier_max, 1)
	else:
		score_multiplier +=1 

	add_hexes(time_reward)

func calculate_score():
	var s = score_to_add
	score += s
	# on_score_modified.emit(s, single_mode)
	score_modified.emit(s)
	score_to_add = 0

func on_add_score(value : int):
	score_to_add += value

func on_out_of_bounds():
	# print("out of bounds! subtracted %d hexes" % [oob_penalty])
	out_of_bounds.emit()
	on_player_hit(oob_penalty)

func on_start_game():
	game_active = true
	game_start.emit()

func on_game_over():
	MusicManager.PlaySongNow(endsong)
	print("GAME OVER")
	game_active = false
	game_over.emit()

func get_ground_spawn_position() -> Vector3:
	var candidates = grid_manager.grid.active_hexes.filter(
		func(h):
			return grid_manager.grid.get_hex_world_coord(h.grid_coordinates).distance_to(player.position) >= 1.2
	)
	
	if candidates.is_empty():
		return Vector3.INF

	var hex = candidates.pick_random()
	return hex.position

var flying_enemy_counter : int = 0
func get_flying_spawn_position() -> Vector4:
	var spawn_radius = (outer_radius + 4) * grid_manager.hex_size * Vector3.FORWARD

	var direction = flying_enemy_counter
	var spawn_rotation = PI * 0.5 * (flying_enemy_counter)
	flying_enemy_counter = (flying_enemy_counter + 1) % 4

	var pos = spawn_radius.rotated(Vector3.UP, spawn_rotation)

	return Vector4(pos.x, pos.y, pos.z, -((direction % 2) * 2 - 1))

func spawn_ground_enemy():
	var pos = get_ground_spawn_position()

	if pos == Vector3.INF:
		return

	var grunt : Enemy = ground_enemy_prefab.instantiate()
	grunt.player = player
	grunt.position = pos
	add_child(grunt)

func spawn_flying_enemy():
	var fpos = get_flying_spawn_position()
	var pos = Vector3(fpos.x, fpos.y, fpos.z)
	var dir = fpos.w

	var fly : Enemy = flying_enemy_prefab.instantiate()
	fly.player = player
	fly.position = pos
	fly.move_speed *= dir
	add_child(fly)
