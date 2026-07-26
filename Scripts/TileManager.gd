extends Node

# those queues are for animation only
var remove_queue : Array[HexTile]
var add_queue : Array[HexTile]
var curr_tile : HexTile
var curr_tile_hp : float

# we put tiles marked for removal to the back of the queue
func enqueue(hex : HexTile):
    remove_queue.push_back(hex)

# the first tile in the queue is the oldest one, which should be removed first
func dequeue() -> HexTile:
    return remove_queue.pop_front()

# if we gain time, we should remove most recently enqueued tile from the remove_queue
# and place it in reverse animation queue

# func (delta : float):
    #  pass