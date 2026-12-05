class_name TextFormat
extends RefCounted
## Turns writer-friendly text from data/ into BBCode for RichTextLabel.
##
## All dialogue and Scroll text may use normal Godot BBCode ([b], [i], [color] ...)
## plus one house tag for Greek words, so they always look the same:
## - [code][greek]agora[/greek][/code] shows the word in Aegean-blue italics.
## - [code][greek=marketplace]agora[/greek][/code] adds a soft translation after it:
##   "agora (marketplace)".
## Keeping the word and its meaning together in the tag also lets a future
## voice-script export read them out cleanly.

const GREEK_COLOR := Color("1b4f9c")
const GLOSS_COLOR := Color("8a6440")
const _GREEK_PATTERN := "\\[greek(?:=([^\\]]*))?\\](.*?)\\[/greek\\]"
const _TAG_PATTERN := "\\[[^\\]]*\\]"

static var _greek_regex: RegEx
static var _tag_regex: RegEx


## Returns [param text] with house tags expanded into plain BBCode.
static func to_bbcode(text: String) -> String:
	if not text.contains("[greek"):
		return text
	var result := ""
	var cursor := 0
	for found: RegExMatch in _greek().search_all(text):
		result += text.substr(cursor, found.get_start() - cursor)
		result += "[color=#%s][i]%s[/i][/color]" % [GREEK_COLOR.to_html(false), found.get_string(2)]
		var meaning := found.get_string(1).strip_edges()
		if not meaning.is_empty():
			result += " [color=#%s](%s)[/color]" % [GLOSS_COLOR.to_html(false), meaning]
		cursor = found.get_end()
	return result + text.substr(cursor)


## Returns [param text] as plain text with no tags, for places that cannot show
## BBCode (buttons, logs, a future voice script): "[greek=marketplace]agora[/greek]"
## becomes "agora (marketplace)".
static func to_plain(text: String) -> String:
	if not text.contains("["):
		return text
	var result := ""
	var cursor := 0
	for found: RegExMatch in _greek().search_all(text):
		result += text.substr(cursor, found.get_start() - cursor) + found.get_string(2)
		var meaning := found.get_string(1).strip_edges()
		if not meaning.is_empty():
			result += " (%s)" % meaning
		cursor = found.get_end()
	result += text.substr(cursor)
	if _tag_regex == null:
		_tag_regex = RegEx.create_from_string(_TAG_PATTERN)
	return _tag_regex.sub(result, "", true)


static func _greek() -> RegEx:
	if _greek_regex == null:
		_greek_regex = RegEx.create_from_string(_GREEK_PATTERN)
	return _greek_regex
