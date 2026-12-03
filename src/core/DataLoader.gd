class_name DataLoader
extends RefCounted
## Zero-crash JSON loading for files in data/ (CLAUDE.md section 7, rule 6).
##
## A missing or malformed file logs one red error and returns a safe empty
## default. It never returns null and never crashes.
## The full data layer (schemas, cross-references, validation) is planned for
## the data stage. GameData builds Stage 2's content lookups on top of this.
##
## JSON files are not imported resources, so FileAccess is correct here
## (unlike art and audio, which must use ResourceLoader.exists()).
## Export presets must include "*.json" or the data will not ship (CLAUDE.md section 12).

static var _reported: Dictionary = {}  # path -> true, so each broken file is reported once


## Returns the top-level JSON object in [param path], or {} if the file is
## missing, unreadable, malformed, or not a JSON object.
static func load_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		_report(path, "file not found")
		return {}
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		_report(path, "file is empty or unreadable (%s)" % error_string(FileAccess.get_open_error()))
		return {}
	var json := JSON.new()
	if json.parse(text) != OK:
		_report(path, "line %d: %s" % [json.get_error_line() + 1, json.get_error_message()])  # Godot counts lines from 0
		return {}
	if typeof(json.data) != TYPE_DICTIONARY:
		_report(path, "the top level must be a JSON object { ... }")
		return {}
	var data: Dictionary = json.data
	return data


## Like [method load_dictionary], but a file that does not exist is not an
## error: it quietly returns {}. Use it for files that are allowed to be absent,
## such as a chapter whose content has not been written yet.
## A file that exists but is broken still logs one red error.
static func load_optional_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	return load_dictionary(path)


static func _report(path: String, reason: String) -> void:
	if _reported.has(path):
		return
	_reported[path] = true
	push_error("DataLoader: cannot use '%s' (%s). Using empty defaults instead." % [path, reason])
