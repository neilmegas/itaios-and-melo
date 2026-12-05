class_name ChapterComplete
extends CanvasLayer
## The "Chapter complete!" banner: a parchment scroll with the chapter's
## number and title, Itaios and Melo side by side in two identical portrait
## frames (equal partners, CLAUDE.md section 6), how many clues and stories were
## found, the time played, and two buttons: Keep exploring and Play again.
## Since Stage 8, when the next chapter exists (its data/chN/chapter.json names a
## first_room), a third button, "On to Chapter N!", starts it.
## Runs on CanvasLayer 40 (menus, CLAUDE.md section 3), in the persistent GameUI.
##
## GameUI shows it once, when the chapter's complete_flag (data/chN/chapter.json)
## becomes set and no conversation or overlay is open any more. Text comes from
## data/ui/chapter_complete.json.

## Emitted when the banner opens.
signal opened
## Emitted when it closes, for any reason.
signal closed
## Emitted when the player picks Play again (GameUI starts a fresh game).
signal play_again_requested
## Emitted when the player picks "On to Chapter N!" (Stage 8). GameUI takes the
## partners to [param chapter]'s first room.
signal next_chapter_requested(chapter: String)

const TEXT_PATH := "res://data/ui/chapter_complete.json"
const TEXT_KEYS: PackedStringArray = [
	"heading", "clues", "myths", "time", "next", "next_ready", "next_chapter", "next_teaser", "keep_exploring",
	"play_again",
]
const SCROLL_SIZE := Vector2i(300, 226)
const ACTION_CLOSE := &"pause_menu"
const HEADING_FONT_SIZE := 13
const TITLE_FONT_SIZE := 10
const FONT_SIZE := 9
const BUTTON_FONT_SIZE := 9
const PARTNER_EXPRESSION := "happy"
## Button places (Dim coordinates): two buttons, or three with "On to Chapter N!" in the middle.
const TWO_BUTTONS: Array[Vector2] = [Vector2(146, 202), Vector2(244, 202)]
const THREE_BUTTONS: Array[Vector2] = [Vector2(98, 202), Vector2(195, 202), Vector2(292, 202)]
const SPARKLE_SPOTS: Array[Vector2] = [
	Vector2(142, 118), Vector2(338, 118), Vector2(240, 46), Vector2(120, 210), Vector2(360, 210),
]

var _ui_text: Dictionary = {}
var _chapter: String = ""
var _next_chapter: String = ""  # the chapter "On to Chapter N!" starts ("" if none)

@onready var _dim: ColorRect = %Dim
@onready var _scroll: TextureRect = %Scroll
@onready var _heading: Label = %Heading
@onready var _title: Label = %ChapterTitle
@onready var _left: PortraitFrame = %LeftPortrait
@onready var _right: PortraitFrame = %RightPortrait
@onready var _clues: Label = %Clues
@onready var _myths: Label = %Myths
@onready var _time: Label = %Time
@onready var _next: Label = %Next
@onready var _keep_button: Button = %KeepButton
@onready var _again_button: Button = %AgainButton
@onready var _next_button: Button = %NextButton


func _ready() -> void:
	_load_ui_text()
	_scroll.texture = PixelUI.make_scroll(SCROLL_SIZE)
	_heading.add_theme_font_size_override("font_size", HEADING_FONT_SIZE)
	_heading.add_theme_color_override("font_color", PixelUI.TERRACOTTA_DARK)
	_title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	_title.add_theme_color_override("font_color", PixelUI.INK)
	for label: Label in [_clues, _myths, _time]:
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		label.add_theme_color_override("font_color", PixelUI.INK)
	_next.add_theme_font_size_override("font_size", FONT_SIZE)
	_next.add_theme_color_override("font_color", PixelUI.OLIVE)
	_keep_button.text = _ui_text["keep_exploring"]
	_again_button.text = _ui_text["play_again"]
	for button: Button in [_keep_button, _again_button, _next_button]:
		PixelUI.style_text_button(button, BUTTON_FONT_SIZE, true)
		button.focus_mode = Control.FOCUS_NONE
	_keep_button.pressed.connect(close)
	_again_button.pressed.connect(_on_play_again_pressed)
	_next_button.pressed.connect(_on_next_chapter_pressed)
	_next_button.visible = false
	_dim.gui_input.connect(_on_dim_gui_input)
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(ACTION_CLOSE):
		get_viewport().set_input_as_handled()
		close()


