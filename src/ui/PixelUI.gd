class_name PixelUI
extends RefCounted
## Shared look for the game's interface chrome: warm parchment, Greek-key
## borders, portrait frames, name plates and buttons. Everything is built in code
## at exact pixel sizes, so it stays sharp at every integer scale and needs no
## art files (it is UI chrome, not art; painted versions can replace it later).
##
## Every panel that uses these functions looks the same, which is how the two
## partners' portrait frames are guaranteed to be identical (CLAUDE.md section 6).

const INK := Color("2a1a12")
const PARCHMENT := Color("f3e3c0")
const PARCHMENT_LIGHT := Color("faefd6")
const PARCHMENT_SHADE := Color("e2c995")
const PARCHMENT_SPECK := Color("e9d4a9")
const TERRACOTTA := Color("b5542d")
const TERRACOTTA_DARK := Color("7e3519")
const GOLD := Color("d9a441")
const CREAM := Color("fff6e0")
const OLIVE := Color("6e8b3d")
const WOOD := Color("8a5a2e")
const WOOD_LIGHT := Color("b98a52")
const PORTRAIT_BACKDROP := Color("ecd2a2")
## Ink used for faded text, such as conversation choices already picked.
const INK_FADED := Color("8a7258")
## Bronze for the bevel of the title screen's menu buttons (Stage 13).
const BRONZE_LIGHT := Color("e8be6e")
const BRONZE := Color("b9853f")
const BRONZE_DARK := Color("74491c")
const HONEY := Color("ffe2a0")

## One repeat of the Greek-key (meander) band: 6 px wide, 8 px tall.
## "#" = key colour, "." = band background.
const MEANDER: PackedStringArray = [
	"######",
	"......",
	"#####.",
	"#...#.",
	"#.#.#.",
	"#.###.",
	"#.....",
	"######",
]
## Small "more to read" arrow shown when a line has finished typing.
const NEXT_ARROW: PackedStringArray = [
	"kkkkkkk",
	"kyyyyyk",
	".kyyyk.",
	"..kyk..",
	"...k...",
]

static var _cache: Dictionary = {}  # key -> ImageTexture


## Height in pixels of a Greek-key band.
static func meander_height() -> int:
	return MEANDER.size()


## Parchment panel with a Greek-key band along the top and bottom edges and a
## thin ink-and-terracotta border down the sides.
static func make_panel(size: Vector2i) -> ImageTexture:
	var key := "panel|%dx%d" % [size.x, size.y]
	if _cache.has(key):
		var cached: ImageTexture = _cache[key]
		return cached
	var width := maxi(size.x, 8)
	var height := maxi(size.y, meander_height() * 2 + 4)
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	_fill_parchment(image, Rect2i(0, 0, width, height))
	var band := meander_height()
	_draw_meander(image, Rect2i(0, 1, width, band))
	_draw_meander(image, Rect2i(0, height - 1 - band, width, band))
	image.fill_rect(Rect2i(0, 1 + band, width, 1), PARCHMENT_SHADE)  # soft shadow under the top band
	image.fill_rect(Rect2i(1, 0, 1, height), TERRACOTTA)
	image.fill_rect(Rect2i(width - 2, 0, 1, height), TERRACOTTA)
	_draw_outline(image, INK)
	return _store(key, image)


## A paper scroll: a parchment sheet with a wooden rod across the top and bottom.
## The rods stick out [param rod_overhang] pixels on each side.
static func make_scroll(size: Vector2i, rod_overhang: int = 5) -> ImageTexture:
	var key := "scroll|%dx%d|%d" % [size.x, size.y, rod_overhang]
	if _cache.has(key):
		var cached: ImageTexture = _cache[key]
		return cached
	var width := maxi(size.x, rod_overhang * 2 + 16)
	var height := maxi(size.y, 40)
	var rod := 7
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var sheet := Rect2i(rod_overhang, rod - 2, width - rod_overhang * 2, height - (rod - 2) * 2)
	_fill_parchment(image, sheet)
	var band := meander_height()
	_draw_meander(image, Rect2i(sheet.position.x, sheet.position.y + 3, sheet.size.x, band))
	_draw_meander(image, Rect2i(sheet.position.x, sheet.end.y - 3 - band, sheet.size.x, band))
	image.fill_rect(Rect2i(sheet.position.x, sheet.position.y, 1, sheet.size.y), INK)
	image.fill_rect(Rect2i(sheet.end.x - 1, sheet.position.y, 1, sheet.size.y), INK)
	image.fill_rect(Rect2i(sheet.position.x + 1, sheet.position.y, 1, sheet.size.y), TERRACOTTA)
	image.fill_rect(Rect2i(sheet.end.x - 2, sheet.position.y, 1, sheet.size.y), TERRACOTTA)
	_draw_rod(image, 0, width, rod)
	_draw_rod(image, height - rod, width, rod)
	return _store(key, image)


