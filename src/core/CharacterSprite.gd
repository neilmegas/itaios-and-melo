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
## - Strips with several frames animate themselves, frame by frame.
## - Art with a single frame (a still pose, or a placeholder) gets procedural
##   motion instead (Stage 12, livelier since Stage 13), so no character ever
##   slides about frozen. It is all in WHOLE PIXELS: the art is drawn in slices
##   that move by whole pixels, and a row or column is repeated (or one row left
##   out) where two slices meet, so the figure stays whole and every pixel stays
##   square. Nothing is rotated or resampled (CLAUDE.md sections 2 and 3):
##   - Standing: breathing. Every few seconds the upper body rises 1 px (the waist
##     row is drawn twice); each character breathes at its own pace.
##   - Talking (this character's conversation line is typing): a gentle bounce.
##     The upper body rises 1 px, then the hips settle 1 px (one row below the
##     waist is left out), about twice a second. The feet stay planted.
##   - Walking: a stride synced to the real walking speed. On each step's contact
##     the hips squash 1 px; passing, the whole figure rises 1 px and stretches
##     1 px. The upper body leans 1 px into the walk while moving.
##   - Wings ([member flutter_wings], Melo): the wing side of the upper body (the
##     back [member wing_split_share] of the art) flutters outward 0, 1, 2, 1 px,
##     slowly while hovering and fast while flying; flying also leans 1 px forward.
##     Her float up and down is Melo.gd's [member elevation].
## - The character's anchor is snapped to whole pixels ([method snap_to_pixels]).
## - Depth scale is snapped so the drawn height is a whole number of pixels
##   (the character-only exception in CLAUDE.md section 3).

const ART_PATH := "res://art/characters/%s/%s_%s.png"
const SHADOW_COLOR := Color(0.24, 0.10, 0.04, 0.32)
## Breathing: seconds per breath (each character varies it a little), and the
## part of it spent breathed in.
const BREATH_SECONDS := 2.6
const BREATH_IN_SHARE := 0.42
## Talking bounce: the upper body's lift (+ = stretch, - = squash) for each beat,
## and beats per second.
const TALK_LIFTS: PackedInt32Array = [1, 1, 0, -1]
const TALK_BEATS_PER_SECOND := 8.0
## Where the upper body starts, as a share of the art's height from the top.
const WAIST_SHARE := 0.56
## Walking: art pixels travelled per step at depth scale 1.0. The stride follows
## the real speed, so a slower walk (far from the camera) steps more slowly.
const STRIDE_PIXELS := 30.0
## Walking: per quarter step, the whole-figure rise and the upper body's lift.
const STRIDE_BOBS: PackedInt32Array = [0, 0, 1, 1]
const STRIDE_LIFTS: PackedInt32Array = [-1, 0, 1, 0]
## Below this speed (px/s) a character counts as standing still: no lean.
const MOVING_SPEED := 6.0
## Wing flutter: how far the wings spread for each beat, and beats per second
## while hovering and while flying.
const WING_SPREADS: PackedInt32Array = [0, 1, 2, 1]
const WING_BEATS_HOVER := 6.0
const WING_BEATS_FLYING := 16.0

## Data ID of the character, for example "itaios" or "melo".
@export var character_id: String = ""
## Animation names this character uses. Each one is a file: <id>_<name>.png.
@export var animations: PackedStringArray = PackedStringArray(["idle"])
## Size of one frame. Itaios and Melo share 52x70 (CLAUDE.md section 6; 48x64
## before Stage 13).
@export var frame_size: Vector2i = Vector2i(52, 70)
## Frames per second for strip animations.
@export_range(1.0, 30.0, 0.5) var frames_per_second: float = 8.0
## Size of the oval floor shadow, in pixels at depth scale 1.0.
@export var shadow_size: Vector2i = Vector2i(26, 6)
## Single-frame art with wings at its back (Melo): the wings flutter (Stage 13).
@export var flutter_wings: bool = false
## Where the wings end, as a share of the art's width from its back (left) edge.
@export_range(0.05, 0.95, 0.01) var wing_split_share: float = 0.37

## Whole pixels the body floats above the shadow (Melo hovers, Itaios stands).
var elevation: int = 0:
	set(value):
		elevation = value
		_update_parts()

