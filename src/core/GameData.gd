class_name GameData
extends RefCounted
## Read-only game content from data/, merged across chapters and cached.
##
## Loads data/chN/items.json, combinations.json, rooms.json, clues.json,
## myths.json, suspects.json, inspections.json and hints.json for every chapter
## folder, plus data/ui/hud.json and data/ui/speakers.json, and finds dialogue
## files in data/chN/dialogue/.
## A chapter whose files are not written yet is skipped quietly. A broken file logs one red
## error and its content is left out (never a crash, CLAUDE.md section 7 rule 6).
##
## IDs are unique across all chapters (CLAUDE.md section 10), so every lookup
## here takes just the ID. Light checks run on load (duplicate IDs, unknown
## items in combinations); the full validator is tools/validate_data.py (planned).
##
## Lines: wherever the data has "lines", the value is a list of BEATS. A beat is
## one line object, or a list of line objects spoken one after another.
## Each interaction plays the next beat, wrapping round, so repeated clicks get
## fresh lines. A line object is {"line_id": ..., "speaker": ..., "text": ...}.

const CHAPTERS: Array[String] = ["ch1", "ch2", "ch3", "ch4", "ch5"]
const DATA_PATH := "res://data/%s/%s.json"
const UI_TEXT_PATH := "res://data/ui/hud.json"
const SPEAKERS_PATH := "res://data/ui/speakers.json"
const DIALOGUE_PATH := "res://data/%s/dialogue/%s.json"
const ROOM_SCENE_PATH := "res://scenes/rooms/%s/%s.tscn"
const ITEM_ICON_PATH := "res://art/items/%s.png"
## Clue pictures share the item folder and canvas (24x24): art/items/<clue_id>.png.
const CLUE_ICON_PATH := "res://art/items/%s.png"
## Potter's Eye close-up art: art/backgrounds/insp_<inspection_id>.png.
const INSPECTION_IMAGE_PATH := "res://art/backgrounds/insp_%s.png"
## Flashback panels (Stage 5): fb_<flashback_id>_<panel number from 1>.png, 320x180.
const FLASHBACK_IMAGE_PATH := "res://art/backgrounds/fb_%s_%d.png"
## Mini-game pictures (Stage 5): mg_<minigame_id>.png. Each mini-game says what it needs.
const MINIGAME_IMAGE_PATH := "res://art/backgrounds/mg_%s.png"
const MINIGAME_SCENE_PATH := "res://scenes/minigames/%s.tscn"
const CHAPTER_INFO_FILE := "chapter"
const SFX_PATH := "res://audio/sfx/%s.ogg"
const VOICE_PATH := "res://audio/voice/%s/%s.ogg"

## Keys of a hotspot's "lines" in rooms.json.
const LINES_DEFAULT := "default"  ## the normal interaction
const LINES_SUCCESS := "success"  ## USE_TARGET: the right item was used
const LINES_WRONG_ITEM := "wrong_item"  ## any hotspot: an item that does nothing here
const LINES_LOCKED := "locked"  ## required_flag is not met yet
const LINES_DONE := "done"  ## the hotspot's sets_flag was already set (repeat visits)
const LINES_SENSED := "sensed"  ## Driada Sense reached it for the first time (Stage 7)

## Keys of "fallback_lines" in combinations.json.
const FALLBACK_ITEM_WITH_ITEM := "item_with_item"
const FALLBACK_ITEM_ON_HOTSPOT := "item_on_hotspot"

## Myth entry kinds ("kind" in myths.json).
const MYTH_KIND_MYTH := "myth"
const MYTH_KIND_HISTORY := "history"
const MYTH_KINDS: PackedStringArray = [MYTH_KIND_MYTH, MYTH_KIND_HISTORY]
## Melo's line sets in hints.json.
const HINT_LINES_ALL_DONE := "all_done"  ## every objective is solved
const DRIADA_LINES_MAGIC := "magic"  ## Driada Sense found real mythic magic
## Hint tiers: 1 playful nudge, 2 mythology clue, 3 clear next step.
const HINT_TIER_COUNT := 3

static var _loaded: bool = false
static var _items: Dictionary = {}  # item_id -> {id, name, description, icon_path, chapter}
static var _item_order: Array[String] = []
static var _rooms: Dictionary = {}  # room_id -> {id, name, chapter, region, map_position, unlocked_at_start}
static var _room_order: Array[String] = []
static var _hotspots: Dictionary = {}  # hotspot_id -> {id, room_id, name, sfx, lines: {situation: beats}}
static var _combinations: Array[Dictionary] = []  # {id, items, result, consumes, sets_flag, beats, chapter}
static var _fallbacks: Dictionary = {}  # chapter -> {kind: beats}
static var _clues: Dictionary = {}  # clue_id -> {id, name, description, chapter}
static var _clue_order: Array[String] = []
static var _myths: Dictionary = {}  # myth_id -> {id, title, text, chapter}
static var _myth_order: Array[String] = []
static var _speakers: Dictionary = {}  # speaker_id -> {name, blip, blip_pitch}
static var _suspects: Dictionary = {}  # suspect_id -> {id, name, role, alibi, portrait, appears_when, notes, chapter}
static var _suspect_order: Array[String] = []
static var _inspections: Dictionary = {}  # inspection_id -> {id, title, image_path, sets_flag, intro, complete, details, chapter}
static var _inspection_order: Array[String] = []
static var _clue_inspections: Dictionary = {}  # clue_id -> inspection_id whose detail gives it
static var _hints: Dictionary = {}  # chapter -> {objectives: Array[Dictionary], all_done: beats, driada: {key: beats}}
static var _flashbacks: Dictionary = {}  # flashback_id -> {id, title, sets_flag, myth, panels, chapter}
static var _minigames: Dictionary = {}  # minigame_id -> {id, scene_path, title, image_path, ...}
static var _chapters: Dictionary = {}  # chapter -> {id, number, title, complete_flag}
static var _start_room: String = ""
static var _ui_text: Dictionary = {}


# --- Items --------------------------------------------------------------------

## True if [param item_id] is defined in some items.json.
static func has_item(item_id: String) -> bool:
	_ensure_loaded()
	return _items.has(item_id)


## Every item ID, in file order (chapter 1 first).
static func get_item_ids() -> Array[String]:
	_ensure_loaded()
	return _item_order.duplicate()