## Shows the banner for [param chapter] ("ch1"...), with the current totals.
func show_chapter(chapter: String) -> void:
	_chapter = chapter
	var info := GameData.get_chapter_info(chapter)
	_heading.text = String(_ui_text["heading"]).format({"number": int(info.get("number", 0))})
	_title.text = TextFormat.to_plain(String(info.get("title", "")))
	var clue_ids := GameData.get_chapter_clue_ids(chapter)
	var myth_ids := GameData.get_chapter_myth_ids(chapter)
	_clues.text = String(_ui_text["clues"]).format({"found": _count_found(clue_ids, GameState.clues), "total": clue_ids.size()})
	_myths.text = String(_ui_text["myths"]).format({"found": _count_found(myth_ids, GameState.myths), "total": myth_ids.size()})
	_time.text = String(_ui_text["time"]).format({"time": format_time(GameState.playtime_seconds)})
	_show_next_chapter(chapter, int(info.get("number", 0)))
	_left.show_character("itaios", GameData.get_speaker_name("itaios"), PARTNER_EXPRESSION)
	_right.show_character("melo", GameData.get_speaker_name("melo"), PARTNER_EXPRESSION)
	_left.set_active(true, false)
	_right.set_active(true, false)
	visible = true
	AudioManager.play_ui(AudioManager.SOUND_CHAPTER_COMPLETE)
	for spot: Vector2 in SPARKLE_SPOTS:
		SparkleBurst.spawn(_dim, spot, SparkleBurst.GOLD, 12, 24.0)
	print("[Chapter] '%s' complete." % chapter)
	opened.emit()


## Closes the banner (Keep exploring, Esc).
func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


## True while the banner is on screen.
func is_open() -> bool:
	return visible


## The chapter on the banner ("" if closed).
func get_chapter() -> String:
	return _chapter if visible else ""


## The chapter "On to Chapter N!" would start ("" if the button is hidden).
func get_next_chapter() -> String:
	return _next_chapter if visible else ""


## Stage 8: offers the next chapter when it exists (its chapter.json names a
## first_room that is a real room), otherwise says the partners will return.
func _show_next_chapter(chapter: String, number: int) -> void:
	_next_chapter = ""
	var next := GameData.get_next_chapter(chapter)
	var next_info := GameData.get_chapter_info(next) if not next.is_empty() else {}
	var first_room := String(next_info.get("first_room", ""))
	if not first_room.is_empty() and GameData.has_room(first_room):
		_next_chapter = next
	var next_number := int(next_info.get("number", number + 1))
	var teaser := TextFormat.to_plain(String(GameData.get_chapter_info(chapter).get("next_title", "")))
	if _next_chapter.is_empty() and not teaser.is_empty():
		# Stage 9: the next chapter is not built yet, but its name is known.
		_next.text = String(_ui_text["next_teaser"]).format({"next": number + 1, "title": teaser})
	elif _next_chapter.is_empty():
		_next.text = String(_ui_text["next"]).format({"next": number + 1})
	else:
		_next.text = String(_ui_text["next_ready"]).format({
			"next": next_number, "title": TextFormat.to_plain(String(next_info.get("title", ""))),
		})
		_next_button.text = String(_ui_text["next_chapter"]).format({"next": next_number})
	_next_button.visible = not _next_chapter.is_empty()
	var spots: Array[Vector2] = TWO_BUTTONS if _next_chapter.is_empty() else THREE_BUTTONS
	var buttons: Array[Button] = [_keep_button, _again_button]
	if not _next_chapter.is_empty():
		buttons = [_keep_button, _next_button, _again_button]
	for i in buttons.size():
		buttons[i].position = spots[i]


## "m:ss" (or "h:mm:ss" past an hour) for [param seconds].
static func format_time(seconds: float) -> String:
	var total := maxi(0, floori(seconds))
	var hours := floori(float(total) / 3600.0)
	var minutes := floori(float(total % 3600) / 60.0)
	if hours > 0:
		return "%d:%02d:%02d" % [hours, minutes, total % 60]
	return "%d:%02d" % [minutes, total % 60]


func _count_found(ids: Array[String], found: Array[String]) -> int:
	var count := 0
	for id: String in ids:
		if found.has(id):
			count += 1
	return count


func _on_play_again_pressed() -> void:
	close()
	play_again_requested.emit()


func _on_next_chapter_pressed() -> void:
	var chapter := _next_chapter
	if chapter.is_empty():
		return
	close()
	next_chapter_requested.emit(chapter)


## Clicks outside the scroll do nothing (the buttons decide), but never reach the room.
func _on_dim_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_dim.accept_event()


func _load_ui_text() -> void:
	var data := DataLoader.load_dictionary(TEXT_PATH)
	var missing := PackedStringArray()
	for key: String in TEXT_KEYS:
		var value: Variant = data.get(key)
		_ui_text[key] = value if typeof(value) == TYPE_STRING else ""
		if typeof(value) != TYPE_STRING:
			missing.append(key)
	if not data.is_empty() and not missing.is_empty():
		push_error("ChapterComplete: '%s' has no text for: %s." % [TEXT_PATH, ", ".join(missing)])
