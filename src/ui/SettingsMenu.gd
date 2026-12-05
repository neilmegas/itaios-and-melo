class_name SettingsMenu
extends CanvasLayer
## The Settings menu (Stage 6), on CanvasLayer 40 (menus, CLAUDE.md section 3).
##
## Opened from the title screen, from the gear button at the top right of the
## HUD, or with Esc while playing. Everything is saved by SaveManager in
## user://settings.cfg and applied at once:
## - Sound: Master, Music and Sound effects volume sliders (AudioManager buses).
## - Reading: Text speed (Slow, Normal, Instant) and the Readable font
##   (GameFonts), with a preview line that shows both straight away.
## - Display: Windowed or Borderless fullscreen (also F11 / Alt+Enter), and
##   Integer pixel scale on or off.
## In a game, a "Title screen" button saves and goes back to the title.
##
## While it is open it takes every click and key, so nothing behind it reacts.
## Esc, Back or a click outside the scroll closes it. Text comes from
## data/ui/settings.json. The rows are built in code from the SETTING_ keys.

## Emitted when the menu opens.
signal opened
## Emitted when it closes.
signal closed
## Emitted when the player picks "Title screen" (in a game only).
signal title_requested

const TEXT_PATH := "res://data/ui/settings.json"
const TEXT_KEYS: PackedStringArray = [
	"title", "sound_heading", "master_volume", "music_volume", "sfx_volume", "volume_value",
	"reading_heading", "text_speed", "text_speed_slow", "text_speed_normal", "text_speed_instant",
	"readable_font", "readable_off", "readable_on", "preview",
	"display_heading", "window_mode", "window_windowed", "window_fullscreen",
	"integer_scale", "integer_scale_on", "integer_scale_off", "title_button", "back_button",
]
const SCROLL_SIZE := Vector2i(316, 262)
const ACTION_CLOSE := &"pause_menu"
const TITLE_FONT_SIZE := 12
const HEADING_FONT_SIZE := 9
const FONT_SIZE := 8
## The preview uses the conversation text size, so it shows what dialogue will look like.
const PREVIEW_FONT_SIZE := 9
const BUTTON_FONT_SIZE := 9
const LABEL_WIDTH := 92
const VALUE_WIDTH := 26
const ROW_HEIGHT := 12
const VOLUME_STEP := 0.05
## The preview types like the DialogueBox (DialogueBox.CHARACTERS_PER_SECOND).
const PREVIEW_CHARACTERS_PER_SECOND := 40.0
const PREVIEW_PAUSE := 1.6

static var _open_count: int = 0

var _ui_text: Dictionary = {}
var _in_game: bool = false
var _sliders: Dictionary = {}  # setting key -> HSlider
var _values: Dictionary = {}  # setting key -> Label showing "80%"
var _choices: Dictionary = {}  # setting key -> Array of [value, Button]
var _preview: RichTextLabel
var _preview_typed: float = 0.0
var _preview_wait: float = 0.0
var _title_button: Button
var _back_button: Button

@onready var _dim: ColorRect = %Dim
@onready var _scroll: TextureRect = %Scroll
@onready var _content: VBoxContainer = %Content


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_ui_text()
	_scroll.texture = PixelUI.make_scroll(SCROLL_SIZE)
	_dim.gui_input.connect(_on_dim_gui_input)
	_build()
	SaveManager.settings_changed.connect(_on_settings_changed)
	visible = false


func _exit_tree() -> void:
	if visible:
		_open_count = maxi(0, _open_count - 1)


