class_name GameUI
extends Node
## The persistent game UI. SceneRouter creates one at start-up and keeps it
## across room changes, so the cursor, held item and satchel never flicker.
##
## Children, each on its own CanvasLayer (CLAUDE.md section 3):
## HUD (10), AchievementToast (10), Subtitles (20), ItemSatchel (30), CityMap (30),
## DetectiveScroll (30), PottersEyeOverlay (30), FlashbackOverlay (30),
## MiniGameManager (30), ChapterComplete (40), SettingsMenu (40),
## DebugConsole (100, debug builds only), SmartCursor (110).
## The DialogueBox (20) is not here: the DialogueManager autoload owns it.
##
## - Shown only while a room is on screen ([method set_room_active]); other
##   scenes such as Diagnostics keep the normal mouse.
## - Decides each frame what the SmartCursor shows: a UI button's label, a
##   satchel item, or what the room says is under the mouse.
## - Handles the overlay hotkeys: M (map), I (satchel), J (Detective Scroll),
##   E (reopen the last Potter's Eye close-up), Esc (close the map), Space /
##   Enter (skip a subtitle line, and nothing else). The open Scroll, Potter's
##   Eye, flashback and mini-game handle their own keys.
## - Melo's toolkit: H or a left-click on the HUD's Melo button asks for a hint
##   ([HintSystem], tiers shown as pips); Tab or a right-click on the Melo button
##   starts Driada Sense in the room. Space never does: it is for dialogue only.
## - [method award_clue] and [method award_myth] record a find outside a
##   conversation with a HUD note and a sound.
## - Stage 5: [method open_flashback] (a storybook memory), [method open_minigame]
##   (a puzzle overlay) and the "Chapter complete!" banner, shown once the
##   chapter's complete_flag is set and nothing else is open.
## - Only one overlay is open at a time. While a conversation runs, the hotkeys
##   do nothing, and the HUD and satchel are hidden (group hide_during_dialogue).
## - Stage 6: Esc or the HUD's gear opens the Settings menu ([method
##   open_settings]), also during a conversation; its "Title screen" button goes
##   back to the title through SaveManager. The "Achievement unlocked!" card
##   waits until the room is clear. [method get_save_data] / [method
##   load_save_data] keep the last close-up and half-done mini-games in saves,
##   and [method set_menu_cursor] lends the SmartCursor to the title screen.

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
@onready var flashback: FlashbackOverlay = $FlashbackOverlay
@onready var minigames: MiniGameManager = $MiniGameManager
@onready var chapter_complete: ChapterComplete = $ChapterComplete
@onready var the_end: TheEnd = $TheEnd
@onready var settings: SettingsMenu = $SettingsMenu
@onready var achievement_toast: AchievementToast = $AchievementToast
@onready var cursor: SmartCursor = $SmartCursor
## Null in release builds (the console removes itself).
@onready var debug_console: DebugConsole = get_node_or_null("DebugConsole") if OS.is_debug_build() else null

## Melo's 3-tier hints. Kept here so the tier survives room changes.
var hints: HintSystem

var _room_active: bool = false
var _menu_cursor: bool = false  # the title screen borrows the SmartCursor
var _last_inspection: String = ""
var _chapter_complete_pending: String = ""  # chapter waiting to show its banner


