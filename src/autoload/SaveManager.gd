extends Node
## SaveManager (autoload): the three detective profiles, the silent auto-save,
## and the player's settings. Everything it writes lives in the user data folder
## (CLAUDE.md section 3: %APPDATA%\ItaiosAndMelo\ on Windows,
## ~/Library/Application Support/ItaiosAndMelo/ on macOS).
##
## - user://saves/slot_1.json .. slot_3.json: one adventure per profile slot, so
##   siblings keep separate games. A write goes to slot_N.json.tmp first; the
##   previous save is kept as slot_N.json.bak, and a damaged file falls back to
##   that backup. A save that cannot be read is reported and never crashes.
## - user://settings.cfg (ConfigFile): volumes, text speed, readable font,
##   window mode and integer pixel scaling. Applied at start-up.
##
## Auto-save: while a profile is being played, the game saves silently into its
## slot after every room change and every solved puzzle ([method
## notify_puzzle_solved]), and when the window closes or the player goes back to
## the title screen. A save waits until the game is settled (no conversation,
## flashback, mini-game or room fade), so a file never holds half a scene.
##
## A save file holds GameState.to_dict() plus the choices already asked in
## conversations, the last Potter's Eye close-up, half-finished mini-games and
## the profile's achievements (CLAUDE.md section 21).
##
## Also handles toggle_fullscreen (F11, Alt+Enter) everywhere, and keeps the
## Settings menu's window mode in step with it.
## No class_name: this is an autoload (CLAUDE.md section 11).

## Emitted after a setting changed (one of the SETTING_ keys).
signal settings_changed(key: String)
## Emitted after a slot was written, deleted or renamed.
signal profiles_changed()
## Emitted after the active profile was saved.
signal game_saved(slot: int)
## Emitted after a profile was loaded (the room is still fading in).
signal game_loaded(slot: int)
## Emitted when a puzzle is solved (an auto-save follows once the game is settled).
signal puzzle_solved(puzzle_id: String)

const SLOT_COUNT := 3
const SAVE_DIR := "user://saves"
const SLOT_PATH := "user://saves/slot_%d.json"
const TEMP_SUFFIX := ".tmp"
const BACKUP_SUFFIX := ".bak"
const SETTINGS_PATH := "user://settings.cfg"
## Marks a file as an Itaios & Melo save.
const SAVE_FORMAT := "itaios_and_melo_save"
## Version of the save file layout (GameState.SAVE_VERSION versions its part).
const SAVE_FILE_VERSION := 1
## Longest player name, in characters.
const MAX_NAME_LENGTH := 14
## Settings are written this long after the last change, so dragging a slider
## does not write the file many times a second.
const SETTINGS_SAVE_DELAY_MSEC := 500
const ACTION_FULLSCREEN := &"toggle_fullscreen"

## What [method get_slot_summary] says about a slot.
const STATE_EMPTY := "empty"
const STATE_OK := "ok"
const STATE_DAMAGED := "damaged"

## Setting keys: "<section>/<key>" in settings.cfg.
const SETTING_MASTER_VOLUME := "audio/master_volume"
const SETTING_MUSIC_VOLUME := "audio/music_volume"
const SETTING_SFX_VOLUME := "audio/sfx_volume"
const SETTING_TEXT_SPEED := "accessibility/text_speed"
const SETTING_READABLE_FONT := "accessibility/readable_font"
const SETTING_WINDOW_MODE := "display/window_mode"
const SETTING_INTEGER_SCALE := "display/integer_scale"

const TEXT_SPEED_SLOW := "slow"
const TEXT_SPEED_NORMAL := "normal"
const TEXT_SPEED_INSTANT := "instant"
const TEXT_SPEEDS: PackedStringArray = [TEXT_SPEED_SLOW, TEXT_SPEED_NORMAL, TEXT_SPEED_INSTANT]
## Typing speed as a multiple of each text box's normal speed (0 = the whole line at once).
const TEXT_SPEED_SCALES := {TEXT_SPEED_SLOW: 0.5, TEXT_SPEED_NORMAL: 1.0, TEXT_SPEED_INSTANT: 0.0}
## How long lines that move on by themselves (subtitles, remarks) stay on screen.
const READING_TIME_SCALES := {TEXT_SPEED_SLOW: 1.5, TEXT_SPEED_NORMAL: 1.0, TEXT_SPEED_INSTANT: 1.0}

