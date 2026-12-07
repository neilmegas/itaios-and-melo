class_name TheEnd
extends CanvasLayer
## The game's last screen (Stage 11): the room fades to warm sunrise gold, then a
## sunrise over the Acropolis appears with "THE END", Itaios and Melo side by side
## in two identical portrait frames (equal partners, CLAUDE.md section 6), and one
## button, Return to Title. There is no credits roll.
## Runs on CanvasLayer 40 (menus, CLAUDE.md section 3), in the persistent GameUI.
##
## GameUI opens it when a conversation line with "open_ending": true has been said
## (Chapter 5's Final Curtain Call), or with the console's "chapter" command in the
## finale chapter. The picture is art/backgrounds/bg_the_end.png (480x270) through
## AssetLoader, or a sunrise painted in code while it is missing. Text comes from
## data/ui/the_end.json.

## Emitted when the screen opens.
signal opened
## Emitted when it closes, for any reason.
signal closed
## Emitted when the player picks Return to Title (GameUI saves and goes back).
signal return_requested

const TEXT_PATH := "res://data/ui/the_end.json"
const TEXT_KEYS: PackedStringArray = ["heading", "return_button"]
const BACKGROUND_PATH := "res://art/backgrounds/bg_the_end.png"
const SCREEN_SIZE := Vector2i(480, 270)
const HEADING_FONT_SIZE := 26
const BUTTON_FONT_SIZE := 9
const PARTNER_EXPRESSION := "happy"
## Seconds: the room fades to gold, then the sunrise fades in over the gold.
const GOLD_SECONDS := 1.5
const REVEAL_SECONDS := 1.3
const SUNRISE_GOLD := Color("f6c35e")
const SPARKLE_SPOTS: Array[Vector2] = [
	Vector2(240, 44), Vector2(150, 40), Vector2(330, 40), Vector2(74, 168), Vector2(406, 168),
]
const ACTION_ADVANCE := &"advance_dialogue"
const ACTION_INTERACT := &"interact"

# The painted sunrise (used while bg_the_end.png is missing).
const SKY_BANDS: Array[Color] = [
	Color("5d4683"), Color("7c4f88"), Color("a15a88"), Color("c86b82"), Color("e1806f"),
	Color("f09a62"), Color("f7b85d"), Color("fbd06a"), Color("fde296"),
]
const HORIZON_Y := 196
const SUN_CENTER := Vector2i(240, 170)
const SUN_RADIUS := 26
const SUN_GLOW_RADIUS := 36
const SUN_COLOR := Color("fff3c8")
const SUN_GLOW := Color("fde69b")
const HILLS := Color("9a6273")
const CITY := Color("7d4d62")
const CITY_LIGHT := Color("f7c66a")
const ROCK := Color("6a3f55")
const ROCK_SHADE := Color("57334a")
const MARBLE := Color("f6dfae")
const MARBLE_SHADE := Color("d8b07a")
const GROUND := Color("4b2b3d")

var _ui_text: Dictionary = {}
var _time: float = 0.0
var _revealed: bool = false

@onready var _gold: ColorRect = %Gold
@onready var _content: Control = %Content
@onready var _picture: TextureRect = %Picture
@onready var _heading: Label = %Heading
@onready var _left: PortraitFrame = %LeftPortrait
@onready var _right: PortraitFrame = %RightPortrait
@onready var _return_button: Button = %ReturnButton


func _ready() -> void:
	_load_ui_text()
	_heading.text = _ui_text["heading"]
	_heading.add_theme_font_size_override("font_size", HEADING_FONT_SIZE)
	_heading.add_theme_color_override("font_color", PixelUI.CREAM)
	_heading.add_theme_color_override("font_outline_color", PixelUI.TERRACOTTA_DARK)
	_heading.add_theme_constant_override("outline_size", 4)
	_return_button.text = _ui_text["return_button"]
	PixelUI.style_text_button(_return_button, BUTTON_FONT_SIZE, true)
	_return_button.focus_mode = Control.FOCUS_NONE
	_return_button.pressed.connect(_on_return_pressed)
	_gold.color = SUNRISE_GOLD
	_gold.gui_input.connect(_on_gold_gui_input)
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	_gold.modulate.a = clampf(_time / GOLD_SECONDS, 0.0, 1.0)
	_content.modulate.a = clampf((_time - GOLD_SECONDS) / REVEAL_SECONDS, 0.0, 1.0)
	if _time >= GOLD_SECONDS + REVEAL_SECONDS:
		_reveal()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# Space, Enter or a click during the fade shows the whole screen at once.
	if not _revealed and (event.is_action_pressed(ACTION_ADVANCE) or event.is_action_pressed(ACTION_INTERACT)):
		_time = GOLD_SECONDS + REVEAL_SECONDS
		_process(0.0)
		get_viewport().set_input_as_handled()


## Fades in THE END over the room.
func open() -> void:
	_picture.texture = _make_picture()
	_left.show_character("itaios", GameData.get_speaker_name("itaios"), PARTNER_EXPRESSION)
	_right.show_character("melo", GameData.get_speaker_name("melo"), PARTNER_EXPRESSION)
	_left.set_active(true, false)
	_right.set_active(true, false)
	_time = 0.0
	_revealed = false
	_gold.modulate.a = 0.0
	_content.modulate.a = 0.0
	_return_button.visible = false
	visible = true
	set_process(true)
	print("[TheEnd] The adventure is complete.")
	opened.emit()


## Closes the screen (going back to the title, or the state being reset).
func close() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	closed.emit()


