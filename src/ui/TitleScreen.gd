class_name TitleScreen
extends Node
## The title screen (Stage 6), the game's main scene. Menus are on
## CanvasLayer 40 (CLAUDE.md section 3).
##
## - New Adventure: pick one of the three profile slots (straight to slot 1 the
##   very first time), type a detective name, and the game starts in Chapter 1.
## - Continue: loads the adventure saved most recently (greyed out if none).
## - Profiles: the three slots with each detective's name, chapter, room and
##   time played. Play, Rename or Delete each one, so siblings keep separate games.
## - Settings: the same SettingsMenu as in the game (its own copy, drawn above
##   the title because it is this scene's last child).
## - Quit.
## SaveManager does the saving and loading. Text comes from
## data/ui/title_screen.json. The background is TitleBackdrop; the logo is
## art/ui/ui_title_logo.png when it exists, otherwise the title in text.
## Itaios and Melo stand either side of the menu once both have idle art (equal
## partners, CLAUDE.md section 6); until then neither is shown.
## Stage 13: every panel and dialog sits in a full-screen dim with a
## CenterContainer, so it is always centred and whole at any window size, and the
## menu buttons have the warm parchment, terracotta and bronze look
## (PixelUI.style_menu_button). Enter in the name box starts the adventure.

const TEXT_PATH := "res://data/ui/title_screen.json"
const TEXT_KEYS: PackedStringArray = [
	"title", "subtitle", "new_adventure", "continue", "profiles", "settings", "quit", "last_adventure",
	"version", "profiles_title", "new_title", "slot_number", "empty_slot", "damaged_slot", "chapter_line",
	"room_line", "play_button", "start_button", "rename_button", "delete_button", "back_button",
	"name_title", "rename_title", "name_placeholder", "default_name", "name_start_button",
	"name_save_button", "cancel_button", "confirm_replace", "confirm_delete", "confirm_yes",
	"confirm_no", "load_failed",
]
const MUSIC_PATH := "res://audio/music/mus_title.ogg"
const LOGO_PATH := "res://art/ui/ui_title_logo.png"
const PARTNER_IDLE_PATH := "res://art/characters/%s/%s_idle.png"
const PARTNER_FRAME := Vector2i(52, 70)
const ACTION_BACK := &"pause_menu"
const LOGO_FONT_SIZE := 26
const SUBTITLE_FONT_SIZE := 9
const MENU_FONT_SIZE := 10
const MENU_BUTTON_SIZE := Vector2(128, 21)
const SMALL_FONT_SIZE := 8
const PANEL_TITLE_FONT_SIZE := 11
const PANEL_FONT_SIZE := 9
const NAME_FONT_SIZE := 10
const MESSAGE_SECONDS := 3.5
const PROFILES_SCROLL_SIZE := Vector2i(320, 236)
const PROFILES_MARGIN := 20
const SLOT_ROW_SIZE := Vector2(280, 46)
## The dialogs' size. Their text wraps at this width, so a dialog never grows
## wider and always fits the 480x270 screen (Stage 13).
const DIALOG_SIZE := Vector2(236, 74)
const LOGO_COLOR := Color("ffd45e")
const LOGO_OUTLINE := Color("2a1a12")
const LIGHT_TEXT := Color("fff6e0")
const MELO_BOB_PIXELS := 2.0

## What the profiles panel is for.
enum ProfilesMode { BROWSE, NEW_GAME }

var _ui_text: Dictionary = {}
var _profiles_mode: ProfilesMode = ProfilesMode.BROWSE
var _message_left: float = 0.0
var _time: float = 0.0
var _melo_base_y: float = 0.0
var _name_slot: int = 0
var _name_is_rename: bool = false
var _confirm_action: Callable
var _starting: bool = false

var _profiles: Control
var _profiles_title: Label
var _slot_rows: VBoxContainer
var _profiles_back: Button
var _name_dialog: Control
var _name_title: Label
var _name_edit: LineEdit
var _name_ok: Button
var _name_cancel: Button
var _confirm_dialog: Control
var _confirm_text: Label
var _confirm_yes: Button
var _confirm_no: Button

