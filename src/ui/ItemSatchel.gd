class_name ItemSatchel
extends CanvasLayer
## The shared satchel: a slim terracotta and parchment bar at the bottom of the
## screen holding the items in GameState.inventory. Runs on CanvasLayer 30
## (overlays, CLAUDE.md section 3).
##
## Opening and closing:
## - Closed, the bar is fully below the screen (Stage 13: nothing peeks in).
##   Pointing at the bottom edge where it waits (an invisible strip, the "lip")
##   slides it open; it slides away again shortly after the mouse leaves.
## - Clicking the satchel icon, or pressing I, pins it open (again to unpin).
## - It pops open for a moment whenever a new item arrives.
##
## Items (names and descriptions from data/chN/items.json, icons from
## art/items/<item_id>.png through AssetLoader):
## - Left-click an item to hold it on the cursor; click it again to put it back.
## - Holding one item, click another to combine them (data/chN/combinations.json).
##   Items that don't combine get a witty fallback line instead.
## - Right-click anywhere, or click empty space, to put the held item back.
## - Holding an item, click a hotspot in the room to use the item on it (BaseRoom).

## Emitted when the held item changes ("" = nothing held).
signal selection_changed(item_id: String)
## Emitted after two items were combined successfully.
signal items_combined(item_a: String, item_b: String, result: String)

const ACTION_DESELECT := &"examine"
const ICON_ART_PATH := "res://art/ui/ui_satchel.png"
const ITEM_GET_SOUND := "res://audio/sfx/ui_item_get.ogg"

const SLOT_COUNT := 10
const SLOT_SIZE := 24
const SLOT_GAP := 3
const BAR_HEIGHT := 32
## Height of the invisible strip at the bottom edge that opens the closed bar.
## Nothing of the bar is drawn there (Stage 13; it used to peek in 5 px).
const LIP_HEIGHT := 5
const ICON_POSITION := Vector2(6, 7)
const ARROW_WIDTH := 7
const SLOTS_LEFT := 38
const SLOT_TOP := 4
const SLIDE_TIME := 0.15
## Seconds the bar stays open after the mouse leaves it.
const CLOSE_DELAY := 0.6
## Seconds the bar stays open after a new item arrives.
const PEEK_TIME := 2.2
const FLASH_TIME := 1.2

const COLOR_OUTLINE := Color("2a1a12")
const COLOR_TERRACOTTA := Color("c2592b")
const COLOR_TERRACOTTA_LIGHT := Color("e07a43")
const COLOR_TERRACOTTA_DARK := Color("8e3e1e")
const COLOR_PARCHMENT := Color("f3e2bd")
const COLOR_SLOT := Color("e6cc9a")
const COLOR_SLOT_SHADOW := Color("c9a874")
const COLOR_HOVER := Color("fff6e0")
const COLOR_SELECTED := Color("ffd45e")

## A leather satchel with a gold clasp.
const SATCHEL_GLYPH := [
	"....nnnnnn....",
	"...n......n...",
	"..nnnnnnnnnn..",
	".nddddddddddn.",
	".nddddyyddddn.",
	".nnnnnyynnnnn.",
	".nnnnnnnnnnnn.",
	".nnnnnnnnnnnn.",
	".nnnnnnnnnnnn.",
	".nnnnnnnnnnnn.",
	"..nnnnnnnnnn..",
]

var _selected: String = ""
var _hovered_slot: int = -1
var _first_slot: int = 0
var _open: bool = false
var _pinned: bool = false
var _close_timer: float = 0.0
var _peek_timer: float = 0.0
var _flash_item: String = ""
var _flash_timer: float = 0.0
var _slide_tween: Tween
var _icon_texture: Texture2D

@onready var _bar: Control = $Bar
@onready var _lip: Control = $Lip
@onready var _info: PanelContainer = $Info
@onready var _info_label: Label = $Info/Text