## The frame behind a portrait: 2 px border (ink, then gold) around a warm
## backdrop of [param inner] size. Corners are notched for a softer pixel look.
static func make_portrait_frame(inner: Vector2i) -> ImageTexture:
	var key := "frame|%dx%d" % [inner.x, inner.y]
	if _cache.has(key):
		var cached: ImageTexture = _cache[key]
		return cached
	var width := inner.x + 4
	var height := inner.y + 4
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(INK)
	image.fill_rect(Rect2i(1, 1, width - 2, height - 2), GOLD)
	image.fill_rect(Rect2i(2, 2, inner.x, inner.y), PORTRAIT_BACKDROP)
	image.fill_rect(Rect2i(2, 2 + inner.y - (inner.y >> 2), inner.x, inner.y >> 2), PARCHMENT_SHADE)  # floor tint
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(width - 1, 0), Vector2i(0, height - 1), Vector2i(width - 1, height - 1)]:
		image.set_pixelv(corner, Color(0, 0, 0, 0))
	return _store(key, image)


## The bouncing arrow that says "click to continue".
static func make_next_arrow() -> ImageTexture:
	var key := "next_arrow"
	if _cache.has(key):
		var cached: ImageTexture = _cache[key]
		return cached
	var palette := {"k": INK, "y": GOLD}
	var image := Image.create(NEXT_ARROW[0].length(), NEXT_ARROW.size(), false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in NEXT_ARROW.size():
		for x in NEXT_ARROW[y].length():
			var symbol := NEXT_ARROW[y][x]
			if palette.has(symbol):
				image.set_pixel(x, y, palette[symbol])
	return _store(key, image)


## Flat pixel box: [param fill] background, 1 px [param border] (alpha 0 = none),
## and the given content margins (left, top, right, bottom).
static func make_box(fill: Color, border: Color, margins: Vector4i = Vector4i(3, 1, 3, 1)) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.draw_center = fill.a > 0.0
	box.anti_aliasing = false
	if border.a > 0.0:
		box.border_color = border
		box.set_border_width_all(1)
	box.content_margin_left = margins.x
	box.content_margin_top = margins.y
	box.content_margin_right = margins.z
	box.content_margin_bottom = margins.w
	return box


## Gives [param button] the parchment look: plain ink text, a soft highlight on
## hover and keyboard focus, and [param font_size] text.
static func style_text_button(button: Button, font_size: int, accent: bool = false) -> void:
	var normal := make_box(GOLD if accent else Color(0, 0, 0, 0), INK if accent else Color(0, 0, 0, 0))
	var hover := make_box(CREAM if accent else PARCHMENT_SHADE, INK if accent else Color(0, 0, 0, 0))
	var focus := make_box(Color(0, 0, 0, 0), TERRACOTTA)
	var pressed := make_box(PARCHMENT_SHADE if accent else GOLD, INK if accent else Color(0, 0, 0, 0))
	var disabled := make_box(PARCHMENT_SHADE if accent else Color(0, 0, 0, 0), INK_FADED if accent else Color(0, 0, 0, 0))
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_font_size_override("font_size", font_size)
	for color_name: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(color_name, INK if color_name == "font_color" or accent else TERRACOTTA_DARK)
	button.add_theme_color_override("font_disabled_color", INK_FADED)
	button.focus_mode = Control.FOCUS_ALL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT if not accent else HORIZONTAL_ALIGNMENT_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW


## Gives [param button] the look of a big menu button (title screen): a
## parchment face inside a terracotta line and a bronze bevel, with an ink
## outline and notched corners; honey-gold on hover, pressed in when clicked,
## and a gold ring for keyboard focus. Stage 6, restyled in Stage 13.
static func style_menu_button(button: Button, font_size: int) -> void:
	button.add_theme_stylebox_override("normal", make_menu_button_box("normal"))
	button.add_theme_stylebox_override("hover", make_menu_button_box("hover"))
	button.add_theme_stylebox_override("pressed", make_menu_button_box("pressed"))
	button.add_theme_stylebox_override("hover_pressed", make_menu_button_box("pressed"))
	button.add_theme_stylebox_override("disabled", make_menu_button_box("disabled"))
	var focus := make_box(Color(0, 0, 0, 0), GOLD, Vector4i.ZERO)
	focus.set_expand_margin_all(1)  # a gold ring just outside the outline
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_focus_color", INK)
	for color_name: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(color_name, TERRACOTTA_DARK)
	button.add_theme_color_override("font_disabled_color", INK_FADED)
	button.focus_mode = Control.FOCUS_ALL
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW


## One state of the menu button ("normal", "hover", "pressed" or "disabled"):
## a 12x12 picture drawn in code and 9-sliced, so the corners and edges keep
## their exact pixels at any button size (only the flat middle stretches).
## Rows from the top: ink outline, bronze bevel, terracotta line, face, and a
## shaded last face row; the bevel is lit from the top left (dark when pressed).
static func make_menu_button_box(state: String) -> StyleBoxTexture:
	var rim_light := BRONZE_LIGHT
	var rim_dark := BRONZE_DARK
	var line := TERRACOTTA
	var face := PARCHMENT
	var shade := PARCHMENT_SHADE
	var outline := INK
	match state:
		"hover":
			rim_light = Color("fbe3a0")
			rim_dark = BRONZE
			face = HONEY
			shade = GOLD
		"pressed":
			rim_light = BRONZE_DARK
			rim_dark = BRONZE_LIGHT
			line = TERRACOTTA_DARK
			face = PARCHMENT_SHADE
		"disabled":
			rim_light = Color("cdb994")
			rim_dark = Color("9c8664")
			line = Color("c9a874")
			face = Color("ead9b6")
			shade = Color("dcc8a0")
			outline = Color("5a4636")
	var key := "menu_button|%s" % state
	var texture: ImageTexture
	if _cache.has(key):
		texture = _cache[key]
	else:
		var image := Image.create(12, 12, false, Image.FORMAT_RGBA8)
		image.fill(outline)
		image.fill_rect(Rect2i(1, 1, 10, 10), rim_dark)
		image.fill_rect(Rect2i(1, 1, 10, 1), rim_light)
		image.fill_rect(Rect2i(1, 1, 1, 10), rim_light)
		image.fill_rect(Rect2i(2, 2, 8, 8), line)
		image.fill_rect(Rect2i(3, 3, 6, 6), face)
		image.fill_rect(Rect2i(3, 8, 6, 1), shade)
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(11, 0), Vector2i(0, 11), Vector2i(11, 11)]:
			image.set_pixelv(corner, Color(0, 0, 0, 0))
		texture = _store(key, image)
	var box := StyleBoxTexture.new()
	box.texture = texture
	box.texture_margin_left = 3
	box.texture_margin_right = 3
	box.texture_margin_top = 3
	box.texture_margin_bottom = 4
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 4 if state == "pressed" else 3
	box.content_margin_bottom = 3 if state == "pressed" else 4
	return box


