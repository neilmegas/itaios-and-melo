extends Node
## AchievementManager (autoload): the milestones in data/achievements.json.
##
## Each achievement has a trigger, checked whenever the story moves on:
## - {"type": "flag", "when": "<condition>" or ["<condition>", ...]}: the flag
##   conditions all hold (same rule as hotspots, "!flag" = not set).
## - {"type": "count", "of": "clues" or "myths", "at_least": N, "chapter"?: "ch1",
##   "all"?: true}: enough clues or stories found, optionally only one chapter's,
##   or every one of that chapter's.
## - {"type": "stat", "stat": "<stat>", "at_least": N}: a play statistic (STATS),
##   which the game records with [method record].
##
## Unlocks belong to the profile being played: SaveManager keeps them in the
## slot's save file ([method to_dict] / [method from_dict]), so siblings each
## earn their own. A new unlock shows the AchievementToast banner (in GameUI),
## asks for an auto-save and tells the store platforms.
##
## PLATFORM HOOKS: the only code that will ever talk to Steam or Epic is in the
## two stub functions at the bottom of this file, [method _sync_steam] and
## [method _sync_epic]. Until a platform SDK is approved (CLAUDE.md section 13,
## Q1) they only print in debug builds. See EXPORT_GUIDE.md, "Achievements".
## No class_name: this is an autoload (CLAUDE.md section 11).

## Emitted when an achievement is newly unlocked (never for ones loaded from a save).
signal achievement_unlocked(achievement_id: String)
## Emitted after the unlocked list changed in any way (unlock, load, reset).
signal achievements_changed()

const DATA_PATH := "res://data/achievements.json"
## Default picture of an achievement: art/ui/ui_ach_<id>.png (16x16). The toast
## draws a laurel wreath while it is missing.
const ICON_PATH := "res://art/ui/ui_ach_%s.png"

const TRIGGER_FLAG := "flag"
const TRIGGER_COUNT := "count"
const TRIGGER_STAT := "stat"
const TRIGGER_TYPES: PackedStringArray = [TRIGGER_FLAG, TRIGGER_COUNT, TRIGGER_STAT]
const COUNT_CLUES := "clues"
const COUNT_MYTHS := "myths"
const COUNT_KINDS: PackedStringArray = [COUNT_CLUES, COUNT_MYTHS]

## Play statistics. A stat recorded with a key counts each key once (for example
## each hotspot once); without a key every call counts.
const STAT_HOTSPOTS_USED := "hotspots_used"  ## different hotspots used (not doors)
const STAT_HINTS_ASKED := "hints_asked"  ## hints Melo gave
const STAT_DRIADA_SENSE_USED := "driada_sense_used"  ## times Driada Sense was used
const STAT_MYTHIC_MAGIC_SENSED := "mythic_magic_sensed"  ## different magic hotspots sensed
const STAT_CLUES_PRESENTED_RIGHT := "clues_presented_right"  ## different right clues presented
const STAT_INSPECTIONS_COMPLETED := "inspections_completed"  ## Potter's Eye close-ups finished
const STAT_MINIGAMES_SOLVED := "minigames_solved"  ## different mini-games solved
const STATS: PackedStringArray = [
	STAT_HOTSPOTS_USED, STAT_HINTS_ASKED, STAT_DRIADA_SENSE_USED, STAT_MYTHIC_MAGIC_SENSED,
	STAT_CLUES_PRESENTED_RIGHT, STAT_INSPECTIONS_COMPLETED, STAT_MINIGAMES_SOLVED,
]

const _ENTRY_KEYS: PackedStringArray = ["id", "name", "description", "icon", "hidden", "steam_api_name", "epic_id", "trigger"]

