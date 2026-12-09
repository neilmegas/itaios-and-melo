class_name AgoraPipeMiniGame
extends MiniGame
## Chapter 2's mini-game: connect the old underground clay pipe from the
## Bouleuterion's acoustic inlet (left) to the hollow base of the Herma (right).
## Ages 8-12, so it is gentle:
## - The board is a grid of terracotta pipe tiles (6 columns x 5 rows = 30 by
##   default). A left click turns a tile a quarter turn clockwise, a right click
##   anticlockwise (R also turns the tile under the mouse). Quarter turns keep
##   the pixel art square (CLAUDE.md section 3); there are no in-between angles.
## - The sound travels from the inlet through every pipe it can reach. Those
##   pipes glow, and a pulse of light runs along them like a sound wave, so the
##   player always sees how far the echo gets.
## - "Ask Melo for Help" turns the two trickiest joints the right way and locks
##   them (gold rivets). Pressed again, it locks two more wrong joints of the
##   route, so nobody can ever get stuck.
## - When the echo reaches the Herma, the puzzle is solved.
##
## Settings (data/chN/minigames.json):
## - columns (default 6), rows (default 5): the board's size;
## - inlet_row, outlet_row (counted from 0 at the top): where the pipe comes in
##   on the left and goes out on the right;
## - path: the designed route, a list of [column, row] cells from the inlet to
##   the outlet, each next to the one before. Without one, a simple route is
##   made (along the inlet row, up or down the middle, along the outlet row);
## - tricky_tiles: [column, row] cells on the route that Melo locks first;
## - help_locks (default 2): how many joints one "Ask Melo for Help" locks.
## Lines: intro, resume, help, complete.
##
## Everything is drawn in code (a cut-away of the ground, the Bouleuterion and
## the Herma), so the puzzle needs no art. Since Stage 12 the tiles use the
## painted pipes in art/backgrounds/mg_ch2_agora_pipes.png when it exists and the
## tiles are 32 px (see [constant ART_SHAPES]); the echo then glows warm gold.
## Player-facing text comes from the record and data/ui/minigames.json.

const PLAY_SIZE := Vector2i(464, 198)
const TILE_MAX := 32
## The largest the board may be inside the play area (pixels).
const BOARD_MAX := Vector2i(256, 176)
const PIPE_HALF := 5  ## a pipe is 10 px wide
const CHANNEL_HALF := 2  ## its hollow channel is 4 px wide
const GLOW_HALF := 8  ## the soft glow around a pipe the echo reaches
const DIR_N := 1
const DIR_E := 2
const DIR_S := 4
const DIR_W := 8
const DIRS: Array[int] = [DIR_N, DIR_E, DIR_S, DIR_W]
const STEPS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const WAVE_STEPS_PER_SECOND := 10.0
const WAVE_PERIOD := 12  ## wave steps between two pulses
const WAVE_SPACING := 2  ## wave steps a pulse takes to cross one tile
const SCRAMBLE_SEED := 2025
const ACTION_ADVANCE := &"advance_dialogue"
const ACTION_LEAVE := &"pause_menu"
const FONT_SIZE := 8
const TITLE_FONT_SIZE := 11

## Colours: a cut-away of Athenian ground with terracotta pipes in it.
const C_EARTH := Color("4a3324")
const C_EARTH_DARK := Color("3a271b")
const C_EARTH_LIGHT := Color("5c4130")
const C_STONE := Color("6d5a48")
const C_CELL := Color("2f2016")
const C_CELL_ALT := Color("33231a")
const C_GRID := Color("24180f")
const C_FRAME := Color("1b120b")
const C_PIPE := Color("b5542d")
const C_PIPE_LIGHT := Color("d07040")
const C_PIPE_RING := Color("9a4524")
const C_PIPE_OUTLINE := Color("5e2a14")
const C_CHANNEL := Color("3b1a0c")
const C_PIPE_LIT := Color("e08550")
const C_PIPE_LIT_RING := Color("c06838")
const C_ECHO := Color("8fe0d4")
const C_ECHO_BRIGHT := Color("f4fff6")
## With the painted pipes the echo glows like their glowing pipe (Stage 12).
const C_ECHO_ART := Color("ffb347")
const C_ECHO_ART_BRIGHT := Color("fff2b0")
## The painted tiles (Stage 12): a strip of ART_TILE x ART_TILE tiles. Each entry is
## the openings of that tile as painted; the game turns it in quarter turns. Then
## a plain stone slab (no openings) and the straight pipe with the echo glowing in it.
const ART_TILE := 32
const ART_SHAPES: Array[int] = [DIR_W | DIR_E, DIR_W | DIR_S, DIR_W | DIR_E | DIR_S, DIR_N | DIR_E | DIR_S | DIR_W, 0]
const ART_GLOW_TILE := 5
const C_GLOW := Color(0.56, 0.88, 0.83, 0.16)
const C_HOVER := Color(0.98, 0.93, 0.8, 0.75)
const C_RIVET := Color("ffd45e")
const C_RIVET_DARK := Color("c98f2a")
const C_MARBLE := Color("eef0ea")
const C_MARBLE_SHADE := Color("c9cfc8")
const C_MARBLE_DARK := Color("8e968f")
const C_BRONZE := Color("b88a3e")
const C_BRONZE_DARK := Color("7a5826")
const C_ROOF := Color("a2492a")
const C_INK := Color("2a1a12")

