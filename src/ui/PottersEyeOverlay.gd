class_name PottersEyeOverlay
extends CanvasLayer
## Potter's Eye: a close-up of an artifact to search for hidden details.
## Runs on CanvasLayer 30 (overlays, CLAUDE.md section 3), in the persistent GameUI.
##
## Driven by data/chN/inspections.json (GameData). On the left, the picture
## (art/backgrounds/insp_<id>.png, 256x192); on the right, a checklist of the
## details to find. The SmartCursor becomes a glowing golden magnifying glass
## over the picture (GameUI asks [method is_mouse_over_picture]).
## Clicking inside a detail's hidden circle (x, y and radius are fractions of
## the picture) finds it: a sparkle, a gold check mark, a reaction from Itaios
## and Melo in the remark strip at the bottom, its clue in the Detective Scroll
## (and its myth and flag, if it has them). When the last detail is found, the
## inspection's own flag is set and its "complete" lines play.
##
## While the picture's art is missing, a blockout child of Blockouts named after
## the inspection is shown (a PixelBlockout), or the usual labelled checkerboard.
## Found details are kept in GameState, so reopening shows them checked.
## Close: the Close button, Esc, E or a right-click.

## Emitted when the overlay opens.
signal opened
## Emitted when the overlay closes.
signal closed
## Emitted when a detail is found for the first time.
signal detail_found(inspection_id: String, detail_id: String)

const TEXT_PATH := "res://data/ui/potters_eye.json"
const TEXT_KEYS: PackedStringArray = [
	"title", "checklist_title", "unknown_detail", "found_count", "help", "all_found", "close_button",
	"clue_added", "myth_added",
]
## The size of the picture area. Close-up art is drawn at this size (no scaling).
const PICTURE_SIZE := Vector2i(256, 192)
## Input actions (CLAUDE.md section 9).
const ACTION_CLOSE := &"pause_menu"
const ACTION_TOGGLE := &"potters_eye"
const ACTION_RIGHT_CLICK := &"examine"
const ACTION_ADVANCE := &"advance_dialogue"
const VOICE_BUS := &"Voice"
const FONT_SIZE := 8
const REMARK_FONT_SIZE := 9
const TITLE_FONT_SIZE := 11
const NOTE_SECONDS := 2.6
## Speaker name colours on parchment: equal weight for both partners.
const SPEAKER_COLORS := {
	"itaios": Color("7e3519"),
	"melo": Color("4f6a26"),
}
const OTHER_SPEAKER_COLOR := Color("2a1a12")
## A gold tick drawn on found details and in the checklist.
const CHECK_GLYPH := [
	"........y",
	".......yy",
	"y.....yy.",
	"yy...yy..",
	".yy.yy...",
	"..yyy....",
	"...y.....",
]
## An empty box for details still to find.
const BOX_GLYPH := [
	"ppppppp",
	"ppppppp",
	"ppppppp",
	"ppppppp",
	"ppppppp",
	"ppppppp",
	"ppppppp",
]
const RING_DOTS := 12
const RING_COLOR := Color(1.0, 0.85, 0.37, 0.9)

var _ui_text: Dictionary = {}
var _inspection_id: String = ""
var _inspection: Dictionary = {}
var _picture_rect: Rect2 = Rect2()  # where the picture is drawn, inside PictureArea
var _intro_counts: Dictionary = {}  # inspection_id -> times opened
var _detail_beat_counts: Dictionary = {}  # "inspection:detail" -> times its lines played
var _queue: Array[Dictionary] = []
var _current_line: Dictionary = {}
var _line_left: float = 0.0
var _note_queue: PackedStringArray = PackedStringArray()
var _note_left: float = 0.0
var _voice: AudioStreamPlayer
var _check_texture: Texture2D
var _box_texture: Texture2D

