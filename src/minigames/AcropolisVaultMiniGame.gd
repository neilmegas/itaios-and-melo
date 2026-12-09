class_name AcropolisVaultMiniGame
extends MiniGame
## Chapter 5's mini-game: the Three Owls Harmony Lock in the Parthenon Vault of
## Wisdom (Stage 11). A round stone lock has three empty niches, each carved with
## one of Athena's gifts (Chapter 5: Craft, Civic Trust and Knowledge), an outer
## ring of olive leaves with three golden owls on it, and a socket in the middle.
## The three owl relics and Athena's Olive-Leaf Seal wait on a parchment tray on
## the right. Ages 8-12, so it is gentle:
## - Pointing at a niche names its gift; pointing at a relic names it. Those are
##   the clues (the amphora is Craft, the coin stamp Civic Trust, the astrolabe
##   Knowledge).
## - Drag a relic onto a niche, or click it to pick it up and click a niche to
##   place it. A right click (or clicking anywhere else) puts it back.
## - A left click on the olive-leaf ring turns it one step clockwise; a right
##   click, or R, turns it back. When its three owls line up with the three
##   niches it locks with a chord.
## - Athena's Seal goes in the middle last, once the relics and the ring are in
##   place. Before that, the partners say so and the seal goes back to the tray.
## - A wrong niche gives a soft "not quite", the niche shakes a little, and the
##   relic simply goes back to the tray: no penalty.
## - "Ask Melo for Help" places one piece (the record's help_order first: a relic
##   flies to its niche, the ring turns home, then the seal), so nobody can ever
##   get stuck.
## - Until the lock is in harmony, the vault rumbles now and then: the lock
##   trembles by one pixel and dust falls. The more pieces are in place, the
##   calmer it gets.
##
## Settings (data/chN/minigames.json):
## - relics: 1 to 3, each {"id", "name", "domain", "picture"}. "picture" picks
##   the picture drawn here (amphora, coin_stamp, astrolabe); "domain" is the
##   niche's gift. The niches go clockwise from the upper left;
## - tray_order: the relic IDs, in the order they lie on the tray;
## - seal_item: the item ID of the seal (its name comes from items.json);
## - ring_steps (default 8) and ring_start (the step the ring starts at, not 0);
## - help_order: relic IDs, "ring" and "seal", in the order Melo helps.
## Lines: intro, resume, snap, wrong, ring, seal_early, help, complete.
##
## Everything is drawn in code (16x16 pixel pictures, shown at 1x or 2x, never
## at an in-between size, CLAUDE.md section 3), so the puzzle needs no art.
## Since Stage 12, art/backgrounds/mg_ch5_three_owls_lock.png adds painted parts
## when it exists: the lock in harmony (ART_LOCK_SIZE, on the left), which fades
## in over the lock once it is solved, and the relic and seal tokens to its right
## (ART_TOKENS, 32 px on the top row and 16 px below). The niches then sit where
## the painted lock has them (ART_NICHE_ANGLES, ART_NICHE_RING).
## Player-facing text comes from the record, items.json and data/ui/minigames.json.

const PLAY_SIZE := Vector2i(464, 198)
const MAX_RELICS := 3
const HELP_RING := "ring"
const HELP_SEAL := "seal"
## The lock (PlayArea coordinates): a stone disk with a rim, the olive-leaf ring,
## the stone face with the niches, and the seal's socket in the middle.
const LOCK_CENTER := Vector2i(112, 103)
const RIM_OUTER := 78
const RING_OUTER := 74
const RING_INNER := 60
const NICHE_RING := 32
const NICHE_RADIUS := 13
const CENTER_RADIUS := 11
const PLAQUE_START := 92
const PLAQUE_HEIGHT := 11
## The niches sit clockwise from the upper left (degrees clockwise from the top).
const NICHE_ANGLES: Array[float] = [300.0, 60.0, 180.0]
## The painted lock (Stage 12): its size, the middle of its face in the picture,
## the tokens to its right, and where its medallions are (by relic picture).
const ART_LOCK_SIZE := Vector2i(150, 180)
const ART_LOCK_CENTER := Vector2i(75, 104)
const ART_TOKENS: Array[String] = ["amphora", "coin_stamp", "astrolabe", "seal"]
const ART_BIG := 32
const ART_SMALL := 16
const ART_NICHE_ANGLES := {"amphora": 0.0, "coin_stamp": 248.0, "astrolabe": 113.0}
const ART_NICHE_RING := 49
const REVEAL_SECONDS := 1.2
const LEAF_COUNT := 16
const LEAF_GAP_DEGREES := 13.0
## The parchment tray with the relics and the seal, and the box that explains
## what is pointed at.
const TRAY_RECT := Rect2i(232, 4, 226, 190)
const RELIC_SLOTS: Array[Vector2i] = [Vector2i(290, 40), Vector2i(345, 40), Vector2i(400, 40)]
const SEAL_SLOT := Vector2i(345, 92)
const TRAY_SLOT_RADIUS := 19
const INFO_RECT := Rect2i(240, 124, 210, 62)
const ICON_SIZE := 16
const DRAG_DISTANCE := 4.0
const FLIGHT_SECONDS := 0.55
const SHAKE_SECONDS := 0.35
## Degrees per second the ring turns on screen (Melo turns it more gently).
const RING_TURN_SPEED := 360.0
const RING_HELP_SPEED := 160.0
const GLOW_STEPS_PER_SECOND := 6.0
## The rumble: every few seconds the lock trembles and dust falls.
const RUMBLE_BASE_SECONDS := 1.6
const RUMBLE_STEP_SECONDS := 0.6
const RUMBLE_SECONDS := 0.4
const DUST_X: Array[int] = [18, 46, 76, 118, 150, 188, 214]
const ACTION_ADVANCE := &"advance_dialogue"
const ACTION_LEAVE := &"pause_menu"
const FONT_SIZE := 8
const TITLE_FONT_SIZE := 11
const AHA_DELAY := 0.5
const RELIC_CHIMES: Array[int] = [0, 2, 4]
const SEAL_CHIME := 7