func _ready() -> void:
	_icon_texture = PixelGlyph.art_or_glyph(ICON_ART_PATH, SATCHEL_GLYPH)
	_bar.size = Vector2(_bar_width(), BAR_HEIGHT)
	_bar.draw.connect(_draw_bar)
	_bar.gui_input.connect(_on_bar_gui_input)
	_lip.gui_input.connect(_on_bar_gui_input)
	_lip.size = Vector2(_bar.size.x, LIP_HEIGHT)
	_info.visible = false
	_place_bar(false)
	GameState.inventory_changed.connect(_on_inventory_changed)
	GameState.item_added.connect(_on_item_added)


func _input(event: InputEvent) -> void:
	if visible and not _selected.is_empty() and event.is_action_pressed(ACTION_DESELECT):
		deselect()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	var over := is_mouse_over()
	if over:
		_close_timer = CLOSE_DELAY
		if not _open:
			_set_open(true)
	elif _open and not _pinned:
		if _peek_timer > 0.0:
			_peek_timer -= delta
		else:
			_close_timer -= delta
			if _close_timer <= 0.0:
				_set_open(false)

	var slot := _slot_at(_bar.get_local_mouse_position()) if over and _open else -1
	if slot != _hovered_slot:
		_hovered_slot = slot
		_bar.queue_redraw()
		_update_info()
	if _flash_timer > 0.0:
		_flash_timer -= delta
		_bar.queue_redraw()


# --- Public API ---------------------------------------------------------------

## The held item ID, or "" if nothing is held.
func get_selected_item() -> String:
	return _selected


## Holds [param item_id] on the cursor (it must be in the satchel).
func select(item_id: String) -> void:
	if item_id == _selected or not GameState.has_item(item_id):
		return
	_selected = item_id
	_bar.queue_redraw()
	selection_changed.emit(_selected)


## Puts the held item back in the satchel (does nothing if none is held).
func deselect() -> void:
	if _selected.is_empty():
		return
	_selected = ""
	_bar.queue_redraw()
	selection_changed.emit("")


## The item under the mouse in the satchel, or "".
func get_hovered_item() -> String:
	return _item_in_slot(_hovered_slot)


## True if the mouse is over the open bar, or over the strip where the closed bar
## waits (the lip).
func is_mouse_over() -> bool:
	if not visible:
		return false
	var mouse := get_viewport().get_mouse_position()
	if _open:
		return _bar.get_global_rect().grow(3.0).has_point(mouse)
	return _lip.get_global_rect().has_point(mouse)


## True while the bar is slid open.
func is_open() -> bool:
	return _open


## Pins the bar open, or unpins and closes it (the I key and the satchel icon).
func toggle_pinned() -> void:
	_pinned = not _pinned
	_peek_timer = 0.0
	_close_timer = CLOSE_DELAY
	_set_open(_pinned)


## Combines two satchel items using combinations.json. On success the consumed
## items leave, the result arrives and the partners react; otherwise one of the
## chapter's witty fallback lines plays. Returns true on success.
func combine(item_a: String, item_b: String) -> bool:
	var room := SceneRouter.get_current_room()
	var combination := GameData.find_combination(item_a, item_b)
	if combination.is_empty():
		print("[satchel] '%s' + '%s' do not combine." % [item_a, item_b])
		if room != null:
			room.say_fallback(GameData.FALLBACK_ITEM_WITH_ITEM)
		return false
	var consumes: Array[String] = combination["consumes"]
	for item_id: String in consumes:
		GameState.remove_item(item_id)
	var result := String(combination["result"])
	GameState.add_item(result)
	var flag := String(combination.get("sets_flag", ""))
	if not flag.is_empty():
		GameState.set_flag(flag, true)
	var ui := SceneRouter.get_ui()
	if ui != null:
		ui.play_sound(ITEM_GET_SOUND)
	print("[satchel] '%s' + '%s' = '%s'" % [item_a, item_b, result])
	SaveManager.notify_puzzle_solved("combine " + String(combination["id"]))
	if room != null:
		room.say_next(String(combination["id"]), combination["beats"])
	items_combined.emit(item_a, item_b, result)
	return true


