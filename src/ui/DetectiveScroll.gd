class_name DetectiveScroll
extends CanvasLayer
## The Detective Scroll overlay on CanvasLayer 30 (CLAUDE.md section 3), with
## three parchment tabs:
## - Clues (data/chN/clues.json): icon, name, a short summary and the full
##   description. "Examine Again" reopens the clue's Potter's Eye close-up.
## - Suspects (data/chN/suspects.json): portrait (under the list), role, alibi
##   and our notes. A suspect appears once their "appears_when" flag holds (or
##   GameState unlocks them); each note appears by itself once its
##   "required_flag" holds.
## - Myth & History (data/chN/myths.json): the stories unlocked so far. Entries
##   not read yet have a gold dot, and the tab (and the HUD's Scroll button) a
##   red badge with how many.
##
## Two ways to open it:
## - Browse: J (toggle_scroll) or the HUD's Scroll button, in a room and outside
##   a conversation (GameUI opens it). J, Esc, Close or a click outside closes it.
## - Present: during a suspect conversation, the dialogue box's Clue button opens
##   it with [method open_for_presenting]. Only the Clues tab can be used: pick a
##   clue and press Present, or Back.
##
## The scroll's own interface text comes from data/ui/detective_scroll.json.
## It lives in the persistent GameUI (SceneRouter). DialogueManager finds it by
## [constant GROUP].

## Emitted when the scroll opens.
signal opened
## Emitted when the scroll closes.
signal closed
## Emitted when "Examine Again" is pressed (the scroll has already closed).
signal examine_requested(inspection_id: String)

enum Mode { CLOSED, BROWSE, PRESENT }
enum Tab { CLUES, SUSPECTS, MYTHS }

const GROUP := &"detective_scroll"
const TEXT_PATH := "res://data/ui/detective_scroll.json"
const TEXT_KEYS: PackedStringArray = [
	"title", "tab_clues", "tab_suspects", "tab_myths", "present_prompt", "present_button", "examine_button",
	"back_button", "close_button", "no_clues", "pick_a_clue", "no_suspects", "pick_a_suspect", "role_label",
	"alibi_label", "notes_label", "no_myths", "pick_a_myth", "kind_myth", "kind_history",
]
## Input actions (CLAUDE.md section 9).
const ACTION_TOGGLE := &"toggle_scroll"
const ACTION_CLOSE := &"pause_menu"
const ACTION_INTERACT := &"interact"
const ACTION_ADVANCE := &"advance_dialogue"
const FONT_SIZE := 8
const DETAIL_FONT_SIZE := 9
const TITLE_FONT_SIZE := 11
const CLUE_ICON_SIZE := Vector2i(24, 24)
## The detail area to the right of the list (x, y, width, height).
const DETAILS_RECT := Rect2(182, 63, 246, 154)
## The list's size; on the Suspects tab it is shorter, with the portrait below it.
const LIST_SIZE := Vector2(124, 154)
const SUSPECT_LIST_HEIGHT := 72.0
const META_ENTRY := &"entry_id"
const BADGE_COLOR := Color("d9452b")
const INK_HEX := "2a1a12"
const ACCENT_HEX := "7e3519"
const OLIVE_HEX := "4f6a26"
## A gold "not read yet" dot in front of new Myth & History entries.
const UNREAD_DOT := ["yyy", "yyy", "yyy"]

var mode: Mode = Mode.CLOSED
## The tab on screen (kept between visits).
var tab: Tab = Tab.CLUES

var _ui_text: Dictionary = {}
var _callback: Callable = Callable()
var _selected: Dictionary = {Tab.CLUES: "", Tab.SUSPECTS: "", Tab.MYTHS: ""}
var _entry_buttons: Array[Button] = []
var _entry_group: ButtonGroup
var _tab_group: ButtonGroup
var _tab_buttons: Dictionary = {}  # Tab -> Button
var _unread_icon: Texture2D
var _read_icon: Texture2D

