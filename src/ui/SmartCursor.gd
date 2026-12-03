class_name SmartCursor
extends CanvasLayer
## One-click contextual mouse cursor: a crisp pixel icon plus a short label
## ("Walk", "Look", "Pick Up", ...) for whatever is under the mouse.
##
## The room decides the verb ([method set_verb]); this node only draws it.
## It runs on its own CanvasLayer (110), above every other layer (CLAUDE.md section 3).
##
## - Labels come from data/ui/cursor.json (player-facing text never lives in code).
## - Icons come from art/ui/ui_cursor_<verb>.png through AssetLoader. Click point:
##   the top-left pixel for "default" (an arrow), the centre for every verb.
## - If an icon file is missing, it is still reported to AssetLoader's missing list,
##   but a built-in pixel glyph is drawn instead of the checkerboard placeholder,
##   so the cursor stays readable and its click point stays obvious.

const VERB_DEFAULT := &"default"
const VERB_WALK := &"walk"
const VERB_LOOK := &"look"
const VERB_PICK_UP := &"pick_up"
const VERB_TALK := &"talk"
const VERB_USE := &"use"
const VERB_SEND_MELO := &"send_melo"
const VERB_GO_TO := &"go_to"
const VERBS: Array[StringName] = [
	VERB_DEFAULT, VERB_WALK, VERB_LOOK, VERB_PICK_UP, VERB_TALK, VERB_USE, VERB_SEND_MELO, VERB_GO_TO,
]

const LABELS_PATH := "res://data/ui/cursor.json"
const ICON_PATH := "res://art/ui/ui_cursor_%s.png"
const ICON_SIZE := Vector2i(16, 16)
## Gap in pixels between the icon and its label.
const LABEL_GAP := 2.0

## Built-in fallback icons, drawn as pixel bitmaps. A 1px outline is added
## automatically. "." = clear, w = cream, b = Aegean blue, k = ink,
## g = olive green, l = light green, y = gold.
const _GLYPHS := {
	&"default": [
		"w.......",
		"ww......",
		"www.....",
		"wwww....",
		"wwwww...",
		"wwwwww..",
		"wwwwwww.",
		"wwwwwwww",
		"wwwww...",
		"ww.www..",
		"w...ww..",
		"....www.",
		".....ww.",
	],
	&"walk": [
		"......w......",
		"......w......",
		"......w......",
		".............",
		".............",
		".............",
		"www...w...www",
		".............",
		".............",
		".............",
		"......w......",
		"......w......",
		"......w......",
	],
	&"look": [
		"....wwwww....",
		"..wwwbbbwww..",
		".wwwbwkbbwww.",
		"wwwwbkkkbwwww",
		".wwwbbkbbwww.",
		"..wwwbbbwww..",
		"....wwwww....",
	],
	&"pick_up": [
		"..w.w.w....",
		"..w.w.w.w..",
		"..w.w.w.w..",
		"..w.w.w.w..",
		"..wwwwwww..",
		"w.wwwwwww..",
		"ww.wwwwww..",
		"wwwwwwwww..",
		".wwwwwwww..",
		"..wwwwwww..",
		"..wwwwww...",
		"...wwwww...",
	],
	&"talk": [
		"..wwwwwwwww..",
		".wwwwwwwwwww.",
		"wwwwwwwwwwwww",
		"wwwkwwkwwkwww",
		"wwwwwwwwwwwww",
		".wwwwwwwwwww.",
		"..wwwwwwwww..",
		"...ww........",
		"...w.........",
		"..w..........",
	],
	&"use": [
		".....www.....",
		".ww..www..ww.",
		".wwwwwwwwwww.",
		"..wwwwwwwww..",
		"..wwwkkkwww..",
		"wwwwkkkkkwwww",
		"wwwwkkkkkwwww",
		"wwwwkkkkkwwww",
		"..wwwkkkwww..",
		"..wwwwwwwww..",
		".wwwwwwwwwww.",
		".ww..www..ww.",
		".....www.....",
	],
	&"send_melo": [
		"..........g.",
		".......ggggg",
		".....gggglg.",
		"....gggglgg.",
		"...gggglggg.",
		"...ggglggg..",
		"...gglgggg..",
		"..gglgggg...",
		"..glgggg....",
		".glgg.......",
		"gg..........",
		"g...........",
	],
	&"go_to": [
		"......y....",
		"......yy...",
		"......yyy..",
		"yyyyyyyyyy.",
		"yyyyyyyyyyy",
		"yyyyyyyyyy.",
		"......yyy..",
		"......yy...",
		"......y....",
	],
}
const _OUTLINE := Color("2a1a12")
const _PALETTE := {
	"w": Color("fff6e0"),
	"b": Color("1b4f9c"),
	"k": Color("2a1a12"),
	"g": Color("6e8b3d"),
	"l": Color("c9d98a"),
	"y": Color("ffd45e"),
}

