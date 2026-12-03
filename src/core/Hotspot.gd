class_name Hotspot
extends Area2D
## Something in a room that the cursor can hover and click. MINIMAL Stage 1 version.
##
## For now a hotspot has only a verb (it sets the cursor icon and label), a hover
## priority, and optional marker children:
## - "WalkPoint" (Marker2D): where Itaios stands to interact. Without it he walks
##   to the floor point closest to the hotspot.
## - "MeloPoint" (Marker2D): where Melo flies for the "send_melo" verb.
##   Without it she flies to the hotspot's origin.
## Give it a CollisionShape2D or CollisionPolygon2D child for its clickable area,
## and put the hotspot's origin on the object's centre (both partners turn to face it).
## Set [member conversation_id] to start a conversation when it is reached.
##
## Data IDs, names, Look text, inspections and item use are added by a later stage.

## Physics layer 2 ("hotspots" in Project Settings > Layer Names > 2D Physics).
const COLLISION_LAYER := 2
const WALK_POINT_NODE := "WalkPoint"
const MELO_POINT_NODE := "MeloPoint"

## Snake_case ID, unique across all chapters (CLAUDE.md section 10).
@export var hotspot_id: String = ""
## Cursor verb shown on hover. See SmartCursor for the list.
@export_enum("look", "pick_up", "talk", "use", "send_melo", "go_to") var verb: String = "look"
## When hotspots overlap, the highest hover_priority wins.
@export var hover_priority: int = 0
## Conversation to start when a partner reaches this hotspot (the file
## data/chN/dialogue/<conversation_id>.json). Empty = none.
@export var conversation_id: String = ""


func _ready() -> void:
	collision_layer = 1 << (COLLISION_LAYER - 1)
	collision_mask = 0
	monitoring = false
	input_pickable = false  # BaseRoom finds hotspots with a point query instead


## Where Itaios should stand to interact.
func get_walk_point() -> Vector2:
	var marker := get_node_or_null(WALK_POINT_NODE) as Node2D
	return marker.global_position if marker != null else global_position


## Where Melo should fly for "send_melo".
func get_melo_point() -> Vector2:
	var marker := get_node_or_null(MELO_POINT_NODE) as Node2D
	return marker.global_position if marker != null else global_position
