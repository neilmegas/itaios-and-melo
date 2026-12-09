class_name OlympianSymbolsMiniGame
extends MiniGame
## Chapter 4's mini-game: Athena's golden Olympian Crest Lock. Eight Olympians
## sit around a round golden crest, each with an empty socket and a name plaque
## (Chapter 4: Zeus, Hera, Athena, Hermes, Apollo, Hephaestus, Aphrodite and
## Poseidon). Their eight symbols wait on a parchment tray on the right. The
## player gives every god the symbol that belongs to them. Ages 8-12, so it is
## gentle:
## - Pointing at a god shows what they look after ("The sea, earthquakes and
##   horses"); pointing at a symbol names it. Those are the clues.
## - Drag a symbol onto a socket, or click it to pick it up and click a socket
##   to place it. A right click (or clicking anywhere else) puts it back.
## - A right match locks with a golden bell (each match a step higher up the
##   scale) and sparkles. A wrong one gives a soft "not quite", the socket
##   shakes a little, and the symbol simply goes back to the tray: no penalty.
## - "Ask Melo for Help" flies one symbol to its god and locks it (the record's
##   help_order first), so nobody can ever get stuck.
## - When all eight are matched, the crest shines and the puzzle is solved.
##
## Settings (data/chN/minigames.json):
## - olympians: clockwise from the top, each {"id", "name", "domain", "symbol",
##   "symbol_name"}. "symbol" picks the picture drawn here (thunderbolt,
##   peacock_feather, owl, winged_sandal, lyre, hammer, dove, trident);
## - tray_order: the Olympian IDs, in the order their symbols lie on the tray;
## - help_order: the Olympian IDs Melo helps with first.
## Lines: intro, resume, snap, wrong, help, complete.
##
## Everything is drawn in code (16x16 pixel pictures, shown at 1x or 2x, never
## at an in-between size, CLAUDE.md section 3), so the puzzle needs no art.
## Player-facing text comes from the record and data/ui/minigames.json.

const PLAY_SIZE := Vector2i(464, 198)
const MAX_OLYMPIANS := 8
## The crest (PlayArea coordinates): a golden disk with a rim, the sockets on a
## ring inside it, the name plaques outside it, and an olive wreath in the middle.
const CREST_CENTER := Vector2i(118, 99)
const RIM_OUTER := 78
const RIM_INNER := 72
const ENGRAVED_RING := 34
const SOCKET_RING := 52
const SOCKET_RADIUS := 13
const PLAQUE_RING := 92
const PLAQUE_HEIGHT := 11
## The parchment tray with the symbols, and the box that explains what is pointed at.
const TRAY_RECT := Rect2i(236, 4, 222, 190)
const TRAY_FIRST_SLOT := Vector2i(269, 34)
const TRAY_SLOT_STEP := Vector2i(54, 50)
const TRAY_COLUMNS := 4
const TRAY_SLOT_RADIUS := 19
const INFO_RECT := Rect2i(244, 126, 206, 60)
const ICON_SIZE := 16
## The painted medallions (Stage 12): art/backgrounds/mg_ch4_olympian_symbols.png
## holds one per symbol in this order, 32x32 on the top row (the tray, the hand)
## and 16x16 below (the sockets). Symbols without one are drawn in code.
const ART_ORDER: Array[String] = ["thunderbolt", "peacock_feather", "owl", "winged_sandal", "lyre", "hammer", "dove", "trident"]
const ART_BIG := 32
const ART_SMALL := 16
const DRAG_DISTANCE := 4.0
const FLIGHT_SECONDS := 0.55
const SHAKE_SECONDS := 0.35
const GLOW_STEPS_PER_SECOND := 6.0
const ACTION_ADVANCE := &"advance_dialogue"
const ACTION_LEAVE := &"pause_menu"
const FONT_SIZE := 8
const TITLE_FONT_SIZE := 11
const AHA_DELAY := 0.5

## Colours: a golden crest on the clouds of Olympus.
const C_SKY := Color("8fc4ee")
const C_SKY_LIGHT := Color("b8dcf6")
const C_CLOUD := Color("fff8ec")
const C_CLOUD_SHADE := Color("dfe8f4")
const C_GOLD := Color("ffd45e")
const C_GOLD_LIGHT := Color("fff1b0")
const C_GOLD_MID := Color("e9b84a")
const C_GOLD_DARK := Color("b9832a")
const C_GOLD_SHADOW := Color("7a5216")
const C_SOCKET := Color("4a3214")
const C_SOCKET_DEEP := Color("2e1e0a")
const C_PLAQUE := Color("3a2614")
const C_PLAQUE_EDGE := Color("c98f2a")
const C_TEXT := Color("f1e2b8")
const C_TEXT_MATCHED := Color("ffd45e")
const C_TEXT_HOVER := Color("ffffff")
const C_PARCHMENT := Color("f1e2b8")
const C_PARCHMENT_DARK := Color("d9c38e")
const C_PARCHMENT_EDGE := Color("b89a5c")
const C_INK := Color("3a2614")
const C_SLOT := Color("e2cc98")
const C_SLOT_EDGE := Color("b89a5c")
const C_HOVER := Color("fff6c8")

