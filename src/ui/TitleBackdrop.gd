class_name TitleBackdrop
extends Control
## The title screen's background (Stage 6): a golden evening over Athens. The
## Acropolis and its temple on the right against a low sun, the Aegean sea, an
## olive tree on the left, and olive leaves drifting past in whole pixels.
##
## The picture is art/backgrounds/bg_title.png (480x270) when it exists,
## through AssetLoader. Until then this script paints a pixel-art stand-in in
## code, so the title screen looks finished with art/ empty (CLAUDE.md section 2,
## rule 6); the file is still listed in AssetLoader.get_missing_assets().
## The drifting leaves are drawn over either picture.

const BACKGROUND_PATH := "res://art/backgrounds/bg_title.png"
const SIZE := Vector2i(480, 270)
const LEAF_COUNT := 14
const LEAF_COLORS: Array[Color] = [Color("6e8b3d"), Color("8fae4a"), Color("d9a441"), Color("c9d98a")]

# The evening sky, top to bottom: [height in pixels, colour].
const SKY_BANDS := [
	[22, Color("1f2c5c")], [18, Color("2b3d74")], [16, Color("3b5490")], [14, Color("5a72a8")],
	[12, Color("8a8fb4")], [12, Color("c4a0a8")], [12, Color("e8b48e")], [14, Color("f4c784")],
	[16, Color("f8d898")], [60, Color("fbe6b4")],
]
const SUN_CENTER := Vector2i(372, 150)
const SUN_RADIUS := 30
const HILLS_TOP := 168
const SEA_TOP := 204
const SHORE_TOP := 228

var _picture: Texture2D
var _leaves: Array[Dictionary] = []  # {x, y, speed, sway, phase, color, tall}
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if AssetLoader.has_texture(BACKGROUND_PATH):
		_picture = AssetLoader.load_texture(BACKGROUND_PATH)
	else:
		AssetLoader.load_texture(BACKGROUND_PATH)  # records the missing file
		_picture = ImageTexture.create_from_image(paint())
	_rng.seed = 8121  # the same leaves every time
	for i in LEAF_COUNT:
		_leaves.append(_new_leaf(true))


func _process(delta: float) -> void:
	_time += delta
	for leaf: Dictionary in _leaves:
		leaf["x"] = float(leaf["x"]) - float(leaf["speed"]) * delta
		leaf["y"] = float(leaf["y"]) + float(leaf["speed"]) * 0.45 * delta
		if float(leaf["x"]) < -4.0 or float(leaf["y"]) > float(SIZE.y) + 4.0:
			leaf.merge(_new_leaf(false), true)
	queue_redraw()


func _draw() -> void:
	draw_texture(_picture, Vector2.ZERO)
	for leaf: Dictionary in _leaves:
		var sway := sin(_time * float(leaf["sway"]) + float(leaf["phase"])) * 3.0
		var at := Vector2(roundf(float(leaf["x"]) + sway), roundf(float(leaf["y"])))
		var color: Color = leaf["color"]
		draw_rect(Rect2(at, Vector2(2, 1) if not bool(leaf["tall"]) else Vector2(1, 2)), color)
		draw_rect(Rect2(at + Vector2(1, 1), Vector2(1, 1)), color.darkened(0.25))


## Paints the built-in evening picture (480x270).
static func paint() -> Image:
	var image := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	_paint_sky(image)
	_paint_sun(image)
	_paint_stars(image)
	_paint_far_hills(image)
	_paint_acropolis(image)
	_paint_sea(image)
	_paint_shore(image)
	_paint_olive_tree(image)
	return image


func _new_leaf(anywhere: bool) -> Dictionary:
	return {
		"x": _rng.randf_range(0.0, float(SIZE.x)) if anywhere else float(SIZE.x) + _rng.randf_range(2.0, 60.0),
		"y": _rng.randf_range(0.0, float(SIZE.y)) if anywhere else _rng.randf_range(-40.0, float(SIZE.y) * 0.6),
		"speed": _rng.randf_range(10.0, 22.0),
		"sway": _rng.randf_range(1.2, 2.4),
		"phase": _rng.randf_range(0.0, TAU),
		"color": LEAF_COLORS[_rng.randi_range(0, LEAF_COLORS.size() - 1)],
		"tall": _rng.randf() < 0.4,
	}