## True while the screen is showing.
func is_open() -> bool:
	return visible


## True once the fade has finished and the button is shown.
func is_revealed() -> bool:
	return visible and _revealed


func _reveal() -> void:
	if _revealed:
		return
	_revealed = true
	set_process(false)
	_gold.modulate.a = 1.0
	_content.modulate.a = 1.0
	_return_button.visible = true
	AudioManager.play_ui(AudioManager.SOUND_CHAPTER_COMPLETE)
	for spot: Vector2 in SPARKLE_SPOTS:
		SparkleBurst.spawn(_content, spot, SparkleBurst.GOLD, 12, 24.0)


func _on_return_pressed() -> void:
	return_requested.emit()


## Clicks never reach the room behind.
func _on_gold_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_gold.accept_event()


func _make_picture() -> Texture2D:
	if AssetLoader.has_texture(BACKGROUND_PATH):
		return AssetLoader.load_texture(BACKGROUND_PATH, SCREEN_SIZE)
	AssetLoader.load_texture(BACKGROUND_PATH, SCREEN_SIZE)  # listed as missing, like every stand-in
	return _paint_sunrise()


## A sunrise over the Acropolis in whole pixels: sky bands, the sun rising behind
## the Parthenon, the hills and roofs of Athens, and the Acropolis rock.
static func _paint_sunrise() -> ImageTexture:
	var image := Image.create(SCREEN_SIZE.x, SCREEN_SIZE.y, false, Image.FORMAT_RGBA8)
	var band_height := ceili(float(HORIZON_Y) / SKY_BANDS.size())
	for i in SKY_BANDS.size():
		image.fill_rect(Rect2i(0, i * band_height, SCREEN_SIZE.x, band_height), SKY_BANDS[i])
	_paint_disc(image, SUN_CENTER, SUN_GLOW_RADIUS, SUN_GLOW)
	_paint_disc(image, SUN_CENTER, SUN_RADIUS, SUN_COLOR)
	# Rays between the columns: thin pale lines fanning upwards.
	for ray in range(-3, 4):
		for step in range(0, 60):
			var x := SUN_CENTER.x + ray * floori(step * 0.9)
			var y := SUN_CENTER.y - SUN_GLOW_RADIUS - step
			if y >= 0 and x >= 0 and x < SCREEN_SIZE.x and step % 3 != 2:
				image.set_pixel(x, y, SUN_GLOW)
	# Distant hills, then the city's roofs with a few lit windows.
	for x in SCREEN_SIZE.x:
		var hill := HORIZON_Y - 8 - roundi(6.0 * sin(x / 37.0) + 4.0 * sin(x / 13.0 + 1.0))
		image.fill_rect(Rect2i(x, hill, 1, SCREEN_SIZE.y - hill), HILLS)
	for x in range(0, SCREEN_SIZE.x, 12):
		var roof := HORIZON_Y + 2 - (x * 7 % 9)
		image.fill_rect(Rect2i(x, roof, 10, SCREEN_SIZE.y - roof), CITY)
		if x % 36 == 0:
			image.fill_rect(Rect2i(x + 4, roof + 4, 2, 2), CITY_LIGHT)
	# The Acropolis rock: a wide flat top with sloping sides.
	for y in range(204, SCREEN_SIZE.y):
		var spread := (y - 204) * 2
		image.fill_rect(Rect2i(150 - spread, y, 180 + spread * 2, 1), ROCK)
		image.fill_rect(Rect2i(150 - spread, y, 10, 1), ROCK_SHADE)
	# The Parthenon on top, the sun showing between its columns.
	image.fill_rect(Rect2i(180, 196, 120, 8), MARBLE)
	image.fill_rect(Rect2i(176, 200, 128, 4), MARBLE_SHADE)
	image.fill_rect(Rect2i(184, 152, 112, 6), MARBLE)
	image.fill_rect(Rect2i(184, 157, 112, 1), MARBLE_SHADE)
	for i in 8:
		var column_x := 188 + i * 14
		image.fill_rect(Rect2i(column_x, 158, 6, 38), MARBLE)
		image.fill_rect(Rect2i(column_x + 4, 158, 2, 38), MARBLE_SHADE)
	for row in 14:
		var half := 56 - row * 4
		image.fill_rect(Rect2i(240 - half, 151 - row, half * 2, 1), MARBLE if row % 5 != 4 else MARBLE_SHADE)
	# The foreground terrace the partners stand on.
	image.fill_rect(Rect2i(0, 244, SCREEN_SIZE.x, SCREEN_SIZE.y - 244), GROUND)
	return ImageTexture.create_from_image(image)


static func _paint_disc(image: Image, center: Vector2i, radius: int, color: Color) -> void:
	for dy in range(-radius, radius + 1):
		var half := floori(sqrt(float(radius * radius - dy * dy)))
		var y := center.y + dy
		if y >= 0 and y < image.get_height():
			image.fill_rect(Rect2i(center.x - half, y, half * 2 + 1, 1), color)


func _load_ui_text() -> void:
	var data := DataLoader.load_dictionary(TEXT_PATH)
	var missing := PackedStringArray()
	for key: String in TEXT_KEYS:
		var value: Variant = data.get(key)
		_ui_text[key] = value if typeof(value) == TYPE_STRING else ""
		if typeof(value) != TYPE_STRING:
			missing.append(key)
	if not data.is_empty() and not missing.is_empty():
		push_error("TheEnd: '%s' has no text for: %s." % [TEXT_PATH, ", ".join(missing)])
