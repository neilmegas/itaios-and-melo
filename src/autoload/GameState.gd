extends Node
## GameState (autoload): the single source of truth for the player's progress.
##
## Everything a save file will hold lives here: where the partners are, what is
## in the shared satchel, which clues, suspect notes and myths are unlocked (and
## which myths have been read), the details found with the Potter's Eye, story
## flags, which rooms the City Map can travel to, and playtime.
##
## Read the variables freely, but change them ONLY through the functions below,
## so the matching signal always fires and the UI stays in sync.
## No class_name: this is an autoload (CLAUDE.md section 11).
##
## Flags are story switches stored as bool or int, for example
## "ch1_took_clay_lump" = true or "ch1_owl_hoots" = 3. A flag that was never set
## counts as false / 0. Hotspots test flags with [method check_condition], where a
## leading "!" means "NOT set".

## Emitted after any change to [member inventory] (added, removed, or reset).
signal inventory_changed()
## Emitted when one item is added to the satchel.
signal item_added(item_id: String)
## Emitted when one item leaves the satchel.
signal item_removed(item_id: String)
## Emitted after any change to [member clues].
signal clues_changed()
## Emitted after any change to [member suspects].
signal suspects_changed()
## Emitted after any change to [member myths] or [member read_myths].
signal myths_changed()
## Emitted after any change to [member found_details] (Potter's Eye, Stage 4).
signal details_changed()
## Emitted when a flag changes. After a reset or load, [param flag_name] is ""
## (meaning "many flags changed") and [param value] is null.
signal flags_changed(flag_name: String, value: Variant)
## Emitted when the partners arrive in a new room.
signal room_changed(room_id: String, previous_room_id: String)
## Emitted after any change to [member unlocked_rooms].
signal unlocked_rooms_changed()
## Emitted after [method reset] or [method from_dict], once every other signal has fired.
signal state_reset()

const FIRST_CHAPTER := "ch1"
## Version of the [method to_dict] layout, for SaveManager (planned).
const SAVE_VERSION := 1

## Chapter folder of the current room: "ch1" ... "ch5".
var current_chapter: String = FIRST_CHAPTER
## Room ID the partners are in ("" before the first room loads).
var current_room: String = ""
## Item IDs in the shared satchel, in the order they were found. No duplicates.
var inventory: Array[String] = []
## Clue IDs recorded in the Detective Scroll, in the order they were found.
var clues: Array[String] = []
## Unlocked suspect notes: suspect_id -> Array of note IDs.
## A suspect with an empty list is known but has no notes yet.
var suspects: Dictionary = {}
## Unlocked myth encyclopedia entry IDs.
var myths: Array[String] = []
## Myth entries the player has opened in the Detective Scroll. Unlocked entries
## that are not in here show the "unread" badge.
var read_myths: Array[String] = []
## Potter's Eye details found so far: inspection_id -> Array of detail IDs.
var found_details: Dictionary = {}
## Story flags: flag name -> bool or int.
var flags: Dictionary = {}
## Room IDs the City Map can fast-travel to.
var unlocked_rooms: Array[String] = []
## Total time played, in seconds (paused while the game is paused).
var playtime_seconds: float = 0.0


func _ready() -> void:
	reset()


func _process(delta: float) -> void:
	playtime_seconds += delta


# --- Satchel ------------------------------------------------------------------

## True if the satchel holds [param item_id].
func has_item(item_id: String) -> bool:
	return inventory.has(item_id)


## Puts [param item_id] in the satchel. Returns false if it was already there
## or is not defined in any items.json (a red error for the latter).
func add_item(item_id: String) -> bool:
	if not GameData.has_item(item_id):
		push_error("GameState: cannot add unknown item '%s' (not in any items.json)." % item_id)
		return false
	if inventory.has(item_id):
		return false
	inventory.append(item_id)
	item_added.emit(item_id)
	inventory_changed.emit()
	return true


## Takes [param item_id] out of the satchel. Returns false if it was not there.
func remove_item(item_id: String) -> bool:
	if not inventory.has(item_id):
		return false
	inventory.erase(item_id)
	item_removed.emit(item_id)
	inventory_changed.emit()
	return true


# --- Clues, suspects, myths ---------------------------------------------------

## True if [param clue_id] has been found.
func has_clue(clue_id: String) -> bool:
	return clues.has(clue_id)


## Records a clue. Returns false if it was already known or the ID is empty.
func add_clue(clue_id: String) -> bool:
	if clue_id.is_empty() or clues.has(clue_id):
		return false
	clues.append(clue_id)
	clues_changed.emit()
	return true


## Forgets a clue (for testing). Returns false if it was not known.
func remove_clue(clue_id: String) -> bool:
	if not clues.has(clue_id):
		return false
	clues.erase(clue_id)
	clues_changed.emit()
	return true


