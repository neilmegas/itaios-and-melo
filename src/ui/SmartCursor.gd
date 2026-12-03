class_name SmartCursor
extends CanvasLayer
## Single-click contextual cursor: a crisp pixel icon plus a short hover label.
##
## Rooms call set_verb() every frame with what is under the mouse:
## "walk", "look", "pick_up", "talk", "use", "send_melo", "go_to", or "" for the
## plain pointer. One left click then does that action.
##
## Icons: res://art/ui/ui_cursor_<verb>.png through AssetLoader (procedural
## pixel icons while the art is missing). Labels: the "cursor" section of
## data/ui_text.json; a missing entry falls back to the verb name ("Pick Up").
## The system mouse pointer is hidden while this cursor exists.

const VERBS := ["walk", "look", "pick_up", "talk", "use", "send_melo", "go_to"]
const ICON_PATH := "res://art/ui/ui_cursor_%s.png"
const TEXT_PATH := "res://data/ui_text.json"
## The pointer's tip is its top-left pixel; verb icons are centred on the mouse.
const POINTER_OFFSET := Vector2(-1, -1)
const ICON_OFFSET := Vector2(-8, -8)
const SCREEN_MARGIN := 2.0

@onready var _pointer: Node2D = $Pointer
@onready var _icon: Sprite2D = $Pointer/Icon
@onready var _label: Label = $Pointer/HoverLabel

var verb := ""
var _icons: Dictionary = {}
var _labels: Dictionary = {}


func _ready() -> void:
	add_to_group("smart_cursor")
	_icons["pointer"] = AssetLoader.load_texture(ICON_PATH % "pointer")
	for each: String in VERBS:
		_icons[each] = AssetLoader.load_texture(ICON_PATH % each)
		_labels[each] = DataLoader.get_text(TEXT_PATH, "cursor", each, each.capitalize())
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_apply_verb()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_delta: float) -> void:
	var mouse := get_viewport().get_mouse_position()
	_pointer.position = mouse
	if _label.visible:
		# Keep the label fully on screen near the edges.
		var screen := get_viewport().get_visible_rect().size
		var width := _label.size.x
		var left := clampf(mouse.x - width * 0.5, SCREEN_MARGIN, screen.x - width - SCREEN_MARGIN)
		_label.position.x = left - mouse.x
		var below := mouse.y + 10.0 + _label.size.y <= screen.y - SCREEN_MARGIN
		_label.position.y = 10.0 if below else -10.0 - _label.size.y


## Shows the icon and label for [param new_verb]; "" (or an unknown verb) shows the plain pointer.
func set_verb(new_verb: String) -> void:
	var clean := new_verb if new_verb in VERBS else ""
	if clean == verb:
		return
	verb = clean
	_apply_verb()


func _apply_verb() -> void:
	var key := verb if not verb.is_empty() else "pointer"
	_icon.texture = _icons[key]
	_icon.position = POINTER_OFFSET if verb.is_empty() else ICON_OFFSET
	_label.text = _labels.get(verb, "")
	_label.visible = not verb.is_empty()
