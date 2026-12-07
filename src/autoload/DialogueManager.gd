extends Node
## Runs conversations from data/chN/dialogue/<conversation_id>.json.
##
## Autoload (no class_name, see CLAUDE.md section 11). It owns the DialogueBox
## (scenes/ui/DialogueBox.tscn) and decides what is said and when. The box only
## draws and reads input.
##
## [codeblock]
## DialogueManager.start("ch1_hector")
## [/codeblock]
##
## Text-first: lines are typed out with soft character blips (AudioManager).
## Voice files are not played yet. Every line keeps its line_id, so voice acting
## can be added later without touching the data (audio/voice/chN/<line_id>.ogg).
##
## Zero-crash data (CLAUDE.md section 7): a missing or broken file, or a broken
## line, logs a red error. Broken lines are skipped; a conversation that cannot
## run at all simply does not start. The game never stops.
##
## The JSON schema is documented in CLAUDE.md section 18.

## Emitted when a conversation opens.
signal conversation_started(conversation_id: String)
## Emitted when a conversation closes.
signal conversation_ended(conversation_id: String)
## Emitted when a line starts typing.
signal line_shown(line_id: String, speaker_id: String)
## Emitted when the player presents a clue. [param correct] is true if it
## matched one of the conversation's present_clue_targets.
signal clue_presented(clue_id: String, correct: bool)
## Emitted right after [signal conversation_ended] when a line of the finished
## conversation asked for a Potter's Eye close-up ([param kind] "inspection") or a
## mini-game ([param kind] "minigame") to open once it closes (Stage 10). GameUI
## opens it. A conversation cut short (back to the title) asks for nothing.
signal overlay_requested(kind: String, overlay_id: String)

const BOX_SCENE := preload("res://scenes/ui/DialogueBox.tscn")
## Nodes in this group (the Item Satchel, the HUD) are hidden while a
## conversation is open and shown again when it closes.
const HIDE_GROUP := &"hide_during_dialogue"
## A next_node of "end" closes the conversation.
const END_NODE := "end"
const DEFAULT_START_NODE := "start"
const SIDES: PackedStringArray = ["left", "right"]
const PARTNERS: PackedStringArray = ["itaios", "melo"]
## Pause between the "Aha!" chime and the first line of the reaction.
const PRESENT_REACTION_DELAY := 0.45

const _TOP_KEYS: PackedStringArray = [
	"conversation_id", "start_node", "conditional_starts", "participants", "music",
	"present_clue_targets", "wrong_clue_nodes", "nodes", "choices", "next_nodes", "item_starts",
]
## pronunciation_notes and direction (Stage 7) are notes for voice actors; the
## game never shows them. open_inspection and open_minigame (Stage 10) open a
## close-up or a mini-game once the conversation closes; open_ending (Stage 11)
## opens the game's THE END screen the same way.
const _LINE_KEYS: PackedStringArray = [
	"line_id", "speaker", "side", "expression", "text", "set_flag", "add_clue", "add_myth_entry",
	"add_item", "remove_item", "pronunciation_notes", "direction", "open_inspection", "open_minigame",
	"open_ending",
]
const OVERLAY_INSPECTION := "inspection"
const OVERLAY_MINIGAME := "minigame"
## Stage 11: the THE END screen (a line's "open_ending": true). Its overlay ID is "".
const OVERLAY_ENDING := "ending"
const _CHOICE_KEYS: PackedStringArray = ["label", "next_node", "required_flag", "hide_if_flag"]
const _START_KEYS: PackedStringArray = ["required_flag", "node"]

var _box: DialogueBox
var _cache: Dictionary = {}  # file path -> parsed conversation ({} if it cannot run)
var _conversation: Dictionary = {}
var _conversation_id: String = ""
var _node_id: String = ""
var _lines: Array = []
var _line_index: int = 0
var _choice_node: String = ""  # node whose choices are (or were last) on screen
var _visible_choices: Array[Dictionary] = []
var _return_node: String = ""  # choice menu to return to after a clue reaction
var _wrong_clue_count: int = 0
var _visited: Dictionary = {}  # "conversation/node/next_node" -> true
var _hidden: Array[WeakRef] = []
var _music_before: String = ""
var _pending_overlay: Dictionary = {}  # {"kind", "id"}: opens when the conversation finishes