## Colours: a stone lock in a torch-lit vault under the Parthenon.
const C_WALL := Color("3b2f45")
const C_WALL_LINE := Color("2c2335")
const C_GLOW := Color("5a4255")
const C_GLOW_INNER := Color("6e5060")
const C_RIM := Color("6e604c")
const C_RIM_LIGHT := Color("9c8c70")
const C_RING := Color("8a7a62")
const C_RING_EDGE := Color("6a5c48")
const C_FACE := Color("a7977c")
const C_FACE_LIGHT := Color("bcad90")
const C_FACE_LINE := Color("8f8068")
const C_NICHE_EDGE := Color("7d6e58")
const C_NICHE := Color("4a3d4e")
const C_NICHE_DEEP := Color("2e2433")
const C_LEAF := Color("6f8a44")
const C_LEAF_LIGHT := Color("9cb85e")
const C_GOLD := Color("f2c14e")
const C_GOLD_LIGHT := Color("fff1b8")
const C_GOLD_DARK := Color("b9832a")
const C_DUST := Color("c9b99a")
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
	"K": Color("2a1a0e"), "O": Color("e07a3a"), "o": Color("b5562a"), "Y": Color("ffd45e"),
	"y": Color("c98f2a"), "W": Color("fff8e8"), "S": Color("c8ccd8"), "s": Color("8a90a2"),
	"E": Color("ffe066"), "Z": Color("cf8d3e"), "z": Color("8a5626"), "G": Color("6fbf4a"),
	"g": Color("2e7d32"),
}
const PICTURES := {
	"amphora": [
		"......KKKK......",
		".....KOOOOK.....",
		"......KOOK......",
		"..KK..KOOK..KK..",
		".K..KKOOOOKK..K.",
		".K.KOOOOOOOOK.K.",
		"..KOOKKKKKKOOK..",
		"..KOKKOOOOKKOK..",
		"..KOKOKKKKOKOK..",
		"..KOKKOOOOKKOK..",
		"..KOOKKKKKKOOK..",
		"...KOOOOOOOOK...",
		"....KOooooOK....",
		".....KKOOKK.....",
		"....KOOOOOOK....",
		"....KKKKKKKK....",
	],
	"coin_stamp": [
		".....KKKKKK.....",
		"...KKSSSSSSKK...",
		"..KSSWSSSSSSSK..",
		".KSSKKSSSSKKSSK.",
		".KSKEEKSSKEEKSK.",
		"KSSKEKKSSKKEKSSK",
		"KSSSKKSYYSKKSSSK",
		"KSSSSSSYYSSSSSSK",
		"KSSSSKsSSsKSSSSK",
		"KSSSKsSsSsSKSSSK",
		"KSSSKSsSsSsKSSSK",
		".KSSSKsSsSKSSSK.",
		".KSSSSKKKKSSSSK.",
		"..KSSSSSSSSSSK..",
		"...KKSSSSSSKK...",
		".....KKKKKK.....",
	],
	"astrolabe": [
		"......KKKK......",
		"......KZZK......",
		".....KKZZKK.....",
		"...KKZZZZZZKK...",
		"..KZZKKKKKKZZK..",
		".KZKK..Kz..KKZK.",
		".KZK...Kz...KZK.",
		"KZK.K..Kz..K.KZK",
		"KZKzzzzEEzzzzKZK",
		"KZK.K..Kz..K.KZK",
		".KZK...Kz...KZK.",
		".KZKK..Kz..KKZK.",
		"..KZZKKKKKKZZK..",
		"...KKZZZZZZKK...",
		".....KKKKKK.....",
		"................",
	],
	"seal": [
		".....KKKKKK.....",
		"...KKYYYYYYKK...",
		"..KYYyyyyyyYYK..",
		".KYyYYYYYGgYyYK.",
		".KYyYYYYGgYYyYK.",
		"KYyYYgGYGYYYYyYK",
		"KYyYYYgGGYYYYyYK",
		"KYyYYYYGgGYYYyYK",
		"KYyYYYGgYgGYYyYK",
		"KYyYYGgYYYYYYyYK",
		"KYyYYYYYYYYYYyYK",
		".KYyYYYYYYYYyYK.",
		".KYyYYYYYYYYyYK.",
		"..KYYyyyyyyYYK..",
		"...KKYYYYYYKK...",
		".....KKKKKK.....",
	],
	"owl_mark": [
		"................",
		"................",
		"................",
		"................",
		"....KK....KK....",
		"....KYKKKKYK....",
		"....KYYYYYYK....",
		"....KWKYYKWK....",
		"....KYYyyYYK....",
		"....KYyYYyYK....",
		".....KYYYYK.....",
		"......KKKK......",
		"................",
		"................",
		"................",
		"................",
	],
}
const FALLBACK_PICTURE := "owl_mark"

## Per relic (niche order): {id, name, domain, picture}. The seal is token
## number _relics.size() (see _seal_token()).
var _relics: Array[Dictionary] = []
var _placed: Array[bool] = []
var _seal_name: String = ""
var _seal_placed: bool = false
## Which relic lies in each relic slot of the tray (indices into _relics).
var _tray: Array[int] = []
var _help_order: Array[String] = []
var _ring_steps: int = 8
var _ring_step: int = 0
var _ring_locked: bool = false
var _ring_shown: float = 0.0  # degrees clockwise, as drawn
var _ring_by_melo: bool = false
var _held: int = -1
var _drag_from: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _hover_niche: int = -1
var _hover_center: bool = false
var _hover_token: int = -1
var _hover_ring: bool = false
## Melo's helping flight: the token flying, where from, and how far along (0-1).
var _flight: int = -1
var _flight_from: Vector2 = Vector2.ZERO
var _flight_time: float = 0.0
var _shake_target: int = -2  # a niche, -1 for the middle socket, -2 for none
var _shake_time: float = 0.0
var _rumble_clock: float = 0.0
var _rumble_time: float = 0.0
var _time: float = 0.0
var _glow: int = 0
var _aha_timer: float = -1.0
var _started: bool = false
var _wall: ImageTexture
var _lock: ImageTexture
var _pictures: Dictionary = {}  # picture ID -> ImageTexture
var _art_pictures: Dictionary = {}  # "<picture ID>@<zoom>" -> AtlasTexture (Stage 12)
var _lock_art: AtlasTexture = null  # the painted lock in harmony, or null
var _reveal: float = 0.0  # 0..1, how far the painted lock has faded in
var _niche_angles: Array[float] = NICHE_ANGLES.duplicate()
var _niche_ring: int = NICHE_RING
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
	_board_frame.add_theme_stylebox_override("panel", PixelUI.make_box(C_WALL, PixelUI.INK, Vector4i(0, 0, 0, 0)))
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
			if landed == _seal_token():
				_lock_seal(true)
			else:
				_lock_relic(landed, true)
	if _advance_ring(delta):
		redraw = true
	if _shake_target > -2:
		_shake_time -= delta
		redraw = true
		if _shake_time <= 0.0:
			_shake_target = -2
	if _advance_rumble(delta):
		redraw = true
	if is_solved() and _lock_art != null and _reveal < 1.0:
		_reveal = minf(_reveal + delta / REVEAL_SECONDS, 1.0)
		redraw = true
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
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).keycode == KEY_R:
		get_viewport().set_input_as_handled()
		if is_ring_at(_play.get_local_mouse_position()):
			turn_ring(false)