@onready var _backdrop: ColorRect = %Backdrop
@onready var _sheet: TextureRect = %Sheet
@onready var _title: Label = %Title
@onready var _prompt: Label = %Prompt
@onready var _myth_badge: Label = %MythBadge
@onready var _list: VBoxContainer = %EntryList
@onready var _list_scroll: ScrollContainer = %ListScroll
@onready var _icon: TextureRect = %Icon
@onready var _portrait: PortraitFrame = %Portrait
@onready var _header: RichTextLabel = %Header
@onready var _details: RichTextLabel = %Details
@onready var _examine_button: Button = %ExamineButton
@onready var _present_button: Button = %PresentButton
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	add_to_group(GROUP)
	_load_ui_text()
	_sheet.texture = PixelUI.make_scroll(Vector2i(_sheet.size))
	_title.text = _ui_text["title"]
	_title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	_title.add_theme_color_override("font_color", PixelUI.TERRACOTTA_DARK)
	_prompt.add_theme_font_size_override("font_size", FONT_SIZE)
	_prompt.add_theme_color_override("font_color", PixelUI.INK)
	for label: RichTextLabel in [_header, _details]:
		for font_name: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
			label.add_theme_font_size_override(font_name, DETAIL_FONT_SIZE)
		label.add_theme_color_override("default_color", PixelUI.INK)
		label.bbcode_enabled = true
		label.scroll_active = true
		_style_scroll_bar(label.get_v_scroll_bar())
	# Settings > Readable font switches the prompt, the list and the reading text.
	for control: Control in [_prompt, _list, _header, _details]:
		GameFonts.register(control)
	_myth_badge.add_theme_font_size_override("font_size", FONT_SIZE)
	_myth_badge.add_theme_color_override("font_color", PixelUI.CREAM)
	_myth_badge.add_theme_stylebox_override("normal", PixelUI.make_box(BADGE_COLOR, PixelUI.INK, Vector4i(2, 0, 2, 0)))

	_tab_group = ButtonGroup.new()
	_tab_buttons = {Tab.CLUES: %ClueTab, Tab.SUSPECTS: %SuspectTab, Tab.MYTHS: %MythTab}
	var tab_keys := {Tab.CLUES: "tab_clues", Tab.SUSPECTS: "tab_suspects", Tab.MYTHS: "tab_myths"}
	for each_tab: Tab in _tab_buttons:
		var button: Button = _tab_buttons[each_tab]
		button.text = _ui_text[tab_keys[each_tab]]
		button.button_group = _tab_group
		_style_tab_button(button)
		button.pressed.connect(_switch_tab.bind(each_tab))
	(_tab_buttons[Tab.MYTHS] as Button).item_rect_changed.connect(_place_tab_badge)
	for button: Button in [_examine_button, _present_button, _back_button]:
		PixelUI.style_text_button(button, FONT_SIZE, true)
	_examine_button.pressed.connect(_on_examine_pressed)
	_present_button.pressed.connect(_on_present_pressed)
	_back_button.pressed.connect(close)
	_backdrop.gui_input.connect(_on_backdrop_gui_input)
	_entry_group = ButtonGroup.new()
	_style_scroll_bar((_list.get_parent() as ScrollContainer).get_v_scroll_bar())
	_unread_icon = PixelGlyph.make_texture(UNREAD_DOT)
	var spacer := Image.create(_unread_icon.get_width(), _unread_icon.get_height(), false, Image.FORMAT_RGBA8)
	spacer.fill(Color(0, 0, 0, 0))
	_read_icon = ImageTexture.create_from_image(spacer)

	GameState.flags_changed.connect(func(_flag: String, _value: Variant) -> void: _refresh_if_open())
	GameState.clues_changed.connect(_refresh_if_open)
	GameState.suspects_changed.connect(_refresh_if_open)
	GameState.myths_changed.connect(_on_myths_changed)
	GameState.state_reset.connect(_refresh_if_open)
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.CLOSED:
		return  # GameUI opens it with J
	if event.is_action_pressed(ACTION_TOGGLE) or event.is_action_pressed(ACTION_CLOSE):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed(ACTION_INTERACT) or event.is_action_pressed(ACTION_ADVANCE):
		get_viewport().set_input_as_handled()  # never reaches the room or the dialogue box


