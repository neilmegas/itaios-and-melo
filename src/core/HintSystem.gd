class_name HintSystem
extends RefCounted
## Melo's 3-tier hints, driven by data/chN/hints.json and GameState's flags.
##
## The current objective is the first one in the chapter's file whose
## "available_when" conditions all hold and whose "done_when" conditions do not
## all hold yet. Each hint request gives that objective's next tier:
##   tier 1 = a playful nudge, tier 2 = a mythology clue, tier 3 = the clear next step.
## Once tier 3 has been given it is repeated (the clearest help stays available).
##
## Progress puts the hints back to tier 1: any flag changing, a new clue, a new
## item, a state reset, or the current objective changing.
## GameUI owns one of these, so the count is remembered across rooms.

## Emitted when the number of hints given for the current objective changes
## (0 to 3; it goes back to 0 when progress is made).
signal hints_given_changed(given: int)

var _given: int = 0
var _objective_id: String = ""


func _init() -> void:
	GameState.flags_changed.connect(_on_progress.unbind(2))
	GameState.clues_changed.connect(_on_progress)
	GameState.item_added.connect(_on_progress.unbind(1))
	GameState.state_reset.connect(_on_progress)
	_objective_id = String(get_current_objective().get("id", ""))


## The objective the player is working on now ({} when everything is solved).
## Keys: id, available_when, done_when, tiers (see GameData.get_hint_objectives).
func get_current_objective() -> Dictionary:
	for objective: Dictionary in GameData.get_hint_objectives(GameState.current_chapter):
		var available: PackedStringArray = objective.get("available_when", PackedStringArray())
		var done: PackedStringArray = objective.get("done_when", PackedStringArray())
		if GameState.check_all_conditions(available) and not GameState.check_all_conditions(done):
			return objective
	return {}


## The tier the next hint will use: 0 = tier 1 (nudge), 1 = tier 2, 2 = tier 3.
func get_next_tier() -> int:
	_sync_objective()
	return mini(_given, GameData.HINT_TIER_COUNT - 1)


## How many hints (0 to 3) have been given for the current objective since the
## last progress.
func get_hints_given() -> int:
	_sync_objective()
	return _given


## Gives the next hint. Returns {objective_id, tier (0-2), beat (an Array of
## lines)}. When every objective is solved, objective_id is "" and the beat is
## the chapter's "all done" line.
func next_hint() -> Dictionary:
	var objective := get_current_objective()
	_sync_objective()
	if objective.is_empty():
		var done_beats := GameData.get_hint_beats(GameState.current_chapter, GameData.HINT_LINES_ALL_DONE)
		var done_beat: Array = done_beats[0] if not done_beats.is_empty() else []
		return {"objective_id": "", "tier": 0, "beat": done_beat}
	var tiers: Array = objective.get("tiers", [])
	var tier := mini(mini(_given, GameData.HINT_TIER_COUNT - 1), tiers.size() - 1)
	var beat: Array = tiers[tier] if tier >= 0 else []
	_set_given(mini(_given + 1, GameData.HINT_TIER_COUNT))
	return {"objective_id": String(objective.get("id", "")), "tier": tier, "beat": beat}


## Starts the current objective's hints again from tier 1.
func reset_tier() -> void:
	_set_given(0)


func _sync_objective() -> void:
	var current := String(get_current_objective().get("id", ""))
	if current != _objective_id:
		_objective_id = current
		_set_given(0)


func _set_given(given: int) -> void:
	if given == _given:
		return
	_given = given
	hints_given_changed.emit(_given)


func _on_progress() -> void:
	_objective_id = String(get_current_objective().get("id", ""))
	_set_given(0)