## The pictures: 16 rows of 16 palette letters each ("." is see-through).
const PALETTE := {
	"K": Color("2a1a0e"), "Y": Color("ffd45e"), "y": Color("c98f2a"), "W": Color("fff8e8"),
	"w": Color("c8c8d8"), "S": Color("aab2c2"), "s": Color("6a7282"), "B": Color("3a7bd5"),
	"b": Color("1b3f8a"), "T": Color("2fb3a6"), "G": Color("6fbf4a"), "g": Color("2e7d32"),
	"N": Color("8a5a2b"), "n": Color("5a3a1a"), "O": Color("f08a24"), "E": Color("ffe066"),
	"R": Color("f2a0b4"),
}
const PICTURES := {
	"thunderbolt": [
		"..........KKKK..",
		".........KYYYK..",
		"........KYYYK...",
		".......KYYYK....",
		"......KYYYK.....",
		".....KYYYKKKKK..",
		"....KYYYYYYYYK..",
		"....KKKKKYYYK...",
		"........KYYK....",
		".......KYYK.....",
		"......KYyK......",
		".....KYyK.......",
		"....KYyK........",
		"...KyK..........",
		"..KK............",
		"................",
	],
	"peacock_feather": [
		".....KKKKK......",
		"....KGGGGGK.....",
		"...KGTTTTTGK....",
		"..KGTBBBBBTGK...",
		"..KGTBbbbBTGK...",
		"..KGTBbbbBTGK...",
		"..KGTBBBBBTGK...",
		"...KGTTTTTGK....",
		"....KGGNGGK.....",
		".....KgNgK......",
		"......gNg.......",
		".....g.N.g......",
		"......N.........",
		".....N..........",
		"....N...........",
		"...N............",
	],
	"owl": [
		"..KK........KK..",
		"..KNK......KNK..",
		"..KNNKKKKKKNNK..",
		"..KNNNNNNNNNNK..",
		".KNEEENNNNEEENK.",
		".KNEKENNNNEKENK.",
		".KNEEENOONEEENK.",
		".KNNNNNOONNNNNK.",
		".KNnNnNNNNnNnNK.",
		".KNNnNNNNNNnNNK.",
		".KNnNnNNNNnNnNK.",
		"..KNNNNNNNNNNK..",
		"...KNNNNNNNNK...",
		"....KKOKKOKK....",
		"................",
		"................",
	],
	"winged_sandal": [
		"................",
		".KK.............",
		"KWWK............",
		"KWWWK...........",
		".KWWWK..........",
		"KWWWWWK.........",
		".KWWwWWK........",
		"..KWwWWWK.......",
		"...KWWWNNK......",
		"....KKNNNNK.....",
		"....KNnNNNNK....",
		"...KNNNNNNNNK...",
		"..KNNNNNNNNNNK..",
		"..KyyyyyyyyyyyK.",
		"..KKKKKKKKKKKKK.",
		"................",
	],
	"lyre": [
		".KK..........KK.",
		"KYYK........KYYK",
		"KYKKKKKKKKKKKKYK",
		"KYYYYYYYYYYYYYYK",
		".KYK.W.W.W.WKYK.",
		".KYK.W.W.W.WKYK.",
		"..KYKW.W.W.KYK..",
		"..KYKW.W.W.KYK..",
		"...KYKW.W.KYK...",
		"...KYKW.W.KYK...",
		"....KYKKKKYK....",
		"....KYYYYYYK....",
		".....KyyyyK.....",
		".....KKKKKK.....",
		"................",
		"................",
	],
	"hammer": [
		"...........O.O..",
		"..KKKKKKKK..O...",
		".KSSSSSSSSK..O..",
		".KSWWWWSSSSK....",
		".KSSSSSSSSSK....",
		".KssssssssssK...",
		"..KKKKNNKKKK....",
		"......KNNK......",
		"......KNNK......",
		"......KNNK......",
		"......KNNK......",
		"......KNNK......",
		"......KnnK......",
		"......KNNK......",
		"......KKKK......",
		"................",
	],
	"dove": [
		"................",
		"...KK...........",
		"..KWWK..........",
		"..KWWWK.........",
		"...KWWWK........",
		"....KWWWK..KKK..",
		".....KWWWKKWWWK.",
		"..KK..KWWWWWKWK.",
		".KWWKKWWWWWWWWOO",
		"KWWWWWWWWWWWWKK.",
		".KKwWWWWWWWWK...",
		"...KwwWWWWwK....",
		"....KKwwwwK.....",
		"......KKKK......",
		"................",
		"................",
	],
	"trident": [
		".K.....K.....K..",
		"KSK...KSK...KSK.",
		"KSK...KSK...KSK.",
		"KSK...KSK...KSK.",
		"KSSK..KSK..KSSK.",
		".KSSKKKSKKKSSK..",
		"..KSSSSSSSSSK...",
		"...KKKKSKKKK....",
		"......KTK.......",
		"......KTK.......",
		"......KTK.......",
		"......KTK.......",
		"......KTK.......",
		"......KTK.......",
		"......KbK.......",
		".......K........",
	],
	"olive_wreath": [
		"................",
		".....gg..gg.....",
		"....gGg..gGg....",
		"...gGg....gGg...",
		"..gGg......gGg..",
		"..gG........Gg..",
		".gGg........gGg.",
		".gG..........Gg.",
		".gG..........Gg.",
		".gGg........gGg.",
		"..gG........Gg..",
		"..gGg......gGg..",
		"...gGg....gGg...",
		"....gGgYYgGg....",
		".....ggYYgg.....",
		"................",
	],
}
const FALLBACK_PICTURE := "olive_wreath"

