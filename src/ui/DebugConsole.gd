class_name DebugConsole
extends CanvasLayer
## Developer test panel. F9 (or the key left of 1) opens and closes it; Esc closes it.
## Runs on CanvasLayer 100 (CLAUDE.md section 3).
##
## DEBUG BUILDS ONLY: in a release export OS.is_debug_build() is false and this
## node deletes itself on start, so players can never open it (CLAUDE.md section 11).
## Its text is developer-facing, so it may live in code (CLAUDE.md section 2, rule 3).
##
## Tabs: Rooms (jump anywhere), Items (add/remove), Clues (add/remove), Flags
## (inspect, toggle, add), State (reset, unlock rooms, print). The command line
## at the bottom accepts the same actions as text, plus the Stage 4 tools
## (myth, suspect, inspect, hint, sense), the Stage 5 tools (flashback,
## minigame, chapter) and the Stage 6 tools (save, load, slots, ach, unach,
## title); type "help".

const ACTION_TOGGLE := &"toggle_debug_console"
const ACTION_CLOSE := &"pause_menu"
const DIAGNOSTICS_SCENE := "res://scenes/core/Diagnostics.tscn"
const OUTPUT_LINES := 3
const HELP_TEXT := "room <id> | item <id> | drop <id> | clue <id> | unclue <id> | flag <name> [true|false|number] | unflag <name> | unlock <id|all> | myth <id> | unmyth <id> | suspect <id> | inspect <id> | uninspect <id> | hint | sense | flashback <id> | minigame <id|solve> | chapter | save | load <slot> | slots | ach [id] | unach <id|all> | title | reset | state | help"

const COLOR_PANEL := Color(0.07, 0.08, 0.13, 0.94)
const COLOR_BUTTON := Color(0.17, 0.2, 0.3)
const COLOR_BUTTON_HOVER := Color(0.25, 0.3, 0.45)
const COLOR_BUTTON_ON := Color(0.2, 0.42, 0.26)
const COLOR_TEXT := Color(0.93, 0.95, 1.0)
const COLOR_DIM := Color(0.62, 0.68, 0.8)

var _panel: PanelContainer
var _status: Label
var _tabs: TabContainer
var _rooms_box: HFlowContainer
var _items_box: HFlowContainer
var _clues_box: HFlowContainer
var _flags_box: VBoxContainer
var _state_label: Label
var _clue_field: LineEdit
var _flag_field: LineEdit
var _command: LineEdit
var _output: Label
var _output_lines: PackedStringArray = PackedStringArray()
var _dirty: bool = true


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	layer = 100
	_build()
	_panel.visible = false
	for state_signal: Signal in [
		GameState.inventory_changed, GameState.clues_changed, GameState.unlocked_rooms_changed,
		GameState.state_reset, GameState.suspects_changed, GameState.myths_changed, GameState.details_changed,
	]:
		state_signal.connect(_mark_dirty)
	GameState.flags_changed.connect(func(_flag: String, _value: Variant) -> void: _mark_dirty())
	GameState.room_changed.connect(func(_room: String, _previous: String) -> void: _mark_dirty())


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION_TOGGLE):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open() and event.is_action_pressed(ACTION_CLOSE):
		close()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not is_open():
		return
	_status.text = "DEBUG CONSOLE   room: %s (%s)   playtime: %s   F9/Esc closes" % [
		GameState.current_room if not GameState.current_room.is_empty() else "-",
		GameState.current_chapter, _format_time(GameState.playtime_seconds),
	]
	if _dirty:
		_dirty = false
		_refresh()


## Opens or closes the panel.
func toggle() -> void:
	if is_open():
		close()
	else:
		open()


func open() -> void:
	_panel.visible = true
	_dirty = true
	_command.grab_focus()


func close() -> void:
	_panel.visible = false
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and _panel.is_ancestor_of(focused):
		focused.release_focus()


func is_open() -> bool:
	return _panel != null and _panel.visible


