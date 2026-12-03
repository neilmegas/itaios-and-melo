class_name PlaceholderArt
extends RefCounted
## Clean procedural placeholder pixel art, drawn in code.
##
## AssetLoader asks this class for a stand-in whenever a known art file is
## missing (CLAUDE.md section 7). Nothing here is loaded from disk, so it can
## never fail. Unknown paths return null and AssetLoader falls back to its
## labeled checkerboard.
##
## Character sheet layout (same as real art, CLAUDE.md section 6):
##   48x64 cells, 8 columns. Row 0 = idle (4 frames), row 1 = walk/fly (8 frames).
##   Characters face RIGHT. Feet (or Melo's hover anchor) sit on row FEET_Y.

const FRAME_SIZE := Vector2i(48, 64)
const SHEET_COLUMNS := 8
const SHEET_ROWS := 2
const IDLE_FRAMES := 4
const MOVE_FRAMES := 8
const FEET_Y := 62
const ICON_SIZE := 16
const OUTLINE := Color("2a1b12")

const ITAIOS_PALETTE := {
	"h": Color("7a4528"), "H": Color("a8693f"), "d": Color("552e19"),
	"s": Color("e0a97e"), "S": Color("c4875e"), "e": Color("2a1b12"), "m": Color("a85c45"),
	"t": Color("f1e8d2"), "T": Color("d3c4a2"),
	"a": Color("8f6a4e"), "A": Color("70523c"), "c": Color("c8743f"),
	"b": Color("b08550"), "n": Color("5e3b22"),
}

const MELO_PALETTE := {
	"h": Color("e7b54b"), "H": Color("f8dc8a"), "d": Color("c08a2e"),
	"s": Color("f2c8a0"), "S": Color("d8a57e"), "e": Color("3a2a1a"), "m": Color("d0786a"),
	"g": Color("8cc063"), "G": Color("5f9442"), "l": Color("b9de8c"),
	"w": Color("7e9f45"), "W": Color("b3cf78"),
}

const ICON_PALETTE := {
	"w": Color("fff8e8"), "g": Color("f2b33d"), "k": Color("2a1b12"), "b": Color("5db6e8"),
	"s": Color("f0c29a"), "y": Color("ffe39a"), "r": Color("b5653a"), "l": Color("8cc063"),
	"L": Color("c8e89a"),
}

# Itaios: wavy chestnut hair, looking right. 14 x 14.
const ITAIOS_HEAD := [
	"....dhhhhd....",
	"..dhHHhhhHhd..",
	".dhHhhhHHhhhd.",
	"dhhhhHHhhhHhhd",
	"dhHhhhhhhHhhhh",
	"dhhHhhhhhshhsh",
	"dHhhhhhsssssss",
	"dhhHhhSsssssss",
	"dhHhhSssssseSs",
	".dhhHSssssssss",
	".dHdhSssssssss",
	"..d.dSssssmss.",
	"......Sssssss.",
	".......Ssss...",
]

# Itaios: linen tunic, rope belt, clay-smudged apron on the front. 14 x 20.
const ITAIOS_BODY := [
	".......ssS....",
	"....tttTttt...",
	"...tttttttaa..",
	"..tttttttaaaa.",
	"..ttttttttaca.",
	"..Tttttttaaaa.",
	"..Tttttttaaaa.",
	"..TtttttttaAca",
	"..TtttttttAaaa",
	"..bbbbbbbbbbbb",
	"..TtttttttAaaa",
	"..TtttttttAcaa",
	".TTttttttttaaa",
	".TTttttttttaaa",
	".TTtttttttAaca",
	".TTtttttttAaaa",
	"TTTttttttttAaa",
	"TTttttttttttAa",
	"TTttttttttttt.",
	"TTtTttTttTttT.",
]

# Melo: big curly honey-blonde hair, looking right. 16 x 15.
const MELO_HEAD := [
	"...dHd..dHhd....",
	".dhHhhddhHhhhd..",
	"dhhhhhhhhhhhhhd.",
	"hHhhhhhhhhhhhhhd",
	"dhhhhhhhhhhshhhh",
	"hhhhhhhhhsssshhh",
	"dhhhhhhsssssssss",
	"hhhhhhSssssssss.",
	"dhhhhhSsssssess.",
	"hHhhhhSssssssss.",
	"dhhhdhSssssmss..",
	"hhdhhd.Sssssss..",
	".dhhd...Sssss...",
	"..dd.....sS.....",
	".........sS.....",
]

