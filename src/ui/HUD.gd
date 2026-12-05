class_name HUD
extends CanvasLayer
## Buttons that stay on screen while playing. Runs on CanvasLayer 10 (CLAUDE.md section 3).
##
## - Top left: the City Map button (M) and the Detective Scroll button (J). The
##   Scroll button wears a small red badge with the number of unread Myth &
##   History entries.
## - Top right: the Melo button. Left-click = a hint (H), right-click = Driada
##   Sense (Tab). Three small pips under it show how many hints she has
##   given for the current objective (they empty again when progress is made).
## - The top-right corner: the Settings gear (Esc), since Stage 6.
## - A "toast" note at the top middle for clues and myths found outside a
##   conversation ([method show_toast]).
##
## Icons: art/ui/ui_hud_map.png, ui_hud_scroll.png, ui_hud_melo.png and ui_hud_settings.png, or
## built-in pixel glyphs while they are missing. Hover labels come from data/ui/hud.json.
## The whole HUD hides during conversations (group hide_during_dialogue, set by GameUI).

## Emitted when the player clicks the map button.
signal map_requested()
## Emitted when the player clicks the Detective Scroll button.
signal scroll_requested()
## Emitted when the player left-clicks the Melo button.
signal hint_requested()
## Emitted when the player right-clicks the Melo button.
signal sense_requested()
## Emitted when the player clicks the Settings gear (Stage 6).
signal settings_requested()

const MAP_ICON_PATH := "res://art/ui/ui_hud_map.png"
const SCROLL_ICON_PATH := "res://art/ui/ui_hud_scroll.png"
const MELO_ICON_PATH := "res://art/ui/ui_hud_melo.png"
const SETTINGS_ICON_PATH := "res://art/ui/ui_hud_settings.png"
## A rolled-out map of Athens: parchment, a blue sea, a red route, a gold pin.
const MAP_GLYPH := [
	"nn..........nn",
	"nppppppppppppn",
	"nppppppyyppppn",
	"nppppppyypppbn",
	"npprrppprpppbn",
	"nppprprrppbbbn",
	"nppppprpppbbbn",
	"npggpprppbbbbn",
	"nggggrpppbbbbn",
	"npggpppppbbbbn",
	"nppppppppppppn",
	"nn..........nn",
]
## The Detective Scroll: parchment between two wooden rods with gold ends.
const SCROLL_GLYPH := [
	"ynnnnnnnnnny",
	".pppppppppp.",
	".pkkkkkkkpp.",
	".pppppppppp.",
	".pkkkkkpppp.",
	".pppppppppp.",
	".pkkkkkkkpp.",
	".pppppppppp.",
	".pkkkppptpp.",
	".pppppppppp.",
	"ynnnnnnnnnny",
]
## Melo: honey-blonde curls, olive-leaf wings and a leafy dress.
const MELO_GLYPH := [
	"gl...yyyy...lg",
	"ggl.yyyyyy.lgg",
	"gggyywwwwyyggg",
	".ggywkwwkwygg.",
	"..gywwwwwwyg..",
	"..lyywrrwyyl..",
	"...yywwwwyy...",
	"....gggggg....",
	"...gggggggg...",
	"..gggggggggg..",
]
## A small gold gear with a dark hub (Settings).
const SETTINGS_GLYPH := [
	"....yy....",
	".yy.yy.yy.",
	".yyyyyyyy.",
	"..yyddyy..",
	"yyyd..dyyy",
	"yyyd..dyyy",
	"..yyddyy..",
	".yyyyyyyy.",
	".yy.yy.yy.",
	"....yy....",
]
## How far (whole pixels) a button hops up while hovered.
const HOVER_HOP := 1
const MARGIN := 5
const BUTTON_GAP := 3
const BADGE_COLOR := Color("d9452b")
const BADGE_FONT_SIZE := 8
const PIP_SIZE := 2
const PIP_GAP := 3
const PIP_ON := Color("ffd45e")
const PIP_OFF := Color(0.16, 0.1, 0.07, 0.55)
const TOAST_SECONDS := 2.8
const TOAST_FONT_SIZE := 8
const TOAST_TOP := 5.0
## The toast keeps clear of the corner buttons.
const TOAST_MAX_WIDTH := 300.0

@onready var _map_button: TextureButton = $MapButton
@onready var _scroll_button: TextureButton = $ScrollButton
@onready var _scroll_badge: Label = $ScrollBadge
@onready var _melo_button: TextureButton = $MeloButton
@onready var _settings_button: TextureButton = $SettingsButton
@onready var _pips: Control = $HintPips
@onready var _toast: PanelContainer = $Toast
@onready var _toast_label: Label = $Toast/Label

var _bases: Dictionary = {}  # TextureButton -> resting position
var _hint_tier: int = 0
var _toast_queue: PackedStringArray = PackedStringArray()
var _toast_left: float = 0.0