# --- Public API -----------------------------------------------------------------

## Opens the scroll to read, on the tab used last time. Ignored if it is already open.
func open_to_browse() -> void:
	if mode != Mode.CLOSED:
		return
	_open(Mode.BROWSE, tab)


## Opens the Clues tab so the player can pick a clue to present (the other tabs
## are switched off). [param callback] is called once with the chosen clue ID,
## or "" for Back.
func open_for_presenting(callback: Callable) -> void:
	if mode != Mode.CLOSED:
		close()
	_callback = callback
	_open(Mode.PRESENT, Tab.CLUES)


## Closes the scroll. In present mode this is "Back": the callback gets "".
func close() -> void:
	if mode == Mode.CLOSED:
		return
	_finish("")


## True while the scroll is on screen.
func is_open() -> bool:
	return mode != Mode.CLOSED


## Shows [param new_tab] (Tab.CLUES, SUSPECTS or MYTHS). In present mode only
## the Clues tab can be shown.
func open_tab(new_tab: Tab) -> void:
	if mode == Mode.PRESENT and new_tab != Tab.CLUES:
		return
	_switch_tab(new_tab)


## The clue currently highlighted on the Clues tab ("" if none).
func get_selected_clue() -> String:
	return String(_selected[Tab.CLUES]) if tab == Tab.CLUES else ""


## The entry highlighted on the current tab: a clue, suspect or myth ID ("" if none).
func get_selected_entry() -> String:
	return String(_selected[tab])


## The IDs listed on the current tab, top to bottom.
func get_entry_ids() -> Array[String]:
	var ids: Array[String] = []
	for button: Button in _entry_buttons:
		ids.append(String(button.get_meta(META_ENTRY, "")))
	return ids


## Highlights [param clue_id] on the Clues tab (if the player has it) and shows it.
func select_clue(clue_id: String) -> void:
	if tab != Tab.CLUES:
		_switch_tab(Tab.CLUES)
	select_entry(clue_id)


## Highlights [param entry_id] on the current tab (if it is listed) and shows it.
## On the Myth & History tab this marks the entry as read.
func select_entry(entry_id: String) -> void:
	for button: Button in _entry_buttons:
		if String(button.get_meta(META_ENTRY, "")) == entry_id:
			_press_only(_entry_buttons, button)
			_on_entry_selected(entry_id)
			return


## The text shown in the detail area (BBCode removed), for tests and tools.
func get_details_text() -> String:
	return "%s\n%s" % [_header.get_parsed_text(), _details.get_parsed_text()]


## True while "Examine Again" is offered for the selected clue.
func is_examine_available() -> bool:
	return _examine_button.visible and not _examine_button.disabled


# --- Opening and closing --------------------------------------------------------

func _open(new_mode: Mode, start_tab: Tab) -> void:
	mode = new_mode
	var presenting := mode == Mode.PRESENT
	_prompt.text = _ui_text["present_prompt"] if presenting else ""
	_present_button.text = _ui_text["present_button"]
	_examine_button.text = _ui_text["examine_button"]
	_back_button.text = _ui_text["back_button"] if presenting else _ui_text["close_button"]
	for each_tab: Tab in _tab_buttons:
		var button: Button = _tab_buttons[each_tab]
		button.disabled = presenting and each_tab != Tab.CLUES
	visible = true
	_switch_tab(start_tab, true)
	_update_tab_badge()
	opened.emit()


func _finish(clue_id: String) -> void:
	var callback := _callback
	_callback = Callable()
	mode = Mode.CLOSED
	visible = false
	_clear_list()
	closed.emit()
	if callback.is_valid():
		callback.call(clue_id)


# --- Tabs and lists -------------------------------------------------------------