# Melo: leafy Dryad dress with a zig-zag leaf hem. 14 x 17.
const MELO_BODY := [
	".....gggg.....",
	"....gggggg....",
	"...ggglggggg..",
	"...gglgggggg..",
	"...gggggggGg..",
	"...ggggggggg..",
	"..GGGGGGGGGGG.",
	"..gggggggggg..",
	"..ggglgggggg..",
	".ggglggggggg..",
	".gggggggggggg.",
	"gggggggggggggG",
	"gGggGggGggGggG",
	"Gg.gGg.gGg.gGG",
	"G...G...G...G.",
	"..............",
	"..............",
]

const ICON_POINTER := [
	"................",
	".w..............",
	".ww.............",
	".www............",
	".wwww...........",
	".wwwww..........",
	".wwwwww.........",
	".wwwwwww........",
	".wwwwwwww.......",
	".wwwwww.........",
	".www.www........",
	".ww..www........",
	".w....www.......",
	"......www.......",
	"................",
	"................",
]

const ICON_WALK := [
	"................",
	"..........g.g.g.",
	"..........ggggg.",
	"..........ggggg.",
	"...........ggg..",
	"...........ggg..",
	"..g.g.g....ggg..",
	"..ggggg.........",
	"..ggggg.........",
	"...ggg..........",
	"...ggg..........",
	"...ggg..........",
	"................",
	"................",
	"................",
	"................",
]

const ICON_LOOK := [
	"................",
	"................",
	"................",
	".....wwwwww.....",
	"...wwwwwwwwww...",
	"..wwwwbbbbwwww..",
	".wwwwbbwkbbwwww.",
	".wwwwbkkkkbwwww.",
	".wwwwbbkkbbwwww.",
	"..wwwwbbbbwwww..",
	"...wwwwwwwwww...",
	".....wwwwww.....",
	"................",
	"................",
	"................",
	"................",
]

const ICON_PICK_UP := [
	"................",
	"......s..s......",
	"....s.s..s.s....",
	"....s.s..s.s....",
	"....s.s..s.s....",
	"....s.ssss.s....",
	".s..ssssssss....",
	".ss.ssssssss....",
	"..ssssssssss....",
	"...sssssssss....",
	"....ssssssss....",
	".....ssssss.....",
	"......ssss......",
	"................",
	"................",
	"................",
]

const ICON_TALK := [
	"................",
	"................",
	"...wwwwwwwwww...",
	"..wwwwwwwwwwww..",
	".wwwwwwwwwwwwww.",
	".wwkkwwkkwwkkww.",
	".wwkkwwkkwwkkww.",
	".wwwwwwwwwwwwww.",
	"..wwwwwwwwwwww..",
	"...wwwwwwwwww...",
	".....www........",
	"....ww..........",
	"...w............",
	"................",
	"................",
	"................",
]

const ICON_GO_TO := [
	"................",
	".rrrrrr.........",
	".ryyyyr.........",
	".ryyyyr....w....",
	".ryyyyr....ww...",
	".ryyywwwwwwwww..",
	".ryyywwwwwwwwww.",
	".ryyywwwwwwwww..",
	".ryyyyr....ww...",
	".ryyyyr....w....",
	".ryyyyr.........",
	".ryyyyr.........",
	".rrrrrr.........",
	"................",
	"................",
	"................",
]


# --- Public API ---------------------------------------------------------------

## Returns a procedural stand-in image for a missing art [param path], or null
## when there is no procedural design for it.
static func make_for_path(path: String) -> Image:
	var file := path.get_file().get_basename()
	if path.begins_with("res://art/characters/") and file in ["itaios", "melo"]:
		return make_character_sheet(file)
	if path.begins_with("res://art/ui/") and file.begins_with("ui_cursor_"):
		return make_cursor_icon(file.trim_prefix("ui_cursor_"))
	return null


## Draws a full 8x2 sprite sheet (idle + walk/fly) for "itaios" or "melo".
static func make_character_sheet(character_id: String) -> Image:
	var sheet := Image.create(FRAME_SIZE.x * SHEET_COLUMNS, FRAME_SIZE.y * SHEET_ROWS, false, Image.FORMAT_RGBA8)
	for row in SHEET_ROWS:
		var count := IDLE_FRAMES if row == 0 else MOVE_FRAMES
		for column in count:
			var origin := Vector2i(column * FRAME_SIZE.x, row * FRAME_SIZE.y)
			if character_id == "melo":
				_draw_melo(sheet, origin, row == 1, column, count)
			else:
				_draw_itaios(sheet, origin, row == 1, column, count)
			_outline_region(sheet, Rect2i(origin, FRAME_SIZE), OUTLINE)
	return sheet


