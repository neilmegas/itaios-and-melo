class_name DetectiveScroll
extends CanvasLayer
## The Detective Scroll overlay on CanvasLayer 30 (CLAUDE.md section 3).
##
## MINIMAL Stage 3 version: only the Clues tab. Other tabs (suspects, myths,
## the case so far) come in a later stage.
## - Browse: press J (toggle_scroll) outside a conversation to read your clues.
##   J or Esc closes it.
## - Present: during a suspect conversation, the dialogue box's Clue button opens
##   it with [method open_for_presenting]. Pick a clue and press Present, or Back.
##
## Clue names and descriptions come from data/chN/clues.json (ContentDB), the
## scroll's own interface text from data/ui/detective_scroll.json.
## BaseRoom.tscn has one, so every room has it. DialogueManager finds it by [constant GROUP].

## Emitted when the scroll opens.
signal opened
## Emitted when the scroll closes.
signal closed

enum Mode { CLOSED, BROWSE, PRESENT }

const GROUP := &"detective_scroll"
const TEXT_PATH := "res://data/ui/detective_scroll.json"
const TEXT_KEYS: PackedStringArray = [
	"title", "tab_clues", "present_prompt", "present_button", "back_button", "close_button", "no_clues", "pick_a_clue",
]
## Input actions (CLAUDE.md section 9).
const ACTION_TOGGLE := &"toggle_scroll"
const ACTION_CLOSE := &"pause_menu"
const ACTION_INTERACT := &"interact"
const ACTION_ADVANCE := &"advance_dialogue"
const FONT_SIZE := 8
const DETAIL_FONT_SIZE := 9

var mode: Mode = Mode.CLOSED

var _ui_text: Dictionary = {}
var _callback: Callable = Callable()
var _selected: String = ""
var _clue_buttons: Array[Button] = []
var _button_group: ButtonGroup

@onready var _backdrop: ColorRect = %Backdrop
@onready var _sheet: TextureRect = %Sheet
@onready var _title: Label = %Title
@onready var _tab: Label = %Tab
@onready var _prompt: Label = %Prompt
@onready var _list: VBoxContainer = %ClueList
@onready var _details: RichTextLabel = %Details
@onready var _present_button: Button = %PresentButton
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	add_to_group(GROUP)
	_load_ui_text()
	_sheet.texture = PixelUI.make_scroll(Vector2i(_sheet.size))
	_title.text = _ui_text["title"]
	_title.add_theme_font_size_override("font_size", 11)
	_title.add_theme_color_override("font_color", PixelUI.TERRACOTTA_DARK)
	_tab.text = _ui_text["tab_clues"]
	_tab.add_theme_font_size_override("font_size", FONT_SIZE)
	_tab.add_theme_color_override("font_color", PixelUI.CREAM)
	_tab.add_theme_stylebox_override("normal", PixelUI.make_box(PixelUI.TERRACOTTA, PixelUI.INK, Vector4i(5, 1, 5, 1)))
	_prompt.add_theme_font_size_override("font_size", FONT_SIZE)
	_prompt.add_theme_color_override("font_color", PixelUI.INK)
	for font_name: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
		_details.add_theme_font_size_override(font_name, DETAIL_FONT_SIZE)
	_details.add_theme_color_override("default_color", PixelUI.INK)
	_details.bbcode_enabled = true
	PixelUI.style_text_button(_present_button, FONT_SIZE, true)
	PixelUI.style_text_button(_back_button, FONT_SIZE, true)
	_present_button.pressed.connect(_on_present_pressed)
	_back_button.pressed.connect(close)
	_backdrop.gui_input.connect(_on_backdrop_gui_input)
	_button_group = ButtonGroup.new()
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.CLOSED:
		if event.is_action_pressed(ACTION_TOGGLE) and not DialogueManager.is_active():
			get_viewport().set_input_as_handled()
			open_to_browse()
		return
	if event.is_action_pressed(ACTION_TOGGLE) or event.is_action_pressed(ACTION_CLOSE):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed(ACTION_INTERACT) or event.is_action_pressed(ACTION_ADVANCE):
		get_viewport().set_input_as_handled()  # never reaches the room or the dialogue box


## Opens the Clues tab to read. Ignored if the scroll is already open.
func open_to_browse() -> void:
	if mode != Mode.CLOSED:
		return
	_open(Mode.BROWSE)


## Opens the Clues tab so the player can pick a clue to present.
## [param callback] is called once with the chosen clue ID, or "" for Back.
func open_for_presenting(callback: Callable) -> void:
	if mode != Mode.CLOSED:
		close()
	_callback = callback
	_open(Mode.PRESENT)


## Closes the scroll. In present mode this is "Back": the callback gets "".
func close() -> void:
	if mode == Mode.CLOSED:
		return
	_finish("")


## True while the scroll is on screen.
func is_open() -> bool:
	return mode != Mode.CLOSED


