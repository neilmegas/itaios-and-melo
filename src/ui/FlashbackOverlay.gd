class_name FlashbackOverlay
extends CanvasLayer
## A storybook flashback: a few illustrated panels, each with caption lines
## that Itaios and Melo say in turn. Used for the partners' origin memory in
## Chapter 1 and for later chapters' memories. Runs on CanvasLayer 30
## (overlays, CLAUDE.md section 3), in the persistent GameUI.
##
## Driven by data/chN/flashbacks.json (GameData). Panel pictures are
## art/backgrounds/fb_<flashback_id>_<panel number>.png (320x180, drawn at that
## size), loaded through AssetLoader: while one is missing, its labelled
## placeholder shows, and the captions still play (CLAUDE.md section 7).
##
## - Captions type out letter by letter. A left click, Space, Enter or gamepad A
##   finishes the line, then goes to the next one; after a panel's last line the
##   page turns to the next panel.
## - Esc (or the Skip button) jumps to the end. Watching to the end, or
##   skipping, sets the flashback's flag and unlocks its myth entry.
## - Closing it any other way (a room change, the console) does not count as
##   watched.

## Emitted when the flashback opens.
signal opened
## Emitted when it closes, for any reason.
signal closed
## Emitted when it was watched to the end or skipped (its flag is now set).
signal finished(flashback_id: String)

const TEXT_PATH := "res://data/ui/flashback.json"
const TEXT_KEYS: PackedStringArray = ["title", "help", "skip_button"]
## The size panel art is drawn at (no scaling).
const PANEL_SIZE := Vector2i(320, 180)
const ACTION_ADVANCE := &"advance_dialogue"
const ACTION_SKIP := &"pause_menu"
## Typing speed at the Normal text speed; Settings > Text speed scales it.
const CHARACTERS_PER_SECOND := 40.0
const FONT_SIZE := 9
const SMALL_FONT_SIZE := 8
const TITLE_FONT_SIZE := 11
const FADE_SECONDS := 0.22
const DOT_SIZE := 5
const DOT_GAP := 4
const VOICE_BUS := &"Voice"

var _ui_text: Dictionary = {}
var _flashback_id: String = ""
var _flashback: Dictionary = {}
var _panel_index: int = 0
var _line_index: int = 0
var _typed: float = 0.0
var _typing: bool = false
var _turning: bool = false
var _arrow_time: float = 0.0
var _arrow_rest_y: float = 0.0
var _fade: Tween
var _voice: AudioStreamPlayer

@onready var _backdrop: ColorRect = %Backdrop
@onready var _title: Label = %Title
@onready var _help: Label = %Help
@onready var _frame: TextureRect = %PanelFrame
@onready var _picture: TextureRect = %Picture
@onready var _dots: Control = %Dots
@onready var _caption: PanelContainer = %Caption
@onready var _caption_text: RichTextLabel = %CaptionText
@onready var _arrow: TextureRect = %NextArrow
@onready var _skip_button: Button = %SkipButton


func _ready() -> void:
	_load_ui_text()
	_frame.texture = PixelUI.make_portrait_frame(PANEL_SIZE)
	_title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	_title.add_theme_color_override("font_color", PixelUI.GOLD)
	_help.text = _ui_text["help"]
	_help.add_theme_font_size_override("font_size", SMALL_FONT_SIZE)
	_help.add_theme_color_override("font_color", PixelUI.PARCHMENT_SHADE)
	_caption.add_theme_stylebox_override("panel", PixelUI.make_box(PixelUI.PARCHMENT, PixelUI.INK, Vector4i(7, 4, 7, 4)))
	for font_name: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
		_caption_text.add_theme_font_size_override(font_name, FONT_SIZE)
	_caption_text.add_theme_color_override("default_color", PixelUI.INK)
	GameFonts.register(_caption_text)  # Settings > Readable font
	_arrow.texture = PixelUI.make_next_arrow()
	_arrow_rest_y = _arrow.position.y
	_skip_button.text = _ui_text["skip_button"]
	PixelUI.style_text_button(_skip_button, SMALL_FONT_SIZE, true)
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.pressed.connect(skip)
	_backdrop.gui_input.connect(_on_backdrop_gui_input)
	_dots.draw.connect(_draw_dots)
	_voice = AudioStreamPlayer.new()
	_voice.name = "Voice"
	_voice.bus = VOICE_BUS
	add_child(_voice)
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	if _typing:
		_typed += delta * CHARACTERS_PER_SECOND * SaveManager.get_text_speed_scale()
		var total := _caption_text.get_total_character_count()
		_caption_text.visible_characters = mini(floori(_typed), total)
		if _typed >= float(total):
			_finish_typing()
	_arrow.visible = not _typing and not _turning
	if _arrow.visible:
		_arrow_time += delta
		_arrow.position.y = _arrow_rest_y + float(floori(_arrow_time * 3.0) % 2)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(ACTION_SKIP):
		get_viewport().set_input_as_handled()
		skip()
	elif event.is_action_pressed(ACTION_ADVANCE):
		get_viewport().set_input_as_handled()
		var key := event as InputEventKey
		if not (key != null and key.alt_pressed):
			advance()


# --- Public API -----------------------------------------------------------------

## Opens the flashback [param flashback_id] (from data/chN/flashbacks.json) on
## its first panel. Returns false, with a red error, if there is no such flashback.
func open_flashback(flashback_id: String) -> bool:
	if not GameData.has_flashback(flashback_id):
		push_error("FlashbackOverlay: no flashback '%s' in any data/chN/flashbacks.json." % flashback_id)
		return false
	_flashback_id = flashback_id
	_flashback = GameData.get_flashback(flashback_id)
	var title := TextFormat.to_plain(String(_flashback.get("title", "")))
	_title.text = String(_ui_text["title"]).format({"title": title}) if not title.is_empty() else ""
	visible = true
	AudioManager.play_ui(AudioManager.SOUND_FLASHBACK)
	print("[Flashback] Opened '%s'." % flashback_id)
	_show_panel(0)
	opened.emit()
	return true


