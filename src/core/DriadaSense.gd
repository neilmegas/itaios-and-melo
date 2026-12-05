class_name DriadaSense
extends Node2D
## Melo's Driada Sense: a ring of golden olive leaves grows out from Melo, and as
## it passes each interactive hotspot that hotspot gets a soft, twinkling outline.
## The outlines stay for [constant DURATION] seconds, then fade.
##
## Hotspots with has_mythic_magic glow purple and gold instead and pulse; BaseRoom
## plays the magic chime and Melo's bark for them ([signal magic_revealed]).
##
## It lives in the room (world space), so it scrolls with the camera, and frees
## itself when it is done. Everything is drawn in whole pixels with no art files.
## Start one with [method BaseRoom.use_driada_sense].

## Emitted once, when the ring first reaches a hotspot with mythic magic.
signal magic_revealed(hotspot: Hotspot)
## Emitted when the ring reaches any hotspot, magic or not, just before
## [signal magic_revealed] for a magic one (Stage 7).
signal hotspot_revealed(hotspot: Hotspot)
## Emitted when the effect has faded away.
signal finished()

## Seconds the hotspot outlines stay on screen.
const DURATION := 3.5
## Seconds the last part of the outlines takes to fade out.
const FADE_SECONDS := 0.6
## Seconds the leaf ring takes to reach its full size.
const RING_SECONDS := 0.9
const RING_START_RADIUS := 6.0
const RING_END_RADIUS := 300.0
const LEAF_COUNT := 18
## Gap between a hotspot's clickable area and its outline.
const OUTLINE_PADDING := 2
## The outline's dashes step along every this many seconds (a gentle shimmer).
const DASH_STEP_SECONDS := 0.12
const DASH_LENGTH := 3
const GOLD := Color("ffd45e")
const GOLD_LIGHT := Color("fff3b8")
const LEAF_DARK := Color("6e8b3d")
const LEAF_LIGHT := Color("c9d98a")
const MAGIC_PURPLE := Color("b56cff")
const MAGIC_LIGHT := Color("f1d9ff")
## Drawn above characters and props.
const Z_INDEX := 60

var _origin: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _targets: Array[Dictionary] = []  # {hotspot, rect: Rect2i, distance, magic, revealed}


## Starts the effect at [param origin] (world position, normally Melo) over
## [param hotspots]. Hidden hotspots are skipped.
func setup(origin: Vector2, hotspots: Array[Hotspot]) -> void:
	_origin = origin.round()
	z_index = Z_INDEX
	_targets.clear()
	for hotspot: Hotspot in hotspots:
		if not is_instance_valid(hotspot) or not hotspot.is_active():
			continue
		var rect := get_hotspot_rect(hotspot).grow(OUTLINE_PADDING)
		_targets.append({
			"hotspot": hotspot,
			"rect": rect,
			"distance": _distance_to_rect(_origin, Rect2(rect)),
			"magic": hotspot.has_mythic_magic,
			"revealed": false,
		})


## True if any of the sensed hotspots has mythic magic.
func found_magic() -> bool:
	for target: Dictionary in _targets:
		if bool(target["magic"]):
			return true
	return false


## How many hotspots are being outlined.
func get_target_count() -> int:
	return _targets.size()


## The world-space box around a hotspot's collision shapes, in whole pixels.
static func get_hotspot_rect(hotspot: Hotspot) -> Rect2i:
	var bounds := Rect2()
	var has_bounds := false
	for child: Node in hotspot.get_children():
		var points := PackedVector2Array()
		if child is CollisionShape2D and (child as CollisionShape2D).shape != null:
			var shape_node := child as CollisionShape2D
			var local := shape_node.shape.get_rect()
			for corner: Vector2 in [local.position, Vector2(local.end.x, local.position.y), local.end, Vector2(local.position.x, local.end.y)]:
				points.append(shape_node.global_transform * corner)
		elif child is CollisionPolygon2D:
			var polygon_node := child as CollisionPolygon2D
			for point: Vector2 in polygon_node.polygon:
				points.append(polygon_node.global_transform * point)
		for point: Vector2 in points:
			if not has_bounds:
				bounds = Rect2(point, Vector2.ZERO)
				has_bounds = true
			else:
				bounds = bounds.expand(point)
	if not has_bounds:
		bounds = Rect2(hotspot.global_position - Vector2(6, 6), Vector2(12, 12))
	var top_left := bounds.position.floor()
	var bottom_right := bounds.end.ceil()
	return Rect2i(Vector2i(top_left), Vector2i(bottom_right - top_left))


func _process(delta: float) -> void:
	_time += delta
	var radius := _ring_radius()
	for target: Dictionary in _targets:
		if not bool(target["revealed"]) and radius >= float(target["distance"]):
			target["revealed"] = true
			var hotspot: Hotspot = target["hotspot"]
			var rect: Rect2i = target["rect"]
			var palette := SparkleBurst.MAGIC if bool(target["magic"]) else SparkleBurst.GOLD
			var burst := SparkleBurst.spawn(get_parent(), Vector2(rect.get_center()), palette, 8, 12.0)
			burst.z_index = Z_INDEX + 1
			if is_instance_valid(hotspot):
				hotspot_revealed.emit(hotspot)
			if bool(target["magic"]) and is_instance_valid(hotspot):
				magic_revealed.emit(hotspot)
	if _time >= DURATION:
		finished.emit()
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fade := clampf((DURATION - _time) / FADE_SECONDS, 0.0, 1.0)
	_draw_ring(fade)
	var dash_offset := floori(_time / DASH_STEP_SECONDS)
	for target: Dictionary in _targets:
		if bool(target["revealed"]):
			_draw_outline(target["rect"], bool(target["magic"]), dash_offset, fade)