func _ready() -> void:
	_box = BOX_SCENE.instantiate() as DialogueBox
	add_child(_box)
	_box.advance_requested.connect(_on_advance_requested)
	_box.choice_selected.connect(_on_choice_selected)
	_box.present_clue_requested.connect(_on_present_clue_requested)
	GameState.state_reset.connect(_on_state_reset)


# --- Public API -----------------------------------------------------------------

## Opens [param conversation_id] (data/chN/dialogue/<id>.json).
## Returns false, with a red error, if it cannot run. Ignored while another
## conversation is open.
func start(conversation_id: String) -> bool:
	if is_active():
		push_warning("DialogueManager: '%s' asked to start while '%s' is open. Ignored." % [conversation_id, _conversation_id])
		return false
	var conversation := _load(conversation_id)
	if conversation.is_empty():
		return false
	_begin(conversation)
	return true


## True if [param conversation_id] has an "item_starts" entry for
## [param item_id]: using that item on its speaker starts it there (Stage 7).
func has_item_start(conversation_id: String, item_id: String) -> bool:
	var conversation := _load(conversation_id, false)
	if conversation.is_empty():
		return false
	var item_starts: Dictionary = conversation["item_starts"]
	return item_starts.has(item_id)


## Opens [param conversation_id] at its "item_starts" node for [param item_id],
## for example when the player gives someone a snack (Stage 7). Without such an
## entry it opens as [method start] would.
func start_with_item(conversation_id: String, item_id: String) -> bool:
	if is_active():
		push_warning("DialogueManager: '%s' asked to start while '%s' is open. Ignored." % [conversation_id, _conversation_id])
		return false
	var conversation := _load(conversation_id)
	if conversation.is_empty():
		return false
	var item_starts: Dictionary = conversation["item_starts"]
	_begin(conversation, String(item_starts.get(item_id, "")))
	return true


## True while a conversation is open.
func is_active() -> bool:
	return not _conversation_id.is_empty()


## ID of the open conversation ("" if none).
func get_conversation_id() -> String:
	return _conversation_id


## True if [param speaker_id] speaks in, or is shown in, the open conversation.
func involves(speaker_id: String) -> bool:
	if not is_active():
		return false
	var speakers: PackedStringArray = _conversation["speakers"]
	return speakers.has(speaker_id)


## Closes the open conversation right away.
func end() -> void:
	if not is_active():
		return
	var finished_id := _conversation_id
	var music: String = _conversation["music"]
	_box.close()
	_restore_hidden()
	if not music.is_empty():
		if _music_before.is_empty():
			AudioManager.stop_music()
		else:
			AudioManager.play_music(_music_before)
	_conversation = {}
	_conversation_id = ""
	_node_id = ""
	_lines = []
	_visible_choices.clear()
	_return_node = ""
	_pending_overlay = {}  # a conversation closed from outside opens nothing
	conversation_ended.emit(finished_id)


## Closes a conversation that reached its end, then asks for the close-up or
## mini-game one of its lines named (Stage 10).
func _end_finished() -> void:
	var overlay := _pending_overlay
	end()
	if not overlay.is_empty():
		overlay_requested.emit(overlay["kind"], overlay["id"])


## The DialogueBox this manager drives (for tests and tools).
func get_box() -> DialogueBox:
	return _box


## Forgets cached conversation files, so edited JSON is read again.
func clear_cache() -> void:
	_cache.clear()


## The parsed conversation for [param conversation_id], or {} if it cannot run
## (with a red error when [param report] is true and there is no file).
func _load(conversation_id: String, report: bool = true) -> Dictionary:
	var path := GameData.find_conversation_path(conversation_id)
	if path.is_empty():
		if report:
			push_error("DialogueManager: no file for conversation '%s' (expected data/chN/dialogue/%s.json)." % [conversation_id, conversation_id])
		return {}
	if not _cache.has(path):
		_cache[path] = _parse(DataLoader.load_dictionary(path), path)
	return _cache[path]


# --- Flow -----------------------------------------------------------------------