func _switch_tab(new_tab: Tab, focus_list: bool = true) -> void:
	tab = new_tab
	var tabs: Array[Button] = []
	for each_tab: Tab in _tab_buttons:
		tabs.append(_tab_buttons[each_tab])
	_press_only(tabs, _tab_buttons[tab])
	_list_scroll.size = Vector2(LIST_SIZE.x, SUSPECT_LIST_HEIGHT if tab == Tab.SUSPECTS else LIST_SIZE.y)
	_build_list()
	var wanted := String(_selected[tab])
	var ids := get_entry_ids()
	if not ids.has(wanted):
		wanted = _first_unread_myth() if tab == Tab.MYTHS else ""
		if wanted.is_empty() and not ids.is_empty():
			wanted = ids[0]
	_selected[tab] = ""
	if wanted.is_empty():
		_show_details()
	else:
		select_entry(wanted)
	if focus_list and not _entry_buttons.is_empty():
		for button: Button in _entry_buttons:
			if button.button_pressed:
				button.grab_focus()
	elif focus_list:
		_back_button.grab_focus()


func _build_list() -> void:
	_clear_list()
	for entry_id: String in _list_ids(tab):
		var button := Button.new()
		PixelUI.style_text_button(button, FONT_SIZE)
		button.toggle_mode = true
		button.button_group = _entry_group
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # a wider readable font never spills
		button.set_meta(META_ENTRY, entry_id)
		button.add_theme_stylebox_override("pressed", PixelUI.make_box(PixelUI.GOLD, PixelUI.INK))
		button.add_theme_constant_override("h_separation", 3)
		match tab:
			Tab.CLUES:
				button.text = TextFormat.to_plain(GameData.get_clue_name(entry_id))
				button.icon = GameData.get_clue_icon(entry_id)
				button.custom_minimum_size.y = CLUE_ICON_SIZE.y + 2
			Tab.SUSPECTS:
				button.text = TextFormat.to_plain(String(GameData.get_suspect(entry_id).get("name", entry_id)))
			Tab.MYTHS:
				button.text = TextFormat.to_plain(GameData.get_myth_title(entry_id))
				button.icon = _unread_icon if GameState.is_myth_unread(entry_id) else _read_icon
		button.toggled.connect(_on_entry_toggled.bind(entry_id))
		button.focus_entered.connect(select_entry.bind(entry_id))
		button.pressed.connect(_on_entry_pressed.bind(entry_id))
		_list.add_child(button)
		_entry_buttons.append(button)


func _clear_list() -> void:
	for button: Button in _entry_buttons:
		_list.remove_child(button)
		button.queue_free()
	_entry_buttons.clear()


## The IDs [param for_tab] lists: clues found, suspects met (in file order),
## and myths unlocked.
func _list_ids(for_tab: Tab) -> Array[String]:
	var ids: Array[String] = []
	match for_tab:
		Tab.CLUES:
			ids.assign(GameState.clues)
		Tab.SUSPECTS:
			for suspect_id: String in GameData.get_suspect_ids():
				if _is_suspect_known(suspect_id):
					ids.append(suspect_id)
			for suspect_id: Variant in GameState.suspects:
				if not ids.has(String(suspect_id)) and GameData.has_suspect(String(suspect_id)):
					ids.append(String(suspect_id))
		Tab.MYTHS:
			ids.assign(GameState.myths)
	return ids


func _is_suspect_known(suspect_id: String) -> bool:
	if GameState.suspects.has(suspect_id):
		return true
	var appears_when := String(GameData.get_suspect(suspect_id).get("appears_when", "")).strip_edges()
	return not appears_when.is_empty() and GameState.check_condition(appears_when)


func _first_unread_myth() -> String:
	for myth_id: String in GameState.myths:
		if GameState.is_myth_unread(myth_id):
			return myth_id
	return ""


func _on_entry_toggled(pressed: bool, entry_id: String) -> void:
	if pressed:
		_on_entry_selected(entry_id)