# --- MiniGame -------------------------------------------------------------------

func _begin(progress: Dictionary) -> void:
	_title.text = TextFormat.to_plain(String(definition.get("title", "")))
	_instructions.text = TextFormat.to_plain(String(definition.get("instructions", "")))
	_read_settings()
	if not progress.is_empty():
		_restore(progress)
	_ring_shown = _step_degrees(_ring_step)
	_load_art()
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
	if get_piece_count() == get_piece_total():
		_complete()


func get_progress() -> Dictionary:
	var placed: Array[String] = []
	for index in _relics.size():
		if _placed[index]:
			placed.append(String(_relics[index]["id"]))
	return {"placed": placed, "ring": _ring_step, "ring_locked": _ring_locked, "seal": _seal_placed}


func get_cursor_verb() -> StringName:
	if is_solved() or not _is_mouse_in_play():
		return SmartCursor.VERB_DEFAULT
	if _held >= 0:
		return SmartCursor.VERB_USE if _hover_niche >= 0 or _hover_center else SmartCursor.VERB_DEFAULT
	if _hover_token >= 0:
		return SmartCursor.VERB_PICK_UP
	if _hover_ring and not _ring_locked:
		return SmartCursor.VERB_USE
	return SmartCursor.VERB_DEFAULT


func get_hover_label() -> String:
	if is_solved() or not _is_mouse_in_play():
		return ""
	if _held >= 0:
		if _hover_niche >= 0:
			return MiniGame.ui_text("vault_place").format({
				"item": _token_name(_held), "name": String(_relics[_hover_niche]["domain"]),
			})
		if _hover_center:
			return MiniGame.ui_text("vault_center").format({"item": _token_name(_held)})
		return ""
	if _hover_token >= 0:
		return MiniGame.ui_text("vault_pick").format({"name": _token_name(_hover_token)})
	if _hover_ring and not _ring_locked:
		return MiniGame.ui_text("vault_ring")
	if _hover_niche >= 0:
		return MiniGame.ui_text("vault_niche").format({"name": String(_relics[_hover_niche]["domain"])})
	if _hover_center and not _seal_placed:
		return MiniGame.ui_text("vault_center").format({"item": _seal_name})
	return ""


func solve_instantly() -> void:
	if is_solved():
		return
	_held = -1
	_flight = -1
	for index in _relics.size():
		_placed[index] = true
	_ring_step = 0
	_ring_locked = true
	_seal_placed = true
	_update_buttons()
	_play.queue_redraw()
	_complete()


# --- Public API -----------------------------------------------------------------

## How many relics (and niches) the lock has.
func get_relic_count() -> int:
	return _relics.size()


## The relic ID of niche [param index] (clockwise from the upper left).
func get_relic_id(index: int) -> String:
	return String(_relics[index]["id"]) if index >= 0 and index < _relics.size() else ""


## The niche of the relic [param relic_id], or -1.
func find_relic(relic_id: String) -> int:
	for index in _relics.size():
		if String(_relics[index]["id"]) == relic_id:
			return index
	return -1


## True once niche [param index] holds its relic.
func is_relic_placed(index: int) -> bool:
	return index >= 0 and index < _placed.size() and _placed[index]


## True once the olive-leaf ring is lined up and locked.
func is_ring_locked() -> bool:
	return _ring_locked


## The ring's step (0 = lined up).
func get_ring_step() -> int:
	return _ring_step


## True once Athena's Seal is in the middle.
func is_seal_placed() -> bool:
	return _seal_placed


## How many of the lock's pieces are in place (relics, the ring and the seal).
func get_piece_count() -> int:
	var count := 1 if _ring_locked else 0
	if _seal_placed:
		count += 1
	for placed: bool in _placed:
		if placed:
			count += 1
	return count


## How many pieces the lock has: the relics, the ring and the seal.
func get_piece_total() -> int:
	return _relics.size() + 2


## The token held on the cursor: a relic's niche index, get_seal_token() for the
## seal, or -1 for none.
func get_held() -> int:
	return _held


## The token number of Athena's Seal (the relics are 0 to get_relic_count() - 1).
func get_seal_token() -> int:
	return _seal_token()


## The centre of niche [param index] (PlayArea coordinates).
func get_niche_point(index: int) -> Vector2:
	return Vector2(_niche_center(index)) + Vector2(0.5, 0.5)


## The centre of the seal's socket in the middle (PlayArea coordinates).
func get_center_point() -> Vector2:
	return Vector2(LOCK_CENTER) + Vector2(0.5, 0.5)


## A point on the olive-leaf ring (PlayArea coordinates). Tests click here.
func get_ring_point() -> Vector2:
	return Vector2(LOCK_CENTER) + Vector2(0.5, 0.5) + Vector2(0.0, float(RING_INNER + RING_OUTER) * 0.5)


## The centre of the tray slot holding token [param token] (PlayArea
## coordinates). Tests click here.
func get_token_point(token: int) -> Vector2:
	return Vector2(_slot_center(token)) + Vector2(0.5, 0.5)


## The PlayArea node (tests and the debug console use its coordinates).
func get_play_area() -> Control:
	return _play


## Picks up token [param token] (a relic, or the seal) from the tray.
func pick_up(token: int) -> void:
	if is_solved() or token < 0 or token > _seal_token() or _is_token_done(token) or token == _flight:
		return
	_held = token
	AudioManager.play_ui(AudioManager.SOUND_PIECE_LIFT)
	_update_info()
	_play.queue_redraw()


