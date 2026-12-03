class_name BaseRoom
extends Node2D
## Base for every room. Make a new room with Scene > New Inherited Scene from
## res://scenes/core/BaseRoom.tscn, then fill in these layers:
##
##   Background      Sprite2D. Its texture comes from background_path via AssetLoader.
##   Blockout        Placeholder shapes. Hidden automatically once real background art exists.
##   Hotspots        Hotspot nodes (clickable areas with a verb).
##   WalkableArea    NavigationRegion2D. Draw the floor as the "Floor" Polygon2D and
##                   anything to walk around as Polygon2D nodes under "Obstacles".
##                   The navigation mesh is baked from them when the room starts.
##   DepthBounds     Markers TopY and BottomY. Characters scale from back_scale at TopY
##                   to front_scale at BottomY.
##   YSortEntities   Itaios, Melo and props, drawn in order of their feet (y position).
##   ForegroundProps Always drawn in front of the characters.
##   Camera2D        Follows Itaios, clamped to the background bounds.
##
## Clicking: one left click does whatever the SmartCursor shows. Clicking the
## floor (or anywhere without a hotspot) walks there and cancels any
## interaction still queued for Itaios or Melo.

signal hotspot_reached(hotspot: Hotspot)

const SMART_CURSOR_SCENE := preload("res://scenes/ui/SmartCursor.tscn")

@export_file("*.png", "*.webp") var background_path := ""
## Room size used when the background art is missing (real art sets its own size).
@export var room_size := Vector2i(480, 270)
@export_range(0.1, 2.0, 0.01) var back_scale := 0.78
@export_range(0.1, 2.0, 0.01) var front_scale := 1.05
## How far (art pixels) the walkable mesh keeps Itaios' feet from the floor edges.
@export var walk_margin := 4.0
@export var camera_follow_speed := 5.0
## Shows the Floor and Obstacles shapes while the game runs (for room building).
@export var show_walkable_debug := false

@onready var background: Sprite2D = $Background
@onready var blockout: Node2D = $Blockout
@onready var hotspots: Node2D = $Hotspots
@onready var walkable_area: NavigationRegion2D = $WalkableArea
@onready var top_y: Marker2D = $DepthBounds/TopY
@onready var bottom_y: Marker2D = $DepthBounds/BottomY
@onready var entities: Node2D = $YSortEntities
@onready var camera: Camera2D = $Camera2D
@onready var itaios: Itaios = $YSortEntities/Itaios
@onready var melo: Melo = $YSortEntities/Melo

var cursor: SmartCursor
## Room bounds in world pixels (the background's size).
var bounds := Rect2()
var _floor_shape := PackedVector2Array()
var _obstacle_shapes: Array[PackedVector2Array] = []
var _camera_position := Vector2.ZERO


func _ready() -> void:
	_setup_background()
	_bake_walkable_area()
	_setup_cursor()
	melo.partner = itaios
	_update_depth()
	melo.snap_beside_partner()
	_setup_camera()


func _process(delta: float) -> void:
	_update_depth()
	_update_camera(delta)
	_update_cursor()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_on_click(get_global_mouse_position())
		get_viewport().set_input_as_handled()


## Character scale for a feet position [param y]: back_scale at TopY, front_scale at BottomY.
func get_depth_scale(y: float) -> float:
	var top := top_y.global_position.y
	var bottom := bottom_y.global_position.y
	if is_equal_approx(top, bottom):
		return front_scale
	return lerpf(back_scale, front_scale, clampf((y - top) / (bottom - top), 0.0, 1.0))


## True if [param point] is on the walkable floor (inside Floor, outside every obstacle).
func is_walkable(point: Vector2) -> bool:
	if _floor_shape.size() < 3 or not Geometry2D.is_point_in_polygon(point, _floor_shape):
		return false
	for shape in _obstacle_shapes:
		if Geometry2D.is_point_in_polygon(point, shape):
			return false
	return true


## The nearest point Itaios can actually stand on.
func closest_walkable_point(point: Vector2) -> Vector2:
	var map := walkable_area.get_navigation_map()
	if NavigationServer2D.map_get_iteration_id(map) == 0:
		return point  # navigation not ready yet (first frame)
	return NavigationServer2D.map_get_closest_point(map, point)


## The top-most hotspot under [param point], or null.
func hotspot_at(point: Vector2) -> Hotspot:
	var children := hotspots.get_children()
	for i in range(children.size() - 1, -1, -1):
		var hotspot := children[i] as Hotspot
		if hotspot != null and hotspot.contains_point(point):
			return hotspot
	return null


# --- Setup -----------------------------------------------------------------------

func _setup_background() -> void:
	background.centered = false
	background.texture = AssetLoader.load_texture(background_path, room_size)
	var has_art := AssetLoader.has_texture(background_path)
	blockout.visible = not has_art
	# With no art, the blockout covers the room; show the labeled placeholder only
	# if there is no blockout either.
	background.visible = has_art or blockout.get_child_count() == 0
	bounds = Rect2(Vector2.ZERO, background.texture.get_size())


