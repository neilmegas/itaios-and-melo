class_name GameUI
extends Node
## The persistent game UI. SceneRouter creates one at start-up and keeps it
## across room changes, so the cursor, held item and satchel never flicker.
##
## Children, each on its own CanvasLayer (CLAUDE.md section 3):
## HUD (10), Subtitles (20), ItemSatchel (30), CityMap (30), DetectiveScroll (30),
## PottersEyeOverlay (30), DebugConsole (100, debug builds only), SmartCursor (110).
## The DialogueBox (20) is not here: the DialogueManager autoload owns it.
##
## - Shown only while a room is on screen ([method set_room_active]); other
##   scenes such as Diagnostics keep the normal mouse.
## - Decides each frame what the SmartCursor shows: a UI button's label, a
##   satchel item, or what the room says is under the mouse.
## - Handles the overlay hotkeys: M (map), I (satchel), J (Detective Scroll),
##   E (reopen the last Potter's Eye close-up), Esc (close the map), Space /
##   Enter (skip a subtitle line). The open Scroll and Potter's Eye handle their
##   own keys.
## - Melo's toolkit: H or a left-click on the HUD's Melo button asks for a hint
##   ([HintSystem], tiers shown as pips); Space (when no line is showing), Tab or
##   a right-click on the Melo button starts Driada Sense in the room.
## - [method award_clue] and [method award_myth] record a find outside a
##   conversation with a HUD note and a sound.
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
const ACTION_HINT := &"hint"
const ACTION_SENSE := &"show_hotspots"
const ACTION_POTTERS_EYE := &"potters_eye"

@onready var hud: HUD = $HUD
@onready var subtitles: Subtitles = $Subtitles
@onready var satchel: ItemSatchel = $ItemSatchel
@onready var city_map: CityMap = $CityMap
@onready var scroll: DetectiveScroll = $DetectiveScroll
@onready var potters_eye: PottersEyeOverlay = $PottersEyeOverlay
@onready var cursor: SmartCursor = $SmartCursor
## Null in release builds (the console removes itself).
@onready var debug_console: DebugConsole = get_node_or_null("DebugConsole") if OS.is_debug_build() else null

## Melo's 3-tier hints. Kept here so the tier survives room changes.
var hints: HintSystem

var _room_active: bool = false
var _last_inspection: String = ""


func _ready() -> void:
	process_priority = 20  # after the room (10) and its camera (11) have moved
	hud.add_to_group(DialogueManager.HIDE_GROUP)
	satchel.add_to_group(DialogueManager.HIDE_GROUP)
	hud.map_requested.connect(toggle_map)
	hud.scroll_requested.connect(open_scroll)
	hud.hint_requested.connect(request_hint)
	hud.sense_requested.connect(use_driada_sense)
	hints = HintSystem.new()
	hints.hints_given_changed.connect(hud.set_hint_pips)
	satchel.selection_changed.connect(cursor.set_held_item)
	city_map.travel_requested.connect(_on_travel_requested)
	city_map.opened.connect(_on_overlay_opened)
	city_map.closed.connect(_restore_satchel)
	scroll.opened.connect(_on_overlay_opened)
	scroll.closed.connect(_restore_satchel)
	scroll.examine_requested.connect(open_potters_eye)
	potters_eye.opened.connect(_on_overlay_opened)
	potters_eye.closed.connect(_restore_satchel)
	SceneRouter.room_change_started.connect(_on_room_change_started)
	DialogueManager.conversation_started.connect(_on_conversation_started)
	set_room_active(false)


func _process(_delta: float) -> void:
	if _room_active:
		_update_cursor()


func _unhandled_input(event: InputEvent) -> void:
	if not _room_active or SceneRouter.is_transitioning() or is_debug_console_open():
		return
	if DialogueManager.is_active() or is_modal_open():
		return  # the dialogue box, the open Scroll or Potter's Eye reads the keys
	if event.is_action_pressed(ACTION_MAP):
		toggle_map()
	elif event.is_action_pressed(ACTION_SATCHEL):
		satchel.toggle_pinned()
	elif event.is_action_pressed(ACTION_SCROLL):
		open_scroll()
	elif city_map.is_open() and (event.is_action_pressed(ACTION_CLOSE) or event.is_action_pressed(ACTION_RIGHT_CLICK)):
		city_map.close()
	elif city_map.is_open():
		return  # Melo's keys wait until the map is closed
	elif subtitles.is_playing() and event.is_action_pressed(ACTION_ADVANCE) and not _is_alt_enter(event):
		subtitles.skip_line()
	elif event.is_action_pressed(ACTION_HINT):
		request_hint()
	elif event.is_action_pressed(ACTION_SENSE) or _is_space(event):
		use_driada_sense()
	elif event.is_action_pressed(ACTION_POTTERS_EYE):
		if _last_inspection.is_empty():
			return
		open_potters_eye(_last_inspection)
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
		potters_eye.close()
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