static func _paint_sky(image: Image) -> void:
	var y := 0
	var previous := Color("1f2c5c")
	for band: Array in SKY_BANDS:
		var height: int = band[0]
		var color: Color = band[1]
		image.fill_rect(Rect2i(0, y, SIZE.x, height), color)
		# A one-row checker where two bands meet, for a soft pixel-art blend.
		if y > 0:
			for x in range(0, SIZE.x, 2):
				image.set_pixel(x, y, previous)
		previous = color
		y += height
	if y < SIZE.y:
		image.fill_rect(Rect2i(0, y, SIZE.x, SIZE.y - y), previous)


static func _paint_sun(image: Image) -> void:
	_fill_circle(image, SUN_CENTER, SUN_RADIUS + 6, Color("fbe0a0"))
	_fill_circle(image, SUN_CENTER, SUN_RADIUS, Color("ffd45e"))
	_fill_circle(image, SUN_CENTER + Vector2i(-4, -4), SUN_RADIUS - 10, Color("ffe896"))


static func _paint_stars(image: Image) -> void:
	var stars := [
		Vector2i(24, 10), Vector2i(70, 24), Vector2i(118, 8), Vector2i(162, 30), Vector2i(214, 14),
		Vector2i(262, 6), Vector2i(305, 26), Vector2i(348, 12), Vector2i(402, 22), Vector2i(452, 9),
		Vector2i(40, 44), Vector2i(430, 46),
	]
	for star: Vector2i in stars:
		image.set_pixelv(star, Color("fff6e0"))
	for big: Vector2i in [Vector2i(118, 8), Vector2i(402, 22)]:
		for offset: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			image.set_pixelv(big + offset, Color("f3e2bd"))


static func _paint_far_hills(image: Image) -> void:
	for x in SIZE.x:
		var top := HILLS_TOP + 8 + roundi(sin(float(x) * 0.021) * 7.0 + sin(float(x) * 0.057 + 1.3) * 3.0)
		image.fill_rect(Rect2i(x, top, 1, SEA_TOP - top), Color("8a6a8e"))
		image.set_pixel(x, top, Color("a6829e"))


static func _paint_acropolis(image: Image) -> void:
	# The rocky hill: a flat top with sloping sides.
	var rock := Color("b08766")
	var rock_shade := Color("8e6a52")
	var hill_top := 156
	for x in range(258, 478):
		var slope := 0
		if x < 300:
			slope = roundi(float(300 - x) * 1.1)
		elif x > 440:
			slope = roundi(float(x - 440) * 1.3)
		var top := hill_top + slope
		if top < SEA_TOP:
			image.fill_rect(Rect2i(x, top, 1, SEA_TOP - top), rock)
			image.fill_rect(Rect2i(x, top + 6 + (x % 7), 1, 2), rock_shade)
			image.set_pixel(x, top, Color("c9a07a"))
	# The temple: steps, columns, beam and pediment.
	var marble := Color("f3e6c8")
	var marble_shade := Color("c9b48e")
	var left := 318
	var right := 420
	image.fill_rect(Rect2i(left - 4, hill_top - 4, right - left + 8, 4), marble_shade)
	image.fill_rect(Rect2i(left - 2, hill_top - 7, right - left + 4, 3), marble)
	for x in range(left, right, 6):
		image.fill_rect(Rect2i(x, hill_top - 25, 3, 18), marble)
		image.fill_rect(Rect2i(x + 2, hill_top - 25, 1, 18), marble_shade)
	image.fill_rect(Rect2i(left - 2, hill_top - 30, right - left + 4, 5), marble)
	image.fill_rect(Rect2i(left - 2, hill_top - 26, right - left + 4, 1), marble_shade)
	for row in 10:
		var inset := row * 5
		image.fill_rect(Rect2i(left - 2 + inset, hill_top - 31 - row, right - left + 4 - inset * 2, 1), marble)
	image.fill_rect(Rect2i(left + 46, hill_top - 38, 8, 2), Color("d9a441"))  # a gold shield on the gable


