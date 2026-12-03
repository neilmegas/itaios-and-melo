class_name BaseRoom
extends Node2D
## Base class for every room. Rooms are scenes that inherit scenes/core/BaseRoom.tscn.
##
## Layers (in draw order):
## - Background (Sprite2D): art/backgrounds/bg_<room_id>.png via AssetLoader.
##   Optional placeholder geometry goes in nodes in the "blockout" group; it is
##   shown only while the background art is missing.
## - WalkableArea (NavigationRegion2D): the floor. Draw its outline; furniture on
##   the floor is cut out with NavigationObstacle2D children that have
##   "Affect Navigation Mesh" on. The floor is re-baked when the room loads.
## - DepthBounds/TopY and BottomY (Marker2D): character scale goes from
##   [member scale_at_top] at TopY (back wall) to [member scale_at_bottom] at BottomY.
## - YSortEntities (y-sorted): Itaios, Melo, NPCs and props people can walk behind.
## - ForegroundProps: always drawn in front of characters.
## - Hotspots: clickable Hotspot areas. They do not draw.
## - Camera2D: follows Itaios, clamped to the background, whole-pixel positions.
## - SmartCursor: shows what a click will do.
## - DetectiveScroll: the clue overlay (J), also used to present clues.
##
## Clicking the floor walks Itaios there (and cancels any queued interaction).
## Clicking a hotspot walks him to its WalkPoint first, then interacts.
## "send_melo" hotspots send Melo flying instead.
## A hotspot with a conversation_id starts that conversation when it is reached.
## While a conversation or the Detective Scroll is open, the room ignores clicks
## and the cursor shows the plain arrow.

## Emitted when a partner reaches a clicked hotspot and the interaction happens.
## [param partner] is the Itaios or Melo node that got there.
signal hotspot_reached(hotspot: Hotspot, partner: Node2D)

## Input action names (CLAUDE.md section 9). They move to an input singleton later.
const ACTION_INTERACT := &"interact"
const BACKGROUND_PATH := "res://art/backgrounds/bg_%s.png"
const BLOCKOUT_GROUP := &"blockout"
## A click within this many pixels of the walkable floor counts as "on the floor".
const FLOOR_PICK_DISTANCE := 1.5

## Room ID from data/chN/rooms.json, for example "ch1_pottery_workshop".
@export var room_id: String = ""
## Background art. Empty = art/backgrounds/bg_<room_id>.png.
@export_file("*.png", "*.webp") var background_path: String = ""
## Room size in pixels, used while the background art is missing.
## Real art sets the size itself. Wider than 480 = a scrolling room.
@export var room_size: Vector2i = Vector2i(480, 270)
## Character scale at TopY (the back wall).
@export_range(0.25, 2.0, 0.01) var scale_at_top: float = 0.78
## Character scale at BottomY (the foreground).
@export_range(0.25, 2.0, 0.01) var scale_at_bottom: float = 1.05
## How quickly the camera catches up with Itaios. 0 = locked to him.
@export_range(0.0, 30.0, 0.5) var camera_follow_speed: float = 6.0

var _camera_position: Vector2 = Vector2.ZERO

@onready var background: Sprite2D = $Background
@onready var walkable_area: NavigationRegion2D = $WalkableArea
@onready var top_y: Marker2D = $DepthBounds/TopY
@onready var bottom_y: Marker2D = $DepthBounds/BottomY
@onready var entities: Node2D = $YSortEntities
@onready var camera: Camera2D = $Camera2D
@onready var itaios: Itaios = %Itaios
@onready var melo: Melo = %Melo
@onready var cursor: SmartCursor = get_node_or_null("%SmartCursor") as SmartCursor
@onready var scroll: DetectiveScroll = get_node_or_null("%DetectiveScroll") as DetectiveScroll


func _ready() -> void:
	process_priority = 10  # after the characters have moved this frame
	_setup_background()
	_bake_walkable_area()

	for child: Node in entities.get_children():
		if child.has_method("attach_to_room"):
			child.call("attach_to_room", self)
	melo.follow(itaios)
	_setup_camera()


func _process(delta: float) -> void:
	_update_camera(delta)
	_update_cursor()


func _unhandled_input(event: InputEvent) -> void:
	if is_world_input_blocked():
		return
	if event.is_action_pressed(ACTION_INTERACT):
		get_viewport().set_input_as_handled()
		click_at(get_global_mouse_position())


# --- Public API ---------------------------------------------------------------

## Does what a left-click at [param world_pos] does: walk on the floor, or
## interact with the hotspot there. Any queued interaction is cancelled first.
func click_at(world_pos: Vector2) -> void:
	if not is_navigation_ready():
		return
	var hotspot := hotspot_at(world_pos)
	if hotspot == null:
		melo.follow(itaios)
		itaios.walk_to(closest_floor_point(world_pos))  # no callback: cancels a queued one
	elif hotspot.verb == String(SmartCursor.VERB_SEND_MELO):
		itaios.stop()
		itaios.face_towards(hotspot.get_melo_point().x)
		melo.fly_to(hotspot.get_melo_point(), _on_partner_arrived.bind(hotspot, melo))
	else:
		melo.follow(itaios)
		itaios.walk_to(closest_floor_point(hotspot.get_walk_point()), _on_partner_arrived.bind(hotspot, itaios))


## True while a conversation or an overlay (the Detective Scroll) is open,
## so clicks must not walk the partners around behind it.
func is_world_input_blocked() -> bool:
	return DialogueManager.is_active() or (scroll != null and scroll.is_open())


