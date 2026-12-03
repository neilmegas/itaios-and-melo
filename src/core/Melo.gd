class_name Melo
extends Node2D
## Melodeia "Melo": the fairy Dryad half of the detective duo.
##
## Melo never walks. The node's position is the point on the ground (or ledge)
## Melo hovers above; that point drives Y-sorting and depth scaling, while
## CharacterVisual lifts the sprite by the hover height.
##
## - FOLLOW: trails beside and slightly behind Itaios on a damped spring.
## - FLY_TO: flies straight to any point, ignoring the floor navigation, so Melo
##   can reach high shelves and ledges. Calls on_arrived on arrival.
## - PERCH: hovers low over the spot reached with fly_to until rejoin().

signal arrived(at: Vector2)

enum Mode { FOLLOW, FLY_TO, PERCH }

## Art pixels beside Itaios (on the side Itaios walks away from).
@export var side_offset := 26.0
## Art pixels further back in depth, so Melo draws behind Itaios when they overlap.
@export var behind_offset := 5.0
@export var follow_stiffness := 55.0
@export var fly_stiffness := 24.0
@export var max_speed := 260.0
@export var hover_height := 16.0
@export var perch_height := 6.0
@export var bob_amplitude := 2.0
@export var bob_speed := 2.4

@onready var visual: CharacterVisual = $Visual

var partner: Itaios
var mode := Mode.FOLLOW
var depth_scale := 1.0
var _velocity := Vector2.ZERO
var _fly_target := Vector2.ZERO
var _on_arrived := Callable()
var _height := 16.0
var _time := 0.0


func _ready() -> void:
	_height = hover_height
	visual.play_idle()


func _process(delta: float) -> void:
	var step := minf(delta, 0.05)  # keeps the spring stable after a hitch
	_time += step

	# Critically damped spring: smooth, no wobbly overshoot.
	var stiffness := follow_stiffness if mode == Mode.FOLLOW else fly_stiffness
	var damping := 2.0 * sqrt(stiffness)
	var goal := _goal()
	_velocity += ((goal - global_position) * stiffness - _velocity * damping) * step
	_velocity = _velocity.limit_length(max_speed)
	global_position += _velocity * step

	if mode == Mode.FLY_TO and global_position.distance_to(_fly_target) < 1.0 and _velocity.length() < 12.0:
		_arrive()

	_update_look(step)


## Flies straight to [param target] (no floor navigation), then calls [param on_arrived].
## Replaces (cancels) any earlier queued on_arrived.
func fly_to(target: Vector2, on_arrived: Callable = Callable()) -> void:
	_fly_target = target
	_on_arrived = on_arrived
	mode = Mode.FLY_TO


## Returns to Itaios' side and cancels any queued fly_to callback.
func rejoin() -> void:
	_on_arrived = Callable()
	mode = Mode.FOLLOW


## Jumps straight to the follow position (used when a room starts).
func snap_beside_partner() -> void:
	mode = Mode.FOLLOW
	global_position = _goal()
	_velocity = Vector2.ZERO


func set_depth_scale(value: float) -> void:
	depth_scale = value
	visual.set_depth_scale(value)


func is_perched() -> bool:
	return mode == Mode.PERCH


func _goal() -> Vector2:
	if mode != Mode.FOLLOW:
		return _fly_target
	if partner == null:
		return global_position
	var side := -partner.visual.facing
	return partner.global_position + Vector2(side * side_offset, -behind_offset) * partner.depth_scale


func _arrive() -> void:
	mode = Mode.PERCH
	_velocity = Vector2.ZERO
	global_position = _fly_target
	var callback := _on_arrived
	_on_arrived = Callable()
	arrived.emit(global_position)
	if callback.is_valid():
		callback.call()


func _update_look(step: float) -> void:
	var target_height := perch_height if mode == Mode.PERCH else hover_height
	_height = lerpf(_height, target_height, 1.0 - exp(-6.0 * step))
	visual.hover_height = _height + sin(_time * bob_speed) * bob_amplitude

	if _velocity.length() > 20.0:
		visual.play_move()
	else:
		visual.play_idle()

	if absf(_velocity.x) > 12.0:
		visual.set_facing(1 if _velocity.x > 0.0 else -1)
	elif mode == Mode.FOLLOW and partner != null:
		visual.set_facing(partner.visual.facing)