# --- Layout -------------------------------------------------------------------

func _bar_width() -> int:
	return SLOTS_LEFT + SLOT_COUNT * (SLOT_SIZE + SLOT_GAP) - SLOT_GAP + 3 + ARROW_WIDTH + 4


func _slot_rect(index: int) -> Rect2:
	return Rect2(SLOTS_LEFT + index * (SLOT_SIZE + SLOT_GAP), SLOT_TOP, SLOT_SIZE, SLOT_SIZE)


func _icon_rect() -> Rect2:
	return Rect2(ICON_POSITION, _icon_texture.get_size())


func _left_arrow_rect() -> Rect2:
	return Rect2(SLOTS_LEFT - ARROW_WIDTH - 3, SLOT_TOP + 6, ARROW_WIDTH, 12)


func _right_arrow_rect() -> Rect2:
	return Rect2(_slot_rect(SLOT_COUNT - 1).end.x + 3, SLOT_TOP + 6, ARROW_WIDTH, 12)


func _can_scroll_left() -> bool:
	return _first_slot > 0


func _can_scroll_right() -> bool:
	return _first_slot + SLOT_COUNT < GameState.inventory.size()


func _slot_at(local: Vector2) -> int:
	for index in SLOT_COUNT:
		if _slot_rect(index).grow(1.0).has_point(local):
			return index
	return -1


func _item_in_slot(slot: int) -> String:
	var index := _first_slot + slot
	if slot < 0 or index >= GameState.inventory.size():
		return ""
	return GameState.inventory[index]