## The item's display name, or its ID if it has none.
static func get_item_name(item_id: String) -> String:
	_ensure_loaded()
	var item: Dictionary = _items.get(item_id, {})
	return String(item.get("name", item_id))


## The item's description ("" if none).
static func get_item_description(item_id: String) -> String:
	_ensure_loaded()
	var item: Dictionary = _items.get(item_id, {})
	return String(item.get("description", ""))


## The chapter folder ("ch1"...) the item is defined in, or "" if unknown.
static func get_item_chapter(item_id: String) -> String:
	_ensure_loaded()
	var item: Dictionary = _items.get(item_id, {})
	return String(item.get("chapter", ""))


## The item's icon, art/items/<icon>.png (a placeholder while it is missing).
static func get_item_icon(item_id: String) -> Texture2D:
	_ensure_loaded()
	var item: Dictionary = _items.get(item_id, {})
	return AssetLoader.load_texture(String(item.get("icon_path", ITEM_ICON_PATH % item_id)))


## The combination for two items (in either order), or {} if they don't combine.
## Keys: id, items, result, consumes (Array[String]), sets_flag ("" for none), beats.
static func find_combination(item_a: String, item_b: String) -> Dictionary:
	_ensure_loaded()
	for combination: Dictionary in _combinations:
		var pair: Array = combination["items"]
		if (pair[0] == item_a and pair[1] == item_b) or (pair[0] == item_b and pair[1] == item_a):
			return combination
	return {}


# --- Rooms and hotspots -------------------------------------------------------

## Every room ID, in file order.
static func get_room_ids() -> Array[String]:
	_ensure_loaded()
	return _room_order.duplicate()


## True if [param room_id] is defined in some rooms.json.
static func has_room(room_id: String) -> bool:
	_ensure_loaded()
	return _rooms.has(room_id)


## The room's record: id, name, chapter, region, map_position, unlocked_at_start. {} if unknown.
static func get_room(room_id: String) -> Dictionary:
	_ensure_loaded()
	return _rooms.get(room_id, {})


## The room's display name, or its ID if it has none.
static func get_room_name(room_id: String) -> String:
	return String(get_room(room_id).get("name", room_id))


## The chapter folder ("ch1"...) the room's data lives in, or "" if unknown.
static func get_room_chapter(room_id: String) -> String:
	return String(get_room(room_id).get("chapter", ""))


## The room's scene: scenes/rooms/<chapter>/<room_id>.tscn ("" if the room is unknown).
static func get_room_scene_path(room_id: String) -> String:
	var chapter := get_room_chapter(room_id)
	return "" if chapter.is_empty() else ROOM_SCENE_PATH % [chapter, room_id]


## Rooms marked "unlocked_at_start" (a new game can travel there from the start).
static func get_starting_unlocked_rooms() -> Array[String]:
	_ensure_loaded()
	var result: Array[String] = []
	for room_id: String in _room_order:
		if bool(_rooms[room_id].get("unlocked_at_start", false)):
			result.append(room_id)
	return result


## The room a new game starts in ("start_room" in the first rooms.json that has one).
static func get_start_room() -> String:
	_ensure_loaded()
	return _start_room


## True if [param hotspot_id] has an entry in some rooms.json.
static func has_hotspot(hotspot_id: String) -> bool:
	_ensure_loaded()
	return _hotspots.has(hotspot_id)


## The hotspot's display name from rooms.json ("" if none).
static func get_hotspot_name(hotspot_id: String) -> String:
	_ensure_loaded()
	var hotspot: Dictionary = _hotspots.get(hotspot_id, {})
	return String(hotspot.get("name", ""))


## Path of the hotspot's sound ("sfx" in rooms.json), or "" if it has none.
static func get_hotspot_sfx_path(hotspot_id: String) -> String:
	_ensure_loaded()
	var hotspot: Dictionary = _hotspots.get(hotspot_id, {})
	var sfx := String(hotspot.get("sfx", ""))
	return "" if sfx.is_empty() else SFX_PATH % sfx


## The hotspot's beats for [param situation] (see the LINES_ constants). [] if none.
static func get_hotspot_beats(hotspot_id: String, situation: String) -> Array:
	_ensure_loaded()
	var hotspot: Dictionary = _hotspots.get(hotspot_id, {})
	var lines: Dictionary = hotspot.get("lines", {})
	return lines.get(situation, [])


## The chapter's witty fallback beats (see the FALLBACK_ constants). [] if none.
## Falls back to chapter 1's lines if [param chapter] has none of its own.
static func get_fallback_beats(chapter: String, kind: String) -> Array:
	_ensure_loaded()
	var chapter_lines: Dictionary = _fallbacks.get(chapter, {})
	if chapter_lines.has(kind):
		return chapter_lines[kind]
	var first: Dictionary = _fallbacks.get(CHAPTERS[0], {})
	return first.get(kind, [])


# --- Clues, myths and speakers -----------------------------------------------

## True if [param clue_id] is defined in some clues.json.
static func has_clue(clue_id: String) -> bool:
	_ensure_loaded()
	return _clues.has(clue_id)


## Every clue ID, in file order (chapter 1 first).
static func get_clue_ids() -> Array[String]:
	_ensure_loaded()
	return _clue_order.duplicate()


## The clue's name in the Detective Scroll, or its ID if it has none.
static func get_clue_name(clue_id: String) -> String:
	_ensure_loaded()
	var clue: Dictionary = _clues.get(clue_id, {})
	return String(clue.get("name", clue_id))


## The clue's description (BBCode and the [greek] tag allowed), or "" if none.
static func get_clue_description(clue_id: String) -> String:
	_ensure_loaded()
	var clue: Dictionary = _clues.get(clue_id, {})
	return String(clue.get("description", ""))


## The clue's short, one-line summary for the Scroll's list ("" if none).
static func get_clue_summary(clue_id: String) -> String:
	_ensure_loaded()
	var clue: Dictionary = _clues.get(clue_id, {})
	return String(clue.get("summary", ""))


## The clue's picture, art/items/<icon>.png (a placeholder while it is missing).
static func get_clue_icon(clue_id: String) -> Texture2D:
	_ensure_loaded()
	var clue: Dictionary = _clues.get(clue_id, {})
	return AssetLoader.load_texture(String(clue.get("icon_path", CLUE_ICON_PATH % clue_id)))


