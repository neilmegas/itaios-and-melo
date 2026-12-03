class_name GameUI
extends Node
## The persistent game UI. SceneRouter creates one at start-up and keeps it
## across room changes, so the cursor, held item and satchel never flicker.
##
## Children, each on its own CanvasLayer (CLAUDE.md section 3):
## HUD (10), Subtitles (20), ItemSatchel (30), CityMap (30), DetectiveScroll (30),
## DebugConsole (100, debug builds only), SmartCursor (110).
## The DialogueBox (20) is not here: the DialogueManager autoload owns it.
##
## - Shown only while a room is on screen ([method set_room_active]); other
##   scenes such as Diagnostics keep the normal mouse.
## - Decides each frame what the SmartCursor shows: a UI button's label, a
##   satchel item, or what the room says is under the mouse.
## - Handles the overlay hotkeys: M (map), I (satchel), J (Detective Scroll),
##   Esc (close the map), Space / Enter (skip a subtitle line). The open Scroll
##   handles its own J and Esc.
## - Only one overlay is open at a time. While a conversation runs, the hotkeys
##   do nothing, and the HUD and satchel are hidden (group hide_during_dialogue).

## Controls with this meta show its text as the cursor label when hovered.
const META_CURSOR_LABEL := &"cursor_label"
const ACTION_MAP := &"toggle_map"
const ACTION_SATCHEL := &"toggle_satchel"
const ACTION_SCROLL := &"toggle_scroll"
const ACTION_CLOSE := &"pause_menu"
const ACTION_RIGHT_CLICK := &"examine"
const ACTION_ADVANCE := &"advance_dialogue"

@onready var hud: HUD = $HUD
@onready var subtitles: Subtitles = $Subtitles
@onready var satchel: ItemSatchel = $ItemSatchel
@onready var city_map: CityMap = $CityMap
@onready var scroll: DetectiveScroll = $DetectiveScroll
@onready var cursor: SmartCursor = $SmartCursor
## Null in release builds (the console removes itself).
@onready var debug_console: DebugConsole = get_node_or_null("DebugConsole") if OS.is_debug_build() else null

var _room_active: bool = false


func _ready() -> void:
	process_priority = 20  # after the room (10) and its camera (11) have moved
	hud.add_to_group(DialogueManager.HIDE_GROUP)
	satchel.add_to_group(DialogueManager.HIDE_GROUP)
	hud.map_requested.connect(toggle_map)
	satchel.selection_changed.connect(cursor.set_held_item)
	city_map.travel_requested.connect(_on_travel_requested)
	city_map.opened.connect(_on_overlay_opened)
	city_map.closed.connect(_restore_satchel)
	scroll.opened.connect(_on_overlay_opened)
	scroll.closed.connect(_restore_satchel)
	SceneRouter.room_change_started.connect(_on_room_change_started)
	DialogueManager.conversation_started.connect(_on_conversation_started)
	set_room_active(false)


func _process(_delta: float) -> void:
	if _room_active:
		_update_cursor()


func _unhandled_input(event: InputEvent) -> void:
	if not _room_active or SceneRouter.is_transitioning() or is_debug_console_open():
		return
	if DialogueManager.is_active() or scroll.is_open():
		return  # the dialogue box or the open Scroll reads the keys
	if event.is_action_pressed(ACTION_MAP):
		toggle_map()
	elif event.is_action_pressed(ACTION_SATCHEL):
		satchel.toggle_pinned()
	elif event.is_action_pressed(ACTION_SCROLL):
		open_scroll()
	elif city_map.is_open() and (event.is_action_pressed(ACTION_CLOSE) or event.is_action_pressed(ACTION_RIGHT_CLICK)):
		city_map.close()
	elif subtitles.is_playing() and event.is_action_pressed(ACTION_ADVANCE) and not _is_alt_enter(event):
		subtitles.skip_line()
	else:
		return
	get_viewport().set_input_as_handled()


