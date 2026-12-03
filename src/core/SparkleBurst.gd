class_name SparkleBurst
extends Node2D
## A short burst of twinkling pixel stars that frees itself when it is done.
##
## Used when Melo reaches something (MELO_REACH), when a Potter's Eye detail is
## found, and by Driada Sense. It is an effect drawn in code, not art, so it needs
## no files. Every star is drawn on whole pixels, so it stays crisp at any scale.
##
## [codeblock]
## SparkleBurst.spawn(room, hotspot.global_position)              # gold, in the world
## SparkleBurst.spawn(overlay_root, point, SparkleBurst.MAGIC)    # purple and gold
## [/codeblock]

## Warm gold sparkles (the default).
const GOLD: Array[Color] = [Color("fff6c8"), Color("ffd45e"), Color("d9a441")]
## Purple-and-gold sparkles for real mythic magic.
const MAGIC: Array[Color] = [Color("f1d9ff"), Color("b56cff"), Color("ffd45e")]
## Drawn above characters and props in a room.
const WORLD_Z_INDEX := 50

## How many stars fly out.
@export_range(1, 40) var count: int = 10
## How far (pixels) the stars travel.
@export_range(2.0, 80.0, 1.0) var radius: float = 18.0
## Seconds until the burst is gone.
@export_range(0.1, 3.0, 0.05) var duration: float = 0.8

var palette: Array[Color] = GOLD

var _time: float = 0.0
var _stars: Array[Dictionary] = []  # {direction: Vector2, reach: float, size: int, delay: float, color: Color}


## Adds a burst to [param parent] at [param at] (in the parent's coordinates)
## and returns it. It frees itself when it is done.
static func spawn(parent: Node, at: Vector2, colors: Array[Color] = GOLD, star_count: int = 10, reach: float = 18.0) -> SparkleBurst:
	var burst := SparkleBurst.new()
	burst.palette = colors
	burst.count = star_count
	burst.radius = reach
	burst.position = at.round()
	burst.z_index = WORLD_Z_INDEX
	parent.add_child(burst)
	return burst


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in count:
		var angle := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / float(count)
		_stars.append({
			"direction": Vector2.from_angle(angle),
			"reach": radius * rng.randf_range(0.55, 1.0),
			"size": rng.randi_range(1, 3),
			"delay": rng.randf_range(0.0, duration * 0.25),
			"color": palette[i % palette.size()] if not palette.is_empty() else Color.WHITE,
		})


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for star: Dictionary in _stars:
		var life := (_time - float(star["delay"])) / maxf(duration - float(star["delay"]), 0.01)
		if life <= 0.0 or life >= 1.0:
			continue
		var travel := 1.0 - pow(1.0 - life, 3.0)  # fast out, gentle stop
		var center := (Vector2(star["direction"]) * float(star["reach"]) * travel).round()
		var size := int(star["size"])
		if life > 0.6:
			size = maxi(size - 1, 0)  # twinkle smaller as it fades
		var color: Color = star["color"]
		color.a = 1.0 - maxf(0.0, life - 0.55) / 0.45
		draw_star(self, center, size, color)


## Draws a whole-pixel "plus" star on [param canvas]: size 0 = one pixel,
## 1 = a 3x3 plus, 2 = a 5x5 plus, 3 = a 7x7 plus with a bright centre.
static func draw_star(canvas: CanvasItem, center: Vector2, size: int, color: Color) -> void:
	var c := center.round()
	canvas.draw_rect(Rect2(c, Vector2.ONE), color)
	if size <= 0:
		return
	canvas.draw_rect(Rect2(c.x - size, c.y, size * 2 + 1, 1), color)
	canvas.draw_rect(Rect2(c.x, c.y - size, 1, size * 2 + 1), color)
	if size >= 3:
		canvas.draw_rect(Rect2(c.x - 1, c.y - 1, 3, 3), Color(1.0, 1.0, 1.0, color.a))
