@tool
class_name Hotspot
extends Area2D
## Something in a room the partners can interact with.
##
## Clicking a hotspot walks Itaios to its walk marker (or flies Melo there for
## MELO_REACH), then BaseRoom calls [method interact], which does the action
## below and plays the hotspot's lines from data/chN/rooms.json as subtitles.
##
## | interaction_type | Cursor    | What happens on arrival                          |
## | EXAMINE          | Look      | Plays its lines                                  |
## | PICKUP           | Pick Up   | Gives gives_item_id, plays its lines             |
## | USE_TARGET       | Use       | With required_item_id held: "success" lines      |
## | TALK             | Talk      | Starts conversation_id, or plays its lines       |
## | GAG_CLICKPOINT   | Use       | Hops and wobbles linked_visuals + funny lines    |
## | MELO_REACH       | Send Melo | Melo flies there, sparkles, gives an item/clue   |
## |                  |           | or starts conversation_id                        |
## | INSPECT_ZOOM     | Inspect   | Opens Potter's Eye on inspection_id              |
## | DOOR             | Go To     | SceneRouter fades to target_room_id              |
##
## Any type can also give a clue (gives_clue_id) and, since Stage 7, a Myth &
## History entry (gives_myth_id). has_mythic_magic marks real magic for Melo's
## Driada Sense (BaseRoom.use_driada_sense).
## Stage 5: any type but DOOR can also play a storybook flashback after its lines
## (flashback_id), or open a mini-game (minigame_id) on a click, or when its
## required_item_id is used on it (Stage 8: see minigame_id for "success" lines).
## Stage 7: an EXAMINE with a conversation_id starts that conversation, like a
## TALK. Using a satchel item on a TALK or EXAMINE hotspot whose conversation has
## an "item_starts" entry for that item starts the conversation there (a trade).
## When Melo's Driada Sense reaches a hotspot it sets sensed_flag, records
## sensed_clue_id and, the first time, plays the hotspot's "sensed" lines.
##
## Using a held satchel item on any hotspot that does not want it plays its
## "wrong_item" lines, or the chapter's witty fallback lines.
## Repeated clicks play the next beat of lines each time (see GameData).
##
## Setup: give it a CollisionShape2D or CollisionPolygon2D child for its
## clickable area, put its origin on the object's centre (both partners turn to
## face it), and set walk_marker_offset (shown in the editor as a small marker).
## The enum values are saved in scenes as numbers: only ever add new types at the end.

## Emitted after [method interact] has run its action.
signal interacted(partner: Node2D, held_item_id: String)

enum InteractionType { EXAMINE, PICKUP, USE_TARGET, TALK, GAG_CLICKPOINT, MELO_REACH, INSPECT_ZOOM, DOOR }

## Physics layer 2 ("hotspots" in Project Settings > Layer Names > 2D Physics).
const COLLISION_LAYER := 2
## Cursor verb for each interaction type.
const CURSOR_VERBS := {
	InteractionType.EXAMINE: SmartCursor.VERB_LOOK,
	InteractionType.PICKUP: SmartCursor.VERB_PICK_UP,
	InteractionType.USE_TARGET: SmartCursor.VERB_USE,
	InteractionType.TALK: SmartCursor.VERB_TALK,
	InteractionType.GAG_CLICKPOINT: SmartCursor.VERB_USE,
	InteractionType.MELO_REACH: SmartCursor.VERB_SEND_MELO,
	InteractionType.INSPECT_ZOOM: SmartCursor.VERB_INSPECT,
	InteractionType.DOOR: SmartCursor.VERB_GO_TO,
}
## The gag animation: whole-pixel offsets played in order (a hop, then a wobble).
const GAG_FRAMES: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(0, -3), Vector2i(0, -4), Vector2i(0, -3), Vector2i(0, -1), Vector2i(0, 0),
	Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 0),
]
const GAG_DURATION := 0.66
const ITEM_GET_SOUND := "res://audio/sfx/ui_item_get.ogg"
const _MARKER_COLOR_ITAIOS := Color(1.0, 0.62, 0.3)
const _MARKER_COLOR_MELO := Color(0.6, 0.85, 0.3)