static func _paint_sea(image: Image) -> void:
	image.fill_rect(Rect2i(0, SEA_TOP, SIZE.x, SHORE_TOP - SEA_TOP), Color("2f6fb4"))
	image.fill_rect(Rect2i(0, SEA_TOP, SIZE.x, 2), Color("5a93cf"))
	for row in range(SEA_TOP + 4, SHORE_TOP - 2, 4):
		for x in range((row * 7) % 23, SIZE.x, 23):
			image.fill_rect(Rect2i(x, row, 5, 1), Color("8fc3ef"))
	# The sun's reflection.
	for row in range(SEA_TOP + 2, SHORE_TOP, 3):
		var half := 10 - floori(float(row - SEA_TOP) / 3.0)
		image.fill_rect(Rect2i(SUN_CENTER.x - half, row, half * 2, 1), Color("ffd45e"))


static func _paint_shore(image: Image) -> void:
	image.fill_rect(Rect2i(0, SHORE_TOP, SIZE.x, SIZE.y - SHORE_TOP), Color("c2864f"))
	image.fill_rect(Rect2i(0, SHORE_TOP, SIZE.x, 2), Color("e2b07a"))
	for x in range(0, SIZE.x, 3):
		var tuft := (x * 13) % 7
		if tuft < 3:
			image.fill_rect(Rect2i(x, SHORE_TOP + 4 + tuft * 3, 1, 2), Color("6e8b3d"))
	image.fill_rect(Rect2i(0, SIZE.y - 14, SIZE.x, 14), Color("a86f3e"))
	for x in range(0, SIZE.x, 12):  # a terracotta-tile edge along the bottom
		image.fill_rect(Rect2i(x, SIZE.y - 14, 11, 1), Color("7e3519"))


static func _paint_olive_tree(image: Image) -> void:
	var trunk := Color("6a4426")
	var trunk_light := Color("8a5a2e")
	image.fill_rect(Rect2i(52, 150, 9, SIZE.y - 14 - 150), trunk)
	image.fill_rect(Rect2i(54, 150, 2, SIZE.y - 14 - 150), trunk_light)
	image.fill_rect(Rect2i(44, 170, 9, 4), trunk)
	image.fill_rect(Rect2i(60, 162, 12, 4), trunk)
	var leaf_dark := Color("4f6a26")
	var leaf := Color("6e8b3d")
	var leaf_light := Color("a6c060")
	for blob: Array in [
		[Vector2i(56, 128), 30], [Vector2i(28, 146), 20], [Vector2i(88, 140), 22],
		[Vector2i(40, 112), 18], [Vector2i(78, 112), 18], [Vector2i(10, 128), 14],
	]:
		_fill_circle(image, blob[0], int(blob[1]), leaf_dark)
		_fill_circle(image, Vector2i(blob[0]) + Vector2i(-2, -3), int(blob[1]) - 4, leaf)
	for y in range(96, 168, 3):
		for x in range((y * 5) % 9, 120, 9):
			if image.get_pixel(x, y) == leaf:
				image.set_pixel(x, y, leaf_light)


static func _fill_circle(image: Image, center: Vector2i, radius: int, color: Color) -> void:
	for y in range(center.y - radius, center.y + radius + 1):
		if y < 0 or y >= SIZE.y:
			continue
		var half := floori(sqrt(float(radius * radius - (y - center.y) * (y - center.y))))
		var x0 := maxi(0, center.x - half)
		var x1 := mini(SIZE.x - 1, center.x + half)
		if x1 >= x0:
			image.fill_rect(Rect2i(x0, y, x1 - x0 + 1, 1), color)