## Sound-wave chevrons, drawn beside the inlet bell and the Herma's head.
const _WAVE := [
	"#..",
	".#.",
	"..#",
	"..#",
	"..#",
	".#.",
	"#..",
]

var _columns: int = 6
var _rows: int = 5
var _tile: int = TILE_MAX
var _inlet_row: int = 3
var _outlet_row: int = 1
var _origin: Vector2i = Vector2i.ZERO  ## the board's top-left (PlayArea coordinates)
var _help_locks: int = 2
## Per cell (index = row * columns + column): its shape with no turn, its
## quarter turns, and whether Melo has locked it.
var _bases: Array[int] = []
var _rots: Array[int] = []
var _locked: Array[bool] = []
## The designed route: cell indexes from the inlet to the outlet, and the
## openings each one needs.
var _path: Array[int] = []
var _required: Dictionary = {}  # cell -> openings it needs
var _tricky: Array[int] = []
## Cells the echo reaches -> how many tiles from the inlet.
var _echo: Dictionary = {}
var _through: bool = false
var _best_reached: int = 0
var _hover: int = -1
var _time: float = 0.0
var _wave_step: int = 0
var _speckles: Array[Rect2i] = []
var _speckle_colors: Array[Color] = []
var _started: bool = false
var _art: Texture2D = null  # the painted tiles, or null (drawn in code)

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
	_board_frame.add_theme_stylebox_override("panel", PixelUI.make_box(C_EARTH, PixelUI.INK, Vector4i(0, 0, 0, 0)))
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
	var step := floori(_time * WAVE_STEPS_PER_SECOND)
	if step != _wave_step:
		_wave_step = step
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
		rotate_tile(tile_at(_play.get_local_mouse_position()), true)


# --- MiniGame -------------------------------------------------------------------

func _begin(progress: Dictionary) -> void:
	_title.text = TextFormat.to_plain(String(definition.get("title", "")))
	_instructions.text = TextFormat.to_plain(String(definition.get("instructions", "")))
	_read_settings()
	_build_board()
	_art = load_art()
	if _art != null and (_tile != ART_TILE or _art.get_width() < ART_TILE * (ART_GLOW_TILE + 1)):
		_art = null  # painted for 32 px tiles only
	if not progress.is_empty():
		_restore(progress)
	_started = true
	_refresh_echo(false)
	_best_reached = get_connected_count()
	_update_buttons()
	_play.queue_redraw()
	if progress.is_empty():
		_remarks.play_beat(next_beat("intro"))
	else:
		_remarks.play_beat(next_beat("resume"))
	if _through:
		_complete()


func get_progress() -> Dictionary:
	var locked: Array[int] = []
	for cell in _locked.size():
		if _locked[cell]:
			locked.append(cell)
	return {"columns": _columns, "rows": _rows, "rotations": _rots.duplicate(), "locked": locked}


func get_cursor_verb() -> StringName:
	if is_solved():
		return SmartCursor.VERB_DEFAULT
	var cell := tile_at(_play.get_local_mouse_position()) if _is_mouse_in_play() else -1
	if cell >= 0 and not _locked[cell]:
		return SmartCursor.VERB_USE
	return SmartCursor.VERB_DEFAULT


func solve_instantly() -> void:
	if is_solved():
		return
	for cell: int in _path:
		_rots[cell] = 0
	_refresh_echo(false)
	_update_buttons()
	_play.queue_redraw()
	if _through:
		_complete()


# --- Public API -----------------------------------------------------------------

## The board's size in tiles (x = columns, y = rows).
func get_grid_size() -> Vector2i:
	return Vector2i(_columns, _rows)


## How many tiles there are (columns x rows).
func get_tile_count() -> int:
	return _bases.size()


## The designed route's cells, from the inlet to the outlet.
func get_path_cells() -> Array[int]:
	return _path.duplicate()


## How many tiles of the designed route the echo already runs through the right way.
func get_connected_count() -> int:
	var count := 0
	for cell: int in _path:
		if _echo.has(cell) and is_tile_correct(cell):
			count += 1
	return count


