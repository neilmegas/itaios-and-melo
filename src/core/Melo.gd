class_name Melo
extends Node2D
## Melodeia ("Melo"), the Dryad. Flies beside Itaios as an equal partner.
##
## - FOLLOW: glides to Itaios' side with a damped spring, so she trails a little
##   behind him while he walks and settles beside him when he stops.
## - [method fly_to]: flies straight to any point, ignoring the walkable floor,
##   so she can reach high ledges. An optional callback runs on arrival.
## - Always hovers with a gentle bob that moves in whole pixels.
##
## Her node position is her "anchor": the point she floats above. Depth scale
## and draw order use the anchor, and her shadow is drawn there.
## She uses the same CharacterSprite (canvas, shadow, depth scale) as Itaios.

## Emitted when a [method fly_to] trip ends, just before its callback runs.
signal arrived(at: Vector2)

enum Mode { FOLLOW, FLY_TO, HOLD }

const ANIM_IDLE := "idle"
const ANIM_FLY := "fly_side"
## Speed (px/s) above which she plays her flying animation and faces where she goes.
const MOVING_SPEED := 14.0
## How close (px) counts as "arrived" for fly_to.
const ARRIVE_DISTANCE := 0.75
## The happy flutter ([method flutter]): how long it lasts and how high she hops.
const FLUTTER_SECONDS := 0.45
const FLUTTER_HEIGHT := 4

## Whole pixels her body floats above her anchor and shadow.
@export_range(0, 64) var hover_height: int = 12
## Height of the hover bob, in whole pixels.
@export_range(0, 8) var bob_amplitude: int = 2
## Speed of the hover bob (radians per second).
@export_range(0.1, 10.0, 0.1) var bob_speed: float = 2.2
## Distance beside Itaios (px at depth scale 1.0).
@export_range(0.0, 80.0, 1.0) var side_offset: float = 36.0
## How far behind Itaios (px, towards the back wall) she floats, so she is drawn
## behind him when they overlap.
@export_range(0.0, 20.0, 0.5) var depth_offset: float = 3.0
## Spring time while following. Bigger = lazier trailing.
@export_range(0.05, 2.0, 0.01) var follow_smooth_time: float = 0.35
## Spring time while flying to a point.
@export_range(0.05, 2.0, 0.01) var fly_smooth_time: float = 0.3
## Top speed in px/s.
@export_range(10.0, 600.0, 1.0) var max_speed: float = 160.0
## Seconds Itaios must face a new way before she swaps to his other side.
@export_range(0.0, 2.0, 0.05) var side_swap_delay: float = 0.35

## The room she is in. Set by BaseRoom.
var room: BaseRoom
## Who she follows (normally Itaios).
var partner: Node2D
var mode: Mode = Mode.FOLLOW
var facing_left: bool = false
var velocity: Vector2 = Vector2.ZERO

var _target: Vector2 = Vector2.ZERO
var _callback: Callable = Callable()
var _time: float = 0.0
var _side: float = -1.0  # -1 = on the partner's left, +1 = on the right
var _side_timer: float = 0.0
var _flutter_left: float = 0.0

@onready var _visual: CharacterSprite = $Visual


func _ready() -> void:
	process_priority = 1  # after Itaios has moved this frame
	_visual.play(ANIM_IDLE)
	_visual.elevation = hover_height
	_visual.snap_to_pixels()


## Called by BaseRoom when the room is ready.
func attach_to_room(new_room: BaseRoom) -> void:
	room = new_room
	_update_depth()


## Returns to [param new_partner]'s side. Cancels a pending fly_to callback.
func follow(new_partner: Node2D) -> void:
	partner = new_partner
	_callback = Callable()
	mode = Mode.FOLLOW


## Flies straight to [param target_pos] (ignoring the floor), then calls
## [param callback]. She stays there until [method follow] is called.
## Cancels any previous fly_to callback.
func fly_to(target_pos: Vector2, callback: Callable = Callable()) -> void:
	_target = target_pos
	_callback = callback
	mode = Mode.FLY_TO


## Appears beside [param new_partner] at once (no flying), facing the same
## way, then follows them. Used when the partners enter a room.
func place_beside(new_partner: Node2D) -> void:
	follow(new_partner)
	var partner_faces_left := "facing_left" in new_partner and bool(new_partner.get("facing_left"))
	_side = 1.0 if partner_faces_left else -1.0
	_side_timer = 0.0
	global_position = _follow_target(0.0)
	velocity = Vector2.ZERO
	_set_facing(partner_faces_left)
	_update_depth()
	_visual.snap_to_pixels()


