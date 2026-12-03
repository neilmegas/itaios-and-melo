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
##   Single-frame moving animations (such as placeholders) get a 1 px step bob,
##   so idle and walk still look different.
## - The character's anchor is snapped to whole pixels ([method snap_to_pixels]).
## - Depth scale is snapped so the drawn height is a whole number of pixels
##   (the character-only exception in CLAUDE.md section 3).

const ART_PATH := "res://art/characters/%s/%s_%s.png"
const SHADOW_COLOR := Color(0.24, 0.10, 0.04, 0.32)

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
var _shadow: Sprite2D
var _textures: Dictionary = {}  # animation name -> Texture2D
var _frame_counts: Dictionary = {}  # animation name -> int
var _animation: String = ""
var _frame_time: float = 0.0
var _step_bob: int = 0
var _texture_height: int = 0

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

	for animation: String in animations:
		_load_animation(animation)
	if not animations.is_empty():
		play(animations[0])


func _process(delta: float) -> void:
	var frames: int = _frame_counts.get(_animation, 1)
	_frame_time += delta
	var frame := floori(_frame_time * frames_per_second)
	if frames > 1:
		_body.frame = frame % frames
		_step_bob = 0
	elif _animation != "idle":
		_step_bob = (frame >> 1) % 2  # one step up and down per two frames
	else:
		_step_bob = 0
	_update_body_position()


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
	_update_body_position()


## Name of the animation that is playing.
func get_animation() -> String:
	return _animation


## Flips the art to face left (true) or right (false).
func set_facing_left(facing_left: bool) -> void:
	_body.flip_h = facing_left


## Applies the room's depth scale. The drawn height is snapped to whole pixels.
func set_depth_scale(depth_scale: float) -> void:
	var height := float(maxi(frame_size.y, 1))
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
	var texture := AssetLoader.load_texture(path, frame_size)
	_textures[animation] = texture
	_frame_counts[animation] = maxi(1, floori(float(texture.get_width()) / float(maxi(frame_size.x, 1))))


func _update_body_position() -> void:
	if _body != null:
		_body.position = Vector2(0, -elevation - _step_bob)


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