var _body: Sprite2D  # the whole art for strips; the legs of single-frame art
var _upper: Sprite2D  # the upper body of single-frame art (its front, with wings)
var _wing: Sprite2D  # the wing side of the upper body ([member flutter_wings] only)
var _shadow: Sprite2D
var _textures: Dictionary = {}  # animation name -> Texture2D
var _frame_counts: Dictionary = {}  # animation name -> int
var _animation: String = ""
var _frame_time: float = 0.0
var _texture_size: Vector2i = Vector2i.ZERO
var _facing_left: bool = false
var _breath_seconds: float = BREATH_SECONDS
var _breath_time: float = 0.0
var _speaking: bool = false  # this character said the conversation's current line
var _last_anchor: Vector2 = Vector2.ZERO
var _has_last_anchor: bool = false
var _speed: float = 0.0  # smoothed speed of the parent, in px/s
var _stride: float = 0.0  # steps taken (the fraction is the phase of this step)
# The procedural pose, in whole art pixels.
var _bob: int = 0  # the whole figure rises
var _lift: int = 0  # + the upper body stretches up, - the hips squash
var _lean: int = 0  # the upper body leans forward
var _spread: int = 0  # the wings spread outward

static var _shadow_cache: Dictionary = {}  # "WxH" -> ImageTexture


func _ready() -> void:
	_shadow = Sprite2D.new()
	_shadow.name = "Shadow"
	_shadow.texture = _make_shadow(shadow_size)
	add_child(_shadow)

	_wing = _make_part("Wings")
	_body = _make_part("Body")
	_upper = _make_part("UpperBody")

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
	_frame_time += delta
	_breath_time = fmod(_breath_time + delta, _breath_seconds)
	_measure_speed(delta)
	var frames: int = _frame_counts.get(_animation, 1)
	if frames > 1:
		_body.frame = floori(_frame_time * frames_per_second) % frames
		_set_pose(0, 0, 0, 0)
		return
	var bob := 0
	var lift := 0
	var lean := 0
	var spread := 0
	var moving := _speed > MOVING_SPEED
	if _animation != "idle" and not flutter_wings:
		# Walking: the stride follows the distance actually travelled.
		_stride += _speed * delta / (STRIDE_PIXELS * maxf(scale.y, 0.1))
		var quarter := floori(fposmod(_stride, 1.0) * 4.0)
		bob = STRIDE_BOBS[quarter]
		lift = STRIDE_LIFTS[quarter]
		lean = 1 if moving else 0
	elif is_talking():
		lift = TALK_LIFTS[floori(_frame_time * TALK_BEATS_PER_SECOND) % TALK_LIFTS.size()]
	elif _breath_time < _breath_seconds * BREATH_IN_SHARE:
		lift = 1
	if flutter_wings:
		var flying := _animation != "idle"
		var beats := WING_BEATS_FLYING if flying else WING_BEATS_HOVER
		spread = WING_SPREADS[floori(_frame_time * beats) % WING_SPREADS.size()]
		lean = 1 if flying and moving else 0
	_set_pose(bob, lift, lean, spread)


## True while this character's conversation line is still typing (Stage 12).
func is_talking() -> bool:
	if not _speaking or not DialogueManager.is_active():
		return false
	var box := DialogueManager.get_box()
	return box != null and box.is_typing()


## The upper body's lift in whole pixels: +1 while breathing in or stretching,
## -1 while the hips squash (a step's contact, the talking bounce), else 0.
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
	_texture_size = Vector2i(floori(float(texture.get_width()) / float(frames)), texture.get_height())
	for part: Sprite2D in [_body, _upper, _wing]:
		part.texture = texture
	_body.hframes = frames
	_body.frame = 0
	_bob = 0
	_lift = 0
	_lean = 0
	_spread = 0
	_update_parts()


## Name of the animation that is playing.
func get_animation() -> String:
	return _animation


## Flips the art to face left (true) or right (false).
func set_facing_left(facing_left: bool) -> void:
	if facing_left == _facing_left:
		return
	_facing_left = facing_left
	_update_parts()


## Applies the room's depth scale. The drawn height is snapped to whole pixels.
func set_depth_scale(depth_scale: float) -> void:
	var height := float(maxi(_texture_size.y if _texture_size.y > 0 else frame_size.y, 1))
	var snapped_scale := maxf(roundf(depth_scale * height) / height, 1.0 / height)
	scale = Vector2(snapped_scale, snapped_scale)


## How far above the feet the top of the art is drawn, in world pixels
## (art height plus hover height, times the depth scale).
func get_top_offset() -> float:
	var height := _texture_size.y if _texture_size.y > 0 else frame_size.y
	return float(height + elevation) * scale.y