var _achievements: Array[Dictionary] = []  # in file order: {id, name, description, icon_path, hidden, steam_api_name, epic_id, trigger}
var _by_id: Dictionary = {}  # id -> the same Dictionary
var _unlocked: Dictionary = {}  # id -> unix time of the unlock
var _unlock_order: Array[String] = []
var _stats: Dictionary = {}  # stat -> int
var _seen: Dictionary = {}  # stat -> Array of keys already counted
var _restoring: bool = false
var _quiet_sync: bool = false


func _ready() -> void:
	_load_data()
	GameState.flags_changed.connect(_on_state_changed.unbind(2))
	GameState.clues_changed.connect(_check_all)
	GameState.myths_changed.connect(_check_all)
	GameState.state_reset.connect(_check_all)
	DialogueManager.clue_presented.connect(_on_clue_presented)


# --- Public API -----------------------------------------------------------------

## Every achievement ID, in file order.
func get_achievement_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in _achievements:
		ids.append(String(entry["id"]))
	return ids


## {id, name, description, icon_path, hidden, steam_api_name, epic_id}, or {} if unknown.
func get_achievement(achievement_id: String) -> Dictionary:
	return _by_id.get(achievement_id, {})


## True if the profile being played has unlocked [param achievement_id].
func is_unlocked(achievement_id: String) -> bool:
	return _unlocked.has(achievement_id)


## The unlocked achievements, oldest first.
func get_unlocked_ids() -> Array[String]:
	return _unlock_order.duplicate()


## How many achievements this profile has unlocked.
func get_unlocked_count() -> int:
	return _unlock_order.size()


## The value of a play statistic (one of STATS).
func get_stat(stat: String) -> int:
	return int(_stats.get(stat, 0))


## Records one step of a play statistic (one of STATS). With [param key], each
## key counts only once (for example each hotspot ID). Checks the stat triggers.
func record(stat: String, key: String = "") -> void:
	if not STATS.has(stat):
		push_error("AchievementManager: unknown stat '%s'." % stat)
		return
	if not key.is_empty():
		var seen: Array = _seen.get(stat, [])
		if seen.has(key):
			return
		seen.append(key)
		_seen[stat] = seen
	_stats[stat] = get_stat(stat) + 1
	_check_all()


## Unlocks [param achievement_id] (normally a trigger does this). Returns false
## if it is unknown or already unlocked.
func unlock(achievement_id: String) -> bool:
	if not _by_id.has(achievement_id):
		push_error("AchievementManager: unknown achievement '%s'." % achievement_id)
		return false
	if _unlocked.has(achievement_id):
		return false
	_unlocked[achievement_id] = Time.get_unix_time_from_system()
	_unlock_order.append(achievement_id)
	print("[Achievements] Unlocked '%s'." % achievement_id)
	_sync_steam(achievement_id)
	_sync_epic(achievement_id)
	achievement_unlocked.emit(achievement_id)
	achievements_changed.emit()
	SaveManager.request_autosave("achievement " + achievement_id)
	return true


## Locks [param achievement_id] again, for testing (DebugConsole). The store
## platforms are not told; reset them in their own developer tools.
func lock(achievement_id: String) -> bool:
	if not _unlocked.has(achievement_id):
		return false
	_unlocked.erase(achievement_id)
	_unlock_order.erase(achievement_id)
	achievements_changed.emit()
	return true


## Forgets every unlock and statistic (a new adventure in a profile slot).
func reset_progress() -> void:
	_unlocked.clear()
	_unlock_order.clear()
	_stats.clear()
	_seen.clear()
	achievements_changed.emit()


## This profile's unlocks and statistics as plain JSON data, for SaveManager.
func to_dict() -> Dictionary:
	var unlocked: Array = []
	for achievement_id: String in _unlock_order:
		unlocked.append({"id": achievement_id, "time": _unlocked[achievement_id]})
	return {"unlocked": unlocked, "stats": _stats.duplicate(), "seen": _seen.duplicate(true)}