func _ring_radius() -> float:
	var progress := clampf(_time / RING_SECONDS, 0.0, 1.0)
	return lerpf(RING_START_RADIUS, RING_END_RADIUS, 1.0 - pow(1.0 - progress, 2.0))


## The expanding ring of olive leaves, fading as it grows.
func _draw_ring(fade: float) -> void:
	var progress := _time / RING_SECONDS
	if progress >= 1.0:
		return
	var alpha := (1.0 - progress) * fade
	var radius := _ring_radius()
	var spin := progress * 0.6
	for i in LEAF_COUNT:
		var angle := TAU * float(i) / float(LEAF_COUNT) + spin
		var center := (_origin + Vector2.from_angle(angle) * radius).round()
		_draw_leaf(center, angle, alpha)
		if i % 3 == 0:  # a twinkle between some of the leaves
			var between := (_origin + Vector2.from_angle(angle + PI / LEAF_COUNT) * (radius - 3.0)).round()
			SparkleBurst.draw_star(self, between - position, 1, Color(GOLD_LIGHT, alpha))


## A tiny two-tone olive leaf (5 px long), laid along the ring.
func _draw_leaf(center: Vector2, angle: float, alpha: float) -> void:
	var c := center - position
	var along := Vector2.from_angle(angle + PI * 0.5)  # leaves lie along the ring
	var horizontal := absf(along.x) >= absf(along.y)
	var dark := Color(LEAF_DARK, alpha)
	var light := Color(LEAF_LIGHT, alpha)
	var gold := Color(GOLD, alpha)
	if horizontal:
		draw_rect(Rect2(c.x - 2, c.y, 5, 1), dark)
		draw_rect(Rect2(c.x - 1, c.y - 1, 3, 1), light)
		draw_rect(Rect2(c.x + 3, c.y, 1, 1), gold)
	else:
		draw_rect(Rect2(c.x, c.y - 2, 1, 5), dark)
		draw_rect(Rect2(c.x + 1, c.y - 1, 1, 3), light)
		draw_rect(Rect2(c.x, c.y + 3, 1, 1), gold)


## A 1 px dashed outline whose dashes march slowly round, with stars on the
## corners. Magic hotspots alternate purple and gold and pulse outwards.
func _draw_outline(rect: Rect2i, magic: bool, dash_offset: int, fade: float) -> void:
	var r := Rect2i(rect.position - Vector2i(position), rect.size)
	var main := Color(MAGIC_PURPLE if magic else GOLD, 0.9 * fade)
	var second := Color(GOLD if magic else GOLD_LIGHT, 0.9 * fade)
	var perimeter := PackedVector2Array()
	for x in range(r.position.x, r.end.x):
		perimeter.append(Vector2(x, r.position.y))
	for y in range(r.position.y, r.end.y):
		perimeter.append(Vector2(r.end.x, y))
	for x in range(r.end.x, r.position.x, -1):
		perimeter.append(Vector2(x, r.end.y))
	for y in range(r.end.y, r.position.y, -1):
		perimeter.append(Vector2(r.position.x, y))
	for i in perimeter.size():
		var phase := (i + dash_offset) % (DASH_LENGTH * 2)
		if phase < DASH_LENGTH:
			draw_rect(Rect2(perimeter[i], Vector2.ONE), main)
		elif magic:
			draw_rect(Rect2(perimeter[i], Vector2.ONE), second)
	var twinkle := 1 + (floori(_time * 6.0) % 2)
	for corner: Vector2i in [r.position, Vector2i(r.end.x, r.position.y), r.end, Vector2i(r.position.x, r.end.y)]:
		SparkleBurst.draw_star(self, Vector2(corner), twinkle, second)
	if magic:
		var pulse := floori(fmod(_time, 0.8) / 0.8 * 6.0)  # 0..5 px outwards
		var pulse_alpha := (1.0 - float(pulse) / 6.0) * 0.7 * fade
		var outer := r.grow(pulse + 2)
		var color := Color(MAGIC_LIGHT, pulse_alpha)
		draw_rect(Rect2(outer.position, Vector2(outer.size.x + 1, 1)), color)
		draw_rect(Rect2(Vector2(outer.position.x, outer.end.y), Vector2(outer.size.x + 1, 1)), color)
		draw_rect(Rect2(outer.position, Vector2(1, outer.size.y)), color)
		draw_rect(Rect2(Vector2(outer.end.x, outer.position.y), Vector2(1, outer.size.y)), color)


static func _distance_to_rect(point: Vector2, rect: Rect2) -> float:
	var closest := Vector2(clampf(point.x, rect.position.x, rect.end.x), clampf(point.y, rect.position.y, rect.end.y))
	return point.distance_to(closest)