## The Potter's Eye inspection one of whose details gives [param clue_id], or ""
## (the Scroll's "Examine Again" button reopens it).
static func get_clue_inspection(clue_id: String) -> String:
	_ensure_loaded()
	return String(_clue_inspections.get(clue_id, ""))


## True if [param myth_id] is defined in some myths.json.
static func has_myth(myth_id: String) -> bool:
	_ensure_loaded()
	return _myths.has(myth_id)


## Every myth entry ID, in file order (chapter 1 first).
static func get_myth_ids() -> Array[String]:
	_ensure_loaded()
	return _myth_order.duplicate()


## The myth entry's title, or its ID if it has none.
static func get_myth_title(myth_id: String) -> String:
	_ensure_loaded()
	var myth: Dictionary = _myths.get(myth_id, {})
	return String(myth.get("title", myth_id))


## The myth entry's text (BBCode and the [greek] tag allowed), or "" if none.
static func get_myth_text(myth_id: String) -> String:
	_ensure_loaded()
	var myth: Dictionary = _myths.get(myth_id, {})
	return String(myth.get("text", ""))


## "myth" (a story about the gods and heroes) or "history" (real Classical Athens).
static func get_myth_kind(myth_id: String) -> String:
	_ensure_loaded()
	var myth: Dictionary = _myths.get(myth_id, {})
	return String(myth.get("kind", MYTH_KIND_MYTH))


# --- Suspects -------------------------------------------------------------------

## True if [param suspect_id] is defined in some suspects.json.
static func has_suspect(suspect_id: String) -> bool:
	_ensure_loaded()
	return _suspects.has(suspect_id)


## Every suspect ID, in file order (chapter 1 first).
static func get_suspect_ids() -> Array[String]:
	_ensure_loaded()
	return _suspect_order.duplicate()


## The suspect's record, or {} if unknown. Keys: id, name, role, alibi,
## portrait (a portrait character ID), appears_when (a flag condition, "" = only
## when GameState unlocks them), notes (Array of {id, text, required_flag}).
static func get_suspect(suspect_id: String) -> Dictionary:
	_ensure_loaded()
	return _suspects.get(suspect_id, {})


# --- Potter's Eye inspections ---------------------------------------------------

## True if [param inspection_id] is defined in some inspections.json.
static func has_inspection(inspection_id: String) -> bool:
	_ensure_loaded()
	return _inspections.has(inspection_id)


## Every inspection ID, in file order.
static func get_inspection_ids() -> Array[String]:
	_ensure_loaded()
	return _inspection_order.duplicate()


## The inspection's record, or {} if unknown. Keys: id, title, image_path,
## sets_flag, intro (beats), complete (beats), details (Array of {id, label,
## center: Vector2 and radius: float, both 0-1 of the image width/height,
## clue, myth, sets_flag, beats}).
static func get_inspection(inspection_id: String) -> Dictionary:
	_ensure_loaded()
	return _inspections.get(inspection_id, {})


# --- Flashbacks, mini-games and chapters (Stage 5) -------------------------------

## True if [param flashback_id] is defined in some data/chN/flashbacks.json.
static func has_flashback(flashback_id: String) -> bool:
	_ensure_loaded()
	return _flashbacks.has(flashback_id)


## Every flashback ID.
static func get_flashback_ids() -> Array[String]:
	_ensure_loaded()
	var ids: Array[String] = []
	for key: Variant in _flashbacks:
		ids.append(String(key))
	return ids


## The flashback's record, or {} if unknown. Keys: id, title, sets_flag, myth,
## panels (Array of {image_path, lines: Array of line Dictionaries}).
static func get_flashback(flashback_id: String) -> Dictionary:
	_ensure_loaded()
	return _flashbacks.get(flashback_id, {})


## True once the flashback's sets_flag is set (it has been watched to the end).
static func is_flashback_seen(flashback_id: String) -> bool:
	var flag := String(get_flashback(flashback_id).get("sets_flag", ""))
	return not flag.is_empty() and GameState.is_flag_set(flag)


## True if [param minigame_id] is defined in some data/chN/minigames.json.
static func has_minigame(minigame_id: String) -> bool:
	_ensure_loaded()
	return _minigames.has(minigame_id)


## Every mini-game ID.
static func get_minigame_ids() -> Array[String]:
	_ensure_loaded()
	var ids: Array[String] = []
	for key: Variant in _minigames:
		ids.append(String(key))
	return ids


## The mini-game's record, or {} if unknown. Keys: id, chapter, scene_path,
## title, instructions, image_path, sets_flag, consumes_item, gives_clue,
## gives_myth, follow_up_conversation, settings (Dictionary), lines
## ({situation: beats}).
static func get_minigame(minigame_id: String) -> Dictionary:
	_ensure_loaded()
	return _minigames.get(minigame_id, {})


## The first mini-game (in chapter order) whose scene is [param scene_path], or "".
static func find_minigame_for_scene(scene_path: String) -> String:
	_ensure_loaded()
	for minigame_id: String in _minigames:
		if String(_minigames[minigame_id]["scene_path"]) == scene_path:
			return minigame_id
	return ""


## data/chN/chapter.json: {id, number, title, complete_flag, first_room}, or {}
## if the chapter has none. first_room (Stage 8) is "" when the file names none.
static func get_chapter_info(chapter: String) -> Dictionary:
	_ensure_loaded()
	return _chapters.get(chapter, {})


## The chapter after [param chapter] ("ch1" -> "ch2"), or "" for the last one.
static func get_next_chapter(chapter: String) -> String:
	var index := CHAPTERS.find(chapter)
	return CHAPTERS[index + 1] if index >= 0 and index + 1 < CHAPTERS.size() else ""


## The clue IDs defined in [param chapter]'s clues.json, in file order.
static func get_chapter_clue_ids(chapter: String) -> Array[String]:
	_ensure_loaded()
	var ids: Array[String] = []
	for clue_id: String in _clue_order:
		if _clues[clue_id]["chapter"] == chapter:
			ids.append(clue_id)
	return ids


## The myth and history IDs defined in [param chapter]'s myths.json, in file order.
static func get_chapter_myth_ids(chapter: String) -> Array[String]:
	_ensure_loaded()
	var ids: Array[String] = []
	for myth_id: String in _myth_order:
		if _myths[myth_id]["chapter"] == chapter:
			ids.append(myth_id)
	return ids