func _bake_walkable_area() -> void:
	var floor_node := walkable_area.get_node_or_null("Floor") as Polygon2D
	var obstacles := walkable_area.get_node_or_null("Obstacles")
	if floor_node == null or floor_node.polygon.size() < 3:
		push_warning("BaseRoom '%s': no WalkableArea/Floor polygon, so nobody can walk." % name)
		return

	_floor_shape = _world_shape(floor_node)
	var navigation := NavigationPolygon.new()
	navigation.agent_radius = walk_margin
	navigation.add_outline(_region_shape(floor_node))
	var source := NavigationMeshSourceGeometryData2D.new()
	floor_node.visible = show_walkable_debug
	if obstacles != null:
		for child in obstacles.get_children():
			var obstacle := child as Polygon2D
			if obstacle != null and obstacle.polygon.size() >= 3:
				source.add_obstruction_outline(_region_shape(obstacle))
				_obstacle_shapes.append(_world_shape(obstacle))
				obstacle.visible = show_walkable_debug
	NavigationServer2D.bake_from_source_geometry_data(navigation, source)
	walkable_area.navigation_polygon = navigation


func _setup_cursor() -> void:
	cursor = get_tree().get_first_node_in_group("smart_cursor") as SmartCursor
	if cursor == null:
		cursor = SMART_CURSOR_SCENE.instantiate() as SmartCursor
		add_child(cursor)


func _setup_camera() -> void:
	camera.limit_left = floori(bounds.position.x)
	camera.limit_top = floori(bounds.position.y)
	camera.limit_right = ceili(bounds.end.x)
	camera.limit_bottom = ceili(bounds.end.y)
	camera.make_current()
	_camera_position = _camera_goal()
	camera.global_position = _camera_position.round()


# --- Every frame -------------------------------------------------------------------

func _update_depth() -> void:
	itaios.set_depth_scale(get_depth_scale(itaios.global_position.y))
	melo.set_depth_scale(get_depth_scale(melo.global_position.y))


func _update_camera(delta: float) -> void:
	_camera_position = _camera_position.lerp(_camera_goal(), 1.0 - exp(-camera_follow_speed * delta))
	camera.global_position = _camera_position.round()


## Camera centre that keeps Itaios in view without ever showing past the background.
func _camera_goal() -> Vector2:
	var view := Vector2(
		float(ProjectSettings.get_setting("display/window/size/viewport_width", 480)),
		float(ProjectSettings.get_setting("display/window/size/viewport_height", 270))
	)
	var half := view * 0.5
	var target := itaios.global_position
	var goal := bounds.get_center()
	if bounds.size.x > view.x:
		goal.x = clampf(target.x, bounds.position.x + half.x, bounds.end.x - half.x)
	if bounds.size.y > view.y:
		goal.y = clampf(target.y, bounds.position.y + half.y, bounds.end.y - half.y)
	return goal


func _update_cursor() -> void:
	var point := get_global_mouse_position()
	var hotspot := hotspot_at(point)
	if hotspot != null:
		cursor.set_verb(hotspot.verb)
	elif is_walkable(point):
		cursor.set_verb("walk")
	else:
		cursor.set_verb("")


# --- Clicks ------------------------------------------------------------------------

func _on_click(point: Vector2) -> void:
	var hotspot := hotspot_at(point)
	if hotspot == null:
		# Plain walk: replaces (cancels) whatever Itaios or Melo still had queued.
		melo.rejoin()
		itaios.walk_to(closest_walkable_point(point))
		return

	if hotspot.verb == "send_melo":
		itaios.stop()
		itaios.face_toward(hotspot.get_focus_point())
		melo.fly_to(hotspot.get_interaction_spot(), _on_hotspot_reached.bind(hotspot))
	else:
		melo.rejoin()
		itaios.walk_to(closest_walkable_point(hotspot.get_interaction_spot()), _on_hotspot_reached.bind(hotspot))


func _on_hotspot_reached(hotspot: Hotspot) -> void:
	if hotspot.verb != "send_melo":
		itaios.face_toward(hotspot.get_focus_point())
	hotspot.activate()
	hotspot_reached.emit(hotspot)
	print("[%s] %s -> %s" % [name, hotspot.verb, hotspot.hotspot_id])


# --- Helpers -------------------------------------------------------------------------

## A Polygon2D's points in world space.
func _world_shape(shape: Polygon2D) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point in shape.polygon:
		points.append(shape.to_global(point + shape.offset))
	return points


## A Polygon2D's points in WalkableArea's local space (what the navigation mesh uses).
func _region_shape(shape: Polygon2D) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point in shape.polygon:
		points.append(walkable_area.to_local(shape.to_global(point + shape.offset)))
	return points
