class_name ConstellationDomeMiniGame
extends MiniGame
## Chapter 3's mini-game: set the Hilltop Observatory's Sky Dome right again.
## Three concentric bronze star-rings turn around the North Star. Each ring
## carries painted constellations (Chapter 3: the Great Bear on the inner ring,
## Lyra and Pegasus on the middle ring, Orion on the outer ring). Kleobulina's
## Golden Scroll, drawn on the right, shows where every constellation belongs.
## Ages 8-12, so it is gentle:
## - A left click on a ring turns it one step clockwise; a right click (or R
##   over the ring) turns it back. The stars move to whole pixels; nothing is
##   ever drawn at an in-between angle (CLAUDE.md section 3).
## - The moment a ring matches the scroll, it locks with a gold rim, sings its
##   own chord (C, F, then G major) and golden lines join its constellations to
##   the North Star. A locked ring no longer turns, so it can never be undone.
## - "Ask Melo for Help" turns one ring into place and locks it (the
##   record's help_order first), so nobody can ever get stuck.
## - When all the rings are locked, the puzzle is solved.
##
## Settings (data/chN/minigames.json):
## - steps (default 12): how many places a ring can stop at in one full turn;
## - rings: from the inner ring outwards (1 to 3), each
##   {"start": the step it starts on (not 0), "constellations": [{"id", "name",
##   "angle"}]}. "id" picks the star pattern drawn here (ursa_major, lyra,
##   pegasus, orion), "name" is shown on the scroll and the cursor, and "angle"
##   is where it belongs, in degrees clockwise from the top;
## - help_order: the rings Melo turns first (0 = the inner ring).
## Lines: intro, resume, snap, help, complete.
##
## Everything is drawn in code, so the puzzle needs no art. Player-facing text
## comes from the record, the Golden Scroll's item name and data/ui/minigames.json.

const PLAY_SIZE := Vector2i(464, 198)
## The dome (PlayArea coordinates) and its rings, from the inside out.
const DOME_CENTER := Vector2i(104, 99)
const HUB_RADIUS := 24
const RING_INNER: Array[int] = [27, 48, 71]
const RING_OUTER: Array[int] = [45, 68, 93]
const RIM_OUTER := 97
## The size of the pictures drawn over one ring (hover and locked looks).
const OVERLAY_SIZE := 200
## Stage 12: art/backgrounds/mg_ch3_constellation_dome.png, the painted Sky Dome
## with its stars in place, fades in over the dome once every ring is locked.
const REVEAL_SECONDS := 1.4
const MAX_RINGS := 3
## Kleobulina's Golden Scroll, the visual guide.
const GUIDE_RECT := Rect2i(214, 4, 246, 190)
const GUIDE_CENTER := Vector2i(284, 106)
const GUIDE_SCALE := 0.6
const LEGEND_X := 354
const LEGEND_Y := 62
const LEGEND_STEP := 24
const TURN_DEGREES_PER_SECOND := 260.0
const TWINKLE_STEPS_PER_SECOND := 6.0
const SPECKLE_SEED := 1911
const ACTION_ADVANCE := &"advance_dialogue"
const ACTION_LEAVE := &"pause_menu"
const FONT_SIZE := 8
const TITLE_FONT_SIZE := 11
const ITEM_GUIDE := "item_muses_scroll"
const AHA_DELAY := 0.45

## Colours: a night sky painted on a bronze dome.
const C_SKY := Color("0e1530")
const C_SKY_DARK := Color("090d20")
const C_SPECK := Color("3c4a78")
const C_SPECK_BRIGHT := Color("8e9fd6")
const C_BAND := Color("1a2448")
const C_BAND_LOCKED := Color("26294a")
const C_HUB := Color("121a38")
const C_BRONZE := Color("a87b3c")
const C_BRONZE_LIGHT := Color("d2a660")
const C_BRONZE_DARK := Color("6e4f22")
const C_BRONZE_SHADOW := Color("3e2b12")
const C_NOTCH := Color("33406e")
const C_HOVER := Color("f4e2a8")
const C_GOLD := Color("ffd45e")
const C_GOLD_DARK := Color("c98f2a")
const C_STAR := Color("fff2c0")
const C_STAR_ARM := Color("e8d48a")
const C_STAR_WHITE := Color("ffffff")
const C_PARCHMENT := Color("f1e2b8")
const C_PARCHMENT_DARK := Color("d9c38e")
const C_PARCHMENT_EDGE := Color("b89a5c")
const C_INK := Color("3a2614")
const C_ROD := Color("c9962f")
const C_ROD_DARK := Color("8c6418")