func _process(delta: float) -> void:
	if visible:
		_update_preview(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(ACTION_CLOSE):
		close()
	elif _is_navigation(event) and get_viewport().gui_get_focus_owner() == null:
		(_sliders[SaveManager.SETTING_MASTER_VOLUME] as HSlider).grab_focus()
	elif not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	get_viewport().set_input_as_handled()  # nothing behind the menu reacts


## Opens the menu. [param in_game] shows the "Title screen" button.
func open(in_game: bool = false) -> void:
	_in_game = in_game
	_title_button.visible = in_game
	_sync_controls()
	_restart_preview()
	if not visible:
		# Keyboard focus left on a button behind the menu would still take Enter.
		var focus := get_viewport().gui_get_focus_owner()
		if focus != null:
			focus.release_focus()
		visible = true
		_open_count += 1
		AudioManager.play_ui(AudioManager.SOUND_MENU_SELECT)
		opened.emit()


## Closes the menu and writes settings.cfg.
func close() -> void:
	if not visible:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null and _content.is_ancestor_of(focus):
		focus.release_focus()
	visible = false
	_open_count = maxi(0, _open_count - 1)
	SaveManager.save_settings_now()
	AudioManager.play_ui(AudioManager.SOUND_MENU_BACK)
	closed.emit()


## True while this menu is on screen.
func is_open() -> bool:
	return visible


## True while any Settings menu (title screen or game) is on screen.
static func is_any_open() -> bool:
	return _open_count > 0


## The preview's text as shown now (for tests).
func get_preview_text() -> String:
	return _preview.get_parsed_text()


# --- Building the rows ----------------------------------------------------------

func _build() -> void:
	var title := _make_label(_ui_text["title"], TITLE_FONT_SIZE, PixelUI.TERRACOTTA_DARK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(title)
	_add_heading("sound_heading")
	_add_slider(SaveManager.SETTING_MASTER_VOLUME, "master_volume")
	_add_slider(SaveManager.SETTING_MUSIC_VOLUME, "music_volume")
	_add_slider(SaveManager.SETTING_SFX_VOLUME, "sfx_volume")
	_add_heading("reading_heading")
	_add_choice(SaveManager.SETTING_TEXT_SPEED, "text_speed", [
		[SaveManager.TEXT_SPEED_SLOW, "text_speed_slow"],
		[SaveManager.TEXT_SPEED_NORMAL, "text_speed_normal"],
		[SaveManager.TEXT_SPEED_INSTANT, "text_speed_instant"],
	])
	_add_choice(SaveManager.SETTING_READABLE_FONT, "readable_font", [[false, "readable_off"], [true, "readable_on"]])
	_add_preview()
	_add_heading("display_heading")
	_add_choice(SaveManager.SETTING_WINDOW_MODE, "window_mode", [
		[SaveManager.WINDOW_WINDOWED, "window_windowed"],
		[SaveManager.WINDOW_BORDERLESS_FULLSCREEN, "window_fullscreen"],
	])
	_add_choice(SaveManager.SETTING_INTEGER_SCALE, "integer_scale", [[true, "integer_scale_on"], [false, "integer_scale_off"]])
	_add_footer()


func _add_heading(key: String) -> void:
	var heading := _make_label(_ui_text[key], HEADING_FONT_SIZE, PixelUI.OLIVE)
	_content.add_child(heading)


func _add_row(label_key: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	row.add_theme_constant_override("separation", 4)
	var label := _make_label(_ui_text[label_key], FONT_SIZE, PixelUI.INK)
	label.custom_minimum_size = Vector2(LABEL_WIDTH, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	_content.add_child(row)
	return row


func _add_slider(setting: String, label_key: String) -> void:
	var row := _add_row(label_key)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = VOLUME_STEP
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 9)
	PixelUI.style_slider(slider)
	slider.value_changed.connect(_on_slider_changed.bind(setting))
	slider.drag_ended.connect(_on_slider_released.bind(setting))
	row.add_child(slider)
	var value := _make_label("", FONT_SIZE, PixelUI.INK)
	value.custom_minimum_size = Vector2(VALUE_WIDTH, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(value)
	_sliders[setting] = slider
	_values[setting] = value


## [param options] is a list of [value, text key] pairs.
func _add_choice(setting: String, label_key: String, options: Array) -> void:
	var row := _add_row(label_key)
	var group := ButtonGroup.new()
	var buttons: Array = []
	for option: Array in options:
		var button := Button.new()
		button.text = _ui_text[String(option[1])]
		PixelUI.style_choice_button(button, FONT_SIZE)
		button.button_group = group
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(_on_choice_pressed.bind(setting, option[0]))
		row.add_child(button)
		buttons.append([option[0], button])
	_choices[setting] = buttons


func _add_preview() -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", PixelUI.make_box(PixelUI.PARCHMENT_LIGHT, PixelUI.INK_FADED, Vector4i(5, 2, 5, 2)))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview = RichTextLabel.new()
	_preview.bbcode_enabled = true
	_preview.fit_content = true
	_preview.scroll_active = false
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for font_name: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
		_preview.add_theme_font_size_override(font_name, PREVIEW_FONT_SIZE)
	_preview.add_theme_color_override("default_color", PixelUI.INK)
	_preview.text = RemarkStrip.format_line({"speaker": "melo", "text": _ui_text["preview"]})
	box.add_child(_preview)
	_content.add_child(box)
	GameFonts.register(_preview)


func _add_footer() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_title_button = Button.new()
	_title_button.text = _ui_text["title_button"]
	PixelUI.style_text_button(_title_button, BUTTON_FONT_SIZE)
	_title_button.pressed.connect(_on_title_pressed)
	row.add_child(_title_button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	_back_button = Button.new()
	_back_button.text = _ui_text["back_button"]
	PixelUI.style_text_button(_back_button, BUTTON_FONT_SIZE, true)
	_back_button.custom_minimum_size = Vector2(48, 0)
	_back_button.pressed.connect(close)
	row.add_child(_back_button)
	_content.add_child(row)


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


# --- Keeping the controls in step with the settings -----------------------------

func _sync_controls() -> void:
	for setting: String in _sliders:
		var value := float(SaveManager.get_setting(setting))
		(_sliders[setting] as HSlider).set_value_no_signal(value)
		_show_volume(setting, value)
	for setting: String in _choices:
		var current: Variant = SaveManager.get_setting(setting)
		for pair: Array in _choices[setting]:
			(pair[1] as Button).set_pressed_no_signal(pair[0] == current)


func _show_volume(setting: String, value: float) -> void:
	(_values[setting] as Label).text = String(_ui_text["volume_value"]).format({"percent": roundi(value * 100.0)})


func _on_slider_changed(value: float, setting: String) -> void:
	SaveManager.set_setting(setting, value)
	_show_volume(setting, value)


## A little sound when a slider is let go, so the new volume can be heard.
func _on_slider_released(value_changed: bool, setting: String) -> void:
	if value_changed and setting != SaveManager.SETTING_MUSIC_VOLUME:
		AudioManager.play_ui(AudioManager.SOUND_MENU_SELECT)


func _on_choice_pressed(setting: String, value: Variant) -> void:
	SaveManager.set_setting(setting, value)
	AudioManager.play_ui(AudioManager.SOUND_MENU_SELECT)
	if setting == SaveManager.SETTING_TEXT_SPEED or setting == SaveManager.SETTING_READABLE_FONT:
		_restart_preview()
	_sync_controls()


func _on_settings_changed(_key: String) -> void:
	if visible:
		_sync_controls()


func _on_title_pressed() -> void:
	close()
	title_requested.emit()


## A click outside the scroll closes the menu; clicks never reach the game.
func _on_dim_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null:
		return
	_dim.accept_event()
	if click.pressed and click.button_index == MOUSE_BUTTON_LEFT and not _scroll.get_global_rect().has_point(click.global_position):
		close()


static func _is_navigation(event: InputEvent) -> bool:
	for action: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next"]:
		if event.is_action_pressed(action):
			return true
	return false


# --- The preview line -----------------------------------------------------------

func _restart_preview() -> void:
	_preview_typed = 0.0
	_preview_wait = 0.0
	_preview.visible_characters = 0
	_update_preview(0.0)


## Types the preview at the chosen speed, waits, then starts again.
func _update_preview(delta: float) -> void:
	var total := _preview.get_total_character_count()
	if SaveManager.is_text_instant():
		_preview.visible_characters = -1
		return
	if _preview_typed < total:
		_preview_typed += delta * PREVIEW_CHARACTERS_PER_SECOND * SaveManager.get_text_speed_scale()
		_preview.visible_characters = mini(floori(_preview_typed), total)
		return
	_preview.visible_characters = -1
	_preview_wait += delta
	if _preview_wait >= PREVIEW_PAUSE:
		_restart_preview()


func _load_ui_text() -> void:
	var data := DataLoader.load_dictionary(TEXT_PATH)
	var missing := PackedStringArray()
	for key: String in TEXT_KEYS:
		var value: Variant = data.get(key)
		_ui_text[key] = value if typeof(value) == TYPE_STRING else ""
		if typeof(value) != TYPE_STRING:
			missing.append(key)
	if not data.is_empty() and not missing.is_empty():
		push_error("SettingsMenu: '%s' has no text for: %s." % [TEXT_PATH, ", ".join(missing)])
