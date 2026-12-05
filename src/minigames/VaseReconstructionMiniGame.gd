class_name VaseReconstructionMiniGame
extends MiniGame
## Chapter 1's mini-game: put a shattered amphora back together on a faint
## outline of its shape. Ages 8-12, so it is gentle:
## - Drag a shard with the left mouse button. Near its spot it is pulled softly
##   towards it (magnet), and dropped close enough it snaps in with a clay clink
##   and sparkles (forgiving snap tolerance).
## - "Turn pieces" (off by default) scatters the shards turned by quarter turns;
##   a right click (or R) turns the shard under the mouse. Only upright shards
##   snap. Quarter turns keep the pixel art square (CLAUDE.md section 3).
## - "Ask Melo for Help" floats one remaining shard gently into its exact spot,
##   so nobody can ever get stuck.
##
## The picture is art/backgrounds/mg_<minigame_id>.png (any size up to
## 280x176, transparent around the pot), loaded through AssetLoader. While it is
## missing, a built-in pale-clay amphora (drawn in code, 100x150) stands in.
## The picture is cut into shards along jagged lines: "row_splits" in the
## record's settings says how many shards each of the four bands across the pot
## breaks into (default [1, 2, 2, 2] = 7 shards). Every pixel belongs to exactly
## one shard, so the pieces always fit back together perfectly.
##
## Settings (data/chN/minigames.json): snap_tolerance (px, default 16),
## magnet_radius (px, default 30), rotation_default (default false),
## row_splits (default [1, 2, 2, 2]).
## Lines: intro, resume, snap, help, complete.

const PLAY_SIZE := Vector2i(464, 198)
const BOARD_RECT := Rect2i(0, 0, 300, 198)  ## where the outline sits (PlayArea coordinates)
const TRAY_RECT := Rect2i(306, 0, 158, 198)  ## where loose shards start
const MAX_PICTURE := Vector2i(280, 176)
const BUILTIN_SIZE := Vector2i(100, 150)
## Where the bands across the pot are cut, as fractions of its height.
const ROW_CUTS: Array[float] = [0.23, 0.44, 0.66]
## How far each band's upright cut is shifted from even spacing (fraction of the width).
const ROW_SHIFTS: Array[float] = [0.0, 0.12, -0.04, 0.04]
## The jagged cut lines: offsets (fractions) every ZIGZAG_STEP of the other axis.
const ZIGZAG: Array[float] = [0.0, 0.03, -0.02, 0.035, -0.01, 0.02, -0.03, 0.01, 0.03, -0.02, 0.0, 0.025, -0.015, 0.02]
const ZIGZAG_STEP := 0.08
const FLOAT_SECONDS := 0.85
const FLOAT_ARC := 18.0
const PICK_SLACK := 3  ## px around a shard that still picks it up
const ACTION_ADVANCE := &"advance_dialogue"
const ACTION_LEAVE := &"pause_menu"
const FONT_SIZE := 8
const TITLE_FONT_SIZE := 11
const SCATTER_SEED := 2024

## Built-in picture colours (a pale-clay decoy, painted in black glaze).
const C_BODY := Color("e3cfa3")
const C_LIGHT := Color("f1e3c2")
const C_SHADE := Color("c9ae7f")
const C_DARK := Color("a88d62")
const C_OUTLINE := Color("5b4630")
const C_GLAZE := Color("2b1d14")
const C_GLAZE_LIGHT := Color("4a3424")
const C_CREAM := Color("f6ead0")
const C_GOLD := Color("ffd45e")
const C_GOLD_DARK := Color("c98f2a")
const C_GOLD_SHINE := Color("fff6c8")
const C_LEAF := Color("6e8b3d")
const C_BREAK := Color("fbf3de")  ## the clean edge of a fresh break
const C_GHOST := Color(0.95, 0.88, 0.7, 0.16)
const C_GHOST_EDGE := Color(0.98, 0.93, 0.8, 0.55)
const C_SLOT_LINE := Color(0.98, 0.93, 0.8, 0.22)
const C_SHADOW := Color(0.08, 0.05, 0.03, 0.35)
const C_WORKBENCH := Color("70482a")  ## the board under the outline: dark wood, so pale clay shows up
const C_TRAY := Color("553520")
const C_COMB := Color("c4472d")  ## the painted chicken's comb (Stage 7)