## Star patterns. Each star: [along the ring (px, clockwise), out from the
## centre (px, from the middle of the band), 1 if bright]. Lines join stars.
const SHAPES := {
	"ursa_major": {
		"stars": [[-15, 3, 0], [-10, 4, 0], [-5, 2, 0], [1, 2, 0], [2, -5, 0], [9, -6, 1], [9, 2, 1]],
		"lines": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 3]],
		"color": Color("6fe0cc"), "ink": Color("2a8a7e"),
	},
	"lyra": {
		"stars": [[0, -7, 1], [-3, -2, 0], [2, -2, 0], [-4, 5, 0], [1, 6, 0]],
		"lines": [[0, 1], [0, 2], [1, 2], [1, 3], [2, 4], [3, 4]],
		"color": Color("ffcf5a"), "ink": Color("a8740a"),
	},
	"pegasus": {
		"stars": [[-8, -7, 1], [7, -7, 0], [7, 6, 0], [-8, 6, 0], [12, -2, 0], [17, -5, 0]],
		"lines": [[0, 1], [1, 2], [2, 3], [3, 0], [1, 4], [4, 5]],
		"color": Color("cdbcff"), "ink": Color("6a52c4"),
	},
	"orion": {
		"stars": [[-6, -9, 1], [6, -8, 0], [-3, 0, 0], [0, -1, 0], [3, -2, 0], [-6, 9, 0], [7, 8, 1]],
		"lines": [[0, 1], [0, 2], [1, 4], [2, 3], [3, 4], [2, 5], [4, 6]],
		"color": Color("ff9566"), "ink": Color("bf4e24"),
	},
}
const FALLBACK_SHAPE := {
	"stars": [[-6, 2, 0], [0, -4, 1], [6, 2, 0]],
	"lines": [[0, 1], [1, 2]],
	"color": Color("e0e6ff"), "ink": Color("4a4a8a"),
}

var _steps: int = 12
## Per ring: its constellations ({id, name, angle, shape}), where it starts,
## how far it has been turned (whole steps, not wrapped, for the animation),
## the angle drawn now, and whether it is locked.
var _ring_constellations: Array = []
var _turns: Array[int] = []
var _shown: Array[float] = []
var _locked: Array[bool] = []
var _help_order: Array[int] = []
var _hover: int = -1
var _time: float = 0.0
var _twinkle: int = 0
var _aha_timer: float = -1.0
var _started: bool = false
var _dome_art: Texture2D = null  # the painted dome, or null (Stage 12)
var _reveal: float = 0.0  # 0..1, how far it has faded in
var _background: ImageTexture
var _hover_overlays: Array[ImageTexture] = []
var _lock_overlays: Array[ImageTexture] = []
var _legend_labels: Array[Label] = []
var _guide_title: Label

@onready var _title: Label = %Title
@onready var _instructions: Label = %Instructions
@onready var _board_frame: Panel = %BoardFrame
@onready var _play: Control = %PlayArea
@onready var _progress_label: Label = %Progress
@onready var _help_button: Button = %HelpButton
@onready var _leave_button: Button = %LeaveButton
@onready var _continue_button: Button = %ContinueButton
@onready var _remarks: RemarkStrip = %Remarks


func _ready() -> void:
	_board_frame.add_theme_stylebox_override("panel", PixelUI.make_box(C_SKY, PixelUI.INK, Vector4i(0, 0, 0, 0)))
	_title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	_title.add_theme_color_override("font_color", PixelUI.GOLD)
	for label: Label in [_instructions, _progress_label]:
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		label.add_theme_color_override("font_color", PixelUI.PARCHMENT)
	_help_button.text = MiniGame.ui_text("help_button")
	_leave_button.text = MiniGame.ui_text("leave_button")
	_continue_button.text = MiniGame.ui_text("continue_button")
	for button: Button in [_help_button, _leave_button, _continue_button]:
		PixelUI.style_text_button(button, FONT_SIZE, true)
		button.focus_mode = Control.FOCUS_NONE
	_help_button.pressed.connect(ask_melo_for_help)
	_leave_button.pressed.connect(_on_leave_pressed)
	_continue_button.pressed.connect(_on_continue_pressed)
	_continue_button.visible = false
	_play.draw.connect(_draw_play_area)
	_play.gui_input.connect(_on_play_gui_input)
	_play.mouse_exited.connect(_set_hover.bind(-1))
	_begin_if_run_alone()


func _process(delta: float) -> void:
	if not _started:
		return
	_time += delta
	var redraw := false
	var twinkle := floori(_time * TWINKLE_STEPS_PER_SECOND)
	if twinkle != _twinkle:
		_twinkle = twinkle
		redraw = true
	var step_degrees := 360.0 / float(_steps)
	for ring in _turns.size():
		var target := float(_turns[ring]) * step_degrees
		if not is_equal_approx(_shown[ring], target):
			_shown[ring] = move_toward(_shown[ring], target, TURN_DEGREES_PER_SECOND * delta)
			redraw = true
	if _aha_timer >= 0.0:
		_aha_timer -= delta
		if _aha_timer < 0.0:
			AudioManager.play_ui(AudioManager.SOUND_AHA)
	if is_solved() and _dome_art != null and _reveal < 1.0:
		_reveal = minf(_reveal + delta / REVEAL_SECONDS, 1.0)
		redraw = true
	if redraw:
		_play.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION_LEAVE):
		get_viewport().set_input_as_handled()
		if is_solved():
			_on_continue_pressed()
		else:
			_on_leave_pressed()
	elif event.is_action_pressed(ACTION_ADVANCE):
		get_viewport().set_input_as_handled()
		var key := event as InputEventKey
		if key != null and key.alt_pressed:
			return
		if _remarks.is_playing():
			_remarks.skip_line()
		elif is_solved():
			_on_continue_pressed()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).keycode == KEY_R:
		get_viewport().set_input_as_handled()
		turn_ring(ring_at(_play.get_local_mouse_position()), false)