## Runs one text command (the same ones as the command line). Returns its reply.
func run_command(text: String) -> String:
	var words := text.strip_edges().split(" ", false)
	if words.is_empty():
		return ""
	var command := words[0].to_lower()
	var argument := words[1] if words.size() > 1 else ""
	var reply := ""
	match command:
		"help", "?":
			reply = HELP_TEXT
		"room", "go":
			reply = _jump_to(argument)
		"item", "give":
			reply = "Added %s." % argument if GameState.add_item(argument) else "Could not add '%s' (unknown or already held)." % argument
		"drop":
			reply = "Removed %s." % argument if GameState.remove_item(argument) else "'%s' is not in the satchel." % argument
		"clue":
			reply = "Clue %s added." % argument if GameState.add_clue(argument) else "Clue '%s' already known (or empty)." % argument
		"unclue":
			reply = "Clue %s removed." % argument if GameState.remove_clue(argument) else "Clue '%s' was not known." % argument
		"flag":
			reply = _set_flag_command(argument, words[2] if words.size() > 2 else "")
		"unflag":
			GameState.clear_flag(argument)
			reply = "Flag %s cleared." % argument
		"unlock":
			reply = _unlock(argument)
		"myth":
			reply = _unlock_myth(argument)
		"unmyth":
			reply = "Myth %s locked again." % argument if GameState.lock_myth(argument) else "Myth '%s' was not unlocked." % argument
		"suspect":
			if not GameData.has_suspect(argument):
				reply = "No suspect '%s'. Suspects: %s" % [argument, ", ".join(GameData.get_suspect_ids())]
			else:
				GameState.add_suspect_note(argument)
				reply = "Suspect %s is in the Scroll." % argument
		"inspect":
			reply = _open_inspection(argument)
		"uninspect":
			GameState.clear_found_details(argument)
			reply = "Every detail of %s is hidden again." % argument
		"hint":
			reply = _give_hint()
		"sense":
			var ui := SceneRouter.get_ui()
			close()
			reply = "Driada Sense!" if ui != null and ui.use_driada_sense() else "Driada Sense cannot start right now."
		"flashback":
			reply = _open_flashback(argument)
		"minigame":
			reply = _minigame_command(argument)
		"chapter":
			var ui := SceneRouter.get_ui()
			close()
			reply = "Chapter banner shown." if ui != null and ui.show_chapter_complete() else "The chapter banner cannot show right now."
		"save":
			reply = "Saved to slot %d." % SaveManager.get_active_slot() if SaveManager.save_now() \
				else "Nothing saved: no profile is being played, or the game is busy (a conversation, puzzle or fade)."
		"load":
			reply = _load_slot(argument)
		"slots":
			reply = _describe_slots()
		"ach":
			reply = _achievement_command(argument)
		"unach":
			reply = _lock_achievement(argument)
		"title":
			close()
			reply = "Back to the title screen." if SaveManager.return_to_title() else "Cannot go to the title right now."
		"reset":
			reply = _reset_state()
		"state":
			print(JSON.stringify(GameState.to_dict(), "  "))
			reply = "State printed to the Output panel."
		_:
			reply = "Unknown command '%s'. Type help." % command
	_log(reply)
	return reply


# --- Actions ------------------------------------------------------------------

func _load_slot(argument: String) -> String:
	if not argument.is_valid_int():
		return "Usage: load <slot>, where slot is 1 to %d." % SaveManager.SLOT_COUNT
	var slot := argument.to_int()
	if SaveManager.get_slot_summary(slot)["state"] != SaveManager.STATE_OK:
		return "Slot %d has no adventure to load. Type slots." % slot
	close()
	return "Loading slot %d." % slot if SaveManager.load_slot(slot) else "Cannot load slot %d right now." % slot


func _describe_slots() -> String:
	var parts: PackedStringArray = []
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		var summary := SaveManager.get_slot_summary(slot)
		var state := String(summary["state"])
		if state == SaveManager.STATE_OK:
			parts.append("%d: %s, %s, %s, %s" % [slot, summary["name"], summary["chapter"], summary["room_id"],
				ChapterComplete.format_time(float(summary["playtime_seconds"]))])
		else:
			parts.append("%d: %s" % [slot, state])
	var active := SaveManager.get_active_slot()
	return "%s (playing: %s)" % [" | ".join(parts), str(active) if active > 0 else "none"]


func _achievement_command(achievement_id: String) -> String:
	if achievement_id.is_empty():
		return "Achievements %d of %d: %s" % [AchievementManager.get_unlocked_count(),
			AchievementManager.get_achievement_ids().size(), ", ".join(AchievementManager.get_unlocked_ids())]
	if AchievementManager.get_achievement(achievement_id).is_empty():
		return "No achievement '%s'. Achievements: %s" % [achievement_id, ", ".join(AchievementManager.get_achievement_ids())]
	return "Achievement %s unlocked (close the console to see its card)." % achievement_id if AchievementManager.unlock(achievement_id) \
		else "Achievement %s was already unlocked." % achievement_id