const WINDOW_WINDOWED := "windowed"
const WINDOW_BORDERLESS_FULLSCREEN := "borderless_fullscreen"
const WINDOW_MODES: PackedStringArray = [WINDOW_WINDOWED, WINDOW_BORDERLESS_FULLSCREEN]

## Every setting and its default. Volumes go from 0.0 (silent) to 1.0 (full).
const DEFAULTS := {
	SETTING_MASTER_VOLUME: 1.0,
	SETTING_MUSIC_VOLUME: 1.0,
	SETTING_SFX_VOLUME: 1.0,
	SETTING_TEXT_SPEED: TEXT_SPEED_NORMAL,
	SETTING_READABLE_FONT: false,
	SETTING_WINDOW_MODE: WINDOW_WINDOWED,
	SETTING_INTEGER_SCALE: true,
}

var _settings: Dictionary = {}
var _settings_save_at: int = -1  # Time.get_ticks_msec() when settings.cfg is due, -1 = not due
var _active_slot: int = 0  # 0 = no profile (title screen, or a room run with F6)
var _player_name: String = ""
var _created_unix: float = 0.0
var _autosave_pending: bool = false
var _autosave_reason: String = ""
var _reported_damaged: Dictionary = {}  # path -> true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	_apply_window_mode()
	_apply_integer_scale()
	_apply_volumes()  # AudioManager is registered before SaveManager
	# DialogueManager and SceneRouter come later in the autoload list.
	_finish_setup.call_deferred()


func _finish_setup() -> void:
	DialogueManager.clue_presented.connect(_on_clue_presented)
	SceneRouter.room_change_finished.connect(_on_room_change_finished)


func _process(_delta: float) -> void:
	if _settings_save_at >= 0 and Time.get_ticks_msec() >= _settings_save_at:
		save_settings_now()
	if _autosave_pending and is_game_settled():
		_autosave_pending = false
		_write_active_slot(_autosave_reason)


## F11 and Alt+Enter work everywhere, before any menu or text box sees them.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION_FULLSCREEN) and not event.is_echo():
		get_viewport().set_input_as_handled()
		toggle_fullscreen()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_sync_window_mode_from_os()
		if _settings_save_at >= 0:
			save_settings_now()
		if is_game_settled():
			_write_active_slot("window closed")


func _exit_tree() -> void:
	if _settings_save_at >= 0:
		save_settings_now()


# --- Settings -------------------------------------------------------------------

## The value of a setting (one of the SETTING_ keys).
func get_setting(key: String) -> Variant:
	return _settings.get(key, DEFAULTS.get(key))


## Changes a setting, applies it straight away and writes settings.cfg shortly
## after. Out-of-range values are clamped; unknown keys are a red error.
func set_setting(key: String, value: Variant) -> void:
	if not DEFAULTS.has(key):
		push_error("SaveManager: there is no setting '%s'." % key)
		return
	var clean: Variant = _sanitize(key, value)
	if _settings.has(key) and _settings[key] == clean:
		return
	_settings[key] = clean
	_apply_setting(key)
	_settings_save_at = Time.get_ticks_msec() + SETTINGS_SAVE_DELAY_MSEC
	settings_changed.emit(key)


## Writes settings.cfg now. Returns false (with a red error) if it cannot.
func save_settings_now() -> bool:
	_settings_save_at = -1
	var config := ConfigFile.new()
	for key: String in DEFAULTS:
		config.set_value(key.get_slice("/", 0), key.get_slice("/", 1), _settings[key])
	var error := config.save(SETTINGS_PATH)
	if error != OK:
		push_error("SaveManager: cannot write %s (%s)." % [SETTINGS_PATH, error_string(error)])
		return false
	return true