# --- MiniGame -------------------------------------------------------------------

func _begin(progress: Dictionary) -> void:
	_title.text = TextFormat.to_plain(String(definition.get("title", "")))
	_instructions.text = TextFormat.to_plain(String(definition.get("instructions", "")))
	_read_settings()
	if not progress.is_empty():
		_restore(progress)
	var step_degrees := 360.0 / float(_steps)
	for ring in _turns.size():
		_shown[ring] = float(_turns[ring]) * step_degrees
	_build_textures()
	_build_labels()
	_dome_art = load_art()
	_reveal = 0.0
	_started = true
	_update_buttons()
	_play.queue_redraw()
	if progress.is_empty():
		_remarks.play_beat(next_beat("intro"))
	else:
		_remarks.play_beat(next_beat("resume"))
	if get_locked_count() == get_ring_count():
		_complete()


func get_progress() -> Dictionary:
	var positions: Array[int] = []
	var locked: Array[int] = []
	for ring in _turns.size():
		positions.append(get_ring_position(ring))
		if _locked[ring]:
			locked.append(ring)
	return {"steps": _steps, "rings": _turns.size(), "positions": positions, "locked": locked}


func get_cursor_verb() -> StringName:
	if is_solved():
		return SmartCursor.VERB_DEFAULT
	var ring := ring_at(_play.get_local_mouse_position()) if _is_mouse_in_play() else -1
	if ring >= 0 and not _locked[ring]:
		return SmartCursor.VERB_USE
	return SmartCursor.VERB_DEFAULT


func get_hover_label() -> String:
	if is_solved() or not _is_mouse_in_play():
		return ""
	var ring := ring_at(_play.get_local_mouse_position())
	if ring < 0 or _locked[ring]:
		return ""
	return MiniGame.ui_text("ring_hover").format({"name": get_ring_name(ring)})


func solve_instantly() -> void:
	if is_solved():
		return
	for ring in _turns.size():
		if not _locked[ring]:
			_turns[ring] = _nearest_home(ring)
			_locked[ring] = true
	_update_buttons()
	_play.queue_redraw()
	_complete()


# --- Public API -----------------------------------------------------------------

## How many star-rings the dome has.
func get_ring_count() -> int:
	return _turns.size()


## How many places a ring can stop at in one full turn.
func get_step_count() -> int:
	return _steps


## Where ring [param ring] stands now: 0 (matches the scroll) to steps - 1.
func get_ring_position(ring: int) -> int:
	return posmod(_turns[ring], _steps)


## True once ring [param ring] matches the scroll and is locked.
func is_ring_locked(ring: int) -> bool:
	return ring >= 0 and ring < _locked.size() and _locked[ring]


## How many rings are locked.
func get_locked_count() -> int:
	var count := 0
	for locked: bool in _locked:
		if locked:
			count += 1
	return count


## The names of ring [param ring]'s constellations, as one label ("Lyra & Pegasus").
func get_ring_name(ring: int) -> String:
	var names := PackedStringArray()
	for constellation: Dictionary in _ring_constellations[ring]:
		names.append(String(constellation["name"]))
	return " & ".join(names)


## The ring under [param point] (PlayArea coordinates), or -1.
func ring_at(point: Vector2) -> int:
	var distance := point.distance_to(Vector2(DOME_CENTER) + Vector2(0.5, 0.5))
	for ring in _turns.size():
		if distance >= float(RING_INNER[ring]) - 1.5 and distance <= float(RING_OUTER[ring]) + 1.5:
			return ring
	return -1


## A point on ring [param ring], halfway across its band, at [param degrees]
## clockwise from the top (PlayArea coordinates). Tests click here.
func get_ring_point(ring: int, degrees: float = 45.0) -> Vector2:
	var radius := float(RING_INNER[ring] + RING_OUTER[ring]) * 0.5
	var phi := deg_to_rad(degrees)
	return Vector2(DOME_CENTER) + Vector2(sin(phi), -cos(phi)) * radius


## The PlayArea node (tests and the debug console use its coordinates).
func get_play_area() -> Control:
	return _play


## Turns ring [param ring] one step, clockwise or back. Locked rings do not turn.
func turn_ring(ring: int, clockwise: bool = true) -> void:
	if is_solved() or ring < 0 or ring >= _turns.size() or _locked[ring]:
		return
	_turns[ring] += 1 if clockwise else -1
	AudioManager.play_ui(AudioManager.SOUND_PIECE_LIFT)
	if get_ring_position(ring) == 0:
		_lock_ring(ring, false)
	_update_buttons()
	_play.queue_redraw()


