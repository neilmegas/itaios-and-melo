class_name DialogueBox
extends CanvasLayer
## The on-screen dialogue box on CanvasLayer 20 (CLAUDE.md section 3).
##
## A warm parchment panel with a Greek-key border across the bottom of the screen,
## with two identical portrait frames (left and right, see PortraitFrame), clean
## typewriter text with soft character blips, conversation choices, and the
## "Clue" button for presenting a clue to a suspect.
##
## It only draws and reads input. DialogueManager decides what is said and when,
## and listens to this box's signals.
##
## Input while open:
## - Left click anywhere, Space, Enter or gamepad A: finish typing the line, or
##   go to the next line once it is fully shown. Enter is ignored while Alt is
##   held (Alt+Enter is fullscreen, CLAUDE.md section 9).
## - Choices: click one, or use the arrow keys / D-pad and Space, Enter or A.
##   The first press of Space/Enter/A only highlights the first choice, so
##   skipping through text never picks a choice by accident.
## - Clue button, or J / gamepad Back: present a clue (suspect conversations).

## The player wants the next line (the current one is fully shown).
signal advance_requested
## The player picked choice number [param index] (0 = the first shown).
signal choice_selected(index: int)
## The player pressed the Clue button.
signal present_clue_requested

enum State { CLOSED, TYPING, WAITING, CHOICES, BUSY }

const SIDE_LEFT := "left"
const SIDE_RIGHT := "right"

## Interface text (player-facing, so it lives in data/).
const TEXT_PATH := "res://data/ui/dialogue.json"
const TEXT_KEYS: PackedStringArray = ["present_clue_button", "clue_added", "myth_added", "aha", "wrong_clue"]

## Input actions (CLAUDE.md section 9). They move to an input singleton later.
const ACTION_ADVANCE := &"advance_dialogue"
const ACTION_INTERACT := &"interact"
const ACTION_PRESENT_CLUE := &"toggle_scroll"

## Dialogue text size in base pixels (8 is the minimum, CLAUDE.md section 3).
const FONT_SIZE := 9
## Typewriter speed at the Normal text speed. Settings > Text speed scales it
## (SaveManager.get_text_speed_scale(): Slow is half, Instant shows the whole line).
const CHARACTERS_PER_SECOND := 40.0
## One blip every this many letters.
const BLIP_EVERY := 2
## Short pauses after punctuation make the typing feel like speech.
const PUNCTUATION_PAUSES := {".": 0.2, "!": 0.2, "?": 0.2, ",": 0.09, ";": 0.12, ":": 0.12, "—": 0.12, "…": 0.25}
## The text area fits this many choices.
const MAX_CHOICES := 4
## After a line finishes or choices appear, presses are ignored this long, so a
## quick double click or held key never skips something unseen.
const INPUT_GRACE_SECONDS := 0.15
const TOAST_SECONDS := 2.4
const BANNER_SECONDS := 1.1
## Where the "Aha!" banner pops up (base pixels from the top).
const BANNER_Y := 128.0

var state: State = State.CLOSED

var _ui_text: Dictionary = {}
var _parsed_text: String = ""
var _total_characters: int = 0
var _type_budget: float = 0.0
var _pause: float = 0.0
var _letters_typed: int = 0
var _blip_voice: StringName = &"npc"
var _blip_pitch: float = 1.0
var _grace: float = 0.0
var _arrow_time: float = 0.0
var _choice_buttons: Array[Button] = []
var _speaking_frame: PortraitFrame
var _toast_queue: PackedStringArray = PackedStringArray()
var _toast_busy: bool = false
var _banner_tween: Tween
var _reported_overflow: Dictionary = {}

@onready var _root: Control = %Root
@onready var _panel: TextureRect = %Panel
@onready var _left: PortraitFrame = %LeftPortrait
@onready var _right: PortraitFrame = %RightPortrait
@onready var _text: RichTextLabel = %Text
@onready var _choices: VBoxContainer = %Choices
@onready var _next_arrow: TextureRect = %NextArrow
@onready var _clue_button: Button = %ClueButton
@onready var _toast: PanelContainer = %Toast
@onready var _toast_label: Label = %ToastLabel
@onready var _banner: Label = %Banner


func _ready() -> void:
	_load_ui_text()
	_panel.texture = PixelUI.make_panel(Vector2i(_panel.size))
	_next_arrow.texture = PixelUI.make_next_arrow()
	_style_text()
	# Settings > Readable font switches the conversation text, choices and notes.
	GameFonts.register(_text)
	GameFonts.register(_choices)
	GameFonts.register(_toast)
	PixelUI.style_text_button(_clue_button, 8, true)
	_clue_button.text = _ui_text["present_clue_button"]
	_clue_button.pressed.connect(_on_clue_button_pressed)
	_toast.add_theme_stylebox_override("panel", PixelUI.make_box(PixelUI.CREAM, PixelUI.INK, Vector4i(5, 1, 5, 1)))
	_toast_label.add_theme_font_size_override("font_size", 8)
	_toast_label.add_theme_color_override("font_color", PixelUI.INK)
	_root.gui_input.connect(_on_root_gui_input)
	_close_now()


