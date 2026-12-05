class_name Subtitles
extends CanvasLayer
## Short spoken lines ("barks") shown one at a time over the speaker's head.
##
## Used for hotspot reactions, pickups, combinations and witty fallbacks.
## Full conversations will use DialogueBox and DialogueManager (planned).
## Runs on CanvasLayer 20 (dialogue and subtitles, CLAUDE.md section 3).
##
## - Itaios' lines are warm peach, Melo's are leaf green: equal size, equal
##   weight, never one above the other. Anyone else speaks over the hotspot.
## - Each line plays its voice file audio/voice/chN/<line_id>.ogg on the Voice
##   bus. A missing file plays AssetLoader's soft chirp and the text still shows.
## - A line moves on after a reading timer (or the voice, if longer), or when the
##   player skips it ([method skip_line]: a click in the room, Space or Enter).
##   It never waits only for the voice (CLAUDE.md section 7 rule 4).

## Emitted when a line appears.
signal line_started(line: Dictionary)
## Emitted when the last line of a beat has gone (also when stopped early).
signal finished()

const VOICE_BUS := &"Voice"
## Widest a line may be before it wraps, in base pixels.
const MAX_WIDTH := 190.0
## Keep lines this far from the screen edges.
const SCREEN_MARGIN := 4.0
## Gap between the top of the speaker's head and the text.
const HEAD_GAP := 3.0
## Reading time: EXTRA_SECONDS + SECONDS_PER_CHARACTER per character, at least
## MIN_SECONDS, times SaveManager.get_reading_time_scale() (longer on Slow text speed).
const SECONDS_PER_CHARACTER := 0.06
const EXTRA_SECONDS := 1.0
const MIN_SECONDS := 2.0
const SPEAKER_COLORS := {
	"itaios": Color("ffd2a1"),
	"melo": Color("d6f28a"),
}
const OTHER_SPEAKER_COLOR := Color("eef2ff")

var _queue: Array[Dictionary] = []
var _current: Dictionary = {}
var _speakers: Dictionary = {}  # speaker id -> Node2D
var _anchor: Node2D
var _on_finished: Callable = Callable()
var _time_left: float = 0.0
var _voice: AudioStreamPlayer

@onready var _label: Label = $Line


func _ready() -> void:
	_label.visible = false
	GameFonts.register(_label)  # Settings > Readable font
	_voice = AudioStreamPlayer.new()
	_voice.name = "Voice"
	_voice.bus = VOICE_BUS
	add_child(_voice)


func _process(delta: float) -> void:
	if _current.is_empty() or SettingsMenu.is_any_open():
		return  # a line waits behind the Settings menu (Stage 6)
	_time_left -= delta
	if _time_left <= 0.0:
		_next_line()
	else:
		_place_label()


## Plays [param beat] (a list of {line_id, speaker, text}) line by line.
## [param speakers] maps speaker IDs to nodes ("itaios", "melo"); any other
## speaker appears over [param anchor]. Anything already playing is stopped first.
## [param on_finished] runs after the last line, or when the lines are stopped.
func play(beat: Array, speakers: Dictionary, anchor: Node2D = null, on_finished: Callable = Callable()) -> void:
	stop()
	_queue.clear()
	for line: Variant in beat:
		if typeof(line) == TYPE_DICTIONARY:
			_queue.append(line)
	_speakers = speakers
	_anchor = anchor
	_on_finished = on_finished
	_next_line()


## Moves on to the next line now.
func skip_line() -> void:
	if is_playing():
		_next_line()


## Ends the lines early. The on_finished callback still runs (if its object still exists).
func stop() -> void:
	if not is_playing():
		return
	_queue.clear()
	_end()


## True while a line is on screen.
func is_playing() -> bool:
	return not _current.is_empty()


## The line on screen ({} if none).
func get_current_line() -> Dictionary:
	return _current


func _next_line() -> void:
	if _queue.is_empty():
		_end()
		return
	_current = _queue.pop_front()
	# A plain Label: the [greek=meaning] tag becomes "word (meaning)" and other tags go (Stage 7).
	var text := TextFormat.to_plain(String(_current.get("text", "")))
	var speaker := String(_current.get("speaker", ""))
	_label.text = text
	_label.label_settings.font_color = SPEAKER_COLORS.get(speaker, OTHER_SPEAKER_COLOR)
	_fit_label(text)
	_label.visible = true
	_time_left = maxf(MIN_SECONDS, EXTRA_SECONDS + SECONDS_PER_CHARACTER * text.length()) * SaveManager.get_reading_time_scale()
	_play_voice(String(_current.get("line_id", "")))
	_place_label()
	line_started.emit(_current)


func _end() -> void:
	_current = {}
	_label.visible = false
	_voice.stop()
	var callback := _on_finished
	_on_finished = Callable()
	_speakers = {}
	_anchor = null
	if callback.is_valid():
		callback.call()
	finished.emit()


func _play_voice(line_id: String) -> void:
	var path := GameData.get_voice_path(line_id)
	if path.is_empty():
		return
	var has_voice := AssetLoader.has_audio(path)
	_voice.stream = AssetLoader.load_audio(path, AssetLoader.AudioKind.VOICE)
	_voice.play()
	if has_voice:
		_time_left = maxf(_time_left, _voice.stream.get_length() + 0.3)


## Sizes the label: one line if it fits, otherwise wrapped at MAX_WIDTH.
func _fit_label(text: String) -> void:
	var font := _label.get_theme_font("font")
	var font_size := _label.label_settings.font_size
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var outline := float(_label.label_settings.outline_size)
	if width + outline <= MAX_WIDTH:
		_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		_label.custom_minimum_size = Vector2.ZERO
	else:
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label.custom_minimum_size = Vector2(MAX_WIDTH, 0.0)
	# Measure at the wrap width: a wrapped Label works out its height from its
	# current width, and Control caches the result, so drop the stale cache.
	_label.size = Vector2(MAX_WIDTH, _label.size.y)
	_label.update_minimum_size()
	_label.reset_size()


func _place_label() -> void:
	var screen := get_viewport().get_visible_rect().size
	var size := _label.size
	var head := _speaker_head_on_screen()
	var position := head - Vector2(size.x * 0.5, size.y + HEAD_GAP)
	position.x = clampf(position.x, SCREEN_MARGIN, maxf(SCREEN_MARGIN, screen.x - size.x - SCREEN_MARGIN))
	position.y = clampf(position.y, SCREEN_MARGIN, maxf(SCREEN_MARGIN, screen.y - size.y - SCREEN_MARGIN))
	_label.position = position.round()


## Where the speaker's head is on screen (base 480x270 coordinates).
func _speaker_head_on_screen() -> Vector2:
	var speaker := String(_current.get("speaker", ""))
	var node: Node2D = null
	var candidate: Variant = _speakers.get(speaker)
	if is_instance_valid(candidate) and candidate is Node2D:
		node = candidate
	elif is_instance_valid(_anchor):
		node = _anchor
	var screen := get_viewport().get_visible_rect().size
	if node == null:
		return Vector2(screen.x * 0.5, screen.y * 0.8)
	var head := node.global_position
	if node.has_method("get_head_position"):
		head = node.call("get_head_position")
	return node.get_viewport().get_canvas_transform() * head