## Opens [param conversation] at [param start_node], or where _pick_start says.
func _begin(conversation: Dictionary, start_node: String = "") -> void:
	_conversation = conversation
	_conversation_id = conversation["id"]
	_wrong_clue_count = 0
	_return_node = ""
	_pending_overlay = {}
	_hide_during_dialogue()
	_box.open()
	var participants: Dictionary = conversation["participants"]
	for side: String in SIDES:
		var speaker_id: String = participants.get(side, "")
		if not speaker_id.is_empty():
			_box.set_participant(side, speaker_id, _speaker_name(speaker_id))
	var music: String = conversation["music"]
	if not music.is_empty():
		_music_before = AudioManager.get_current_music()
		AudioManager.play_music(music)
	conversation_started.emit(_conversation_id)
	_enter_node(start_node if not start_node.is_empty() else _pick_start(conversation))


## The node a conversation opens on: the first "conditional_starts" entry whose
## conditions all hold, otherwise start_node.
func _pick_start(conversation: Dictionary) -> String:
	for entry: Dictionary in conversation["conditional_starts"]:
		if GameState.check_all_conditions(entry["when"]):
			return entry["node"]
	return conversation["start"]


func _enter_node(node_id: String) -> void:
	if node_id == END_NODE or node_id.is_empty():
		_end_finished()
		return
	_node_id = node_id
	var nodes: Dictionary = _conversation["nodes"]
	_lines = nodes.get(node_id, [])
	_line_index = 0
	if _lines.is_empty():
		_finish_node()
	else:
		_show_line(_lines[0])


func _show_line(line: Dictionary) -> void:
	_apply_effects(line)
	var speaker_id: String = line["speaker"]
	var side: String = line["side"]
	if side.is_empty():
		side = _default_side(speaker_id)
	_box.show_line(
		speaker_id,
		_speaker_name(speaker_id),
		side,
		line["expression"],
		TextFormat.to_bbcode(line["text"]),
		GameData.get_speaker_blip(speaker_id),
		GameData.get_speaker_blip_pitch(speaker_id)
	)
	line_shown.emit(line["line_id"], speaker_id)


func _on_advance_requested() -> void:
	if not is_active():
		return
	_line_index += 1
	if _line_index < _lines.size():
		_show_line(_lines[_line_index])
	else:
		_finish_node()


## After a node's last line: its choices, else its next node, else back to the
## choice menu a clue was presented from, else the end.
func _finish_node() -> void:
	if _offer_choices(_node_id):
		return
	var next_nodes: Dictionary = _conversation["next"]
	if next_nodes.has(_node_id):
		_enter_node(next_nodes[_node_id])
		return
	if not _return_node.is_empty():
		var back := _return_node
		_return_node = ""
		if _offer_choices(back):
			return
	_end_finished()


## Shows the choices of [param node_id] that the flags allow. False if none.
func _offer_choices(node_id: String) -> bool:
	var choices: Dictionary = _conversation["choices"]
	var all_choices: Array = choices.get(node_id, [])
	_visible_choices.clear()
	for choice: Dictionary in all_choices:
		var required: PackedStringArray = choice["required_flag"]
		var hide_flags: PackedStringArray = choice["hide_if_flag"]
		if not GameState.check_all_conditions(required):
			continue
		if not hide_flags.is_empty() and GameState.check_all_conditions(hide_flags):
			continue
		_visible_choices.append(choice)
	if _visible_choices.is_empty():
		return false
	if _visible_choices.size() > DialogueBox.MAX_CHOICES:
		push_error("DialogueManager: '%s' node '%s' shows %d choices; the box fits %d." % [_conversation_id, node_id, _visible_choices.size(), DialogueBox.MAX_CHOICES])
		_visible_choices.resize(DialogueBox.MAX_CHOICES)
	_choice_node = node_id
	var view: Array[Dictionary] = []
	for choice: Dictionary in _visible_choices:
		view.append({"label": TextFormat.to_plain(choice["label"]), "visited": _visited.has(_visit_key(node_id, choice))})
	var targets: Dictionary = _conversation["targets"]
	_box.show_choices(view, not targets.is_empty())
	return true