func _ready() -> void:
	_setup_button(_map_button, PixelGlyph.art_or_glyph(MAP_ICON_PATH, MAP_GLYPH), "map_button")
	_setup_button(_scroll_button, PixelGlyph.art_or_glyph(SCROLL_ICON_PATH, SCROLL_GLYPH), "scroll_button")
	_setup_button(_melo_button, PixelGlyph.art_or_glyph(MELO_ICON_PATH, MELO_GLYPH), "melo_button")
	_setup_button(_settings_button, PixelGlyph.art_or_glyph(SETTINGS_ICON_PATH, SETTINGS_GLYPH), "settings_button")
	_layout()
	_map_button.pressed.connect(func() -> void: map_requested.emit())
	_scroll_button.pressed.connect(func() -> void: scroll_requested.emit())
	_melo_button.gui_input.connect(_on_melo_gui_input)
	_settings_button.pressed.connect(func() -> void: settings_requested.emit())

	_scroll_badge.add_theme_font_size_override("font_size", BADGE_FONT_SIZE)
	_scroll_badge.add_theme_color_override("font_color", PixelUI.CREAM)
	_scroll_badge.add_theme_stylebox_override("normal", PixelUI.make_box(BADGE_COLOR, PixelUI.INK, Vector4i(2, 0, 2, 0)))
	_scroll_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scroll_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pips.draw.connect(_draw_pips)

	_toast.add_theme_stylebox_override("panel", PixelUI.make_box(PixelUI.PARCHMENT, PixelUI.INK, Vector4i(5, 2, 5, 2)))
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.add_theme_font_size_override("font_size", TOAST_FONT_SIZE)
	_toast_label.add_theme_color_override("font_color", PixelUI.INK)
	_toast.visible = false

	GameState.myths_changed.connect(_update_badge)
	GameState.state_reset.connect(_update_badge)
	_update_badge()


func _process(delta: float) -> void:
	if not _toast.visible:
		return
	_toast_left -= delta
	if _toast_left <= 0.0:
		_toast.visible = false
		_show_next_toast()


## Shows a short note at the top of the screen, for example "New clue in the
## Scroll: Purple Thread". Notes queue up and show one after another.
func show_toast(text: String) -> void:
	if text.is_empty():
		return
	_toast_queue.append(text)
	if not _toast.visible:
		_show_next_toast()


## The note on screen now ("" if none).
func get_toast_text() -> String:
	return _toast_label.text if _toast.visible else ""


## Lights [param given] of the three hint pips (0 = none given yet).
func set_hint_pips(given: int) -> void:
	_hint_tier = clampi(given, 0, GameData.HINT_TIER_COUNT)
	_pips.queue_redraw()


## How many hint pips are lit.
func get_hint_pips() -> int:
	return _hint_tier


## The number on the Scroll button's badge (0 = no badge).
func get_badge_count() -> int:
	return int(_scroll_badge.text) if _scroll_badge.visible else 0


func _setup_button(button: TextureButton, texture: Texture2D, label_key: String) -> void:
	button.texture_normal = texture
	button.size = texture.get_size()
	button.focus_mode = Control.FOCUS_NONE
	button.set_meta(GameUI.META_CURSOR_LABEL, GameData.get_ui_text("hud", label_key))
	button.mouse_entered.connect(_set_hover.bind(button, true))
	button.mouse_exited.connect(_set_hover.bind(button, false))


## Map and Scroll at the top left; the Settings gear in the top-right corner
## with Melo beside it; pips under Melo.
func _layout() -> void:
	var screen_width := float(ProjectSettings.get_setting("display/window/size/viewport_width", 480))
	_map_button.position = Vector2(MARGIN, MARGIN)
	_scroll_button.position = Vector2(_map_button.position.x + _map_button.size.x + BUTTON_GAP, MARGIN)
	_settings_button.position = Vector2(screen_width - MARGIN - _settings_button.size.x, MARGIN)
	_melo_button.position = Vector2(_settings_button.position.x - BUTTON_GAP - 2 - _melo_button.size.x, MARGIN)
	for button: TextureButton in [_map_button, _scroll_button, _melo_button, _settings_button]:
		_bases[button] = button.position
	var pips_width := GameData.HINT_TIER_COUNT * PIP_SIZE + (GameData.HINT_TIER_COUNT - 1) * PIP_GAP
	_pips.size = Vector2(pips_width + 2, PIP_SIZE + 2)
	_pips.position = Vector2(
		roundf(_melo_button.position.x + (_melo_button.size.x - _pips.size.x) * 0.5),
		_melo_button.position.y + _melo_button.size.y + 2
	)


func _set_hover(button: TextureButton, hovered: bool) -> void:
	var base: Vector2 = _bases.get(button, button.position)
	button.position = base - Vector2(0, HOVER_HOP if hovered else 0)


func _on_melo_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_LEFT:
		_melo_button.accept_event()
		hint_requested.emit()
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		_melo_button.accept_event()
		sense_requested.emit()


func _update_badge() -> void:
	var unread := GameState.get_unread_myth_count()
	_scroll_badge.visible = unread > 0
	_scroll_badge.text = str(unread)
	_scroll_badge.size = Vector2.ZERO
	var badge_size := _scroll_badge.get_combined_minimum_size()
	_scroll_badge.size = badge_size
	var corner: Vector2 = _bases.get(_scroll_button, _scroll_button.position) + Vector2(_scroll_button.size.x, 0)
	_scroll_badge.position = (corner - Vector2(badge_size.x * 0.5 + 1.0, 3.0)).round()


func _draw_pips() -> void:
	for i in GameData.HINT_TIER_COUNT:
		var x := 1 + i * (PIP_SIZE + PIP_GAP)
		_pips.draw_rect(Rect2(x - 1, 0, PIP_SIZE + 2, PIP_SIZE + 2), PixelUI.INK)
		_pips.draw_rect(Rect2(x, 1, PIP_SIZE, PIP_SIZE), PIP_ON if i < _hint_tier else PIP_OFF)


func _show_next_toast() -> void:
	if _toast_queue.is_empty():
		return
	_toast_label.text = _toast_queue[0]
	_toast_queue.remove_at(0)
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_toast.size = Vector2.ZERO
	var toast_size := _toast.get_combined_minimum_size()
	toast_size.x = minf(toast_size.x, TOAST_MAX_WIDTH)
	_toast.size = toast_size
	var screen_width := float(ProjectSettings.get_setting("display/window/size/viewport_width", 480))
	_toast.position = Vector2(roundf((screen_width - toast_size.x) * 0.5), TOAST_TOP)
	_toast.visible = true
	_toast_left = TOAST_SECONDS