## Per Olympian (crest order, clockwise from the top): {id, name, domain,
## symbol, symbol_name}.
var _olympians: Array[Dictionary] = []
var _placed: Array[bool] = []
## Which Olympian's symbol lies in each tray slot (indices into _olympians).
var _tray: Array[int] = []
var _help_order: Array[int] = []
var _held: int = -1
var _drag_from: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _hover_socket: int = -1
var _hover_token: int = -1
## Melo's helping flight: the symbol flying, where from, and how far along (0-1).
var _flight: int = -1
var _flight_from: Vector2 = Vector2.ZERO
var _flight_time: float = 0.0
var _shake_socket: int = -1
var _shake_time: float = 0.0
var _time: float = 0.0
var _glow: int = 0
var _aha_timer: float = -1.0
var _started: bool = false
var _background: ImageTexture
var _pictures: Dictionary = {}  # picture ID -> ImageTexture
var _art_pictures: Dictionary = {}  # "<picture ID>@<zoom>" -> AtlasTexture (Stage 12)
var _plaques: Array[Label] = []
var _plaque_rects: Array[Rect2i] = []
var _info_title: Label
var _info_text: Label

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
	_play.mouse_exited.connect(_on_play_mouse_exited)
	_build_pictures()
	_begin_if_run_alone()


func _process(delta: float) -> void:
	if not _started:
		return
	_time += delta
	var redraw := _held >= 0
	var glow := floori(_time * GLOW_STEPS_PER_SECOND)
	if glow != _glow:
		_glow = glow
		redraw = true
	if _flight >= 0:
		_flight_time += delta / FLIGHT_SECONDS
		redraw = true
		if _flight_time >= 1.0:
			var landed := _flight
			_flight = -1
			_lock(landed, true)
	if _shake_socket >= 0:
		_shake_time -= delta
		redraw = true
		if _shake_time <= 0.0:
			_shake_socket = -1
	if _aha_timer >= 0.0:
		_aha_timer -= delta
		if _aha_timer < 0.0:
			AudioManager.play_ui(AudioManager.SOUND_AHA)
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


# --- MiniGame -------------------------------------------------------------------

func _begin(progress: Dictionary) -> void:
	_title.text = TextFormat.to_plain(String(definition.get("title", "")))
	_instructions.text = TextFormat.to_plain(String(definition.get("instructions", "")))
	_read_settings()
	if not progress.is_empty():
		_restore(progress)
	_load_art_pictures()
	_build_background()
	_build_labels()
	_started = true
	_update_buttons()
	_update_info()
	_play.queue_redraw()
	if progress.is_empty():
		_remarks.play_beat(next_beat("intro"))
	else:
		_remarks.play_beat(next_beat("resume"))
	if get_matched_count() == _olympians.size():
		_complete()


func get_progress() -> Dictionary:
	var placed: Array[String] = []
	for index in _olympians.size():
		if _placed[index]:
			placed.append(String(_olympians[index]["id"]))
	return {"placed": placed}


func get_cursor_verb() -> StringName:
	if is_solved() or not _is_mouse_in_play():
		return SmartCursor.VERB_DEFAULT
	if _held >= 0:
		return SmartCursor.VERB_USE if _hover_socket >= 0 and not _placed[_hover_socket] else SmartCursor.VERB_DEFAULT
	if _hover_token >= 0:
		return SmartCursor.VERB_PICK_UP
	return SmartCursor.VERB_DEFAULT


func get_hover_label() -> String:
	if is_solved() or not _is_mouse_in_play():
		return ""
	if _held >= 0:
		if _hover_socket >= 0 and not _placed[_hover_socket]:
			return MiniGame.ui_text("crest_place").format({
				"item": String(_olympians[_held]["symbol_name"]), "name": String(_olympians[_hover_socket]["name"]),
			})
		return ""
	if _hover_token >= 0:
		return MiniGame.ui_text("crest_pick").format({"name": String(_olympians[_hover_token]["symbol_name"])})
	if _hover_socket >= 0:
		return String(_olympians[_hover_socket]["name"])
	return ""


func solve_instantly() -> void:
	if is_solved():
		return
	_held = -1
	_flight = -1
	for index in _olympians.size():
		_placed[index] = true
	_update_buttons()
	_play.queue_redraw()
	_complete()


# --- Public API -----------------------------------------------------------------

## How many Olympians sit around the crest.
func get_olympian_count() -> int:
	return _olympians.size()