## Unlocks a suspect, and optionally one of their notes. Returns false if nothing changed.
func add_suspect_note(suspect_id: String, note_id: String = "") -> bool:
	if suspect_id.is_empty():
		return false
	var changed := false
	if not suspects.has(suspect_id):
		suspects[suspect_id] = []
		changed = true
	var notes: Array = suspects[suspect_id]
	if not note_id.is_empty() and not notes.has(note_id):
		notes.append(note_id)
		changed = true
	if changed:
		suspects_changed.emit()
	return changed


## True if the suspect is unlocked (and has [param note_id], if one is given).
func has_suspect_note(suspect_id: String, note_id: String = "") -> bool:
	if not suspects.has(suspect_id):
		return false
	return note_id.is_empty() or (suspects[suspect_id] as Array).has(note_id)


## Unlocks a myth encyclopedia entry. Returns false if it was already unlocked.
## A newly unlocked entry is unread until [method mark_myth_read].
func unlock_myth(myth_id: String) -> bool:
	if myth_id.is_empty() or myths.has(myth_id):
		return false
	myths.append(myth_id)
	myths_changed.emit()
	return true


## Locks a myth entry again (for testing). Returns false if it was not unlocked.
func lock_myth(myth_id: String) -> bool:
	if not myths.has(myth_id):
		return false
	myths.erase(myth_id)
	read_myths.erase(myth_id)
	myths_changed.emit()
	return true


## Marks an unlocked myth entry as read (the Scroll's unread badge goes away).
## Returns false if it is not unlocked or was already read.
func mark_myth_read(myth_id: String) -> bool:
	if not myths.has(myth_id) or read_myths.has(myth_id):
		return false
	read_myths.append(myth_id)
	myths_changed.emit()
	return true


## True if [param myth_id] is unlocked and has not been opened in the Scroll yet.
func is_myth_unread(myth_id: String) -> bool:
	return myths.has(myth_id) and not read_myths.has(myth_id)


## How many unlocked myth entries are still unread.
func get_unread_myth_count() -> int:
	var count := 0
	for myth_id: String in myths:
		if not read_myths.has(myth_id):
			count += 1
	return count


# --- Potter's Eye ---------------------------------------------------------------

## Records that [param detail_id] of inspection [param inspection_id] was found.
## Returns false if it was already found or an ID is empty.
func mark_detail_found(inspection_id: String, detail_id: String) -> bool:
	if inspection_id.is_empty() or detail_id.is_empty():
		return false
	if not found_details.has(inspection_id):
		found_details[inspection_id] = []
	var found: Array = found_details[inspection_id]
	if found.has(detail_id):
		return false
	found.append(detail_id)
	details_changed.emit()
	return true


## True if [param detail_id] of [param inspection_id] has been found.
func is_detail_found(inspection_id: String, detail_id: String) -> bool:
	return found_details.has(inspection_id) and (found_details[inspection_id] as Array).has(detail_id)


## Forgets every found detail of [param inspection_id] (for testing).
func clear_found_details(inspection_id: String) -> void:
	if found_details.erase(inspection_id):
		details_changed.emit()


# --- Flags --------------------------------------------------------------------

## The flag's value (bool or int), or [param default] if it was never set.
func get_flag(flag_name: String, default: Variant = false) -> Variant:
	return flags.get(flag_name, default)


## Sets a flag to a bool or an int. Other value types are refused with a red error.
func set_flag(flag_name: String, value: Variant = true) -> void:
	if flag_name.is_empty():
		return
	if typeof(value) == TYPE_FLOAT and is_equal_approx(value, roundf(value)):
		value = int(value)  # JSON numbers arrive as floats
	if typeof(value) != TYPE_BOOL and typeof(value) != TYPE_INT:
		push_error("GameState: flag '%s' must be true/false or a whole number, not %s." % [flag_name, type_string(typeof(value))])
		return
	if flags.has(flag_name) and typeof(flags[flag_name]) == typeof(value) and flags[flag_name] == value:
		return
	flags[flag_name] = value
	flags_changed.emit(flag_name, value)


## Removes a flag completely (it then counts as false / 0).
func clear_flag(flag_name: String) -> void:
	if flags.erase(flag_name):
		flags_changed.emit(flag_name, null)


## True if the flag is true or a non-zero number.
func is_flag_set(flag_name: String) -> bool:
	var value: Variant = flags.get(flag_name, false)
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_INT:
			return value != 0
	return false


## Tests a hotspot condition: "" is always true, "flag" is true when the flag is
## set, and "!flag" is true when it is NOT set.
func check_condition(condition: String) -> bool:
	var text := condition.strip_edges()
	if text.is_empty():
		return true
	if text.begins_with("!"):
		return not is_flag_set(text.substr(1).strip_edges())
	return is_flag_set(text)