## Snake_case ID, unique across all chapters (CLAUDE.md section 10). Its name,
## lines and sound come from this ID's entry in data/chN/rooms.json.
@export var hotspot_id: String = ""
## Name in the cursor label ("Look at <name>"). Leave EMPTY to use the name from
## rooms.json (player-facing text belongs in data/). A DOOR without a name uses
## its target room's name.
@export var display_name: String = ""
## What clicking it does (see the table above).
@export var interaction_type: InteractionType = InteractionType.EXAMINE:
	set(value):
		interaction_type = value
		queue_redraw()
## Where Itaios stands to interact (or where Melo flies for MELO_REACH),
## relative to this hotspot. (0, 0) = the floor point closest to the hotspot.
@export var walk_marker_offset: Vector2 = Vector2.ZERO:
	set(value):
		walk_marker_offset = value
		queue_redraw()
## USE_TARGET: the satchel item that works here.
@export var required_item_id: String = ""
## DOOR: the room ID to go to.
@export var target_room_id: String = ""
## The action only works once this flag is set; until then its "locked" lines
## play. Start with "!" to mean "only while the flag is NOT set". Empty = always.
@export var required_flag: String = ""
## The hotspot (and its linked_visuals) disappears while this flag is set.
## Start with "!" to hide it UNTIL the flag is set. Empty = never hidden.
@export var hide_when_flag: String = ""
## Stage 9: the hotspot (and its linked_visuals) is also hidden UNTIL this flag
## condition holds. Together with hide_when_flag, something can appear at one
## step of the story and disappear at a later one. Empty = no such condition.
@export var show_when_flag: String = ""
## TALK (and since Stage 7 EXAMINE): the conversation to start on arrival
## (data/chN/dialogue/<id>.json, run by DialogueManager). Empty = play this
## hotspot's lines as subtitles.
@export var conversation_id: String = ""
## Real mythic magic (Eris's meddling, not a mortal fake). Melo's Driada Sense
## outlines it in purple and gold, plays the magic chime and Melo's bark, and
## sets magic_sensed_flag.
@export var has_mythic_magic: bool = false
## INSPECT_ZOOM: the Potter's Eye close-up to open (data/chN/inspections.json).
## Empty = it acts like EXAMINE.
@export var inspection_id: String = ""
## A storybook flashback (data/chN/flashbacks.json) that opens after this
## hotspot's lines, until it has been watched. After that the "done" lines play
## (if there are any). Any type except DOOR. (Stage 5)
@export var flashback_id: String = ""
## A mini-game (data/chN/minigames.json). With a required_item_id, using that
## item here opens it; without one, a normal click does. Any type except DOOR.
## (Stage 5) Since Stage 8, with a sets_flag and "success" lines too: the first
## use says those lines before the mini-game opens, and once sets_flag is set a
## normal click reopens the mini-game until it is solved.
@export var minigame_id: String = ""

@export_group("More")
## PICKUP or MELO_REACH: the item put in the satchel.
@export var gives_item_id: String = ""
## A clue (data/chN/clues.json) recorded in the Detective Scroll the first time
## the action succeeds, with a "new clue" note. Any type except DOOR.
@export var gives_clue_id: String = ""
## Flag set when Melo's Driada Sense finds this hotspot's mythic magic.
@export var magic_sensed_flag: String = ""
## Flag set to true after a successful interaction (a pickup, the right item, a
## door...). With hide_when_flag set to the same flag, a pickup vanishes once taken.
## Once set, the "done" lines play instead of "default" (if the hotspot has any).
@export var sets_flag: String = ""
## USE_TARGET: the required item leaves the satchel when it is used here.
@export var consumes_required_item: bool = true
## DOOR: which EntryMarker to arrive at. Empty = the marker named after this room.
@export var target_entry_id: String = ""
## Nodes drawn for this object (for example its blockout polygons or a prop sprite).
## They hide together with the hotspot, and GAG_CLICKPOINT animates them.
@export var linked_visuals: Array[NodePath] = []
## When hotspots overlap, the highest hover_priority wins.
@export var hover_priority: int = 0
## A Myth & History entry (data/chN/myths.json) unlocked, with a "new story"
## note, the first time the action succeeds. Any type except DOOR. (Stage 7)
@export var gives_myth_id: String = ""
## Flag set the first time Melo's Driada Sense reaches this hotspot, magic or
## not. The hotspot's "sensed" lines play then, once. (Stage 7)
@export var sensed_flag: String = ""
## A clue recorded the first time Melo's Driada Sense reaches this hotspot. (Stage 7)
@export var sensed_clue_id: String = ""