## Restores [method to_dict]. Unknown IDs and bad values are skipped. Call
## [method begin_restore] instead while a whole save is being loaded.
func from_dict(data: Dictionary) -> void:
	_unlocked.clear()
	_unlock_order.clear()
	_stats.clear()
	_seen.clear()
	var unlocked: Variant = data.get("unlocked", [])
	if typeof(unlocked) == TYPE_ARRAY:
		for entry: Variant in unlocked:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var achievement_id: Variant = (entry as Dictionary).get("id")
			var time: Variant = (entry as Dictionary).get("time", 0.0)
			if typeof(achievement_id) == TYPE_STRING and _by_id.has(achievement_id) and not _unlocked.has(achievement_id):
				_unlocked[achievement_id] = float(time) if typeof(time) == TYPE_FLOAT or typeof(time) == TYPE_INT else 0.0
				_unlock_order.append(achievement_id)
	var stats: Variant = data.get("stats", {})
	if typeof(stats) == TYPE_DICTIONARY:
		for stat: Variant in stats:
			var value: Variant = (stats as Dictionary)[stat]
			if typeof(stat) == TYPE_STRING and STATS.has(stat) and (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT):
				_stats[stat] = maxi(0, int(value))
	var seen: Variant = data.get("seen", {})
	if typeof(seen) == TYPE_DICTIONARY:
		for stat: Variant in seen:
			var keys: Variant = (seen as Dictionary)[stat]
			if typeof(stat) == TYPE_STRING and STATS.has(stat) and typeof(keys) == TYPE_ARRAY:
				var clean: Array = []
				for key: Variant in keys:
					if typeof(key) == TYPE_STRING and not clean.has(key):
						clean.append(key)
				_seen[stat] = clean
	achievements_changed.emit()


## Starts loading a save: restores [param data] and ignores triggers until
## [method end_restore], so loading the story does not unlock anything twice.
func begin_restore(data: Dictionary) -> void:
	_restoring = true
	from_dict(data)


## Ends [method begin_restore]: re-tells the platforms about every unlock (in
## case they were offline), then checks the triggers once, so achievements added
## by a game update unlock for older saves.
func end_restore() -> void:
	_restoring = false
	_quiet_sync = true
	for achievement_id: String in _unlock_order:
		_sync_steam(achievement_id)
		_sync_epic(achievement_id)
	_quiet_sync = false
	_check_all()


# --- Triggers -------------------------------------------------------------------

func _check_all() -> void:
	if _restoring:
		return
	for entry: Dictionary in _achievements:
		var achievement_id := String(entry["id"])
		if not _unlocked.has(achievement_id) and _is_triggered(entry["trigger"]):
			unlock(achievement_id)


func _is_triggered(trigger: Dictionary) -> bool:
	match String(trigger["type"]):
		TRIGGER_FLAG:
			return GameState.check_all_conditions(trigger["when"])
		TRIGGER_STAT:
			return get_stat(String(trigger["stat"])) >= int(trigger["at_least"])
		TRIGGER_COUNT:
			var found: Array[String] = GameState.clues if trigger["of"] == COUNT_CLUES else GameState.myths
			var chapter := String(trigger["chapter"])
			if chapter.is_empty():
				return found.size() >= int(trigger["at_least"])
			var ids: Array[String] = GameData.get_chapter_clue_ids(chapter) if trigger["of"] == COUNT_CLUES \
					else GameData.get_chapter_myth_ids(chapter)
			if ids.is_empty():
				return false
			var count := 0
			for id: String in ids:
				if found.has(id):
					count += 1
			return count >= (ids.size() if bool(trigger["all"]) else int(trigger["at_least"]))
	return false


func _on_state_changed() -> void:
	_check_all()


func _on_clue_presented(clue_id: String, correct: bool) -> void:
	if correct:
		record(STAT_CLUES_PRESENTED_RIGHT, "%s/%s" % [DialogueManager.get_conversation_id(), clue_id])


# --- Loading achievements.json --------------------------------------------------

