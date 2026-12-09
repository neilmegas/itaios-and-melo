class_name Npc
extends Node2D
## A non-player character who stands in a room, for example Master Meidias.
## MINIMAL Stage 3 version: stands, depth-scales and turns to face Itaios when a
## conversation that includes them starts. Walking, schedules and data-driven
## placement come later.
##
## Put it in the room's YSortEntities with its origin at the feet, and set
## [member npc_id]. Art: art/characters/<npc_id>/<npc_id>_idle.png, drawn by the
## same CharacterSprite as Itaios and Melo (same canvas, shadow and depth curve).
## Give it a "talk" Hotspot with a conversation_id so the player can speak to it.
## Stage 7: [member hide_when_flag] hides the NPC while a flag condition holds,
## for example someone who leaves the room after a cutscene.

## Data ID, also the speaker ID in dialogue and data/ui/speakers.json.
@export var npc_id: String = ""
## Facing left at the start (art faces right).
@export var facing_left: bool = false
## Size of one animation frame: the NPC's own sprite size (Stage 12). The default
## is the partners' 52x70 canvas.
@export var frame_size: Vector2i = Vector2i(52, 70)
## Hidden while this flag condition holds ("!flag" = hidden until it is set).
## Empty = always shown. Hide its Hotspot with the same flag. (Stage 7)
@export var hide_when_flag: String = ""

## The room this NPC stands in. Set by BaseRoom.
var room: BaseRoom

var _visual: CharacterSprite


func _ready() -> void:
	_visual = CharacterSprite.new()
	_visual.name = "Visual"
	_visual.character_id = npc_id
	_visual.animations = PackedStringArray(["idle"])
	_visual.frame_size = frame_size
	add_child(_visual)
	_visual.set_facing_left(facing_left)
	_visual.snap_to_pixels()
	DialogueManager.conversation_started.connect(_on_conversation_started)
	if not hide_when_flag.strip_edges().is_empty():
		GameState.flags_changed.connect(_on_flags_changed)
		_refresh_visibility()


## Called by BaseRoom when the room is ready.
func attach_to_room(new_room: BaseRoom) -> void:
	room = new_room
	_visual.set_depth_scale(room.depth_scale_at(global_position.y))
	_visual.snap_to_pixels()


## Turns to face the given world x position.
func face_towards(world_x: float) -> void:
	var dx := world_x - global_position.x
	if absf(dx) >= 1.0:
		facing_left = dx < 0.0
		_visual.set_facing_left(facing_left)


func _refresh_visibility() -> void:
	visible = not GameState.check_condition(hide_when_flag)


func _on_flags_changed(_flag_name: String, _value: Variant) -> void:
	_refresh_visibility()


func _on_conversation_started(_conversation_id: String) -> void:
	if room != null and DialogueManager.involves(npc_id):
		face_towards(room.itaios.global_position.x)