## Melo turns the next ring (help_order first) into place and locks it.
func ask_melo_for_help() -> void:
	if is_solved():
		return
	var ring := _pick_help_ring()
	if ring < 0:
		return
	_turns[ring] = _nearest_home(ring)
	AudioManager.play_ui(AudioManager.SOUND_HINT)
	_lock_ring(ring, true)
	_update_buttons()
	_play.queue_redraw()


# --- Rings ----------------------------------------------------------------------

func _read_settings() -> void:
	_steps = clampi(roundi(get_setting_float("steps", 12.0)), 4, 24)
	_ring_constellations.clear()
	_turns.clear()
	_shown.clear()
	_locked.clear()
	var rings := get_setting_array("rings", [])
	if rings.size() > MAX_RINGS:
		push_error("ConstellationDomeMiniGame '%s': at most %d rings; the others are left out." % [minigame_id, MAX_RINGS])
	for index in mini(rings.size(), MAX_RINGS):
		var ring: Variant = rings[index]
		if typeof(ring) != TYPE_DICTIONARY:
			push_error("ConstellationDomeMiniGame '%s': ring %d must be an object; it is left out." % [minigame_id, index])
			continue
		var constellations: Array = []
		var listed: Variant = (ring as Dictionary).get("constellations", [])
		if typeof(listed) == TYPE_ARRAY:
			for each: Variant in listed:
				if typeof(each) == TYPE_DICTIONARY:
					constellations.append(_read_constellation(each as Dictionary))
		if constellations.is_empty():
			push_error("ConstellationDomeMiniGame '%s': ring %d has no constellations; it is left out." % [minigame_id, index])
			continue
		var start := roundi(float((ring as Dictionary).get("start", 0)))
		if posmod(start, _steps) == 0:
			start = _steps >> 1  # a ring never starts already in place
		_ring_constellations.append(constellations)
		_turns.append(posmod(start, _steps))
		_shown.append(0.0)
		_locked.append(false)
	if _turns.is_empty():
		push_error("ConstellationDomeMiniGame '%s': \"settings.rings\" is missing or empty; a single ring is used." % minigame_id)
		_ring_constellations.append([_read_constellation({})])
		_turns.append(_steps >> 1)
		_shown.append(0.0)
		_locked.append(false)
	_help_order.clear()
	for value: Variant in get_setting_array("help_order", []):
		if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
			var ring := roundi(float(value))
			if ring >= 0 and ring < _turns.size() and not _help_order.has(ring):
				_help_order.append(ring)
	for ring in range(_turns.size() - 1, -1, -1):
		if not _help_order.has(ring):
			_help_order.append(ring)


func _read_constellation(record: Dictionary) -> Dictionary:
	var shape_id := String(record.get("id", ""))
	var shape: Dictionary = SHAPES.get(shape_id, FALLBACK_SHAPE)
	if not SHAPES.has(shape_id):
		push_error("ConstellationDomeMiniGame '%s': unknown constellation '%s'; a simple pattern is drawn." % [minigame_id, shape_id])
	var angle: Variant = record.get("angle", 0.0)
	return {
		"id": shape_id,
		"name": TextFormat.to_plain(String(record.get("name", shape_id))),
		"angle": float(angle) if typeof(angle) == TYPE_INT or typeof(angle) == TYPE_FLOAT else 0.0,
		"shape": shape,
	}


func _restore(progress: Dictionary) -> void:
	if int(progress.get("steps", 0)) != _steps or int(progress.get("rings", 0)) != _turns.size():
		return
	var positions: Variant = progress.get("positions", [])
	if typeof(positions) == TYPE_ARRAY and (positions as Array).size() == _turns.size():
		for ring in _turns.size():
			var value: Variant = (positions as Array)[ring]
			if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
				_turns[ring] = posmod(roundi(float(value)), _steps)
	var locked: Variant = progress.get("locked", [])
	if typeof(locked) == TYPE_ARRAY:
		for value: Variant in locked:
			if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
				continue
			var ring := roundi(float(value))
			if ring >= 0 and ring < _turns.size():
				_locked[ring] = true
				_turns[ring] = 0
	for ring in _turns.size():
		if get_ring_position(ring) == 0:
			_locked[ring] = true


## The step count nearest ring [param ring]'s current turn at which it matches
## the scroll, so Melo turns it the short way round.
func _nearest_home(ring: int) -> int:
	return roundi(float(_turns[ring]) / float(_steps)) * _steps


func _pick_help_ring() -> int:
	for ring: int in _help_order:
		if not _locked[ring]:
			return ring
	return -1