## Puts the held token back on the tray.
func put_back() -> void:
	if _held < 0:
		return
	_held = -1
	_dragging = false
	_update_info()
	_play.queue_redraw()


## Puts the held token in niche [param index]: a relic locks if it is the
## niche's own; anything else goes back to the tray with a gentle "not quite".
func place_in_niche(index: int) -> void:
	if is_solved() or _held < 0 or index < 0 or index >= _relics.size() or _placed[index]:
		return
	var token := _held
	_held = -1
	_dragging = false
	if token == index:
		_lock_relic(index, false)
	else:
		_say_wrong(index, "wrong")
	_update_info()
	_play.queue_redraw()


## Puts the held token in the middle socket: the seal locks once the relics and
## the ring are in place; otherwise it goes back with a gentle remark.
func place_in_center() -> void:
	if is_solved() or _held < 0 or _seal_placed:
		return
	var token := _held
	_held = -1
	_dragging = false
	if token != _seal_token():
		_say_wrong(-1, "wrong")
	elif not _is_seal_ready():
		_say_wrong(-1, "seal_early")
	else:
		_lock_seal(false)
	_update_info()
	_play.queue_redraw()


## Turns the olive-leaf ring one step, [param clockwise] or back. It locks when
## its owls line up with the niches.
func turn_ring(clockwise: bool) -> void:
	if is_solved() or _ring_locked or _ring_steps <= 0:
		return
	_ring_step = posmod(_ring_step + (1 if clockwise else -1), _ring_steps)
	_ring_by_melo = false
	AudioManager.play_ui(AudioManager.SOUND_PIECE_LIFT)
	if _ring_step == 0:
		_lock_ring(false)
	_update_buttons()
	_play.queue_redraw()


## Melo places the next piece (help_order first) and locks it.
func ask_melo_for_help() -> void:
	if is_solved() or _flight >= 0:
		return
	var key := _pick_help()
	if key.is_empty():
		return
	if key == HELP_RING:
		_ring_step = 0
		_ring_by_melo = true
		AudioManager.play_ui(AudioManager.SOUND_HINT)
		_lock_ring(true)
	else:
		var token := _seal_token() if key == HELP_SEAL else find_relic(key)
		if _held == token:
			_held = -1
		_flight = token
		_flight_time = 0.0
		_flight_from = Vector2(_slot_center(token))
		AudioManager.play_ui(AudioManager.SOUND_HINT)
	_update_buttons()
	_update_info()
	_play.queue_redraw()


# --- Settings -------------------------------------------------------------------

func _read_settings() -> void:
	_relics.clear()
	for raw: Variant in get_setting_array("relics", []):
		if typeof(raw) != TYPE_DICTIONARY:
			push_error("AcropolisVaultMiniGame '%s': every relic must be an object." % minigame_id)
			continue
		var record: Dictionary = raw
		var relic_id := String(record.get("id", ""))
		if relic_id.is_empty() or relic_id == HELP_RING or relic_id == HELP_SEAL or find_relic(relic_id) >= 0:
			push_error("AcropolisVaultMiniGame '%s': a relic needs a new \"id\"." % minigame_id)
			continue
		var picture := String(record.get("picture", ""))
		if not PICTURES.has(picture):
			push_error("AcropolisVaultMiniGame '%s': unknown picture '%s'." % [minigame_id, picture])
			picture = FALLBACK_PICTURE
		_relics.append({
			"id": relic_id,
			"name": TextFormat.to_plain(String(record.get("name", relic_id))),
			"domain": TextFormat.to_plain(String(record.get("domain", ""))),
			"picture": picture,
		})
		if _relics.size() == MAX_RELICS:
			break
	_placed.clear()
	_placed.resize(_relics.size())
	_placed.fill(false)
	_seal_placed = false
	var settings: Dictionary = definition.get("settings", {})
	var seal_item := String(settings.get("seal_item", ""))
	_seal_name = GameData.get_item_name(seal_item) if not seal_item.is_empty() else ""
	_ring_steps = maxi(roundi(get_setting_float("ring_steps", 8.0)), 2)
	_ring_step = posmod(roundi(get_setting_float("ring_start", 3.0)), _ring_steps)
	if _ring_step == 0:
		_ring_step = 1  # the ring never starts in place
	_ring_locked = false
	_tray.clear()
	for raw: Variant in get_setting_array("tray_order", []):
		var index := find_relic(String(raw))
		if index < 0:
			push_error("AcropolisVaultMiniGame '%s': tray_order names an unknown relic '%s'." % [minigame_id, raw])
		elif not _tray.has(index):
			_tray.append(index)
	for index in _relics.size():
		if not _tray.has(index):
			_tray.append(index)
	_help_order.clear()
	for raw: Variant in get_setting_array("help_order", []):
		var key := String(raw)
		if key != HELP_RING and key != HELP_SEAL and find_relic(key) < 0:
			push_error("AcropolisVaultMiniGame '%s': help_order names an unknown piece '%s'." % [minigame_id, key])
		elif not _help_order.has(key):
			_help_order.append(key)
	for index in _relics.size():
		if not _help_order.has(String(_relics[index]["id"])):
			_help_order.append(String(_relics[index]["id"]))
	for key: String in [HELP_RING, HELP_SEAL]:
		if not _help_order.has(key):
			_help_order.append(key)


func _restore(progress: Dictionary) -> void:
	var placed: Variant = progress.get("placed", [])
	if typeof(placed) == TYPE_ARRAY:
		for raw: Variant in placed:
			var index := find_relic(String(raw))
			if index >= 0:
				_placed[index] = true
	var ring: Variant = progress.get("ring", _ring_step)
	if typeof(ring) == TYPE_INT or typeof(ring) == TYPE_FLOAT:
		_ring_step = posmod(roundi(float(ring)), _ring_steps)
	_ring_locked = bool(progress.get("ring_locked", false)) or _ring_step == 0
	if _ring_locked:
		_ring_step = 0
	_seal_placed = bool(progress.get("seal", false)) and _is_seal_ready()


func _pick_help() -> String:
	for key: String in _help_order:
		if key == HELP_RING:
			if not _ring_locked:
				return key
		elif key == HELP_SEAL:
			if not _seal_placed and _is_seal_ready():
				return key
		else:
			var index := find_relic(key)
			if index >= 0 and not _placed[index]:
				return key
	return ""