func _on_choice_selected(index: int) -> void:
	if not is_active() or index < 0 or index >= _visible_choices.size():
		return
	var choice := _visible_choices[index]
	_visited[_visit_key(_choice_node, choice)] = true
	_return_node = ""
	_enter_node(choice["next_node"])


func _on_present_clue_requested() -> void:
	var scroll := get_tree().get_first_node_in_group(DetectiveScroll.GROUP) as DetectiveScroll
	if scroll == null:
		push_error("DialogueManager: this scene has no DetectiveScroll, so no clue can be presented.")
		return
	_box.set_busy()
	scroll.open_for_presenting(_on_clue_picked)


## Called by the Detective Scroll. [param clue_id] is "" if the player backed out.
func _on_clue_picked(clue_id: String) -> void:
	if not is_active():
		return
	var menu := _choice_node
	if clue_id.is_empty():
		_offer_choices(menu)
		return
	var reaction := _target_node(clue_id)
	var correct := not reaction.is_empty()
	if correct:
		AudioManager.play_ui(AudioManager.SOUND_AHA)
		_box.show_aha()
	else:
		# A gentle, funny "not quite": no penalty, the player just tries again.
		AudioManager.play_ui(AudioManager.SOUND_WRONG_CLUE)
		_box.show_wrong_clue()
		var wrong_nodes: PackedStringArray = _conversation["wrong_nodes"]
		if not wrong_nodes.is_empty():
			reaction = wrong_nodes[_wrong_clue_count % wrong_nodes.size()]
			_wrong_clue_count += 1
	clue_presented.emit(clue_id, correct)
	await get_tree().create_timer(PRESENT_REACTION_DELAY).timeout
	if not is_active():
		return
	if reaction.is_empty():
		_offer_choices(menu)
	else:
		_return_node = menu
		_enter_node(reaction)


## The node a presented clue leads to, or "" if it is not a target right now.
## A target is a node ID, or (Stage 7) a list of {required_flag, node}: the
## first entry whose conditions all hold (an entry without a flag always does).
func _target_node(clue_id: String) -> String:
	var targets: Dictionary = _conversation["targets"]
	if not targets.has(clue_id):
		return ""
	for entry: Dictionary in targets[clue_id]:
		if GameState.check_all_conditions(entry["when"]):
			return entry["node"]
	return ""


func _apply_effects(line: Dictionary) -> void:
	for flag: String in line["set_flag"]:
		GameState.set_flag(flag)
	for clue_id: String in line["add_clue"]:
		if GameState.add_clue(clue_id):
			_box.notify_clue_added(GameData.get_clue_name(clue_id))
			AudioManager.play_ui(AudioManager.SOUND_CLUE_ADDED)
	for myth_id: String in line["add_myth_entry"]:
		if GameState.unlock_myth(myth_id):
			_box.notify_myth_added(GameData.get_myth_title(myth_id))
			AudioManager.play_ui(AudioManager.SOUND_CLUE_ADDED)
	for item_id: String in line["add_item"]:
		if GameState.add_item(item_id):
			AudioManager.play_sfx(AudioManager.SOUND_ITEM_GET)
	for item_id: String in line["remove_item"]:
		GameState.remove_item(item_id)
	if not String(line["open_inspection"]).is_empty():
		_pending_overlay = {"kind": OVERLAY_INSPECTION, "id": line["open_inspection"]}
	if not String(line["open_minigame"]).is_empty():
		_pending_overlay = {"kind": OVERLAY_MINIGAME, "id": line["open_minigame"]}
	if line["open_ending"]:
		_pending_overlay = {"kind": OVERLAY_ENDING, "id": ""}


## Where a line goes when it gives no "side": the side the speaker is already on;
## otherwise NPCs on the right, and Itaios and Melo opposite an NPC (or Itaios
## left and Melo right when the partners talk together).
func _default_side(speaker_id: String) -> String:
	for side: String in SIDES:
		if _box.get_participant(side) == speaker_id:
			return side
	if not PARTNERS.has(speaker_id):
		return "right"
	var right := _box.get_participant("right")
	if not right.is_empty() and not PARTNERS.has(right):
		return "left"
	return "left" if speaker_id == "itaios" else "right"


