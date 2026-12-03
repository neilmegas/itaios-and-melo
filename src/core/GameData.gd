class_name GameData
extends RefCounted
## Read-only game content from data/, merged across chapters and cached.
##
## Loads data/chN/items.json, combinations.json, rooms.json, clues.json and
## myths.json for every chapter folder, plus data/ui/hud.json and
## data/ui/speakers.json, and finds dialogue files in data/chN/dialogue/.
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
const SFX_PATH := "res://audio/sfx/%s.ogg"
const VOICE_PATH := "res://audio/voice/%s/%s.ogg"

## Keys of a hotspot's "lines" in rooms.json.
const LINES_DEFAULT := "default"  ## the normal interaction
const LINES_SUCCESS := "success"  ## USE_TARGET: the right item was used
const LINES_WRONG_ITEM := "wrong_item"  ## any hotspot: an item that does nothing here
const LINES_LOCKED := "locked"  ## required_flag is not met yet
const LINES_DONE := "done"  ## the hotspot's sets_flag was already set (repeat visits)

## Keys of "fallback_lines" in combinations.json.
const FALLBACK_ITEM_WITH_ITEM := "item_with_item"
const FALLBACK_ITEM_ON_HOTSPOT := "item_on_hotspot"

static var _loaded: bool = false
static var _items: Dictionary = {}  # item_id -> {id, name, description, icon_path, chapter}
static var _item_order: Array[String] = []
static var _rooms: Dictionary = {}  # room_id -> {id, name, chapter, region, map_position, unlocked_at_start}
static var _room_order: Array[String] = []
static var _hotspots: Dictionary = {}  # hotspot_id -> {id, room_id, name, sfx, lines: {situation: beats}}
static var _combinations: Array[Dictionary] = []  # {id, items, result, consumes, beats, chapter}
static var _fallbacks: Dictionary = {}  # chapter -> {kind: beats}
static var _clues: Dictionary = {}  # clue_id -> {id, name, description, chapter}
static var _clue_order: Array[String] = []
static var _myths: Dictionary = {}  # myth_id -> {id, title, text, chapter}
static var _myth_order: Array[String] = []
static var _speakers: Dictionary = {}  # speaker_id -> {name, blip, blip_pitch}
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


## The item's icon, art/items/<icon>.png (a placeholder while it is missing).
static func get_item_icon(item_id: String) -> Texture2D:
	_ensure_loaded()
	var item: Dictionary = _items.get(item_id, {})
	return AssetLoader.load_texture(String(item.get("icon_path", ITEM_ICON_PATH % item_id)))


## The combination for two items (in either order), or {} if they don't combine.
## Keys: id, items, result, consumes (Array[String]), beats.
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
	_start_room = ""
	for chapter: String in CHAPTERS:
		_load_items(chapter)
		_load_rooms(chapter)
		_load_combinations(chapter)
		_load_clues(chapter)
		_load_myths(chapter)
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
			"description": _text(entry, "description", "", path),
		}
		_clue_order.append(clue_id)


static func _load_myths(chapter: String) -> void:
	var path := DATA_PATH % [chapter, "myths"]
	for entry: Dictionary in _records(DataLoader.load_optional_dictionary(path), "myths", path):
		var myth_id := String(entry["id"])
		if _myths.has(myth_id):
			_error("%s: myth '%s' is defined twice." % [path, myth_id])
			continue
		_myths[myth_id] = {
			"id": myth_id,
			"chapter": chapter,
			"title": _text(entry, "title", myth_id, path),
			"text": _text(entry, "text", "", path),
		}
		_myth_order.append(myth_id)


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


static func _error(message: String) -> void:
	push_error("GameData: " + message)
