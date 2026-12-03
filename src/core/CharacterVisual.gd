class_name CharacterVisual
extends Node2D
## Shared look for Itaios, Melo and (later) every NPC.
##
## Handles the sprite sheet, the idle / move animation, the left-right facing
## flip, depth scaling, whole-pixel snapping and a soft ground shadow.
## The owner (Itaios.gd, Melo.gd) decides WHAT happens; this node only draws it.
##
## Sheet layout (CLAUDE.md section 6): res://art/characters/<character_id>.png,
## 48x64 cells, row 0 = idle, row 1 = walk/fly, art faces RIGHT, feet on row 62.
## A missing sheet becomes a procedural placeholder through AssetLoader.

enum Anim { IDLE, MOVE }

const FRAME_SIZE := Vector2i(48, 64)
const FEET_Y := 62
## Depth scale snaps to steps of 1/64 (the frame height), so the character grows
## and shrinks by whole pixels instead of shimmering on every step.
const SCALE_STEP := 1.0 / 64.0
const SHADOW_COLOR := Color(0.16, 0.10, 0.06)

@export var character_id := "itaios"
@export var idle_frames := 4
@export var idle_fps := 3.0
@export var move_frames := 8
## Walking: the animation advances by distance travelled, so feet never slide.
@export var stride_per_frame := 4.5
## Flying (Melo): the move animation advances by time instead of distance.
@export var animate_move_by_time := false
@export var move_fps := 12.0
@export var shadow_size := Vector2i(22, 6)
@export_range(0.0, 1.0) var shadow_opacity := 0.28

## 1 = facing right, -1 = facing left.
var facing := 1
var anim := Anim.IDLE
## Art pixels between the ground anchor and the sprite's feet (used by Melo).
var hover_height := 0.0
var depth_scale := 1.0

var _sprite: Sprite2D
var _shadow: Sprite2D
var _columns := 1
var _rows := 1
var _frame := 0
var _frame_progress := 0.0

static var _shadow_cache: Dictionary = {}


func _ready() -> void:
	_shadow = Sprite2D.new()
	_shadow.name = "Shadow"
	_shadow.texture = _make_shadow(shadow_size, shadow_opacity)
	add_child(_shadow)

	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.centered = false
	add_child(_sprite)
	set_sheet(AssetLoader.load_texture("res://art/characters/%s.png" % character_id))


func _process(delta: float) -> void:
	# Draw at whole art pixels even though the owner moves smoothly.
	var owner_2d := get_parent() as Node2D
	if owner_2d != null:
		position = owner_2d.global_position.round() - owner_2d.global_position

	if anim == Anim.IDLE:
		_advance(delta * idle_fps, idle_frames)
	elif animate_move_by_time:
		_advance(delta * move_fps, move_frames)

	_sprite.position.y = -roundf(hover_height)


## Uses [param texture] as the sprite sheet. Any size works: the grid is worked
## out from the 48x64 cell size, so a single 48x64 picture is a 1-frame sheet.
func set_sheet(texture: Texture2D) -> void:
	var size := texture.get_size()
	_columns = maxi(1, floori(size.x / FRAME_SIZE.x))
	_rows = maxi(1, floori(size.y / FRAME_SIZE.y))
	_sprite.texture = texture
	_sprite.hframes = _columns
	_sprite.vframes = _rows
	var cell_width := size.x / _columns
	var cell_height := size.y / _rows
	_sprite.offset = Vector2(-roundf(cell_width * 0.5), -minf(FEET_Y + 1, cell_height))
	_show_frame()


func play_idle() -> void:
	_set_anim(Anim.IDLE)


func play_move() -> void:
	_set_anim(Anim.MOVE)


## Walking characters call this with the distance moved this frame.
func add_stride(distance: float) -> void:
	if anim == Anim.MOVE and not animate_move_by_time:
		_advance(distance / maxf(stride_per_frame * depth_scale, 0.01), move_frames)


func set_facing(direction: int) -> void:
	if direction == 0 or direction == facing:
		return
	facing = 1 if direction > 0 else -1
	_sprite.flip_h = facing < 0


func set_depth_scale(value: float) -> void:
	depth_scale = maxf(SCALE_STEP, snappedf(value, SCALE_STEP))
	scale = Vector2(depth_scale, depth_scale)


func _set_anim(new_anim: Anim) -> void:
	if new_anim == anim:
		return
	anim = new_anim
	_frame = 0
	_frame_progress = 0.0
	_show_frame()


func _advance(frames: float, frame_count: int) -> void:
	_frame_progress += frames
	if _frame_progress < 1.0:
		return
	var steps := floori(_frame_progress)
	_frame_progress -= steps
	_frame = (_frame + steps) % maxi(frame_count, 1)
	_show_frame()


func _show_frame() -> void:
	if _sprite == null:
		return
	var row := 0 if anim == Anim.IDLE else 1
	var frame_count := idle_frames if anim == Anim.IDLE else move_frames
	_sprite.frame_coords = Vector2i(
		mini(_frame % maxi(frame_count, 1), _columns - 1),
		mini(row, _rows - 1)
	)


## Soft pixel-art ellipse drawn in code (not an art asset, so it cannot be missing).
static func _make_shadow(size: Vector2i, opacity: float) -> ImageTexture:
	var key := "%dx%d@%.2f" % [size.x, size.y, opacity]
	if _shadow_cache.has(key):
		var cached: ImageTexture = _shadow_cache[key]
		return cached
	var image := Image.create(maxi(size.x, 1), maxi(size.y, 1), false, Image.FORMAT_RGBA8)
	var radius := Vector2(size) * 0.5
	for y in size.y:
		for x in size.x:
			var d := (Vector2(x + 0.5, y + 0.5) - radius) / radius
			if d.length_squared() <= 1.0:
				image.set_pixel(x, y, Color(SHADOW_COLOR, opacity))
	var texture := ImageTexture.create_from_image(image)
	_shadow_cache[key] = texture
	return texture