func _on_entry_selected(entry_id: String) -> void:
	_selected[tab] = entry_id
	_show_details()
	if tab == Tab.MYTHS:
		GameState.mark_myth_read(entry_id)  # the dot and badges go away


## Clicking (or Enter on) a clue in present mode moves on to the Present button.
func _on_entry_pressed(entry_id: String) -> void:
	if mode == Mode.PRESENT and _selected[Tab.CLUES] == entry_id and not _present_button.has_focus():
		_present_button.grab_focus()


# --- Details --------------------------------------------------------------------

func _show_details() -> void:
	var entry_id := String(_selected[tab])
	_icon.visible = false
	_portrait.clear()
	match tab:
		Tab.CLUES:
			_show_clue(entry_id)
		Tab.SUSPECTS:
			_show_suspect(entry_id)
		Tab.MYTHS:
			_show_myth(entry_id)
	_header.scroll_to_line(0)
	_details.scroll_to_line(0)
	var presenting := mode == Mode.PRESENT
	_present_button.visible = presenting
	_present_button.disabled = String(_selected[Tab.CLUES]).is_empty()
	_examine_button.visible = mode == Mode.BROWSE and tab == Tab.CLUES and not GameData.get_clue_inspection(entry_id).is_empty()
	_layout_buttons()


func _show_clue(clue_id: String) -> void:
	if clue_id.is_empty():
		_place_text(Rect2(DETAILS_RECT.position, Vector2(DETAILS_RECT.size.x, 0)), DETAILS_RECT)
		_header.text = ""
		_details.text = _ui_text["no_clues"] if _entry_buttons.is_empty() else _ui_text["pick_a_clue"]
		return
	_icon.texture = GameData.get_clue_icon(clue_id)
	_icon.size = Vector2(CLUE_ICON_SIZE)
	_icon.visible = true
	var beside := Vector2(CLUE_ICON_SIZE.x + 4, 0)
	_place_text(
		Rect2(DETAILS_RECT.position + beside, Vector2(DETAILS_RECT.size.x - beside.x, CLUE_ICON_SIZE.y + 4)),
		Rect2(DETAILS_RECT.position + Vector2(0, CLUE_ICON_SIZE.y + 6), DETAILS_RECT.size - Vector2(0, CLUE_ICON_SIZE.y + 6))
	)
	var summary := GameData.get_clue_summary(clue_id)
	_header.text = "[b]%s[/b]%s" % [
		TextFormat.to_bbcode(GameData.get_clue_name(clue_id)),
		"\n[color=#%s][i]%s[/i][/color]" % [ACCENT_HEX, TextFormat.to_bbcode(summary)] if not summary.is_empty() else "",
	]
	_details.text = TextFormat.to_bbcode(GameData.get_clue_description(clue_id))


func _show_suspect(suspect_id: String) -> void:
	if suspect_id.is_empty():
		_place_text(Rect2(DETAILS_RECT.position, Vector2(DETAILS_RECT.size.x, 0)), DETAILS_RECT)
		_header.text = ""
		_details.text = _ui_text["no_suspects"] if _entry_buttons.is_empty() else _ui_text["pick_a_suspect"]
		return
	var suspect := GameData.get_suspect(suspect_id)
	var display_name := TextFormat.to_plain(String(suspect.get("name", suspect_id)))
	_portrait.show_character(String(suspect.get("portrait", suspect_id)), display_name)
	_portrait.set_active(true, false)
	_place_text(Rect2(DETAILS_RECT.position, Vector2(DETAILS_RECT.size.x, 0)), DETAILS_RECT)
	_header.text = ""
	var lines := PackedStringArray()
	for note: Dictionary in get_visible_notes(suspect_id):
		lines.append("- " + TextFormat.to_bbcode(String(note.get("text", ""))))
	_details.text = "[b]%s[/b]\n[color=#%s][b]%s:[/b][/color] %s\n[color=#%s][b]%s:[/b][/color] %s\n[color=#%s][b]%s[/b][/color]\n%s" % [
		TextFormat.to_bbcode(String(suspect.get("name", suspect_id))),
		ACCENT_HEX, _ui_text["role_label"], TextFormat.to_bbcode(String(suspect.get("role", ""))),
		ACCENT_HEX, _ui_text["alibi_label"], TextFormat.to_bbcode(String(suspect.get("alibi", ""))),
		ACCENT_HEX, _ui_text["notes_label"], "\n".join(lines),
	]