func _lock_achievement(argument: String) -> String:
	if argument == "all":
		AchievementManager.reset_progress()
		return "Every achievement and counter reset."
	if AchievementManager.lock(argument):
		return "Achievement %s locked again." % argument
	return "Achievement '%s' was not unlocked." % argument

func _jump_to(room_id: String) -> String:
	if not GameData.has_room(room_id):
		return "No room '%s'. Rooms: %s" % [room_id, ", ".join(GameData.get_room_ids())]
	if not SceneRouter.go_to_room(room_id):
		return "Cannot go to '%s' right now (see Output for errors)." % room_id
	close()
	return "Going to %s." % room_id


func _set_flag_command(flag_name: String, value_text: String) -> String:
	if flag_name.is_empty():
		return "Usage: flag <name> [true|false|number]"
	if value_text.is_empty():
		_toggle_flag(flag_name)
	elif value_text.to_lower() in ["true", "on", "yes"]:
		GameState.set_flag(flag_name, true)
	elif value_text.to_lower() in ["false", "off", "no"]:
		GameState.set_flag(flag_name, false)
	elif value_text.is_valid_int():
		GameState.set_flag(flag_name, value_text.to_int())
	else:
		return "Flag values are true, false or a whole number."
	return "%s = %s" % [flag_name, str(GameState.get_flag(flag_name))]


func _toggle_flag(flag_name: String) -> void:
	var value: Variant = GameState.get_flag(flag_name)
	if typeof(value) == TYPE_INT:
		GameState.set_flag(flag_name, int(value) + 1)
	else:
		GameState.set_flag(flag_name, not GameState.is_flag_set(flag_name))


func _unlock(argument: String) -> String:
	if argument == "all" or argument.is_empty():
		for room_id: String in GameData.get_room_ids():
			GameState.unlock_room(room_id)
		return "Every room is unlocked on the City Map."
	if not GameData.has_room(argument):
		return "No room '%s'." % argument
	GameState.unlock_room(argument)
	return "%s unlocked on the City Map." % argument


func _unlock_myth(myth_id: String) -> String:
	if not GameData.has_myth(myth_id):
		return "No myth '%s'. Myths: %s" % [myth_id, ", ".join(GameData.get_myth_ids())]
	return "Myth %s unlocked (unread)." % myth_id if GameState.unlock_myth(myth_id) else "Myth '%s' is already unlocked." % myth_id


func _open_inspection(inspection_id: String) -> String:
	if not GameData.has_inspection(inspection_id):
		return "No inspection '%s'. Inspections: %s" % [inspection_id, ", ".join(GameData.get_inspection_ids())]
	var ui := SceneRouter.get_ui()
	close()
	if ui == null or not ui.open_potters_eye(inspection_id):
		return "Potter's Eye cannot open right now (no room, or a conversation is running)."
	return "Potter's Eye: %s." % inspection_id


func _open_flashback(flashback_id: String) -> String:
	if not GameData.has_flashback(flashback_id):
		return "No flashback '%s'. Flashbacks: %s" % [flashback_id, ", ".join(GameData.get_flashback_ids())]
	var ui := SceneRouter.get_ui()
	close()
	if ui == null or not ui.open_flashback(flashback_id):
		return "The flashback cannot open right now (no room, or something else is open)."
	return "Flashback: %s." % flashback_id


## "minigame <id>" opens one; "minigame solve" finishes the open one at once.
func _minigame_command(argument: String) -> String:
	var ui := SceneRouter.get_ui()
	if ui == null:
		return "No game UI."
	if argument == "solve":
		var game: MiniGame = ui.minigames.get_game()
		if game == null:
			return "No mini-game is open."
		game.solve_instantly()
		close()
		return "Mini-game %s solved." % game.minigame_id
	if not GameData.has_minigame(argument):
		return "No mini-game '%s'. Mini-games: %s" % [argument, ", ".join(GameData.get_minigame_ids())]
	close()
	if not ui.open_minigame(argument):
		return "The mini-game cannot open right now (no room, or something else is open)."
	return "Mini-game: %s." % argument


func _give_hint() -> String:
	var ui := SceneRouter.get_ui()
	if ui == null:
		return "No game UI."
	var objective := String(ui.hints.get_current_objective().get("id", "(all done)"))
	var tier := ui.hints.get_next_tier() + 1
	close()
	ui.request_hint()
	return "Hint for %s, tier %d." % [objective, tier]


func _reset_state() -> String:
	GameState.reset()
	if SceneRouter.reload_room():
		close()
	return "State reset to a new game (this room reloads)."


# --- Panel --------------------------------------------------------------------