func _seal_token() -> int:
	return _relics.size()


func _is_seal_ready() -> bool:
	return _ring_locked and not _placed.has(false)


func _is_token_done(token: int) -> bool:
	return _seal_placed if token == _seal_token() else _placed[token]


func _token_name(token: int) -> String:
	return _seal_name if token == _seal_token() else String(_relics[token]["name"])


func _token_picture(token: int) -> String:
	return "seal" if token == _seal_token() else String(_relics[token]["picture"])


func _lock_relic(index: int, by_melo: bool) -> void:
	_placed[index] = true
	if _held == index:
		_held = -1
	var count := 0
	for placed: bool in _placed:
		if placed:
			count += 1
	var chime := RELIC_CHIMES[clampi(count - 1, 0, RELIC_CHIMES.size() - 1)]
	AudioManager.play_ui(AudioManager.SOUND_CREST_CHIMES[clampi(chime, 0, AudioManager.SOUND_CREST_CHIMES.size() - 1)])
	SparkleBurst.spawn(_play, get_niche_point(index), SparkleBurst.GOLD, 10, 16.0)
	_remarks.play_beat(next_beat("help" if by_melo else "snap"))
	_update_buttons()
	_update_info()
	_play.queue_redraw()


func _lock_ring(by_melo: bool) -> void:
	if _ring_locked:
		return
	_ring_locked = true
	AudioManager.play_ui(AudioManager.SOUND_STAR_CHORDS[0])
	for index in _relics.size():
		SparkleBurst.spawn(_play, Vector2(_ring_point(_niche_angle(index), _ring_mid())), SparkleBurst.GOLD, 8, 14.0)
	_remarks.play_beat(next_beat("help" if by_melo else "ring"))
	_update_buttons()
	_update_info()


func _lock_seal(by_melo: bool) -> void:
	_seal_placed = true
	if _held == _seal_token():
		_held = -1
	AudioManager.play_ui(AudioManager.SOUND_CREST_CHIMES[clampi(SEAL_CHIME, 0, AudioManager.SOUND_CREST_CHIMES.size() - 1)])
	SparkleBurst.spawn(_play, get_center_point(), SparkleBurst.GOLD, 12, 18.0)
	if by_melo:
		_remarks.play_beat(next_beat("help"))
	_complete()


func _say_wrong(target: int, situation: String) -> void:
	AudioManager.play_ui(AudioManager.SOUND_WRONG_CLUE)
	_shake_target = target
	_shake_time = SHAKE_SECONDS
	_remarks.play_beat(next_beat(situation))


func _complete() -> void:
	if is_solved():
		return
	_held = -1
	_hover_niche = -1
	_hover_center = false
	_hover_token = -1
	_hover_ring = false
	_rumble_time = 0.0
	_mark_solved()
	_aha_timer = AHA_DELAY  # the "Aha!" chime follows the last bell
	SparkleBurst.spawn(_play, get_center_point(), SparkleBurst.MAGIC, 16, 30.0)
	SparkleBurst.spawn(_play, Vector2(TRAY_RECT.get_center()), SparkleBurst.GOLD, 12, 30.0)
	_remarks.play_beat(next_beat("complete"))
	_update_buttons()
	_update_info()
	_play.queue_redraw()


func _update_buttons() -> void:
	if is_solved():
		_progress_label.text = MiniGame.ui_text("vault_done")
	else:
		_progress_label.text = MiniGame.ui_text("vault_progress").format({"placed": get_piece_count(), "total": get_piece_total()})
	_help_button.disabled = is_solved() or _flight >= 0 or _pick_help().is_empty()
	_leave_button.visible = not is_solved()
	_continue_button.visible = is_solved()


## The box under the tray explains what is pointed at: a niche's gift, a
## relic's name, or the ring.
func _update_info() -> void:
	if _info_title == null:
		return
	var title := ""
	var text := ""
	if is_solved():
		pass
	elif _held >= 0:
		title = _token_name(_held)
	elif _hover_token >= 0:
		title = _token_name(_hover_token)
	elif _hover_niche >= 0:
		title = MiniGame.ui_text("vault_niche").format({"name": String(_relics[_hover_niche]["domain"])})
	elif _hover_ring and not _ring_locked:
		title = MiniGame.ui_text("vault_ring")
	elif _hover_center and not _seal_placed:
		title = MiniGame.ui_text("vault_center").format({"item": _seal_name})
	else:
		text = MiniGame.ui_text("vault_info")
	_info_title.text = title
	_info_text.text = text
	for index in _plaques.size():
		var color := C_TEXT_MATCHED if _placed[index] else C_TEXT
		if index == _hover_niche and not is_solved():
			color = C_TEXT_HOVER
		_plaques[index].add_theme_color_override("font_color", color)


# --- Ring and rumble ------------------------------------------------------------

func _step_degrees(step: int) -> float:
	return 360.0 * float(step) / float(maxi(_ring_steps, 1))


## Moves the drawn ring towards its step the short way round. True if it moved.
func _advance_ring(delta: float) -> bool:
	var target := _step_degrees(_ring_step)
	var difference := wrapf(target - _ring_shown, -180.0, 180.0)
	if is_zero_approx(difference):
		return false
	var speed := RING_HELP_SPEED if _ring_by_melo else RING_TURN_SPEED
	var move := minf(absf(difference), speed * delta)
	_ring_shown = wrapf(_ring_shown + signf(difference) * move, 0.0, 360.0)
	if absf(difference) <= move:
		_ring_shown = wrapf(target, 0.0, 360.0)
	return true


## Every few seconds the unfinished lock trembles and dust falls. True if the
## picture changed.
func _advance_rumble(delta: float) -> bool:
	if is_solved():
		return false
	var was_rumbling := _rumble_time > 0.0
	if was_rumbling:
		_rumble_time = maxf(_rumble_time - delta, 0.0)
		return true
	_rumble_clock += delta
	if _rumble_clock >= RUMBLE_BASE_SECONDS + RUMBLE_STEP_SECONDS * float(get_piece_count()):
		_rumble_clock = 0.0
		_rumble_time = RUMBLE_SECONDS
		return true
	return false