func _ready() -> void:
	process_priority = 20  # after the room (10) and its camera (11) have moved
	hud.add_to_group(DialogueManager.HIDE_GROUP)
	satchel.add_to_group(DialogueManager.HIDE_GROUP)
	hud.map_requested.connect(toggle_map)
	hud.scroll_requested.connect(open_scroll)
	hud.hint_requested.connect(request_hint)
	hud.sense_requested.connect(use_driada_sense)
	hud.settings_requested.connect(open_settings)
	settings.title_requested.connect(_on_title_requested)
	achievement_toast.can_show = _can_show_achievement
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
	flashback.opened.connect(_on_overlay_opened)
	flashback.closed.connect(_on_modal_closed)
	minigames.opened.connect(_on_overlay_opened)
	minigames.closed.connect(_on_modal_closed)
	chapter_complete.opened.connect(_on_overlay_opened)
	chapter_complete.closed.connect(_restore_satchel)
	chapter_complete.play_again_requested.connect(_on_play_again_requested)
	chapter_complete.next_chapter_requested.connect(_on_next_chapter_requested)
	the_end.opened.connect(_on_overlay_opened)
	the_end.closed.connect(_restore_satchel)
	the_end.return_requested.connect(_on_title_requested)
	SceneRouter.room_change_started.connect(_on_room_change_started)
	SceneRouter.room_change_finished.connect(_on_room_change_finished)
	DialogueManager.conversation_started.connect(_on_conversation_started)
	DialogueManager.conversation_ended.connect(_on_conversation_ended)
	DialogueManager.overlay_requested.connect(_on_overlay_requested)
	GameState.flags_changed.connect(_on_flags_changed)
	GameState.state_reset.connect(_on_state_reset)
	set_room_active(false)


func _process(_delta: float) -> void:
	if _room_active:
		_update_cursor()


func _unhandled_input(event: InputEvent) -> void:
	if not _room_active or SceneRouter.is_transitioning() or is_debug_console_open():
		return
	if event.is_action_pressed(ACTION_CLOSE) and not is_modal_open() and not city_map.is_open():
		open_settings()  # Esc, also during a conversation
		get_viewport().set_input_as_handled()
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
	elif event.is_action_pressed(ACTION_SENSE):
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
		close_everything()
	cursor.set_active(active or _menu_cursor)
	if not active and _menu_cursor:
		cursor.show_target(SmartCursor.VERB_DEFAULT, "", SmartCursor.TargetKind.UI)  # the title screen's arrow


## True while a room is on screen and the room UI is shown.
func is_room_active() -> bool:
	return _room_active


## Lends the SmartCursor (a plain arrow) to a menu scene such as the title
## screen (true), or takes it back (false). Stage 6.
func set_menu_cursor(on: bool) -> void:
	_menu_cursor = on
	cursor.set_active(_room_active or _menu_cursor)
	if on and not _room_active:
		cursor.show_target(SmartCursor.VERB_DEFAULT, "", SmartCursor.TargetKind.UI)


## Closes every overlay, menu and line, and puts a held item back (leaving a
## game for the title screen, or a room going away).
func close_everything() -> void:
	_close_overlays()
	flashback.close()
	minigames.close()
	chapter_complete.close()
	the_end.close()
	settings.close()
	subtitles.stop()
	satchel.deselect()


## Opens the Settings menu over the game (Esc or the HUD's gear). Stage 6.
func open_settings() -> void:
	if not _room_active or SceneRouter.is_transitioning() or settings.is_open():
		return
	satchel.deselect()
	settings.open(true)


## True while the in-game Settings menu is open.
func is_settings_open() -> bool:
	return settings.is_open()


## What a save file keeps of the UI: the last Potter's Eye close-up (E reopens
## it) and every half-done mini-game's pieces. Stage 6.
func get_save_data() -> Dictionary:
	return {
		"last_inspection": _last_inspection,
		"minigame_progress": SaveManager.encode_value(minigames.get_all_progress()),
	}


## Restores [method get_save_data]'s data ({} for a new game).
func load_save_data(data: Dictionary) -> void:
	var inspection: Variant = data.get("last_inspection", "")
	_last_inspection = inspection if typeof(inspection) == TYPE_STRING and GameData.has_inspection(inspection) else ""
	var progress: Variant = SaveManager.decode_value(data.get("minigame_progress", {}))
	minigames.set_all_progress(progress if typeof(progress) == TYPE_DICTIONARY else {})
	_chapter_complete_pending = ""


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
## Scroll, Potter's Eye, a flashback, a mini-game, the chapter banner or the
## Settings menu. The room ignores clicks meanwhile.
func is_modal_open() -> bool:
	return scroll.is_open() or potters_eye.is_open() or flashback.is_open() or minigames.is_open() \
		or chapter_complete.is_open() or the_end.is_open() or settings.is_open()