func _process(delta: float) -> void:
	if state == State.CLOSED or SettingsMenu.is_any_open():
		return  # the line waits behind the Settings menu (Stage 6)
	_grace = maxf(0.0, _grace - delta)
	if state == State.TYPING:
		_type(delta)
	elif state == State.WAITING:
		_arrow_time += delta
		_next_arrow.position.y = _arrow_base_y() - float(floori(_arrow_time * 2.5) % 2)


func _unhandled_input(event: InputEvent) -> void:
	if state == State.CLOSED:
		return
	if event is InputEventKey and (event as InputEventKey).alt_pressed:
		return  # Alt+Enter = fullscreen, never "advance"
	if event.is_action_pressed(ACTION_PRESENT_CLUE) and state == State.CHOICES and _clue_button.visible:
		get_viewport().set_input_as_handled()
		_on_clue_button_pressed()
		return
	if state == State.CHOICES and (event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"ui_down")):
		if _focused_choice() < 0 and not _choice_buttons.is_empty():
			get_viewport().set_input_as_handled()
			_choice_buttons[0].grab_focus()
		return
	var is_advance := event.is_action_pressed(ACTION_ADVANCE)
	# Gamepad A is also "interact". Mouse clicks arrive through _on_root_gui_input.
	var is_pad_interact := event.is_action_pressed(ACTION_INTERACT) and not event is InputEventMouse
	if (is_advance or is_pad_interact) and not event.is_echo():
		get_viewport().set_input_as_handled()
		_on_advance_pressed()


# --- Public API (used by DialogueManager) ---------------------------------------

## Shows the box with both frames empty.
func open() -> void:
	_left.clear()
	_right.clear()
	_text.text = ""
	_clear_choices()
	_clue_button.visible = false
	_next_arrow.visible = false
	_reported_overflow.clear()
	visible = true
	state = State.BUSY


## Hides the box. Toasts that are still showing finish on their own.
func close() -> void:
	_close_now()


## True while the box is on screen.
func is_open() -> bool:
	return state != State.CLOSED


## Puts [param speaker_id] in the frame on [param side] without speaking
## (used for the people present when a conversation starts).
func set_participant(side: String, speaker_id: String, display_name: String, expression: String = PortraitFrame.DEFAULT_EXPRESSION) -> void:
	var frame := _frame_for(side)
	frame.show_character(speaker_id, display_name, expression)
	frame.set_active(true, false)


## The speaker shown on [param side] ("" if that frame is empty).
func get_participant(side: String) -> String:
	return _frame_for(side).get_speaker()


## Starts typing one line. [param text] is BBCode (TextFormat already applied).
## The speaker's frame lights up and talks; the other frame gently dims.
func show_line(speaker_id: String, display_name: String, side: String, expression: String, text: String,
		blip_voice: StringName, blip_pitch: float) -> void:
	var frame := _frame_for(side)
	var other := _right if frame == _left else _left
	if other.get_speaker() == speaker_id:
		other.clear()  # a character is never shown in both frames
	frame.show_character(speaker_id, display_name, expression)
	frame.set_active(true)
	frame.set_talking(true)
	other.set_talking(false)
	if other.visible:
		other.set_active(false)
	_speaking_frame = frame

	_clear_choices()
	_clue_button.visible = false
	_next_arrow.visible = false
	_text.visible = true
	_set_text_size(FONT_SIZE)
	_text.text = text
	_text.visible_characters = 0
	_parsed_text = _text.get_parsed_text()
	_total_characters = _text.get_total_character_count()
	_type_budget = 0.0
	_pause = 0.0
	_letters_typed = 0
	_blip_voice = blip_voice
	_blip_pitch = blip_pitch
	state = State.TYPING
	_check_overflow()
	if _total_characters == 0 or SaveManager.is_text_instant():
		_finish_typing()