## True when the echo reaches the Herma.
func is_echo_through() -> bool:
	return _through


## True while the echo reaches the tile [param cell].
func is_tile_reached(cell: int) -> bool:
	return _echo.has(cell)


## True once Melo has locked the tile [param cell].
func is_tile_locked(cell: int) -> bool:
	return cell >= 0 and cell < _locked.size() and _locked[cell]


## True when a route tile is turned so that it joins its neighbours on the
## route (always true for a tile off the route).
func is_tile_correct(cell: int) -> bool:
	if not _required.has(cell):
		return true
	var need: int = _required[cell]
	return (get_openings(cell) & need) == need


## The tile's open sides now (DIR_N, DIR_E, DIR_S and DIR_W added together).
func get_openings(cell: int) -> int:
	return _turned(_bases[cell], _rots[cell])


## The cell index of the tile at column [param column], row [param row].
func cell_index(column: int, row: int) -> int:
	return row * _columns + column


## The centre of the tile [param cell] (PlayArea coordinates).
func get_tile_center(cell: int) -> Vector2:
	return Vector2(_tile_rect(cell).get_center())


## The tile under [param point] (PlayArea coordinates), or -1.
func tile_at(point: Vector2) -> int:
	var local := point - Vector2(_origin)
	if local.x < 0.0 or local.y < 0.0:
		return -1
	var column := floori(local.x / float(_tile))
	var row := floori(local.y / float(_tile))
	if column >= _columns or row >= _rows:
		return -1
	return cell_index(column, row)


## The PlayArea node (tests and the debug console use its coordinates).
func get_play_area() -> Control:
	return _play


## Turns the tile [param cell] a quarter turn, clockwise or anticlockwise.
## Locked tiles do not turn.
func rotate_tile(cell: int, clockwise: bool = true) -> void:
	if is_solved() or cell < 0 or cell >= _bases.size() or _locked[cell]:
		return
	_rots[cell] = posmod(_rots[cell] + (1 if clockwise else -1), 4)
	AudioManager.play_ui(AudioManager.SOUND_PIECE_LIFT)
	_refresh_echo(true)
	_update_buttons()
	_play.queue_redraw()
	if _through:
		_complete()


## Melo turns the trickiest joints the right way and locks them: first the
## record's tricky_tiles, then wrong tiles along the route, help_locks at a time.
func ask_melo_for_help() -> void:
	if is_solved():
		return
	var picks := _pick_help_tiles()
	if picks.is_empty():
		return
	for cell: int in picks:
		_rots[cell] = 0
		_locked[cell] = true
		SparkleBurst.spawn(_play, get_tile_center(cell), SparkleBurst.GOLD, 10, 16.0)
	AudioManager.play_ui(AudioManager.SOUND_HINT)
	_remarks.play_beat(next_beat("help"))
	_refresh_echo(false)
	_best_reached = maxi(_best_reached, get_connected_count())
	_update_buttons()
	_play.queue_redraw()
	if _through:
		_complete()


# --- Board ----------------------------------------------------------------------

func _read_settings() -> void:
	_columns = clampi(roundi(get_setting_float("columns", 6.0)), 2, 8)
	_rows = clampi(roundi(get_setting_float("rows", 5.0)), 2, 6)
	_inlet_row = clampi(roundi(get_setting_float("inlet_row", float(_rows - 1))), 0, _rows - 1)
	_outlet_row = clampi(roundi(get_setting_float("outlet_row", 0.0)), 0, _rows - 1)
	_help_locks = maxi(1, roundi(get_setting_float("help_locks", 2.0)))
	_tile = mini(TILE_MAX, mini(floori(float(BOARD_MAX.x) / _columns), floori(float(BOARD_MAX.y) / _rows)))
	var board := Vector2i(_columns * _tile, _rows * _tile)
	_origin = (PLAY_SIZE - board) / 2
	_path = _read_path()
	_tricky.clear()
	for value: Variant in get_setting_array("tricky_tiles", []):
		var cell := _cell_from(value)
		if cell < 0 or not _path.has(cell):
			push_error("AgoraPipeMiniGame '%s': tricky tile %s is not on the route; it is left out." % [minigame_id, str(value)])
			continue
		if not _tricky.has(cell):
			_tricky.append(cell)


