class_name Hotspot
extends Polygon2D
## A clickable area in a room (Stage 1 minimal version).
##
## Draw the clickable shape with the Polygon2D editor. Its colour only shows in
## the editor; at runtime it is invisible except for a short flash on use.
## Add a Marker2D child named "InteractionSpot" where Itaios should stand (or,
## for "send_melo", where Melo should fly). Without one, the bottom-centre of
## the shape is used.
##
## What an interaction actually does (descriptions, items, dialogue) is hooked
## up from data/ in a later stage. For now it flashes and emits [signal activated].

signal activated(hotspot: Hotspot)

const FLASH_COLOR := Color(1.0, 0.97, 0.80, 0.55)

## Stable ID, matching the room's data once data/ is hooked up.
@export var hotspot_id := ""
## Cursor verb shown on hover and the action used on click.
@export_enum("look", "pick_up", "talk", "use", "send_melo", "go_to") var verb := "look"


func _ready() -> void:
	color = Color(FLASH_COLOR, 0.0)  # invisible at runtime; the editor keeps the scene colour


func contains_point(world_point: Vector2) -> bool:
	return visible and polygon.size() >= 3 \
			and Geometry2D.is_point_in_polygon(to_local(world_point) - offset, polygon)


## Where Itaios walks to (or Melo flies to) before interacting.
func get_interaction_spot() -> Vector2:
	var spot := get_node_or_null("InteractionSpot") as Node2D
	if spot != null:
		return spot.global_position
	var area := _local_bounds()
	return to_global(Vector2(area.get_center().x, area.end.y) + offset)


## The middle of the shape: what Itaios turns to look at.
func get_focus_point() -> Vector2:
	return to_global(_local_bounds().get_center() + offset)


## Called by the room once Itaios (or Melo) has reached the interaction spot.
func activate() -> void:
	flash()
	activated.emit(self)


func flash() -> void:
	color = FLASH_COLOR
	create_tween().tween_property(self, "color", Color(FLASH_COLOR, 0.0), 0.4)


func _local_bounds() -> Rect2:
	if polygon.is_empty():
		return Rect2()
	var area := Rect2(polygon[0], Vector2.ZERO)
	for point in polygon:
		area = area.expand(point)
	return area