func _refresh() -> void:
	_clear(_rooms_box)
	for room_id: String in GameData.get_room_ids():
		var here := room_id == GameState.current_room
		var mark := "  [here]" if here else ("  [map]" if GameState.is_room_unlocked(room_id) else "")
		_rooms_box.add_child(_button("%s%s" % [room_id, mark], _log_command.bind("room " + room_id), here))

	_clear(_items_box)
	for item_id: String in GameData.get_item_ids():
		var held := GameState.has_item(item_id)
		_items_box.add_child(_button(("[x] " if held else "[ ] ") + item_id, _log_command.bind(("drop " if held else "item ") + item_id), held))

	_clear(_clues_box)
	var clue_ids: Array[String] = GameData.get_clue_ids()
	for clue_id: String in GameState.clues:
		if not clue_ids.has(clue_id):
			clue_ids.append(clue_id)
	if clue_ids.is_empty():
		_clues_box.add_child(_label("No clues.json yet. Type a clue ID below to add one.", COLOR_DIM))
	for clue_id: String in clue_ids:
		var known := GameState.has_clue(clue_id)
		_clues_box.add_child(_button(("[x] " if known else "[ ] ") + clue_id, _log_command.bind(("unclue " if known else "clue ") + clue_id), known))

	_clear(_flags_box)
	var names := _known_flag_names()
	if names.is_empty():
		_flags_box.add_child(_label("No flags set yet. Type a name below to add one.", COLOR_DIM))
	for flag_name: String in names:
		var row := HBoxContainer.new()
		var value: Variant = GameState.get_flag(flag_name, null)
		var shown := "(not set)" if value == null else str(value)
		row.add_child(_button("%s = %s" % [flag_name, shown], _log_command.bind("flag " + flag_name), GameState.is_flag_set(flag_name)))
		if value != null:
			row.add_child(_button("clear", _log_command.bind("unflag " + flag_name)))
		_flags_box.add_child(row)

	var state := GameState.to_dict()
	var ui := SceneRouter.get_ui()
	var hint_text := "-"
	if ui != null and ui.hints != null:
		hint_text = "%s (next tier %d)" % [String(ui.hints.get_current_objective().get("id", "all done")), ui.hints.get_next_tier() + 1]
	_state_label.text = "Satchel: %s\nClues: %s\nSuspects: %s\nMyths: %s (unread: %d)\nPotter's Eye found: %s\nHint objective: %s\nMap rooms: %s" % [
		_join(state["inventory"]), _join(state["clues"]), str(state["suspects"]),
		_join(state["myths"]), GameState.get_unread_myth_count(), str(state["found_details"]), hint_text,
		_join(state["unlocked_rooms"]),
	]


## Flags that are set, plus every flag the current room's hotspots mention.
func _known_flag_names() -> Array[String]:
	var names: Array[String] = []
	for flag_name: Variant in GameState.flags:
		names.append(String(flag_name))
	var room := SceneRouter.get_current_room()
	if room != null:
		for node: Node in room.find_children("*", "Area2D", true, false):
			var hotspot := node as Hotspot
			if hotspot == null:
				continue
			for flag_text: String in [hotspot.required_flag, hotspot.hide_when_flag, hotspot.show_when_flag, hotspot.sets_flag,
					hotspot.magic_sensed_flag]:
				var flag_name := flag_text.strip_edges().trim_prefix("!").strip_edges()
				if not flag_name.is_empty() and not names.has(flag_name):
					names.append(flag_name)
	names.sort()
	return names


func _build() -> void:
	var theme := _make_theme()
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.theme = theme
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	_panel.add_child(column)
	_status = _label("", COLOR_TEXT)
	column.add_child(_status)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_tabs)

	_rooms_box = _flow_tab("Rooms", "Click a room to fade there. [map] = on the City Map.")
	var room_tools := _rooms_box.get_parent()
	room_tools.add_child(_button("Unlock all rooms on the map", _log_command.bind("unlock all")))
	room_tools.add_child(_button("Open the Diagnostics self-test", _open_diagnostics))

	_items_box = _flow_tab("Items", "Click to add [ ] or remove [x] an item.")
	_clues_box = _flow_tab("Clues", "Click to add [ ] or remove [x] a clue.")
	_clue_field = _field_row(_clues_box.get_parent(), "clue_id", "Add clue", func(text: String) -> void: _log_command("clue " + text))

	var flags_tab := _scroll_tab("Flags", "Click a flag to toggle it (numbers count up). Hotspot flags in this room are listed too.")
	_flags_box = VBoxContainer.new()
	_flags_box.add_theme_constant_override("separation", 1)
	flags_tab.add_child(_flags_box)
	_flag_field = _field_row(flags_tab, "flag_name", "Toggle flag", func(text: String) -> void: _log_command("flag " + text))

	var state_tab := _scroll_tab("State", "")
	var state_buttons := HFlowContainer.new()
	state_buttons.add_child(_button("Reset state (new game)", _log_command.bind("reset")))
	state_buttons.add_child(_button("Print state to Output", _log_command.bind("state")))
	state_tab.add_child(state_buttons)
	_state_label = _label("", COLOR_TEXT)
	_state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	state_tab.add_child(_state_label)

	_command = LineEdit.new()
	_command.placeholder_text = "Type a command (help) and press Enter"
	_command.text_submitted.connect(_on_command_submitted)
	column.add_child(_command)
	_output = _label("", COLOR_DIM)
	_output.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_output)