## The clue currently highlighted ("" if none).
func get_selected_clue() -> String:
	return _selected


## Highlights [param clue_id] (if the player has it) and shows its description.
func select_clue(clue_id: String) -> void:
	for button: Button in _clue_buttons:
		if button.get_meta(&"clue_id", "") == clue_id:
			button.button_pressed = true
			_on_clue_selected(clue_id)
			return


# --- Internals ------------------------------------------------------------------

func _open(new_mode: Mode) -> void:
	mode = new_mode
	_selected = ""
	_build_list()
	var presenting := mode == Mode.PRESENT
	_prompt.text = _ui_text["present_prompt"] if presenting else ""
	_present_button.text = _ui_text["present_button"]
	_present_button.visible = presenting
	_back_button.text = _ui_text["back_button"] if presenting else _ui_text["close_button"]
	_update_details()
	_layout_buttons()
	visible = true
	if not _clue_buttons.is_empty():
		_clue_buttons[0].grab_focus()
		select_clue(String(_clue_buttons[0].get_meta(&"clue_id", "")))
	else:
		_back_button.grab_focus()
	opened.emit()


func _finish(clue_id: String) -> void:
	var callback := _callback
	_callback = Callable()
	mode = Mode.CLOSED
	visible = false
	for button: Button in _clue_buttons:
		button.queue_free()
	_clue_buttons.clear()
	closed.emit()
	if callback.is_valid():
		callback.call(clue_id)


func _build_list() -> void:
	for button: Button in _clue_buttons:
		button.queue_free()
	_clue_buttons.clear()
	for clue_id: String in GameState.get_clues():
		var button := Button.new()
		PixelUI.style_text_button(button, FONT_SIZE)
		button.toggle_mode = true
		button.button_group = _button_group
		button.clip_text = true
		button.text = TextFormat.to_plain(String(ContentDB.get_clue(clue_id).get("name", clue_id)))
		button.set_meta(&"clue_id", clue_id)
		button.add_theme_stylebox_override("pressed", PixelUI.make_box(PixelUI.GOLD, PixelUI.INK))
		button.toggled.connect(_on_clue_toggled.bind(clue_id))
		button.focus_entered.connect(select_clue.bind(clue_id))
		button.pressed.connect(_on_clue_pressed.bind(clue_id))
		_list.add_child(button)
		_clue_buttons.append(button)


func _on_clue_toggled(pressed: bool, clue_id: String) -> void:
	if pressed:
		_on_clue_selected(clue_id)


func _on_clue_selected(clue_id: String) -> void:
	_selected = clue_id
	_update_details()


## Clicking (or Enter on) a clue in present mode moves on to the Present button.
func _on_clue_pressed(clue_id: String) -> void:
	if mode == Mode.PRESENT and _selected == clue_id and not _present_button.has_focus():
		_present_button.grab_focus()


## A click outside the sheet closes the scroll (Back, when presenting).
func _on_backdrop_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_backdrop.accept_event()
		if not Rect2(_sheet.position, _sheet.size).has_point(click.position):
			close()


func _on_present_pressed() -> void:
	if mode == Mode.PRESENT and not _selected.is_empty():
		_finish(_selected)


func _update_details() -> void:
	_present_button.disabled = _selected.is_empty()
	if _clue_buttons.is_empty():
		_details.text = _ui_text["no_clues"]
		return
	if _selected.is_empty():
		_details.text = _ui_text["pick_a_clue"]
		return
	var clue := ContentDB.get_clue(_selected)
	_details.text = "[b]%s[/b]\n%s" % [
		TextFormat.to_bbcode(String(clue.get("name", _selected))),
		TextFormat.to_bbcode(String(clue.get("description", ""))),
	]


## Back/Close sits at the bottom right; Present (when shown) just left of it.
func _layout_buttons() -> void:
	var right_edge := _sheet.position.x + _sheet.size.x - 18.0
	var y := _sheet.position.y + _sheet.size.y - 32.0
	for button: Button in [_back_button, _present_button]:
		button.size = Vector2.ZERO
		button.size = button.get_combined_minimum_size() + Vector2(8, 0)
	_back_button.position = Vector2(right_edge - _back_button.size.x, y)
	_present_button.position = Vector2(_back_button.position.x - 4.0 - _present_button.size.x, y)


func _load_ui_text() -> void:
	var data := DataLoader.load_dictionary(TEXT_PATH)
	var missing := PackedStringArray()
	for key: String in TEXT_KEYS:
		var value: Variant = data.get(key)
		_ui_text[key] = value if typeof(value) == TYPE_STRING else ""
		if typeof(value) != TYPE_STRING:
			missing.append(key)
	if not data.is_empty() and not missing.is_empty():
		push_error("DetectiveScroll: '%s' has no text for: %s." % [TEXT_PATH, ", ".join(missing)])