# --- Melo's hints and Driada Sense ----------------------------------------------

## The hint objectives of [param chapter] in file order: Array of {id,
## available_when, done_when (both PackedStringArray of flag conditions), tiers
## (Array of up to 3 beats)}. [] if the chapter has no hints.json.
static func get_hint_objectives(chapter: String) -> Array:
	_ensure_loaded()
	var chapter_hints: Dictionary = _hints.get(chapter, {})
	return chapter_hints.get("objectives", [])


## Melo's beats for "all done" ([constant HINT_LINES_ALL_DONE]) in [param chapter],
## falling back to chapter 1's. [] if none.
static func get_hint_beats(chapter: String, key: String) -> Array:
	return _chapter_beats(chapter, "lines", key)


## Melo's Driada Sense beats ([constant DRIADA_LINES_MAGIC]) in [param chapter],
## falling back to chapter 1's. [] if none.
static func get_driada_beats(chapter: String, key: String) -> Array:
	return _chapter_beats(chapter, "driada", key)


static func _chapter_beats(chapter: String, section: String, key: String) -> Array:
	_ensure_loaded()
	for each: String in [chapter, CHAPTERS[0]]:
		var chapter_hints: Dictionary = _hints.get(each, {})
		var lines: Dictionary = chapter_hints.get(section, {})
		if lines.has(key):
			return lines[key]
	return []


## True if [param speaker_id] is in data/ui/speakers.json.
static func has_speaker(speaker_id: String) -> bool:
	_ensure_loaded()
	return _speakers.has(speaker_id)


## The speaker's name plate text, or the ID if the speaker is unknown.
static func get_speaker_name(speaker_id: String) -> String:
	_ensure_loaded()
	var speaker: Dictionary = _speakers.get(speaker_id, {})
	return String(speaker.get("name", speaker_id))


## The speaker's text-blip voice ("itaios", "melo" or "npc"; "npc" if unknown).
static func get_speaker_blip(speaker_id: String) -> StringName:
	_ensure_loaded()
	var speaker: Dictionary = _speakers.get(speaker_id, {})
	return StringName(speaker.get("blip", "npc"))


## The speaker's blip pitch (1.0 = normal, lower = deeper).
static func get_speaker_blip_pitch(speaker_id: String) -> float:
	_ensure_loaded()
	var speaker: Dictionary = _speakers.get(speaker_id, {})
	return float(speaker.get("blip_pitch", 1.0))


## The file for [param conversation_id] (data/chN/dialogue/<id>.json), or "" if
## there is none. IDs that start with "chN_" are looked for in that chapter first.
static func find_conversation_path(conversation_id: String) -> String:
	if conversation_id.is_empty():
		return ""
	var chapters: Array[String] = CHAPTERS.duplicate()
	var prefix := conversation_id.get_slice("_", 0)
	if chapters.has(prefix):
		chapters.erase(prefix)
		chapters.push_front(prefix)
	for chapter: String in chapters:
		var path := DIALOGUE_PATH % [chapter, conversation_id]
		if FileAccess.file_exists(path):  # JSON is not an imported resource (see DataLoader)
			return path
	return ""


## Voice file for a line: audio/voice/<chapter>/<line_id>.ogg, chapter taken
## from the line ID's prefix ("ch1_..."). "" if the line has no ID.
static func get_voice_path(line_id: String) -> String:
	if line_id.is_empty():
		return ""
	var chapter := line_id.get_slice("_", 0)
	if not CHAPTERS.has(chapter):
		chapter = CHAPTERS[0]
	return VOICE_PATH % [chapter, line_id]


# --- Interface text -----------------------------------------------------------

## A section of data/ui/hud.json ("hud", "satchel", "city_map"), or {}.
static func get_ui_section(section: String) -> Dictionary:
	_ensure_loaded()
	var value: Variant = _ui_text.get(section, {})
	return value if typeof(value) == TYPE_DICTIONARY else {}


## One string from data/ui/hud.json, or "" if missing.
static func get_ui_text(section: String, key: String) -> String:
	var value: Variant = get_ui_section(section).get(key, "")
	return value if typeof(value) == TYPE_STRING else ""


# --- Loading ------------------------------------------------------------------

## Forgets everything and reads the data files again (for the DebugConsole).
static func reload() -> void:
	_loaded = false
	_ensure_loaded()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_items.clear()
	_item_order.clear()
	_rooms.clear()
	_room_order.clear()
	_hotspots.clear()
	_combinations.clear()
	_fallbacks.clear()
	_clues.clear()
	_clue_order.clear()
	_myths.clear()
	_myth_order.clear()
	_speakers.clear()
	_suspects.clear()
	_suspect_order.clear()
	_inspections.clear()
	_inspection_order.clear()
	_clue_inspections.clear()
	_hints.clear()
	_flashbacks.clear()
	_minigames.clear()
	_chapters.clear()
	_start_room = ""
	for chapter: String in CHAPTERS:
		_load_items(chapter)
		_load_rooms(chapter)
		_load_combinations(chapter)
		_load_clues(chapter)
		_load_myths(chapter)
		_load_suspects(chapter)
		_load_hints(chapter)
	for chapter: String in CHAPTERS:
		_load_inspections(chapter)  # after every chapter's clues and myths
		_load_flashbacks(chapter)
		_load_minigames(chapter)
		_load_chapter_info(chapter)
	_ui_text = DataLoader.load_dictionary(UI_TEXT_PATH)
	_load_speakers()
	_check_references()


static func _load_items(chapter: String) -> void:
	var path := DATA_PATH % [chapter, "items"]
	for entry: Dictionary in _records(DataLoader.load_optional_dictionary(path), "items", path):
		var item_id := String(entry["id"])
		if _items.has(item_id):
			_error("%s: item '%s' is defined twice." % [path, item_id])
			continue
		var icon := String(entry.get("icon", item_id))
		_items[item_id] = {
			"id": item_id,
			"chapter": chapter,
			"name": String(entry.get("name", item_id)),
			"description": String(entry.get("description", "")),
			"icon_path": ITEM_ICON_PATH % icon,
		}
		_item_order.append(item_id)