## "slow", "normal" or "instant".
func get_text_speed() -> String:
	return String(get_setting(SETTING_TEXT_SPEED))


## Typing speed as a multiple of a text box's normal speed: 0.5 (Slow),
## 1.0 (Normal) or 0.0 (Instant: show the whole line at once).
func get_text_speed_scale() -> float:
	return float(TEXT_SPEED_SCALES.get(get_text_speed(), 1.0))


## True when lines should appear whole instead of typing out.
func is_text_instant() -> bool:
	return get_text_speed_scale() <= 0.0


## How long lines that move on by themselves stay up, as a multiple (1.5 on Slow).
func get_reading_time_scale() -> float:
	return float(READING_TIME_SCALES.get(get_text_speed(), 1.0))


## True when dialogue and Detective Scroll text use the readable font (GameFonts).
func is_readable_font() -> bool:
	return bool(get_setting(SETTING_READABLE_FONT))


## True while the window covers the whole screen.
func is_fullscreen() -> bool:
	return String(get_setting(SETTING_WINDOW_MODE)) == WINDOW_BORDERLESS_FULLSCREEN


## Switches between windowed and borderless fullscreen (F11, Alt+Enter).
func toggle_fullscreen() -> void:
	_sync_window_mode_from_os()
	set_setting(SETTING_WINDOW_MODE, WINDOW_WINDOWED if is_fullscreen() else WINDOW_BORDERLESS_FULLSCREEN)


# --- Profiles -------------------------------------------------------------------

## What the title screen shows for [param slot] (1 to SLOT_COUNT):
## {"slot", "state" (STATE_EMPTY, STATE_OK or STATE_DAMAGED), "name", "chapter",
## "chapter_number", "chapter_title", "room_id", "room_name", "playtime_seconds",
## "saved_unix"}. The chapter title and room name come from the game data.
func get_slot_summary(slot: int) -> Dictionary:
	var summary := {
		"slot": slot, "state": STATE_EMPTY, "name": "", "chapter": "", "chapter_number": 0,
		"chapter_title": "", "room_id": "", "room_name": "", "playtime_seconds": 0.0, "saved_unix": 0.0,
	}
	if not _is_valid_slot(slot):
		return summary
	var path := _slot_path(slot)
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + BACKUP_SUFFIX):
		return summary
	var data := _read_save(slot)
	if data.is_empty():
		summary["state"] = STATE_DAMAGED
		return summary
	var profile := _dict(data.get("profile"))
	var info := _dict(data.get("summary"))
	var chapter := _text(info.get("chapter"), GameState.FIRST_CHAPTER)
	var chapter_info := GameData.get_chapter_info(chapter)
	var room_id := _text(info.get("room_id"), "")
	summary["state"] = STATE_OK
	summary["name"] = _text(profile.get("name"), "")
	summary["chapter"] = chapter
	summary["chapter_number"] = int(_number(chapter_info.get("number"), 0.0))
	summary["chapter_title"] = TextFormat.to_plain(_text(chapter_info.get("title"), ""))
	summary["room_id"] = room_id
	summary["room_name"] = TextFormat.to_plain(GameData.get_room_name(room_id)) if GameData.has_room(room_id) else ""
	summary["playtime_seconds"] = maxf(0.0, _number(info.get("playtime_seconds"), 0.0))
	summary["saved_unix"] = _number(info.get("saved_unix"), 0.0)
	return summary


## True if any slot holds an adventure that can be loaded.
func has_any_save() -> bool:
	return get_latest_slot() > 0


## The slot saved most recently (what Continue loads), or 0 if there is none.
func get_latest_slot() -> int:
	var best := 0
	var best_time := -1.0
	for slot in range(1, SLOT_COUNT + 1):
		var summary := get_slot_summary(slot)
		if summary["state"] == STATE_OK and float(summary["saved_unix"]) > best_time:
			best = slot
			best_time = float(summary["saved_unix"])
	return best


## The profile being played (1 to SLOT_COUNT), or 0 on the title screen.
func get_active_slot() -> int:
	return _active_slot