@onready var _root: Control = %Root
@onready var _logo: Label = %Logo
@onready var _subtitle: Label = %Subtitle
@onready var _logo_art: TextureRect = %LogoArt
@onready var _left_partner: TextureRect = %LeftPartner
@onready var _right_partner: TextureRect = %RightPartner
@onready var _menu: VBoxContainer = %Menu
@onready var _new_button: Button = %NewButton
@onready var _continue_button: Button = %ContinueButton
@onready var _profiles_button: Button = %ProfilesButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton
@onready var _last_adventure: Label = %LastAdventure
@onready var _version: Label = %Version
@onready var _message: Label = %Message
@onready var _settings: SettingsMenu = $SettingsMenu


func _ready() -> void:
	_load_ui_text()
	_setup_logo()
	_setup_partners()
	_setup_menu()
	_build_profiles()
	_build_name_dialog()
	_build_confirm_dialog()
	_settings.closed.connect(_on_settings_closed)
	SaveManager.profiles_changed.connect(_refresh)
	var ui := SceneRouter.get_ui()
	if ui != null:
		ui.set_menu_cursor(true)
	AudioManager.play_music(MUSIC_PATH)
	_show_main()
	print("[Title] Title screen ready. Saves: %s" % ("yes" if SaveManager.has_any_save() else "none"))


func _exit_tree() -> void:
	var ui := SceneRouter.get_ui()
	if ui != null:
		ui.set_menu_cursor(false)
	AudioManager.stop_music()


func _process(delta: float) -> void:
	_time += delta
	if _right_partner.visible:
		_right_partner.position.y = _melo_base_y + roundf(sin(_time * 2.2) * MELO_BOB_PIXELS)
	if _message.visible:
		_message_left -= delta
		if _message_left <= 0.0:
			_message.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if SceneRouter.is_transitioning():
		return
	# Enter (or keypad Enter) anywhere in the name dialog confirms it, even when the
	# name box is not being edited (Godot 4.4+ LineEdits can lose edit mode).
	if _name_dialog.visible and _is_enter(event):
		_confirm_name()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed(ACTION_BACK):
		return
	if _confirm_dialog.visible:
		_close_confirm()
	elif _name_dialog.visible:
		_close_name_dialog()
	elif _profiles.visible:
		_show_main()
	else:
		return
	AudioManager.play_ui(AudioManager.SOUND_MENU_BACK)
	get_viewport().set_input_as_handled()


# --- Public API (also used by tests) --------------------------------------------

## Opens the profiles panel to browse (Play, Rename, Delete).
func open_profiles() -> void:
	_open_profiles(ProfilesMode.BROWSE)


## Starts the New Adventure steps: the slot picker, or straight to the name
## question when no slot has an adventure yet.
func new_adventure() -> void:
	if _busy():
		return
	AudioManager.play_ui(AudioManager.SOUND_MENU_SELECT)
	if not SaveManager.has_any_save() and _all_slots_empty():
		_ask_name(1, false)
	else:
		_open_profiles(ProfilesMode.NEW_GAME)


## Loads the most recent adventure (Continue).
func continue_adventure() -> void:
	if _busy():
		return
	var slot := SaveManager.get_latest_slot()
	if slot <= 0:
		return
	AudioManager.play_ui(AudioManager.SOUND_MENU_SELECT)
	_play_slot(slot)


# --- Main menu ------------------------------------------------------------------

