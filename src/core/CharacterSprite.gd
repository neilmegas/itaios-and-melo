class_name CharacterSprite
extends Node2D
## Draws one character from art/characters/<id>/<id>_<animation>.png.
##
## Itaios and Melo both use this same node, so they always share the same canvas,
## shadow, depth scaling and pixel rules (equal partners, CLAUDE.md section 6).
##
## - Art is a horizontal strip of frames that face RIGHT. Facing left flips it.
## - The node's origin is the character's feet. The art's bottom-centre sits there.
## - A missing file shows AssetLoader's placeholder at the frame size.
## - Art with a single frame (a still pose, or a placeholder) gets procedural
##   motion in whole pixels, so no character ever looks frozen (Stage 12):
##   - idle: gentle breathing. Every few seconds the upper body rises 1 px (the
##     waist row is drawn twice), and each character breathes at its own pace;
##   - any other animation (walking, flying): a 1 px step bob, two steps a second;
##   - talking: while this character's conversation line is typing, the upper body
##     nods 1 px, quickly.
##   Strips with several frames animate themselves and get none of this.
## - The character's anchor is snapped to whole pixels ([method snap_to_pixels]).
## - Depth scale is snapped so the drawn height is a whole number of pixels
##   (the character-only exception in CLAUDE.md section 3).

const ART_PATH := "res://art/characters/%s/%s_%s.png"
const SHADOW_COLOR := Color(0.24, 0.10, 0.04, 0.32)
## Breathing: seconds per breath (each character varies it a little), and the
## part of it spent breathed in.
const BREATH_SECONDS := 2.6
const BREATH_IN_SHARE := 0.42
## Talking: nods per second while the character's line is typing.
const TALK_NODS_PER_SECOND := 5.0
## Where the upper body starts to rise, as a share of the art's height from the top.
const WAIST_SHARE := 0.56

## Data ID of the character, for example "itaios" or "melo".
@export var character_id: String = ""
## Animation names this character uses. Each one is a file: <id>_<name>.png.
@export var animations: PackedStringArray = PackedStringArray(["idle"])
## Size of one frame. Itaios and Melo share 48x64 (CLAUDE.md section 6).
@export var frame_size: Vector2i = Vector2i(48, 64)
## Frames per second for strip animations.
@export_range(1.0, 30.0, 0.5) var frames_per_second: float = 8.0
## Size of the oval floor shadow, in pixels at depth scale 1.0.
@export var shadow_size: Vector2i = Vector2i(26, 6)

## Whole pixels the body floats above the shadow (Melo hovers, Itaios stands).
var elevation: int = 0:
	set(value):
		elevation = value
		_update_body_position()

var _body: Sprite2D
var _upper: Sprite2D  # the upper body of single-frame art, for breathing and talking
var _shadow: Sprite2D
var _textures: Dictionary = {}  # animation name -> Texture2D
var _frame_counts: Dictionary = {}  # animation name -> int
var _animation: String = ""
var _frame_time: float = 0.0
var _step_bob: int = 0
var _texture_height: int = 0
var _lift: int = 0  # 1 while the upper body is raised
var _breath_seconds: float = BREATH_SECONDS
var _breath_time: float = 0.0
var _speaking: bool = false  # this character said the conversation's current line

static var _shadow_cache: Dictionary = {}  # "WxH" -> ImageTexture


func _ready() -> void:
	_shadow = Sprite2D.new()
	_shadow.name = "Shadow"
	_shadow.texture = _make_shadow(shadow_size)
	add_child(_shadow)

	_body = Sprite2D.new()
	_body.name = "Body"
	_body.centered = false
	add_child(_body)

	_upper = Sprite2D.new()
	_upper.name = "UpperBody"
	_upper.centered = false
	_upper.region_enabled = true
	_upper.visible = false
	add_child(_upper)

	# Each character breathes at its own pace, so a crowd never moves in step.
	var seed_value := absi(hash(character_id + str(get_instance_id())))
	_breath_seconds = BREATH_SECONDS * (0.85 + float(seed_value % 31) / 100.0)
	_breath_time = float(seed_value % 997) / 997.0 * _breath_seconds

	for animation: String in animations:
		_load_animation(animation)
	if not animations.is_empty():
		play(animations[0])

	DialogueManager.line_shown.connect(_on_line_shown)
	DialogueManager.conversation_ended.connect(_on_conversation_ended)


func _process(delta: float) -> void:
	var frames: int = _frame_counts.get(_animation, 1)
	_frame_time += delta
	_breath_time = fmod(_breath_time + delta, _breath_seconds)
	var frame := floori(_frame_time * frames_per_second)
	var lift := 0
	if frames > 1:
		_body.frame = frame % frames
		_step_bob = 0
	elif _animation != "idle":
		_step_bob = (frame >> 1) % 2  # one step up and down per two frames
	else:
		_step_bob = 0
		if is_talking():
			lift = floori(_frame_time * TALK_NODS_PER_SECOND * 2.0) % 2
		elif _breath_time < _breath_seconds * BREATH_IN_SHARE:
			lift = 1
	if lift != _lift:
		_lift = lift
		_update_regions()
	_update_body_position()