## The name of the profile being played ("" if none).
func get_player_name() -> String:
	return _player_name


## Starts a new adventure in [param slot] for [param player_name], replacing
## whatever was there once the first room is on screen. Returns false if it
## cannot start now.
func start_new_game(slot: int, player_name: String) -> bool:
	if not _is_valid_slot(slot) or SceneRouter.is_transitioning():
		return false
	var start_room := GameData.get_start_room()
	if not GameData.has_room(start_room):
		push_error("SaveManager: no start_room in data/chN/rooms.json, so a new game cannot start.")
		return false
	_begin_profile(slot, clean_player_name(player_name), Time.get_unix_time_from_system())
	AchievementManager.reset_progress()
	GameState.reset(false)
	var ui := SceneRouter.get_ui()
	if ui != null:
		ui.load_save_data({})
	request_autosave("new game")
	if not SceneRouter.go_to_room(start_room):
		_end_profile()
		return false
	print("[Save] New adventure in slot %d for '%s'." % [slot, _player_name])
	return true


## Loads the adventure in [param slot] and fades into its room. Returns false
## (with a red error for a damaged file) if it cannot.
func load_slot(slot: int) -> bool:
	if not _is_valid_slot(slot) or SceneRouter.is_transitioning():
		return false
	var data := _read_save(slot)
	if data.is_empty():
		push_error("SaveManager: slot %d has no adventure that can be read." % slot)
		return false
	var profile := _dict(data.get("profile"))
	_begin_profile(slot, _text(profile.get("name"), ""), _number(profile.get("created_unix"), 0.0))
	# Achievements first, so the state load below does not unlock them again.
	AchievementManager.begin_restore(_dict(data.get("achievements")))
	GameState.from_dict(_dict(data.get("game_state")))
	# After GameState: its state_reset signal clears these.
	DialogueManager.load_save_data(_dict(data.get("dialogue")))
	var ui := SceneRouter.get_ui()
	if ui != null:
		ui.load_save_data(_dict(data.get("ui")))
	AchievementManager.end_restore()
	var room := GameState.current_room
	if not GameData.has_room(room):
		room = GameData.get_start_room()
	if not SceneRouter.go_to_room(room):
		_end_profile()
		return false
	print("[Save] Loaded slot %d ('%s', %s)." % [slot, _player_name, room])
	game_loaded.emit(slot)
	return true


## Deletes the adventure in [param slot] (and its backup). Not the one being played.
func delete_slot(slot: int) -> bool:
	if not _is_valid_slot(slot) or slot == _active_slot:
		return false
	var path := _slot_path(slot)
	for file_path: String in [path, path + BACKUP_SUFFIX, path + TEMP_SUFFIX]:
		if FileAccess.file_exists(file_path):
			var error := DirAccess.remove_absolute(file_path)
			if error != OK:
				push_error("SaveManager: cannot delete %s (%s)." % [file_path, error_string(error)])
				return false
	print("[Save] Deleted slot %d." % slot)
	profiles_changed.emit()
	return true


## Gives the profile in [param slot] a new name. Returns false if the slot is empty or damaged.
func rename_slot(slot: int, new_name: String) -> bool:
	if not _is_valid_slot(slot):
		return false
	var data := _read_save(slot)
	if data.is_empty():
		return false
	var profile := _dict(data.get("profile"))
	profile["name"] = clean_player_name(new_name)
	data["profile"] = profile
	if not _write_slot(slot, data):
		return false
	if slot == _active_slot:
		_player_name = String(profile["name"])
	profiles_changed.emit()
	return true


## Saves the active profile now, if the game is settled. For the DebugConsole;
## players never need it (auto-save).
func save_now() -> bool:
	if not is_game_settled():
		return false
	_autosave_pending = false
	return _write_active_slot("save command")


## Asks for a silent auto-save of the active profile. It happens as soon as the
## game is settled ([method is_game_settled]); several requests make one save.
func request_autosave(reason: String) -> void:
	if _active_slot <= 0:
		return
	_autosave_pending = true
	_autosave_reason = reason