## Gives [param button] the look of one choice in a row of choices (Settings):
## a thin faded border, gold when it is the chosen one. Makes it a toggle.
static func style_choice_button(button: Button, font_size: int) -> void:
	var margins := Vector4i(4, 0, 4, 0)
	button.add_theme_stylebox_override("normal", make_box(Color(0, 0, 0, 0), INK_FADED, margins))
	button.add_theme_stylebox_override("hover", make_box(CREAM, INK, margins))
	button.add_theme_stylebox_override("pressed", make_box(GOLD, INK, margins))
	button.add_theme_stylebox_override("hover_pressed", make_box(GOLD, INK, margins))
	button.add_theme_stylebox_override("focus", make_box(Color(0, 0, 0, 0), TERRACOTTA, margins))
	button.add_theme_stylebox_override("disabled", make_box(Color(0, 0, 0, 0), INK_FADED, margins))
	button.add_theme_font_size_override("font_size", font_size)
	for color_name: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(color_name, INK)
	button.add_theme_color_override("font_disabled_color", INK_FADED)
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_ALL
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW


## Gives [param slider] a pixel look: a parchment groove with an ink border,
## an olive fill up to the value, and a small gold grabber.
static func style_slider(slider: HSlider) -> void:
	slider.add_theme_stylebox_override("slider", make_box(PARCHMENT_SHADE, INK, Vector4i(0, 2, 0, 2)))
	slider.add_theme_stylebox_override("grabber_area", make_box(OLIVE, INK, Vector4i(0, 2, 0, 2)))
	slider.add_theme_stylebox_override("grabber_area_highlight", make_box(OLIVE, INK, Vector4i(0, 2, 0, 2)))
	slider.add_theme_stylebox_override("focus", make_box(Color(0, 0, 0, 0), TERRACOTTA, Vector4i.ZERO))
	slider.add_theme_icon_override("grabber", make_grabber(false))
	slider.add_theme_icon_override("grabber_highlight", make_grabber(true))
	slider.add_theme_icon_override("grabber_disabled", make_grabber(false))
	slider.focus_mode = Control.FOCUS_ALL
	slider.mouse_default_cursor_shape = Control.CURSOR_ARROW