func _rumble_offset() -> Vector2i:
	if _rumble_time <= 0.0:
		return Vector2i.ZERO
	return Vector2i(1 if floori(_rumble_time * 30.0) % 2 == 0 else -1, 0)


# --- Geometry -------------------------------------------------------------------

func _niche_angle(index: int) -> float:
	if _relics.size() == _niche_angles.size():
		return _niche_angles[index]
	return wrapf(_niche_angles[0] + 360.0 * float(index) / float(maxi(_relics.size(), 1)), 0.0, 360.0)


func _ring_mid() -> float:
	return float(RING_INNER + RING_OUTER) * 0.5


## The whole pixel [param radius] away from the lock's centre at [param degrees]
## clockwise from the top.
func _ring_point(degrees: float, radius: float) -> Vector2i:
	var phi := deg_to_rad(degrees)
	return LOCK_CENTER + Vector2i(roundi(sin(phi) * radius), roundi(-cos(phi) * radius))


func _niche_center(index: int) -> Vector2i:
	return _ring_point(_niche_angle(index), float(_niche_ring))


func _slot_center(token: int) -> Vector2i:
	if token == _seal_token():
		return SEAL_SLOT
	var slot := _tray.find(token)
	return RELIC_SLOTS[slot] if slot >= 0 and slot < RELIC_SLOTS.size() else Vector2i(-100, -100)


## The niche under [param point] (PlayArea coordinates), or -1.
func niche_at(point: Vector2) -> int:
	for index in _relics.size():
		if point.distance_to(get_niche_point(index)) <= float(NICHE_RADIUS) + 2.0:
			return index
	return -1


## True if [param point] is on the middle socket.
func is_center_at(point: Vector2) -> bool:
	return point.distance_to(get_center_point()) <= float(CENTER_RADIUS) + 2.0


## True if [param point] is on the olive-leaf ring.
func is_ring_at(point: Vector2) -> bool:
	var distance := point.distance_to(get_center_point())
	return distance >= float(RING_INNER) - 1.0 and distance <= float(RING_OUTER) + 2.0


## The token lying on the tray under [param point], or -1.
func token_at(point: Vector2) -> int:
	for token in _seal_token() + 1:
		if _is_token_done(token) or token == _flight or token == _held:
			continue
		if point.distance_to(get_token_point(token)) <= float(TRAY_SLOT_RADIUS):
			return token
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


## The parts that never move are drawn once: the vault wall and the tray (one
## picture), and the stone lock without its leaves and owls (another, so it can
## tremble on its own).
func _build_background() -> void:
	var wall := Image.create(PLAY_SIZE.x, PLAY_SIZE.y, false, Image.FORMAT_RGBA8)
	wall.fill(C_WALL)
	for y in range(9, PLAY_SIZE.y, 18):
		_paint_rect(wall, Rect2i(0, y, PLAY_SIZE.x, 1), C_WALL_LINE)
		var shift := 0 if floori(float(y) / 18.0) % 2 == 0 else 20
		for x in range(shift, PLAY_SIZE.x, 40):
			_paint_rect(wall, Rect2i(x, y + 1, 1, 17), C_WALL_LINE)
	_paint_annulus(wall, LOCK_CENTER, 0.0, float(RIM_OUTER) + 16.0, C_GLOW)
	_paint_annulus(wall, LOCK_CENTER, 0.0, float(RIM_OUTER) + 8.0, C_GLOW_INNER)
	_paint_tray(wall)
	_wall = ImageTexture.create_from_image(wall)
	var side := RIM_OUTER * 2 + 4
	var lock := Image.create(side, side, false, Image.FORMAT_RGBA8)
	_paint_lock(lock, Vector2i(side >> 1, side >> 1))
	_lock = ImageTexture.create_from_image(lock)


func _paint_lock(image: Image, center: Vector2i) -> void:
	_paint_annulus(image, center + Vector2i(2, 2), 0.0, float(RIM_OUTER), C_NICHE_DEEP)
	_paint_annulus(image, center, 0.0, float(RIM_OUTER), C_RIM)
	_paint_annulus(image, center, float(RIM_OUTER) - 2.0, float(RIM_OUTER) - 1.0, C_RIM_LIGHT)
	_paint_annulus(image, center, float(RING_INNER), float(RING_OUTER), C_RING)
	_paint_annulus(image, center, float(RING_OUTER) - 1.0, float(RING_OUTER), C_RING_EDGE)
	_paint_annulus(image, center, float(RING_INNER), float(RING_INNER) + 1.0, C_RING_EDGE)
	_paint_annulus(image, center, 0.0, float(RING_INNER), C_FACE)
	_paint_annulus(image, center, float(RING_INNER) - 3.0, float(RING_INNER) - 2.0, C_FACE_LINE)
	_paint_annulus(image, center, 0.0, 20.0, C_FACE_LIGHT)
	_paint_annulus(image, center, 19.0, 20.0, C_FACE_LINE)
	var offset := center - LOCK_CENTER
	for index in _relics.size():
		# A small gold mark on the rim shows where the ring's owl must stop.
		var mark := _ring_point(_niche_angle(index), float(RIM_OUTER) - 2.0) + offset
		_paint_rect(image, Rect2i(mark - Vector2i(1, 1), Vector2i(3, 3)), C_GOLD)
		var niche := _niche_center(index) + offset
		_paint_annulus(image, niche, 0.0, float(NICHE_RADIUS), C_NICHE_EDGE)
		_paint_annulus(image, niche, 0.0, float(NICHE_RADIUS) - 2.0, C_NICHE)
		_paint_annulus(image, niche + Vector2i(1, 1), 0.0, float(NICHE_RADIUS) - 6.0, C_NICHE_DEEP)
	_paint_annulus(image, center, 0.0, float(CENTER_RADIUS), C_GOLD_DARK)
	_paint_annulus(image, center, 0.0, float(CENTER_RADIUS) - 2.0, C_NICHE)
	_paint_annulus(image, center + Vector2i(1, 1), 0.0, float(CENTER_RADIUS) - 5.0, C_NICHE_DEEP)