static func _load_rooms(chapter: String) -> void:
	var path := DATA_PATH % [chapter, "rooms"]
	var data := DataLoader.load_optional_dictionary(path)
	if _start_room.is_empty() and typeof(data.get("start_room")) == TYPE_STRING:
		_start_room = data["start_room"]
	for entry: Dictionary in _records(data, "rooms", path):
		var room_id := String(entry["id"])
		if _rooms.has(room_id):
			_error("%s: room '%s' is defined twice." % [path, room_id])
			continue
		var position := Vector2.ZERO
		var raw_position: Variant = entry.get("map_position", [])
		if typeof(raw_position) == TYPE_ARRAY and (raw_position as Array).size() == 2:
			position = Vector2(float(raw_position[0]), float(raw_position[1]))
		_rooms[room_id] = {
			"id": room_id,
			"chapter": chapter,
			"name": String(entry.get("name", room_id)),
			"region": String(entry.get("region", "")),
			"map_position": position,
			"unlocked_at_start": bool(entry.get("unlocked_at_start", false)),
		}
		_room_order.append(room_id)
		for hotspot: Dictionary in _records(entry, "hotspots", "%s (room %s)" % [path, room_id]):
			_add_hotspot(hotspot, room_id, path)


static func _add_hotspot(entry: Dictionary, room_id: String, path: String) -> void:
	var hotspot_id := String(entry["id"])
	if _hotspots.has(hotspot_id):
		_error("%s: hotspot '%s' is defined twice." % [path, hotspot_id])
		return
	var lines: Dictionary = {}
	var raw_lines: Variant = entry.get("lines", {})
	if typeof(raw_lines) == TYPE_DICTIONARY:
		for situation: Variant in raw_lines:
			lines[String(situation)] = _parse_beats(raw_lines[situation], "%s: hotspot '%s' lines.%s" % [path, hotspot_id, situation])
	else:
		_error("%s: hotspot '%s' has \"lines\" that are not an object { ... }." % [path, hotspot_id])
	_hotspots[hotspot_id] = {
		"id": hotspot_id,
		"room_id": room_id,
		"name": String(entry.get("name", "")),
		"sfx": String(entry.get("sfx", "")),
		"lines": lines,
	}


static func _load_combinations(chapter: String) -> void:
	var path := DATA_PATH % [chapter, "combinations"]
	var data := DataLoader.load_optional_dictionary(path)
	for entry: Dictionary in _records(data, "combinations", path):
		var pair: Variant = entry.get("items", [])
		if typeof(pair) != TYPE_ARRAY or (pair as Array).size() != 2:
			_error("%s: combination '%s' needs \"items\": [item_a, item_b]." % [path, entry["id"]])
			continue
		var items: Array[String] = [String(pair[0]), String(pair[1])]
		var consumes: Array[String] = []
		var raw_consumes: Variant = entry.get("consumes", items)
		if typeof(raw_consumes) == TYPE_ARRAY:
			for item_id: Variant in raw_consumes:
				consumes.append(String(item_id))
		_combinations.append({
			"id": String(entry["id"]),
			"chapter": chapter,
			"items": items,
			"result": String(entry.get("result", "")),
			"consumes": consumes,
			"sets_flag": _text(entry, "sets_flag", "", "%s (combination %s)" % [path, entry["id"]]),
			"beats": _parse_beats(entry.get("lines", []), "%s: combination '%s' lines" % [path, entry["id"]]),
		})
	var raw_fallbacks: Variant = data.get("fallback_lines", {})
	if typeof(raw_fallbacks) == TYPE_DICTIONARY:
		var chapter_fallbacks: Dictionary = {}
		for kind: Variant in raw_fallbacks:
			chapter_fallbacks[String(kind)] = _parse_beats(raw_fallbacks[kind], "%s: fallback_lines.%s" % [path, kind])
		_fallbacks[chapter] = chapter_fallbacks


static func _load_clues(chapter: String) -> void:
	var path := DATA_PATH % [chapter, "clues"]
	for entry: Dictionary in _records(DataLoader.load_optional_dictionary(path), "clues", path):
		var clue_id := String(entry["id"])
		if _clues.has(clue_id):
			_error("%s: clue '%s' is defined twice." % [path, clue_id])
			continue
		_clues[clue_id] = {
			"id": clue_id,
			"chapter": chapter,
			"name": _text(entry, "name", clue_id, path),
			"summary": _text(entry, "summary", "", path),
			"description": _text(entry, "description", "", path),
			"icon_path": CLUE_ICON_PATH % _text(entry, "icon", clue_id, path),
		}
		_clue_order.append(clue_id)


static func _load_myths(chapter: String) -> void:
	var path := DATA_PATH % [chapter, "myths"]
	for entry: Dictionary in _records(DataLoader.load_optional_dictionary(path), "myths", path):
		var myth_id := String(entry["id"])
		if _myths.has(myth_id):
			_error("%s: myth '%s' is defined twice." % [path, myth_id])
			continue
		var kind := _text(entry, "kind", MYTH_KIND_MYTH, path)
		if not MYTH_KINDS.has(kind):
			_error("%s: myth '%s' has kind '%s'; use one of: %s." % [path, myth_id, kind, ", ".join(MYTH_KINDS)])
			kind = MYTH_KIND_MYTH
		_myths[myth_id] = {
			"id": myth_id,
			"chapter": chapter,
			"title": _text(entry, "title", myth_id, path),
			"kind": kind,
			"text": _text(entry, "text", "", path),
		}
		_myth_order.append(myth_id)


static func _load_suspects(chapter: String) -> void:
	var path := DATA_PATH % [chapter, "suspects"]
	for entry: Dictionary in _records(DataLoader.load_optional_dictionary(path), "suspects", path):
		var suspect_id := String(entry["id"])
		if _suspects.has(suspect_id):
			_error("%s: suspect '%s' is defined twice." % [path, suspect_id])
			continue
		var where := "%s (suspect %s)" % [path, suspect_id]
		var notes: Array[Dictionary] = []
		var note_ids: Dictionary = {}
		for note: Dictionary in _records(entry, "notes", where):
			var note_id := String(note["id"])
			if note_ids.has(note_id):
				_error("%s: note '%s' is listed twice." % [where, note_id])
				continue
			note_ids[note_id] = true
			notes.append({
				"id": note_id,
				"text": _text(note, "text", "", where),
				"required_flag": _text(note, "required_flag", "", where),
			})
		_suspects[suspect_id] = {
			"id": suspect_id,
			"chapter": chapter,
			"name": _text(entry, "name", suspect_id, where),
			"role": _text(entry, "role", "", where),
			"alibi": _text(entry, "alibi", "", where),
			"portrait": _text(entry, "portrait", suspect_id, where),
			"appears_when": _text(entry, "appears_when", "", where),
			"notes": notes,
		}
		_suspect_order.append(suspect_id)