func _setup_logo() -> void:
	_logo.text = _ui_text["title"]
	_logo.add_theme_font_size_override("font_size", LOGO_FONT_SIZE)
	_logo.add_theme_color_override("font_color", LOGO_COLOR)
	_logo.add_theme_color_override("font_outline_color", LOGO_OUTLINE)
	_logo.add_theme_constant_override("outline_size", 6)
	_logo.add_theme_color_override("font_shadow_color", Color(LOGO_OUTLINE, 0.6))
	_logo.add_theme_constant_override("shadow_offset_x", 0)
	_logo.add_theme_constant_override("shadow_offset_y", 2)
	_subtitle.text = _ui_text["subtitle"]
	_subtitle.add_theme_font_size_override("font_size", SUBTITLE_FONT_SIZE)
	_subtitle.add_theme_color_override("font_color", LIGHT_TEXT)
	_subtitle.add_theme_color_override("font_outline_color", LOGO_OUTLINE)
	_subtitle.add_theme_constant_override("outline_size", 4)
	# Painted logo art replaces the text title once it exists.
	if AssetLoader.has_texture(LOGO_PATH):
		_logo_art.texture = AssetLoader.load_texture(LOGO_PATH)
		_logo_art.visible = true
		_logo.visible = false
	else:
		AssetLoader.load_texture(LOGO_PATH)  # records the missing file
		_logo_art.visible = false


## Both partners or neither (equal partners, CLAUDE.md section 6).
func _setup_partners() -> void:
	var itaios_path := PARTNER_IDLE_PATH % ["itaios", "itaios"]
	var melo_path := PARTNER_IDLE_PATH % ["melo", "melo"]
	var both := AssetLoader.has_texture(itaios_path) and AssetLoader.has_texture(melo_path)
	_left_partner.visible = both
	_right_partner.visible = both
	if not both:
		return
	_left_partner.texture = _first_frame(AssetLoader.load_texture(itaios_path))
	_right_partner.texture = _first_frame(AssetLoader.load_texture(melo_path))
	_right_partner.flip_h = true  # both face the menu in the middle
	_melo_base_y = _right_partner.position.y


func _first_frame(texture: Texture2D) -> Texture2D:
	if texture.get_width() <= PARTNER_FRAME.x:
		return texture
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(Vector2.ZERO, Vector2(PARTNER_FRAME))
	return atlas


func _setup_menu() -> void:
	var entries := [
		[_new_button, "new_adventure", new_adventure],
		[_continue_button, "continue", continue_adventure],
		[_profiles_button, "profiles", _on_profiles_pressed],
		[_settings_button, "settings", _on_settings_pressed],
		[_quit_button, "quit", _on_quit_pressed],
	]
	for entry: Array in entries:
		var button: Button = entry[0]
		button.text = _ui_text[String(entry[1])]
		PixelUI.style_menu_button(button, MENU_FONT_SIZE)
		button.custom_minimum_size = MENU_BUTTON_SIZE
		button.pressed.connect(entry[2])
	for label: Label in [_last_adventure, _version, _message]:
		label.add_theme_font_size_override("font_size", SMALL_FONT_SIZE)
		label.add_theme_color_override("font_color", LIGHT_TEXT)
		label.add_theme_color_override("font_outline_color", LOGO_OUTLINE)
		label.add_theme_constant_override("outline_size", 4)
	_version.text = String(_ui_text["version"]).format({
		"version": String(ProjectSettings.get_setting("application/config/version", "")),
	})
	_message.add_theme_stylebox_override("normal", PixelUI.make_box(PixelUI.PARCHMENT, PixelUI.INK, Vector4i(6, 2, 6, 2)))
	_message.add_theme_color_override("font_color", PixelUI.TERRACOTTA_DARK)
	_message.add_theme_constant_override("outline_size", 0)
	_message.visible = false


func _show_main() -> void:
	_profiles.visible = false
	_name_dialog.visible = false
	_confirm_dialog.visible = false
	_menu.visible = true
	_refresh()
	_focus_default()


func _focus_default() -> void:
	if _settings.is_open() or not _menu.visible:
		return
	if not _continue_button.disabled:
		_continue_button.grab_focus()
	else:
		_new_button.grab_focus()


## Updates Continue, the "last adventure" line and the slot rows.
func _refresh() -> void:
	var latest := SaveManager.get_latest_slot()
	_continue_button.disabled = latest <= 0
	_continue_button.focus_mode = Control.FOCUS_NONE if latest <= 0 else Control.FOCUS_ALL
	_last_adventure.visible = latest > 0
	if latest > 0:
		var summary := SaveManager.get_slot_summary(latest)
		_last_adventure.text = String(_ui_text["last_adventure"]).format({
			"name": _display_name(summary), "room": String(summary["room_name"]),
		})
	if _profiles != null and _profiles.visible:
		_fill_slot_rows()


