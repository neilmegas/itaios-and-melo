class_name MiniGame
extends Control
## Base class for every mini-game scene (scenes/minigames/<Name>.tscn, script
## in src/minigames/). The MiniGameManager (CLAUDE.md section 20) loads the
## scene, adds it to its overlay and calls [method begin] with the mini-game's
## record from data/chN/minigames.json.
##
## A mini-game:
## - emits [signal solved] once, the moment the puzzle is finished (the manager
##   records the flag straight away, so nothing is lost if the game closes);
## - then shows its own "well done" moment and emits [signal continue_requested]
##   when the player is ready to go back to the room;
## - emits [signal leave_requested] when the player wants to stop early (the
##   manager keeps [method get_progress] and passes it back next time);
## - tells the SmartCursor what to show ([method get_cursor_verb],
##   [method get_hover_label]).
##
## Player-facing text comes from the record (title, instructions, lines) and from
## data/ui/minigames.json ([method ui_text]), never from code (CLAUDE.md section 2).

## Emitted once, when the puzzle is finished.
signal solved
## Emitted when the player is done with the "well done" moment.
signal continue_requested
## Emitted when the player wants to leave before finishing.
signal leave_requested

const UI_TEXT_PATH := "res://data/ui/minigames.json"
## Keys every mini-game may use from data/ui/minigames.json.
const UI_TEXT_KEYS: PackedStringArray = [
	"help_button", "rotate_on", "rotate_off", "leave_button", "continue_button",
	"progress", "all_done", "pipes_progress", "pipes_done", "rings_progress", "rings_done", "ring_hover",
	"crest_progress", "crest_done", "crest_pick", "crest_place", "crest_info",
	"vault_progress", "vault_done", "vault_pick", "vault_place", "vault_niche", "vault_ring", "vault_center",
	"vault_info",
]

static var _ui_text: Dictionary = {}

## The mini-game's ID (data/chN/minigames.json).
var minigame_id: String = ""
## Its record from GameData.get_minigame().
var definition: Dictionary = {}

var _solved: bool = false
var _beat_counts: Dictionary = {}  # situation -> times played


## Starts the mini-game with its [param record] and the [param progress] it
## returned from [method get_progress] last time ({} for a fresh start).
func begin(record: Dictionary, progress: Dictionary) -> void:
	definition = record
	minigame_id = String(record.get("id", ""))
	_begin(progress)


## True once the puzzle has been finished.
func is_solved() -> bool:
	return _solved


## What to remember if the player leaves early (given back to [method begin]).
func get_progress() -> Dictionary:
	return {}


## The SmartCursor verb for the mouse's current position.
func get_cursor_verb() -> StringName:
	return SmartCursor.VERB_DEFAULT


## The SmartCursor label for the mouse's current position ("" for none).
func get_hover_label() -> String:
	return ""


## Finishes the puzzle at once (DebugConsole: "minigame solve").
func solve_instantly() -> void:
	pass


## A number from the record's "settings", or [param default].
func get_setting_float(key: String, default: float) -> float:
	var settings: Dictionary = definition.get("settings", {})
	var value: Variant = settings.get(key, default)
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return float(value)
	push_error("MiniGame '%s': setting '%s' must be a number." % [minigame_id, key])
	return default


## A true/false value from the record's "settings", or [param default].
func get_setting_bool(key: String, default: bool) -> bool:
	var settings: Dictionary = definition.get("settings", {})
	var value: Variant = settings.get(key, default)
	if typeof(value) == TYPE_BOOL:
		return value
	push_error("MiniGame '%s': setting '%s' must be true or false." % [minigame_id, key])
	return default


## A list from the record's "settings", or [param default].
func get_setting_array(key: String, default: Array) -> Array:
	var settings: Dictionary = definition.get("settings", {})
	var value: Variant = settings.get(key, default)
	if typeof(value) == TYPE_ARRAY:
		return value
	push_error("MiniGame '%s': setting '%s' must be a list." % [minigame_id, key])
	return default


## The beats for [param situation] from the record's "lines" ([] if none).
func get_beats(situation: String) -> Array:
	var lines: Dictionary = definition.get("lines", {})
	var beats: Variant = lines.get(situation, [])
	return beats if typeof(beats) == TYPE_ARRAY else []


## The next beat for [param situation], taking turns ([] if there are none).
func next_beat(situation: String) -> Array:
	var beats := get_beats(situation)
	if beats.is_empty():
		return []
	var index: int = _beat_counts.get(situation, 0)
	_beat_counts[situation] = index + 1
	return beats[index % beats.size()]


## The mini-game's picture (the record's "image_path", by default
## art/backgrounds/mg_<id>.png), or null while it is missing. Missing files are
## still requested through AssetLoader, so they are listed (Stage 12). Mini-games
## that draw themselves in code use it to swap in painted parts.
func load_art() -> Texture2D:
	var path := String(definition.get("image_path", ""))
	if path.is_empty():
		return null
	if AssetLoader.has_texture(path):
		return AssetLoader.load_texture(path)
	AssetLoader.load_texture(path)  # records the missing file
	return null


## A [param region] of [param texture] as its own texture (null if [param texture] is).
static func art_region(texture: Texture2D, region: Rect2i) -> AtlasTexture:
	if texture == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(region)
	return atlas


## One string from data/ui/minigames.json ("" if missing).
static func ui_text(key: String) -> String:
	if _ui_text.is_empty():
		var data := DataLoader.load_dictionary(UI_TEXT_PATH)
		var missing := PackedStringArray()
		for each: String in UI_TEXT_KEYS:
			var value: Variant = data.get(each)
			_ui_text[each] = value if typeof(value) == TYPE_STRING else ""
			if typeof(value) != TYPE_STRING:
				missing.append(each)
		if not data.is_empty() and not missing.is_empty():
			push_error("MiniGame: '%s' has no text for: %s." % [UI_TEXT_PATH, ", ".join(missing)])
	return String(_ui_text.get(key, ""))


## Subclasses build the puzzle here.
func _begin(_progress: Dictionary) -> void:
	pass


## Subclasses call this at the end of _ready(). When the scene is run on its own
## (F6), nothing launches it, so it starts itself with the first record in
## data/chN/minigames.json that uses this scene. Returns true if it did.
func _begin_if_run_alone() -> bool:
	if get_tree().current_scene != self or not minigame_id.is_empty():
		return false
	var record := GameData.get_minigame(GameData.find_minigame_for_scene(scene_file_path))
	if record.is_empty():
		push_warning("MiniGame: no data/chN/minigames.json record uses '%s'." % scene_file_path)
		return false
	print("[MiniGame] Running '%s' on its own (F6)." % record["id"])
	begin(record, {})
	return true


## Subclasses call this when the player is done with the "well done" moment.
func _request_continue() -> void:
	continue_requested.emit()


## Subclasses call this when the player wants to stop before finishing.
func _request_leave() -> void:
	leave_requested.emit()


## Subclasses call this once the puzzle is finished.
func _mark_solved() -> void:
	if _solved:
		return
	_solved = true
	solved.emit()