func _lock_ring(ring: int, by_melo: bool) -> void:
	_locked[ring] = true
	if _hover == ring:
		_hover = -1
	AudioManager.play_ui(AudioManager.SOUND_STAR_CHORDS[mini(ring, AudioManager.SOUND_STAR_CHORDS.size() - 1)])
	var home := float(_nearest_home(ring)) * 360.0 / float(_steps)
	for constellation: Dictionary in _ring_constellations[ring]:
		var spot := _anchor(ring, float(constellation["angle"]) + home)
		SparkleBurst.spawn(_play, Vector2(spot), SparkleBurst.GOLD, 10, 16.0)
	if get_locked_count() == _turns.size():
		_complete()
	elif by_melo:
		_remarks.play_beat(next_beat("help"))
	else:
		_remarks.play_beat(next_beat("snap"))


func _complete() -> void:
	if is_solved():
		return
	_hover = -1
	_mark_solved()
	_aha_timer = AHA_DELAY  # the "Aha!" chime follows the last ring's chord
	SparkleBurst.spawn(_play, Vector2(DOME_CENTER), SparkleBurst.MAGIC, 16, 28.0)
	SparkleBurst.spawn(_play, Vector2(GUIDE_CENTER), SparkleBurst.GOLD, 12, 30.0)
	_remarks.play_beat(next_beat("complete"))
	_update_buttons()
	_play.queue_redraw()


func _set_hover(ring: int) -> void:
	if ring >= 0 and (ring >= _locked.size() or _locked[ring]):
		ring = -1
	if ring != _hover:
		_hover = ring
		_play.queue_redraw()


func _is_mouse_in_play() -> bool:
	return Rect2(Vector2.ZERO, _play.size).has_point(_play.get_local_mouse_position())


func _update_buttons() -> void:
	if is_solved():
		_progress_label.text = MiniGame.ui_text("rings_done")
	else:
		_progress_label.text = MiniGame.ui_text("rings_progress").format({"placed": get_locked_count(), "total": _turns.size()})
	_help_button.disabled = is_solved() or _pick_help_ring() < 0
	_leave_button.visible = not is_solved()
	_continue_button.visible = is_solved()


# --- Geometry -------------------------------------------------------------------

## Where a constellation at [param degrees] sits on ring [param ring]: the
## middle of the band (PlayArea coordinates, whole pixels).
func _anchor(ring: int, degrees: float) -> Vector2i:
	return _star_point(DOME_CENTER, float(RING_INNER[ring] + RING_OUTER[ring]) * 0.5, degrees, Vector2.ZERO, 1.0)


## A star [param offset] (x along the ring clockwise, y outwards) from the point
## [param radius] out at [param degrees] around [param center], scaled by
## [param zoom]. Rounded to whole pixels.
static func _star_point(center: Vector2i, radius: float, degrees: float, offset: Vector2, zoom: float) -> Vector2i:
	var phi := deg_to_rad(degrees)
	var outwards := Vector2(sin(phi), -cos(phi))
	var along := Vector2(cos(phi), sin(phi))
	var point := (outwards * (radius + offset.y) + along * offset.x) * zoom
	return center + Vector2i(roundi(point.x), roundi(point.y))


## The pixel positions of [param constellation]'s stars on ring [param ring],
## turned to [param degrees] (dome, or the scroll with [param on_guide]).
func _star_points(ring: int, constellation: Dictionary, degrees: float, on_guide: bool) -> Array[Vector2i]:
	var radius := float(RING_INNER[ring] + RING_OUTER[ring]) * 0.5
	var center := GUIDE_CENTER if on_guide else DOME_CENTER
	var zoom := GUIDE_SCALE if on_guide else 1.0
	var points: Array[Vector2i] = []
	for star: Array in constellation["shape"]["stars"]:
		points.append(_star_point(center, radius, degrees, Vector2(float(star[0]), float(star[1])), zoom))
	return points


# --- Pre-drawn pictures ----------------------------------------------------------