## The route from the record's "path", or a simple one if it is missing or broken.
func _read_path() -> Array[int]:
	var path: Array[int] = []
	var settings: Dictionary = definition.get("settings", {})
	if settings.has("path"):
		var ok := true
		for value: Variant in get_setting_array("path", []):
			var cell := _cell_from(value)
			if cell < 0 or path.has(cell):
				ok = false
				break
			if not path.is_empty() and _direction_between(path[path.size() - 1], cell) == 0:
				ok = false
				break
			path.append(cell)
		if ok and not path.is_empty() and path[0] == cell_index(0, _inlet_row) \
				and path[path.size() - 1] == cell_index(_columns - 1, _outlet_row):
			return path
		push_error("AgoraPipeMiniGame '%s': \"path\" must run cell by cell from [0, inlet_row] to [columns - 1, outlet_row]; a simple route is used." % minigame_id)
		path.clear()
	var middle := _columns >> 1
	for column in range(0, middle + 1):
		path.append(cell_index(column, _inlet_row))
	var step := 1 if _outlet_row > _inlet_row else -1
	var row := _inlet_row
	while row != _outlet_row:
		row += step
		path.append(cell_index(middle, row))
	for column in range(middle + 1, _columns):
		path.append(cell_index(column, _outlet_row))
	return path


## A cell index from a [column, row] pair, or -1.
func _cell_from(value: Variant) -> int:
	if typeof(value) != TYPE_ARRAY or (value as Array).size() != 2:
		return -1
	var pair: Array = value
	for part: Variant in pair:
		if typeof(part) != TYPE_INT and typeof(part) != TYPE_FLOAT:
			return -1
	var column := roundi(float(pair[0]))
	var row := roundi(float(pair[1]))
	if column < 0 or column >= _columns or row < 0 or row >= _rows:
		return -1
	return cell_index(column, row)


## The side of [param from] that faces [param to] (0 if they are not neighbours).
func _direction_between(from: int, to: int) -> int:
	var a := Vector2i(from % _columns, floori(float(from) / _columns))
	var b := Vector2i(to % _columns, floori(float(to) / _columns))
	for i in STEPS.size():
		if a + STEPS[i] == b:
			return DIRS[i]
	return 0


## Lays out the route's tiles, fills the other cells with decoy pipes, and
## turns everything (the same way every time, so the puzzle is fair).
func _build_board() -> void:
	var count := _columns * _rows
	_bases.resize(count)
	_rots.resize(count)
	_locked.resize(count)
	_required.clear()
	for i in count:
		_bases[i] = 0
		_rots[i] = 0
		_locked[i] = false
	for i in _path.size():
		var cell := _path[i]
		var need := DIR_W if i == 0 else _direction_between(cell, _path[i - 1])
		need |= DIR_E if i == _path.size() - 1 else _direction_between(cell, _path[i + 1])
		_required[cell] = need
		_bases[cell] = need
	var rng := RandomNumberGenerator.new()
	rng.seed = SCRAMBLE_SEED
	for cell in count:
		if _required.has(cell):
			continue
		var roll := rng.randi_range(0, 99)
		if roll < 45:
			_bases[cell] = DIR_N | DIR_E  # an elbow
		elif roll < 75:
			_bases[cell] = DIR_N | DIR_S  # a straight pipe
		else:
			_bases[cell] = DIR_N | DIR_E | DIR_S  # a T-joint
		_rots[cell] = rng.randi_range(0, 3)
	for cell: int in _path:
		var turns := rng.randi_range(1, 3)
		var need: int = _required[cell]
		while (_turned(need, turns) & need) == need:
			turns = posmod(turns + 1, 4)
		_rots[cell] = turns
	_make_speckles()


func _restore(progress: Dictionary) -> void:
	if int(progress.get("columns", 0)) != _columns or int(progress.get("rows", 0)) != _rows:
		return
	var rotations: Variant = progress.get("rotations", [])
	if typeof(rotations) == TYPE_ARRAY and (rotations as Array).size() == _rots.size():
		for cell in _rots.size():
			var value: Variant = (rotations as Array)[cell]
			if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
				_rots[cell] = posmod(roundi(float(value)), 4)
	var locked: Variant = progress.get("locked", [])
	if typeof(locked) == TYPE_ARRAY:
		for value: Variant in locked:
			if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
				continue
			var cell := roundi(float(value))
			if _required.has(cell):
				_locked[cell] = true
				_rots[cell] = 0


## The tiles Melo locks next.
func _pick_help_tiles() -> Array[int]:
	var picks: Array[int] = []
	for cell: int in _tricky:
		if picks.size() < _help_locks and not _locked[cell]:
			picks.append(cell)
	for cell: int in _path:
		if picks.size() < _help_locks and not _locked[cell] and not is_tile_correct(cell) and not picks.has(cell):
			picks.append(cell)
	return picks