## Character scale for a feet position at [param world_y], from DepthBounds.
func depth_scale_at(world_y: float) -> float:
	var top := top_y.global_position.y
	var bottom := bottom_y.global_position.y
	if is_equal_approx(top, bottom):
		return scale_at_bottom
	var t := clampf(inverse_lerp(top, bottom, world_y), 0.0, 1.0)
	return lerpf(scale_at_top, scale_at_bottom, t)


## The topmost enabled hotspot under [param world_pos], or null.
func hotspot_at(world_pos: Vector2) -> Hotspot:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = world_pos
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = 1 << (Hotspot.COLLISION_LAYER - 1)
	var best: Hotspot = null
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_point(query, 32):
		var hotspot := hit.get("collider") as Hotspot
		if hotspot != null and is_ancestor_of(hotspot) and (best == null or hotspot.hover_priority > best.hover_priority):
			best = hotspot
	return best


## The walkable point closest to [param world_pos].
func closest_floor_point(world_pos: Vector2) -> Vector2:
	if not is_navigation_ready():
		return world_pos
	return NavigationServer2D.map_get_closest_point(walkable_area.get_navigation_map(), world_pos)


## True if [param world_pos] is on the walkable floor.
func is_on_floor(world_pos: Vector2) -> bool:
	return is_navigation_ready() and closest_floor_point(world_pos).distance_to(world_pos) <= FLOOR_PICK_DISTANCE


## False for the first frame or two, until the navigation map has synced.
func is_navigation_ready() -> bool:
	return NavigationServer2D.map_get_iteration_id(walkable_area.get_navigation_map()) > 0


## Size of the room in pixels (the background's size).
func get_room_size() -> Vector2i:
	return room_size


# --- Setup --------------------------------------------------------------------

func _setup_background() -> void:
	var path := background_path if not background_path.is_empty() else BACKGROUND_PATH % room_id
	var has_art := AssetLoader.has_texture(path)
	background.centered = false
	background.position = Vector2.ZERO
	background.texture = AssetLoader.load_texture(path, room_size)
	if has_art:
		room_size = Vector2i(background.texture.get_size())

	# Blockout geometry stands in for missing art and hides once real art exists.
	var has_blockout := false
	for node: Node in get_tree().get_nodes_in_group(BLOCKOUT_GROUP):
		if is_ancestor_of(node) and node is CanvasItem:
			(node as CanvasItem).visible = not has_art
			has_blockout = true
	if has_blockout and not has_art:
		background.self_modulate.a = 0.0  # hide the checkerboard, keep the blockout


func _bake_walkable_area() -> void:
	var navigation := walkable_area.navigation_polygon
	if navigation == null:
		push_error("BaseRoom '%s': WalkableArea has no NavigationPolygon, so nobody can walk." % room_id)
		return
	if navigation.get_outline_count() > 0:
		walkable_area.bake_navigation_polygon(false)  # also cuts out NavigationObstacle2D furniture


func _setup_camera() -> void:
	camera.position_smoothing_enabled = false
	camera.limit_smoothed = false
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = room_size.x
	camera.limit_bottom = room_size.y
	camera.process_priority = process_priority + 1
	camera.make_current()
	_camera_position = _clamp_camera(itaios.global_position)
	camera.global_position = _camera_position.round()


# --- Per frame ----------------------------------------------------------------

func _update_camera(delta: float) -> void:
	var target := _clamp_camera(itaios.global_position)
	if camera_follow_speed <= 0.0:
		_camera_position = target
	else:
		_camera_position = _camera_position.lerp(target, 1.0 - exp(-camera_follow_speed * delta))
	camera.global_position = _camera_position.round()


## Keeps the camera's view inside the room. Rooms narrower than the screen are centred.
func _clamp_camera(point: Vector2) -> Vector2:
	var half := get_viewport_rect().size * 0.5
	var size := Vector2(room_size)
	return Vector2(
		clampf(point.x, half.x, size.x - half.x) if size.x > half.x * 2.0 else size.x * 0.5,
		clampf(point.y, half.y, size.y - half.y) if size.y > half.y * 2.0 else size.y * 0.5
	)


func _update_cursor() -> void:
	if cursor == null:
		return
	if is_world_input_blocked():
		cursor.set_verb(SmartCursor.VERB_DEFAULT)
		return
	var mouse := get_global_mouse_position()
	var hotspot := hotspot_at(mouse)
	if hotspot != null:
		cursor.set_verb(StringName(hotspot.verb))
	elif is_on_floor(mouse):
		cursor.set_verb(SmartCursor.VERB_WALK)
	else:
		cursor.set_verb(SmartCursor.VERB_DEFAULT)


func _on_partner_arrived(hotspot: Hotspot, partner: Node2D) -> void:
	# Equal partners: both turn to the object, whoever got there.
	itaios.face_towards(hotspot.global_position.x)
	melo.face_towards(hotspot.global_position.x)
	if partner == melo:
		itaios.face_towards(melo.global_position.x)
	AudioManager.play_ui(AudioManager.SOUND_INTERACT)
	print("[%s] %s reached '%s' (%s)" % [room_id, partner.name, hotspot.hotspot_id, hotspot.verb])
	hotspot_reached.emit(hotspot, partner)
	if not hotspot.conversation_id.is_empty():
		DialogueManager.start(hotspot.conversation_id)
