class_name GameUI
extends Node
## The persistent game UI. SceneRouter creates one at start-up and keeps it
## across room changes, so the cursor, held item and satchel never flicker.
##
## Children, each on its own CanvasLayer (CLAUDE.md section 3):
## HUD (10), Subtitles (20), ItemSatchel (30), CityMap (30),
## DebugConsole (100, debug builds only), SmartCursor (110).
##
## - Shown only while a room is on screen ([method set_room_active]); other
##   scenes such as Diagnostics keep the normal mouse.
## - Decides each frame what the SmartCursor shows: a UI button's label, a
##   satchel item, or what the room says is under the mouse.
## - Handles the overlay hotkeys: M (map), I (satchel), Esc (close the map),
##   Space / Enter (skip a subtitle line).

## Controls with this meta show its text as the cursor label when hovered.
const META_CURSOR_LABEL := &"cursor_label"
const ACTION_MAP := &"toggle_map"
const ACTION_SATCHEL := &"toggle_satchel"
const ACTION_CLOSE := &"pause_menu"
const ACTION_RIGHT_CLICK := &"examine"
const ACTION_ADVANCE := &"advance_dialogue"
const SFX_BUS := &"SFX"
const SOUND_PLAYERS := 3

@onready var hud: HUD = $HUD
@onready var subtitles: Subtitles = $Subtitles
@onready var satchel: ItemSatchel = $ItemSatchel
@onready var city_map: CityMap = $CityMap
@onready var cursor: SmartCursor = $SmartCursor
## Null in release builds (the console removes itself).
@onready var debug_console: DebugConsole = get_node_or_null("DebugConsole") if OS.is_debug_build() else null

var _room_active: bool = false
var _sound_players: Array[AudioStreamPlayer] = []
var _next_sound: int = 0


func _ready() -> void:
	process_priority = 20  # after the room (10) and its camera (11) have moved
	for index in SOUND_PLAYERS:
		var player := AudioStreamPlayer.new()
		player.name = "Sound%d" % index
		player.bus = SFX_BUS
		add_child(player)
		_sound_players.append(player)
	hud.map_requested.connect(toggle_map)
	satchel.selection_changed.connect(cursor.set_held_item)
	city_map.travel_requested.connect(_on_travel_requested)
	city_map.opened.connect(func() -> void: satchel.visible = false)
	city_map.closed.connect(func() -> void: satchel.visible = _room_active)
	SceneRouter.room_change_started.connect(_on_room_change_started)
	set_room_active(false)


func _process(_delta: float) -> void:
	if _room_active:
		_update_cursor()


func _unhandled_input(event: InputEvent) -> void:
	if not _room_active or SceneRouter.is_transitioning() or is_debug_console_open():
		return
	if event.is_action_pressed(ACTION_MAP):
		toggle_map()
	elif event.is_action_pressed(ACTION_SATCHEL):
		satchel.toggle_pinned()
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


## True while the DebugConsole panel is open.
func is_debug_console_open() -> bool:
	return is_instance_valid(debug_console) and debug_console.is_open()


## Plays a one-shot sound on the SFX bus through AssetLoader (a soft blip if the
## file is missing). AudioManager will take this over later.
func play_sound(path: String) -> void:
	if path.is_empty() or _sound_players.is_empty():
		return
	var player := _sound_players[_next_sound]
	_next_sound = (_next_sound + 1) % _sound_players.size()
	player.stream = AssetLoader.load_audio(path)
	player.play()


# --- Cursor -------------------------------------------------------------------

func _update_cursor() -> void:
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