## Works out which tiles the echo reaches from the inlet. With [param announce],
## a new best stretch of the route plays a clay clink and a little sparkle.
func _refresh_echo(announce: bool) -> void:
	_echo.clear()
	_through = false
	var start := cell_index(0, _inlet_row)
	if (get_openings(start) & DIR_W) == 0:
		return
	_echo[start] = 0
	var queue: Array[int] = [start]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		var openings := get_openings(cell)
		var here := Vector2i(cell % _columns, floori(float(cell) / _columns))
		for i in DIRS.size():
			if (openings & DIRS[i]) == 0:
				continue
			var there := here + STEPS[i]
			if there.x < 0 or there.y < 0 or there.x >= _columns or there.y >= _rows:
				continue
			var next := cell_index(there.x, there.y)
			if _echo.has(next) or (get_openings(next) & _opposite(DIRS[i])) == 0:
				continue
			_echo[next] = int(_echo[cell]) + 1
			queue.append(next)
	var end := cell_index(_columns - 1, _outlet_row)
	_through = _echo.has(end) and (get_openings(end) & DIR_E) != 0
	var reached := get_connected_count()
	if announce and reached > _best_reached and not _through:
		AudioManager.play_ui(AudioManager.SOUND_CLAY_CLINK)
		var furthest := _furthest_reached_route_tile()
		if furthest >= 0:
			SparkleBurst.spawn(_play, get_tile_center(furthest), SparkleBurst.GOLD, 6, 12.0)
	_best_reached = maxi(_best_reached, reached)


func _furthest_reached_route_tile() -> int:
	var furthest := -1
	for cell: int in _path:
		if _echo.has(cell) and is_tile_correct(cell):
			furthest = cell
	return furthest


func _complete() -> void:
	if is_solved():
		return
	_hover = -1
	_mark_solved()
	AudioManager.play_ui(AudioManager.SOUND_AHA)
	for i in range(0, _path.size(), 2):
		SparkleBurst.spawn(_play, get_tile_center(_path[i]), SparkleBurst.GOLD, 8, 16.0)
	SparkleBurst.spawn(_play, Vector2(_herma_center_x(), float(_origin.y + 16)), SparkleBurst.MAGIC, 14, 24.0)
	_remarks.play_beat(next_beat("complete"))
	_update_buttons()
	_play.queue_redraw()


## [param openings] turned [param turns] quarter turns clockwise.
static func _turned(openings: int, turns: int) -> int:
	var result := openings
	for i in posmod(turns, 4):
		result = ((result << 1) | (result >> 3)) & 15
	return result


static func _opposite(direction: int) -> int:
	return _turned(direction, 2)


func _set_hover(cell: int) -> void:
	if cell != _hover:
		_hover = cell
		_play.queue_redraw()


func _is_mouse_in_play() -> bool:
	return Rect2(Vector2.ZERO, _play.size).has_point(_play.get_local_mouse_position())


func _update_buttons() -> void:
	if is_solved():
		_progress_label.text = MiniGame.ui_text("pipes_done")
	else:
		_progress_label.text = MiniGame.ui_text("pipes_progress").format({"placed": get_connected_count(), "total": _path.size()})
	_help_button.disabled = is_solved() or _pick_help_tiles().is_empty()
	_leave_button.visible = not is_solved()
	_continue_button.visible = is_solved()


# --- Drawing --------------------------------------------------------------------

func _make_speckles() -> void:
	_speckles.clear()
	_speckle_colors.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = SCRAMBLE_SEED + 11
	for i in 140:
		var size := Vector2i(rng.randi_range(1, 3), rng.randi_range(1, 2))
		_speckles.append(Rect2i(Vector2i(rng.randi_range(0, PLAY_SIZE.x - 3), rng.randi_range(0, PLAY_SIZE.y - 2)), size))
		var roll := rng.randi_range(0, 9)
		_speckle_colors.append(C_STONE if roll == 0 else (C_EARTH_LIGHT if roll < 5 else C_EARTH_DARK))


func _draw_play_area() -> void:
	if not _started:
		return
	_rect(Rect2i(Vector2i.ZERO, PLAY_SIZE), C_EARTH)
	for i in _speckles.size():
		_rect(_speckles[i], _speckle_colors[i])
	_draw_inlet()
	_draw_outlet()
	var board := Rect2i(_origin, Vector2i(_columns * _tile, _rows * _tile))
	_rect(board.grow(2), C_FRAME)
	for cell in _bases.size():
		var rect := _tile_rect(cell)
		var column := cell % _columns
		var row := floori(float(cell) / _columns)
		_rect(rect, C_CELL if (column + row) % 2 == 0 else C_CELL_ALT)
		_rect(Rect2i(rect.position, Vector2i(rect.size.x, 1)), C_GRID)
		_rect(Rect2i(rect.position, Vector2i(1, rect.size.y)), C_GRID)
	if _art == null:
		for cell: int in _echo:
			_draw_pipe(_tile_rect(cell).position, get_openings(cell), GLOW_HALF, C_GLOW)
	for cell in _bases.size():
		_draw_tile(cell)
	if _hover >= 0 and not is_solved() and not _locked[_hover]:
		_frame(_tile_rect(_hover), C_HOVER)