func _speaker_name(speaker_id: String) -> String:
	return GameData.get_speaker_name(speaker_id)


func _visit_key(node_id: String, choice: Dictionary) -> String:
	return "%s/%s/%s" % [_conversation_id, node_id, choice["next_node"]]


func _hide_during_dialogue() -> void:
	_hidden.clear()
	for node: Node in get_tree().get_nodes_in_group(HIDE_GROUP):
		if "visible" in node and bool(node.get("visible")):
			node.set("visible", false)
			_hidden.append(weakref(node))


func _restore_hidden() -> void:
	for ref: WeakRef in _hidden:
		var node := ref.get_ref() as Node
		if node != null:
			node.set("visible", true)
	_hidden.clear()


# --- Loading and checking the JSON ------------------------------------------------

## Checks [param data] strictly and returns a clean conversation, or {} if it
## cannot run. Every problem is logged as a red error.
## A new game forgets which choices were already picked.
func _on_state_reset() -> void:
	_visited.clear()


## The choices already picked (drawn faded), for SaveManager.
func get_save_data() -> Dictionary:
	return {"visited": _visited.keys()}


## Restores [method get_save_data]. Call it after GameState.from_dict(), whose
## state_reset signal clears the list.
func load_save_data(data: Dictionary) -> void:
	_visited.clear()
	var visited: Variant = data.get("visited", [])
	if typeof(visited) == TYPE_ARRAY:
		for key: Variant in visited:
			if typeof(key) == TYPE_STRING:
				_visited[key] = true