## Opens the storybook flashback [param flashback_id] (data/chN/flashbacks.json),
## closing the map and the Scroll first. Returns false if it cannot open now.
func open_flashback(flashback_id: String) -> bool:
	if SceneRouter.is_transitioning() or DialogueManager.is_active() or not _room_active:
		return false
	_close_overlays()
	return flashback.open_flashback(flashback_id)


## Opens the mini-game [param minigame_id] (data/chN/minigames.json) as a modal
## overlay, closing the map and the Scroll first. Returns false if it cannot open now.
func open_minigame(minigame_id: String) -> bool:
	if SceneRouter.is_transitioning() or DialogueManager.is_active() or not _room_active:
		return false
	_close_overlays()
	satchel.deselect()
	return minigames.launch(minigame_id)


## Shows the "Chapter complete!" banner for [param chapter] now (the console's
## "chapter" command; normally it appears by itself). In the finale chapter
## (chapter.json "finale", Stage 11) it shows THE END instead.
func show_chapter_complete(chapter: String = "") -> bool:
	if chapter.is_empty():
		chapter = GameState.current_chapter
	if GameData.get_chapter_info(chapter).is_empty() or not _room_active:
		return false
	_chapter_complete_pending = ""
	if GameData.get_chapter_info(chapter).get("finale", false):
		return show_the_end()
	_close_overlays()
	chapter_complete.show_chapter(chapter)
	return true


## Fades in the game's THE END screen (Stage 11): a line with "open_ending": true
## asks for it once its conversation has closed.
func show_the_end() -> bool:
	if not _room_active or the_end.is_open():
		return false
	_close_overlays()
	subtitles.stop()
	the_end.open()
	return true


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
	AchievementManager.record(AchievementManager.STAT_HINTS_ASKED)
	AudioManager.play_ui(AudioManager.SOUND_HINT)
	room.melo.face_towards(room.itaios.global_position.x)
	subtitles.set_meta(&"hint_playing", true)
	room.say_beat(hint["beat"], null, func() -> void: subtitles.remove_meta(&"hint_playing"))


## Melo's Driada Sense in the current room (Tab, gamepad LB or a right-click on
## the Melo button). Returns false if it cannot start now.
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
	if settings.is_open():
		cursor.show_target(SmartCursor.VERB_DEFAULT, "", SmartCursor.TargetKind.UI)
		return
	if minigames.is_open():
		var hovered_control := get_viewport().gui_get_hovered_control() as Button
		if hovered_control != null:
			cursor.show_target(SmartCursor.VERB_DEFAULT, _ui_label(hovered_control), SmartCursor.TargetKind.UI)
		else:
			cursor.show_target(minigames.get_cursor_verb(), minigames.get_hover_label(), SmartCursor.TargetKind.UI)
		return
	if flashback.is_open() or chapter_complete.is_open():
		cursor.show_target(SmartCursor.VERB_DEFAULT, "", SmartCursor.TargetKind.UI)
		return
	if the_end.is_open():
		var end_button := get_viewport().gui_get_hovered_control() as Button
		cursor.show_target(SmartCursor.VERB_DEFAULT, _ui_label(end_button) if end_button != null else "", SmartCursor.TargetKind.UI)
		return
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


## Melo's hint and Driada Sense work in a room with nothing else going on.
func _can_use_melo() -> bool:
	return _room_active and not SceneRouter.is_transitioning() and not DialogueManager.is_active() \
		and not is_modal_open() and not city_map.is_open() and not is_debug_console_open()


func _on_travel_requested(room_id: String) -> void:
	SceneRouter.go_to_room(room_id)


func _on_room_change_started(_room_id: String) -> void:
	subtitles.stop()
	satchel.deselect()
	_close_overlays()
	flashback.close()
	minigames.close()
	chapter_complete.close()
	the_end.close()


func _on_room_change_finished(_room_id: String) -> void:
	_try_show_chapter_complete.call_deferred()


## Closes the map, the Scroll and Potter's Eye (one overlay at a time).
func _close_overlays() -> void:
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


## "Title screen" in the in-game Settings menu: SaveManager saves and fades out.
func _on_title_requested() -> void:
	SaveManager.return_to_title()