@onready var _backdrop: ColorRect = %Backdrop
@onready var _title: Label = %Title
@onready var _frame: TextureRect = %PictureFrame
@onready var _area: Control = %PictureArea
@onready var _picture: TextureRect = %Picture
@onready var _blockouts: Control = %Blockouts
@onready var _marks: Control = %Marks
@onready var _note: PanelContainer = %Note
@onready var _note_label: Label = $Backdrop/Note/Label
@onready var _checklist: TextureRect = %Checklist
@onready var _checklist_title: Label = %ChecklistTitle
@onready var _detail_list: VBoxContainer = %DetailList
@onready var _count: Label = %Count
@onready var _help: Label = %Help
@onready var _close_button: Button = %CloseButton
@onready var _remark: PanelContainer = %Remark
@onready var _remark_text: RichTextLabel = %Text


func _ready() -> void:
	_load_ui_text()
	_frame.texture = PixelUI.make_portrait_frame(PICTURE_SIZE)
	_checklist.texture = PixelUI.make_panel(Vector2i(_checklist.size))
	_title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	_title.add_theme_color_override("font_color", PixelUI.GOLD)
	_checklist_title.text = _ui_text["checklist_title"]
	_checklist_title.add_theme_font_size_override("font_size", REMARK_FONT_SIZE)
	_checklist_title.add_theme_color_override("font_color", PixelUI.TERRACOTTA_DARK)
	for label: Label in [_count, _help]:
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		label.add_theme_color_override("font_color", PixelUI.INK)
	_help.text = _ui_text["help"]
	_close_button.text = _ui_text["close_button"]
	PixelUI.style_text_button(_close_button, FONT_SIZE, true)
	_close_button.pressed.connect(close)
	_close_button.focus_mode = Control.FOCUS_NONE
	_note.add_theme_stylebox_override("panel", PixelUI.make_box(PixelUI.PARCHMENT, PixelUI.INK, Vector4i(5, 1, 5, 1)))
	_note_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_note_label.add_theme_color_override("font_color", PixelUI.INK)
	_remark.add_theme_stylebox_override("panel", PixelUI.make_box(PixelUI.PARCHMENT, PixelUI.INK, Vector4i(6, 3, 6, 3)))
	for font_name: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
		_remark_text.add_theme_font_size_override(font_name, REMARK_FONT_SIZE)
	_remark_text.add_theme_color_override("default_color", PixelUI.INK)
	GameFonts.register(_remark_text)  # Settings > Readable font
	_check_texture = PixelGlyph.make_texture(CHECK_GLYPH)
	_box_texture = PixelGlyph.make_texture(BOX_GLYPH, {"p": PixelUI.PARCHMENT_LIGHT})
	_area.gui_input.connect(_on_picture_gui_input)
	_backdrop.gui_input.connect(_on_backdrop_gui_input)
	_marks.draw.connect(_draw_marks)
	_voice = AudioStreamPlayer.new()
	_voice.name = "Voice"
	_voice.bus = VOICE_BUS
	add_child(_voice)
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	if not _current_line.is_empty():
		_line_left -= delta
		if _line_left <= 0.0:
			_next_line()
	if _note.visible:
		_note_left -= delta
		if _note_left <= 0.0:
			_note.visible = false
			_show_next_note()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(ACTION_CLOSE) or event.is_action_pressed(ACTION_TOGGLE) or event.is_action_pressed(ACTION_RIGHT_CLICK):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed(ACTION_ADVANCE):
		get_viewport().set_input_as_handled()
		var key := event as InputEventKey
		if not (key != null and key.alt_pressed):
			skip_line()


# --- Public API -----------------------------------------------------------------

## Opens the close-up [param inspection_id] (from data/chN/inspections.json).
## Returns false, with a red error, if there is no such inspection.
func open_inspection(inspection_id: String) -> bool:
	if not GameData.has_inspection(inspection_id):
		push_error("PottersEyeOverlay: no inspection '%s' in any data/chN/inspections.json." % inspection_id)
		return false
	if visible:
		_stop_lines()
	_inspection_id = inspection_id
	_inspection = GameData.get_inspection(inspection_id)
	_title.text = String(_ui_text["title"]).format({"title": TextFormat.to_plain(String(_inspection.get("title", "")))})
	_setup_picture()
	_build_checklist()
	_note.visible = false
	_note_queue.clear()
	visible = true
	AudioManager.play_ui(AudioManager.SOUND_POTTERS_EYE)
	print("[Potter's Eye] Opened '%s'." % inspection_id)
	_play_beat(_next_intro_beat())
	opened.emit()
	return true