## Opens the Potter's Eye close-up [param inspection_id] (closing the map and
## the Scroll first). Returns false if it cannot open now.
func open_potters_eye(inspection_id: String) -> bool:
	if SceneRouter.is_transitioning() or DialogueManager.is_active() or not _room_active:
		return false
	city_map.close()
	scroll.close()
	subtitles.stop()
	if not potters_eye.open_inspection(inspection_id):
		return false
	_last_inspection = inspection_id
	return true


## True while Potter's Eye is open.
func is_potters_eye_open() -> bool:
	return potters_eye.is_open()


## True while an overlay that takes over the mouse is open: the Detective
## Scroll or Potter's Eye. The room ignores clicks meanwhile.
func is_modal_open() -> bool:
	return scroll.is_open() or potters_eye.is_open()


## Melo's next hint for the current objective, said as subtitles (H or a
## left-click on the Melo button). Ignored while she is still saying one.
func request_hint() -> void:
	var room := SceneRouter.get_current_room()
	if room == null or not _can_use_melo():
		return
	if subtitles.is_playing():
		if subtitles.has_meta(&"hint_playing"):
			return
		subtitles.stop()
	var hint := hints.next_hint()
	print("[Hint] objective '%s', tier %d" % [hint["objective_id"], int(hint["tier"]) + 1])
	AudioManager.play_ui(AudioManager.SOUND_HINT)
	room.melo.face_towards(room.itaios.global_position.x)
	subtitles.set_meta(&"hint_playing", true)
	room.say_beat(hint["beat"], null, func() -> void: subtitles.remove_meta(&"hint_playing"))


## Melo's Driada Sense in the current room (Space, Tab or a right-click on the
## Melo button). Returns false if it cannot start now.
func use_driada_sense() -> bool:
	var room := SceneRouter.get_current_room()
	if room == null or not _can_use_melo():
		return false
	return room.use_driada_sense() != null


## Records [param clue_id] in the Detective Scroll with a HUD note ("New clue in
## the Scroll: ...") and the clue sound. Returns false if it was already known.
func award_clue(clue_id: String) -> bool:
	if not GameState.add_clue(clue_id):
		return false
	AudioManager.play_ui(AudioManager.SOUND_CLUE_ADDED)
	hud.show_toast(GameData.get_ui_text("hud", "clue_added").format({"name": TextFormat.to_plain(GameData.get_clue_name(clue_id))}))
	return true


## Unlocks [param myth_id] in the Scroll's Myth & History tab with a HUD note.
## Returns false if it was already unlocked.
func award_myth(myth_id: String) -> bool:
	if not GameState.unlock_myth(myth_id):
		return false
	AudioManager.play_ui(AudioManager.SOUND_SPARKLE)
	hud.show_toast(GameData.get_ui_text("hud", "myth_added").format({"title": TextFormat.to_plain(GameData.get_myth_title(myth_id))}))
	return true


## True while the DebugConsole panel is open.
func is_debug_console_open() -> bool:
	return is_instance_valid(debug_console) and debug_console.is_open()


## Plays a one-shot sound on the SFX bus through AudioManager (a soft blip if
## the file is missing).
func play_sound(path: String) -> void:
	AudioManager.play_sfx(path)


# --- Cursor -------------------------------------------------------------------

func _update_cursor() -> void:
	if potters_eye.is_open():
		if potters_eye.is_mouse_over_picture():
			cursor.show_target(SmartCursor.VERB_INSPECT, potters_eye.get_hover_label(), SmartCursor.TargetKind.UI)
		else:
			var hovered_button := get_viewport().gui_get_hovered_control() as Button
			cursor.show_target(SmartCursor.VERB_DEFAULT, _ui_label(hovered_button) if hovered_button != null else "", SmartCursor.TargetKind.UI)
		return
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


## Space (the key itself, not Enter or a gamepad button) starts Driada Sense
## when no line is showing.
func _is_space(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.physical_keycode == KEY_SPACE


## Melo's hint and Driada Sense work in a room with nothing else going on.
func _can_use_melo() -> bool:
	return _room_active and not SceneRouter.is_transitioning() and not DialogueManager.is_active() \
		and not is_modal_open() and not city_map.is_open() and not is_debug_console_open()


func _on_travel_requested(room_id: String) -> void:
	SceneRouter.go_to_room(room_id)


func _on_room_change_started(_room_id: String) -> void:
	subtitles.stop()
	satchel.deselect()
	city_map.close()
	scroll.close()
	potters_eye.close()


## The map, the Scroll and Potter's Eye share CanvasLayer 30: one at a time,
## satchel hidden.
func _on_overlay_opened() -> void:
	satchel.deselect()
	satchel.visible = false


## Shows the satchel again once no overlay or conversation is covering it.
func _restore_satchel() -> void:
	satchel.visible = _room_active and not DialogueManager.is_active() and not city_map.is_open() and not is_modal_open()


func _on_conversation_started(_conversation_id: String) -> void:
	subtitles.stop()
	satchel.deselect()
	city_map.close()
	potters_eye.close()
