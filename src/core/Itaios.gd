class_name Itaios
extends CharacterBody2D
## Itaios, the potter's apprentice: the walking half of the detective duo.
##
## - Pathfinding with NavigationAgent2D over the room's WalkableArea.
## - Smooth start and stop, eased arrival, left/right facing flip.
## - Idle / walk state machine driving CharacterVisual.
## - Depth scale is set by the room every frame (set_depth_scale); walking
##   speed shrinks with it so steps look right at the back of the room.
##
## walk_to(target, on_arrived) is how every interaction starts: Itaios walks to
## the object's interaction spot first, then on_arrived runs. Any new command
## (walk_to or stop) cancels the previous, still-queued on_arrived.

signal arrived(at: Vector2)

enum State { IDLE, WALKING }

## Art pixels per second at depth scale 1.0.
@export var walk_speed := 84.0
@export var acceleration := 520.0
## Distance before the target where Itaios starts easing in.
@export var arrive_slowdown := 10.0

@onready var visual: CharacterVisual = $Visual
@onready var agent: NavigationAgent2D = $NavigationAgent2D

var state := State.IDLE
var depth_scale := 1.0
var _on_arrived := Callable()


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	visual.play_idle()


func _physics_process(delta: float) -> void:
	if state != State.WALKING:
		return
	if agent.is_navigation_finished():
		_arrive()
		return

	var to_next := agent.get_next_path_position() - global_position
	var speed := walk_speed * depth_scale
	var remaining := global_position.distance_to(agent.get_final_position())
	if remaining < arrive_slowdown:
		speed *= maxf(0.35, remaining / arrive_slowdown)
	var desired := to_next.normalized() * speed if to_next.length() > 0.01 else Vector2.ZERO
	velocity = velocity.move_toward(desired, acceleration * delta)

	var before := global_position
	move_and_slide()
	visual.add_stride(global_position.distance_to(before))
	if absf(velocity.x) > 6.0:
		visual.set_facing(1 if velocity.x > 0.0 else -1)


## Walks to [param target] along the floor, then calls [param on_arrived].
## Replaces (cancels) any earlier queued on_arrived.
func walk_to(target: Vector2, on_arrived: Callable = Callable()) -> void:
	_on_arrived = on_arrived
	agent.target_position = target
	_set_state(State.WALKING)


## Stops on the spot and cancels any queued interaction.
func stop() -> void:
	_on_arrived = Callable()
	velocity = Vector2.ZERO
	_set_state(State.IDLE)


func face_toward(point: Vector2) -> void:
	if absf(point.x - global_position.x) > 1.0:
		visual.set_facing(1 if point.x > global_position.x else -1)


func set_depth_scale(value: float) -> void:
	depth_scale = value
	visual.set_depth_scale(value)


func is_walking() -> bool:
	return state == State.WALKING


func _arrive() -> void:
	velocity = Vector2.ZERO
	_set_state(State.IDLE)
	# Clear before calling, so a callback may safely start a new walk_to().
	var callback := _on_arrived
	_on_arrived = Callable()
	arrived.emit(global_position)
	if callback.is_valid():
		callback.call()


func _set_state(new_state: State) -> void:
	state = new_state
	if state == State.WALKING:
		visual.play_move()
	else:
		visual.play_idle()