var _active: bool = true
var _visual_bases: Dictionary = {}  # Node2D -> its resting position
var _gag_tween: Tween


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	collision_layer = 1 << (COLLISION_LAYER - 1)
	collision_mask = 0
	monitoring = false
	input_pickable = false  # BaseRoom finds hotspots with a point query instead
	for node: Node2D in _get_linked_visuals():
		_visual_bases[node] = node.position
	if display_name.is_empty():
		display_name = _name_from_data()
	if not hotspot_id.is_empty() and not GameData.has_hotspot(hotspot_id):
		push_error("Hotspot '%s' (%s) has no entry in any data/chN/rooms.json." % [hotspot_id, get_path()])
	if not inspection_id.is_empty() and not GameData.has_inspection(inspection_id):
		push_error("Hotspot '%s': inspection_id '%s' is not in any data/chN/inspections.json." % [hotspot_id, inspection_id])
	if not gives_clue_id.is_empty() and not GameData.has_clue(gives_clue_id):
		push_error("Hotspot '%s': gives_clue_id '%s' is not in any data/chN/clues.json." % [hotspot_id, gives_clue_id])
	if not sensed_clue_id.is_empty() and not GameData.has_clue(sensed_clue_id):
		push_error("Hotspot '%s': sensed_clue_id '%s' is not in any data/chN/clues.json." % [hotspot_id, sensed_clue_id])
	if not gives_myth_id.is_empty() and not GameData.has_myth(gives_myth_id):
		push_error("Hotspot '%s': gives_myth_id '%s' is not in any data/chN/myths.json." % [hotspot_id, gives_myth_id])
	if not flashback_id.is_empty() and not GameData.has_flashback(flashback_id):
		push_error("Hotspot '%s': flashback_id '%s' is not in any data/chN/flashbacks.json." % [hotspot_id, flashback_id])
	if not minigame_id.is_empty() and not GameData.has_minigame(minigame_id):
		push_error("Hotspot '%s': minigame_id '%s' is not in any data/chN/minigames.json." % [hotspot_id, minigame_id])
	if not required_item_id.is_empty() and not GameData.has_item(required_item_id):
		push_error("Hotspot '%s': required_item_id '%s' is not in any data/chN/items.json." % [hotspot_id, required_item_id])
	GameState.flags_changed.connect(_on_flags_changed)
	refresh_state()


# --- Queries ------------------------------------------------------------------

## The SmartCursor verb shown when hovering this hotspot.
func get_cursor_verb() -> StringName:
	return CURSOR_VERBS.get(interaction_type, SmartCursor.VERB_LOOK)


## False while hide_when_flag hides it: it cannot be hovered or clicked.
func is_active() -> bool:
	return _active


## True if Melo, not Itaios, goes to this hotspot.
func is_melo_reach() -> bool:
	return interaction_type == InteractionType.MELO_REACH


## True for an INSPECT_ZOOM that opens a Potter's Eye close-up.
func opens_potters_eye() -> bool:
	return interaction_type == InteractionType.INSPECT_ZOOM and GameData.has_inspection(inspection_id)


## Where Itaios walks to (or Melo flies to), in world coordinates.
func get_walk_point() -> Vector2:
	return global_position + walk_marker_offset


## A point just above the object, where lines by other speakers appear.
func get_head_position() -> Vector2:
	var top := INF
	for child: Node in get_children():
		if child is CollisionShape2D and (child as CollisionShape2D).shape != null:
			var shape_node := child as CollisionShape2D
			top = minf(top, shape_node.position.y + shape_node.shape.get_rect().position.y)
		elif child is CollisionPolygon2D:
			var polygon_node := child as CollisionPolygon2D
			for point: Vector2 in polygon_node.polygon:
				top = minf(top, polygon_node.position.y + point.y)
	if top == INF:
		top = -8.0
	return global_position + Vector2(0.0, top)


# --- Interaction --------------------------------------------------------------

