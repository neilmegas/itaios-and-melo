class_name SmartCursor
extends CanvasLayer
## One-click contextual mouse cursor: a crisp pixel icon plus a short label
## ("Walk", "Look", "Pick Up", ...) for whatever is under the mouse.
##
## GameUI decides what is under the mouse ([method show_target]); this node only
## draws it. It runs on its own CanvasLayer (110), above every other layer
## (CLAUDE.md section 3). The game's one cursor lives in the persistent GameUI;
## it is switched off ([method set_active]) outside rooms, so other scenes such
## as Diagnostics keep the normal mouse.
##
## - Labels come from data/ui/cursor.json (player-facing text never lives in code):
##   a verb label ("Look"), a named template ("Look at {name}"), or, while a
##   satchel item is held, "Use {item} on {name}" / "Use {item} with {name}".
## - While an item is held, the item's icon replaces the verb icon.
## - Icons come from art/ui/ui_cursor_<verb>.png through AssetLoader. Click point:
##   the top-left pixel for "default" (an arrow), the centre for every verb.
## - VERB_INSPECT is the glowing golden magnifying glass used by Potter's Eye (and
##   INSPECT_ZOOM hotspots). Its click point is the middle of the lens, and the
##   built-in glyph glows on and off.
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
const VERB_INSPECT := &"inspect"
const VERBS: Array[StringName] = [
	VERB_DEFAULT, VERB_WALK, VERB_LOOK, VERB_PICK_UP, VERB_TALK, VERB_USE, VERB_SEND_MELO, VERB_GO_TO, VERB_INSPECT,
]

## What the cursor is pointing at, for [method show_target].
enum TargetKind {
	WORLD,  ## a hotspot or the floor in the room
	ITEM,  ## an item in the satchel
	UI,  ## a button: the label is shown as it is
}

const LABELS_PATH := "res://data/ui/cursor.json"
const ICON_PATH := "res://art/ui/ui_cursor_%s.png"
const ICON_SIZE := Vector2i(16, 16)
## Gap in pixels between the icon and its label.
const LABEL_GAP := 2.0
## Seconds between the magnifier glyph's glow turning on and off.
const GLOW_SECONDS := 0.4
const GLOW_COLOR := Color(1.0, 0.92, 0.55, 0.55)
## Where the click lands inside a built-in glyph, when it is not the glyph's centre.
const _GLYPH_CLICK_POINTS := {
	&"inspect": Vector2i(4, 4),  # the middle of the lens
}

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
	&"inspect": [
		"..yyyyy......",
		".ywwsssy.....",
		"ywwsssssy....",
		"ywssssssy....",
		"ysssssssy....",
		"ysssssssy....",
		"ysssssssy....",
		".ysssssyd....",
		"..yyyyyddd...",
		"........ddd..",
		".........ddd.",
		"..........ddd",
		"...........dd",
	],
}

## Shows the cursor (and hides the system mouse) as soon as it is ready.
## The game's cursor in GameUI starts off; SceneRouter switches it on in rooms.
@export var start_active: bool = true

## The verb currently shown.
var verb: StringName = VERB_DEFAULT
## Name of what the cursor points at ("" for nothing).
var target_name: String = ""
## What kind of thing [member target_name] is.
var target_kind: TargetKind = TargetKind.WORLD
## Item ID held from the satchel ("" for none).
var held_item: String = ""

var _icons: Dictionary = {}  # verb -> Texture2D
var _click_points: Dictionary = {}  # verb -> Vector2, pixel inside the icon under the mouse
var _labels: Dictionary = {}  # verb -> String
var _named: Dictionary = {}  # verb -> "Look at {name}"
var _held_templates: Dictionary = {}  # "alone" / "on" / "with" -> template
var _held_icon: Texture2D
var _glow_icons: Dictionary = {}  # verb -> Texture2D drawn on the glow beats
var _glow_time: float = 0.0
var _glowing: bool = false
var _click_point: Vector2 = Vector2.ZERO
var _active: bool = false
var _inside_window: bool = true

@onready var _icon: Sprite2D = $Icon
@onready var _label: Label = $Label


func _ready() -> void:
	_load_labels()
	for each_verb: StringName in VERBS:
		_load_icon(each_verb)
	var window := get_tree().root
	window.mouse_entered.connect(_on_mouse_entered_window)
	window.mouse_exited.connect(_on_mouse_exited_window)
	set_active(start_active)


func _exit_tree() -> void:
	if _active:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	_update_glow(delta)
	var mouse := get_viewport().get_mouse_position()
	_icon.position = mouse - _click_point - Vector2(0.5, 0.5)
	if _label.visible:
		_place_label()


## Switches the cursor on (system mouse hidden) or off (system mouse back).
func set_active(active: bool) -> void:
	_active = active
	visible = active
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if active else Input.MOUSE_MODE_VISIBLE
	_apply_verb()


## True while this cursor replaces the system mouse.
func is_active() -> bool:
	return _active


## Shows the icon and label for [param new_verb] (one of [constant VERBS]),
## with no target name. Unknown verbs fall back to the default arrow.
func set_verb(new_verb: StringName) -> void:
	show_target(new_verb)