## The Olympian ID at crest position [param index] (clockwise from the top).
func get_olympian_id(index: int) -> String:
	return String(_olympians[index]["id"]) if index >= 0 and index < _olympians.size() else ""


## The crest position of the Olympian [param olympian_id], or -1.
func find_olympian(olympian_id: String) -> int:
	for index in _olympians.size():
		if String(_olympians[index]["id"]) == olympian_id:
			return index
	return -1


## True once the Olympian at [param index] has their symbol.
func is_matched(index: int) -> bool:
	return index >= 0 and index < _placed.size() and _placed[index]


## How many Olympians have their symbol.
func get_matched_count() -> int:
	var count := 0
	for placed: bool in _placed:
		if placed:
			count += 1
	return count


## The Olympian whose symbol is held on the cursor (-1 for none).
func get_held() -> int:
	return _held


## The centre of the socket of the Olympian at [param index] (PlayArea coordinates).
func get_socket_point(index: int) -> Vector2:
	return Vector2(_socket_center(index)) + Vector2(0.5, 0.5)


## The centre of the tray slot holding the symbol of the Olympian at
## [param index] (PlayArea coordinates). Tests click here.
func get_token_point(index: int) -> Vector2:
	var slot := _tray.find(index)
	return Vector2(_slot_center(slot)) + Vector2(0.5, 0.5) if slot >= 0 else Vector2(-1, -1)


## The PlayArea node (tests and the debug console use its coordinates).
func get_play_area() -> Control:
	return _play


## Picks up the symbol of the Olympian at [param index] from the tray.
func pick_up(index: int) -> void:
	if is_solved() or index < 0 or index >= _olympians.size() or _placed[index] or index == _flight:
		return
	_held = index
	AudioManager.play_ui(AudioManager.SOUND_PIECE_LIFT)
	_update_info()
	_play.queue_redraw()


## Puts the held symbol back on the tray.
func put_back() -> void:
	if _held < 0:
		return
	_held = -1
	_dragging = false
	_update_info()
	_play.queue_redraw()


## Gives the held symbol to the Olympian at [param index]: it locks if it is
## theirs; otherwise it goes back to the tray with a gentle "not quite".
func place_held(index: int) -> void:
	if is_solved() or _held < 0 or index < 0 or index >= _olympians.size() or _placed[index]:
		return
	var symbol := _held
	_held = -1
	_dragging = false
	if symbol == index:
		_lock(index, false)
	else:
		AudioManager.play_ui(AudioManager.SOUND_WRONG_CLUE)
		_shake_socket = index
		_shake_time = SHAKE_SECONDS
		_remarks.play_beat(next_beat("wrong"))
	_update_info()
	_play.queue_redraw()


## Melo flies the next symbol (help_order first) to its Olympian and locks it.
func ask_melo_for_help() -> void:
	if is_solved() or _flight >= 0:
		return
	var index := _pick_help()
	if index < 0:
		return
	if _held == index:
		_held = -1
	_flight = index
	_flight_time = 0.0
	_flight_from = Vector2(_slot_center(_tray.find(index)))
	AudioManager.play_ui(AudioManager.SOUND_HINT)
	_update_buttons()
	_update_info()
	_play.queue_redraw()


# --- Settings -------------------------------------------------------------------

func _read_settings() -> void:
	_olympians.clear()
	for raw: Variant in get_setting_array("olympians", []):
		if typeof(raw) != TYPE_DICTIONARY:
			push_error("OlympianSymbolsMiniGame '%s': every olympian must be an object." % minigame_id)
			continue
		var record: Dictionary = raw
		var olympian_id := String(record.get("id", ""))
		if olympian_id.is_empty() or find_olympian(olympian_id) >= 0:
			push_error("OlympianSymbolsMiniGame '%s': an olympian needs a new \"id\"." % minigame_id)
			continue
		var symbol := String(record.get("symbol", ""))
		if not PICTURES.has(symbol):
			push_error("OlympianSymbolsMiniGame '%s': unknown symbol '%s'." % [minigame_id, symbol])
			symbol = FALLBACK_PICTURE
		_olympians.append({
			"id": olympian_id,
			"name": TextFormat.to_plain(String(record.get("name", olympian_id))),
			"domain": TextFormat.to_plain(String(record.get("domain", ""))),
			"symbol": symbol,
			"symbol_name": TextFormat.to_plain(String(record.get("symbol_name", symbol))),
		})
		if _olympians.size() == MAX_OLYMPIANS:
			break
	_placed.clear()
	_placed.resize(_olympians.size())
	_placed.fill(false)
	_tray = _read_order("tray_order")
	_help_order = _read_order("help_order")


## A list of Olympian IDs from the settings, as crest positions. Any Olympian
## it leaves out is added at the end, so every symbol is always on the tray.
func _read_order(key: String) -> Array[int]:
	var order: Array[int] = []
	for raw: Variant in get_setting_array(key, []):
		var index := find_olympian(String(raw))
		if index < 0:
			push_error("OlympianSymbolsMiniGame '%s': %s names an unknown olympian '%s'." % [minigame_id, key, raw])
		elif not order.has(index):
			order.append(index)
	for index in _olympians.size():
		if not order.has(index):
			order.append(index)
	return order