## Does this hotspot's action. Called by BaseRoom once [param partner] (Itaios,
## or Melo for MELO_REACH) has arrived. [param held_item_id] is the satchel item
## the player was holding when they clicked ("" for none).
func interact(room: BaseRoom, partner: Node2D, held_item_id: String = "") -> void:
	var finished := Callable()
	if partner == room.melo:
		finished = room.return_melo  # she flies back to Itaios when her lines end

	if not held_item_id.is_empty():
		_use_item(room, held_item_id, finished)
	elif not GameState.check_condition(required_flag):
		_say(room, GameData.LINES_LOCKED, finished)
	else:
		_do_action(room, finished)
	interacted.emit(partner, held_item_id)


## Plays the gag: linked_visuals hop and wobble, in whole pixels.
func play_gag() -> void:
	if _gag_tween != null and _gag_tween.is_valid():
		_gag_tween.kill()
	_gag_tween = create_tween()
	_gag_tween.tween_method(_apply_gag_frame, 0.0, 1.0, GAG_DURATION)
	_gag_tween.tween_callback(_apply_gag_offset.bind(Vector2i.ZERO))


## Called by Driada Sense when it finds this hotspot's mythic magic: sets
## magic_sensed_flag. Returns true the first time.
func mark_magic_sensed() -> bool:
	if magic_sensed_flag.is_empty() or GameState.is_flag_set(magic_sensed_flag):
		return false
	GameState.set_flag(magic_sensed_flag, true)
	return true


## Called by Driada Sense when its ring reaches this hotspot (Stage 7): sets
## sensed_flag and records sensed_clue_id. Returns true the first time
## sensed_flag is set (false if it has no sensed_flag).
func mark_sensed() -> bool:
	_give_clue_once(sensed_clue_id)
	if sensed_flag.is_empty() or GameState.is_flag_set(sensed_flag):
		return false
	GameState.set_flag(sensed_flag, true)
	return true


## True if Driada Sense should play this hotspot's "sensed" lines (Stage 7).
func has_sensed_lines() -> bool:
	return not GameData.get_hotspot_beats(hotspot_id, GameData.LINES_SENSED).is_empty()


## Re-checks hide_when_flag. Runs by itself whenever a flag changes.
func refresh_state() -> void:
	var gone := not hide_when_flag.strip_edges().is_empty() and GameState.check_condition(hide_when_flag)
	if not show_when_flag.strip_edges().is_empty() and not GameState.check_condition(show_when_flag):
		gone = true
	_active = not gone
	collision_layer = 0 if gone else 1 << (COLLISION_LAYER - 1)
	# A linked blockout prop also stays hidden once the room has real art (Stage 8).
	var room := owner as BaseRoom
	var blockout_shown := room == null or room.is_blockout_shown()
	for node: Node2D in _visual_bases:
		node.visible = not gone and (blockout_shown or not node.is_in_group(BaseRoom.BLOCKOUT_GROUP))


func _do_action(room: BaseRoom, finished: Callable) -> void:
	var already_done := not sets_flag.is_empty() and GameState.is_flag_set(sets_flag)
	if _opens_minigame_on_click() or _reopens_minigame(already_done):
		_give_clue()
		_mark_done()
		if finished.is_valid():
			finished.call()
		var minigame_ui := SceneRouter.get_ui()
		if minigame_ui != null:
			minigame_ui.open_minigame(minigame_id)
		return
	var plays_flashback := _has_unseen_flashback()
	if not flashback_id.is_empty() and GameData.is_flashback_seen(flashback_id):
		already_done = true
	match interaction_type:
		InteractionType.DOOR:
			if target_room_id.is_empty():
				push_error("Hotspot '%s' is a DOOR without a target_room_id." % hotspot_id)
				return
			_mark_done()
			var entry := target_entry_id if not target_entry_id.is_empty() else room.room_id
			SceneRouter.go_to_room(target_room_id, entry)
			return
		InteractionType.TALK, InteractionType.EXAMINE:
			if not conversation_id.is_empty():
				_give_clue()
				_mark_done()
				if finished.is_valid():
					finished.call()
				DialogueManager.start(conversation_id)
				return
		InteractionType.MELO_REACH:
			room.celebrate_melo()  # a little flutter and a burst of sparkles
			# Like PICKUP: once its sets_flag is set, nothing is given again (Stage 7).
			if not already_done and not gives_item_id.is_empty() and GameState.add_item(gives_item_id):
				_play_sound(ITEM_GET_SOUND)
			if not conversation_id.is_empty():
				_give_clue()
				_mark_done()
				room.return_melo()
				DialogueManager.start(conversation_id)
				return
		InteractionType.PICKUP:
			# Once its sets_flag is set, a pickup that is still there gives nothing more.
			if not already_done and not gives_item_id.is_empty() and GameState.add_item(gives_item_id):
				_play_sound(ITEM_GET_SOUND)
		InteractionType.GAG_CLICKPOINT:
			play_gag()
			_play_sound(GameData.get_hotspot_sfx_path(hotspot_id))
		InteractionType.INSPECT_ZOOM:
			var ui := SceneRouter.get_ui()
			if opens_potters_eye() and ui != null:
				_give_clue()
				_mark_done()
				if finished.is_valid():
					finished.call()
				ui.open_potters_eye(inspection_id)
				return
	if not _waits_for_item():
		_give_clue()
		_mark_done()  # a USE_TARGET is only done once its item is used on it
	var situation := GameData.LINES_DEFAULT
	if already_done and not GameData.get_hotspot_beats(hotspot_id, GameData.LINES_DONE).is_empty():
		situation = GameData.LINES_DONE
	if plays_flashback:
		_say(room, situation, _open_flashback.bind(finished))
	else:
		_say(room, situation, finished)