## The built-in amphora's half-width at a given row: [row, half width] pairs.
const _PROFILE := [
	[0, 17], [4, 17], [5, 13], [8, 10], [28, 11], [34, 18], [42, 30], [52, 38], [66, 42],
	[80, 41], [96, 35], [112, 25], [126, 15], [132, 10], [138, 9], [141, 14], [146, 17], [149, 17],
]
## Greek capitals for the painted band, 3x5 each: K A L L I S T H I
## ("kallisti", for the fairest), the words on Eris's golden apple.
const _LETTERS := [
	["#.#", "##.", "#..", "##.", "#.#"],
	[".#.", "#.#", "###", "#.#", "#.#"],
	[".#.", "#.#", "#.#", "#.#", "#.#"],
	[".#.", "#.#", "#.#", "#.#", "#.#"],
	[".#.", ".#.", ".#.", ".#.", ".#."],
	["###", "#..", ".#.", "#..", "###"],
	["###", ".#.", ".#.", ".#.", ".#."],
	["#.#", "#.#", "###", "#.#", "#.#"],
	[".#.", ".#.", ".#.", ".#.", ".#."],
]
const _APPLE := [
	"...l...",
	"..yyl..",
	".yyyyy.",
	"yywyyyd",
	"yyyyyyd",
	".yyyyd.",
	"..ydd..",
]
## Stage 7: the Chapter 1 decoy's painting, a lopsided chicken ("motif": "chicken"
## in the record's settings). g glaze, c cream, r red comb, y gold beak and legs.
const _CHICKEN := [
	".....r.r..............",
	"....rrrrr.............",
	"...ggggg..............",
	"..ggcgggg.............",
	"yyygggggg.............",
	"..yggggg.......g.g.g..",
	"...rggg.......ggggggg.",
	"....gggg......gggggg..",
	"....ggggggggggggggg...",
	"...gggggggggggggggggg.",
	"...ggggggcccggggggg...",
	"...gggggcggggcgggggg..",
	"....ggggggccccggggg...",
	".....gggggggggggggg...",
	"......ggggggggggggg...",
	"........ggggggggg.....",
	"..........y....y......",
	"..........y.....y.....",
	".........yyy...yyy....",
	"........y.y.y.y..y....",
]

var _picture: Image
var _splits: Array[int] = []
var _picture_origin: Vector2i  ## top-left of the outline (PlayArea coordinates)
var _ghost_texture: ImageTexture
## Each shard: {index, textures: [4 ImageTextures, one per quarter turn],
## images: [4 Images], target: Vector2i, pos: Vector2, rot: int, placed: bool, floating: bool}
var _pieces: Array[Dictionary] = []
var _order: Array[int] = []  ## draw order of the loose shards (last = on top)
var _dragging: int = -1
var _drag_offset: Vector2 = Vector2.ZERO
var _rotation_on: bool = false
var _snap_tolerance: float = 16.0
var _magnet_radius: float = 30.0
var _helping: bool = false
var _float_tween: Tween

@onready var _title: Label = %Title
@onready var _instructions: Label = %Instructions
@onready var _board_frame: Panel = %BoardFrame
@onready var _tray_frame: Panel = %TrayFrame
@onready var _play: Control = %PlayArea
@onready var _progress_label: Label = %Progress
@onready var _help_button: Button = %HelpButton
@onready var _rotate_button: Button = %RotateButton
@onready var _leave_button: Button = %LeaveButton
@onready var _continue_button: Button = %ContinueButton
@onready var _remarks: RemarkStrip = %Remarks


func _ready() -> void:
	_board_frame.add_theme_stylebox_override("panel", PixelUI.make_box(C_WORKBENCH, PixelUI.INK, Vector4i(0, 0, 0, 0)))
	_tray_frame.add_theme_stylebox_override("panel", PixelUI.make_box(C_TRAY, PixelUI.INK, Vector4i(0, 0, 0, 0)))
	_title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	_title.add_theme_color_override("font_color", PixelUI.GOLD)
	for label: Label in [_instructions, _progress_label]:
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		label.add_theme_color_override("font_color", PixelUI.PARCHMENT)
	_help_button.text = MiniGame.ui_text("help_button")
	_leave_button.text = MiniGame.ui_text("leave_button")
	_continue_button.text = MiniGame.ui_text("continue_button")
	for button: Button in [_help_button, _rotate_button, _leave_button, _continue_button]:
		PixelUI.style_text_button(button, FONT_SIZE, button != _rotate_button)
		button.focus_mode = Control.FOCUS_NONE
	_rotate_button.add_theme_stylebox_override("normal", PixelUI.make_box(PixelUI.PARCHMENT, PixelUI.INK))
	_rotate_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help_button.pressed.connect(ask_melo_for_help)
	_rotate_button.pressed.connect(toggle_rotation)
	_leave_button.pressed.connect(_on_leave_pressed)
	_continue_button.pressed.connect(_on_continue_pressed)
	_continue_button.visible = false
	_play.draw.connect(_draw_play_area)
	_play.gui_input.connect(_on_play_gui_input)
	_begin_if_run_alone()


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
		var index := _dragging if _dragging >= 0 else piece_at(_play.get_local_mouse_position())
		if index >= 0:
			rotate_piece(index)


# --- MiniGame -------------------------------------------------------------------