func _show_message(text: String) -> void:
	_message.text = text
	_message.visible = true
	_message_left = MESSAGE_SECONDS


func _busy() -> bool:
	return _starting or SceneRouter.is_transitioning()


func _on_profiles_pressed() -> void:
	if _busy():
		return
	AudioManager.play_ui(AudioManager.SOUND_MENU_SELECT)
	open_profiles()


func _on_settings_pressed() -> void:
	if _busy():
		return
	_settings.open(false)


func _on_settings_closed() -> void:
	if _menu.visible:
		_settings_button.grab_focus()


func _on_quit_pressed() -> void:
	if _busy():
		return
	SaveManager.save_settings_now()
	get_tree().quit()


# --- Profiles panel -------------------------------------------------------------

func _build_profiles() -> void:
	_profiles = _make_dim("Profiles")
	# A fixed-size holder in the centre: the scroll fills it, the column sits inside
	# its margins. Anchors, not pixel positions, so it is centred at any size.
	var holder := Control.new()
	holder.name = "ScrollHolder"
	holder.custom_minimum_size = Vector2(PROFILES_SCROLL_SIZE)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_of(_profiles).add_child(holder)
	var scroll := TextureRect.new()
	scroll.texture = PixelUI.make_scroll(PROFILES_SCROLL_SIZE)
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(scroll)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, PROFILES_MARGIN)
	column.add_theme_constant_override("separation", 3)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.add_child(column)
	_profiles_title = _make_label("", PANEL_TITLE_FONT_SIZE, PixelUI.TERRACOTTA_DARK)
	_profiles_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_profiles_title)
	_slot_rows = VBoxContainer.new()
	_slot_rows.add_theme_constant_override("separation", 3)
	column.add_child(_slot_rows)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(footer)
	_profiles_back = Button.new()
	_profiles_back.text = _ui_text["back_button"]
	PixelUI.style_text_button(_profiles_back, PANEL_FONT_SIZE, true)
	_profiles_back.custom_minimum_size = Vector2(52, 0)
	_profiles_back.pressed.connect(func() -> void:
		AudioManager.play_ui(AudioManager.SOUND_MENU_BACK)
		_show_main())
	footer.add_child(_profiles_back)
	_profiles.visible = false


func _open_profiles(mode: ProfilesMode) -> void:
	_profiles_mode = mode
	_profiles_title.text = _ui_text["new_title"] if mode == ProfilesMode.NEW_GAME else _ui_text["profiles_title"]
	_menu.visible = false
	_profiles.visible = true
	_fill_slot_rows()
	_profiles_back.grab_focus()


func _fill_slot_rows() -> void:
	for child: Node in _slot_rows.get_children():
		_slot_rows.remove_child(child)
		child.queue_free()
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		_slot_rows.add_child(_make_slot_row(SaveManager.get_slot_summary(slot)))


