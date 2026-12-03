class_name Itaios
extends CharacterBody2D
## Itaios, the potter's apprentice. Walks on the room's WalkableArea.
##
## Call [method walk_to] to send him somewhere. The NavigationAgent2D plans a
## smooth path around obstacles, and an optional callback runs once he arrives.
## This is how every interaction works: he walks to the object's interaction
## spot first, then the callback does the interaction.
##
## A new [method walk_to] or [method stop] cancels the previous callback, so
## clicking somewhere else always cancels a queued interaction.
##
## Movement runs in _process (not _physics_process) so walking stays smooth on
## 120 Hz and 144 Hz screens. The body keeps an exact position; only the art is
## snapped to whole pixels (see CharacterSprite).

## Emitted when he starts a new walk.
signal walk_started(target: Vector2)
## Emitted when he reaches the end of a walk, just before its callback runs.
signal arrived(at: Vector2)

enum State { IDLE, WALK }

const ANIM_IDLE := "idle"
const ANIM_WALK := "walk_side"
## How far his movement must point sideways before he flips, so walking
## almost straight up or down does not make him flicker left and right.
const FACING_THRESHOLD := 0.2

## Walking speed in pixels per second at depth scale 1.0. Farther away = slower.
@export_range(10.0, 300.0, 1.0) var walk_speed: float = 80.0

## The room he stands in. Set by BaseRoom; null when Itaios.tscn runs on its own.
var room: BaseRoom
var state: State = State.IDLE
var facing_left: bool = false

var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _callback: Callable = Callable()
var _waiting_for_map: bool = false
var _pending_target: Vector2 = Vector2.ZERO
var _depth_scale: float = 1.0

@onready var _agent: NavigationAgent2D = $NavigationAgent2D
@onready var _visual: CharacterSprite = $Visual


func _ready() -> void:
	_visual.play(ANIM_IDLE)
	_visual.set_facing_left(facing_left)
	_visual.snap_to_pixels()


## Called by BaseRoom when the room is ready.
func attach_to_room(new_room: BaseRoom) -> void:
	room = new_room
	_update_depth()


## Walks to [param target_pos] along the walkable floor, then calls [param callback]
## (if valid). Any previous walk and its callback are cancelled.
## If the target is off the floor he walks to the closest reachable point.
func walk_to(target_pos: Vector2, callback: Callable = Callable()) -> void:
	_callback = callback
	if not _is_map_ready():
		_waiting_for_map = true
		_pending_target = target_pos
		return
	_waiting_for_map = false
	_agent.target_position = target_pos
	_agent.get_next_path_position()  # runs the path query now
	_path = _agent.get_current_navigation_path()
	if _path.is_empty():
		_path = PackedVector2Array([target_pos])  # no floor at all: walk straight there
	_path_index = 0
	_set_state(State.WALK)
	walk_started.emit(_path[_path.size() - 1])


## Stops where he is and cancels the queued callback.
func stop() -> void:
	_callback = Callable()
	_waiting_for_map = false
	_path = PackedVector2Array()
	_set_state(State.IDLE)


## Puts him at [param world_pos] at once (no walking), facing left or right.
## Cancels any walk and its callback. Used when he enters a room.
func teleport_to(world_pos: Vector2, face_left: bool) -> void:
	stop()
	global_position = world_pos
	_set_facing(face_left)
	_update_depth()
	_visual.snap_to_pixels()


## The point just above his head, where his subtitles appear.
func get_head_position() -> Vector2:
	return global_position.round() - Vector2(0.0, _visual.get_top_offset())


## True while he still has a callback waiting for him to arrive.
func has_queued_interaction() -> bool:
	return _callback.is_valid()


## Turns to face the given world x position (no turn if it is almost straight ahead).
func face_towards(world_x: float) -> void:
	var dx := world_x - global_position.x
	if absf(dx) >= 1.0:
		_set_facing(dx < 0.0)


## The scale his art is drawn at, from the room's DepthBounds.
func get_depth_scale() -> float:
	return _depth_scale


func _process(delta: float) -> void:
	if _waiting_for_map and _is_map_ready():
		walk_to(_pending_target, _callback)
	if state == State.WALK:
		_step_along_path(delta)
	_update_depth()
	_visual.snap_to_pixels()


func _step_along_path(delta: float) -> void:
	var budget := walk_speed * _depth_scale * delta
	while budget > 0.0 and _path_index < _path.size():
		var next := _path[_path_index]
		var to_next := next - global_position
		var distance := to_next.length()
		if distance > 0.001:
			var direction := to_next / distance
			if absf(direction.x) > FACING_THRESHOLD:
				_set_facing(direction.x < 0.0)
		if distance <= budget:
			global_position = next
			budget -= distance
			_path_index += 1
		else:
			global_position += to_next / distance * budget
			budget = 0.0
	if _path_index >= _path.size():
		_finish_walk()


func _finish_walk() -> void:
	_path = PackedVector2Array()
	_set_state(State.IDLE)
	var callback := _callback
	_callback = Callable()  # cleared first, so the callback may start a new walk
	arrived.emit(global_position)
	if callback.is_valid():
		callback.call()


func _set_state(new_state: State) -> void:
	state = new_state
	_visual.play(ANIM_WALK if state == State.WALK else ANIM_IDLE)


func _set_facing(left: bool) -> void:
	if left != facing_left:
		facing_left = left
		_visual.set_facing_left(left)


func _update_depth() -> void:
	_depth_scale = room.depth_scale_at(global_position.y) if room != null else 1.0
	_visual.set_depth_scale(_depth_scale)


func _is_map_ready() -> bool:
	return NavigationServer2D.map_get_iteration_id(_agent.get_navigation_map()) > 0