## The achievement card waits for a clear room: no fade, conversation, overlay,
## map or menu.
func _can_show_achievement() -> bool:
	return _room_active and not SceneRouter.is_transitioning() and not DialogueManager.is_active() \
		and not is_modal_open() and not city_map.is_open() and not is_debug_console_open()


## A flashback or mini-game closed: the satchel comes back, and the chapter
## banner shows if it was waiting.
func _on_modal_closed() -> void:
	_restore_satchel()
	_try_show_chapter_complete.call_deferred()


func _on_conversation_started(_conversation_id: String) -> void:
	subtitles.stop()
	satchel.deselect()
	city_map.close()
	potters_eye.close()
	flashback.close()
	minigames.close()


func _on_conversation_ended(_conversation_id: String) -> void:
	_try_show_chapter_complete.call_deferred()


## A finished conversation asked for a close-up or a mini-game (Stage 10, a
## line's open_inspection or open_minigame). It opens on the next frame, once
## the conversation has fully closed.
func _on_overlay_requested(kind: String, overlay_id: String) -> void:
	_open_requested_overlay.call_deferred(kind, overlay_id)


func _open_requested_overlay(kind: String, overlay_id: String) -> void:
	if DialogueManager.is_active() or is_modal_open():
		return
	if kind == DialogueManager.OVERLAY_INSPECTION:
		open_potters_eye(overlay_id)
	elif kind == DialogueManager.OVERLAY_MINIGAME:
		open_minigame(overlay_id)
	elif kind == DialogueManager.OVERLAY_ENDING:
		show_the_end()


## Remembers that a chapter was just completed (its complete_flag became set).
func _on_flags_changed(flag_name: String, value: Variant) -> void:
	var chapter := GameState.current_chapter
	var info := GameData.get_chapter_info(chapter)
	if info.is_empty() or flag_name != String(info["complete_flag"]) or not GameState.is_flag_set(flag_name):
		return
	if value == null:
		return
	SaveManager.notify_puzzle_solved("chapter " + chapter)
	if info.get("finale", false):
		return  # Stage 11: the last chapter's own conversation opens THE END
	_chapter_complete_pending = chapter
	_try_show_chapter_complete.call_deferred()


## Shows the waiting chapter banner once nothing else is open.
func _try_show_chapter_complete() -> void:
	if _chapter_complete_pending.is_empty() or not _room_active or SceneRouter.is_transitioning():
		return
	if DialogueManager.is_active() or is_modal_open() or city_map.is_open():
		return
	show_chapter_complete(_chapter_complete_pending)


func _on_state_reset() -> void:
	_chapter_complete_pending = ""
	chapter_complete.close()
	the_end.close()


## "Play again" on the chapter banner: a fresh game from the first room.
func _on_play_again_requested() -> void:
	GameState.reset()
	var start_room := GameData.get_start_room()
	if not start_room.is_empty():
		SceneRouter.go_to_room(start_room)


## "On to Chapter N!" on the chapter banner (Stage 8): the partners leave the
## finished chapter's satchel items behind (none of them is used again), and the
## next chapter starts in its first room. Clues, stories, flags and the profile
## are kept; the auto-save after the room change saves the new chapter.
## Since Stage 11 the next chapter's chapter.json may name "start_items": items
## from earlier chapters that come along (or are given), such as Chapter 5's
## Olive-Leaf Seal.
func _on_next_chapter_requested(chapter: String) -> void:
	var room_id := String(GameData.get_chapter_info(chapter).get("first_room", ""))
	if room_id.is_empty() or not GameData.has_room(room_id):
		push_error("GameUI: chapter '%s' has no first_room to start in." % chapter)
		return
	satchel.deselect()
	var start_items: Array[String] = GameData.get_chapter_info(chapter).get("start_items", [] as Array[String])
	for item_id: String in GameState.inventory.duplicate():
		if GameData.get_item_chapter(item_id) != chapter and not start_items.has(item_id):
			GameState.remove_item(item_id)
	for item_id: String in start_items:
		GameState.add_item(item_id)
	print("[Chapter] On to '%s' (%s)." % [chapter, room_id])
	SceneRouter.go_to_room(room_id)