func _restore(progress: Dictionary) -> void:
	var placed: Variant = progress.get("placed", [])
	if typeof(placed) != TYPE_ARRAY:
		return
	for raw: Variant in placed:
		var index := find_olympian(String(raw))
		if index >= 0:
			_placed[index] = true


func _pick_help() -> int:
	for index: int in _help_order:
		if not _placed[index]:
			return index
	return -1


func _lock(index: int, by_melo: bool) -> void:
	_placed[index] = true
	if _held == index:
		_held = -1
	var matched := get_matched_count()
	AudioManager.play_ui(AudioManager.SOUND_CREST_CHIMES[clampi(matched - 1, 0, AudioManager.SOUND_CREST_CHIMES.size() - 1)])
	SparkleBurst.spawn(_play, get_socket_point(index), SparkleBurst.GOLD, 10, 16.0)
	if matched == _olympians.size():
		_complete()
	elif by_melo:
		_remarks.play_beat(next_beat("help"))
	else:
		_remarks.play_beat(next_beat("snap"))
	_update_buttons()
	_update_info()
	_play.queue_redraw()


func _complete() -> void:
	if is_solved():
		return
	_held = -1
	_hover_socket = -1
	_hover_token = -1
	_mark_solved()
	_aha_timer = AHA_DELAY  # the "Aha!" chime follows the last bell
	SparkleBurst.spawn(_play, Vector2(CREST_CENTER), SparkleBurst.MAGIC, 16, 30.0)
	SparkleBurst.spawn(_play, Vector2(TRAY_RECT.get_center()), SparkleBurst.GOLD, 12, 30.0)
	_remarks.play_beat(next_beat("complete"))
	_update_buttons()
	_update_info()
	_play.queue_redraw()


func _update_buttons() -> void:
	if is_solved():
		_progress_label.text = MiniGame.ui_text("crest_done")
	else:
		_progress_label.text = MiniGame.ui_text("crest_progress").format({"placed": get_matched_count(), "total": _olympians.size()})
	_help_button.disabled = is_solved() or _flight >= 0 or _pick_help() < 0
	_leave_button.visible = not is_solved()
	_continue_button.visible = is_solved()


## The box under the tray explains what is pointed at: a god's domain, or a
## symbol's name.
func _update_info() -> void:
	if _info_title == null:
		return
	var title := ""
	var text := ""
	if _hover_socket >= 0 and not is_solved():
		title = String(_olympians[_hover_socket]["name"])
		text = String(_olympians[_hover_socket]["domain"])
	elif _hover_token >= 0 and _held < 0 and not is_solved():
		title = String(_olympians[_hover_token]["symbol_name"])
	elif _held >= 0:
		title = String(_olympians[_held]["symbol_name"])
	else:
		text = MiniGame.ui_text("crest_info") if not is_solved() else ""
	_info_title.text = title
	_info_text.text = text
	for index in _plaques.size():
		var color := C_TEXT_MATCHED if _placed[index] else C_TEXT
		if index == _hover_socket and not is_solved():
			color = C_TEXT_HOVER
		_plaques[index].add_theme_color_override("font_color", color)


# --- Geometry -------------------------------------------------------------------

func _angle(index: int) -> float:
	return TAU * float(index) / float(maxi(_olympians.size(), 1))


func _ring_point(radius: float, index: int) -> Vector2i:
	var phi := _angle(index)
	return CREST_CENTER + Vector2i(roundi(sin(phi) * radius), roundi(-cos(phi) * radius))


func _socket_center(index: int) -> Vector2i:
	return _ring_point(float(SOCKET_RING), index)


func _slot_center(slot: int) -> Vector2i:
	if slot < 0:
		return Vector2i(-100, -100)
	return TRAY_FIRST_SLOT + Vector2i((slot % TRAY_COLUMNS) * TRAY_SLOT_STEP.x, floori(float(slot) / float(TRAY_COLUMNS)) * TRAY_SLOT_STEP.y)


## The socket under [param point] (PlayArea coordinates), or -1.
func socket_at(point: Vector2) -> int:
	for index in _olympians.size():
		if point.distance_to(get_socket_point(index)) <= float(SOCKET_RADIUS) + 2.0:
			return index
	return -1


## The Olympian whose symbol lies on the tray under [param point], or -1.
func token_at(point: Vector2) -> int:
	for slot in _tray.size():
		var index := _tray[slot]
		if _placed[index] or index == _flight or index == _held:
			continue
		if point.distance_to(Vector2(_slot_center(slot)) + Vector2(0.5, 0.5)) <= float(TRAY_SLOT_RADIUS):
			return index
	return -1


func _is_mouse_in_play() -> bool:
	return Rect2(Vector2.ZERO, _play.size).has_point(_play.get_local_mouse_position())


# --- Pre-drawn pictures ----------------------------------------------------------