## Shows [param new_verb]'s icon and a label for [param new_name]: "Look at
## Dolphin Fresco" in the world, the item name over a satchel item, or the plain
## text of a UI button. While an item is held the label says how it would be used.
func show_target(new_verb: StringName, new_name: String = "", kind: TargetKind = TargetKind.WORLD) -> void:
	if not _icons.has(new_verb):
		new_verb = VERB_DEFAULT
	if new_verb == verb and new_name == target_name and kind == target_kind:
		return
	verb = new_verb
	target_name = new_name
	target_kind = kind
	_apply_verb()


## Shows [param item_id]'s icon on the cursor ("" = back to verb icons).
func set_held_item(item_id: String) -> void:
	if item_id == held_item:
		return
	held_item = item_id
	_held_icon = GameData.get_item_icon(item_id) if not item_id.is_empty() else null
	_apply_verb()


## The label text for [param for_verb], from data/ui/cursor.json ("" if none).
func get_label_text(for_verb: StringName) -> String:
	return _labels.get(for_verb, "")


## The label currently shown (or that would be shown inside the window).
func get_current_label() -> String:
	return _label.text


func _apply_verb() -> void:
	if _held_icon != null:
		_icon.texture = _held_icon
		_click_point = (_held_icon.get_size() * 0.5).floor()
	else:
		_icon.texture = _glow_icons[verb] if _glowing and _glow_icons.has(verb) else _icons[verb]
		_click_point = _click_points.get(verb, Vector2.ZERO)
	var text := _compose_label()
	_label.text = text
	_label.visible = _inside_window and not text.is_empty()
	_icon.visible = _inside_window
	_label.size = Vector2.ZERO  # shrink to fit the new text
	_process(0.0)


func _compose_label() -> String:
	if target_kind == TargetKind.UI:
		return target_name
	if not held_item.is_empty():
		var item_name := GameData.get_item_name(held_item)
		if target_name.is_empty():
			return String(_held_templates.get("alone", "{item}")).format({"item": item_name})
		var key := "with" if target_kind == TargetKind.ITEM else "on"
		return String(_held_templates.get(key, "")).format({"item": item_name, "name": target_name})
	if target_name.is_empty():
		return _labels.get(verb, "")
	var template: String = _named.get(verb, "")
	return template.format({"name": target_name}) if not template.is_empty() else String(_labels.get(verb, ""))


## Swaps a glowing verb's icon on and off every GLOW_SECONDS.
func _update_glow(delta: float) -> void:
	if not _glow_icons.has(verb) or _held_icon != null:
		_glowing = false
		return
	_glow_time += delta
	var glowing := fmod(_glow_time, GLOW_SECONDS * 2.0) < GLOW_SECONDS
	if glowing != _glowing:
		_glowing = glowing
		_icon.texture = _glow_icons[verb] if _glowing else _icons[verb]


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
	for section: String in ["named", "held_item"]:
		var value: Variant = data.get(section)
		if typeof(value) == TYPE_DICTIONARY:
			if section == "named":
				_named = value
			else:
				_held_templates = value
		elif not data.is_empty():
			push_error("SmartCursor: '%s' has no \"%s\" section; labels will be shorter." % [LABELS_PATH, section])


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
## The magnifier also gets a second, glowing version (one pixel bigger all round,
## so both versions share a click point).
func _make_glyph_icon(for_verb: StringName) -> void:
	var rows: Array = _GLYPHS[for_verb]
	var glyph_height := rows.size()
	var glyph_width := String(rows[0]).length()
	var texture := PixelGlyph.make_texture(rows)
	var padding := 0
	if for_verb == VERB_INSPECT:
		padding = 1
		_glow_icons[for_verb] = _make_glow(texture, GLOW_COLOR)
		texture = _make_glow(texture, Color(0, 0, 0, 0))
	_icons[for_verb] = texture
	if for_verb == VERB_DEFAULT:
		_click_points[for_verb] = Vector2(1, 1)  # the arrow's tip
	elif _GLYPH_CLICK_POINTS.has(for_verb):
		var point: Vector2i = _GLYPH_CLICK_POINTS[for_verb]
		_click_points[for_verb] = Vector2(1 + padding + point.x, 1 + padding + point.y)
	else:
		_click_points[for_verb] = Vector2(1 + (glyph_width >> 1), 1 + (glyph_height >> 1))


## A copy of [param texture] one pixel bigger on every side, with a soft
## [param color] halo around its shape (alpha 0 = no halo, just the padding).
static func _make_glow(texture: Texture2D, color: Color) -> ImageTexture:
	var source := texture.get_image()
	var image := Image.create(source.get_width() + 2, source.get_height() + 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	if color.a > 0.0:
		for y in source.get_height():
			for x in source.get_width():
				if source.get_pixel(x, y).a <= 0.0:
					continue
				for step: Vector2i in [Vector2i(0, 1), Vector2i(2, 1), Vector2i(1, 0), Vector2i(1, 2)]:
					var target := Vector2i(x, y) + step
					if image.get_pixelv(target).a <= 0.0:
						image.set_pixelv(target, color)
	image.blend_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), Vector2i.ONE)
	return ImageTexture.create_from_image(image)


func _on_mouse_entered_window() -> void:
	_inside_window = true
	_apply_verb()


func _on_mouse_exited_window() -> void:
	_inside_window = false
	_apply_verb()