func _show_myth(myth_id: String) -> void:
	if myth_id.is_empty():
		_place_text(Rect2(DETAILS_RECT.position, Vector2(DETAILS_RECT.size.x, 0)), DETAILS_RECT)
		_header.text = ""
		_details.text = _ui_text["no_myths"] if _entry_buttons.is_empty() else _ui_text["pick_a_myth"]
		return
	_place_text(
		Rect2(DETAILS_RECT.position, Vector2(DETAILS_RECT.size.x, 26)),
		Rect2(DETAILS_RECT.position + Vector2(0, 27), DETAILS_RECT.size - Vector2(0, 27))
	)
	var is_history := GameData.get_myth_kind(myth_id) == GameData.MYTH_KIND_HISTORY
	_header.text = "[color=#%s][b]%s[/b][/color]\n[b]%s[/b]" % [
		OLIVE_HEX if is_history else ACCENT_HEX,
		(_ui_text["kind_history"] if is_history else _ui_text["kind_myth"]).to_upper(),
		TextFormat.to_bbcode(GameData.get_myth_title(myth_id)),
	]
	_details.text = TextFormat.to_bbcode(GameData.get_myth_text(myth_id))


## The suspect's notes the player has unlocked so far, in file order: notes with
## no required_flag, notes whose required_flag holds, and notes GameState unlocked.
static func get_visible_notes(suspect_id: String) -> Array[Dictionary]:
	var notes: Array[Dictionary] = []
	for note: Dictionary in GameData.get_suspect(suspect_id).get("notes", []):
		var condition := String(note.get("required_flag", ""))
		if GameState.check_condition(condition) or GameState.has_suspect_note(suspect_id, String(note.get("id", ""))):
			notes.append(note)
	return notes


func _place_text(header_rect: Rect2, body_rect: Rect2) -> void:
	_header.visible = header_rect.size.y > 0.0
	_header.position = header_rect.position
	_header.size = header_rect.size
	_details.position = body_rect.position
	_details.size = body_rect.size


# --- Buttons --------------------------------------------------------------------

## Close / Back sits at the bottom right; Present and Examine Again (when shown)
## line up to its left.
func _layout_buttons() -> void:
	var right_edge := _sheet.position.x + _sheet.size.x - 20.0
	var y := _sheet.position.y + _sheet.size.y - 35.0
	var x := right_edge
	for button: Button in [_back_button, _present_button, _examine_button]:
		button.size = Vector2.ZERO
		button.size = button.get_combined_minimum_size() + Vector2(8, 0)
		if not button.visible:
			continue
		x -= button.size.x
		button.position = Vector2(x, y)
		x -= 4.0


func _on_present_pressed() -> void:
	var clue_id := String(_selected[Tab.CLUES])
	if mode == Mode.PRESENT and not clue_id.is_empty():
		_finish(clue_id)


func _on_examine_pressed() -> void:
	var inspection_id := GameData.get_clue_inspection(String(_selected[Tab.CLUES]))
	if mode != Mode.BROWSE or inspection_id.is_empty():
		return
	_finish("")
	examine_requested.emit(inspection_id)


## A click outside the sheet closes the scroll (Back, when presenting).
func _on_backdrop_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_backdrop.accept_event()
		if not Rect2(_sheet.position, _sheet.size).has_point(click.position):
			close()


# --- Live updates ---------------------------------------------------------------

## Something changed while the scroll is open (for example a flag from the
## debug console): rebuild the list, keeping the selection.
func _refresh_if_open() -> void:
	if mode == Mode.CLOSED:
		return
	var had_focus := false
	for button: Button in _entry_buttons:
		had_focus = had_focus or button.has_focus()
	_switch_tab(tab, had_focus)
	_update_tab_badge()


