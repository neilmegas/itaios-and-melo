class_name RemarkStrip
extends PanelContainer
## A parchment strip that shows Itaios's and Melo's remarks one line at a time,
## with the speaker's name in their colour: "Melo: That fits!". Each line stays
## for as long as a subtitle would (Subtitles timing) or as long as its voice
## clip, then the next one follows. Used by mini-games (Stage 5).
##
## Built in code, so any overlay can add one:
## [codeblock]
## var strip := RemarkStrip.new()
## add_child(strip)
## strip.play_beat(beat)
## [/codeblock]
## Voice: audio/voice/chN/<line_id>.ogg on the Voice bus, through AssetLoader. A
## missing clip plays the soft chirp and the text still shows (CLAUDE.md
## section 7, rule 4).

## Emitted after the last line of a beat (not when [method stop] is called).
signal beat_finished

## Speaker name colours on parchment: equal weight for both partners.
const SPEAKER_COLORS := {
	"itaios": Color("7e3519"),
	"melo": Color("4f6a26"),
}
const OTHER_SPEAKER_COLOR := Color("2a1a12")
## The storyteller's speaker ID (flashbacks): no name, the text in soft italics.
const NARRATOR := "narrator"
const NARRATOR_COLOR := Color("5a3a24")
const FONT_SIZE := 9
const VOICE_BUS := &"Voice"

var _queue: Array[Dictionary] = []
var _current_line: Dictionary = {}
var _line_left: float = 0.0
var _text: RichTextLabel
var _voice: AudioStreamPlayer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", PixelUI.make_box(PixelUI.PARCHMENT, PixelUI.INK, Vector4i(6, 3, 6, 3)))
	_text = RichTextLabel.new()
	_text.name = "Text"
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for font_name: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
		_text.add_theme_font_size_override(font_name, FONT_SIZE)
	_text.add_theme_color_override("default_color", PixelUI.INK)
	add_child(_text)
	GameFonts.register(_text)  # Settings > Readable font
	_voice = AudioStreamPlayer.new()
	_voice.name = "Voice"
	_voice.bus = VOICE_BUS
	add_child(_voice)
	visible = false


func _process(delta: float) -> void:
	if _current_line.is_empty():
		return
	_line_left -= delta
	if _line_left <= 0.0:
		_next_line()


## Plays [param beat] (a list of lines {line_id, speaker, text}), replacing any
## lines still showing.
func play_beat(beat: Array) -> void:
	stop()
	for line: Variant in beat:
		if typeof(line) == TYPE_DICTIONARY:
			_queue.append(line)
	if _queue.is_empty():
		beat_finished.emit()
		return
	_next_line()


## Moves on to the next line (a click or Space).
func skip_line() -> void:
	if not _current_line.is_empty():
		_next_line()


## Hides the strip and forgets the lines still waiting.
func stop() -> void:
	_queue.clear()
	_current_line = {}
	visible = false
	if _voice != null:
		_voice.stop()


## True while a line is showing.
func is_playing() -> bool:
	return not _current_line.is_empty()


## The line on screen ({} if none): {line_id, speaker, text}.
func get_current_line() -> Dictionary:
	return _current_line


## Formats [param line] as "[b]Name:[/b] text" in the speaker's colour (BBCode),
## the same way everywhere remarks are shown on parchment. The narrator has no
## name: their text is in italics.
static func format_line(line: Dictionary) -> String:
	var speaker := String(line.get("speaker", ""))
	if speaker == NARRATOR:
		return "[color=#%s][i]%s[/i][/color]" % [
			NARRATOR_COLOR.to_html(false), TextFormat.to_bbcode(String(line.get("text", ""))),
		]
	var color: Color = SPEAKER_COLORS.get(speaker, OTHER_SPEAKER_COLOR)
	return "[color=#%s][b]%s:[/b][/color] %s" % [
		color.to_html(false), GameData.get_speaker_name(speaker), TextFormat.to_bbcode(String(line.get("text", ""))),
	]


func _next_line() -> void:
	if _queue.is_empty():
		stop()
		beat_finished.emit()
		return
	_current_line = _queue.pop_front()
	_text.text = format_line(_current_line)
	visible = true
	var text := String(_current_line.get("text", ""))
	_line_left = maxf(Subtitles.MIN_SECONDS, Subtitles.EXTRA_SECONDS + Subtitles.SECONDS_PER_CHARACTER * text.length()) \
		* SaveManager.get_reading_time_scale()
	var path := GameData.get_voice_path(String(_current_line.get("line_id", "")))
	if not path.is_empty():
		_voice.stream = AssetLoader.load_audio(path, AssetLoader.AudioKind.VOICE)
		_voice.play()
		var length := _voice.stream.get_length()
		if length > 0.0:
			_line_left = maxf(_line_left, length + 0.3)