func _draw_tile(cell: int) -> void:
	var at := _tile_rect(cell).position
	var openings := get_openings(cell)
	var lit := _echo.has(cell)
	if not _draw_art_tile(cell, at, openings, lit):
		_draw_pipe(at, openings, PIPE_HALF + 1, C_PIPE_OUTLINE)
		_draw_pipe(at, openings, PIPE_HALF, C_PIPE_LIT if lit else C_PIPE)
		_draw_rings(at, openings, C_PIPE_LIT_RING if lit else C_PIPE_RING)
		_draw_pipe(at, openings, CHANNEL_HALF, _channel_color(cell) if lit else C_CHANNEL)
		var half := _tile >> 1
		_rect(Rect2i(at + Vector2i(half - PIPE_HALF + 1, half - PIPE_HALF + 1), Vector2i(2, 1)), C_PIPE_LIGHT)
	if _locked[cell]:
		for corner: Vector2i in [Vector2i(2, 2), Vector2i(_tile - 5, 2), Vector2i(2, _tile - 5), Vector2i(_tile - 5, _tile - 5)]:
			_rect(Rect2i(at + corner, Vector2i(3, 3)), C_RIVET_DARK)
			_rect(Rect2i(at + corner, Vector2i(2, 2)), C_RIVET)


## Draws [param cell] with the painted tiles, turned in quarter turns (Stage 12).
## Returns false (draw it in code) when there is no art or no painted tile fits.
func _draw_art_tile(cell: int, at: Vector2i, openings: int, lit: bool) -> bool:
	if _art == null:
		return false
	var shape := -1
	var turns := 0
	for index in ART_SHAPES.size():
		var mask: int = ART_SHAPES[index]
		for turn in 4:
			if mask == openings:
				shape = index
				turns = turn
				break
			mask = ((mask << 1) | (mask >> 3)) & 15  # a quarter turn clockwise
		if shape >= 0:
			break
	if shape < 0:
		return false
	var glowing := lit and shape == 0
	if glowing:
		shape = ART_GLOW_TILE
	var half := ART_TILE >> 1
	_play.draw_set_transform(Vector2(at + Vector2i(half, half)), float(turns) * PI * 0.5, Vector2.ONE)
	_play.draw_texture_rect_region(_art, Rect2(-half, -half, ART_TILE, ART_TILE),
			Rect2(shape * ART_TILE, 0, ART_TILE, ART_TILE))
	_play.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if lit:
		var pulse := _is_pulse(cell)
		if not glowing or pulse:
			_draw_pipe(at, openings, CHANNEL_HALF - (0 if pulse else 1), _echo_color(pulse))
	return true


## The channel of a tile the echo reaches: a bright pulse runs along the route
## from the inlet, one tile at a time, like a sound wave.
func _channel_color(cell: int) -> Color:
	return _echo_color(_is_pulse(cell))


func _is_pulse(cell: int) -> bool:
	var distance: int = _echo.get(cell, 0)
	return posmod(_wave_step - distance * WAVE_SPACING, WAVE_PERIOD) < WAVE_SPACING


## The echo's colour: teal in the code-drawn pipes, warm gold in the painted ones.
func _echo_color(bright: bool) -> Color:
	if _art != null:
		return C_ECHO_ART_BRIGHT if bright else C_ECHO_ART
	return C_ECHO_BRIGHT if bright else C_ECHO


## Draws the arms of a pipe with [param openings] in a tile at [param at],
## [param half] pixels either side of the middle.
func _draw_pipe(at: Vector2i, openings: int, half: int, color: Color) -> void:
	if openings == 0:
		return
	var mid := _tile >> 1
	var reach := mini(half, mid)
	_rect(Rect2i(at + Vector2i(mid - reach, mid - reach), Vector2i(reach * 2, reach * 2)), color)
	if (openings & DIR_N) != 0:
		_rect(Rect2i(at + Vector2i(mid - reach, 0), Vector2i(reach * 2, mid)), color)
	if (openings & DIR_S) != 0:
		_rect(Rect2i(at + Vector2i(mid - reach, mid), Vector2i(reach * 2, _tile - mid)), color)
	if (openings & DIR_W) != 0:
		_rect(Rect2i(at + Vector2i(0, mid - reach), Vector2i(mid, reach * 2)), color)
	if (openings & DIR_E) != 0:
		_rect(Rect2i(at + Vector2i(mid, mid - reach), Vector2i(_tile - mid, reach * 2)), color)