func _make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 8
	var panel := StyleBoxFlat.new()
	panel.bg_color = COLOR_PANEL
	panel.set_content_margin_all(4)
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_stylebox("panel", "TabContainer", _box(Color(0.1, 0.12, 0.19), 3))
	for state: String in ["normal", "focus", "disabled"]:
		theme.set_stylebox(state, "Button", _box(COLOR_BUTTON, 2))
	theme.set_stylebox("hover", "Button", _box(COLOR_BUTTON_HOVER, 2))
	theme.set_stylebox("pressed", "Button", _box(COLOR_BUTTON_ON, 2))
	theme.set_stylebox("normal", "LineEdit", _box(Color(0.03, 0.04, 0.07), 2))
	theme.set_stylebox("focus", "LineEdit", _box(Color(0.05, 0.06, 0.1), 2))
	theme.set_stylebox("tab_selected", "TabContainer", _box(COLOR_BUTTON_HOVER, 3))
	theme.set_stylebox("tab_unselected", "TabContainer", _box(COLOR_BUTTON, 3))
	theme.set_stylebox("tab_hovered", "TabContainer", _box(COLOR_BUTTON_HOVER, 3))
	theme.set_color("font_color", "Label", COLOR_TEXT)
	theme.set_color("font_color", "Button", COLOR_TEXT)
	theme.set_constant("h_separation", "HFlowContainer", 3)
	theme.set_constant("v_separation", "HFlowContainer", 2)
	return theme


func _box(color: Color, margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_content_margin_all(margin)
	box.content_margin_top = 1
	box.content_margin_bottom = 1
	return box


func _scroll_tab(title: String, hint: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	scroll.add_child(box)
	if not hint.is_empty():
		box.add_child(_label(hint, COLOR_DIM))
	return box


func _flow_tab(title: String, hint: String) -> HFlowContainer:
	var box := _scroll_tab(title, hint)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(flow)
	return flow


func _field_row(parent: Node, placeholder: String, button_text: String, action: Callable) -> LineEdit:
	var row := HBoxContainer.new()
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var submit := func(text: String) -> void:
		if not text.strip_edges().is_empty():
			action.call(text.strip_edges())
			field.clear()
	field.text_submitted.connect(submit)
	row.add_child(field)
	row.add_child(_button(button_text, func() -> void: submit.call(field.text)))
	parent.add_child(row)
	return field


func _button(text: String, action: Callable, highlighted: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	if highlighted:
		button.add_theme_stylebox_override("normal", _box(COLOR_BUTTON_ON, 2))
	button.pressed.connect(action)
	return button


func _label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	return label


func _clear(container: Node) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _log_command(text: String) -> void:
	run_command(text)
	_dirty = true


func _log(text: String) -> void:
	if text.is_empty():
		return
	print("[DebugConsole] " + text)
	_output_lines.append(text)
	while _output_lines.size() > OUTPUT_LINES:
		_output_lines.remove_at(0)
	if _output != null:
		_output.text = "\n".join(_output_lines)


func _on_command_submitted(text: String) -> void:
	_command.clear()
	_log("> " + text)
	_log_command(text)


func _open_diagnostics() -> void:
	if SceneRouter.go_to_scene(DIAGNOSTICS_SCENE):
		close()


func _mark_dirty() -> void:
	_dirty = true


static func _join(values: Variant) -> String:
	var parts := PackedStringArray()
	if typeof(values) == TYPE_ARRAY:
		for value: Variant in values:
			parts.append(str(value))
	return "-" if parts.is_empty() else ", ".join(parts)


static func _format_time(seconds: float) -> String:
	var total := floori(seconds)
	return "%d:%02d" % [floori(total / 60.0), total % 60]