# --- Public API ---------------------------------------------------------------

## Shows the room UI and the SmartCursor (true), or hides them and gives the
## normal mouse back (false). SceneRouter calls this as rooms come and go.
func set_room_active(active: bool) -> void:
	_room_active = active
	hud.visible = active
	satchel.visible = active
	subtitles.visible = active
	if not active:
		city_map.close()
		scroll.close()
		subtitles.stop()
		satchel.deselect()
	cursor.set_active(active)


## True while a room is on screen and the room UI is shown.
func is_room_active() -> bool:
	return _room_active


## Opens or closes the City Map.
func toggle_map() -> void:
	if SceneRouter.is_transitioning():
		return
	if not city_map.is_open():
		satchel.deselect()
	city_map.toggle()


## Opens the Detective Scroll to read the clues (closing the City Map first).
func open_scroll() -> void:
	if SceneRouter.is_transitioning() or DialogueManager.is_active():
		return
	city_map.close()
	scroll.open_to_browse()


## True while the Detective Scroll is open (browsing, or presenting a clue).
func is_scroll_open() -> bool:
	return scroll.is_open()


## True while the DebugConsole panel is open.
func is_debug_console_open() -> bool:
	return is_instance_valid(debug_console) and debug_console.is_open()


## Plays a one-shot sound on the SFX bus through AudioManager (a soft blip if
## the file is missing).
func play_sound(path: String) -> void:
	AudioManager.play_sfx(path)


# --- Cursor -------------------------------------------------------------------

func _update_cursor() -> void:
	if DialogueManager.is_active() or scroll.is_open():
		cursor.show_target(SmartCursor.VERB_DEFAULT)  # the plain arrow
		return
	var hovered := get_viewport().gui_get_hovered_control()
	# The bar's own hit test also covers the moment after a fade, before the
	# mouse moves again and Godot updates its hovered control.
	if satchel.visible and satchel.is_mouse_over() and (hovered == null or satchel.is_ancestor_of(hovered)):
		var item := satchel.get_hovered_item()
		if item.is_empty() or item == satchel.get_selected_item():
			cursor.show_target(SmartCursor.VERB_DEFAULT)
		else:
			cursor.show_target(SmartCursor.VERB_DEFAULT, GameData.get_item_name(item), SmartCursor.TargetKind.ITEM)
		return
	if hovered != null:
		cursor.show_target(SmartCursor.VERB_DEFAULT, _ui_label(hovered), SmartCursor.TargetKind.UI)
		return
	var room := SceneRouter.get_current_room()
	if room == null or SceneRouter.is_transitioning() or subtitles.is_playing():
		cursor.show_target(SmartCursor.VERB_DEFAULT)  # a click now skips the line
		return
	var info := room.describe_point(room.get_global_mouse_position())
	cursor.show_target(info["verb"], String(info["name"]))


## The cursor_label meta of [param control] or its nearest parent that has one.
func _ui_label(control: Control) -> String:
	var node: Node = control
	while node != null and node is Control:
		if node.has_meta(META_CURSOR_LABEL):
			return String(node.get_meta(META_CURSOR_LABEL))
		node = node.get_parent()
	return ""


func _is_alt_enter(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.alt_pressed


func _on_travel_requested(room_id: String) -> void:
	SceneRouter.go_to_room(room_id)


func _on_room_change_started(_room_id: String) -> void:
	subtitles.stop()
	satchel.deselect()
	city_map.close()
	scroll.close()


## The map and the Scroll share CanvasLayer 30: one at a time, satchel hidden.
func _on_overlay_opened() -> void:
	satchel.deselect()
	satchel.visible = false


## Shows the satchel again once no overlay or conversation is covering it.
func _restore_satchel() -> void:
	satchel.visible = _room_active and not DialogueManager.is_active() and not city_map.is_open() and not scroll.is_open()


func _on_conversation_started(_conversation_id: String) -> void:
	subtitles.stop()
	satchel.deselect()
	city_map.close()