## A slider grabber: 5x9 pixels of gold (cream while hovered) with an ink border.
static func make_grabber(highlight: bool) -> ImageTexture:
	var key := "grabber|%s" % highlight
	if _cache.has(key):
		var cached: ImageTexture = _cache[key]
		return cached
	var image := Image.create(5, 9, false, Image.FORMAT_RGBA8)
	image.fill(INK)
	image.fill_rect(Rect2i(1, 1, 3, 7), CREAM if highlight else GOLD)
	image.fill_rect(Rect2i(1, 1, 1, 7), CREAM)
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(4, 0), Vector2i(0, 8), Vector2i(4, 8)]:
		image.set_pixelv(corner, Color(0, 0, 0, 0))
	return _store(key, image)


# --- Internals ------------------------------------------------------------------

static func _fill_parchment(image: Image, rect: Rect2i) -> void:
	image.fill_rect(rect, PARCHMENT)
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			# Sparse, fixed "paper fibre" specks (the same every run).
			if absi((x * 73856093) ^ (y * 19349663)) % 41 == 0:
				image.set_pixel(x, y, PARCHMENT_SPECK)


static func _draw_meander(image: Image, rect: Rect2i) -> void:
	var period := MEANDER[0].length()
	for row in mini(rect.size.y, MEANDER.size()):
		var pattern := MEANDER[row]
		for x in rect.size.x:
			var color := TERRACOTTA if pattern[x % period] == "#" else PARCHMENT_LIGHT
			image.set_pixel(rect.position.x + x, rect.position.y + row, color)


static func _draw_rod(image: Image, top: int, width: int, height: int) -> void:
	image.fill_rect(Rect2i(1, top, width - 2, height), INK)
	image.fill_rect(Rect2i(2, top + 1, width - 4, height - 2), WOOD)
	image.fill_rect(Rect2i(2, top + 1, width - 4, 1), WOOD_LIGHT)
	for knob_x: int in [1, width - 4]:  # gold end caps
		image.fill_rect(Rect2i(knob_x, top, 3, height), INK)
		image.fill_rect(Rect2i(knob_x + 1, top + 1, 1, height - 2), GOLD)
	for corner: Vector2i in [Vector2i(1, top), Vector2i(width - 2, top), Vector2i(1, top + height - 1), Vector2i(width - 2, top + height - 1)]:
		image.set_pixelv(corner, Color(0, 0, 0, 0))


static func _draw_outline(image: Image, color: Color) -> void:
	var width := image.get_width()
	var height := image.get_height()
	image.fill_rect(Rect2i(0, 0, width, 1), color)
	image.fill_rect(Rect2i(0, height - 1, width, 1), color)
	image.fill_rect(Rect2i(0, 0, 1, height), color)
	image.fill_rect(Rect2i(width - 1, 0, 1, height), color)


static func _store(key: String, image: Image) -> ImageTexture:
	var texture := ImageTexture.create_from_image(image)
	_cache[key] = texture
	return texture
