class_name CityMap
extends CanvasLayer
## The City Map: one-click fast travel between unlocked places.
## Runs on CanvasLayer 30 (overlays, CLAUDE.md section 3).
##
## - Opens from the HUD map button or M; closes with M, Esc, right-click or the X.
## - Shows a pin for every room in GameState.unlocked_rooms, at its
##   "map_position" from data/chN/rooms.json. The current room's pin is gold.
##   Click another pin to travel there (SceneRouter fades, using the "default"
##   EntryMarker). A room unlocks when the partners first walk into it.
## - The map picture is art/ui/ui_city_map.png (480x270). Until it exists, the
##   parchment blockout drawn in CityMap.tscn (nodes in the "blockout" group)
##   stands in. Region names are Labels under RegionLabels, named by region ID,
##   with text from data/ui/hud.json.

## Emitted when the player picks a room to travel to.
signal travel_requested(room_id: String)
signal opened()
signal closed()

const MAP_ART_PATH := "res://art/ui/ui_city_map.png"
const PIN_ART_PATH := "res://art/ui/ui_map_pin.png"
const HERE_PIN_ART_PATH := "res://art/ui/ui_map_pin_here.png"
const CLOSE_ART_PATH := "res://art/ui/ui_close.png"
const MAP_SIZE := Vector2i(480, 270)
const BLOCKOUT_GROUP := &"blockout"
## A round-headed map pin. Its tip (bottom pixel) marks the spot.
const PIN_GLYPH := [
	"..rrrr..",
	".rwwrrr.",
	"rrwrrrrr",
	"rrrrrrrr",
	"rrrrrrrr",
	".rrrrrr.",
	"..rrrr..",
	"...rr...",
	"...rr...",
	"...r....",
]
## Pixel (inside the pin texture, outline included) that sits on the map position.
const PIN_TIP := Vector2(4, 10)
const CLOSE_GLYPH := [
	"ttttttttt",
	"twwtttwwt",
	"ttwwtwwtt",
	"tttwwwttt",
	"ttwwtwwtt",
	"twwtttwwt",
	"ttttttttt",
]
const PIN_LABEL_GAP := 2.0
const HOVER_HOP := 1

var _pin_texture: Texture2D
var _here_texture: Texture2D
var _text: Dictionary = {}

@onready var _art: TextureRect = $Root/Art
@onready var _pins: Control = $Root/Pins
@onready var _title: Label = $Root/Title
@onready var _close_button: TextureButton = $Root/CloseButton
@onready var _region_labels: Node = $Root/RegionLabels
@onready var _pin_label_settings: LabelSettings = _title.label_settings.duplicate()


func _ready() -> void:
	visible = false
	_text = GameData.get_ui_section("city_map")
	_title.text = String(_text.get("title", ""))
	var regions: Variant = _text.get("regions", {})
	for label: Node in _region_labels.get_children():
		if label is Label and typeof(regions) == TYPE_DICTIONARY:
			(label as Label).text = String((regions as Dictionary).get(String(label.name), ""))

	var here_palette := PixelGlyph.PALETTE.duplicate()
	here_palette["r"] = PixelGlyph.PALETTE["y"]
	_pin_texture = PixelGlyph.art_or_glyph(PIN_ART_PATH, PIN_GLYPH)
	_here_texture = PixelGlyph.art_or_glyph(HERE_PIN_ART_PATH, PIN_GLYPH, here_palette)
	_pin_label_settings.font_size = 8

	_close_button.texture_normal = PixelGlyph.art_or_glyph(CLOSE_ART_PATH, CLOSE_GLYPH)
	_close_button.set_meta(GameUI.META_CURSOR_LABEL, String(_text.get("close", "")))
	_close_button.pressed.connect(close)

	var has_art := AssetLoader.has_texture(MAP_ART_PATH)
	_art.texture = AssetLoader.load_texture(MAP_ART_PATH, MAP_SIZE)  # records it if missing
	_art.visible = has_art
	for node: Node in get_tree().get_nodes_in_group(BLOCKOUT_GROUP):
		if is_ancestor_of(node) and node is CanvasItem:
			(node as CanvasItem).visible = not has_art

	GameState.unlocked_rooms_changed.connect(_refresh_if_open)
	GameState.room_changed.connect(func(_room_id: String, _previous: String) -> void: _refresh_if_open())


## Shows the map with a pin for every unlocked room.
func open() -> void:
	if visible:
		return
	_rebuild_pins()
	visible = true
	opened.emit()


## Hides the map.
func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func is_open() -> bool:
	return visible


## The room IDs that currently have a pin (for tests and the DebugConsole).
func get_pinned_rooms() -> Array[String]:
	var result: Array[String] = []
	for pin: Node in _pins.get_children():
		if pin.has_meta("room_id"):
			result.append(String(pin.get_meta("room_id")))
	return result


func _refresh_if_open() -> void:
	if visible:
		_rebuild_pins()


func _rebuild_pins() -> void:
	for child: Node in _pins.get_children():
		_pins.remove_child(child)
		child.queue_free()
	var chapter := GameState.current_chapter
	for room_id: String in GameData.get_room_ids():
		# Stage 8: only the current chapter's rooms (each chapter is its own case).
		if not chapter.is_empty() and GameData.get_room_chapter(room_id) != chapter:
			continue
		if GameState.is_room_unlocked(room_id):
			_add_pin(room_id)


func _add_pin(room_id: String) -> void:
	var room := GameData.get_room(room_id)
	var room_name := String(room.get("name", room_id))
	var spot: Vector2 = room.get("map_position", Vector2.ZERO)
	var here := room_id == GameState.current_room

	var pin := TextureButton.new()
	pin.name = room_id
	pin.texture_normal = _here_texture if here else _pin_texture
	pin.focus_mode = Control.FOCUS_NONE
	pin.position = (spot - PIN_TIP).round()
	pin.size = pin.texture_normal.get_size()
	pin.set_meta("room_id", room_id)
	var template := String(_text.get("you_are_here" if here else "travel", "{name}"))
	pin.set_meta(GameUI.META_CURSOR_LABEL, template.format({"name": room_name}))
	pin.pressed.connect(_on_pin_pressed.bind(room_id))
	var base := pin.position
	pin.mouse_entered.connect(func() -> void: pin.position = base - Vector2(0, HOVER_HOP))
	pin.mouse_exited.connect(func() -> void: pin.position = base)
	_pins.add_child(pin)

	var label := Label.new()
	label.text = room_name
	label.label_settings = _pin_label_settings
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.add_child(label)
	label.reset_size()
	label.position = Vector2(roundf(PIN_TIP.x - label.size.x * 0.5), pin.size.y + PIN_LABEL_GAP)


func _on_pin_pressed(room_id: String) -> void:
	close()
	if room_id != GameState.current_room:
		travel_requested.emit(room_id)