func _begin(progress: Dictionary) -> void:
	_title.text = TextFormat.to_plain(String(definition.get("title", "")))
	_instructions.text = TextFormat.to_plain(String(definition.get("instructions", "")))
	_snap_tolerance = get_setting_float("snap_tolerance", 16.0)
	_magnet_radius = maxf(get_setting_float("magnet_radius", 30.0), _snap_tolerance)
	_rotation_on = get_setting_bool("rotation_default", false)
	_picture = _load_picture()
	_picture_origin = Vector2i(BOARD_RECT.position + (BOARD_RECT.size - _picture.get_size()) / 2)
	_splits = _row_splits()
	_ghost_texture = ImageTexture.create_from_image(_make_ghost(_picture))
	_cut_pieces(_splits)
	_scatter()
	if not progress.is_empty():
		_restore(progress)
	_update_buttons()
	_play.queue_redraw()
	if progress.is_empty():
		_remarks.play_beat(next_beat("intro"))
	else:
		_remarks.play_beat(next_beat("resume"))
	if get_placed_count() >= _pieces.size():
		_complete()


func get_progress() -> Dictionary:
	var positions: Dictionary = {}
	var rotations: Dictionary = {}
	var placed: Array[int] = []
	for piece: Dictionary in _pieces:
		var index: int = piece["index"]
		if piece["placed"]:
			placed.append(index)
		positions[index] = Vector2i((piece["pos"] as Vector2).round())
		rotations[index] = piece["rot"]
	return {"placed": placed, "positions": positions, "rotations": rotations, "rotation_on": _rotation_on, "order": _order.duplicate()}


func get_cursor_verb() -> StringName:
	if is_solved():
		return SmartCursor.VERB_DEFAULT
	if _dragging >= 0:
		return SmartCursor.VERB_PICK_UP
	if _is_mouse_in_play() and piece_at(_play.get_local_mouse_position()) >= 0:
		return SmartCursor.VERB_PICK_UP
	return SmartCursor.VERB_DEFAULT


func solve_instantly() -> void:
	for piece: Dictionary in _pieces:
		if not piece["placed"]:
			_place(int(piece["index"]), false)
	_after_place()


# --- Public API -----------------------------------------------------------------

## How many shards the pot is broken into.
func get_piece_count() -> int:
	return _pieces.size()


## How many shards are already in their spot.
func get_placed_count() -> int:
	var count := 0
	for piece: Dictionary in _pieces:
		if piece["placed"]:
			count += 1
	return count


## A copy of shard [param index]'s state: {index, target, pos, rot, placed, size}.
func get_piece(index: int) -> Dictionary:
	var piece := _pieces[index]
	return {
		"index": index, "target": piece["target"], "pos": piece["pos"], "rot": piece["rot"],
		"placed": piece["placed"], "size": (piece["textures"][piece["rot"]] as Texture2D).get_size(),
	}


## Where the shard's top-left corner must go (PlayArea coordinates).
func get_piece_target(index: int) -> Vector2i:
	return _pieces[index]["target"]


## The PlayArea node (tests and the debug console use its coordinates).
func get_play_area() -> Control:
	return _play


## True while "Turn pieces" is on.
func is_rotation_on() -> bool:
	return _rotation_on


## The loose shard under [param point] (PlayArea coordinates), topmost first,
## or -1. Placed shards cannot be picked up.
func piece_at(point: Vector2) -> int:
	for i in range(_order.size() - 1, -1, -1):
		var index := _order[i]
		if _pieces[index]["placed"] or _pieces[index]["floating"]:
			continue
		if _hit(index, point, 0):
			return index
	for i in range(_order.size() - 1, -1, -1):
		var index := _order[i]
		if not _pieces[index]["placed"] and not _pieces[index]["floating"] and _hit(index, point, PICK_SLACK):
			return index
	return -1


## Turns shard [param index] a quarter turn clockwise (only while "Turn pieces"
## is on), keeping its centre where it is.
func rotate_piece(index: int) -> void:
	if not _rotation_on or index < 0 or _pieces[index]["placed"] or _pieces[index]["floating"]:
		return
	var piece := _pieces[index]
	var center: Vector2 = piece["pos"] + (piece["textures"][piece["rot"]] as Texture2D).get_size() * 0.5
	piece["rot"] = (int(piece["rot"]) + 1) % 4
	piece["pos"] = (center - (piece["textures"][piece["rot"]] as Texture2D).get_size() * 0.5).round()
	AudioManager.play_ui(AudioManager.SOUND_PIECE_LIFT)
	_play.queue_redraw()


## Turns "Turn pieces" on (loose shards get scattered quarter turns) or off
## (every shard stands upright again).
func toggle_rotation() -> void:
	if is_solved():
		return
	_rotation_on = not _rotation_on
	var rng := RandomNumberGenerator.new()
	rng.seed = SCATTER_SEED + 7
	for piece: Dictionary in _pieces:
		if piece["placed"] or piece["floating"]:
			continue
		var center: Vector2 = piece["pos"] + (piece["textures"][piece["rot"]] as Texture2D).get_size() * 0.5
		piece["rot"] = rng.randi_range(1, 3) if _rotation_on else 0
		piece["pos"] = (center - (piece["textures"][piece["rot"]] as Texture2D).get_size() * 0.5).round()
		piece["pos"] = _clamp_to_play(piece["pos"], (piece["textures"][piece["rot"]] as Texture2D).get_size())
	_update_buttons()
	_play.queue_redraw()