func _place_bar(animate: bool) -> void:
	var screen := get_viewport().get_visible_rect().size
	var x := floorf((screen.x - _bar.size.x) * 0.5)
	var y := screen.y - BAR_HEIGHT if _open else screen.y  # closed: fully off screen
	_lip.position = Vector2(x, screen.y - LIP_HEIGHT)
	_lip.mouse_filter = Control.MOUSE_FILTER_IGNORE if _open else Control.MOUSE_FILTER_STOP
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	if not animate:
		_bar.position = Vector2(x, y)
		return
	_slide_tween = create_tween()
	_slide_tween.tween_property(_bar, "position", Vector2(x, y), SLIDE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _set_open(open: bool) -> void:
	if open == _open:
		return
	_open = open
	if not open:
		_pinned = false
		_peek_timer = 0.0
	_place_bar(true)
	_update_info()


# --- Input --------------------------------------------------------------------

func _on_bar_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	_bar.accept_event()
	if not _open:
		_set_open(true)
		return
	var local := _bar.get_local_mouse_position()
	if _icon_rect().grow(2.0).has_point(local):
		toggle_pinned()
		return
	if _left_arrow_rect().grow(2.0).has_point(local) and _can_scroll_left():
		_first_slot -= 1
		_bar.queue_redraw()
		return
	if _right_arrow_rect().grow(2.0).has_point(local) and _can_scroll_right():
		_first_slot += 1
		_bar.queue_redraw()
		return
	var item := _item_in_slot(_slot_at(local))
	if item.is_empty():
		deselect()  # empty space puts the held item back
	elif _selected.is_empty():
		select(item)
	elif _selected == item:
		deselect()
	else:
		var held := _selected
		deselect()
		combine(held, item)


func _on_inventory_changed() -> void:
	if not _selected.is_empty() and not GameState.has_item(_selected):
		deselect()
	_first_slot = clampi(_first_slot, 0, maxi(0, GameState.inventory.size() - SLOT_COUNT))
	_bar.queue_redraw()
	_update_info()


func _on_item_added(item_id: String) -> void:
	var index := GameState.inventory.find(item_id)
	if index >= _first_slot + SLOT_COUNT:
		_first_slot = index - SLOT_COUNT + 1
	_flash_item = item_id
	_flash_timer = FLASH_TIME
	if visible:
		_peek_timer = PEEK_TIME
		_set_open(true)


# --- Drawing ------------------------------------------------------------------

func _draw_bar() -> void:
	var size := _bar.size
	# Terracotta body with a dark outline and a light top edge.
	_bar.draw_rect(Rect2(Vector2.ZERO, size), COLOR_OUTLINE)
	_bar.draw_rect(Rect2(1, 1, size.x - 2, size.y - 1), COLOR_TERRACOTTA)
	_bar.draw_rect(Rect2(1, 1, size.x - 2, 1), COLOR_TERRACOTTA_LIGHT)
	for x in range(4, int(size.x) - 4, 6):  # a little meander dot pattern on the lip
		_bar.draw_rect(Rect2(x, 3, 2, 1), COLOR_TERRACOTTA_DARK)
	# Parchment strip behind the slots.
	var strip := Rect2(SLOTS_LEFT - 2, SLOT_TOP - 2, SLOT_COUNT * (SLOT_SIZE + SLOT_GAP) - SLOT_GAP + 4, SLOT_SIZE + 4)
	_bar.draw_rect(strip.grow(1.0), COLOR_OUTLINE)
	_bar.draw_rect(strip, COLOR_PARCHMENT)
	_bar.draw_texture(_icon_texture, ICON_POSITION)

	var flash_on := _flash_timer > 0.0 and (floori(_flash_timer * 8.0) % 2) == 0
	for slot in SLOT_COUNT:
		var rect := _slot_rect(slot)
		_bar.draw_rect(rect, COLOR_SLOT)
		_bar.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), COLOR_SLOT_SHADOW)
		_bar.draw_rect(Rect2(rect.position, Vector2(1, rect.size.y)), COLOR_SLOT_SHADOW)
		var item := _item_in_slot(slot)
		if item.is_empty():
			continue
		var icon := GameData.get_item_icon(item)
		var icon_position := (rect.position + (rect.size - icon.get_size()) * 0.5).floor()
		_bar.draw_texture(icon, icon_position)
		if item == _selected:
			_bar.draw_rect(rect.grow(1.0), COLOR_SELECTED, false, 1.0)
			_bar.draw_rect(rect.grow(2.0), COLOR_OUTLINE, false, 1.0)
		elif slot == _hovered_slot or (item == _flash_item and flash_on):
			_bar.draw_rect(rect.grow(1.0), COLOR_HOVER, false, 1.0)

	if _can_scroll_left():
		_draw_arrow(_left_arrow_rect(), true)
	if _can_scroll_right():
		_draw_arrow(_right_arrow_rect(), false)


func _draw_arrow(rect: Rect2, left: bool) -> void:
	for column in int(rect.size.x):
		var height := (column + 1) * 2 if left else (int(rect.size.x) - column) * 2
		height = mini(height, int(rect.size.y))
		var top := rect.position.y + floorf((rect.size.y - height) * 0.5)
		_bar.draw_rect(Rect2(rect.position.x + column, top, 1, height), COLOR_PARCHMENT)


## The name-and-description box above the hovered item (or the "empty" note).
func _update_info() -> void:
	var item := get_hovered_item()
	var text := ""
	if not item.is_empty():
		text = "%s\n%s" % [GameData.get_item_name(item), GameData.get_item_description(item)]
	elif _open and _hovered_slot >= 0 and GameState.inventory.is_empty():
		text = GameData.get_ui_text("satchel", "empty")
	_info.visible = not text.is_empty()
	if text.is_empty():
		return
	_info_label.text = text
	_info.reset_size()
	var slot_rect := _slot_rect(maxi(_hovered_slot, 0))
	var bar_top := get_viewport().get_visible_rect().size.y - BAR_HEIGHT
	var screen_width := get_viewport().get_visible_rect().size.x
	var x := _bar.position.x + slot_rect.get_center().x - _info.size.x * 0.5
	_info.position = Vector2(
		roundf(clampf(x, 4.0, screen_width - _info.size.x - 4.0)),
		roundf(bar_top - _info.size.y - 2.0)
	)
