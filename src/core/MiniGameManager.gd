class_name MiniGameManager
extends CanvasLayer
## Launches mini-games as a modal overlay on CanvasLayer 30 (overlays, CLAUDE.md
## section 3). One lives in the persistent GameUI (GameUI.minigames).
##
## [codeblock]
## SceneRouter.get_ui().open_minigame("ch1_vase_reconstruction")
## [/codeblock]
##
## - The mini-game's record comes from data/chN/minigames.json (GameData). Its
##   scene is scenes/minigames/<scene>.tscn, a [MiniGame].
## - While it is open, the room ignores clicks (GameUI.is_modal_open()), Itaios
##   stops walking and Melo comes back to his side, and the satchel is hidden.
## - When the puzzle is solved: the record's sets_flag is set and its
##   consumes_item leaves the satchel straight away. When the player presses
##   Continue: the overlay closes, the record's gives_clue and gives_myth are
##   awarded (with HUD notes), [signal completed] is emitted, and the
##   follow-up conversation starts.
## - Leaving early (Leave, Esc, a room change) keeps the pieces where they are
##   for the rest of the session ([method get_saved_progress]).

## Emitted when a mini-game opens.
signal opened
## Emitted when it closes, for any reason.
signal closed
## Emitted after a solved mini-game closes, just before its follow-up starts.
signal completed(minigame_id: String)

var _root: Control
var _game: MiniGame
var _minigame_id: String = ""
var _progress: Dictionary = {}  # minigame_id -> progress Dictionary


func _ready() -> void:
	layer = 30
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	GameState.state_reset.connect(forget_progress)
	visible = false


# --- Public API -----------------------------------------------------------------

## Opens the mini-game [param minigame_id]. Returns false (with a red error for
## an unknown ID) if it cannot open.
func launch(minigame_id: String) -> bool:
	if not GameData.has_minigame(minigame_id):
		push_error("MiniGameManager: no mini-game '%s' in any data/chN/minigames.json." % minigame_id)
		return false
	close()
	var record := GameData.get_minigame(minigame_id)
	var scene := load(String(record["scene_path"])) as PackedScene  # a scene, not art or audio
	var game: MiniGame = scene.instantiate() as MiniGame if scene != null else null
	if game == null:
		push_error("MiniGameManager: '%s' is not a MiniGame scene." % record["scene_path"])
		return false
	_pause_room()
	_game = game
	_minigame_id = minigame_id
	_game.solved.connect(_on_solved)
	_game.continue_requested.connect(_finish)
	_game.leave_requested.connect(close)
	_root.add_child(_game)
	visible = true
	_game.begin(record, _progress.get(minigame_id, {}))
	print("[MiniGame] Opened '%s'." % minigame_id)
	opened.emit()
	return true


## Closes the open mini-game. If it was not finished, its progress is kept for
## next time; if it was, its rewards and follow-up still happen.
func close() -> void:
	if _game == null:
		return
	if _game.is_solved():
		_finish()
		return
	_progress[_minigame_id] = _game.get_progress()
	print("[MiniGame] Left '%s' (progress kept)." % _minigame_id)
	_remove_game()


## True while a mini-game is on screen.
func is_open() -> bool:
	return _game != null


## The open mini-game, or null.
func get_game() -> MiniGame:
	return _game


## The ID of the open mini-game ("" if none).
func get_minigame_id() -> String:
	return _minigame_id if _game != null else ""


## True once [param minigame_id]'s sets_flag is set.
func is_completed(minigame_id: String) -> bool:
	var flag := String(GameData.get_minigame(minigame_id).get("sets_flag", ""))
	return not flag.is_empty() and GameState.is_flag_set(flag)


## The progress kept for [param minigame_id] ({} if none).
func get_saved_progress(minigame_id: String) -> Dictionary:
	return _progress.get(minigame_id, {})


## Forgets kept progress (all mini-games when [param minigame_id] is empty).
func forget_progress(minigame_id: String = "") -> void:
	if minigame_id.is_empty():
		_progress.clear()
	else:
		_progress.erase(minigame_id)


## Every unfinished mini-game's kept progress (minigame_id -> progress), with the
## open one's current state. SaveManager saves it (Stage 6).
func get_all_progress() -> Dictionary:
	var all := _progress.duplicate(true)
	if _game != null and not _game.is_solved():
		all[_minigame_id] = _game.get_progress()
	return all


## Replaces the kept progress with [param all] (from a save file, or {} for a
## new game).
func set_all_progress(all: Dictionary) -> void:
	_progress.clear()
	for minigame_id: Variant in all:
		if typeof(all[minigame_id]) == TYPE_DICTIONARY and not GameData.get_minigame(String(minigame_id)).is_empty():
			_progress[String(minigame_id)] = all[minigame_id]


## The SmartCursor verb for the open mini-game.
func get_cursor_verb() -> StringName:
	return _game.get_cursor_verb() if _game != null else SmartCursor.VERB_DEFAULT


## The SmartCursor label for the open mini-game.
func get_hover_label() -> String:
	return _game.get_hover_label() if _game != null else ""


# --- Internals ------------------------------------------------------------------

## Records the result the moment the puzzle is solved.
func _on_solved() -> void:
	var record := GameData.get_minigame(_minigame_id)
	print("[MiniGame] Solved '%s'." % _minigame_id)
	var flag := String(record.get("sets_flag", ""))
	if not flag.is_empty():
		GameState.set_flag(flag, true)
	var item_id := String(record.get("consumes_item", ""))
	if not item_id.is_empty():
		GameState.remove_item(item_id)
	_progress.erase(_minigame_id)
	AchievementManager.record(AchievementManager.STAT_MINIGAMES_SOLVED, _minigame_id)
	SaveManager.notify_puzzle_solved("minigame " + _minigame_id)


## Closes a solved mini-game and hands out its rewards and follow-up.
func _finish() -> void:
	if _game == null:
		return
	var minigame_id := _minigame_id
	var record := GameData.get_minigame(minigame_id)
	_remove_game()
	var ui := SceneRouter.get_ui()
	var clue_id := String(record.get("gives_clue", ""))
	if not clue_id.is_empty():
		if ui != null:
			ui.award_clue(clue_id)
		else:
			GameState.add_clue(clue_id)
	var myth_id := String(record.get("gives_myth", ""))
	if not myth_id.is_empty():
		if ui != null:
			ui.award_myth(myth_id)
		else:
			GameState.unlock_myth(myth_id)
	completed.emit(minigame_id)
	var conversation := String(record.get("follow_up_conversation", ""))
	if not conversation.is_empty() and not SceneRouter.is_transitioning() and not DialogueManager.is_active():
		DialogueManager.start(conversation)


func _remove_game() -> void:
	var game := _game
	_game = null
	_minigame_id = ""
	visible = false
	if is_instance_valid(game):
		_root.remove_child(game)
		game.queue_free()
	closed.emit()


## Itaios stops where he is and Melo comes back to his side.
func _pause_room() -> void:
	var room := SceneRouter.get_current_room()
	if room == null:
		return
	room.itaios.stop()
	room.melo.follow(room.itaios)