func _make_slot_row(summary: Dictionary) -> Control:
	var slot := int(summary["slot"])
	var state := String(summary["state"])
	var box := PanelContainer.new()
	box.custom_minimum_size = SLOT_ROW_SIZE
	box.add_theme_stylebox_override("panel", PixelUI.make_box(PixelUI.PARCHMENT_LIGHT, PixelUI.INK, Vector4i(6, 2, 4, 2)))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 5)
	info.add_child(heading)
	heading.add_child(_make_label(String(_ui_text["slot_number"]).format({"number": slot}), SMALL_FONT_SIZE, PixelUI.OLIVE))
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 1)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.custom_minimum_size = Vector2(58, 0)
	if state == SaveManager.STATE_OK:
		var name_label := _make_label(_display_name(summary), NAME_FONT_SIZE, PixelUI.INK)
		name_label.clip_text = true
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.add_child(name_label)
		info.add_child(_make_label(String(_ui_text["chapter_line"]).format({
			"number": int(summary["chapter_number"]), "title": String(summary["chapter_title"]),
		}), SMALL_FONT_SIZE, PixelUI.INK, true))
		info.add_child(_make_label(String(_ui_text["room_line"]).format({
			"room": String(summary["room_name"]),
			"time": ChapterComplete.format_time(float(summary["playtime_seconds"])),
		}), SMALL_FONT_SIZE, PixelUI.INK_FADED, true))
		if _profiles_mode == ProfilesMode.NEW_GAME:
			buttons.add_child(_make_slot_button("start_button", _on_start_here.bind(slot, summary), true))
		else:
			buttons.add_child(_make_slot_button("play_button", _on_play_pressed.bind(slot), true))
			buttons.add_child(_make_slot_button("rename_button", _on_rename_pressed.bind(slot, summary)))
			buttons.add_child(_make_slot_button("delete_button", _on_delete_pressed.bind(slot, summary)))
	elif state == SaveManager.STATE_DAMAGED:
		info.add_child(_make_label(_ui_text["damaged_slot"], PANEL_FONT_SIZE, PixelUI.TERRACOTTA_DARK, true))
		if _profiles_mode == ProfilesMode.NEW_GAME:
			buttons.add_child(_make_slot_button("start_button", _on_start_here.bind(slot, summary), true))
		else:
			buttons.add_child(_make_slot_button("delete_button", _on_delete_pressed.bind(slot, summary)))
	else:
		info.add_child(_make_label(_ui_text["empty_slot"], PANEL_FONT_SIZE, PixelUI.INK_FADED))
		buttons.add_child(_make_slot_button("start_button", _on_start_here.bind(slot, summary), true))
	row.add_child(buttons)
	return box


func _make_slot_button(text_key: String, action: Callable, accent: bool = false) -> Button:
	var button := Button.new()
	button.text = _ui_text[text_key]
	PixelUI.style_text_button(button, SMALL_FONT_SIZE, accent)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(action)
	return button


func _on_play_pressed(slot: int) -> void:
	if _busy():
		return
	AudioManager.play_ui(AudioManager.SOUND_MENU_SELECT)
	_play_slot(slot)


func _play_slot(slot: int) -> void:
	_release_focus()
	_starting = SaveManager.load_slot(slot)
	if not _starting:
		_show_message(_ui_text["load_failed"])
		_refresh()


func _on_start_here(slot: int, summary: Dictionary) -> void:
	if _busy():
		return
	AudioManager.play_ui(AudioManager.SOUND_MENU_SELECT)
	if String(summary["state"]) == SaveManager.STATE_EMPTY:
		_ask_name(slot, false)
		return
	var text := String(_ui_text["confirm_replace"]).format({"number": slot, "name": _display_name(summary)})
	_ask_confirm(text, _ask_name.bind(slot, false))


func _on_rename_pressed(slot: int, summary: Dictionary) -> void:
	if _busy():
		return
	AudioManager.play_ui(AudioManager.SOUND_MENU_SELECT)
	_ask_name(slot, true, String(summary["name"]))


func _on_delete_pressed(slot: int, summary: Dictionary) -> void:
	if _busy():
		return
	AudioManager.play_ui(AudioManager.SOUND_MENU_SELECT)
	var text := String(_ui_text["confirm_delete"]).format({"number": slot, "name": _display_name(summary)})
	_ask_confirm(text, func() -> void:
		SaveManager.delete_slot(slot)
		_fill_slot_rows()
		_profiles_back.grab_focus())


# --- Name dialog ----------------------------------------------------------------