func _use_item(room: BaseRoom, item_id: String, finished: Callable) -> void:
	if not minigame_id.is_empty() and item_id == required_item_id and interaction_type != InteractionType.DOOR:
		if not GameState.check_condition(required_flag):
			_say(room, GameData.LINES_LOCKED, finished)
			return
		# Stage 8: the first time, a hotspot with "success" lines and a sets_flag
		# says them (using the item up if consumes_required_item) before it opens.
		if _says_success_before_minigame():
			if consumes_required_item:
				GameState.remove_item(item_id)
			_give_clue()
			_mark_done()
			SaveManager.notify_puzzle_solved("use " + hotspot_id)
			_say(room, GameData.LINES_SUCCESS, _open_minigame.bind(finished))
			return
		_open_minigame(finished)
		return
	if _starts_conversation_with(item_id):
		if finished.is_valid():
			finished.call()
		DialogueManager.start_with_item(conversation_id, item_id)
		return
	if interaction_type == InteractionType.USE_TARGET and item_id == required_item_id:
		if not GameState.check_condition(required_flag):
			_say(room, GameData.LINES_LOCKED, finished)
			return
		if consumes_required_item:
			GameState.remove_item(item_id)
		_give_clue()
		_mark_done()
		SaveManager.notify_puzzle_solved("use " + hotspot_id)
		_say(room, GameData.LINES_SUCCESS, finished)
		return
	if GameData.get_hotspot_beats(hotspot_id, GameData.LINES_WRONG_ITEM).is_empty():
		room.say_fallback(GameData.FALLBACK_ITEM_ON_HOTSPOT, self, finished)
	else:
		_say(room, GameData.LINES_WRONG_ITEM, finished)


func _say(room: BaseRoom, situation: String, finished: Callable) -> void:
	var beats := GameData.get_hotspot_beats(hotspot_id, situation)
	room.say_next("%s:%s" % [hotspot_id, situation], beats, self, finished)


## True if using [param item_id] here starts this hotspot's conversation at the
## conversation's "item_starts" node for that item (Stage 7).
func _starts_conversation_with(item_id: String) -> bool:
	if conversation_id.is_empty():
		return false
	if interaction_type != InteractionType.TALK and interaction_type != InteractionType.EXAMINE:
		return false
	return DialogueManager.has_item_start(conversation_id, item_id)


## True for a USE_TARGET that needs an item: clicking it empty-handed does not
## complete it.
func _waits_for_item() -> bool:
	return interaction_type == InteractionType.USE_TARGET and not required_item_id.is_empty()


## True if a normal click opens this hotspot's mini-game (it has no required item).
func _opens_minigame_on_click() -> bool:
	return not minigame_id.is_empty() and required_item_id.is_empty() and interaction_type != InteractionType.DOOR


## Stage 8: true for a hotspot whose required item opens its mini-game, once its
## sets_flag is set (the item was used on it) and the mini-game is not solved yet:
## a plain click then reopens the mini-game, so the item is not needed again.
## A hotspot without a sets_flag (Chapter 1's workbench) never does this.
func _reopens_minigame(already_done: bool) -> bool:
	if not already_done or minigame_id.is_empty() or required_item_id.is_empty():
		return false
	if interaction_type == InteractionType.DOOR:
		return false
	var solved_flag := String(GameData.get_minigame(minigame_id).get("sets_flag", ""))
	return solved_flag.is_empty() or not GameState.is_flag_set(solved_flag)