## Tests a list of conditions (see [method check_condition]): true only if every
## one holds. An empty list is always true.
func check_all_conditions(conditions: PackedStringArray) -> bool:
	for condition: String in conditions:
		if not check_condition(condition):
			return false
	return true


# --- Rooms --------------------------------------------------------------------

## Records that the partners are now in [param room_id]. Also unlocks it on the
## City Map. Called by SceneRouter when a room finishes loading.
func set_current_room(room_id: String, chapter: String = "") -> void:
	if not chapter.is_empty():
		current_chapter = chapter
	unlock_room(room_id)
	if room_id == current_room:
		return
	var previous := current_room
	current_room = room_id
	room_changed.emit(room_id, previous)


## True if the City Map can travel to [param room_id].
func is_room_unlocked(room_id: String) -> bool:
	return unlocked_rooms.has(room_id)


## Makes [param room_id] available on the City Map. Returns false if it already was.
func unlock_room(room_id: String) -> bool:
	if room_id.is_empty() or unlocked_rooms.has(room_id):
		return false
	unlocked_rooms.append(room_id)
	unlocked_rooms_changed.emit()
	return true


# --- New game, save and load --------------------------------------------------

## Starts a new game: empty satchel, no clues or flags, only the rooms marked
## "unlocked_at_start" in rooms.json. With [param keep_room] (the default) the
## current room is kept, so the game carries on where it is (SceneRouter reloads
## the room for a clean start). SaveManager passes false for a new adventure,
## which also goes back to the first chapter.
func reset(keep_room: bool = true) -> void:
	if not keep_room:
		current_room = ""
		current_chapter = FIRST_CHAPTER
	inventory.clear()
	clues.clear()
	suspects.clear()
	myths.clear()
	read_myths.clear()
	found_details.clear()
	flags.clear()
	unlocked_rooms = GameData.get_starting_unlocked_rooms()
	if not current_room.is_empty() and not unlocked_rooms.has(current_room):
		unlocked_rooms.append(current_room)
	playtime_seconds = 0.0
	_emit_everything()


## Everything above as plain JSON-safe data, for SaveManager and the DebugConsole.
func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"current_chapter": current_chapter,
		"current_room": current_room,
		"inventory": inventory.duplicate(),
		"clues": clues.duplicate(),
		"suspects": suspects.duplicate(true),
		"myths": myths.duplicate(),
		"read_myths": read_myths.duplicate(),
		"found_details": found_details.duplicate(true),
		"flags": flags.duplicate(),
		"unlocked_rooms": unlocked_rooms.duplicate(),
		"playtime_seconds": playtime_seconds,
	}


## Restores state written by [method to_dict]. Unknown or malformed values fall
## back to new-game defaults, never a crash. Does not change rooms by itself.
func from_dict(data: Dictionary) -> void:
	current_chapter = String(data.get("current_chapter", FIRST_CHAPTER))
	current_room = String(data.get("current_room", ""))
	inventory = _string_list(data.get("inventory"))
	clues = _string_list(data.get("clues"))
	myths = _string_list(data.get("myths"))
	read_myths = _string_list(data.get("read_myths"))
	unlocked_rooms = _string_list(data.get("unlocked_rooms"))
	found_details.clear()
	var raw_details: Variant = data.get("found_details", {})
	if typeof(raw_details) == TYPE_DICTIONARY:
		for inspection_id: Variant in raw_details:
			found_details[String(inspection_id)] = Array(_string_list(raw_details[inspection_id]))
	suspects.clear()
	var raw_suspects: Variant = data.get("suspects", {})
	if typeof(raw_suspects) == TYPE_DICTIONARY:
		for suspect_id: Variant in raw_suspects:
			suspects[String(suspect_id)] = Array(_string_list(raw_suspects[suspect_id]))
	flags.clear()
	var raw_flags: Variant = data.get("flags", {})
	if typeof(raw_flags) == TYPE_DICTIONARY:
		for flag_name: Variant in raw_flags:
			var value: Variant = raw_flags[flag_name]
			if typeof(value) == TYPE_FLOAT:
				value = int(value)
			if typeof(value) == TYPE_BOOL or typeof(value) == TYPE_INT:
				flags[String(flag_name)] = value
	playtime_seconds = float(data.get("playtime_seconds", 0.0))
	_emit_everything()


func _emit_everything() -> void:
	inventory_changed.emit()
	clues_changed.emit()
	suspects_changed.emit()
	myths_changed.emit()
	details_changed.emit()
	flags_changed.emit("", null)
	unlocked_rooms_changed.emit()
	state_reset.emit()


static func _string_list(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if typeof(value) == TYPE_ARRAY:
		for entry: Variant in value:
			if typeof(entry) == TYPE_STRING and not result.has(entry):
				result.append(entry)
	return result