## Draws a 16x16 cursor icon for a verb ("pointer", "walk", "look", "pick_up",
## "talk", "use", "send_melo", "go_to"). Returns null for unknown verbs.
static func make_cursor_icon(verb: String) -> Image:
	var image := Image.create(ICON_SIZE, ICON_SIZE, false, Image.FORMAT_RGBA8)
	match verb:
		"pointer":
			_paint_map(image, Vector2i.ZERO, ICON_POINTER, ICON_PALETTE)
		"walk":
			_paint_map(image, Vector2i.ZERO, ICON_WALK, ICON_PALETTE)
		"look":
			_paint_map(image, Vector2i.ZERO, ICON_LOOK, ICON_PALETTE)
		"pick_up":
			_paint_map(image, Vector2i.ZERO, ICON_PICK_UP, ICON_PALETTE)
		"talk":
			_paint_map(image, Vector2i.ZERO, ICON_TALK, ICON_PALETTE)
		"go_to":
			_paint_map(image, Vector2i.ZERO, ICON_GO_TO, ICON_PALETTE)
		"use":
			_paint_gear(image)
		"send_melo":
			_paint_leaf(image, Vector2(3.0, 13.0), 13.0, 6.0, deg_to_rad(-45.0), ICON_PALETTE["l"], ICON_PALETTE["L"])
			for sparkle: Vector2i in [Vector2i(12, 2), Vector2i(13, 5), Vector2i(10, 1)]:
				image.set_pixelv(sparkle, ICON_PALETTE["g"])
		_:
			return null
	_outline_region(image, Rect2i(0, 0, ICON_SIZE, ICON_SIZE), OUTLINE)
	return image


# --- Characters ----------------------------------------------------------------

static func _draw_itaios(image: Image, origin: Vector2i, walking: bool, frame: int, count: int) -> void:
	var p := ITAIOS_PALETTE
	var cx := origin.x + (FRAME_SIZE.x >> 1)
	var swing := 0
	var bob := 0
	var blink := false
	if walking:
		swing = roundi(sin(TAU * frame / float(count)) * 3.0)
		bob = -1 if absi(swing) <= 1 else 0
	else:
		bob = -1 if frame >= 2 else 0
		blink = frame == 3
	var top := origin.y + 12 + bob
	var arm_swing := -roundi(swing * 0.7)

	# Back limbs first (shaded), then body, front limbs, head.
	_itaios_arm(image, cx - 3 - arm_swing, top, p["T"], p["S"])
	_itaios_leg(image, cx - 3 - swing, origin.y, p["S"], p["n"])
	_paint_map(image, Vector2i(cx - 7, top + 13), ITAIOS_BODY, p)
	_itaios_leg(image, cx - 1 + swing, origin.y, p["s"], p["n"])
	var head := p.duplicate()
	if blink:
		head["e"] = p["S"]
	_paint_map(image, Vector2i(cx - 7, top), ITAIOS_HEAD, head)
	_itaios_arm(image, cx - 1 + arm_swing, top, p["T"], p["s"])


static func _itaios_leg(image: Image, x: int, origin_y: int, skin: Color, sandal: Color) -> void:
	image.fill_rect(Rect2i(x, origin_y + 43, 3, 17), skin)
	image.fill_rect(Rect2i(x, origin_y + 58, 3, 1), sandal)  # strap
	image.fill_rect(Rect2i(x, origin_y + 60, 5, 3), sandal)  # sole, toes forward


static func _itaios_arm(image: Image, x: int, top: int, sleeve: Color, skin: Color) -> void:
	image.fill_rect(Rect2i(x, top + 15, 3, 5), sleeve)
	image.fill_rect(Rect2i(x, top + 20, 3, 8), skin)
	image.fill_rect(Rect2i(x, top + 28, 3, 2), ITAIOS_PALETTE["S"])


