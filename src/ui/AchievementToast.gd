class_name AchievementToast
extends CanvasLayer
## The "Achievement unlocked!" banner (Stage 6), on CanvasLayer 10 with the HUD
## (CLAUDE.md section 3), in the persistent GameUI.
##
## A small parchment card slides down at the top middle of the screen, under the
## HUD's own notes: a laurel wreath (or art/ui/ui_ach_<id>.png), the heading
## from data/ui/hud.json and the achievement's name from data/achievements.json.
## A warm chime plays and a few gold sparkles pop. Unlocks wait their turn: a
## card only shows while the room is clear (no conversation, overlay, menu or
## fade, see [member can_show]) and they queue up one after another.

## Emitted when a card appears.
signal shown(achievement_id: String)

const ICON_SIZE := Vector2i(16, 16)
const TOP := 22.0
const SLIDE_PIXELS := 30.0
const SLIDE_SECONDS := 0.3
const STAY_SECONDS := 3.6
const HEADING_FONT_SIZE := 8
const NAME_FONT_SIZE := 9
const MAX_WIDTH := 220.0
## A laurel wreath tied with a gold ribbon.
const LAUREL_GLYPH := [
	"..l.......l..",
	".lg.......gl.",
	"lg.........gl",
	"gl.........lg",
	"lg.........gl",
	"gl.........lg",
	".gl.......lg.",
	"..gl.....lg..",
	"...glg.glg...",
	".....yyy.....",
	"....yy.yy....",
	"...y.....y...",
]

## Returns true when a card may appear now. GameUI sets it; until then cards
## wait.
var can_show: Callable

var _queue: Array[String] = []
var _current: String = ""
var _left: float = 0.0
var _card: PanelContainer
var _icon: TextureRect
var _heading: Label
var _name: Label
var _tween: Tween


func _ready() -> void:
	_build()
	AchievementManager.achievement_unlocked.connect(_on_achievement_unlocked)
	GameState.state_reset.connect(clear)


func _process(delta: float) -> void:
	if not _current.is_empty():
		_left -= delta
		if _left <= 0.0:
			_hide_card()
		return
	if not _queue.is_empty() and can_show.is_valid() and bool(can_show.call()):
		_show_card(_queue.pop_front())


## Adds [param achievement_id]'s card to the queue.
func queue_card(achievement_id: String) -> void:
	if not _queue.has(achievement_id) and achievement_id != _current:
		_queue.append(achievement_id)


## Forgets the waiting cards and hides the one on screen (a new or loaded game).
func clear() -> void:
	_queue.clear()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_current = ""
	_card.visible = false


## The achievement whose card is on screen ("" if none).
func get_current() -> String:
	return _current


## How many cards are waiting.
func get_queue_size() -> int:
	return _queue.size()


func _build() -> void:
	_card = PanelContainer.new()
	_card.name = "Card"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", PixelUI.make_box(PixelUI.PARCHMENT, PixelUI.INK, Vector4i(5, 3, 7, 3)))
	add_child(_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(row)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(ICON_SIZE)
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icon)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lines)
	_heading = Label.new()
	_heading.text = GameData.get_ui_text("hud", "achievement_heading")
	_heading.add_theme_font_size_override("font_size", HEADING_FONT_SIZE)
	_heading.add_theme_color_override("font_color", PixelUI.OLIVE)
	lines.add_child(_heading)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", NAME_FONT_SIZE)
	_name.add_theme_color_override("font_color", PixelUI.INK)
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lines.add_child(_name)
	_card.visible = false


func _show_card(achievement_id: String) -> void:
	var info := AchievementManager.get_achievement(achievement_id)
	if info.is_empty():
		return
	_current = achievement_id
	_left = STAY_SECONDS
	_icon.texture = PixelGlyph.art_or_glyph(String(info["icon_path"]), LAUREL_GLYPH)
	_name.text = TextFormat.to_plain(String(info["name"]))
	_name.custom_minimum_size = Vector2.ZERO
	_card.size = Vector2.ZERO
	var card_size := _card.get_combined_minimum_size()
	if card_size.x > MAX_WIDTH:
		_name.custom_minimum_size.x = MAX_WIDTH - (card_size.x - _name.get_combined_minimum_size().x)
		card_size.x = MAX_WIDTH
	_card.size = card_size
	var screen_width := float(ProjectSettings.get_setting("display/window/size/viewport_width", 480))
	var x := roundf((screen_width - card_size.x) * 0.5)
	_card.position = Vector2(x, TOP - SLIDE_PIXELS)
	_card.visible = true
	_slide_to(TOP)
	AudioManager.play_ui(AudioManager.SOUND_ACHIEVEMENT)
	SparkleBurst.spawn(_card, Vector2(float(ICON_SIZE.x) * 0.5 + 5.0, card_size.y * 0.5), SparkleBurst.GOLD, 10, 18.0)
	print("[Achievements] Toast: %s" % achievement_id)
	shown.emit(achievement_id)


func _hide_card() -> void:
	_current = ""
	_slide_to(TOP - SLIDE_PIXELS - 10.0, true)


## Moves the card in whole pixels (CLAUDE.md section 3).
func _slide_to(target_y: float, hide_after: bool = false) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var start_y := _card.position.y
	_tween = create_tween()
	_tween.tween_method(func(y: float) -> void: _card.position.y = roundf(y), start_y, target_y, SLIDE_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if hide_after:
		_tween.tween_callback(func() -> void: _card.visible = false)


func _on_achievement_unlocked(achievement_id: String) -> void:
	queue_card(achievement_id)