## The verb currently shown.
var verb: StringName = VERB_DEFAULT

var _icons: Dictionary = {}  # verb -> Texture2D
var _click_points: Dictionary = {}  # verb -> Vector2, pixel inside the icon under the mouse
var _labels: Dictionary = {}  # verb -> String
var _inside_window: bool = true

@onready var _icon: Sprite2D = $Icon
@onready var _label: Label = $Label


func _ready() -> void:
	_load_labels()
	for each_verb: StringName in VERBS:
		_load_icon(each_verb)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var window := get_tree().root
	window.mouse_entered.connect(_on_mouse_entered_window)
	window.mouse_exited.connect(_on_mouse_exited_window)
	_apply_verb()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_delta: float) -> void:
	var mouse := get_viewport().get_mouse_position()
	var click_point: Vector2 = _click_points.get(verb, Vector2.ZERO)
	_icon.position = mouse - click_point - Vector2(0.5, 0.5)
	if _label.visible:
		_place_label()


## Shows the icon and label for [param new_verb] (one of [constant VERBS]).
## Unknown verbs fall back to the default arrow.
func set_verb(new_verb: StringName) -> void:
	if not _icons.has(new_verb):
		new_verb = VERB_DEFAULT
	if new_verb == verb:
		return
	verb = new_verb
	_apply_verb()


## The label text for [param for_verb], from data/ui/cursor.json ("" if none).
func get_label_text(for_verb: StringName) -> String:
	return _labels.get(for_verb, "")


func _apply_verb() -> void:
	_icon.texture = _icons[verb]
	var text: String = _labels.get(verb, "")
	_label.text = text
	_label.visible = _inside_window and not text.is_empty()
	_icon.visible = _inside_window
	_label.size = Vector2.ZERO  # shrink to fit the new text
	_process(0.0)


## Puts the label to the right of the icon, or to the left near the screen edge.
func _place_label() -> void:
	var screen := get_viewport().get_visible_rect().size
	var label_size := _label.get_combined_minimum_size()
	var icon_size := _icon.texture.get_size()
	var x := _icon.position.x + icon_size.x + LABEL_GAP
	if x + label_size.x > screen.x:
		x = _icon.position.x - LABEL_GAP - label_size.x
	var y := _icon.position.y + (icon_size.y - label_size.y) * 0.5
	_label.position = Vector2(
		clampf(x, 0.0, maxf(0.0, screen.x - label_size.x)),
		clampf(y, 0.0, maxf(0.0, screen.y - label_size.y))
	)


func _load_labels() -> void:
	var data := DataLoader.load_dictionary(LABELS_PATH)
	var broken := PackedStringArray()
	for each_verb: StringName in VERBS:
		var value: Variant = data.get(String(each_verb))
		if typeof(value) == TYPE_STRING:
			_labels[each_verb] = value
		else:
			_labels[each_verb] = ""  # safe default: icon only, no label
			broken.append(String(each_verb))
	if not data.is_empty() and not broken.is_empty():
		push_error("SmartCursor: '%s' has no text label for: %s." % [LABELS_PATH, ", ".join(broken)])


func _load_icon(for_verb: StringName) -> void:
	var path := ICON_PATH % for_verb
	if AssetLoader.has_texture(path):
		var texture := AssetLoader.load_texture(path, ICON_SIZE)
		_icons[for_verb] = texture
		if for_verb == VERB_DEFAULT:
			_click_points[for_verb] = Vector2.ZERO
		else:
			_click_points[for_verb] = Vector2(floori(texture.get_width() * 0.5), floori(texture.get_height() * 0.5))
		return
	AssetLoader.load_texture(path, ICON_SIZE)  # records the missing file, placeholder unused
	_make_glyph_icon(for_verb)


## Builds a fallback icon from [constant _GLYPHS] with a 1px outline around it.
func _make_glyph_icon(for_verb: StringName) -> void:
	var rows: Array = _GLYPHS[for_verb]
	var glyph_height := rows.size()
	var glyph_width := String(rows[0]).length()
	var image := Image.create(glyph_width + 2, glyph_height + 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in glyph_height:
		var row: String = rows[y]
		for x in row.length():
			if _PALETTE.has(row[x]):
				image.set_pixel(x + 1, y + 1, _PALETTE[row[x]])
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
						image.set_pixel(x, y, _OUTLINE)
	_icons[for_verb] = ImageTexture.create_from_image(image)
	if for_verb == VERB_DEFAULT:
		_click_points[for_verb] = Vector2(1, 1)  # the arrow's tip
	else:
		_click_points[for_verb] = Vector2(1 + (glyph_width >> 1), 1 + (glyph_height >> 1))


func _on_mouse_entered_window() -> void:
	_inside_window = true
	_apply_verb()


func _on_mouse_exited_window() -> void:
	_inside_window = false
	_apply_verb()