## Shows the choices. Each entry: {"label": String, "visited": bool}.
## Visited choices are drawn in faded ink. [param can_present] shows the Clue button.
func show_choices(choices: Array[Dictionary], can_present: bool) -> void:
	_clear_choices()
	_text.visible = false
	_next_arrow.visible = false
	if _speaking_frame != null:
		_speaking_frame.set_talking(false)
	for frame: PortraitFrame in [_left, _right]:  # the player's turn: nobody is dimmed
		if frame.visible:
			frame.set_active(true)
	for i in mini(choices.size(), MAX_CHOICES):
		var button := Button.new()
		button.name = "Choice%d" % i
		PixelUI.style_text_button(button, FONT_SIZE)
		button.text = String(choices[i].get("label", ""))
		button.clip_text = true
		if bool(choices[i].get("visited", false)):
			button.add_theme_color_override("font_color", PixelUI.INK_FADED)
		button.pressed.connect(_on_choice_pressed.bind(i))
		_choices.add_child(button)
		_choice_buttons.append(button)
	for i in _choice_buttons.size():  # arrow keys wrap around the list
		var previous := _choice_buttons[(i - 1 + _choice_buttons.size()) % _choice_buttons.size()]
		var following := _choice_buttons[(i + 1) % _choice_buttons.size()]
		_choice_buttons[i].focus_neighbor_top = _choice_buttons[i].get_path_to(previous)
		_choice_buttons[i].focus_neighbor_bottom = _choice_buttons[i].get_path_to(following)
	_choices.visible = true
	_clue_button.visible = can_present
	_layout_clue_button()
	_grace = INPUT_GRACE_SECONDS * 2.0
	state = State.CHOICES


## Clears the text area and blocks input while something else happens (the
## Detective Scroll is open, or the "Aha!" moment before a reaction).
func set_busy() -> void:
	if _speaking_frame != null:
		_speaking_frame.set_talking(false)
	_clear_choices()
	_clue_button.visible = false
	_next_arrow.visible = false
	_text.visible = false
	state = State.BUSY


## True while a line is still typing.
func is_typing() -> bool:
	return state == State.TYPING


## Shows a small "New clue: ..." note above the box and plays nothing.
func notify_clue_added(clue_name: String) -> void:
	_queue_toast(_format(_ui_text["clue_added"], {"name": clue_name}))


## Shows a small "New myth: ..." note above the box.
func notify_myth_added(myth_title: String) -> void:
	_queue_toast(_format(_ui_text["myth_added"], {"title": myth_title}))


## Pops the big "Aha!" banner (a clue was the right one).
func show_aha() -> void:
	_show_banner(_ui_text["aha"], PixelUI.GOLD)


## Pops a gentle "Hmm..." banner (that clue did not fit). Never a penalty.
func show_wrong_clue() -> void:
	_show_banner(_ui_text["wrong_clue"], PixelUI.PARCHMENT_LIGHT)


## Interface text from data/ui/dialogue.json ("" if missing).
func get_ui_text(key: String) -> String:
	return _ui_text.get(key, "")


# --- Typing -------------------------------------------------------------------

func _type(delta: float) -> void:
	if _pause > 0.0:
		_pause -= delta
		return
	_type_budget += delta * CHARACTERS_PER_SECOND * SaveManager.get_text_speed_scale()
	while _type_budget >= 1.0 and _text.visible_characters < _total_characters:
		_type_budget -= 1.0
		_text.visible_characters += 1
		var index := _text.visible_characters - 1
		var character := _parsed_text[index] if index < _parsed_text.length() else ""
		if _is_letter(character):
			if _letters_typed % BLIP_EVERY == 0:
				AudioManager.play_text_blip(_blip_voice, _blip_pitch)
			_letters_typed += 1
		if PUNCTUATION_PAUSES.has(character) and _text.visible_characters < _total_characters:
			_pause = PUNCTUATION_PAUSES[character]
			_type_budget = 0.0
			break
	if _text.visible_characters >= _total_characters:
		_finish_typing()


func _finish_typing() -> void:
	_text.visible_characters = -1
	state = State.WAITING
	_grace = INPUT_GRACE_SECONDS
	_arrow_time = 0.0
	_next_arrow.visible = true
	_next_arrow.position.y = _arrow_base_y()
	if _speaking_frame != null:
		_speaking_frame.set_talking(false)


func _on_advance_pressed() -> void:
	match state:
		State.TYPING:
			_finish_typing()
		State.WAITING:
			if _grace <= 0.0:
				_next_arrow.visible = false
				state = State.BUSY
				advance_requested.emit()
		State.CHOICES:
			if _grace <= 0.0 and _focused_choice() < 0 and not _choice_buttons.is_empty():
				_choice_buttons[0].grab_focus()


func _on_root_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_root.accept_event()
		_on_advance_pressed()


func _on_choice_pressed(index: int) -> void:
	if state != State.CHOICES:
		return
	state = State.BUSY
	_clear_choices()
	choice_selected.emit(index)


func _on_clue_button_pressed() -> void:
	if state != State.CHOICES:
		return
	present_clue_requested.emit()


# --- Layout and helpers -----------------------------------------------------------

func _style_text() -> void:
	_set_text_size(FONT_SIZE)
	_text.add_theme_color_override("default_color", PixelUI.INK)
	_text.add_theme_constant_override("line_separation", 1)
	_text.bbcode_enabled = true
	_text.scroll_active = false
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Lay out the whole line first, then reveal it, so words never jump to the next
	# line halfway through typing.
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING


