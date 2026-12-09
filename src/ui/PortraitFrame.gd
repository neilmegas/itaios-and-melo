class_name PortraitFrame
extends Control
## One dialogue portrait: a name plate above a framed 64x64 portrait.
##
## The DialogueBox has two of these, left and right. Both are this same script
## with the same sizes, border, name plate and text size, so Itaios' and Melo's
## frames can never differ (equal partners, CLAUDE.md section 6).
## The only difference allowed is the speaking state, and it works the same for
## everyone: the speaker is full brightness and animates, the listener dims a little.
##
## Art: art/portraits/<id>/<id>_<expression>.png, a horizontal strip of 64x64
## frames drawn facing RIGHT. Frame 0 = mouth closed, frame 1 = mouth open
## (2-frame talking). A single frame also works: it then bobs 1 px while talking.
## The right-hand frame mirrors real art so both characters face the middle.
## A missing file shows AssetLoader's labelled placeholder (never mirrored, so the
## label stays readable).
##
## Layout (Stage 13): the portrait is a child of the frame, anchored to fill it
## inside the frame's 2 px border, and the frame clips it. So the portrait can never
## be drawn outside its own frame, whatever size or position the frame is given.

const PORTRAIT_SIZE := Vector2i(64, 64)
const BORDER := 2
const PLATE_HEIGHT := 11
const PLATE_GAP := 1
const PLATE_FONT_SIZE := 8
const PLATE_MIN_WIDTH := 40
const ART_PATH := "res://art/portraits/%s/%s_%s.png"
const EXPRESSIONS: PackedStringArray = ["neutral", "happy", "surprised", "thinking", "worried", "suspicious"]
const DEFAULT_EXPRESSION := "neutral"
## Talking animation speed (frames per second).
const TALK_FPS := 7.0
## Brightness of the listening frame (1.0 = speaker). The same for every character.
const LISTENER_TINT := Color(0.72, 0.70, 0.76)
const TINT_SECONDS := 0.12

## Mirror real portrait art so it faces left (set on the right-hand frame).
@export var mirror_art: bool = false

var _speaker_id: String = ""
var _expression: String = ""
var _strip: Texture2D
var _frame_count: int = 1
var _talking: bool = false
var _talk_time: float = 0.0
var _active: bool = true
var _tint_tween: Tween

var _frame: TextureRect
var _portrait: TextureRect
var _atlas: AtlasTexture
var _plate: PanelContainer
var _plate_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_size := PORTRAIT_SIZE + Vector2i(BORDER * 2, BORDER * 2)
	custom_minimum_size = Vector2(frame_size.x, frame_size.y + PLATE_HEIGHT + PLATE_GAP)
	size = custom_minimum_size

	# The frame sits under the name plate at its exact pixel size (68x68), and
	# clips what is inside it.
	_frame = TextureRect.new()
	_frame.name = "Frame"
	_frame.texture = PixelUI.make_portrait_frame(PORTRAIT_SIZE)
	_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_frame.clip_contents = true
	_frame.custom_minimum_size = Vector2(frame_size)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_frame.position = Vector2(0, PLATE_HEIGHT + PLATE_GAP)
	_frame.size = Vector2(frame_size)

	# The portrait fills the frame inside its border, kept square and centred.
	_atlas = AtlasTexture.new()
	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.texture = _atlas
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_portrait)
	_portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	_set_bob(0)

	_plate = PanelContainer.new()
	_plate.name = "NamePlate"
	_plate.add_theme_stylebox_override("panel", PixelUI.make_box(PixelUI.TERRACOTTA, PixelUI.INK, Vector4i(4, 0, 4, 0)))
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	_plate_label = Label.new()
	_plate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plate_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_plate_label.add_theme_font_size_override("font_size", PLATE_FONT_SIZE)
	_plate_label.add_theme_color_override("font_color", PixelUI.CREAM)
	_plate.add_child(_plate_label)

	clear()