func _build_pictures() -> void:
	_pictures.clear()
	for picture_id: String in PICTURES:
		var rows: Array = PICTURES[picture_id]
		var image := Image.create(ICON_SIZE, ICON_SIZE, false, Image.FORMAT_RGBA8)
		for y in mini(rows.size(), ICON_SIZE):
			var row := String(rows[y])
			for x in mini(row.length(), ICON_SIZE):
				var letter := row.substr(x, 1)
				if PALETTE.has(letter):
					image.set_pixel(x, y, PALETTE[letter])
		_pictures[picture_id] = ImageTexture.create_from_image(image)


## The parts that never move are drawn once: the sky and clouds, the golden
## crest with its empty sockets, and the parchment tray with its slots.
func _build_background() -> void:
	var image := Image.create(PLAY_SIZE.x, PLAY_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(C_SKY)
	_paint_rect(image, Rect2i(0, 0, PLAY_SIZE.x, 40), C_SKY_LIGHT)
	for cloud: Array in [[30, 176, 26], [74, 186, 20], [200, 180, 22], [26, 20, 16], [214, 16, 18], [176, 196, 24]]:
		var at := Vector2i(int(cloud[0]), int(cloud[1]))
		_paint_annulus(image, at, 0.0, float(cloud[2]), C_CLOUD_SHADE)
		_paint_annulus(image, at + Vector2i(-2, -3), 0.0, float(cloud[2]) - 3.0, C_CLOUD)
	_paint_crest(image)
	_paint_tray(image)
	_background = ImageTexture.create_from_image(image)


func _paint_crest(image: Image) -> void:
	_paint_annulus(image, CREST_CENTER + Vector2i(2, 3), 0.0, float(RIM_OUTER), C_GOLD_SHADOW)
	_paint_annulus(image, CREST_CENTER, 0.0, float(RIM_OUTER), C_GOLD_DARK)
	_paint_annulus(image, CREST_CENTER, float(RIM_INNER) + 1.0, float(RIM_OUTER) - 1.0, C_GOLD_MID)
	_paint_annulus(image, CREST_CENTER, float(RIM_INNER) + 1.0, float(RIM_INNER) + 2.0, C_GOLD_LIGHT)
	# The rim's studs, one between each pair of sockets.
	for index in _olympians.size():
		var phi := _angle(index) + PI / float(maxi(_olympians.size(), 1))
		var stud := CREST_CENTER + Vector2i(roundi(sin(phi) * float(RIM_INNER + 3)), roundi(-cos(phi) * float(RIM_INNER + 3)))
		_paint_rect(image, Rect2i(stud - Vector2i(1, 1), Vector2i(3, 3)), C_GOLD_LIGHT)
	_paint_annulus(image, CREST_CENTER, 0.0, float(RIM_INNER), C_GOLD)
	_paint_annulus(image, CREST_CENTER, float(ENGRAVED_RING), float(ENGRAVED_RING) + 1.0, C_GOLD_DARK)
	_paint_annulus(image, CREST_CENTER, float(ENGRAVED_RING) + 1.0, float(ENGRAVED_RING) + 2.0, C_GOLD_LIGHT)
	for index in _olympians.size():
		var center := _socket_center(index)
		_paint_annulus(image, center, 0.0, float(SOCKET_RADIUS), C_GOLD_DARK)
		_paint_annulus(image, center, 0.0, float(SOCKET_RADIUS) - 2.0, C_SOCKET)
		_paint_annulus(image, center + Vector2i(1, 1), 0.0, float(SOCKET_RADIUS) - 5.0, C_SOCKET_DEEP)


func _paint_tray(image: Image) -> void:
	_paint_rect(image, TRAY_RECT, C_PARCHMENT)
	_paint_rect(image, Rect2i(TRAY_RECT.position, Vector2i(TRAY_RECT.size.x, 2)), C_PARCHMENT_DARK)
	_paint_rect(image, Rect2i(TRAY_RECT.position + Vector2i(0, TRAY_RECT.size.y - 2), Vector2i(TRAY_RECT.size.x, 2)), C_PARCHMENT_DARK)
	_paint_frame(image, TRAY_RECT, C_PARCHMENT_EDGE)
	for slot in _tray.size():
		var center := _slot_center(slot)
		_paint_annulus(image, center, 0.0, float(TRAY_SLOT_RADIUS), C_SLOT_EDGE)
		_paint_annulus(image, center, 0.0, float(TRAY_SLOT_RADIUS) - 1.0, C_SLOT)
	_paint_frame(image, INFO_RECT, C_PARCHMENT_EDGE)


## Fills every pixel whose centre is at least [param inner] and less than
## [param outer] away from the centre of pixel [param center].
static func _paint_annulus(image: Image, center: Vector2i, inner: float, outer: float, color: Color) -> void:
	var reach := ceili(outer)
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var distance := sqrt(float(x * x + y * y))
			if distance >= inner and distance < outer:
				var point := center + Vector2i(x, y)
				if point.x >= 0 and point.y >= 0 and point.x < image.get_width() and point.y < image.get_height():
					image.set_pixelv(point, color)


static func _paint_rect(image: Image, rect: Rect2i, color: Color) -> void:
	var clipped := rect.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	if clipped.size.x > 0 and clipped.size.y > 0:
		image.fill_rect(clipped, color)


static func _paint_frame(image: Image, rect: Rect2i, color: Color) -> void:
	_paint_rect(image, Rect2i(rect.position, Vector2i(rect.size.x, 1)), color)
	_paint_rect(image, Rect2i(rect.position + Vector2i(0, rect.size.y - 1), Vector2i(rect.size.x, 1)), color)
	_paint_rect(image, Rect2i(rect.position, Vector2i(1, rect.size.y)), color)
	_paint_rect(image, Rect2i(rect.position + Vector2i(rect.size.x - 1, 0), Vector2i(1, rect.size.y)), color)


## The gods' name plaques around the crest, and the info box's two lines.
func _build_labels() -> void:
	for label: Label in _plaques:
		label.queue_free()
	_plaques.clear()
	_plaque_rects.clear()
	for index in _olympians.size():
		var label := _make_label(C_TEXT)
		label.text = String(_olympians[index]["name"])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var rect := _plaque_rect(index)
		_plaque_rects.append(rect)
		label.position = Vector2(rect.position)
		label.size = Vector2(rect.size)
		_plaques.append(label)
	if _info_title == null:
		_info_title = _make_label(C_INK)
		_info_title.position = Vector2(INFO_RECT.position + Vector2i(4, 2))
		_info_title.size = Vector2(INFO_RECT.size.x - 8, 12)
		_info_text = _make_label(C_INK)
		_info_text.position = Vector2(INFO_RECT.position + Vector2i(4, 16))
		_info_text.size = Vector2(INFO_RECT.size.x - 8, INFO_RECT.size.y - 20)
		_info_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_info_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_info_text.clip_text = true


## A plaque fits its god's name, centred just outside the crest.
func _plaque_rect(index: int) -> Rect2i:
	var font := get_theme_default_font()
	var width := ceili(font.get_string_size(String(_olympians[index]["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x) + 6
	var center := _ring_point(float(PLAQUE_RING), index)
	var rect := Rect2i(center.x - (width >> 1), center.y - (PLAQUE_HEIGHT >> 1), width, PLAQUE_HEIGHT)
	rect.position.x = clampi(rect.position.x, 1, TRAY_RECT.position.x - rect.size.x - 2)
	rect.position.y = clampi(rect.position.y, 1, PLAY_SIZE.y - rect.size.y - 1)
	return rect


func _make_label(color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", color)
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_play.add_child(label)
	return label


# --- Drawing --------------------------------------------------------------------

func _draw_play_area() -> void:
	if _background == null:
		return
	_play.draw_texture(_background, Vector2.ZERO)
	_draw_emblem()
	for index in _olympians.size():
		_draw_plaque(index)
		_draw_socket(index)
	for slot in _tray.size():
		var index := _tray[slot]
		if _placed[index] or index == _flight or index == _held:
			continue
		var center := _slot_center(slot)
		if index == _hover_token and _held < 0 and not is_solved():
			_ring(center, float(TRAY_SLOT_RADIUS) - 1.0, float(TRAY_SLOT_RADIUS) + 1.0, C_HOVER)
		_draw_picture(String(_olympians[index]["symbol"]), center, 2)
	if _flight >= 0:
		var t := clampf(_flight_time, 0.0, 1.0)
		var to := get_socket_point(_flight)
		var point := _flight_from.lerp(to, t) + Vector2(0.0, -sin(t * PI) * 22.0)
		_draw_picture(String(_olympians[_flight]["symbol"]), Vector2i(roundi(point.x), roundi(point.y)), 2)
	if _held >= 0:
		var mouse := _play.get_local_mouse_position()
		_draw_picture(String(_olympians[_held]["symbol"]), Vector2i(roundi(mouse.x), roundi(mouse.y)), 2)


## The olive wreath in the middle; it glows brighter as the symbols are
## matched, and shines once the crest is complete.
func _draw_emblem() -> void:
	var lit := float(get_matched_count()) / float(maxi(_olympians.size(), 1))
	if is_solved():
		var pulse := 2 if _glow % 4 < 2 else 0
		_ring(CREST_CENTER, 0.0, 22.0 + float(pulse), C_GOLD_LIGHT)
		for index in 8:
			var phi := TAU * float(index) / 8.0 + (PI / 8.0 if _glow % 2 == 0 else 0.0)
			var tip := Vector2(CREST_CENTER) + Vector2(sin(phi), -cos(phi)) * 30.0
			_rect(Rect2i(Vector2i(roundi(tip.x), roundi(tip.y)), Vector2i(2, 2)), C_GOLD_LIGHT)
	elif lit > 0.0:
		_ring(CREST_CENTER, 0.0, 6.0 + 12.0 * lit, C_GOLD_LIGHT)
	_draw_picture("olive_wreath", CREST_CENTER, 2)


func _draw_plaque(index: int) -> void:
	if index >= _plaque_rects.size():
		return
	var rect := _plaque_rects[index]
	_rect(rect, C_PLAQUE_EDGE if _placed[index] or index == _hover_socket else C_PLAQUE)
	_rect(rect.grow(-1), C_PLAQUE)


func _draw_socket(index: int) -> void:
	var center := _socket_center(index)
	if index == _shake_socket:
		center.x += 1 if floori(_shake_time * 30.0) % 2 == 0 else -1
	if _placed[index]:
		var bright := C_GOLD_LIGHT if (_glow + index) % 6 == 0 else C_GOLD
		_ring(center, float(SOCKET_RADIUS) - 2.0, float(SOCKET_RADIUS) + 1.0, bright)
		_draw_picture(String(_olympians[index]["symbol"]), center, 1)
	elif index == _hover_socket and not is_solved():
		_ring(center, float(SOCKET_RADIUS) - 1.0, float(SOCKET_RADIUS) + 1.0, C_HOVER)


## The painted medallions, if their picture exists (Stage 12).
func _load_art_pictures() -> void:
	_art_pictures.clear()
	var art := load_art()
	if art == null or art.get_width() < ART_BIG * ART_ORDER.size() or art.get_height() < ART_BIG + ART_SMALL:
		return
	for index in ART_ORDER.size():
		_art_pictures["%s@2" % ART_ORDER[index]] = art_region(art, Rect2i(index * ART_BIG, 0, ART_BIG, ART_BIG))
		_art_pictures["%s@1" % ART_ORDER[index]] = art_region(art, Rect2i(index * ART_BIG, ART_BIG, ART_SMALL, ART_SMALL))


## Draws picture [param picture_id] centred on [param center], at whole-number
## [param zoom] (1 or 2), so its pixels stay square. A painted medallion is drawn
## at its own size instead (Stage 12).
func _draw_picture(picture_id: String, center: Vector2i, zoom: int) -> void:
	var art: AtlasTexture = _art_pictures.get("%s@%d" % [picture_id, zoom])
	if art != null:
		var size := Vector2i(art.get_size())
		_play.draw_texture(art, Vector2(center - Vector2i(size.x >> 1, size.y >> 1)))
		return
	var texture: ImageTexture = _pictures.get(picture_id, _pictures.get(FALLBACK_PICTURE))
	if texture == null:
		return
	var side := ICON_SIZE * zoom
	_play.draw_texture_rect(texture, Rect2(Vector2(center - Vector2i(side >> 1, side >> 1)), Vector2(side, side)), false)


## A ring of whole pixels around [param center], [param inner] to [param outer] away.
func _ring(center: Vector2i, inner: float, outer: float, color: Color) -> void:
	var reach := ceili(outer)
	for y in range(-reach, reach + 1):
		var y_squared := float(y * y)
		var outer_left := outer * outer - y_squared
		if outer_left <= 0.0:
			continue
		var x_out := ceili(sqrt(outer_left)) - 1
		var inner_left := inner * inner - y_squared
		var x_in := 0 if inner_left <= 0.0 else ceili(sqrt(inner_left))
		if x_in > x_out:
			continue
		if x_in == 0:
			_rect(Rect2i(center.x - x_out, center.y + y, x_out * 2 + 1, 1), color)
		else:
			_rect(Rect2i(center.x + x_in, center.y + y, x_out - x_in + 1, 1), color)
			_rect(Rect2i(center.x - x_out, center.y + y, x_out - x_in + 1, 1), color)


func _rect(rect: Rect2i, color: Color) -> void:
	if rect.size.x > 0 and rect.size.y > 0:
		_play.draw_rect(Rect2(rect), color)


# --- Input ----------------------------------------------------------------------

func _on_play_gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_set_hover(motion.position)
		return
	var button := event as InputEventMouseButton
	if button == null:
		return
	_play.accept_event()
	if is_solved():
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			_remarks.skip_line()
		return
	if button.button_index == MOUSE_BUTTON_RIGHT:
		if button.pressed:
			if _held >= 0:
				put_back()
			else:
				_remarks.skip_line()
		return
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	var socket := socket_at(button.position)
	if button.pressed:
		if _held >= 0:
			# A symbol picked up with a click: the next click places it or puts it back.
			if socket >= 0 and not _placed[socket]:
				place_held(socket)
			else:
				put_back()
			return
		var token := token_at(button.position)
		if token >= 0:
			pick_up(token)
			_dragging = true
			_drag_from = button.position
		else:
			_remarks.skip_line()
		return
	# Released: a drag ends on a socket (placed) or anywhere else (put back);
	# a plain click keeps the symbol on the cursor.
	if _held < 0 or not _dragging:
		return
	_dragging = false
	if socket >= 0 and not _placed[socket]:
		place_held(socket)
	elif button.position.distance_to(_drag_from) > DRAG_DISTANCE:
		put_back()
	_set_hover(button.position)


func _set_hover(point: Vector2) -> void:
	var socket := -1 if is_solved() else socket_at(point)
	var token := -1 if is_solved() or socket >= 0 else token_at(point)
	if socket != _hover_socket or token != _hover_token:
		_hover_socket = socket
		_hover_token = token
		_update_info()
		_play.queue_redraw()


func _on_play_mouse_exited() -> void:
	_hover_socket = -1
	_hover_token = -1
	_update_info()
	_play.queue_redraw()


func _on_leave_pressed() -> void:
	put_back()
	_request_leave()


func _on_continue_pressed() -> void:
	if is_solved():
		_request_continue()