static func _draw_melo(image: Image, origin: Vector2i, flying: bool, frame: int, count: int) -> void:
	var p := MELO_PALETTE
	var cx := origin.x + (FRAME_SIZE.x >> 1)
	var phase := TAU * frame / float(count)
	var flap := sin(phase) * (0.45 if flying else 0.28)
	var lean := 1 if flying else 0
	var top := origin.y + 8
	var sway := roundi(sin(phase + 1.0) * (1.0 if flying else 0.6))

	# Olive-leaf wings behind the body.
	var shoulder := Vector2(cx - 3, top + 18)
	_paint_leaf(image, shoulder, 17.0, 7.0, deg_to_rad(-140.0) + flap, p["w"], p["W"])
	_paint_leaf(image, shoulder + Vector2(0, 3), 12.0, 5.0, deg_to_rad(165.0) + flap * 0.8, p["w"], p["W"])

	# Back arm, dangling legs (Melo never touches the ground), dress, front arm, head.
	image.fill_rect(Rect2i(cx - 4 + lean, top + 18, 2, 9), p["S"])
	_melo_leg(image, cx - 3 + sway, top + 29, p["S"])
	_melo_leg(image, cx + 1 + sway, top + 30, p["s"])
	_paint_map(image, Vector2i(cx - 7 + lean, top + 14), MELO_BODY, p)
	image.fill_rect(Rect2i(cx + 1 + lean * 2, top + 17, 2, 9 - lean * 2), p["s"])
	_paint_map(image, Vector2i(cx - 8 + lean, top), MELO_HEAD, p)


static func _melo_leg(image: Image, x: int, y: int, skin: Color) -> void:
	image.fill_rect(Rect2i(x, y, 2, 8), skin)
	image.fill_rect(Rect2i(x - 1, y + 8, 2, 4), skin)  # shin bends back slightly
	image.fill_rect(Rect2i(x - 1, y + 12, 3, 1), skin)  # pointed toes


# --- Drawing helpers -------------------------------------------------------------

## Paints an ASCII pixel map. "." is transparent; other characters index [param palette].
static func _paint_map(image: Image, at: Vector2i, rows: Array, palette: Dictionary) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var key := row[x]
			if key != "." and palette.has(key):
				var pixel := at + Vector2i(x, y)
				if pixel.x >= 0 and pixel.y >= 0 and pixel.x < image.get_width() and pixel.y < image.get_height():
					image.set_pixelv(pixel, palette[key])


## Paints a pointed lens-shaped leaf starting at [param base], pointing along [param angle].
static func _paint_leaf(image: Image, base: Vector2, length: float, width: float, angle: float, fill: Color, vein: Color) -> void:
	var direction := Vector2.from_angle(angle)
	var across := direction.orthogonal()
	var center := base + direction * (length * 0.5)
	var half_length := length * 0.5
	var half_width := width * 0.5
	var reach := ceili(half_length) + 1
	for y in range(floori(center.y) - reach, floori(center.y) + reach + 1):
		for x in range(floori(center.x) - reach, floori(center.x) + reach + 1):
			if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
				continue
			var d := Vector2(x + 0.5, y + 0.5) - center
			var along := d.dot(direction) / half_length
			var side := absf(d.dot(across))
			if absf(along) <= 1.0 and side <= half_width * (1.0 - along * along):
				image.set_pixel(x, y, vein if side < 0.6 and absf(along) < 0.85 else fill)


## Gold cog for the "Use" cursor.
static func _paint_gear(image: Image) -> void:
	var center := Vector2(8.0, 8.0)
	for y in ICON_SIZE:
		for x in ICON_SIZE:
			var d := Vector2(x + 0.5, y + 0.5) - center
			var radius := d.length()
			var tooth := cos(d.angle() * 6.0) > 0.35
			if radius < 2.0:
				continue
			if radius < 4.8 or (radius < 7.2 and tooth):
				image.set_pixel(x, y, ICON_PALETTE["g"])


## Adds a 1px [param color] outline around every opaque shape inside [param region].
static func _outline_region(image: Image, region: Rect2i, color: Color) -> void:
	var edge: Array[Vector2i] = []
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			if image.get_pixel(x, y).a > 0.0:
				continue
			if _solid(image, region, x + 1, y) or _solid(image, region, x - 1, y) \
					or _solid(image, region, x, y + 1) or _solid(image, region, x, y - 1):
				edge.append(Vector2i(x, y))
	for pixel in edge:
		image.set_pixelv(pixel, color)


static func _solid(image: Image, region: Rect2i, x: int, y: int) -> bool:
	return region.has_point(Vector2i(x, y)) and image.get_pixel(x, y).a > 0.0
