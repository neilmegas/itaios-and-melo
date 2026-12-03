extends Node
## Global game progress: story flags, discovered clues and unlocked myth entries.
##
## Autoload (no class_name, see CLAUDE.md section 11). It holds state and emits
## signals only. It does not draw anything and does not read data files.
##
## Stage 3 keeps everything in memory. SaveManager (planned) will save and load it.
##
## Examples:
## [codeblock]
## GameState.set_flag("saw_backwards_stamp")
## if GameState.has_flag("saw_backwards_stamp"): ...
## GameState.add_clue("clue_backwards_stamp")
## [/codeblock]

## Emitted when a flag is set or cleared.
signal flag_changed(flag: String, value: bool)
## Emitted the first time a clue is discovered.
signal clue_added(clue_id: String)
## Emitted the first time a myth entry is unlocked.
signal myth_entry_added(myth_id: String)

var _flags: Dictionary = {}  # flag -> true (cleared flags are erased)
var _clues: PackedStringArray = PackedStringArray()  # discovery order
var _myths: PackedStringArray = PackedStringArray()  # unlock order


# --- Flags --------------------------------------------------------------------

## Sets [param flag] (or clears it when [param value] is false).
func set_flag(flag: String, value: bool = true) -> void:
	if flag.is_empty() or has_flag(flag) == value:
		return
	if value:
		_flags[flag] = true
	else:
		_flags.erase(flag)
	flag_changed.emit(flag, value)


## True if [param flag] has been set.
func has_flag(flag: String) -> bool:
	return _flags.has(flag)


## Every flag that is currently set.
func get_flags() -> PackedStringArray:
	return PackedStringArray(_flags.keys())


# --- Clues --------------------------------------------------------------------

## Adds [param clue_id] to the Detective Scroll. Returns true if it is new.
func add_clue(clue_id: String) -> bool:
	if clue_id.is_empty() or has_clue(clue_id):
		return false
	_clues.append(clue_id)
	clue_added.emit(clue_id)
	return true


## True if the player has found [param clue_id].
func has_clue(clue_id: String) -> bool:
	return _clues.has(clue_id)


## Every clue found so far, oldest first.
func get_clues() -> PackedStringArray:
	return _clues.duplicate()


# --- Myth entries -------------------------------------------------------------

## Unlocks [param myth_id]. Returns true if it is new.
func add_myth_entry(myth_id: String) -> bool:
	if myth_id.is_empty() or has_myth_entry(myth_id):
		return false
	_myths.append(myth_id)
	myth_entry_added.emit(myth_id)
	return true


## True if [param myth_id] has been unlocked.
func has_myth_entry(myth_id: String) -> bool:
	return _myths.has(myth_id)


## Every myth entry unlocked so far, oldest first.
func get_myth_entries() -> PackedStringArray:
	return _myths.duplicate()


# --- Whole state ----------------------------------------------------------------

## Forgets all progress (new game). Emits no signals.
func reset() -> void:
	_flags.clear()
	_clues.clear()
	_myths.clear()
