class_name DataLoader
extends RefCounted
## Zero-crash JSON loading for everything in data/ (CLAUDE.md section 7, rule 6).
##
## A missing file logs a yellow warning; a malformed file logs a red error with
## the line number. Either way the caller gets its fallback value and the game
## keeps running.

static var _cache: Dictionary = {}


## Returns the parsed JSON at [param path] (cached), or [param fallback].
static func load_json(path: String, fallback: Variant = null) -> Variant:
	if _cache.has(path):
		return _cache[path]
	if not FileAccess.file_exists(path):
		push_warning("DataLoader: missing data file '%s' - using defaults." % path)
		return fallback
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string(path))
	if error != OK:
		push_error("DataLoader: %s line %d: %s - using defaults." % [path, json.get_error_line(), json.get_error_message()])
		return fallback
	_cache[path] = json.data
	return json.data


## Reads data[section][key] as text, or returns [param fallback] if anything is missing.
static func get_text(path: String, section: String, key: String, fallback: String) -> String:
	var data: Variant = load_json(path, {})
	if data is Dictionary:
		var group: Variant = data.get(section)
		if group is Dictionary and group.get(key) is String:
			return group[key]
	return fallback


static func clear_cache() -> void:
	_cache.clear()