static func _load_inspections(chapter: String) -> void:
	var path := DATA_PATH % [chapter, "inspections"]
	for entry: Dictionary in _records(DataLoader.load_optional_dictionary(path), "inspections", path):
		var inspection_id := String(entry["id"])
		if _inspections.has(inspection_id):
			_error("%s: inspection '%s' is defined twice." % [path, inspection_id])
			continue
		var where := "%s (inspection %s)" % [path, inspection_id]
		var details: Array[Dictionary] = []
		var detail_ids: Dictionary = {}
		for raw: Dictionary in _records(entry, "details", where):
			var detail := _parse_detail(raw, where)
			if detail.is_empty():
				continue
			if detail_ids.has(detail["id"]):
				_error("%s: detail '%s' is listed twice." % [where, detail["id"]])
				continue
			detail_ids[detail["id"]] = true
			details.append(detail)
			var clue_id: String = detail["clue"]
			if not clue_id.is_empty() and not _clue_inspections.has(clue_id):
				_clue_inspections[clue_id] = inspection_id
		if details.is_empty():
			_error("%s: an inspection needs at least one entry in \"details\"." % where)
		var image := _text(entry, "image", "", where)
		_inspections[inspection_id] = {
			"id": inspection_id,
			"chapter": chapter,
			"title": _text(entry, "title", inspection_id, where),
			"image_path": image if not image.is_empty() else INSPECTION_IMAGE_PATH % inspection_id,
			"sets_flag": _text(entry, "sets_flag", "", where),
			"intro": _parse_beats(entry.get("intro_lines", []), where + " intro_lines"),
			"complete": _parse_beats(entry.get("complete_lines", []), where + " complete_lines"),
			"details": details,
		}
		_inspection_order.append(inspection_id)


## One Potter's Eye detail: {id, label, center, radius, clue, myth, sets_flag, beats},
## or {} (with a red error) if its zone is unusable.
static func _parse_detail(raw: Dictionary, where: String) -> Dictionary:
	var detail_id := String(raw["id"])
	var here := "%s detail '%s'" % [where, detail_id]
	var numbers: Dictionary = {}
	for key: String in ["x", "y", "radius"]:
		var value: Variant = raw.get(key)
		if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
			_error("%s: \"%s\" must be a number from 0 to 1." % [here, key])
			return {}
		numbers[key] = float(value)
	if numbers["x"] < 0.0 or numbers["x"] > 1.0 or numbers["y"] < 0.0 or numbers["y"] > 1.0:
		_error("%s: \"x\" and \"y\" must be between 0 and 1 (fractions of the picture)." % here)
		return {}
	if numbers["radius"] <= 0.0 or numbers["radius"] > 0.5:
		_error("%s: \"radius\" must be more than 0 and at most 0.5 (a fraction of the picture's width)." % here)
		return {}
	var clue_id := _text(raw, "clue", "", here)
	if not clue_id.is_empty() and not _clues.has(clue_id):
		_error("%s: unknown clue '%s' (add it to data/chN/clues.json)." % [here, clue_id])
		clue_id = ""
	var myth_id := _text(raw, "myth", "", here)
	if not myth_id.is_empty() and not _myths.has(myth_id):
		_error("%s: unknown myth '%s' (add it to data/chN/myths.json)." % [here, myth_id])
		myth_id = ""
	return {
		"id": detail_id,
		"label": _text(raw, "label", detail_id, here),
		"center": Vector2(numbers["x"], numbers["y"]),
		"radius": numbers["radius"],
		"clue": clue_id,
		"myth": myth_id,
		"sets_flag": _text(raw, "sets_flag", "", here),
		"beats": _parse_beats(raw.get("lines", []), here + " lines"),
	}


static func _load_hints(chapter: String) -> void:
	var path := DATA_PATH % [chapter, "hints"]
	var data := DataLoader.load_optional_dictionary(path)
	if data.is_empty():
		return
	var objectives: Array[Dictionary] = []
	var seen: Dictionary = {}
	for entry: Dictionary in _records(data, "objectives", path):
		var objective_id := String(entry["id"])
		var where := "%s (objective %s)" % [path, objective_id]
		if seen.has(objective_id):
			_error("%s: objective '%s' is listed twice." % [path, objective_id])
			continue
		seen[objective_id] = true
		var done_when := _conditions(entry.get("done_when"), where, "done_when")
		if done_when.is_empty():
			_error("%s: needs \"done_when\" (the flag that means it is solved)." % where)
			continue
		var tiers := _parse_beats(entry.get("tiers", []), where + " tiers")
		if tiers.size() != HINT_TIER_COUNT:
			_error("%s: needs exactly %d \"tiers\" (nudge, myth clue, next step); it has %d." % [where, HINT_TIER_COUNT, tiers.size()])
			if tiers.is_empty():
				continue
		objectives.append({
			"id": objective_id,
			"available_when": _conditions(entry.get("available_when", ""), where, "available_when"),
			"done_when": done_when,
			"tiers": tiers,
		})
	var lines: Dictionary = {}
	if data.has(HINT_LINES_ALL_DONE):
		lines[HINT_LINES_ALL_DONE] = _parse_beats(data[HINT_LINES_ALL_DONE], path + " " + HINT_LINES_ALL_DONE)
	var driada: Dictionary = {}
	var raw_driada: Variant = data.get("driada_sense", {})
	if typeof(raw_driada) == TYPE_DICTIONARY:
		for key: Variant in raw_driada:
			driada[String(key)] = _parse_beats(raw_driada[key], "%s driada_sense.%s" % [path, key])
	else:
		_error("%s: \"driada_sense\" must be an object { ... }." % path)
	_hints[chapter] = {"objectives": objectives, "lines": lines, "driada": driada}