## True while this character's conversation line is still typing (Stage 12).
func is_talking() -> bool:
	if not _speaking or not DialogueManager.is_active():
		return false
	var box := DialogueManager.get_box()
	return box != null and box.is_typing()


## 1 while the upper body is raised (breathing in, or a talking nod), else 0.
func get_lift() -> int:
	return _lift


## Switches to [param animation] (for example "idle" or "walk_side").
## Does nothing if it is already playing.
func play(animation: String) -> void:
	if animation == _animation:
		return
	if not _textures.has(animation):
		_load_animation(animation)
	_animation = animation
	_frame_time = 0.0
	var texture: Texture2D = _textures[animation]
	var frames: int = _frame_counts[animation]
	_body.texture = texture
	_body.hframes = frames
	_body.frame = 0
	var frame_width := floori(float(texture.get_width()) / float(frames))
	_texture_height = texture.get_height()
	_body.offset = Vector2(-(frame_width >> 1), -texture.get_height())
	_upper.texture = texture
	_upper.offset = _body.offset
	_lift = 0
	_update_regions()
	_update_body_position()


## Name of the animation that is playing.
func get_animation() -> String:
	return _animation


## Flips the art to face left (true) or right (false).
func set_facing_left(facing_left: bool) -> void:
	_body.flip_h = facing_left
	_upper.flip_h = facing_left


## Applies the room's depth scale. The drawn height is snapped to whole pixels.
func set_depth_scale(depth_scale: float) -> void:
	var height := float(maxi(_texture_height if _texture_height > 0 else frame_size.y, 1))
	var snapped_scale := maxf(roundf(depth_scale * height) / height, 1.0 / height)
	scale = Vector2(snapped_scale, snapped_scale)


## How far above the feet the top of the art is drawn, in world pixels
## (art height plus hover height, times the depth scale).
func get_top_offset() -> float:
	var height := _texture_height if _texture_height > 0 else frame_size.y
	return float(height + elevation) * scale.y


## Moves this node so the character's anchor lands on a whole pixel,
## while the parent keeps its exact (fractional) position for smooth movement.
func snap_to_pixels() -> void:
	var parent := get_parent() as Node2D
	if parent != null:
		position = parent.global_position.round() - parent.global_position


func _load_animation(animation: String) -> void:
	var path := ART_PATH % [character_id, character_id, animation]
	# Stage 12: a character drawn as one still pose (only <id>_idle.png) walks and flies
	# with that pose and the procedural bob, rather than showing a placeholder.
	var idle_path := ART_PATH % [character_id, character_id, "idle"]
	if animation != "idle" and not AssetLoader.has_texture(path) and AssetLoader.has_texture(idle_path):
		path = idle_path
	var texture := AssetLoader.load_texture(path, frame_size)
	_textures[animation] = texture
	_frame_counts[animation] = maxi(1, floori(float(texture.get_width()) / float(maxi(frame_size.x, 1))))


## Single-frame art is drawn in two parts: the legs ([member _body]) and the upper
## body ([member _upper]). Raising the upper body 1 px repeats the waist row once,
## so the figure stays whole and every pixel stays square.
func _update_regions() -> void:
	if _body == null or _body.texture == null:
		return
	var frames: int = _frame_counts.get(_animation, 1)
	if frames > 1:
		_body.region_enabled = false
		_upper.visible = false
		return
	var size := Vector2i(_body.texture.get_size())
	var waist := clampi(roundi(float(size.y) * WAIST_SHARE), 1, size.y - 1)
	_body.region_enabled = true
	_body.region_rect = Rect2(0, waist, size.x, size.y - waist)
	_body.offset = Vector2(-(size.x >> 1), -size.y + waist)
	_upper.visible = true
	_upper.region_rect = Rect2(0, 0, size.x, waist + _lift)
	_upper.offset = Vector2(-(size.x >> 1), -size.y - _lift)


func _update_body_position() -> void:
	if _body != null:
		_body.position = Vector2(0, -elevation - _step_bob)
		_upper.position = _body.position


func _on_line_shown(_line_id: String, speaker_id: String) -> void:
	_speaking = speaker_id == character_id


func _on_conversation_ended(_conversation_id: String) -> void:
	_speaking = false


## A soft pixel-edged oval, built in code (it is not an art asset).
static func _make_shadow(size: Vector2i) -> ImageTexture:
	var key := "%dx%d" % [size.x, size.y]
	if _shadow_cache.has(key):
		var cached: ImageTexture = _shadow_cache[key]
		return cached
	var width := maxi(size.x, 2)
	var height := maxi(size.y, 2)
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var radius := Vector2(width, height) * 0.5
	for y in height:
		for x in width:
			var d := Vector2((x + 0.5 - radius.x) / radius.x, (y + 0.5 - radius.y) / radius.y)
			if d.length_squared() <= 1.0:
				image.set_pixel(x, y, SHADOW_COLOR)
	var texture := ImageTexture.create_from_image(image)
	_shadow_cache[key] = texture
	return texture
