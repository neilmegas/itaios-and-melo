class_name PixelGlyph
extends RefCounted
## Built-in pixel icons for interface art that is not drawn yet.
##
## A glyph is a list of equal-length strings, one per pixel row. Each character
## is a palette key ("." = clear). A 1px dark outline is added around the shape.
## [method art_or_glyph] uses the real file from art/ui/ when it exists, and the
## glyph otherwise. The missing file is still requested through AssetLoader, so
## it shows up in AssetLoader.get_missing_assets() (CLAUDE.md section 7).

const OUTLINE := Color("2a1a12")
## w cream, b Aegean blue, k ink, g olive green, l light green, y gold,
## t terracotta, d dark terracotta, p parchment, n leather brown, s sky, r red.
const PALETTE := {
	"w": Color("fff6e0"),
	"b": Color("1b4f9c"),
	"k": Color("2a1a12"),
	"g": Color("6e8b3d"),
	"l": Color("c9d98a"),
	"y": Color("ffd45e"),
	"t": Color("c2592b"),
	"d": Color("8e3e1e"),
	"p": Color("f3e2bd"),
	"n": Color("7a4a2a"),
	"s": Color("8fc3ef"),
	"r": Color("d9452b"),
}

static var _cache: Dictionary = {}  # cache key -> ImageTexture


## Builds [param rows] into a texture, with a 1px [param outline] around it
## (so the texture is 2px wider and taller than the glyph).
static func make_texture(rows: Array, palette: Dictionary = PALETTE, outline: Color = OUTLINE) -> ImageTexture:
	var key := "%s|%s|%s" % [str(rows), str(palette), outline.to_html()]
	if _cache.has(key):
		var cached: ImageTexture = _cache[key]
		return cached
	var glyph_height := rows.size()
	var glyph_width := String(rows[0]).length() if glyph_height > 0 else 0
	var image := Image.create(glyph_width + 2, glyph_height + 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in glyph_height:
		var row: String = rows[y]
		for x in row.length():
			if palette.has(row[x]):
				image.set_pixel(x + 1, y + 1, palette[row[x]])
	# Outline: every clear pixel that touches a filled one (8 directions) turns dark.
	var filled := image.duplicate() as Image
	for y in image.get_height():
		for x in image.get_width():
			if filled.get_pixel(x, y).a > 0.0:
				continue
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var nx := x + ox
					var ny := y + oy
					if nx >= 0 and ny >= 0 and nx < image.get_width() and ny < image.get_height() and filled.get_pixel(nx, ny).a > 0.0:
						image.set_pixel(x, y, outline)
	var texture := ImageTexture.create_from_image(image)
	_cache[key] = texture
	return texture


## The texture at [param path] if it exists; otherwise the file is recorded as
## missing and the built-in glyph is returned instead of the checkerboard.
static func art_or_glyph(path: String, rows: Array, palette: Dictionary = PALETTE) -> Texture2D:
	if AssetLoader.has_texture(path):
		return AssetLoader.load_texture(path)
	AssetLoader.load_texture(path)  # records the missing file; placeholder unused
	return make_texture(rows, palette)