func _build_name_dialog() -> void:
	_name_dialog = _make_dim("NameDialog")
	var box := _make_dialog_box(_name_dialog)
	var column := box.get_child(0) as VBoxContainer
	_name_title = _make_label("", PANEL_FONT_SIZE, PixelUI.TERRACOTTA_DARK, true)
	_name_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_title.custom_minimum_size = Vector2(DIALOG_SIZE.x - 16, 0)
	column.add_child(_name_title)
	_name_edit = LineEdit.new()
	_name_edit.max_length = SaveManager.MAX_NAME_LENGTH
	_name_edit.placeholder_text = _ui_text["name_placeholder"]
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_edit.custom_minimum_size = Vector2(150, 0)
	_name_edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_name_edit.add_theme_font_size_override("font_size", NAME_FONT_SIZE)
	_name_edit.add_theme_color_override("font_color", PixelUI.INK)
	_name_edit.add_theme_color_override("font_placeholder_color", PixelUI.INK_FADED)
	_name_edit.add_theme_color_override("caret_color", PixelUI.INK)
	_name_edit.add_theme_color_override("selection_color", Color(PixelUI.GOLD, 0.6))
	_name_edit.add_theme_stylebox_override("normal", PixelUI.make_box(PixelUI.CREAM, PixelUI.INK, Vector4i(4, 1, 4, 1)))
	_name_edit.add_theme_stylebox_override("focus", PixelUI.make_box(Color(0, 0, 0, 0), PixelUI.TERRACOTTA, Vector4i(4, 1, 4, 1)))
	_name_edit.text_submitted.connect(func(_text: String) -> void: _confirm_name())
	_name_edit.gui_input.connect(_on_name_edit_gui_input)
	column.add_child(_name_edit)
	var buttons := _make_button_row(column)
	_name_ok = _make_dialog_button(buttons, "name_start_button", _confirm_name, true)
	_name_cancel = _make_dialog_button(buttons, "cancel_button", _close_name_dialog)
	_name_dialog.visible = false


func _ask_name(slot: int, rename: bool, current_name: String = "") -> void:
	_close_confirm()
	_name_slot = slot
	_name_is_rename = rename
	_name_title.text = _ui_text["rename_title"] if rename else _ui_text["name_title"]
	_name_ok.text = _ui_text["name_save_button"] if rename else _ui_text["name_start_button"]
	_name_edit.text = current_name
	_set_focusable(_profiles, false)
	_set_focusable(_menu, false)
	_name_dialog.visible = true
	_name_edit.grab_focus()
	if _name_edit.has_method("edit"):
		_name_edit.call("edit")  # Godot 4.4+: start typing at once
	_name_edit.caret_column = _name_edit.text.length()


func _confirm_name() -> void:
	if not _name_dialog.visible or _busy():
		return
	var player_name := SaveManager.clean_player_name(_name_edit.text)
	if player_name.is_empty():
		player_name = String(_ui_text["default_name"]).format({"number": _name_slot})
	if _name_is_rename:
		SaveManager.rename_slot(_name_slot, player_name)
		AudioManager.play_ui(AudioManager.SOUND_MENU_SELECT)
		_close_name_dialog()
		return
	_name_dialog.visible = false
	_release_focus()
	_starting = SaveManager.start_new_game(_name_slot, player_name)
	if not _starting:
		_show_message(_ui_text["load_failed"])
		_show_main()


## Enter or keypad Enter in the name box starts the adventure (or saves the new
## name), whether or not the box is in edit mode.
func _on_name_edit_gui_input(event: InputEvent) -> void:
	if _is_enter(event):
		_name_edit.accept_event()
		_confirm_name()


static func _is_enter(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and not key.alt_pressed \
			and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER)


func _close_name_dialog() -> void:
	_name_dialog.visible = false
	_set_focusable(_profiles, true)
	_set_focusable(_menu, true)
	if _profiles.visible:
		_fill_slot_rows()
		_profiles_back.grab_focus()
	else:
		_focus_default()


# --- Confirm dialog -------------------------------------------------------------