## Call when the player solves a puzzle: a mini-game, a finished Potter's Eye
## close-up, an item used on the right thing, two items combined, the right
## clue presented, or a chapter completed. Emits [signal puzzle_solved] and
## asks for an auto-save.
func notify_puzzle_solved(puzzle_id: String) -> void:
	print("[Save] Puzzle solved: %s" % puzzle_id)
	puzzle_solved.emit(puzzle_id)
	request_autosave("puzzle " + puzzle_id)


## True when a profile is being played and nothing is half-way through: a room
## is on screen with no conversation, flashback, mini-game or fade.
func is_game_settled() -> bool:
	if _active_slot <= 0 or SceneRouter.is_transitioning() or SceneRouter.get_current_room() == null:
		return false
	if DialogueManager.is_active():
		return false
	var ui := SceneRouter.get_ui()
	return ui == null or not (ui.minigames.is_open() or ui.flashback.is_open())


## Saves (if the game is settled), closes the profile and fades to the title
## screen. Returns false if a fade is already running.
func return_to_title() -> bool:
	if SceneRouter.is_transitioning():
		return false
	if is_game_settled():
		_write_active_slot("back to title")
	_end_profile()
	if DialogueManager.is_active():
		DialogueManager.end()
	return SceneRouter.go_to_title()


## [param raw] cleaned up for a profile name: no control characters, single
## spaces, at most MAX_NAME_LENGTH characters. May be "" (the title screen then
## uses "Detective N").
static func clean_player_name(raw: String) -> String:
	var kept := ""
	for character: String in raw:
		var code := character.unicode_at(0)
		if code < 32 or code == 127 or (code >= 0x80 and code < 0xA0):
			continue
		kept += character
	kept = " ".join(kept.split(" ", false))
	return kept.left(MAX_NAME_LENGTH).strip_edges()


# --- Plain-JSON encoding --------------------------------------------------------

## Turns [param value] into plain JSON data that keeps its exact Godot type
## (whole numbers, Vector2, Vector2i, and dictionaries with keys that are not
## text). Used for state such as a half-finished mini-game. [method
## decode_value] turns it back. Packed arrays come back as plain Arrays.
static func encode_value(value: Variant) -> Variant:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING:
			return value
		TYPE_STRING_NAME:
			return String(value)
		TYPE_INT:
			return {"#int": value}
		TYPE_FLOAT:
			var number: float = value
			return 0.0 if is_nan(number) or is_inf(number) else number
		TYPE_VECTOR2:
			var vector: Vector2 = value
			return {"#v2": [vector.x, vector.y]}
		TYPE_VECTOR2I:
			var vector_i: Vector2i = value
			return {"#v2i": [vector_i.x, vector_i.y]}
		TYPE_DICTIONARY:
			var source: Dictionary = value
			var pairs: Array = []
			for key: Variant in source:
				pairs.append([encode_value(key), encode_value(source[key])])
			return {"#dict": pairs}
		TYPE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, \
				TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_VECTOR2_ARRAY:
			var list: Array = []
			for entry: Variant in value:
				list.append(encode_value(entry))
			return list
	push_error("SaveManager: a %s cannot go into a save file; it is left out." % type_string(typeof(value)))
	return null


## Reverses [method encode_value]. Anything it does not recognise comes back as
## plain data, never a crash.
static func decode_value(value: Variant) -> Variant:
	match typeof(value):
		TYPE_ARRAY:
			var list: Array = []
			for entry: Variant in value:
				list.append(decode_value(entry))
			return list
		TYPE_DICTIONARY:
			var source: Dictionary = value
			if source.size() == 1:
				if source.has("#int"):
					return int(_number(source["#int"], 0.0))
				if source.has("#v2") or source.has("#v2i"):
					var xy: Variant = source.get("#v2", source.get("#v2i"))
					var x := 0.0
					var y := 0.0
					if typeof(xy) == TYPE_ARRAY and (xy as Array).size() == 2:
						x = _number((xy as Array)[0], 0.0)
						y = _number((xy as Array)[1], 0.0)
					return Vector2(x, y) if source.has("#v2") else Vector2i(roundi(x), roundi(y))
				if source.has("#dict"):
					var result := {}
					var pairs: Variant = source["#dict"]
					if typeof(pairs) == TYPE_ARRAY:
						for pair: Variant in pairs:
							if typeof(pair) == TYPE_ARRAY and (pair as Array).size() == 2:
								result[decode_value((pair as Array)[0])] = decode_value((pair as Array)[1])
					return result
			var plain := {}
			for key: Variant in source:
				plain[key] = decode_value(source[key])
			return plain
	return value