## Melo floats one remaining shard gently into its exact spot.
func ask_melo_for_help() -> void:
	if is_solved() or _helping:
		return
	var index := _pick_help_piece()
	if index < 0:
		return
	if _dragging == index:
		_dragging = -1
	_helping = true
	var piece := _pieces[index]
	piece["floating"] = true
	if piece["rot"] != 0:
		var center: Vector2 = piece["pos"] + (piece["textures"][piece["rot"]] as Texture2D).get_size() * 0.5
		piece["rot"] = 0
		piece["pos"] = (center - (piece["textures"][0] as Texture2D).get_size() * 0.5).round()
	_bring_to_top(index)
	AudioManager.play_ui(AudioManager.SOUND_HINT)
	SparkleBurst.spawn(_play, _piece_center(index), SparkleBurst.GOLD, 8, 14.0)
	_remarks.play_beat(next_beat("help"))
	var start: Vector2 = piece["pos"]
	var target := Vector2(piece["target"])
	_float_tween = create_tween()
	_float_tween.tween_method(_float_step.bind(index, start, target), 0.0, 1.0, FLOAT_SECONDS) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_float_tween.tween_callback(_on_float_finished.bind(index))
	_update_buttons()


# --- Pieces ---------------------------------------------------------------------

func _row_splits() -> Array[int]:
	var splits: Array[int] = []
	for value: Variant in get_setting_array("row_splits", [1, 2, 2, 2]):
		if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
			splits.append(clampi(int(value), 1, 3))
	if splits.size() != ROW_CUTS.size() + 1:
		push_error("VaseReconstructionMiniGame '%s': \"row_splits\" needs %d numbers from 1 to 3." % [minigame_id, ROW_CUTS.size() + 1])
		splits = [1, 2, 2, 2]
	return splits


## Which shard the picture pixel (x, y) belongs to.
func _cell_at(x: int, y: int, splits: Array[int], first_cell: Array[int]) -> int:
	var img_size := _picture.get_size()
	var fx := (float(x) + 0.5) / float(img_size.x)
	var fy := (float(y) + 0.5) / float(img_size.y)
	var row := 0
	while row < ROW_CUTS.size() and fy >= ROW_CUTS[row] + _zigzag(fx, row * 5):
		row += 1
	var parts := splits[row]
	var column := 0
	while column < parts - 1:
		var cut := float(column + 1) / float(parts) + ROW_SHIFTS[row] + _zigzag(fy, row * 3 + column * 7 + 2)
		if fx < cut:
			break
		column += 1
	return first_cell[row] + column


## A jagged offset (a fraction) along a cut line at [param along] (0-1).
func _zigzag(along: float, phase: int) -> float:
	var wave_pos := along / ZIGZAG_STEP + float(phase)
	var a := floori(wave_pos)
	var t := wave_pos - float(a)
	var first: float = ZIGZAG[posmod(a, ZIGZAG.size())]
	var second: float = ZIGZAG[posmod(a + 1, ZIGZAG.size())]
	return lerpf(first, second, t)


func _cut_pieces(splits: Array[int]) -> void:
	_pieces.clear()
	_order.clear()
	var first_cell: Array[int] = []
	var total := 0
	for parts: int in splits:
		first_cell.append(total)
		total += parts
	var img_size := _picture.get_size()
	var cells := PackedInt32Array()
	cells.resize(img_size.x * img_size.y)
	var bounds: Array[Rect2i] = []
	bounds.resize(total)
	var used: Array[bool] = []
	used.resize(total)
	for y in img_size.y:
		for x in img_size.x:
			var cell := _cell_at(x, y, splits, first_cell)
			cells[y * img_size.x + x] = cell
			if _picture.get_pixel(x, y).a < 0.5:
				continue
			if used[cell]:
				bounds[cell] = bounds[cell].expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
			else:
				bounds[cell] = Rect2i(x, y, 1, 1)
				used[cell] = true
	for cell in total:
		if not used[cell]:
			continue  # a band with no pot in it (very unusual art)
		var rect := bounds[cell]
		var image := Image.create(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8)
		image.fill(Color(0, 0, 0, 0))
		for y in rect.size.y:
			for x in rect.size.x:
				var px := rect.position.x + x
				var py := rect.position.y + y
				var color := _picture.get_pixel(px, py)
				if color.a < 0.5 or cells[py * img_size.x + px] != cell:
					continue
				if _is_break_edge(px, py, cell, cells, img_size):
					color = color.lerp(C_BREAK, 0.65)
				image.set_pixel(x, y, color)
		var images: Array[Image] = [image]
		for turn in 3:
			var turned := images[turn].duplicate() as Image
			turned.rotate_90(CLOCKWISE)
			images.append(turned)
		var textures: Array[ImageTexture] = []
		for each: Image in images:
			textures.append(ImageTexture.create_from_image(each))
		var index := _pieces.size()
		_pieces.append({
			"index": index,
			"textures": textures,
			"images": images,
			"target": _picture_origin + rect.position,
			"pos": Vector2(_picture_origin + rect.position),
			"rot": 0,
			"placed": false,
			"floating": false,
		})
		_order.append(index)