## data/chN/flashbacks.json: {"flashbacks": [{"id", "title", "sets_flag"?,
## "myth"?, "panels": [{"image"?, "lines": [line, ...]}]}]}.
static func _load_flashbacks(chapter: String) -> void:
	var path := DATA_PATH % [chapter, "flashbacks"]
	for entry: Dictionary in _records(DataLoader.load_optional_dictionary(path), "flashbacks", path):
		var flashback_id := String(entry["id"])
		var where := "%s (flashback %s)" % [path, flashback_id]
		if _flashbacks.has(flashback_id):
			_error("%s: flashback '%s' is defined twice." % [path, flashback_id])
			continue
		var raw_panels: Variant = entry.get("panels", [])
		if typeof(raw_panels) != TYPE_ARRAY or (raw_panels as Array).is_empty():
			_error("%s: needs \"panels\": a list of { \"lines\": [...] }." % where)
			continue
		var panels: Array[Dictionary] = []
		var number := 0
		for raw_panel: Variant in raw_panels:
			number += 1
			var here := "%s panel %d" % [where, number]
			if typeof(raw_panel) != TYPE_DICTIONARY:
				_error("%s: must be an object { \"lines\": [...] }." % here)
				continue
			var panel: Dictionary = raw_panel
			var lines: Array[Dictionary] = []
			for beat: Array in _parse_beats(panel.get("lines", []), here + " lines"):
				for line: Dictionary in beat:
					lines.append(line)
			if lines.is_empty():
				_error("%s: needs at least one caption line in \"lines\"." % here)
				continue
			var image := _text(panel, "image", "", here)
			panels.append({
				"image_path": image if not image.is_empty() else FLASHBACK_IMAGE_PATH % [flashback_id, number],
				"lines": lines,
			})
		if panels.is_empty():
			continue
		var myth_id := _text(entry, "myth", "", where)
		if not myth_id.is_empty() and not _myths.has(myth_id):
			_error("%s: unknown myth '%s' (add it to data/chN/myths.json)." % [where, myth_id])
			myth_id = ""
		_flashbacks[flashback_id] = {
			"id": flashback_id,
			"chapter": chapter,
			"title": _text(entry, "title", "", where),
			"sets_flag": _text(entry, "sets_flag", "", where),
			"myth": myth_id,
			"panels": panels,
		}


## data/chN/minigames.json: {"minigames": [{"id", "scene", "title",
## "instructions"?, "image"?, "sets_flag"?, "consumes_item"?, "gives_clue"?,
## "gives_myth"?, "follow_up_conversation"?, "settings"?, "lines"?}]}.
static func _load_minigames(chapter: String) -> void:
	var path := DATA_PATH % [chapter, "minigames"]
	for entry: Dictionary in _records(DataLoader.load_optional_dictionary(path), "minigames", path):
		var minigame_id := String(entry["id"])
		var where := "%s (mini-game %s)" % [path, minigame_id]
		if _minigames.has(minigame_id):
			_error("%s: mini-game '%s' is defined twice." % [path, minigame_id])
			continue
		var scene_name := _text(entry, "scene", "", where)
		var scene_path := MINIGAME_SCENE_PATH % scene_name
		if scene_name.is_empty() or not ResourceLoader.exists(scene_path):
			_error("%s: \"scene\" must name a scene in scenes/minigames/ (without .tscn); '%s' was not found." % [where, scene_name])
			continue
		var clue_id := _text(entry, "gives_clue", "", where)
		if not clue_id.is_empty() and not _clues.has(clue_id):
			_error("%s: unknown clue '%s' (add it to data/chN/clues.json)." % [where, clue_id])
			clue_id = ""
		var myth_id := _text(entry, "gives_myth", "", where)
		if not myth_id.is_empty() and not _myths.has(myth_id):
			_error("%s: unknown myth '%s' (add it to data/chN/myths.json)." % [where, myth_id])
			myth_id = ""
		var item_id := _text(entry, "consumes_item", "", where)
		if not item_id.is_empty() and not _items.has(item_id):
			_error("%s: unknown item '%s' in \"consumes_item\"." % [where, item_id])
			item_id = ""
		var settings: Variant = entry.get("settings", {})
		if typeof(settings) != TYPE_DICTIONARY:
			_error("%s: \"settings\" must be an object { ... }." % where)
			settings = {}
		var lines: Dictionary = {}
		var raw_lines: Variant = entry.get("lines", {})
		if typeof(raw_lines) == TYPE_DICTIONARY:
			for key: Variant in raw_lines:
				lines[String(key)] = _parse_beats(raw_lines[key], "%s lines.%s" % [where, key])
		else:
			_error("%s: \"lines\" must be an object { \"intro\": [...], ... }." % where)
		var image := _text(entry, "image", "", where)
		_minigames[minigame_id] = {
			"id": minigame_id,
			"chapter": chapter,
			"scene_path": scene_path,
			"title": _text(entry, "title", minigame_id, where),
			"instructions": _text(entry, "instructions", "", where),
			"image_path": image if not image.is_empty() else MINIGAME_IMAGE_PATH % minigame_id,
			"sets_flag": _text(entry, "sets_flag", "", where),
			"consumes_item": item_id,
			"gives_clue": clue_id,
			"gives_myth": myth_id,
			"follow_up_conversation": _text(entry, "follow_up_conversation", "", where),
			"settings": settings,
			"lines": lines,
		}


## data/chN/chapter.json: {"id", "number", "title", "complete_flag", "first_room"?}.
static func _load_chapter_info(chapter: String) -> void:
	var path := DATA_PATH % [chapter, CHAPTER_INFO_FILE]
	var data := DataLoader.load_optional_dictionary(path)
	if data.is_empty():
		return
	var number: Variant = data.get("number", 0)
	if typeof(number) != TYPE_INT and typeof(number) != TYPE_FLOAT:
		_error("%s: \"number\" must be a number." % path)
		number = 0
	var complete_flag := _text(data, "complete_flag", "", path)
	if complete_flag.is_empty():
		_error("%s: needs \"complete_flag\" (the flag that means the chapter is solved)." % path)
	_chapters[chapter] = {
		"id": chapter,
		"number": int(number),
		"title": _text(data, "title", chapter, path),
		"complete_flag": complete_flag,
		"first_room": _text(data, "first_room", "", path),  # Stage 8: where the chapter starts ("" if not set)
		"next_title": _text(data, "next_title", "", path),  # Stage 9: the next chapter's name before it is built
		"finale": _finale(data, path),  # Stage 11: the last chapter shows THE END instead of the banner
		"start_items": _start_items(data, path),  # Stage 11: satchel items the chapter starts with
	}