# --- Internals: settings --------------------------------------------------------

func _load_settings() -> void:
	_settings = DEFAULTS.duplicate()
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var config := ConfigFile.new()
	var error := config.load(SETTINGS_PATH)
	if error != OK:
		push_error("SaveManager: cannot read %s (%s). Using the default settings." % [SETTINGS_PATH, error_string(error)])
		return
	for key: String in DEFAULTS:
		var section := key.get_slice("/", 0)
		var name := key.get_slice("/", 1)
		if config.has_section_key(section, name):
			_settings[key] = _sanitize(key, config.get_value(section, name))


func _sanitize(key: String, value: Variant) -> Variant:
	var default: Variant = DEFAULTS[key]
	match typeof(default):
		TYPE_FLOAT:
			if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
				return default
			return clampf(snappedf(float(value), 0.01), 0.0, 1.0)
		TYPE_BOOL:
			return value if typeof(value) == TYPE_BOOL else default
		TYPE_STRING:
			var text := String(value) if typeof(value) == TYPE_STRING or typeof(value) == TYPE_STRING_NAME else ""
			if key == SETTING_TEXT_SPEED:
				return text if TEXT_SPEEDS.has(text) else default
			if key == SETTING_WINDOW_MODE:
				return text if WINDOW_MODES.has(text) else default
	return default


func _apply_setting(key: String) -> void:
	match key:
		SETTING_MASTER_VOLUME, SETTING_MUSIC_VOLUME, SETTING_SFX_VOLUME:
			AudioManager.set_bus_volume(_bus_for(key), float(_settings[key]))
		SETTING_WINDOW_MODE:
			_apply_window_mode()
		SETTING_INTEGER_SCALE:
			_apply_integer_scale()
		SETTING_READABLE_FONT:
			GameFonts.refresh_all(get_tree())


func _apply_volumes() -> void:
	for key: String in [SETTING_MASTER_VOLUME, SETTING_MUSIC_VOLUME, SETTING_SFX_VOLUME]:
		AudioManager.set_bus_volume(_bus_for(key), float(_settings[key]))


func _bus_for(key: String) -> StringName:
	match key:
		SETTING_MUSIC_VOLUME:
			return AudioManager.BUS_MUSIC
		SETTING_SFX_VOLUME:
			return AudioManager.BUS_SFX
	return AudioManager.BUS_MASTER


func _apply_window_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if is_fullscreen() == _is_window_fullscreen():
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if is_fullscreen() else DisplayServer.WINDOW_MODE_WINDOWED)


## Integer scaling on: whole-number scales only (CLAUDE.md section 3).
## Off: the picture fills the screen, which can blur pixels slightly.
func _apply_integer_scale() -> void:
	var integer := bool(_settings[SETTING_INTEGER_SCALE])
	get_tree().root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if integer else Window.CONTENT_SCALE_STRETCH_FRACTIONAL


func _is_window_fullscreen() -> bool:
	if DisplayServer.get_name() == "headless":
		return is_fullscreen()
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


## The player can leave fullscreen without F11 (for example macOS's green
## button), so the stored mode follows the real window before it is used.
func _sync_window_mode_from_os() -> void:
	var actual := WINDOW_BORDERLESS_FULLSCREEN if _is_window_fullscreen() else WINDOW_WINDOWED
	if String(_settings.get(SETTING_WINDOW_MODE, "")) != actual:
		_settings[SETTING_WINDOW_MODE] = actual
		_settings_save_at = Time.get_ticks_msec()
		settings_changed.emit(SETTING_WINDOW_MODE)