## Finishes the typing line, or goes to the next line (or panel, or the end).
func advance() -> void:
	if not visible or _turning:
		return
	if _typing:
		_finish_typing()
		return
	var lines: Array = _current_panel().get("lines", [])
	if _line_index + 1 < lines.size():
		_show_line(_line_index + 1)
	elif _panel_index + 1 < get_panel_count():
		_turn_page(_panel_index + 1)
	else:
		_finish()


## Jumps to the end: the flashback counts as watched.
func skip() -> void:
	if visible:
		_finish()


## Closes without marking the flashback as watched (a room change, a reset).
func close() -> void:
	if not visible:
		return
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_turning = false
	_typing = false
	_voice.stop()
	visible = false
	closed.emit()


## True while a flashback is on screen.
func is_open() -> bool:
	return visible


## The flashback on screen ("" if closed).
func get_flashback_id() -> String:
	return _flashback_id if visible else ""


## How many panels the open flashback has.
func get_panel_count() -> int:
	return (_flashback.get("panels", []) as Array).size()


## The panel on screen, counting from 0.
func get_panel_index() -> int:
	return _panel_index


## The caption line on screen: {line_id, speaker, text}.
func get_current_line() -> Dictionary:
	var lines: Array = _current_panel().get("lines", [])
	return lines[_line_index] if _line_index < lines.size() else {}


## True while the caption is still typing.
func is_typing() -> bool:
	return _typing


# --- Panels and captions --------------------------------------------------------

func _current_panel() -> Dictionary:
	var panels: Array = _flashback.get("panels", [])
	return panels[_panel_index] if _panel_index < panels.size() else {}


func _show_panel(index: int) -> void:
	_panel_index = index
	var path := String(_current_panel().get("image_path", ""))
	_picture.texture = AssetLoader.load_texture(path, PANEL_SIZE)
	var picture_size := _picture.texture.get_size()
	# Centred in the panel area, whole pixels, never scaled.
	_picture.size = picture_size
	_picture.position = (Vector2(_frame.position) + Vector2(2, 2) + ((Vector2(PANEL_SIZE) - picture_size) * 0.5)).round()
	_dots.queue_redraw()
	_show_line(0)


func _turn_page(index: int) -> void:
	_turning = true
	_voice.stop()
	AudioManager.play_ui(AudioManager.SOUND_PAGE_TURN)
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_picture, "modulate:a", 0.0, FADE_SECONDS)
	_fade.tween_callback(_on_page_turned.bind(index))
	_fade.tween_property(_picture, "modulate:a", 1.0, FADE_SECONDS)


func _on_page_turned(index: int) -> void:
	_show_panel(index)
	_turning = false


func _show_line(index: int) -> void:
	_line_index = index
	var line := get_current_line()
	_caption_text.text = RemarkStrip.format_line(line)
	_caption_text.visible_characters = 0
	_typed = 0.0
	_typing = true
	_arrow_time = 0.0
	_play_voice(String(line.get("line_id", "")))
	if SaveManager.is_text_instant():
		_finish_typing()


func _finish_typing() -> void:
	_typing = false
	_caption_text.visible_characters = -1


func _finish() -> void:
	var flashback_id := _flashback_id
	var flag := String(_flashback.get("sets_flag", ""))
	var myth_id := String(_flashback.get("myth", ""))
	close()
	print("[Flashback] Finished '%s'." % flashback_id)
	if not flag.is_empty():
		GameState.set_flag(flag, true)
	if not myth_id.is_empty():
		var ui := SceneRouter.get_ui()
		if ui != null:
			ui.award_myth(myth_id)
		else:
			GameState.unlock_myth(myth_id)
	finished.emit(flashback_id)


## Plays the caption's voice file; a missing one plays AssetLoader's soft chirp,
## and the caption shows either way (CLAUDE.md section 7, rule 4).
func _play_voice(line_id: String) -> void:
	var path := GameData.get_voice_path(line_id)
	if path.is_empty():
		return
	_voice.stream = AssetLoader.load_audio(path, AssetLoader.AudioKind.VOICE)
	_voice.play()


## One dot per panel under the picture: gold for the panel on screen.
func _draw_dots() -> void:
	var count := get_panel_count()
	if count <= 1:
		return
	var width := count * DOT_SIZE + (count - 1) * DOT_GAP
	var left := floori(float(_dots.size.x - width) / 2.0)
	for i in count:
		var rect := Rect2(left + i * (DOT_SIZE + DOT_GAP), 0, DOT_SIZE, DOT_SIZE)
		_dots.draw_rect(rect, PixelUI.INK)
		_dots.draw_rect(rect.grow(-1), PixelUI.GOLD if i == _panel_index else PixelUI.PARCHMENT_SHADE)


# --- Input ----------------------------------------------------------------------

func _on_backdrop_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	_backdrop.accept_event()
	if click.button_index == MOUSE_BUTTON_LEFT:
		advance()


func _load_ui_text() -> void:
	var data := DataLoader.load_dictionary(TEXT_PATH)
	var missing := PackedStringArray()
	for key: String in TEXT_KEYS:
		var value: Variant = data.get(key)
		_ui_text[key] = value if typeof(value) == TYPE_STRING else ""
		if typeof(value) != TYPE_STRING:
			missing.append(key)
	if not data.is_empty() and not missing.is_empty():
		push_error("FlashbackOverlay: '%s' has no text for: %s." % [TEXT_PATH, ", ".join(missing)])