## chapter.json's "finale" (Stage 11): true for the game's last chapter, whose
## complete_flag opens nothing by itself (its last conversation opens THE END).
static func _finale(data: Dictionary, path: String) -> bool:
	var value: Variant = data.get("finale", false)
	if typeof(value) != TYPE_BOOL:
		_error("%s: \"finale\" must be true or false." % path)
		return false
	return value


## chapter.json's "start_items" (Stage 11): item IDs the partners keep, or are
## given, when the previous chapter's banner starts this chapter. Unknown items
## are reported when the chapter starts (GameState.add_item).
static func _start_items(data: Dictionary, path: String) -> Array[String]:
	var result: Array[String] = []
	var value: Variant = data.get("start_items", [])
	if typeof(value) != TYPE_ARRAY:
		_error("%s: \"start_items\" must be a list of item IDs." % path)
		return result
	for each: Variant in value:
		if typeof(each) == TYPE_STRING and not String(each).is_empty():
			result.append(String(each))
		else:
			_error("%s: every entry of \"start_items\" must be an item ID." % path)
	return result


## A condition value from hints.json: one flag condition, or a list of them that
## must all hold. Returned as a list ("" and [] give an empty list).
static func _conditions(value: Variant, where: String, key: String) -> PackedStringArray:
	var result := PackedStringArray()
	if typeof(value) == TYPE_STRING:
		if not String(value).strip_edges().is_empty():
			result.append(String(value).strip_edges())
	elif typeof(value) == TYPE_ARRAY:
		for each: Variant in value:
			if typeof(each) == TYPE_STRING and not String(each).strip_edges().is_empty():
				result.append(String(each).strip_edges())
			else:
				_error("%s: every entry of \"%s\" must be a flag name." % [where, key])
	elif value != null:
		_error("%s: \"%s\" must be a flag name or a list of flag names." % [where, key])
	return result


## data/ui/speakers.json: { "<speaker_id>": { "name", "blip", "blip_pitch" } }.
static func _load_speakers() -> void:
	var data := DataLoader.load_dictionary(SPEAKERS_PATH)
	for key: Variant in data:
		var speaker_id := String(key)
		if typeof(data[key]) != TYPE_DICTIONARY:
			_error("%s: speaker '%s' must be an object { ... }." % [SPEAKERS_PATH, speaker_id])
			continue
		var entry: Dictionary = data[key]
		var pitch: Variant = entry.get("blip_pitch", 1.0)
		if typeof(pitch) != TYPE_FLOAT and typeof(pitch) != TYPE_INT:
			_error("%s: speaker '%s': \"blip_pitch\" must be a number." % [SPEAKERS_PATH, speaker_id])
			pitch = 1.0
		var where := "%s (speaker %s)" % [SPEAKERS_PATH, speaker_id]
		_speakers[speaker_id] = {
			"name": _text(entry, "name", speaker_id, where),
			"blip": _text(entry, "blip", "npc", where),
			"blip_pitch": float(pitch),
		}


## entry[key] if it is text, otherwise [param default] (with a red error if the
## key is there but is not text).
static func _text(entry: Dictionary, key: String, default: String, where: String) -> String:
	if not entry.has(key):
		return default
	if typeof(entry[key]) != TYPE_STRING:
		_error("%s: \"%s\" of '%s' must be text." % [where, key, String(entry.get("id", "?"))])
		return default
	return entry[key]


## The list at data[key] as Dictionaries that have a string "id". Bad entries are
## reported and skipped.
static func _records(data: Dictionary, key: String, where: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if data.is_empty() or not data.has(key):
		return result
	var list: Variant = data[key]
	if typeof(list) != TYPE_ARRAY:
		_error("%s: \"%s\" must be a list [ ... ]." % [where, key])
		return result
	for entry: Variant in list:
		if typeof(entry) != TYPE_DICTIONARY or typeof((entry as Dictionary).get("id")) != TYPE_STRING:
			_error("%s: every entry in \"%s\" needs a text \"id\"." % [where, key])
			continue
		result.append(entry)
	return result


## Turns a "lines" value into a list of beats (each a list of line Dictionaries).
static func _parse_beats(value: Variant, where: String) -> Array:
	var beats: Array = []
	if typeof(value) != TYPE_ARRAY:
		_error("%s: must be a list [ ... ] of lines." % where)
		return beats
	for entry: Variant in value:
		var beat: Array[Dictionary] = []
		if typeof(entry) == TYPE_DICTIONARY:
			_append_line(beat, entry, where)
		elif typeof(entry) == TYPE_ARRAY:
			for line: Variant in entry:
				_append_line(beat, line, where)
		else:
			_error("%s: each entry must be a line { ... } or a list of lines." % where)
		if not beat.is_empty():
			beats.append(beat)
	return beats


static func _append_line(beat: Array[Dictionary], value: Variant, where: String) -> void:
	if typeof(value) != TYPE_DICTIONARY:
		_error("%s: a line must be an object { ... }." % where)
		return
	var line: Dictionary = value
	if typeof(line.get("speaker")) != TYPE_STRING or typeof(line.get("text")) != TYPE_STRING:
		_error("%s: every line needs a text \"speaker\" and \"text\"." % where)
		return
	beat.append({
		"line_id": String(line.get("line_id", "")),
		"speaker": String(line["speaker"]),
		"text": String(line["text"]),
	})


static func _check_references() -> void:
	for combination: Dictionary in _combinations:
		var names: Array[String] = []
		names.append_array(combination["items"])
		names.append_array(combination["consumes"])
		names.append(combination["result"])
		for item_id: String in names:
			if not _items.has(item_id):
				_error("combinations.json: '%s' uses unknown item '%s'." % [combination["id"], item_id])
	if not _start_room.is_empty() and not _rooms.has(_start_room):
		_error("rooms.json: start_room '%s' is not a room." % _start_room)
	for chapter: String in _chapters:
		var first_room := String(_chapters[chapter]["first_room"])
		if not first_room.is_empty() and not _rooms.has(first_room):
			_error("chapter.json (%s): first_room '%s' is not a room." % [chapter, first_room])


static func _error(message: String) -> void:
	push_error("GameData: " + message)
