class_name ArtProp
extends Node2D
## A small painted picture drawn over a room's background art (Stage 12).
##
## A room painting is one picture, so it cannot change with the story by itself. An
## ArtProp covers or adds one part of it while a flag condition holds:
## - "add" pictures show something that appears (the mended decoy on the workbench,
##   the opened grate, the hidden stairs);
## - "cover" pictures hide a painted item once it is taken (the satchel under the stool,
##   Apollo's tuning key), made from the same painting by tools/import_raw_art.py.
##
## Put ArtProps under Background/ArtProps in the room scene, so they draw over the painting
## and under everyone in the room. The node's position is the picture's top-left corner.
## While the room's background art is missing, the blockout shows the room instead, so an
## ArtProp draws nothing (its picture only matches the painting).

## The picture, through AssetLoader (CLAUDE.md section 7).
@export_file("*.png") var texture_path: String = ""
## Shown only while this flag condition holds (empty = always). Same rule as hotspots:
## a flag name, or "!flag" for "not set".
@export var show_when_flag: String = ""

var _sprite: Sprite2D


func _ready() -> void:
	position = position.round()
	_sprite = Sprite2D.new()
	_sprite.name = "Picture"
	_sprite.centered = false
	_sprite.visible = false
	add_child(_sprite)
	if not show_when_flag.strip_edges().is_empty():
		GameState.flags_changed.connect(_on_flags_changed)
		GameState.state_reset.connect(_refresh)
		_refresh()
	_load_picture.call_deferred()


## True while the picture is shown: its flag condition holds and the room has real art.
func is_showing() -> bool:
	return visible and _sprite.visible


func _load_picture() -> void:
	var room := owner as BaseRoom
	if room != null and room.is_blockout_shown():
		return
	_sprite.texture = AssetLoader.load_texture(texture_path)
	_sprite.visible = true


func _on_flags_changed(_flag_name: String, _value: Variant) -> void:
	_refresh()


func _refresh() -> void:
	visible = show_when_flag.strip_edges().is_empty() or GameState.check_condition(show_when_flag)
