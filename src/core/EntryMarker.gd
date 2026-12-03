@tool
class_name EntryMarker
extends Marker2D
## Where Itaios appears when he enters a room (Melo appears beside him).
##
## Put EntryMarkers under the room's EntryMarkers node, ON the walkable floor.
## SceneRouter picks one by entry ID:
## - A door sends the partners to the marker whose ID is the room they came
##   FROM, for example "ch1_pottery_workshop" in the courtyard.
##   (A door's target_entry_id can ask for a different marker.)
## - City Map travel and reloads use "default".
## In the editor a small arrow shows which way Itaios will face.

## The marker used by City Map travel, reloads, and as the fallback.
const DEFAULT_ID := "default"
const ARROW_COLOR := Color(1.0, 0.83, 0.37)

## Entry ID. Empty = the node's name.
@export var entry_id: String = "":
	set(value):
		entry_id = value
		queue_redraw()
## Itaios faces left when he appears here.
@export var facing_left: bool = false:
	set(value):
		facing_left = value
		queue_redraw()


## The ID SceneRouter looks for: [member entry_id], or the node name if that is empty.
func get_entry_id() -> String:
	return entry_id if not entry_id.is_empty() else String(name)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var direction := -1.0 if facing_left else 1.0
	draw_line(Vector2.ZERO, Vector2(10.0 * direction, 0.0), ARROW_COLOR, 1.0)
	draw_line(Vector2(10.0 * direction, 0.0), Vector2(7.0 * direction, -3.0), ARROW_COLOR, 1.0)
	draw_line(Vector2(10.0 * direction, 0.0), Vector2(7.0 * direction, 3.0), ARROW_COLOR, 1.0)