## Closes the close-up.
func close() -> void:
	if not visible:
		return
	_stop_lines()
	visible = false
	_note.visible = false
	_note_queue.clear()
	closed.emit()


## True while the close-up is on screen.
func is_open() -> bool:
	return visible


## The inspection on screen ("" if closed).
func get_inspection_id() -> String:
	return _inspection_id if visible else ""


## True while the mouse is over the picture (GameUI shows the magnifier there).
func is_mouse_over_picture() -> bool:
	return visible and Rect2(Vector2.ZERO, _area.size).has_point(_area.get_local_mouse_position())


## The checklist label of the found detail under the mouse, or "" (details not
## found yet never give themselves away).
func get_hover_label() -> String:
	if not is_mouse_over_picture():
		return ""
	var detail := detail_at(_area.get_local_mouse_position())
	if detail.is_empty() or not GameState.is_detail_found(_inspection_id, String(detail["id"])):
		return ""
	return TextFormat.to_plain(String(detail.get("label", "")))


## The detail whose circle contains [param picture_point] (PictureArea
## coordinates), or {}.
func detail_at(picture_point: Vector2) -> Dictionary:
	for detail: Dictionary in _inspection.get("details", []):
		if picture_point.distance_to(get_detail_center(detail)) <= get_detail_radius(detail):
			return detail
	return {}


## Where [param detail]'s circle is centred, in PictureArea coordinates.
func get_detail_center(detail: Dictionary) -> Vector2:
	var center: Vector2 = detail.get("center", Vector2(0.5, 0.5))
	return (_picture_rect.position + center * _picture_rect.size).round()


## [param detail]'s circle radius in pixels (a fraction of the picture's width).
func get_detail_radius(detail: Dictionary) -> float:
	return float(detail.get("radius", 0.05)) * _picture_rect.size.x


## Clicks the picture at [param picture_point] (PictureArea coordinates), as
## the mouse does: finds a detail there, replays a found one's lines, or skips
## the current line.
func click_picture(picture_point: Vector2) -> void:
	var detail := detail_at(picture_point)
	if detail.is_empty():
		skip_line()
		return
	var detail_id := String(detail["id"])
	if GameState.is_detail_found(_inspection_id, detail_id):
		_play_detail_lines(detail)
	else:
		_find_detail(detail)


## Moves the remark strip on to the next line.
func skip_line() -> void:
	if not _current_line.is_empty():
		_next_line()


## True while a remark line is on screen.
func is_playing() -> bool:
	return not _current_line.is_empty()


## The remark on screen ({} if none): {line_id, speaker, text}.
func get_current_line() -> Dictionary:
	return _current_line


## How many of this inspection's details have been found.
func get_found_count() -> int:
	var found := 0
	for detail: Dictionary in _inspection.get("details", []):
		if GameState.is_detail_found(_inspection_id, String(detail["id"])):
			found += 1
	return found


## The note on screen ("" if none), for example "New clue in the Scroll: ...".
func get_note_text() -> String:
	return _note_label.text if _note.visible else ""


# --- Finding details ------------------------------------------------------------