## The collars where two clay pipes join, at the tile's edges.
func _draw_rings(at: Vector2i, openings: int, color: Color) -> void:
	var mid := _tile >> 1
	var width := PIPE_HALF * 2
	if (openings & DIR_N) != 0:
		_rect(Rect2i(at + Vector2i(mid - PIPE_HALF, 1), Vector2i(width, 2)), color)
	if (openings & DIR_S) != 0:
		_rect(Rect2i(at + Vector2i(mid - PIPE_HALF, _tile - 3), Vector2i(width, 2)), color)
	if (openings & DIR_W) != 0:
		_rect(Rect2i(at + Vector2i(1, mid - PIPE_HALF), Vector2i(2, width)), color)
	if (openings & DIR_E) != 0:
		_rect(Rect2i(at + Vector2i(_tile - 3, mid - PIPE_HALF), Vector2i(2, width)), color)


## The Bouleuterion (Council House) on the left, with its bronze acoustic inlet
## and the pipe that leads into the board.
func _draw_inlet() -> void:
	var row_y := _origin.y + _inlet_row * _tile + (_tile >> 1)
	var right := _origin.x - 2
	var bell_x := right - 22
	var center := bell_x - 56
	var top := clampi(row_y - 82, 2, PLAY_SIZE.y - 90)
	var floor_y := top + 52
	_plaque(Rect2i(center - 49, top - 4, 98, 60))
	# The building: pediment, beam, columns and steps, in marble.
	for i in 13:
		var half := 4 + floori(float(i) * 2.8)
		_rect(Rect2i(center - half, top + i, half * 2, 1), C_ROOF if i < 12 else C_MARBLE_DARK)
	_rect(Rect2i(center - 6, top + 5, 12, 4), C_MARBLE)
	_rect(Rect2i(center - 40, top + 13, 80, 5), C_MARBLE)
	_rect(Rect2i(center - 40, top + 17, 80, 1), C_MARBLE_DARK)
	for i in 5:
		var x := center - 37 + i * 17
		_rect(Rect2i(x, top + 18, 6, 26), C_MARBLE)
		_rect(Rect2i(x + 4, top + 18, 2, 26), C_MARBLE_SHADE)
	_rect(Rect2i(center - 42, top + 44, 84, 4), C_MARBLE_SHADE)
	_rect(Rect2i(center - 45, top + 48, 90, 4), C_MARBLE_DARK)
	# The inlet pipe going down into the ground, then along to the board.
	var pipe_x := bell_x - PIPE_HALF
	var drop := row_y - floor_y + 6
	_rect(Rect2i(pipe_x - 1, floor_y - 6, PIPE_HALF * 2 + 2, drop + PIPE_HALF + 1), C_PIPE_OUTLINE)
	_rect(Rect2i(pipe_x - 1, row_y - PIPE_HALF - 1, right - pipe_x + 1, PIPE_HALF * 2 + 2), C_PIPE_OUTLINE)
	_rect(Rect2i(pipe_x, floor_y - 6, PIPE_HALF * 2, drop + PIPE_HALF), C_PIPE_LIT)
	_rect(Rect2i(pipe_x, row_y - PIPE_HALF, right - pipe_x, PIPE_HALF * 2), C_PIPE_LIT)
	var channel := _echo_color(posmod(_wave_step, WAVE_PERIOD) < WAVE_SPACING)
	_rect(Rect2i(bell_x - CHANNEL_HALF, floor_y - 6, CHANNEL_HALF * 2, drop + CHANNEL_HALF), channel)
	_rect(Rect2i(bell_x - CHANNEL_HALF, row_y - CHANNEL_HALF, right - bell_x + CHANNEL_HALF, CHANNEL_HALF * 2), channel)
	# The bronze bell-mouth that catches the voices in the Council House.
	_rect(Rect2i(bell_x - 9, floor_y - 10, 18, 4), C_BRONZE_DARK)
	_rect(Rect2i(bell_x - 8, floor_y - 10, 16, 3), C_BRONZE)
	_rect(Rect2i(bell_x - 6, floor_y - 7, 12, 2), C_BRONZE)
	_wave(Vector2i(bell_x - 6, floor_y - 22), posmod(_wave_step >> 1, 3))