func _on_myths_changed() -> void:
	if mode == Mode.CLOSED:
		return
	if tab == Tab.MYTHS and get_entry_ids() != _list_ids(Tab.MYTHS):
		_refresh_if_open()
		return
	for button: Button in _entry_buttons:  # just update the gold dots
		if tab == Tab.MYTHS:
			button.icon = _unread_icon if GameState.is_myth_unread(String(button.get_meta(META_ENTRY, ""))) else _read_icon
	_update_tab_badge()


## The red number on the Myth & History tab: how many entries are unread.
func _update_tab_badge() -> void:
	var unread := GameState.get_unread_myth_count()
	_myth_badge.visible = unread > 0 and is_open()
	_myth_badge.text = str(unread)
	_myth_badge.size = Vector2.ZERO
	_myth_badge.size = _myth_badge.get_combined_minimum_size()
	_place_tab_badge()


## Puts the badge on the Myth & History tab's top-right corner (again whenever
## the tab row is laid out).
func _place_tab_badge() -> void:
	var myth_tab: Button = _tab_buttons[Tab.MYTHS]
	var tabs_row := myth_tab.get_parent() as Control
	var corner := tabs_row.position + myth_tab.position + Vector2(myth_tab.size.x, 0)
	_myth_badge.position = (corner - Vector2(_myth_badge.size.x * 0.5 + 1.0, 4.0)).round()


## Shows [param chosen] as the pressed one of [param buttons] without emitting
## signals (set_pressed_no_signal alone leaves the group's other buttons pressed).
static func _press_only(buttons: Array[Button], chosen: Button) -> void:
	for button: Button in buttons:
		button.set_pressed_no_signal(button == chosen)


## A slim parchment scroll bar with a terracotta grip.
static func _style_scroll_bar(bar: VScrollBar) -> void:
	var track := PixelUI.make_box(PixelUI.PARCHMENT_SHADE, Color(0, 0, 0, 0), Vector4i(1, 0, 1, 0))
	var grip := PixelUI.make_box(PixelUI.TERRACOTTA, PixelUI.INK, Vector4i(1, 0, 1, 0))
	var grip_hover := PixelUI.make_box(PixelUI.GOLD, PixelUI.INK, Vector4i(1, 0, 1, 0))
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	bar.add_theme_stylebox_override("grabber", grip)
	bar.add_theme_stylebox_override("grabber_highlight", grip_hover)
	bar.add_theme_stylebox_override("grabber_pressed", grip_hover)
	bar.custom_minimum_size.x = 4


func _style_tab_button(button: Button) -> void:
	var normal := PixelUI.make_box(PixelUI.PARCHMENT_SHADE, PixelUI.INK, Vector4i(5, 1, 5, 1))
	var hover := PixelUI.make_box(PixelUI.PARCHMENT_LIGHT, PixelUI.INK, Vector4i(5, 1, 5, 1))
	var pressed := PixelUI.make_box(PixelUI.TERRACOTTA, PixelUI.INK, Vector4i(5, 1, 5, 1))
	var disabled := PixelUI.make_box(PixelUI.PARCHMENT, PixelUI.INK_FADED, Vector4i(5, 1, 5, 1))
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", PixelUI.make_box(Color(0, 0, 0, 0), PixelUI.GOLD))
	button.add_theme_font_size_override("font_size", FONT_SIZE)
	button.add_theme_color_override("font_color", PixelUI.INK)
	button.add_theme_color_override("font_hover_color", PixelUI.TERRACOTTA_DARK)
	button.add_theme_color_override("font_pressed_color", PixelUI.CREAM)
	button.add_theme_color_override("font_hover_pressed_color", PixelUI.CREAM)
	button.add_theme_color_override("font_focus_color", PixelUI.INK)
	button.add_theme_color_override("font_disabled_color", PixelUI.INK_FADED)
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW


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