func _frame_for(side: String) -> PortraitFrame:
	return _right if side == SIDE_RIGHT else _left


func _focused_choice() -> int:
	for i in _choice_buttons.size():
		if _choice_buttons[i].has_focus():
			return i
	return -1


func _clear_choices() -> void:
	for button: Button in _choice_buttons:
		button.queue_free()
	_choice_buttons.clear()
	_choices.visible = false


func _layout_clue_button() -> void:
	_clue_button.size = Vector2.ZERO  # shrink to fit its text
	var button_size := _clue_button.get_combined_minimum_size()
	_clue_button.size = button_size
	_clue_button.position = Vector2(
		_right.position.x - 4.0 - button_size.x,
		_panel.position.y - button_size.y + 1.0
	)


func _arrow_base_y() -> float:
	return _text.position.y + _text.size.y - _next_arrow.size.y


func _set_text_size(font_size: int) -> void:
	for font_name: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]:
		_text.add_theme_font_size_override(font_name, font_size)


## Too long for the box: a red error with the standard font (the line needs
## shortening). With the readable font, which is a little wider, the line is
## set one size smaller (never below 8 px) so it still fits.
func _check_overflow() -> void:
	var needed := _text.get_content_height()
	if needed <= _text.size.y + 1:
		return
	if GameFonts.is_readable():
		if FONT_SIZE > GameFonts.MIN_FONT_SIZE:
			_set_text_size(GameFonts.MIN_FONT_SIZE)
		return
	if not _reported_overflow.has(_parsed_text):
		_reported_overflow[_parsed_text] = true
		push_error("DialogueBox: this line is too long for the box (%d px, room for %d): \"%s\"" % [needed, int(_text.size.y), _parsed_text.left(60)])


func _queue_toast(text: String) -> void:
	if text.is_empty():
		return
	_toast_queue.append(text)
	if not _toast_busy:
		_show_next_toast()


func _show_next_toast() -> void:
	if _toast_queue.is_empty():
		_toast_busy = false
		_toast.visible = false
		return
	_toast_busy = true
	_toast_label.text = _toast_queue[0]
	_toast_queue.remove_at(0)
	_toast.size = Vector2.ZERO
	var toast_size := _toast.get_combined_minimum_size()
	_toast.size = toast_size
	_toast.position = Vector2(roundf((_root.size.x - toast_size.x) * 0.5), _panel.position.y - toast_size.y - 14.0)
	_toast.modulate = Color(1, 1, 1, 0)
	_toast.visible = true
	var tween := create_tween()
	tween.tween_property(_toast, "modulate:a", 1.0, 0.15)
	tween.tween_interval(TOAST_SECONDS)
	tween.tween_property(_toast, "modulate:a", 0.0, 0.3)
	tween.tween_callback(_show_next_toast)


func _show_banner(text: String, color: Color) -> void:
	if text.is_empty():
		return
	if _banner_tween != null:
		_banner_tween.kill()
	_banner.text = text
	_banner.label_settings.font_color = color
	_banner.size = Vector2.ZERO
	_banner.size = _banner.get_combined_minimum_size()
	_banner.position = Vector2(roundf((_root.size.x - _banner.size.x) * 0.5), BANNER_Y)
	_banner.pivot_offset = _banner.size * 0.5
	_banner.visible = true
	_banner.modulate = Color(1, 1, 1, 0)
	_banner.scale = Vector2(0.6, 0.6)
	_banner_tween = create_tween()
	_banner_tween.set_parallel(true)
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.12)
	_banner_tween.tween_property(_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.chain().tween_interval(BANNER_SECONDS)
	_banner_tween.chain().tween_property(_banner, "modulate:a", 0.0, 0.3)
	_banner_tween.chain().tween_callback(_banner.hide)


func _close_now() -> void:
	state = State.CLOSED
	visible = false
	_clear_choices()
	if _left != null:
		_left.clear()
		_right.clear()
	_speaking_frame = null


func _load_ui_text() -> void:
	var data := DataLoader.load_dictionary(TEXT_PATH)
	var missing := PackedStringArray()
	for key: String in TEXT_KEYS:
		var value: Variant = data.get(key)
		_ui_text[key] = value if typeof(value) == TYPE_STRING else ""
		if typeof(value) != TYPE_STRING:
			missing.append(key)
	if not data.is_empty() and not missing.is_empty():
		push_error("DialogueBox: '%s' has no text for: %s." % [TEXT_PATH, ", ".join(missing)])


static func _format(template: String, values: Dictionary) -> String:
	return template.format(values) if not template.is_empty() else ""


static func _is_letter(character: String) -> bool:
	if character.is_empty():
		return false
	var code := character.unicode_at(0)
	return (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or code >= 192