## True if pixel (x, y) of [param cell] touches another shard (a break edge).
func _is_break_edge(x: int, y: int, cell: int, cells: PackedInt32Array, img_size: Vector2i) -> bool:
	for offset: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx := x + offset.x
		var ny := y + offset.y
		if nx < 0 or ny < 0 or nx >= img_size.x or ny >= img_size.y:
			continue
		if cells[ny * img_size.x + nx] != cell and _picture.get_pixel(nx, ny).a >= 0.5:
			return true
	return false


## Scatters the shards over the tray in a loose pile (the same pile every time).
func _scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SCATTER_SEED
	var shuffled := _order.duplicate()
	for i in range(shuffled.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: int = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = swap
	var rows := ceili(float(shuffled.size()) / 2.0)
	var row_height := float(TRAY_RECT.size.y) / float(maxi(rows, 1))
	for slot in shuffled.size():
		var index: int = shuffled[slot]
		var piece := _pieces[index]
		piece["rot"] = rng.randi_range(1, 3) if _rotation_on else 0
		var piece_size := (piece["textures"][piece["rot"]] as Texture2D).get_size()
		var column := slot % 2
		var row := floori(float(slot) / 2.0)
		var center := Vector2(
			TRAY_RECT.position.x + TRAY_RECT.size.x * (0.27 + 0.46 * column) + rng.randf_range(-6.0, 6.0),
			TRAY_RECT.position.y + row_height * (row + 0.5) + rng.randf_range(-4.0, 4.0)
		)
		piece["pos"] = _clamp_to_rect((center - piece_size * 0.5).round(), piece_size, Rect2(TRAY_RECT))
	_order = shuffled


func _restore(progress: Dictionary) -> void:
	_rotation_on = bool(progress.get("rotation_on", _rotation_on))
	var positions: Dictionary = progress.get("positions", {})
	var rotations: Dictionary = progress.get("rotations", {})
	var placed: Array = progress.get("placed", [])
	for piece: Dictionary in _pieces:
		var index: int = piece["index"]
		piece["rot"] = posmod(int(rotations.get(index, 0)), 4)
		if positions.has(index):
			piece["pos"] = Vector2(positions[index])
		if placed.has(index):
			piece["placed"] = true
			piece["rot"] = 0
			piece["pos"] = Vector2(piece["target"])
	var order: Array = progress.get("order", [])
	if order.size() == _order.size():
		_order.clear()
		for index: Variant in order:
			_order.append(int(index))


func _hit(index: int, point: Vector2, slack: int) -> bool:
	var piece := _pieces[index]
	var image: Image = piece["images"][piece["rot"]]
	var local := (point - (piece["pos"] as Vector2)).floor()
	var rect := Rect2(Vector2.ZERO, image.get_size()).grow(slack)
	if not rect.has_point(local):
		return false
	for dy in range(-slack, slack + 1):
		for dx in range(-slack, slack + 1):
			var x := int(local.x) + dx
			var y := int(local.y) + dy
			if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height() and image.get_pixel(x, y).a >= 0.5:
				return true
	return false


## Where the shard is drawn: its position, pulled gently towards its spot while
## it is dragged nearby (whole pixels).
func _draw_position(index: int) -> Vector2:
	var piece := _pieces[index]
	var pos: Vector2 = piece["pos"]
	if index == _dragging and piece["rot"] == 0:
		var target := Vector2(piece["target"])
		var distance := pos.distance_to(target)
		if distance < _magnet_radius:
			var pull := 0.45 * (1.0 - distance / _magnet_radius)
			pos = pos.lerp(target, pull)
	return pos.round()


func _piece_center(index: int) -> Vector2:
	var piece := _pieces[index]
	return (piece["pos"] as Vector2) + (piece["textures"][piece["rot"]] as Texture2D).get_size() * 0.5


func _try_snap(index: int) -> bool:
	var piece := _pieces[index]
	if piece["rot"] != 0:
		return false
	if _draw_position(index).distance_to(Vector2(piece["target"])) > _snap_tolerance:
		return false
	_place(index, true)
	_after_place()
	return true


func _place(index: int, celebrate: bool) -> void:
	var piece := _pieces[index]
	piece["placed"] = true
	piece["floating"] = false
	piece["rot"] = 0
	piece["pos"] = Vector2(piece["target"])
	_order.erase(index)
	_order.push_front(index)  # placed shards draw underneath the loose ones
	if celebrate:
		AudioManager.play_ui(AudioManager.SOUND_CLAY_CLINK)
		SparkleBurst.spawn(_play, _piece_center(index), SparkleBurst.GOLD, 10, 16.0)
	print("[MiniGame] Shard %d placed (%d of %d)." % [index, get_placed_count(), _pieces.size()])


func _after_place() -> void:
	_update_buttons()
	_play.queue_redraw()
	if get_placed_count() >= _pieces.size():
		_complete()
	elif not _remarks.is_playing() and not _helping:
		_remarks.play_beat(next_beat("snap"))


func _complete() -> void:
	if is_solved():
		return
	_dragging = -1
	_mark_solved()
	AudioManager.play_ui(AudioManager.SOUND_AHA)
	var center := Vector2(_picture_origin) + Vector2(_picture.get_size()) * 0.5
	for offset: Vector2 in [Vector2(0, -50), Vector2(-30, 0), Vector2(30, 10), Vector2(0, 50), Vector2.ZERO]:
		SparkleBurst.spawn(_play, center + offset, SparkleBurst.GOLD, 12, 22.0)
	_remarks.play_beat(next_beat("complete"))
	_update_buttons()


## The shard Melo helps with: the loose one nearest its spot.
func _pick_help_piece() -> int:
	var best := -1
	var best_distance := INF
	for piece: Dictionary in _pieces:
		if piece["placed"] or piece["floating"]:
			continue
		var distance := (piece["pos"] as Vector2).distance_to(Vector2(piece["target"]))
		if distance < best_distance:
			best_distance = distance
			best = piece["index"]
	return best


func _float_step(progress: float, index: int, start: Vector2, target: Vector2) -> void:
	var lift := sin(progress * PI) * FLOAT_ARC
	_pieces[index]["pos"] = (start.lerp(target, progress) - Vector2(0.0, lift)).round()
	_play.queue_redraw()


func _on_float_finished(index: int) -> void:
	_helping = false
	_place(index, true)
	_after_place()


func _bring_to_top(index: int) -> void:
	_order.erase(index)
	_order.append(index)


func _clamp_to_play(pos: Vector2, piece_size: Vector2) -> Vector2:
	return _clamp_to_rect(pos, piece_size, Rect2(Vector2.ZERO, Vector2(PLAY_SIZE)))


func _clamp_to_rect(pos: Vector2, piece_size: Vector2, rect: Rect2) -> Vector2:
	return Vector2(
		clampf(pos.x, rect.position.x, maxf(rect.position.x, rect.end.x - piece_size.x)),
		clampf(pos.y, rect.position.y, maxf(rect.position.y, rect.end.y - piece_size.y))
	).round()


func _is_mouse_in_play() -> bool:
	return Rect2(Vector2.ZERO, _play.size).has_point(_play.get_local_mouse_position())


func _update_buttons() -> void:
	var placed := get_placed_count()
	if is_solved():
		_progress_label.text = MiniGame.ui_text("all_done")
	else:
		_progress_label.text = MiniGame.ui_text("progress").format({"placed": placed, "total": _pieces.size()})
	_rotate_button.text = MiniGame.ui_text("rotate_on" if _rotation_on else "rotate_off")
	_help_button.disabled = is_solved() or _helping
	_rotate_button.disabled = is_solved()
	_leave_button.visible = not is_solved()
	_continue_button.visible = is_solved()


# --- Drawing --------------------------------------------------------------------

func _draw_play_area() -> void:
	if _ghost_texture == null:
		return  # not started yet
	_play.draw_texture(_ghost_texture, Vector2(_picture_origin))
	for index: int in _order:
		if index == _dragging:
			continue
		_draw_piece(index, false)
	if _dragging >= 0:
		_draw_piece(_dragging, true)


func _draw_piece(index: int, lifted: bool) -> void:
	var piece := _pieces[index]
	var texture: Texture2D = piece["textures"][piece["rot"]]
	var pos := _draw_position(index)
	if lifted or piece["floating"]:
		_play.draw_texture(texture, pos + Vector2(2, 3), C_SHADOW)
		pos += Vector2(0, -1)
	_play.draw_texture(texture, pos)


## The faint outline the shards go onto: a soft fill, a dotted rim and faint
## lines where the pieces meet (to help young detectives).
func _make_ghost(picture: Image) -> Image:
	var img_size := picture.get_size()
	var ghost := Image.create(img_size.x, img_size.y, false, Image.FORMAT_RGBA8)
	ghost.fill(Color(0, 0, 0, 0))
	var splits := _splits
	var first_cell: Array[int] = []
	var total := 0
	for parts: int in splits:
		first_cell.append(total)
		total += parts
	for y in img_size.y:
		for x in img_size.x:
			if picture.get_pixel(x, y).a < 0.5:
				continue
			var edge := false
			var seam := false
			var cell := _cell_at(x, y, splits, first_cell)
			for offset: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := x + offset.x
				var ny := y + offset.y
				if nx < 0 or ny < 0 or nx >= img_size.x or ny >= img_size.y or picture.get_pixel(nx, ny).a < 0.5:
					edge = true
				elif offset.x + offset.y > 0 and _cell_at(nx, ny, splits, first_cell) != cell:
					seam = true
			if edge:
				if (x + y) % 2 == 0:
					ghost.set_pixel(x, y, C_GHOST_EDGE)
			elif seam:
				ghost.set_pixel(x, y, C_SLOT_LINE)
			else:
				ghost.set_pixel(x, y, C_GHOST)
	return ghost


# --- The picture ------------------------------------------------------------------

## The mini-game's picture: its art file if there is one (still requested through
## AssetLoader either way, so a missing file is listed), else the built-in amphora.
func _load_picture() -> Image:
	var path := String(definition.get("image_path", ""))
	var has_art := AssetLoader.has_texture(path)
	var texture := AssetLoader.load_texture(path, BUILTIN_SIZE)
	if has_art:
		var image := texture.get_image()
		if image != null and not image.is_empty():
			image.decompress()
			image.convert(Image.FORMAT_RGBA8)
			if image.get_width() <= MAX_PICTURE.x and image.get_height() <= MAX_PICTURE.y:
				return image
			push_error("VaseReconstructionMiniGame: '%s' is larger than %dx%d; using the built-in picture." % [path, MAX_PICTURE.x, MAX_PICTURE.y])
	return _make_builtin_amphora()


## The stand-in picture: a pale-clay amphora with handles, a black-glaze band
## with a tiny golden apple, "kallisti" in Greek letters under it, and rays
## round the foot. Lit from the upper left. With the setting "motif": "chicken"
## (Stage 7) the belly shows a lopsided painted chicken instead of the apple and
## the letters.
func _make_builtin_amphora() -> Image:
	var img_size := BUILTIN_SIZE
	var image := Image.create(img_size.x, img_size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var cx := float(img_size.x) / 2.0
	for y in img_size.y:
		var r := _profile_half_width(float(y))
		for x in img_size.x:
			var nx := (float(x) + 0.5 - cx) / r
			if absf(nx) > 1.0:
				continue
			image.set_pixel(x, y, _shade(nx, x, y, C_LIGHT, C_BODY, C_SHADE, C_DARK))
	# Handles: from the neck out and down to the shoulder.
	for side: int in [-1, 1]:
		var outer := int(cx) + side * 31
		for y in range(12, 42):
			for t in 3:
				_handle_pixel(image, outer + side * t - (1 if side > 0 else 0), y, side)
		for x_step in range(10, 33):
			for y in range(12, 15):
				_handle_pixel(image, int(cx) + side * x_step - (1 if side > 0 else 0), y, side)
		for x_step in range(24, 33):
			for y in range(39, 42):
				_handle_pixel(image, int(cx) + side * x_step - (1 if side > 0 else 0), y, side)
	# Black glaze: the lip, the shoulder band, a belly stripe, the foot.
	_glaze_rows(image, 0, 3)
	_glaze_rows(image, 40, 58)
	_glaze_rows(image, 92, 93)
	_glaze_rows(image, 140, 149)
	# Cream dots along the band's edges.
	for x in img_size.x:
		if x % 3 == 0:
			for y: int in [42, 56]:
				if image.get_pixel(x, y).a > 0.5 and _glazed(image.get_pixel(x, y)):
					image.set_pixel(x, y, C_CREAM)
	if String((definition.get("settings", {}) as Dictionary).get("motif", "apple")) == "chicken":
		_paint_chicken(image, int(cx) - 11, 62)
		_paint_rays(image, cx)
		_outline(image)
		return image
	# Eris's tiny golden apple in the middle of the band.
	var apple_palette := {"y": C_GOLD, "d": C_GOLD_DARK, "w": C_GOLD_SHINE, "l": C_LEAF}
	for row in _APPLE.size():
		var line: String = _APPLE[row]
		for column in line.length():
			if apple_palette.has(line[column]):
				image.set_pixel(int(cx) - 3 + column, 46 + row, apple_palette[line[column]])
	# "kallisti" painted under the band.
	var left := int(cx) - 18
	for letter: Array in _LETTERS:
		for row in letter.size():
			var line: String = letter[row]
			for column in line.length():
				if line[column] == "#":
					image.set_pixel(left + column, 61 + row, C_GLAZE)
		left += 4
	_paint_rays(image, cx)
	_outline(image)
	return image


## Rays round the lower body of the built-in amphora.
func _paint_rays(image: Image, cx: float) -> void:
	for ray in 10:
		var base_x := int(cx) - 22 + ray * 5
		for y in range(104, 120):
			var half := floori(float(y - 104) / 6.0)
			for x in range(base_x - half, base_x + half + 1):
				if x >= 0 and x < image.get_width() and image.get_pixel(x, y).a > 0.5:
					image.set_pixel(x, y, C_GLAZE)


## The decoy's lopsided chicken (Stage 7), top-left corner at [param left], [param top].
func _paint_chicken(image: Image, left: int, top: int) -> void:
	var palette := {"g": C_GLAZE, "c": C_CREAM, "r": C_COMB, "y": C_GOLD}
	for row in _CHICKEN.size():
		var line: String = _CHICKEN[row]
		for column in line.length():
			var x := left + column
			var y := top + row
			if palette.has(line[column]) and x >= 0 and x < image.get_width() and y < image.get_height():
				if image.get_pixel(x, y).a > 0.5:
					image.set_pixel(x, y, palette[line[column]])


func _profile_half_width(y: float) -> float:
	for i in range(1, _PROFILE.size()):
		var a: Array = _PROFILE[i - 1]
		var b: Array = _PROFILE[i]
		if y <= float(b[0]):
			var t := clampf((y - float(a[0])) / maxf(float(b[0]) - float(a[0]), 1.0), 0.0, 1.0)
			return lerpf(float(a[1]), float(b[1]), smoothstep(0.0, 1.0, t))
	return float(_PROFILE[_PROFILE.size() - 1][1])


## Clay colour at [param nx] (-1 left edge .. 1 right edge), dithered where
## the light changes.
func _shade(nx: float, x: int, y: int, light: Color, body: Color, shade: Color, dark: Color) -> Color:
	var checker := (x + y) % 2 == 0
	if nx < -0.62 or (nx < -0.54 and checker):
		return light
	if nx > 0.84 or (nx > 0.78 and checker):
		return dark
	if nx > 0.52 or (nx > 0.46 and checker):
		return shade
	return body


func _handle_pixel(image: Image, x: int, y: int, side: int) -> void:
	if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
		return
	image.set_pixel(x, y, C_LIGHT if side < 0 else C_SHADE)


func _glaze_rows(image: Image, from_y: int, to_y: int) -> void:
	var cx := float(image.get_width()) / 2.0
	for y in range(from_y, to_y + 1):
		var r := _profile_half_width(float(y))
		for x in image.get_width():
			if image.get_pixel(x, y).a < 0.5:
				continue
			var nx := (float(x) + 0.5 - cx) / r
			if absf(nx) > 1.0:
				continue  # the handles stay clay-coloured
			image.set_pixel(x, y, C_GLAZE_LIGHT if nx < -0.6 else C_GLAZE)


func _glazed(color: Color) -> bool:
	return color.is_equal_approx(C_GLAZE) or color.is_equal_approx(C_GLAZE_LIGHT)


## A 1 px dark outline round the whole pot (and inside the handles).
func _outline(image: Image) -> void:
	var img_size := image.get_size()
	var edges: Array[Vector2i] = []
	for y in img_size.y:
		for x in img_size.x:
			if image.get_pixel(x, y).a < 0.5:
				continue
			for offset: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := x + offset.x
				var ny := y + offset.y
				if nx < 0 or ny < 0 or nx >= img_size.x or ny >= img_size.y or image.get_pixel(nx, ny).a < 0.5:
					edges.append(Vector2i(x, y))
					break
	for point: Vector2i in edges:
		image.set_pixelv(point, C_OUTLINE)


# --- Input ----------------------------------------------------------------------

func _on_play_gui_input(event: InputEvent) -> void:
	if is_solved():
		var click_done := event as InputEventMouseButton
		if click_done != null and click_done.pressed and click_done.button_index == MOUSE_BUTTON_LEFT:
			_remarks.skip_line()
		return
	var button := event as InputEventMouseButton
	if button != null:
		_play.accept_event()
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			var index := piece_at(button.position)
			if index < 0:
				_remarks.skip_line()
				return
			_dragging = index
			_drag_offset = button.position - (_pieces[index]["pos"] as Vector2)
			_bring_to_top(index)
			AudioManager.play_ui(AudioManager.SOUND_PIECE_LIFT)
			_play.queue_redraw()
		elif button.button_index == MOUSE_BUTTON_LEFT and not button.pressed and _dragging >= 0:
			var index := _dragging
			_dragging = -1
			if not _try_snap(index):
				var piece := _pieces[index]
				piece["pos"] = _clamp_to_play(piece["pos"], (piece["textures"][piece["rot"]] as Texture2D).get_size())
			_play.queue_redraw()
		elif button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
			rotate_piece(_dragging if _dragging >= 0 else piece_at(button.position))
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging >= 0:
		_pieces[_dragging]["pos"] = (motion.position - _drag_offset).round()
		_play.queue_redraw()


func _on_leave_pressed() -> void:
	if _dragging >= 0:
		_dragging = -1
	_request_leave()


func _on_continue_pressed() -> void:
	if is_solved():
		_request_continue()