## The parts that never move are drawn once into pictures: the sky, the bronze
## dome and its bands, and the Golden Scroll with its little star map.
func _build_textures() -> void:
	var image := Image.create(PLAY_SIZE.x, PLAY_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(C_SKY)
	_paint_speckles(image)
	_paint_dome(image)
	_paint_guide(image)
	_background = ImageTexture.create_from_image(image)
	# A ring's hover and locked looks are small pictures drawn over the dome.
	_hover_overlays.clear()
	_lock_overlays.clear()
	var middle := Vector2i(OVERLAY_SIZE >> 1, OVERLAY_SIZE >> 1)
	for ring in _turns.size():
		var hover := Image.create(OVERLAY_SIZE, OVERLAY_SIZE, false, Image.FORMAT_RGBA8)
		_paint_band_edges(hover, middle, ring, C_HOVER, C_HOVER)
		_hover_overlays.append(ImageTexture.create_from_image(hover))
		var lock := Image.create(OVERLAY_SIZE, OVERLAY_SIZE, false, Image.FORMAT_RGBA8)
		_paint_annulus(lock, middle, float(RING_INNER[ring]) + 2.0, float(RING_OUTER[ring]) - 2.0, C_BAND_LOCKED)
		_paint_band_edges(lock, middle, ring, C_GOLD, C_GOLD_DARK)
		_lock_overlays.append(ImageTexture.create_from_image(lock))


func _paint_speckles(image: Image) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SPECKLE_SEED
	for i in 90:
		var point := Vector2i(rng.randi_range(0, PLAY_SIZE.x - 1), rng.randi_range(0, PLAY_SIZE.y - 1))
		if Vector2(point).distance_to(Vector2(DOME_CENTER)) <= float(RIM_OUTER) + 2.0 or GUIDE_RECT.grow(2).has_point(point):
			continue
		image.set_pixelv(point, C_SPECK_BRIGHT if rng.randi_range(0, 4) == 0 else C_SPECK)


func _paint_dome(image: Image) -> void:
	# The bronze rim, with gear teeth all round.
	_paint_annulus(image, DOME_CENTER, float(RING_OUTER[MAX_RINGS - 1]) + 1.0, float(RIM_OUTER), C_BRONZE_DARK)
	_paint_annulus(image, DOME_CENTER, float(RIM_OUTER) - 2.0, float(RIM_OUTER), C_BRONZE)
	for tooth in 32:
		var phi := TAU * float(tooth) / 32.0
		var base := Vector2(DOME_CENTER) + Vector2(sin(phi), -cos(phi)) * (float(RIM_OUTER) + 1.0)
		_paint_rect(image, Rect2i(Vector2i(roundi(base.x) - 1, roundi(base.y) - 1), Vector2i(3, 3)), C_BRONZE_DARK)
	# The gaps between the bands, then each band: painted sky with bronze edges.
	_paint_annulus(image, DOME_CENTER, 0.0, float(RING_OUTER[MAX_RINGS - 1]) + 1.0, C_SKY_DARK)
	for ring in MAX_RINGS:
		_paint_annulus(image, DOME_CENTER, float(RING_INNER[ring]), float(RING_OUTER[ring]), C_BAND)
		_paint_band_edges(image, DOME_CENTER, ring, C_BRONZE_LIGHT, C_BRONZE)
	# The hub around the North Star.
	_paint_annulus(image, DOME_CENTER, 0.0, float(HUB_RADIUS), C_HUB)
	_paint_annulus(image, DOME_CENTER, float(HUB_RADIUS) - 2.0, float(HUB_RADIUS), C_BRONZE)


## The two bronze edges of band [param ring] around [param center]:
## [param light] on the outer edge, [param dark] on the inner one.
static func _paint_band_edges(image: Image, center: Vector2i, ring: int, light: Color, dark: Color) -> void:
	_paint_annulus(image, center, float(RING_OUTER[ring]) - 2.0, float(RING_OUTER[ring]), light)
	_paint_annulus(image, center, float(RING_INNER[ring]), float(RING_INNER[ring]) + 2.0, dark)


func _paint_guide(image: Image) -> void:
	var paper := Rect2i(GUIDE_RECT.position + Vector2i(4, 6), GUIDE_RECT.size - Vector2i(8, 12))
	_paint_rect(image, paper, C_PARCHMENT)
	_paint_rect(image, Rect2i(paper.position, Vector2i(paper.size.x, 2)), C_PARCHMENT_DARK)
	_paint_rect(image, Rect2i(paper.position + Vector2i(0, paper.size.y - 2), Vector2i(paper.size.x, 2)), C_PARCHMENT_DARK)
	_paint_frame(image, paper, C_PARCHMENT_EDGE)
	# The golden rods at the top and bottom of the scroll.
	for y: int in [GUIDE_RECT.position.y, GUIDE_RECT.end.y - 6]:
		_paint_rect(image, Rect2i(GUIDE_RECT.position.x, y, GUIDE_RECT.size.x, 6), C_ROD)
		_paint_rect(image, Rect2i(GUIDE_RECT.position.x, y + 4, GUIDE_RECT.size.x, 2), C_ROD_DARK)
		_paint_rect(image, Rect2i(GUIDE_RECT.position.x - 2, y - 1, 4, 8), C_ROD_DARK)
		_paint_rect(image, Rect2i(GUIDE_RECT.end.x - 2, y - 1, 4, 8), C_ROD_DARK)
	# A little map of the dome as it should be: ring outlines, the constellations
	# in their places, and the North Star in the middle.
	for ring in _turns.size():
		for radius: int in [RING_INNER[ring], RING_OUTER[ring]]:
			var r := float(radius) * GUIDE_SCALE
			_paint_annulus(image, GUIDE_CENTER, r - 0.5, r + 0.5, C_PARCHMENT_EDGE)
	for ring in _turns.size():
		for constellation: Dictionary in _ring_constellations[ring]:
			var shape: Dictionary = constellation["shape"]
			var points := _star_points(ring, constellation, float(constellation["angle"]), true)
			for line: Array in shape["lines"]:
				_paint_line(image, points[int(line[0])], points[int(line[1])], shape["ink"])
			for point: Vector2i in points:
				_paint_rect(image, Rect2i(point, Vector2i.ONE), C_INK)
	_paint_star(image, GUIDE_CENTER, C_GOLD_DARK, C_INK)
	# The legend: a swatch in each constellation's colour.
	var row := 0
	for ring in _turns.size():
		for constellation: Dictionary in _ring_constellations[ring]:
			var shape: Dictionary = constellation["shape"]
			var swatch := Rect2i(LEGEND_X, LEGEND_Y + row * LEGEND_STEP, 9, 9)
			_paint_rect(image, swatch, C_INK)
			_paint_rect(image, swatch.grow(-1), shape["ink"])
			_paint_rect(image, Rect2i(swatch.get_center() - Vector2i(1, 1), Vector2i(2, 2)), C_PARCHMENT)
			row += 1


func _paint_star(image: Image, center: Vector2i, arm: Color, middle: Color) -> void:
	_paint_rect(image, Rect2i(center.x - 2, center.y, 5, 1), arm)
	_paint_rect(image, Rect2i(center.x, center.y - 2, 1, 5), arm)
	_paint_rect(image, Rect2i(center, Vector2i.ONE), middle)


## Fills every pixel whose centre is at least [param inner] and less than
## [param outer] away from the centre of pixel [param center], one row at a time.
static func _paint_annulus(image: Image, center: Vector2i, inner: float, outer: float, color: Color) -> void:
	var reach := ceili(outer)
	for y in range(-reach, reach + 1):
		var y_squared := float(y * y)
		var outer_left := outer * outer - y_squared
		if outer_left <= 0.0:
			continue
		var x_out := ceili(sqrt(outer_left)) - 1  # the widest x with x * x < outer_left
		var inner_left := inner * inner - y_squared
		var x_in := 0 if inner_left <= 0.0 else ceili(sqrt(inner_left))  # the narrowest x with x * x >= inner_left
		if x_in > x_out:
			continue
		if x_in == 0:
			_paint_rect(image, Rect2i(center.x - x_out, center.y + y, x_out * 2 + 1, 1), color)
		else:
			_paint_rect(image, Rect2i(center.x + x_in, center.y + y, x_out - x_in + 1, 1), color)
			_paint_rect(image, Rect2i(center.x - x_out, center.y + y, x_out - x_in + 1, 1), color)


static func _paint_rect(image: Image, rect: Rect2i, color: Color) -> void:
	var clipped := rect.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	if clipped.size.x > 0 and clipped.size.y > 0:
		image.fill_rect(clipped, color)


static func _paint_frame(image: Image, rect: Rect2i, color: Color) -> void:
	_paint_rect(image, Rect2i(rect.position, Vector2i(rect.size.x, 1)), color)
	_paint_rect(image, Rect2i(rect.position + Vector2i(0, rect.size.y - 1), Vector2i(rect.size.x, 1)), color)
	_paint_rect(image, Rect2i(rect.position, Vector2i(1, rect.size.y)), color)
	_paint_rect(image, Rect2i(rect.position + Vector2i(rect.size.x - 1, 0), Vector2i(1, rect.size.y)), color)


static func _paint_line(image: Image, from: Vector2i, to: Vector2i, color: Color) -> void:
	for point: Vector2i in _line_points(from, to):
		_paint_rect(image, Rect2i(point, Vector2i.ONE), color)


## The whole pixels on a line from [param from] to [param to] (Bresenham).
static func _line_points(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var points: Array[Vector2i] = []
	var delta := Vector2i(absi(to.x - from.x), -absi(to.y - from.y))
	var step := Vector2i(1 if from.x < to.x else -1, 1 if from.y < to.y else -1)
	var error := delta.x + delta.y
	var point := from
	for i in 512:
		points.append(point)
		if point == to:
			break
		var twice := 2 * error
		if twice >= delta.y:
			error += delta.y
			point.x += step.x
		if twice <= delta.x:
			error += delta.x
			point.y += step.y
	return points


## The scroll's title (the Golden Scroll's item name) and the legend's names.
func _build_labels() -> void:
	for label: Label in _legend_labels:
		label.queue_free()
	_legend_labels.clear()
	if _guide_title == null:
		_guide_title = _make_label()
		_guide_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_guide_title.position = Vector2(GUIDE_RECT.position.x + 6, GUIDE_RECT.position.y + 10)
		_guide_title.size = Vector2(GUIDE_RECT.size.x - 12, 12)
	_guide_title.text = TextFormat.to_plain(GameData.get_item_name(ITEM_GUIDE))
	var row := 0
	for ring in _turns.size():
		for constellation: Dictionary in _ring_constellations[ring]:
			var label := _make_label()
			label.text = String(constellation["name"])
			label.position = Vector2(LEGEND_X + 13, LEGEND_Y + row * LEGEND_STEP - 2)
			label.size = Vector2(GUIDE_RECT.end.x - LEGEND_X - 19, 12)
			_legend_labels.append(label)
			row += 1


func _make_label() -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", C_INK)
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_play.add_child(label)
	return label


# --- Drawing --------------------------------------------------------------------

func _draw_play_area() -> void:
	if _background == null:
		return
	_play.draw_texture(_background, Vector2.ZERO)
	var overlay_at := Vector2(DOME_CENTER - Vector2i(OVERLAY_SIZE >> 1, OVERLAY_SIZE >> 1))
	for ring in _turns.size():
		if _locked[ring]:
			_play.draw_texture(_lock_overlays[ring], overlay_at)
		elif ring == _hover:
			_play.draw_texture(_hover_overlays[ring], overlay_at)
	for ring in _turns.size():
		_draw_notches(ring)
	for ring in _turns.size():
		if _locked[ring]:
			_draw_spokes(ring)
	for ring in _turns.size():
		for constellation: Dictionary in _ring_constellations[ring]:
			_draw_constellation(ring, constellation)
	_draw_north_star()
	if _dome_art != null and _reveal > 0.0:
		var size := Vector2i(_dome_art.get_size())
		_play.draw_texture(_dome_art, Vector2(DOME_CENTER - Vector2i(size.x >> 1, size.y >> 1)), Color(1, 1, 1, _reveal))


## Twelve little engraved marks that turn with the ring, so its turning shows.
func _draw_notches(ring: int) -> void:
	var radius := float(RING_OUTER[ring]) - 4.0
	var step_degrees := 360.0 / float(_steps)
	for i in _steps:
		var point := _star_point(DOME_CENTER, radius, _shown[ring] + step_degrees * (float(i) + 0.5), Vector2.ZERO, 1.0)
		_rect(Rect2i(point, Vector2i(2, 2)), C_NOTCH)


## Golden dotted lines from the North Star to a locked ring's constellations,
## with a little light running outwards along them.
func _draw_spokes(ring: int) -> void:
	for constellation: Dictionary in _ring_constellations[ring]:
		var degrees := _shown[ring] + float(constellation["angle"])
		var end := float(RING_INNER[ring] + RING_OUTER[ring]) * 0.5 - 8.0
		var pulse := posmod(_twinkle * 3, roundi(end))
		var distance := float(HUB_RADIUS) + 2.0
		while distance < end:
			var point := _star_point(DOME_CENTER, distance, degrees, Vector2.ZERO, 1.0)
			var bright := absi(roundi(distance) - pulse) <= 2
			_rect(Rect2i(point, Vector2i.ONE), C_STAR_WHITE if bright else C_GOLD_DARK)
			distance += 3.0


func _draw_constellation(ring: int, constellation: Dictionary) -> void:
	var shape: Dictionary = constellation["shape"]
	var points := _star_points(ring, constellation, _shown[ring] + float(constellation["angle"]), false)
	var line_color: Color = shape["color"]
	if not _locked[ring]:
		line_color = line_color.darkened(0.35)
	for line: Array in shape["lines"]:
		for point: Vector2i in _line_points(points[int(line[0])], points[int(line[1])]):
			_rect(Rect2i(point, Vector2i.ONE), line_color)
	var stars: Array = shape["stars"]
	for i in points.size():
		var point := points[i]
		if int(stars[i][2]) == 1:
			_rect(Rect2i(point.x - 1, point.y, 3, 1), C_STAR_ARM)
			_rect(Rect2i(point.x, point.y - 1, 1, 3), C_STAR_ARM)
			_rect(Rect2i(point, Vector2i.ONE), C_STAR_WHITE)
		else:
			_rect(Rect2i(point, Vector2i.ONE), C_STAR)


## The North Star twinkles in the middle of the dome.
func _draw_north_star() -> void:
	var center := DOME_CENTER
	var long_arm := 3 if _twinkle % 4 < 2 else 2
	_rect(Rect2i(center.x - long_arm, center.y, long_arm * 2 + 1, 1), C_GOLD)
	_rect(Rect2i(center.x, center.y - long_arm, 1, long_arm * 2 + 1), C_GOLD)
	_rect(Rect2i(center.x - 1, center.y - 1, 3, 3), C_GOLD)
	_rect(Rect2i(center, Vector2i.ONE), C_STAR_WHITE)
	if is_solved() or _twinkle % 6 == 0:
		for corner: Vector2i in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
			_rect(Rect2i(center + corner, Vector2i.ONE), C_STAR_ARM)


func _rect(rect: Rect2i, color: Color) -> void:
	if rect.size.x > 0 and rect.size.y > 0:
		_play.draw_rect(Rect2(rect), color)


# --- Input ----------------------------------------------------------------------

func _on_play_gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_set_hover(-1 if is_solved() else ring_at(motion.position))
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	_play.accept_event()
	if is_solved():
		if button.button_index == MOUSE_BUTTON_LEFT:
			_remarks.skip_line()
		return
	var ring := ring_at(button.position)
	if button.button_index == MOUSE_BUTTON_LEFT:
		if ring < 0 or _locked[ring]:
			_remarks.skip_line()
		else:
			turn_ring(ring, true)
	elif button.button_index == MOUSE_BUTTON_RIGHT:
		turn_ring(ring, false)
	_set_hover(ring)


func _on_leave_pressed() -> void:
	_request_leave()


func _on_continue_pressed() -> void:
	if is_solved():
		_request_continue()