func _process(delta: float) -> void:
	if not _talking:
		return
	_talk_time += delta
	var beat := floori(_talk_time * TALK_FPS) % 2
	if _frame_count > 1:
		_set_strip_frame(beat)
	else:
		_set_bob(beat)  # 1 px bob for single-frame art


## Shows [param speaker_id] with [param display_name] on the plate and the given
## [param expression] (one of [constant EXPRESSIONS]; unknown ones use neutral).
func show_character(speaker_id: String, display_name: String, expression: String = DEFAULT_EXPRESSION) -> void:
	if not EXPRESSIONS.has(expression):
		expression = DEFAULT_EXPRESSION
	visible = true
	_plate_label.text = display_name
	_layout_plate()
	if speaker_id == _speaker_id and expression == _expression:
		return
	_speaker_id = speaker_id
	_expression = expression
	var path := ART_PATH % [speaker_id, speaker_id, expression]
	# A character drawn with only a neutral face uses it for every expression
	# (Stage 12), instead of a checkerboard.
	if expression != DEFAULT_EXPRESSION and not AssetLoader.has_texture(path):
		var neutral := ART_PATH % [speaker_id, speaker_id, DEFAULT_EXPRESSION]
		if AssetLoader.has_texture(neutral):
			path = neutral
	var is_real_art := AssetLoader.has_texture(path)
	_strip = AssetLoader.load_texture(path, PORTRAIT_SIZE)
	_frame_count = maxi(1, floori(float(_strip.get_width()) / float(PORTRAIT_SIZE.x)))
	_portrait.flip_h = mirror_art and is_real_art
	_set_strip_frame(0)
	_set_bob(0)


## Hides the frame (nobody on this side).
func clear() -> void:
	_speaker_id = ""
	_expression = ""
	set_talking(false)
	visible = false


## Speaker ID shown in this frame ("" if empty).
func get_speaker() -> String:
	return _speaker_id


## Expression shown in this frame ("" if empty).
func get_expression() -> String:
	return _expression


## Full brightness for the speaker (true) or the gentle listener dim (false).
func set_active(active: bool, animate: bool = true) -> void:
	_active = active
	var target := Color.WHITE if active else LISTENER_TINT
	if _tint_tween != null:
		_tint_tween.kill()
	if not animate or modulate == target:
		modulate = target
		return
	_tint_tween = create_tween()
	_tint_tween.tween_property(self, "modulate", target, TINT_SECONDS)


## True while this frame is drawn at full brightness.
func is_active() -> bool:
	return _active


## Starts or stops the talking animation. Stopping closes the mouth.
func set_talking(talking: bool) -> void:
	_talking = talking
	_talk_time = 0.0
	if _atlas != null and _strip != null:
		_set_strip_frame(0)
	if _portrait != null:
		_set_bob(0)


## Places the portrait inside the frame's border, raised [param lift] pixels
## (the talking bob of single-frame art). Offsets only: the anchors do the rest.
func _set_bob(lift: int) -> void:
	_portrait.offset_left = BORDER
	_portrait.offset_right = -BORDER
	_portrait.offset_top = BORDER - lift
	_portrait.offset_bottom = -BORDER - lift


func _set_strip_frame(index: int) -> void:
	if _strip == null:
		return
	_atlas.atlas = _strip
	var column := clampi(index, 0, _frame_count - 1)
	_atlas.region = Rect2(column * PORTRAIT_SIZE.x, 0, PORTRAIT_SIZE.x, mini(PORTRAIT_SIZE.y, _strip.get_height()))


## Centres the name plate over the frame, at least PLATE_MIN_WIDTH wide.
func _layout_plate() -> void:
	var label_width := _plate_label.get_combined_minimum_size().x + 8.0
	var plate_width := maxf(label_width, PLATE_MIN_WIDTH)
	_plate.size = Vector2(plate_width, PLATE_HEIGHT)
	_plate.position = Vector2(roundf((size.x - plate_width) * 0.5), 0)