func _parse(data: Dictionary, path: String) -> Dictionary:
	if data.is_empty():
		return {}  # DataLoader has already reported the file
	var errors := PackedStringArray()
	var file_id := path.get_file().get_basename()
	for key: Variant in data:
		if not _TOP_KEYS.has(key):
			errors.append("unknown top-level key '%s'" % key)

	var conversation_id := _get_string(data, "conversation_id", "the file", errors, true)
	if not conversation_id.is_empty() and conversation_id != file_id:
		errors.append("conversation_id '%s' must match the file name '%s'" % [conversation_id, file_id])

	var nodes := {}
	var raw_nodes := _get_dict(data, "nodes", "the file", errors)
	var line_ids := {}
	for node_id: Variant in raw_nodes:
		if typeof(raw_nodes[node_id]) != TYPE_ARRAY:
			errors.append("node '%s' must be a list [ ... ] of lines" % node_id)
			continue
		var lines: Array[Dictionary] = []
		var index := 0
		for raw_line: Variant in raw_nodes[node_id]:
			var line := _parse_line(raw_line, "node '%s' line %d" % [node_id, index + 1], errors)
			if not line.is_empty():
				if line_ids.has(line["line_id"]):
					errors.append("line_id '%s' is used twice" % line["line_id"])
				line_ids[line["line_id"]] = true
				lines.append(line)
			index += 1
		nodes[String(node_id)] = lines

	var choices := {}
	var raw_choices := _get_dict(data, "choices", "the file", errors)
	for node_id: Variant in raw_choices:
		if typeof(raw_choices[node_id]) != TYPE_ARRAY:
			errors.append("choices for '%s' must be a list [ ... ]" % node_id)
			continue
		var list: Array[Dictionary] = []
		var index := 0
		for raw_choice: Variant in raw_choices[node_id]:
			var choice := _parse_choice(raw_choice, "choice %d of '%s'" % [index + 1, node_id], errors)
			if not choice.is_empty():
				list.append(choice)
			index += 1
		choices[String(node_id)] = list

	var known := {END_NODE: true}  # every node that exists: has lines and/or choices
	for node_id: String in nodes:
		known[node_id] = true
	for node_id: String in choices:
		known[node_id] = true
	for node_id: String in choices:
		for choice: Dictionary in choices[node_id]:
			_check_node(choice["next_node"], "choice '%s' in '%s'" % [choice["label"], node_id], known, errors)

	var next_nodes := {}
	var raw_next := _get_dict(data, "next_nodes", "the file", errors)
	for node_id: Variant in raw_next:
		var target: Variant = raw_next[node_id]
		if typeof(target) != TYPE_STRING:
			errors.append("next_nodes '%s' must be a node ID string" % node_id)
			continue
		if not known.has(node_id):
			errors.append("next_nodes names an unknown node '%s'" % node_id)
		if _check_node(target, "next_nodes '%s'" % node_id, known, errors):
			next_nodes[String(node_id)] = target

	var targets := {}  # clue_id -> [{when, node}], the first that holds wins
	var raw_targets := _get_dict(data, "present_clue_targets", "the file", errors)
	for clue_id: Variant in raw_targets:
		var target: Variant = raw_targets[clue_id]
		var where := "present_clue_targets '%s'" % clue_id
		if not GameData.has_clue(clue_id):
			errors.append("present_clue_targets uses unknown clue '%s' (add it to data/chN/clues.json)" % clue_id)
		var options: Array[Dictionary] = []
		if typeof(target) == TYPE_STRING:
			if _check_node(target, where, known, errors):
				options.append({"when": PackedStringArray(), "node": target})
		elif typeof(target) == TYPE_ARRAY:
			for raw_option: Variant in target:
				if typeof(raw_option) != TYPE_DICTIONARY:
					errors.append("%s: each entry must be an object { \"required_flag\"?, \"node\" }" % where)
					continue
				var option: Dictionary = raw_option
				for key: Variant in option:
					if not _START_KEYS.has(key):
						errors.append("%s has an unknown key '%s'" % [where, key])
				var node := _get_string(option, "node", where, errors, true)
				if not node.is_empty() and node != END_NODE and _check_node(node, where, known, errors):
					options.append({"when": _get_string_list(option, "required_flag", where, errors), "node": node})
		else:
			errors.append("%s must be a node ID, or a list of { \"required_flag\"?, \"node\" }" % where)
		if not options.is_empty():
			targets[String(clue_id)] = options

	var item_starts := {}
	var raw_item_starts := _get_dict(data, "item_starts", "the file", errors)
	for item_id: Variant in raw_item_starts:
		var node: Variant = raw_item_starts[item_id]
		if not GameData.has_item(item_id):
			errors.append("item_starts uses unknown item '%s' (add it to data/chN/items.json)" % item_id)
		elif typeof(node) != TYPE_STRING:
			errors.append("item_starts '%s' must be a node ID string" % item_id)
		elif _check_node(node, "item_starts '%s'" % item_id, known, errors):
			item_starts[String(item_id)] = node

	var wrong_nodes := PackedStringArray()
	if data.has("wrong_clue_nodes"):
		if typeof(data["wrong_clue_nodes"]) != TYPE_ARRAY:
			errors.append("wrong_clue_nodes must be a list of node IDs")
		else:
			for node_id: Variant in data["wrong_clue_nodes"]:
				if typeof(node_id) == TYPE_STRING and _check_node(node_id, "wrong_clue_nodes", known, errors):
					wrong_nodes.append(node_id)
				elif typeof(node_id) != TYPE_STRING:
					errors.append("wrong_clue_nodes must only hold node ID strings")
	if not targets.is_empty() and wrong_nodes.is_empty():
		errors.append("a conversation with present_clue_targets needs wrong_clue_nodes for gentle wrong-clue reactions")

	var participants := {}
	var raw_participants := _get_dict(data, "participants", "the file", errors)
	for side: Variant in raw_participants:
		var speaker_id: Variant = raw_participants[side]
		if not SIDES.has(side):
			errors.append("participants side '%s' must be \"left\" or \"right\"" % side)
		elif typeof(speaker_id) != TYPE_STRING or not GameData.has_speaker(speaker_id):
			errors.append("participants '%s' must be a speaker ID from data/ui/speakers.json" % side)
		else:
			participants[String(side)] = speaker_id

	var start_node := DEFAULT_START_NODE
	if data.has("start_node"):
		start_node = _get_string(data, "start_node", "the file", errors, true)
	var conditional_starts: Array[Dictionary] = []
	if data.has("conditional_starts"):
		if typeof(data["conditional_starts"]) != TYPE_ARRAY:
			errors.append("conditional_starts must be a list [ { \"required_flag\": ..., \"node\": ... } ]")
		else:
			var index := 0
			for raw_start: Variant in data["conditional_starts"]:
				index += 1
				var where := "conditional_starts entry %d" % index
				if typeof(raw_start) != TYPE_DICTIONARY:
					errors.append("%s must be an object { ... }" % where)
					continue
				var entry: Dictionary = raw_start
				for key: Variant in entry:
					if not _START_KEYS.has(key):
						errors.append("%s has an unknown key '%s'" % [where, key])
				var when := _get_string_list(entry, "required_flag", where, errors)
				var node := _get_string(entry, "node", where, errors, true)
				if when.is_empty():
					errors.append("%s needs a \"required_flag\" (one flag condition or a list)" % where)
				elif not node.is_empty() and node != END_NODE and _check_node(node, where, known, errors):
					conditional_starts.append({"when": when, "node": node})
	var music := _get_string(data, "music", "the file", errors, false)
	if not music.is_empty() and not music.begins_with("res://audio/music/"):
		errors.append("music must be a path inside res://audio/music/")
		music = ""

	var speakers := PackedStringArray(participants.values())
	for node_id: String in nodes:
		for line: Dictionary in nodes[node_id]:
			if not speakers.has(line["speaker"]):
				speakers.append(line["speaker"])

	for problem: String in errors:
		push_error("DialogueManager: '%s': %s." % [path, problem])
	if not known.has(start_node) or start_node == END_NODE:
		push_error("DialogueManager: '%s' cannot start: there is no node '%s'." % [path, start_node])
		return {}
	return {
		"id": file_id,
		"start": start_node,
		"conditional_starts": conditional_starts,
		"participants": participants,
		"music": music,
		"targets": targets,
		"item_starts": item_starts,
		"wrong_nodes": wrong_nodes,
		"nodes": nodes,
		"choices": choices,
		"next": next_nodes,
		"speakers": speakers,
	}