func _find_detail(detail: Dictionary) -> void:
	var detail_id := String(detail["id"])
	if not GameState.mark_detail_found(_inspection_id, detail_id):
		return
	print("[Potter's Eye] Found '%s' in '%s'." % [detail_id, _inspection_id])
	var at := get_detail_center(detail)
	SparkleBurst.spawn(_area, at, SparkleBurst.GOLD, 12, 20.0)
	AudioManager.play_ui(AudioManager.SOUND_SPARKLE)
	var clue_id := String(detail.get("clue", ""))
	if GameState.add_clue(clue_id):
		AudioManager.play_ui(AudioManager.SOUND_CLUE_ADDED)
		_queue_note(String(_ui_text["clue_added"]).format({"name": TextFormat.to_plain(GameData.get_clue_name(clue_id))}))
	var myth_id := String(detail.get("myth", ""))
	if GameState.unlock_myth(myth_id):
		_queue_note(String(_ui_text["myth_added"]).format({"title": TextFormat.to_plain(GameData.get_myth_title(myth_id))}))
	var flag := String(detail.get("sets_flag", ""))
	if not flag.is_empty():
		GameState.set_flag(flag, true)
	_build_checklist()
	_marks.queue_redraw()
	detail_found.emit(_inspection_id, detail_id)

	var beat := _next_detail_beat(detail)
	if get_found_count() >= (_inspection.get("details", []) as Array).size():
		var complete_flag := String(_inspection.get("sets_flag", ""))
		if not complete_flag.is_empty():
			GameState.set_flag(complete_flag, true)
		AchievementManager.record(AchievementManager.STAT_INSPECTIONS_COMPLETED, _inspection_id)
		SaveManager.notify_puzzle_solved("inspection " + _inspection_id)
		var complete: Array = _inspection.get("complete", [])
		if not complete.is_empty():
			beat = beat.duplicate()
			beat.append_array(complete[0])
	_play_beat(beat)


func _play_detail_lines(detail: Dictionary) -> void:
	_play_beat(_next_detail_beat(detail))


func _next_detail_beat(detail: Dictionary) -> Array:
	var beats: Array = detail.get("beats", [])
	if beats.is_empty():
		return []
	var key := "%s:%s" % [_inspection_id, detail["id"]]
	var index: int = _detail_beat_counts.get(key, 0)
	_detail_beat_counts[key] = index + 1
	return beats[index % beats.size()]


## The first opening plays the first intro beat; later visits cycle through the rest.
func _next_intro_beat() -> Array:
	var beats: Array = _inspection.get("intro", [])
	if beats.is_empty():
		return []
	var count: int = _intro_counts.get(_inspection_id, 0)
	_intro_counts[_inspection_id] = count + 1
	if count == 0 or beats.size() == 1:
		return beats[0]
	return beats[1 + (count - 1) % (beats.size() - 1)]


# --- Remarks --------------------------------------------------------------------

func _play_beat(beat: Array) -> void:
	_stop_lines()
	for line: Variant in beat:
		if typeof(line) == TYPE_DICTIONARY:
			_queue.append(line)
	_next_line()


func _next_line() -> void:
	if _queue.is_empty():
		_stop_lines()
		return
	_current_line = _queue.pop_front()
	var speaker := String(_current_line.get("speaker", ""))
	var color: Color = SPEAKER_COLORS.get(speaker, OTHER_SPEAKER_COLOR)
	var text := String(_current_line.get("text", ""))
	_remark_text.text = "[color=#%s][b]%s:[/b][/color] %s" % [
		color.to_html(false), GameData.get_speaker_name(speaker), TextFormat.to_bbcode(text),
	]
	_remark.visible = true
	_line_left = maxf(Subtitles.MIN_SECONDS, Subtitles.EXTRA_SECONDS + Subtitles.SECONDS_PER_CHARACTER * text.length()) \
		* SaveManager.get_reading_time_scale()
	_play_voice(String(_current_line.get("line_id", "")))


func _stop_lines() -> void:
	_queue.clear()
	_current_line = {}
	_remark.visible = false
	if _voice != null:
		_voice.stop()


## Plays the line's voice file; a missing one plays AssetLoader's soft chirp,
## and the text shows either way (CLAUDE.md section 7, rule 4).
func _play_voice(line_id: String) -> void:
	var path := GameData.get_voice_path(line_id)
	if path.is_empty():
		return
	_voice.stream = AssetLoader.load_audio(path, AssetLoader.AudioKind.VOICE)
	_voice.play()
	var length := _voice.stream.get_length()
	if length > 0.0:
		_line_left = maxf(_line_left, length + 0.3)


# --- Picture, checklist and notes -----------------------------------------------