# --- Internals: save files ------------------------------------------------------

func _begin_profile(slot: int, player_name: String, created_unix: float) -> void:
	_active_slot = slot
	_player_name = player_name
	_created_unix = created_unix
	_autosave_pending = false


func _end_profile() -> void:
	_active_slot = 0
	_player_name = ""
	_created_unix = 0.0
	_autosave_pending = false


func _write_active_slot(reason: String) -> bool:
	if _active_slot <= 0:
		return false
	if not _write_slot(_active_slot, _build_save_data()):
		return false
	print("[Save] Slot %d saved (%s)." % [_active_slot, reason])
	game_saved.emit(_active_slot)
	profiles_changed.emit()
	return true


func _build_save_data() -> Dictionary:
	var ui := SceneRouter.get_ui()
	return {
		"format": SAVE_FORMAT,
		"save_version": SAVE_FILE_VERSION,
		"game_version": String(ProjectSettings.get_setting("application/config/version", "")),
		"profile": {"name": _player_name, "created_unix": _created_unix},
		"summary": {
			"chapter": GameState.current_chapter,
			"room_id": GameState.current_room,
			"playtime_seconds": GameState.playtime_seconds,
			"saved_unix": Time.get_unix_time_from_system(),
		},
		"game_state": GameState.to_dict(),
		"dialogue": DialogueManager.get_save_data(),
		"ui": ui.get_save_data() if ui != null else {},
		"achievements": AchievementManager.to_dict(),
	}


## Writes [param data] safely: to a .tmp file first, then the old save becomes
## the .bak and the .tmp takes its place.
func _write_slot(slot: int, data: Dictionary) -> bool:
	var error := DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	if error != OK:
		push_error("SaveManager: cannot create %s (%s)." % [SAVE_DIR, error_string(error)])
		return false
	var path := _slot_path(slot)
	var temp_path := path + TEMP_SUFFIX
	var backup_path := path + BACKUP_SUFFIX
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: cannot write %s (%s)." % [temp_path, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(data, "  "))
	error = file.get_error()
	file.close()
	if error != OK:
		push_error("SaveManager: writing %s failed (%s)." % [temp_path, error_string(error)])
		return false
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(backup_path)
		DirAccess.rename_absolute(path, backup_path)
	error = DirAccess.rename_absolute(temp_path, path)
	if error != OK:
		push_error("SaveManager: cannot move %s into place (%s)." % [temp_path, error_string(error)])
		return false
	_reported_damaged.erase(path)
	return true


## The newest readable save of [param slot]: the file itself, or its backup if
## the file is damaged. {} if neither can be read.
func _read_save(slot: int) -> Dictionary:
	var path := _slot_path(slot)
	var data := _read_save_file(path)
	if not data.is_empty():
		return data
	if FileAccess.file_exists(path) and not _reported_damaged.has(path):
		_reported_damaged[path] = true
		push_error("SaveManager: %s is damaged; trying its backup." % path)
	return _read_save_file(path + BACKUP_SUFFIX)


static func _read_save_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return {}
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = json.data
	if data.get("format") != SAVE_FORMAT or typeof(data.get("game_state")) != TYPE_DICTIONARY:
		return {}
	return data


static func _slot_path(slot: int) -> String:
	return SLOT_PATH % slot


static func _is_valid_slot(slot: int) -> bool:
	return slot >= 1 and slot <= SLOT_COUNT


static func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}


static func _text(value: Variant, default: String) -> String:
	return value if typeof(value) == TYPE_STRING else default


static func _number(value: Variant, default: float) -> float:
	if typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT:
		return float(value)
	return default


func _on_room_change_finished(room_id: String) -> void:
	if not room_id.is_empty():
		request_autosave("room " + room_id)


func _on_clue_presented(clue_id: String, correct: bool) -> void:
	if correct:
		notify_puzzle_solved("present " + clue_id)