## Stage 8: true the first time the required item is used on a mini-game hotspot
## that has "success" lines and a sets_flag (not set yet).
func _says_success_before_minigame() -> bool:
	if sets_flag.is_empty() or GameState.is_flag_set(sets_flag):
		return false
	return not GameData.get_hotspot_beats(hotspot_id, GameData.LINES_SUCCESS).is_empty()


## Lets the partner go, then opens this hotspot's mini-game.
func _open_minigame(finished: Callable) -> void:
	if finished.is_valid():
		finished.call()
	var ui := SceneRouter.get_ui()
	if ui != null and is_inside_tree():
		ui.open_minigame(minigame_id)


## True if this hotspot's flashback should play after its lines (not watched yet).
func _has_unseen_flashback() -> bool:
	return not flashback_id.is_empty() and interaction_type != InteractionType.DOOR \
		and GameData.has_flashback(flashback_id) and not GameData.is_flashback_seen(flashback_id)


## After the lead-in lines: opens the flashback, then lets the partner go.
func _open_flashback(finished: Callable) -> void:
	if finished.is_valid():
		finished.call()
	var ui := SceneRouter.get_ui()
	if ui != null and is_inside_tree():
		ui.open_flashback(flashback_id)


func _mark_done() -> void:
	if not sets_flag.is_empty():
		GameState.set_flag(sets_flag, true)


## Records gives_clue_id (once), with GameUI's "new clue" note and sound, and
## since Stage 7 unlocks gives_myth_id (once) with its "new story" note.
func _give_clue() -> void:
	_give_clue_once(gives_clue_id)
	if gives_myth_id.is_empty() or GameState.myths.has(gives_myth_id):
		return
	var ui := SceneRouter.get_ui()
	if ui != null:
		ui.award_myth(gives_myth_id)
	else:
		GameState.unlock_myth(gives_myth_id)


func _give_clue_once(clue_id: String) -> void:
	if clue_id.is_empty() or GameState.has_clue(clue_id):
		return
	var ui := SceneRouter.get_ui()
	if ui != null:
		ui.award_clue(clue_id)
	else:
		GameState.add_clue(clue_id)


func _play_sound(path: String) -> void:
	var ui := SceneRouter.get_ui()
	if ui != null and not path.is_empty():
		ui.play_sound(path)


func _name_from_data() -> String:
	var data_name := GameData.get_hotspot_name(hotspot_id)
	if data_name.is_empty() and interaction_type == InteractionType.DOOR and not target_room_id.is_empty():
		data_name = GameData.get_room_name(target_room_id)
	return data_name


func _get_linked_visuals() -> Array[Node2D]:
	var result: Array[Node2D] = []
	for path: NodePath in linked_visuals:
		var node := get_node_or_null(path) as Node2D
		if node == null:
			push_error("Hotspot '%s': linked visual '%s' is not a Node2D in this room." % [hotspot_id, path])
		else:
			result.append(node)
	return result


func _apply_gag_frame(progress: float) -> void:
	var index := mini(floori(progress * GAG_FRAMES.size()), GAG_FRAMES.size() - 1)
	_apply_gag_offset(GAG_FRAMES[index])


func _apply_gag_offset(offset: Vector2i) -> void:
	for node: Node2D in _visual_bases:
		if is_instance_valid(node):
			var base: Vector2 = _visual_bases[node]
			node.position = base + Vector2(offset)


func _on_flags_changed(_flag_name: String, _value: Variant) -> void:
	refresh_state()


# --- Editor -------------------------------------------------------------------

func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var color := _MARKER_COLOR_MELO if interaction_type == InteractionType.MELO_REACH else _MARKER_COLOR_ITAIOS
	draw_dashed_line(Vector2.ZERO, walk_marker_offset, Color(color, 0.6), 1.0, 3.0)
	draw_rect(Rect2(walk_marker_offset - Vector2(3, 1), Vector2(6, 2)), color)
	draw_rect(Rect2(walk_marker_offset - Vector2(1, 5), Vector2(2, 4)), color)
