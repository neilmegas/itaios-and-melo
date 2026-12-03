class_name ContentDB
extends RefCounted
## Read-only lookups for game content that many systems share: speakers
## (name plates and text-blip voices), clues and myth entries.
##
## Files (all optional per chapter; a chapter without the file is skipped quietly):
## - data/ui/speakers.json  : { "<speaker_id>": { "name", "blip", "blip_pitch" } }
## - data/chN/clues.json    : { "<clue_id>": { "name", "description" } }
## - data/chN/myths.json    : { "<myth_id>": { "title", "text" } }
## - data/chN/dialogue/<conversation_id>.json (found by [method find_conversation_path])
##
## Everything loads lazily on first use through DataLoader, so a missing or
## broken file logs a red error and falls back to empty data (CLAUDE.md section 7).
## Unknown IDs return {} and log one red error per ID.

const CHAPTERS: PackedStringArray = ["ch1", "ch2", "ch3", "ch4", "ch5"]
const SPEAKERS_PATH := "res://data/ui/speakers.json"
const CLUES_PATH := "res://data/%s/clues.json"
const MYTHS_PATH := "res://data/%s/myths.json"
const DIALOGUE_PATH := "res://data/%s/dialogue/%s.json"

const _SPEAKER_KEYS := {"name": TYPE_STRING, "blip": TYPE_STRING, "blip_pitch": TYPE_FLOAT}
const _CLUE_KEYS := {"name": TYPE_STRING, "description": TYPE_STRING}
const _MYTH_KEYS := {"title": TYPE_STRING, "text": TYPE_STRING}

static var _loaded: bool = false
static var _speakers: Dictionary = {}
static var _clues: Dictionary = {}
static var _myths: Dictionary = {}
static var _reported: Dictionary = {}  # "kind:id" -> true


## The speaker entry for [param speaker_id]: {"name", "blip", "blip_pitch"}, or {}.
static func get_speaker(speaker_id: String) -> Dictionary:
	return _get_entry(_speakers, "speaker", speaker_id)


## The clue entry for [param clue_id]: {"name", "description"}, or {}.
static func get_clue(clue_id: String) -> Dictionary:
	return _get_entry(_clues, "clue", clue_id)


## The myth entry for [param myth_id]: {"title", "text"}, or {}.
static func get_myth(myth_id: String) -> Dictionary:
	return _get_entry(_myths, "myth entry", myth_id)


## True if [param speaker_id] is in data/ui/speakers.json.
static func has_speaker(speaker_id: String) -> bool:
	_ensure_loaded()
	return _speakers.has(speaker_id)


## True if any chapter's clues.json defines [param clue_id].
static func has_clue(clue_id: String) -> bool:
	_ensure_loaded()
	return _clues.has(clue_id)


## True if any chapter's myths.json defines [param myth_id].
static func has_myth(myth_id: String) -> bool:
	_ensure_loaded()
	return _myths.has(myth_id)


## The file for [param conversation_id] (data/chN/dialogue/<id>.json), or "" if
## there is none. IDs that start with "chN_" are looked for in that chapter first.
static func find_conversation_path(conversation_id: String) -> String:
	if conversation_id.is_empty():
		return ""
	var chapters := Array(CHAPTERS)
	var prefix := conversation_id.get_slice("_", 0)
	if chapters.has(prefix):
		chapters.erase(prefix)
		chapters.push_front(prefix)
	for chapter: String in chapters:
		var path := DIALOGUE_PATH % [chapter, conversation_id]
		if FileAccess.file_exists(path):
			return path
	return ""


## Forgets everything loaded so far (for tools and tests).
static func reload() -> void:
	_loaded = false
	_speakers.clear()
	_clues.clear()
	_myths.clear()
	_reported.clear()


# --- Internals ------------------------------------------------------------------

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_merge(_speakers, DataLoader.load_dictionary(SPEAKERS_PATH), SPEAKERS_PATH, _SPEAKER_KEYS)
	for chapter: String in CHAPTERS:
		var clues_path := CLUES_PATH % chapter
		if FileAccess.file_exists(clues_path):
			_merge(_clues, DataLoader.load_dictionary(clues_path), clues_path, _CLUE_KEYS)
		var myths_path := MYTHS_PATH % chapter
		if FileAccess.file_exists(myths_path):
			_merge(_myths, DataLoader.load_dictionary(myths_path), myths_path, _MYTH_KEYS)


## Copies valid entries from [param source] into [param target]. An entry must be
## an object, and each key in [param schema] it has must be the right type.
static func _merge(target: Dictionary, source: Dictionary, path: String, schema: Dictionary) -> void:
	for id: Variant in source:
		var entry: Variant = source[id]
		if typeof(entry) != TYPE_DICTIONARY:
			push_error("ContentDB: '%s' entry '%s' must be an object { ... }. Skipped." % [path, id])
			continue
		var clean := {}
		for key: Variant in entry:
			var value: Variant = (entry as Dictionary)[key]
			if not schema.has(key):
				push_error("ContentDB: '%s' entry '%s' has an unknown key '%s'." % [path, id, key])
			elif typeof(value) == schema[key] or (schema[key] == TYPE_FLOAT and typeof(value) == TYPE_INT):
				clean[key] = value
			else:
				push_error("ContentDB: '%s' entry '%s': '%s' has the wrong type." % [path, id, key])
		if target.has(id):
			push_error("ContentDB: '%s' repeats the ID '%s' (IDs must be unique across chapters)." % [path, id])
		target[String(id)] = clean


static func _get_entry(table: Dictionary, kind: String, id: String) -> Dictionary:
	_ensure_loaded()
	if table.has(id):
		var entry: Dictionary = table[id]
		return entry
	var key := "%s:%s" % [kind, id]
	if not id.is_empty() and not _reported.has(key):
		_reported[key] = true
		push_error("ContentDB: unknown %s ID '%s'." % [kind, id])
	return {}