## A quick happy hop in whole pixels (used when she reaches something).
func flutter() -> void:
	_flutter_left = FLUTTER_SECONDS


## The middle of her body in world coordinates (where her sparkles and her
## Driada Sense ring start).
func get_body_center() -> Vector2:
	return global_position.round() - Vector2(0.0, roundf(_visual.get_top_offset() * 0.55))


## The point just above her head, where her subtitles appear.
func get_head_position() -> Vector2:
	return global_position.round() - Vector2(0.0, _visual.get_top_offset())


## Turns to face the given world x position.
func face_towards(world_x: float) -> void:
	var dx := world_x - global_position.x
	if absf(dx) >= 1.0:
		_set_facing(dx < 0.0)


func _process(delta: float) -> void:
	_time += delta
	match mode:
		Mode.FOLLOW:
			_target = _follow_target(delta)
			global_position = _smooth_damp(global_position, _target, follow_smooth_time, delta)
		Mode.FLY_TO:
			global_position = _smooth_damp(global_position, _target, fly_smooth_time, delta)
			if global_position.distance_to(_target) <= ARRIVE_DISTANCE:
				_arrive()
		Mode.HOLD:
			velocity = Vector2.ZERO

	var moving := velocity.length() > MOVING_SPEED
	_visual.play(ANIM_FLY if moving else ANIM_IDLE)
	if moving and absf(velocity.x) > MOVING_SPEED * 0.5:
		_set_facing(velocity.x < 0.0)
	elif mode == Mode.FOLLOW and partner != null and "facing_left" in partner:
		_set_facing(bool(partner.get("facing_left")))

	var hop := 0
	if _flutter_left > 0.0:
		_flutter_left = maxf(_flutter_left - delta, 0.0)
		hop = roundi(sin((1.0 - _flutter_left / FLUTTER_SECONDS) * PI) * float(FLUTTER_HEIGHT))
	_visual.elevation = hover_height + hop + roundi(sin(_time * bob_speed) * float(bob_amplitude))
	_update_depth()
	_visual.snap_to_pixels()


func _arrive() -> void:
	global_position = _target
	velocity = Vector2.ZERO
	mode = Mode.HOLD
	var callback := _callback
	_callback = Callable()
	arrived.emit(global_position)
	if callback.is_valid():
		callback.call()


## The spot beside the partner: on the side behind the way he faces, and a few
## pixels further back, scaled by depth so it looks right near and far.
func _follow_target(delta: float) -> Vector2:
	if partner == null:
		return global_position
	var wanted_side := -1.0
	if "facing_left" in partner and bool(partner.get("facing_left")):
		wanted_side = 1.0
	if wanted_side != _side:
		_side_timer += delta
		if _side_timer >= side_swap_delay:
			_side = wanted_side
			_side_timer = 0.0
	else:
		_side_timer = 0.0

	var anchor := partner.global_position
	var depth_scale := room.depth_scale_at(anchor.y) if room != null else 1.0
	var offset := side_offset * depth_scale
	var x := anchor.x + _side * offset
	if room != null:
		var width := float(room.get_room_size().x)
		var margin := offset * 0.5
		if x < margin or x > width - margin:
			x = anchor.x - _side * offset  # no room on this side: use the other one
	return Vector2(x, anchor.y - depth_offset)


## Critically damped spring ("smooth damp"). Stable at any frame rate,
## never overshoots, and respects [member max_speed].
func _smooth_damp(current: Vector2, target: Vector2, smooth_time: float, delta: float) -> Vector2:
	if delta <= 0.0:
		return current
	var omega := 2.0 / maxf(smooth_time, 0.0001)
	var x := omega * delta
	var decay := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change := (current - target).limit_length(max_speed * smooth_time)
	var temp := (velocity + omega * change) * delta
	velocity = (velocity - omega * temp) * decay
	var result := (current - change) + (change + temp) * decay
	if (target - current).dot(result - target) > 0.0:
		result = target
		velocity = Vector2.ZERO
	return result


func _set_facing(left: bool) -> void:
	if left != facing_left:
		facing_left = left
		_visual.set_facing_left(left)


func _update_depth() -> void:
	var depth_scale := room.depth_scale_at(global_position.y) if room != null else 1.0
	_visual.set_depth_scale(depth_scale)