## Moves this node so the character's anchor lands on a whole pixel,
## while the parent keeps its exact (fractional) position for smooth movement.
func snap_to_pixels() -> void:
	var parent := get_parent() as Node2D
	if parent != null:
		position = parent.global_position.round() - parent.global_position


func _make_part(part_name: String) -> Sprite2D:
	var part := Sprite2D.new()
	part.name = part_name
	part.centered = false
	part.region_enabled = true
	add_child(part)
	return part


func _load_animation(animation: String) -> void:
	var path := ART_PATH % [character_id, character_id, animation]
	# Stage 12: a character drawn as one still pose (only <id>_idle.png) walks and flies
	# with that pose and the procedural motion, rather than showing a placeholder.
	var idle_path := ART_PATH % [character_id, character_id, "idle"]
	if animation != "idle" and not AssetLoader.has_texture(path) and AssetLoader.has_texture(idle_path):
		path = idle_path
	var texture := AssetLoader.load_texture(path, frame_size)
	_textures[animation] = texture
	_frame_counts[animation] = maxi(1, floori(float(texture.get_width()) / float(maxi(frame_size.x, 1))))


## How fast the character is really moving (its parent's anchor), smoothed so a
## single uneven frame does not jolt the stride.
func _measure_speed(delta: float) -> void:
	var parent := get_parent() as Node2D
	if parent == null or delta <= 0.0:
		return
	var anchor := parent.global_position
	if _has_last_anchor:
		var instant := anchor.distance_to(_last_anchor) / delta
		_speed = lerpf(_speed, instant, clampf(delta * 12.0, 0.0, 1.0))
	_last_anchor = anchor
	_has_last_anchor = true


func _set_pose(bob: int, lift: int, lean: int, spread: int) -> void:
	if bob == _bob and lift == _lift and lean == _lean and spread == _spread:
		return
	_bob = bob
	_lift = lift
	_lean = lean
	_spread = spread
	_update_parts()


## Lays out the slices for the current pose. Art space: (0, 0) is the art's
## top-left; the feet are its bottom-centre, at this node's origin.
func _update_parts() -> void:
	if _body == null or _body.texture == null:
		return
	var w := _texture_size.x
	var h := _texture_size.y
	var frames: int = _frame_counts.get(_animation, 1)
	var rise := Vector2(0, -elevation - _bob)
	if frames > 1:
		# A strip: the whole frame, as one sprite.
		_body.region_enabled = false
		_body.flip_h = _facing_left
		_body.offset = Vector2(-(w >> 1), -h)
		_body.position = rise
		_upper.visible = false
		_wing.visible = false
		return
	_body.hframes = 1
	_body.region_enabled = true
	var waist := clampi(roundi(float(h) * WAIST_SHARE), 2, h - 2)
	var cut := maxi(0, -_lift)  # rows left out just below the waist (a squash)
	var extra := maxi(0, _lift)  # rows below the waist repeated above it (a stretch)
	# Legs: from just below the waist (less the squash) down to the feet.
	_place(_body, Rect2i(0, waist + cut, w, h - waist - cut), 0, waist + cut)
	_body.position = rise
	# Upper body: down to the waist (plus the stretch), sitting on the legs.
	var front := 0
	_wing.visible = flutter_wings
	if flutter_wings:
		front = clampi(roundi(float(w) * wing_split_share), 1, w - 1)
		# The wings: the back of the upper body, moved outward by the spread. Its
		# region reaches [member _spread] columns past the split, so the columns
		# where the slices meet are drawn twice and no gap opens.
		_place(_wing, Rect2i(0, 0, mini(front + _spread, w), waist + extra), -_spread, cut - extra)
	_place(_upper, Rect2i(front, 0, w - front, waist + extra), front, cut - extra)
	_upper.visible = true
	var lean := Vector2(-_lean if _facing_left else _lean, 0)
	_upper.position = rise + lean
	_wing.position = rise + lean


## Draws [param region] of the art with its top-left at art-space
## ([param art_x], [param art_y]), mirrored across the art when facing left.
func _place(part: Sprite2D, region: Rect2i, art_x: int, art_y: int) -> void:
	var w := _texture_size.x
	part.region_rect = Rect2(region)
	part.flip_h = _facing_left
	var x := w - (art_x + region.size.x) if _facing_left else art_x
	part.offset = Vector2(x - (w >> 1), art_y - _texture_size.y)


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
