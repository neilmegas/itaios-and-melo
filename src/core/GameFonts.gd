class_name GameFonts
extends RefCounted
## The Readable Font setting (Settings > Reading, Stage 6).
##
## Off: every text uses Godot's built-in font, as before.
## On: conversation text, spoken lines (subtitles, flashback captions, Potter's
## Eye and mini-game remarks) and the Detective Scroll's reading text switch to
## a plain, high-legibility sans-serif font. Italics are drawn upright, as
## dyslexia style guides advise, and bold stays bold.
##
## How it works: a text control calls [method register] once. While the setting
## is on, the control gets a Theme whose default font is the readable one, so
## the control and everything inside it use it. Font sizes are set separately
## (add_theme_font_size_override), so sizes, wrapping widths and boxes stay the
## same. While the setting is off, the control's theme is null again.
##
## The font: art/ui/ui_font_readable.ttf (and optionally ui_font_readable_bold.ttf)
## if the project ships one, for example Atkinson Hyperlegible (SIL Open Font
## License). Until then it uses the first of SYSTEM_FONT_NAMES installed on the
## computer, and Godot's own font if none is. A missing font file is never an
## error (AssetLoader.load_font).

## Every registered text control is in this group.
const GROUP := &"readable_text"
const FONT_PATH := "res://art/ui/ui_font_readable.ttf"
const BOLD_FONT_PATH := "res://art/ui/ui_font_readable_bold.ttf"
## Clear sans-serif fonts found on most Windows and macOS computers, best first.
const SYSTEM_FONT_NAMES: PackedStringArray = [
	"Atkinson Hyperlegible", "Atkinson Hyperlegible Next", "OpenDyslexic", "Lexend",
	"Verdana", "Tahoma", "Segoe UI", "Helvetica Neue", "Arial", "DejaVu Sans", "sans-serif",
]
## The smallest text size allowed (CLAUDE.md section 3).
const MIN_FONT_SIZE := 8
## How much bolder a FontVariation makes the regular font when there is no bold file.
const EMBOLDEN := 0.6

static var _theme: Theme


## Puts [param control] under the Readable Font setting, and applies it now.
static func register(control: Control) -> void:
	if control == null:
		return
	if not control.is_in_group(GROUP):
		control.add_to_group(GROUP)
	apply(control)


## Gives [param control] the readable theme, or none, to match the setting.
static func apply(control: Control) -> void:
	if control != null:
		control.theme = get_theme()


## Re-applies the setting to every registered control (after it changes).
static func refresh_all(tree: SceneTree) -> void:
	if tree == null:
		return
	for node: Node in tree.get_nodes_in_group(GROUP):
		if node is Control:
			apply(node as Control)


## True while the readable font is switched on.
static func is_readable() -> bool:
	return SaveManager.is_readable_font()


## The Theme readable text uses, or null while the setting is off.
static func get_theme() -> Theme:
	if not is_readable():
		return null
	if _theme == null:
		_theme = _make_theme()
	return _theme


static func _make_theme() -> Theme:
	var regular := _regular_font()
	var bold := _bold_font(regular)
	var theme := Theme.new()
	theme.default_font = regular
	theme.set_font("normal_font", "RichTextLabel", regular)
	theme.set_font("italics_font", "RichTextLabel", regular)
	theme.set_font("bold_font", "RichTextLabel", bold)
	theme.set_font("bold_italics_font", "RichTextLabel", bold)
	return theme


static func _regular_font() -> Font:
	var bundled := AssetLoader.load_font(FONT_PATH)
	if bundled != null:
		return bundled
	var system := SystemFont.new()
	system.font_names = SYSTEM_FONT_NAMES
	system.font_weight = 400
	system.fallbacks = _fallbacks()
	return system


static func _bold_font(regular: Font) -> Font:
	var bundled := AssetLoader.load_font(BOLD_FONT_PATH)
	if bundled != null:
		return bundled
	if regular is SystemFont:
		var system := SystemFont.new()
		system.font_names = SYSTEM_FONT_NAMES
		system.font_weight = 700
		system.fallbacks = _fallbacks()
		return system
	var variation := FontVariation.new()
	variation.base_font = regular
	variation.variation_embolden = EMBOLDEN
	return variation


## Godot's own font, used when none of SYSTEM_FONT_NAMES is installed.
static func _fallbacks() -> Array[Font]:
	var fonts: Array[Font] = []
	if ThemeDB.fallback_font != null:
		fonts.append(ThemeDB.fallback_font)
	return fonts