## The marble Herma on the right, with the pipe going into its hollow base.
func _draw_outlet() -> void:
	var row_y := _origin.y + _outlet_row * _tile + (_tile >> 1)
	var left := _origin.x + _columns * _tile + 2
	var x := _herma_center_x()
	var base_top := clampi(row_y - 12, 46, PLAY_SIZE.y - 40)
	var top := base_top - 44
	_plaque(Rect2i(x - 22, top - 4, 44, 80))
	# The pipe from the board into the base.
	var lit := _through
	var length := x - 13 - left + 2
	_rect(Rect2i(left - 2, row_y - PIPE_HALF - 1, length, PIPE_HALF * 2 + 2), C_PIPE_OUTLINE)
	_rect(Rect2i(left - 2, row_y - PIPE_HALF, length, PIPE_HALF * 2), C_PIPE_LIT if lit else C_PIPE)
	var pulse := posmod(_wave_step - _path.size() * WAVE_SPACING, WAVE_PERIOD) < WAVE_SPACING
	_rect(Rect2i(left - 2, row_y - CHANNEL_HALF, length, CHANNEL_HALF * 2),
			_echo_color(pulse) if lit else C_CHANNEL)
	# The Herma: a smooth marble pillar with a friendly head, on a hollow base.
	_rect(Rect2i(x - 14, base_top, 28, 26), C_MARBLE_DARK)
	_rect(Rect2i(x - 13, base_top + 1, 26, 24), C_MARBLE)
	_rect(Rect2i(x + 9, base_top + 1, 4, 24), C_MARBLE_SHADE)
	_rect(Rect2i(x - 13, row_y - PIPE_HALF, 3, PIPE_HALF * 2), C_INK)
	_rect(Rect2i(x - 16, base_top + 26, 32, 3), C_MARBLE_DARK)
	_rect(Rect2i(x - 9, top + 16, 18, 28), C_MARBLE)
	_rect(Rect2i(x + 5, top + 16, 4, 28), C_MARBLE_SHADE)
	_rect(Rect2i(x - 12, top + 14, 24, 3), C_MARBLE_SHADE)
	_rect(Rect2i(x - 6, top, 12, 14), C_MARBLE)
	_rect(Rect2i(x - 7, top + 1, 14, 3), C_MARBLE_SHADE)
	_rect(Rect2i(x - 4, top + 6, 2, 1), C_INK)
	_rect(Rect2i(x + 2, top + 6, 2, 1), C_INK)
	_rect(Rect2i(x - 4, top + 9, 8, 5), C_MARBLE_SHADE)
	_rect(Rect2i(x - 1, top + 10, 2, 1), C_MARBLE_DARK)
	if lit:
		_wave(Vector2i(x + 9, top + 3), posmod(_wave_step >> 1, 3))


## A dark stone panel behind a picture, so it stands out from the earth.
func _plaque(rect: Rect2i) -> void:
	_rect(rect, C_STONE)
	_rect(rect.grow(-1), C_EARTH_DARK)


func _herma_center_x() -> int:
	var left := _origin.x + _columns * _tile + 2
	return left + ((PLAY_SIZE.x - left) >> 1)


## Three sound-wave chevrons, the brightest one at [param bright].
func _wave(at: Vector2i, bright: int) -> void:
	for i in 3:
		var color := _echo_color(i == bright)
		for row in _WAVE.size():
			var line: String = _WAVE[row]
			for column in line.length():
				if line[column] == "#":
					_rect(Rect2i(at + Vector2i(i * 4 + column, row), Vector2i.ONE), color)


func _tile_rect(cell: int) -> Rect2i:
	var column := cell % _columns
	var row := floori(float(cell) / _columns)
	return Rect2i(_origin + Vector2i(column * _tile, row * _tile), Vector2i(_tile, _tile))


func _rect(rect: Rect2i, color: Color) -> void:
	if rect.size.x > 0 and rect.size.y > 0:
		_play.draw_rect(Rect2(rect), color)


func _frame(rect: Rect2i, color: Color) -> void:
	_rect(Rect2i(rect.position, Vector2i(rect.size.x, 1)), color)
	_rect(Rect2i(rect.position + Vector2i(0, rect.size.y - 1), Vector2i(rect.size.x, 1)), color)
	_rect(Rect2i(rect.position, Vector2i(1, rect.size.y)), color)
	_rect(Rect2i(rect.position + Vector2i(rect.size.x - 1, 0), Vector2i(1, rect.size.y)), color)


# --- Input ----------------------------------------------------------------------

func _on_play_gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_set_hover(-1 if is_solved() else tile_at(motion.position))
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	_play.accept_event()
	if is_solved():
		if button.button_index == MOUSE_BUTTON_LEFT:
			_remarks.skip_line()
		return
	var cell := tile_at(button.position)
	if button.button_index == MOUSE_BUTTON_LEFT:
		if cell < 0 or _locked[cell]:
			_remarks.skip_line()
			return
		rotate_tile(cell, true)
	elif button.button_index == MOUSE_BUTTON_RIGHT:
		rotate_tile(cell, false)


func _on_leave_pressed() -> void:
	_request_leave()


func _on_continue_pressed() -> void:
	if is_solved():
		_request_continue()
