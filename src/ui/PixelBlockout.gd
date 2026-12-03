@tool
class_name PixelBlockout
extends TextureRect
## A placeholder picture written as rows of palette letters, drawn as crisp
## pixels and scaled up by a whole number ([member pixel_scale]).
##
## It stands in for interface art that is not drawn yet, the way a room's
## blockout stands in for its background: for example Potter's Eye shows the
## one named after an inspection while art/backgrounds/insp_<id>.png is missing.
## Each row is one line of pixels; each letter is a key of [member palette]
## ("." or any letter not in the palette = clear).

## The picture, one string per pixel row (all the same length).
@export var rows: PackedStringArray = PackedStringArray():
	set(value):
		rows = value
		_rebuild()
## Letter -> Color.
@export var palette: Dictionary = {}:
	set(value):
		palette = value
		_rebuild()
## Each picture pixel becomes this many interface pixels (a whole number).
@export_range(1, 8) var pixel_scale: int = 2:
	set(value):
		pixel_scale = maxi(1, value)
		_rebuild()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch_mode = TextureRect.STRETCH_KEEP
	_rebuild()


## The picture's size in interface pixels.
func get_picture_size() -> Vector2i:
	if rows.is_empty():
		return Vector2i.ZERO
	return Vector2i(rows[0].length(), rows.size()) * pixel_scale


func _rebuild() -> void:
	if not is_inside_tree() and not Engine.is_editor_hint():
		return
	if rows.is_empty() or rows[0].is_empty():
		texture = null
		return
	var width := rows[0].length()
	var image := Image.create(width, rows.size(), false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in rows.size():
		var row := rows[y]
		for x in mini(row.length(), width):
			var key := row[x]
			if palette.has(key):
				image.set_pixel(x, y, palette[key])
	if pixel_scale > 1:
		image.resize(width * pixel_scale, rows.size() * pixel_scale, Image.INTERPOLATE_NEAREST)
	texture = ImageTexture.create_from_image(image)
	size = Vector2(image.get_size())
