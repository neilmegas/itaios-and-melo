extends Node
## SceneRouter (autoload): moves the partners between rooms.
##
## - [method go_to_room] fades to black, loads scenes/rooms/<chapter>/<room_id>.tscn,
##   places Itaios at the new room's EntryMarker (Melo appears beside him), and
##   fades back in. Clicks and hotkeys are blocked while the screen is dark.
## - It also owns the persistent game UI (scenes/ui/GameUI.tscn: cursor, HUD,
##   subtitles, satchel, City Map, DebugConsole, Settings, achievement toasts),
##   so the UI survives room changes and trips to the title screen.
##   The room UI is shown only while a BaseRoom is on screen, so scenes such as
##   Diagnostics keep the normal mouse.
## - The fade lives on CanvasLayer 50 (CLAUDE.md section 3).
##
## Entry markers: a door sends the partners to the target room's EntryMarker
## whose entry ID is the room they came FROM (or the door's target_entry_id).
## City Map travel uses the "default" marker. A room started directly with
## F5/F6 keeps the positions saved in its scene.
## No class_name: this is an autoload (CLAUDE.md section 11).

## Emitted when the fade-out starts. The old room is still on screen.
signal room_change_started(room_id: String)
## Emitted when the new room has faded in and accepts clicks again.
signal room_change_finished(room_id: String)

const GAME_UI_SCENE := "res://scenes/ui/GameUI.tscn"
## The title screen (Stage 6), also the project's main scene.
const TITLE_SCENE := "res://scenes/ui/TitleScreen.tscn"
## The EntryMarker used when no other entry is asked for.
const DEFAULT_ENTRY := EntryMarker.DEFAULT_ID
const FADE_LAYER := 50
const FADE_OUT_TIME := 0.35
const FADE_IN_TIME := 0.4
const FADE_COLOR := Color(0.02, 0.02, 0.04)
## Safety limit while waiting for a new scene to appear.
const MAX_WAIT_FRAMES := 30

## The persistent game UI. Null only if GameUI.tscn failed to load.
var ui: GameUI

var _room: BaseRoom
var _transitioning: bool = false
var _pending_room: String = ""
var _pending_entry: String = ""
var _fade_rect: ColorRect
var _fade_tween: Tween


func _ready() -> void:
	_build_fade_layer()
	var packed := load(GAME_UI_SCENE) as PackedScene
	if packed == null:
		push_error("SceneRouter: cannot load %s, so there is no cursor, satchel or map." % GAME_UI_SCENE)
		return
	ui = packed.instantiate() as GameUI
	add_child(ui)


# --- Public API ---------------------------------------------------------------

## Fades out, loads [param room_id] and places the partners at its EntryMarker
## [param entry_id] ("" = "default"). Returns false and changes nothing if a
## change is already running, or the room is unknown or has no scene.
func go_to_room(room_id: String, entry_id: String = "") -> bool:
	if _transitioning:
		return false
	if not GameData.has_room(room_id):
		push_error("SceneRouter: '%s' is not a room in any rooms.json." % room_id)
		return false
	var path := GameData.get_room_scene_path(room_id)
	if not ResourceLoader.exists(path):
		push_error("SceneRouter: room '%s' has no scene at %s." % [room_id, path])
		return false
	_change_scene(path, room_id, entry_id if not entry_id.is_empty() else DEFAULT_ENTRY)
	return true


## Loads the current room again from its "default" entry (used after a reset).
func reload_room() -> bool:
	var room := get_current_room()
	if room == null:
		return false
	return go_to_room(room.room_id, DEFAULT_ENTRY)


## Fades to any scene that is not a room (for example the Diagnostics self-test).
func go_to_scene(path: String) -> bool:
	if _transitioning or not ResourceLoader.exists(path):
		return false
	_change_scene(path, "", "")
	return true


## Fades to the title screen. SaveManager.return_to_title() saves first; call that instead.
func go_to_title() -> bool:
	if _transitioning:
		return false
	if ui != null:
		ui.close_everything()
	return go_to_scene(TITLE_SCENE)


## True while the screen is fading or a new room is loading.
func is_transitioning() -> bool:
	return _transitioning


## The room on screen, or null (for example in Diagnostics).
func get_current_room() -> BaseRoom:
	return _room if is_instance_valid(_room) else null


## The persistent game UI, or null if it failed to load.
func get_ui() -> GameUI:
	return ui


## Called by every BaseRoom in _ready. Records the room in GameState and returns
## the EntryMarker ID to place the partners at, or "" to keep the positions saved
## in the scene (when a room is started directly with F5 or F6).
func register_room(room: BaseRoom) -> String:
	_room = room
	var entry := ""
	if not _pending_room.is_empty() and _pending_room == room.room_id:
		entry = _pending_entry
		_pending_entry = ""
	var chapter := GameData.get_room_chapter(room.room_id)
	if chapter.is_empty():
		chapter = room.room_id.get_slice("_", 0) if room.room_id.begins_with("ch") else ""
	GameState.set_current_room(room.room_id, chapter)
	if ui != null:
		ui.set_room_active(true)
	return entry


## Called by BaseRoom when it leaves the scene tree.
func unregister_room(room: BaseRoom) -> void:
	if _room != room:
		return
	_room = null
	if not _transitioning and is_instance_valid(ui) and ui.is_inside_tree():
		ui.set_room_active(false)


# --- Transitions --------------------------------------------------------------

func _change_scene(path: String, room_id: String, entry_id: String) -> void:
	_transitioning = true
	room_change_started.emit(room_id)
	await _fade_to(1.0, FADE_OUT_TIME)

	var packed := ResourceLoader.load(path) as PackedScene
	if packed == null:
		push_error("SceneRouter: cannot load scene %s." % path)
		await _finish_change(room_id)
		return
	_pending_room = room_id
	_pending_entry = entry_id
	var old_scene := get_tree().current_scene
	var old_id := old_scene.get_instance_id() if old_scene != null else 0
	var error := get_tree().change_scene_to_packed(packed)
	if error != OK:
		push_error("SceneRouter: cannot open scene %s (%s)." % [path, error_string(error)])
		await _finish_change(room_id)
		return
	for _frame in MAX_WAIT_FRAMES:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene != null and scene.get_instance_id() != old_id:
			break
	await get_tree().process_frame  # let the navigation map, camera and cursor settle
	await _finish_change(room_id)


func _finish_change(room_id: String) -> void:
	_pending_room = ""
	_pending_entry = ""
	if get_current_room() == null and ui != null:
		ui.set_room_active(false)
	await _fade_to(0.0, FADE_IN_TIME)
	_transitioning = false
	room_change_finished.emit(room_id)


func _fade_to(alpha: float, duration: float) -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP  # swallow clicks while dark
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "color:a", alpha, duration)
	await _fade_tween.finished
	if alpha <= 0.0:
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_fade_layer() -> void:
	var layer := CanvasLayer.new()
	layer.name = "FadeLayer"
	layer.layer = FADE_LAYER
	add_child(layer)
	_fade_rect = ColorRect.new()
	_fade_rect.name = "Fade"
	_fade_rect.color = Color(FADE_COLOR, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade_rect)