func _build_confirm_dialog() -> void:
	_confirm_dialog = _make_dim("ConfirmDialog")
	var box := _make_dialog_box(_confirm_dialog)
	var column := box.get_child(0) as VBoxContainer
	_confirm_text = _make_label("", PANEL_FONT_SIZE, PixelUI.INK, true)
	_confirm_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_text.custom_minimum_size = Vector2(DIALOG_SIZE.x - 16, 0)
	column.add_child(_confirm_text)
	var buttons := _make_button_row(column)
	_confirm_yes = _make_dialog_button(buttons, "confirm_yes", _on_confirm_yes, true)
	_confirm_no = _make_dialog_button(buttons, "confirm_no", _close_confirm)
	_confirm_dialog.visible = false


func _ask_confirm(text: String, on_yes: Callable) -> void:
	_confirm_action = on_yes
	_confirm_text.text = text
	_set_focusable(_profiles, false)
	_confirm_dialog.visible = true
	_confirm_no.grab_focus()  # the safe choice is the default


func _on_confirm_yes() -> void:
	var action := _confirm_action
	_close_confirm()
	AudioManager.play_ui(AudioManager.SOUND_MENU_SELECT)
	if action.is_valid():
		action.call()


func _close_confirm() -> void:
	if not _confirm_dialog.visible:
		return
	_confirm_dialog.visible = false
	_confirm_action = Callable()
	_set_focusable(_profiles, true)
	if _profiles.visible:
		_profiles_back.grab_focus()


# --- Small helpers --------------------------------------------------------------

## A full-screen dim that takes every click, added on top of the title, with a
## full-screen CenterContainer inside it (child 0) that centres whatever goes in it.
func _make_dim(node_name: String) -> ColorRect:
	var dim := ColorRect.new()
	dim.name = node_name
	dim.color = Color(0.047, 0.055, 0.118, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(center)
	return dim


## The CenterContainer inside a dim made by [method _make_dim].
func _center_of(dim: Control) -> CenterContainer:
	return dim.get_child(0) as CenterContainer


## A centred parchment box with a column inside (child 0). Its content is kept
## narrower than [constant DIALOG_MAX_SIZE], so the box always fits the screen.
func _make_dialog_box(parent: Control) -> PanelContainer:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", PixelUI.make_box(PixelUI.PARCHMENT, PixelUI.INK, Vector4i(8, 6, 8, 6)))
	box.custom_minimum_size = DIALOG_SIZE
	_center_of(parent).add_child(box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(column)
	return box


func _make_button_row(column: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	return row


func _make_dialog_button(row: HBoxContainer, text_key: String, action: Callable, accent: bool = false) -> Button:
	var button := Button.new()
	button.text = _ui_text[text_key]
	PixelUI.style_text_button(button, PANEL_FONT_SIZE, accent)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(54, 0)
	button.pressed.connect(action)
	row.add_child(button)
	return button


func _make_label(text: String, font_size: int, color: Color, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## Stops keyboard focus from reaching the buttons under an open dialog.
func _set_focusable(node: Node, focusable: bool) -> void:
	if node == null:
		return
	for child: Node in node.find_children("*", "BaseButton", true, false):
		var button := child as BaseButton
		if button == _continue_button and button.disabled:
			continue
		button.focus_mode = Control.FOCUS_ALL if focusable else Control.FOCUS_NONE


func _release_focus() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null:
		focus.release_focus()


func _display_name(summary: Dictionary) -> String:
	var player_name := String(summary.get("name", ""))
	if player_name.is_empty():
		return String(_ui_text["default_name"]).format({"number": int(summary.get("slot", 0))})
	return player_name


func _all_slots_empty() -> bool:
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		if SaveManager.get_slot_summary(slot)["state"] != SaveManager.STATE_EMPTY:
			return false
	return true


func _load_ui_text() -> void:
	var data := DataLoader.load_dictionary(TEXT_PATH)
	var missing := PackedStringArray()
	for key: String in TEXT_KEYS:
		var value: Variant = data.get(key)
		_ui_text[key] = value if typeof(value) == TYPE_STRING else ""
		if typeof(value) != TYPE_STRING:
			missing.append(key)
	if not data.is_empty() and not missing.is_empty():
		push_error("TitleScreen: '%s' has no text for: %s." % [TEXT_PATH, ", ".join(missing)])