func _paint_tray(image: Image) -> void:
	_paint_rect(image, TRAY_RECT, C_PARCHMENT)
	_paint_rect(image, Rect2i(TRAY_RECT.position, Vector2i(TRAY_RECT.size.x, 2)), C_PARCHMENT_DARK)
	_paint_rect(image, Rect2i(TRAY_RECT.position + Vector2i(0, TRAY_RECT.size.y - 2), Vector2i(TRAY_RECT.size.x, 2)), C_PARCHMENT_DARK)
	_paint_frame(image, TRAY_RECT, C_PARCHMENT_EDGE)
	for slot in mini(_tray.size(), RELIC_SLOTS.size()):
		_paint_annulus(image, RELIC_SLOTS[slot], 0.0, float(TRAY_SLOT_RADIUS), C_SLOT_EDGE)
		_paint_annulus(image, RELIC_SLOTS[slot], 0.0, float(TRAY_SLOT_RADIUS) - 1.0, C_SLOT)
	# The seal's slot has a gold rim: it is the last piece.
	_paint_annulus(image, SEAL_SLOT, 0.0, float(TRAY_SLOT_RADIUS) + 1.0, C_GOLD_DARK)
	_paint_annulus(image, SEAL_SLOT, 0.0, float(TRAY_SLOT_RADIUS) - 1.0, C_SLOT)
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


## The niches' gift plaques around the lock, and the info box's two lines.
func _build_labels() -> void:
	for label: Label in _plaques:
		label.queue_free()
	_plaques.clear()
	_plaque_rects.clear()
	for index in _relics.size():
		var label := _make_label(C_TEXT)
		label.text = String(_relics[index]["domain"])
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