func _parse_line(raw: Variant, where: String, errors: PackedStringArray) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		errors.append("%s must be an object { ... }" % where)
		return {}
	var data: Dictionary = raw
	for key: Variant in data:
		if not _LINE_KEYS.has(key):
			errors.append("%s has an unknown key '%s'" % [where, key])
	var line_id := _get_string(data, "line_id", where, errors, true)
	var speaker := _get_string(data, "speaker", where, errors, true)
	var text := _get_string(data, "text", where, errors, true)
	if line_id.is_empty() or speaker.is_empty() or text.is_empty():
		errors.append("%s is skipped (it needs line_id, speaker and text)" % where)
		return {}
	where = "line '%s'" % line_id
	if not GameData.has_speaker(speaker):
		errors.append("%s: unknown speaker '%s' (add it to data/ui/speakers.json)" % [where, speaker])
	var side := _get_string(data, "side", where, errors, false)
	if not side.is_empty() and not SIDES.has(side):
		errors.append("%s: side must be \"left\" or \"right\"" % where)
		side = ""
	var expression := _get_string(data, "expression", where, errors, false)
	if expression.is_empty():
		expression = PortraitFrame.DEFAULT_EXPRESSION
	elif not PortraitFrame.EXPRESSIONS.has(expression):
		errors.append("%s: expression '%s' must be one of %s" % [where, expression, ", ".join(PortraitFrame.EXPRESSIONS)])
		expression = PortraitFrame.DEFAULT_EXPRESSION
	var clues := _get_string_list(data, "add_clue", where, errors)
	for clue_id: String in clues:
		if not GameData.has_clue(clue_id):
			errors.append("%s: unknown clue '%s' (add it to data/chN/clues.json)" % [where, clue_id])
	var myths := _get_string_list(data, "add_myth_entry", where, errors)
	for myth_id: String in myths:
		if not GameData.has_myth(myth_id):
			errors.append("%s: unknown myth entry '%s' (add it to data/chN/myths.json)" % [where, myth_id])
	var items_added := _get_string_list(data, "add_item", where, errors)
	var items_removed := _get_string_list(data, "remove_item", where, errors)
	for item_id: String in items_added + items_removed:
		if not GameData.has_item(item_id):
			errors.append("%s: unknown item '%s' (add it to data/chN/items.json)" % [where, item_id])
	if data.has("pronunciation_notes"):
		var notes: Variant = data["pronunciation_notes"]
		if typeof(notes) != TYPE_DICTIONARY:
			errors.append("%s: \"pronunciation_notes\" must be an object { \"word\": \"how to say it\" }" % where)
		else:
			for word: Variant in notes:
				if typeof(notes[word]) != TYPE_STRING:
					errors.append("%s: pronunciation_notes '%s' must be text" % [where, word])
	_get_string(data, "direction", where, errors, false)
	var open_inspection := _get_string(data, "open_inspection", where, errors, false)
	if not open_inspection.is_empty() and GameData.get_inspection(open_inspection).is_empty():
		errors.append("%s: unknown inspection '%s' (add it to data/chN/inspections.json)" % [where, open_inspection])
		open_inspection = ""
	var open_minigame := _get_string(data, "open_minigame", where, errors, false)
	if not open_minigame.is_empty() and GameData.get_minigame(open_minigame).is_empty():
		errors.append("%s: unknown mini-game '%s' (add it to data/chN/minigames.json)" % [where, open_minigame])
		open_minigame = ""
	var open_ending: Variant = data.get("open_ending", false)
	if typeof(open_ending) != TYPE_BOOL:
		errors.append("%s: \"open_ending\" must be true or false" % where)
		open_ending = false
	return {
		"line_id": line_id,
		"speaker": speaker,
		"side": side,
		"expression": expression,
		"text": text,
		"set_flag": _get_string_list(data, "set_flag", where, errors),
		"add_clue": clues,
		"add_myth_entry": myths,
		"add_item": items_added,
		"remove_item": items_removed,
		"open_inspection": open_inspection,
		"open_minigame": open_minigame,
		"open_ending": open_ending,
	}