func _load_data() -> void:
	var data := DataLoader.load_dictionary(DATA_PATH)
	if data.is_empty():
		return
	var list: Variant = data.get("achievements")
	if typeof(list) != TYPE_ARRAY:
		push_error("AchievementManager: %s needs an \"achievements\" list." % DATA_PATH)
		return
	for raw: Variant in list:
		var entry := _parse_entry(raw)
		if not entry.is_empty():
			_achievements.append(entry)
			_by_id[entry["id"]] = entry


## One clean achievement, or {} (with a red error) if it cannot be used.
func _parse_entry(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY or typeof((raw as Dictionary).get("id")) != TYPE_STRING:
		push_error("AchievementManager: %s: every achievement needs a text \"id\"." % DATA_PATH)
		return {}
	var source: Dictionary = raw
	var achievement_id := String(source["id"])
	var where := "%s (achievement %s)" % [DATA_PATH, achievement_id]
	if _by_id.has(achievement_id):
		push_error("AchievementManager: %s: the ID is used twice." % where)
		return {}
	for key: Variant in source:
		if not _ENTRY_KEYS.has(key):
			push_error("AchievementManager: %s: unknown key '%s'." % [where, key])
	for key: String in ["name", "description"]:
		if typeof(source.get(key)) != TYPE_STRING:
			push_error("AchievementManager: %s: \"%s\" must be text." % [where, key])
			return {}
	var trigger := _parse_trigger(source.get("trigger"), where)
	if trigger.is_empty():
		return {}
	var icon: Variant = source.get("icon", "")
	var icon_path := ICON_PATH % achievement_id
	if typeof(icon) == TYPE_STRING and not String(icon).is_empty():
		icon_path = "res://art/ui/%s.png" % icon
	var steam_name: Variant = source.get("steam_api_name", "")
	var epic_id: Variant = source.get("epic_id", "")
	return {
		"id": achievement_id,
		"name": source["name"],
		"description": source["description"],
		"icon_path": icon_path,
		"hidden": typeof(source.get("hidden")) == TYPE_BOOL and bool(source["hidden"]),
		# The store dashboards use upper-case API names, e.g. ACH_CH1_CLEAR.
		"steam_api_name": steam_name if typeof(steam_name) == TYPE_STRING and not String(steam_name).is_empty() \
				else "ACH_" + achievement_id.to_upper(),
		"epic_id": epic_id if typeof(epic_id) == TYPE_STRING and not String(epic_id).is_empty() else achievement_id,
		"trigger": trigger,
	}


func _parse_trigger(raw: Variant, where: String) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		push_error("AchievementManager: %s: \"trigger\" must be an object { ... }." % where)
		return {}
	var source: Dictionary = raw
	var type: Variant = source.get("type")
	if typeof(type) != TYPE_STRING or not TRIGGER_TYPES.has(type):
		push_error("AchievementManager: %s: the trigger \"type\" must be one of %s." % [where, ", ".join(TRIGGER_TYPES)])
		return {}
	var at_least: Variant = source.get("at_least", 1)
	if typeof(at_least) != TYPE_FLOAT and typeof(at_least) != TYPE_INT:
		push_error("AchievementManager: %s: \"at_least\" must be a number." % where)
		return {}
	match String(type):
		TRIGGER_FLAG:
			var when := _conditions(source.get("when"))
			if when.is_empty():
				push_error("AchievementManager: %s: a flag trigger needs \"when\" (a flag condition or a list)." % where)
				return {}
			return {"type": type, "when": when}
		TRIGGER_STAT:
			var stat: Variant = source.get("stat")
			if typeof(stat) != TYPE_STRING or not STATS.has(stat):
				push_error("AchievementManager: %s: \"stat\" must be one of %s." % [where, ", ".join(STATS)])
				return {}
			return {"type": type, "stat": stat, "at_least": maxi(1, int(at_least))}
		TRIGGER_COUNT:
			var of: Variant = source.get("of")
			if typeof(of) != TYPE_STRING or not COUNT_KINDS.has(of):
				push_error("AchievementManager: %s: \"of\" must be one of %s." % [where, ", ".join(COUNT_KINDS)])
				return {}
			var chapter: Variant = source.get("chapter", "")
			if typeof(chapter) != TYPE_STRING or (not String(chapter).is_empty() and not GameData.CHAPTERS.has(chapter)):
				push_error("AchievementManager: %s: \"chapter\" must be a chapter ID such as \"ch1\"." % where)
				return {}
			var all := typeof(source.get("all")) == TYPE_BOOL and bool(source["all"])
			if all and String(chapter).is_empty():
				push_error("AchievementManager: %s: \"all\" needs a \"chapter\"." % where)
				return {}
			return {"type": type, "of": of, "chapter": chapter, "all": all, "at_least": maxi(1, int(at_least))}
	return {}


static func _conditions(value: Variant) -> PackedStringArray:
	var result := PackedStringArray()
	if typeof(value) == TYPE_STRING and not String(value).strip_edges().is_empty():
		result.append(String(value).strip_edges())
	elif typeof(value) == TYPE_ARRAY:
		for each: Variant in value:
			if typeof(each) == TYPE_STRING and not String(each).strip_edges().is_empty():
				result.append(String(each).strip_edges())
	return result


# ==============================================================================
# PLATFORM HOOKS: Steam and Epic.
#
# These two functions are the ONLY place in the game that talks to a store.
# Everything else (triggers, saving, the toast) works without them. Each is
# called once for every new unlock, and again for every unlock when a profile
# is loaded (so an unlock earned offline still reaches the store). Both calls
# must be safe to repeat: the stores ignore an achievement that is already set.
#
# The platform SDKs need a GDExtension, which CLAUDE.md section 2 does not allow
# yet. Once the owner approves one (section 13, Q1), add it and fill in the
# matching function below. The API names to create in each store dashboard are
# get_achievement(id)["steam_api_name"] (default "ACH_<ID>") and
# get_achievement(id)["epic_id"] (default the ID). EXPORT_GUIDE.md has the steps.
# ==============================================================================

## STEAM STUB. Tells Steam that [param achievement_id] is unlocked.
func _sync_steam(achievement_id: String) -> void:
	var api_name := String(get_achievement(achievement_id).get("steam_api_name", achievement_id))
	# --- GodotSteam (https://godotsteam.com), once approved -------------------
	# GodotSteam registers an engine singleton called "Steam". Initialise it once
	# at start-up (Steam.steamInitEx(), see the GodotSteam docs for your version),
	# then replace the debug print below with:
	#
	#	if Engine.has_singleton("Steam"):
	#		var steam: Object = Engine.get_singleton("Steam")
	#		steam.call("setAchievement", api_name)
	#		steam.call("storeStats")
	#
	# Calling through Engine.get_singleton() keeps this file free of parse errors
	# on builds without Steam (for example the Epic build).
	if OS.is_debug_build() and not _quiet_sync:
		print("[Achievements] Steam stub: would unlock '%s'." % api_name)


## EPIC STUB. Tells Epic Online Services that [param achievement_id] is unlocked.
func _sync_epic(achievement_id: String) -> void:
	var epic_id := String(get_achievement(achievement_id).get("epic_id", achievement_id))
	# --- Epic Online Services, once approved ----------------------------------
	# With an EOS wrapper for Godot 4 (a GDExtension), after the platform is
	# created and the player has logged in (Connect interface), unlock with the
	# Achievements interface: UnlockAchievements(local user ID, [epic_id]).
	# The exact call depends on the wrapper; reach it through Engine.has_singleton()
	# / Engine.get_singleton() as in _sync_steam, so other builds still parse.
	if OS.is_debug_build() and not _quiet_sync:
		print("[Achievements] Epic stub: would unlock '%s'." % epic_id)