## A plaque fits its gift's name, outside the lock in the niche's direction.
## It moves outwards until it clears the rim, then stays inside the play area.
func _plaque_rect(index: int) -> Rect2i:
	var font := get_theme_default_font()
	var width := ceili(font.get_string_size(String(_relics[index]["domain"]), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x) + 6
	var rect := Rect2i()
	var radius := PLAQUE_START
	while radius < PLAQUE_START + 60:
		var center := _ring_point(_niche_angle(index), float(radius))
		rect = Rect2i(center.x - (width >> 1), center.y - (PLAQUE_HEIGHT >> 1), width, PLAQUE_HEIGHT)
		rect.position.x = clampi(rect.position.x, 1, TRAY_RECT.position.x - rect.size.x - 2)
		rect.position.y = clampi(rect.position.y, 1, PLAY_SIZE.y - rect.size.y - 1)
		if not _rect_touches_lock(rect):
			break
		radius += 2
	return rect


func _rect_touches_lock(rect: Rect2i) -> bool:
	var nearest := Vector2i(
		clampi(LOCK_CENTER.x, rect.position.x, rect.end.x - 1), clampi(LOCK_CENTER.y, rect.position.y, rect.end.y - 1)
	)
	return Vector2(nearest - LOCK_CENTER).length() < float(RIM_OUTER) + 2.0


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
	if _wall == null:
		return
	_play.draw_texture(_wall, Vector2.ZERO)
	var shake := _rumble_offset()
	var side := _lock.get_width()
	_play.draw_texture(_lock, Vector2(LOCK_CENTER + shake - Vector2i(side >> 1, side >> 1)))
	_draw_ring(shake)
	for index in _relics.size():
		_draw_plaque(index)
		_draw_niche(index, shake)
	_draw_center(shake)
	_draw_dust()
	for token in _seal_token() + 1:
		if _is_token_done(token) or token == _flight or token == _held:
			continue
		var center := _slot_center(token)
		if token == _hover_token and _held < 0 and not is_solved():
			_ring(center, float(TRAY_SLOT_RADIUS) - 1.0, float(TRAY_SLOT_RADIUS) + 1.0, C_HOVER)
		_draw_picture(_token_picture(token), center, 2)
	if _flight >= 0:
		var t := clampf(_flight_time, 0.0, 1.0)
		var to := get_center_point() if _flight == _seal_token() else get_niche_point(_flight)
		var point := _flight_from.lerp(to, t) + Vector2(0.0, -sin(t * PI) * 22.0)
		_draw_picture(_token_picture(_flight), Vector2i(roundi(point.x), roundi(point.y)), 2)
	if _held >= 0:
		var mouse := _play.get_local_mouse_position()
		_draw_picture(_token_picture(_held), Vector2i(roundi(mouse.x), roundi(mouse.y)), 2)
	if _lock_art != null and _reveal > 0.0:
		_play.draw_texture(_lock_art, Vector2(LOCK_CENTER - ART_LOCK_CENTER), Color(1, 1, 1, _reveal))


## The painted parts, if the picture exists (Stage 12): the tokens, the lock in
## harmony, and the niches moved to where the painted lock has them.
func _load_art() -> void:
	_art_pictures.clear()
	_lock_art = null
	_niche_angles = NICHE_ANGLES.duplicate()
	_niche_ring = NICHE_RING
	var art := load_art()
	if art == null or art.get_width() < ART_LOCK_SIZE.x + ART_BIG * ART_TOKENS.size() or art.get_height() < ART_LOCK_SIZE.y:
		return
	_lock_art = art_region(art, Rect2i(Vector2i.ZERO, ART_LOCK_SIZE))
	for index in ART_TOKENS.size():
		var x := ART_LOCK_SIZE.x + index * ART_BIG
		_art_pictures["%s@2" % ART_TOKENS[index]] = art_region(art, Rect2i(x, 0, ART_BIG, ART_BIG))
		_art_pictures["%s@1" % ART_TOKENS[index]] = art_region(art, Rect2i(x, ART_BIG, ART_SMALL, ART_SMALL))
	var angles: Array[float] = []
	for relic: Dictionary in _relics:
		var picture := String(relic.get("picture", ""))
		if not ART_NICHE_ANGLES.has(picture):
			return
		angles.append(float(ART_NICHE_ANGLES[picture]))
	_niche_angles = angles
	_niche_ring = ART_NICHE_RING


## The olive leaves and the three golden owls on the turning ring. Once it is
## locked, gold dots join each owl to its niche.
func _draw_ring(shake: Vector2i) -> void:
	var mid := _ring_mid()
	if _hover_ring and not _ring_locked and not is_solved() and _held < 0:
		_ring(LOCK_CENTER + shake, float(RING_OUTER) - 1.0, float(RING_OUTER) + 1.0, C_HOVER)
		_ring(LOCK_CENTER + shake, float(RING_INNER), float(RING_INNER) + 2.0, C_HOVER)
	for leaf in LEAF_COUNT:
		var degrees := (float(leaf) + 0.5) * 360.0 / float(LEAF_COUNT)
		var near_owl := false
		for index in _relics.size():
			if absf(wrapf(degrees - _niche_angle(index), -180.0, 180.0)) < LEAF_GAP_DEGREES:
				near_owl = true
		if near_owl:
			continue
		var at := _ring_point(degrees + _ring_shown, mid) + shake
		_rect(Rect2i(at - Vector2i(2, 1), Vector2i(5, 3)), C_LEAF)
		_rect(Rect2i(at - Vector2i(1, 1), Vector2i(2, 1)), C_LEAF_LIGHT)
	for index in _relics.size():
		var owl := _ring_point(_niche_angle(index) + _ring_shown, mid) + shake
		if _ring_locked:
			var bright := C_GOLD_LIGHT if (_glow + index) % 6 == 0 else C_GOLD
			for step in range(4, int(mid) - _niche_ring - NICHE_RADIUS, 3):
				var dot := _ring_point(_niche_angle(index), mid - float(step)) + shake
				_rect(Rect2i(dot, Vector2i(1, 1)), bright)
		_draw_picture("owl_mark", owl, 1)


func _draw_plaque(index: int) -> void:
	if index >= _plaque_rects.size():
		return
	var rect := _plaque_rects[index]
	_rect(rect, C_PLAQUE_EDGE if _placed[index] or index == _hover_niche else C_PLAQUE)
	_rect(rect.grow(-1), C_PLAQUE)


func _draw_niche(index: int, shake: Vector2i) -> void:
	var center := _niche_center(index) + shake
	if index == _shake_target:
		center.x += 1 if floori(_shake_time * 30.0) % 2 == 0 else -1
	if _placed[index]:
		var bright := C_GOLD_LIGHT if (_glow + index) % 6 == 0 else C_GOLD
		_ring(center, float(NICHE_RADIUS) - 2.0, float(NICHE_RADIUS) + 1.0, bright)
		_draw_picture(String(_relics[index]["picture"]), center, 1)
	elif index == _hover_niche and not is_solved():
		_ring(center, float(NICHE_RADIUS) - 1.0, float(NICHE_RADIUS) + 1.0, C_HOVER)


## The middle socket: Athena's Seal once it is in, shining when the lock is in
## harmony.
func _draw_center(shake: Vector2i) -> void:
	var center := LOCK_CENTER + shake
	if _shake_target == -1:
		center.x += 1 if floori(_shake_time * 30.0) % 2 == 0 else -1
	if is_solved():
		var pulse := 2 if _glow % 4 < 2 else 0
		_ring(center, float(CENTER_RADIUS) - 1.0, float(CENTER_RADIUS) + 3.0 + float(pulse), C_GOLD_LIGHT)
		for ray in 8:
			var phi := TAU * float(ray) / 8.0 + (PI / 8.0 if _glow % 2 == 0 else 0.0)
			var tip := Vector2(center) + Vector2(sin(phi), -cos(phi)) * 18.0
			_rect(Rect2i(Vector2i(roundi(tip.x), roundi(tip.y)), Vector2i(2, 2)), C_GOLD_LIGHT)
	elif _hover_center and not _seal_placed:
		_ring(center, float(CENTER_RADIUS) - 1.0, float(CENTER_RADIUS) + 1.0, C_HOVER)
	if _seal_placed:
		_draw_picture("seal", center, 1)


## Dust falling from the ceiling while the vault rumbles.
func _draw_dust() -> void:
	if _rumble_time <= 0.0:
		return
	var fallen := 1.0 - _rumble_time / RUMBLE_SECONDS
	for index in DUST_X.size():
		var y := roundi(fallen * float(30 + (index * 13) % 23))
		_rect(Rect2i(DUST_X[index], y, 1, 1), C_DUST)
		_rect(Rect2i(DUST_X[index] + 2, y - 4, 1, 1), C_DUST)


## Draws picture [param picture_id] centred on [param center], at whole-number
## [param zoom] (1 or 2), so its pixels stay square.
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
			elif is_ring_at(button.position) and not _ring_locked:
				turn_ring(false)
			else:
				_remarks.skip_line()
		return
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	var niche := niche_at(button.position)
	var center := is_center_at(button.position)
	if button.pressed:
		if _held >= 0:
			# A token picked up with a click: the next click places it or puts it back.
			_drop_held(niche, center)
			return
		var token := token_at(button.position)
		if token >= 0:
			pick_up(token)
			_dragging = true
			_drag_from = button.position
		elif is_ring_at(button.position) and not _ring_locked:
			turn_ring(true)
		else:
			_remarks.skip_line()
		return
	# Released: a drag ends on a niche or the middle (placed) or anywhere else
	# (put back); a plain click keeps the token on the cursor.
	if _held < 0 or not _dragging:
		return
	_dragging = false
	if (niche >= 0 and not _placed[niche]) or (center and not _seal_placed):
		_drop_held(niche, center)
	elif button.position.distance_to(_drag_from) > DRAG_DISTANCE:
		put_back()
	_set_hover(button.position)


func _drop_held(niche: int, center: bool) -> void:
	if niche >= 0 and not _placed[niche]:
		place_in_niche(niche)
	elif center and not _seal_placed:
		place_in_center()
	else:
		put_back()


func _set_hover(point: Vector2) -> void:
	var niche := -1 if is_solved() else niche_at(point)
	var center := not is_solved() and niche < 0 and is_center_at(point)
	var token := -1 if is_solved() or niche >= 0 or center else token_at(point)
	var ring := not is_solved() and niche < 0 and not center and token < 0 and is_ring_at(point)
	if niche != _hover_niche or center != _hover_center or token != _hover_token or ring != _hover_ring:
		_hover_niche = niche
		_hover_center = center
		_hover_token = token
		_hover_ring = ring
		_update_info()
		_play.queue_redraw()


func _on_play_mouse_exited() -> void:
	_hover_niche = -1
	_hover_center = false
	_hover_token = -1
	_hover_ring = false
	_update_info()
	_play.queue_redraw()


func _on_leave_pressed() -> void:
	put_back()
	_request_leave()


func _on_continue_pressed() -> void:
	if is_solved():
		_request_continue()