func _parse_choice(raw: Variant, where: String, errors: PackedStringArray) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		errors.append("%s must be an object { ... }" % where)
		return {}
	var data: Dictionary = raw
	for key: Variant in data:
		if not _CHOICE_KEYS.has(key):
			errors.append("%s has an unknown key '%s'" % [where, key])
	var label := _get_string(data, "label", where, errors, true)
	var next_node := _get_string(data, "next_node", where, errors, true)
	if label.is_empty() or next_node.is_empty():
		errors.append("%s is skipped (it needs label and next_node)" % where)
		return {}
	return {
		"label": label,
		"next_node": next_node,
		"required_flag": _get_string_list(data, "required_flag", where, errors),
		"hide_if_flag": _get_string_list(data, "hide_if_flag", where, errors),
	}


func _check_node(node_id: String, where: String, known: Dictionary, errors: PackedStringArray) -> bool:
	if known.has(node_id):
		return true
	errors.append("%s points to unknown node '%s'" % [where, node_id])
	return false


func _get_string(data: Dictionary, key: String, where: String, errors: PackedStringArray, required: bool) -> String:
	if not data.has(key):
		if required:
			errors.append("%s is missing \"%s\"" % [where, key])
		return ""
	if typeof(data[key]) != TYPE_STRING:
		errors.append("%s: \"%s\" must be text" % [where, key])
		return ""
	return data[key]


func _get_dict(data: Dictionary, key: String, where: String, errors: PackedStringArray) -> Dictionary:
	if not data.has(key):
		return {}
	if typeof(data[key]) != TYPE_DICTIONARY:
		errors.append("%s: \"%s\" must be an object { ... }" % [where, key])
		return {}
	var value: Dictionary = data[key]
	return value


## A key that may hold one string or a list of strings ("" and [] mean none).
func _get_string_list(data: Dictionary, key: String, where: String, errors: PackedStringArray) -> PackedStringArray:
	var result := PackedStringArray()
	if not data.has(key):
		return result
	var value: Variant = data[key]
	if typeof(value) == TYPE_STRING:
		if not String(value).is_empty():
			result.append(value)
	elif typeof(value) == TYPE_ARRAY:
		for item: Variant in value:
			if typeof(item) == TYPE_STRING and not String(item).is_empty():
				result.append(item)
			else:
				errors.append("%s: \"%s\" must only hold text IDs" % [where, key])
	else:
		errors.append("%s: \"%s\" must be an ID or a list of IDs" % [where, key])
	return result