func _setup_picture() -> void:
	var path := String(_inspection.get("image_path", ""))
	var has_art := AssetLoader.has_texture(path)
	var texture := AssetLoader.load_texture(path, PICTURE_SIZE)  # also records a missing file
	var blockout: PixelBlockout = null
	for child: Node in _blockouts.get_children():
		(child as CanvasItem).visible = false
		if child.name == _inspection_id and child is PixelBlockout:
			blockout = child as PixelBlockout
	var picture_size := Vector2(PICTURE_SIZE)
	if has_art:
		picture_size = texture.get_size()
	elif blockout != null:
		picture_size = Vector2(blockout.get_picture_size())
	var top_left := ((Vector2(PICTURE_SIZE) - picture_size) * 0.5).round()
	_picture_rect = Rect2(top_left, picture_size)
	_picture.visible = has_art or blockout == null
	_picture.texture = texture
	_picture.position = top_left
	_picture.size = picture_size
	if blockout != null and not has_art:
		blockout.position = top_left
		blockout.visible = true
	_marks.queue_redraw()


func _build_checklist() -> void:
	for child: Node in _detail_list.get_children():
		_detail_list.remove_child(child)
		child.queue_free()
	var details: Array = _inspection.get("details", [])
	for detail: Dictionary in details:
		var found := GameState.is_detail_found(_inspection_id, String(detail["id"]))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := TextureRect.new()
		box.texture = _check_texture if found else _box_texture
		box.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		box.custom_minimum_size = Vector2(11, 11)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(box)
		var label := Label.new()
		label.text = TextFormat.to_plain(String(detail.get("label", ""))) if found else String(_ui_text["unknown_detail"])
		label.add_theme_font_size_override("font_size", REMARK_FONT_SIZE)
		label.add_theme_color_override("font_color", PixelUI.INK if found else PixelUI.INK_FADED)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(label)
		_detail_list.add_child(row)
	var found_count := get_found_count()
	if found_count >= details.size() and not details.is_empty():
		_count.text = _ui_text["all_found"]
		_count.add_theme_color_override("font_color", PixelUI.OLIVE)
	else:
		_count.text = String(_ui_text["found_count"]).format({"found": found_count, "total": details.size()})
		_count.add_theme_color_override("font_color", PixelUI.INK)


## Gold ticks and a dotted ring on every found detail.
func _draw_marks() -> void:
	for detail: Dictionary in _inspection.get("details", []):
		if not GameState.is_detail_found(_inspection_id, String(detail["id"])):
			continue
		var center := get_detail_center(detail)
		var radius := maxf(get_detail_radius(detail), 6.0)
		for i in RING_DOTS:
			var dot := (center + Vector2.from_angle(TAU * float(i) / float(RING_DOTS)) * radius).round()
			_marks.draw_rect(Rect2(dot, Vector2.ONE), RING_COLOR)
		var tick_size := _check_texture.get_size()
		_marks.draw_texture(_check_texture, (center - tick_size * 0.5).round())


func _queue_note(text: String) -> void:
	_note_queue.append(text)
	if not _note.visible:
		_show_next_note()


func _show_next_note() -> void:
	if _note_queue.is_empty():
		return
	_note_label.text = _note_queue[0]
	_note_queue.remove_at(0)
	_note.size = Vector2.ZERO
	var note_size := _note.get_combined_minimum_size()
	_note.size = note_size
	_note.position = Vector2(
		roundf(_area.position.x + (_area.size.x - note_size.x) * 0.5),
		_area.position.y + 3.0
	)
	_note.visible = true
	_note_left = NOTE_SECONDS


# --- Input ----------------------------------------------------------------------

func _on_picture_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	_area.accept_event()
	if click.button_index == MOUSE_BUTTON_LEFT:
		click_picture(click.position)
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		close()


## Clicks outside the picture: left skips a line, right closes.
func _on_backdrop_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	_backdrop.accept_event()
	if click.button_index == MOUSE_BUTTON_LEFT:
		skip_line()
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		close()


func _load_ui_text() -> void:
	var data := DataLoader.load_dictionary(TEXT_PATH)
	var missing := PackedStringArray()
	for key: String in TEXT_KEYS:
		var value: Variant = data.get(key)
		_ui_text[key] = value if typeof(value) == TYPE_STRING else ""
		if typeof(value) != TYPE_STRING:
			missing.append(key)
	if not data.is_empty() and not missing.is_empty():
		push_error("PottersEyeOverlay: '%s' has no text for: %s." % [TEXT_PATH, ", ".join(missing)])
