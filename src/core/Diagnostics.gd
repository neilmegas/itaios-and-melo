extends Node2D
## Stage 0 self-test scene. Developer tool only, NOT gameplay.
##
## It is the main scene until TitleScreen exists. After that it stays in the
## project as a self-test that the DebugConsole can open. It checks the Stage 0
## contract on screen:
## - 480x270 world, integer scaling, Nearest filtering (sharp pixels)
## - AssetLoader: labeled placeholder textures and fallback blips for missing files
## - Equal-sized standees and portrait frames for Itaios and Melo
## - UI drawn on its own CanvasLayer
## - Master / Music / SFX / Voice buses and the input map
##
## The text here is developer-facing, so it is allowed to live in code
## (player-facing text must live in data/, see CLAUDE.md).

## None of these files exist yet, on purpose. Each one should appear as a
## placeholder (procedural sprites for the two character sheets, labeled
## checkerboards for the rest), or as real art once a file with that name is added.
const BACKGROUND := "res://art/backgrounds/bg_diagnostics.png"
const ITAIOS_STANDEE := "res://art/characters/itaios.png"
const MELO_STANDEE := "res://art/characters/melo.png"
const CHARACTER_FRAME := Vector2(48, 64)
const ITAIOS_PORTRAIT := "res://art/portraits/itaios/itaios_neutral.png"
const MELO_PORTRAIT := "res://art/portraits/melo/melo_neutral.png"
const ITEM_ICONS := [
	"res://art/items/clay_shard.png",
	"res://art/items/olive_sprig.png",
	"res://art/items/owl_coin.png",
]

## Number key (physical position) -> [bus name, audio file that does not exist yet].
const AUDIO_TESTS := {
	KEY_1: ["Music", "res://audio/music/mus_diagnostics.ogg"],
	KEY_2: ["SFX", "res://audio/sfx/sfx_diagnostics.ogg"],
	KEY_3: ["Voice", "res://audio/voice/ch1/diag_voice_test.ogg"],
}

const REQUIRED_BUSES := ["Master", "Music", "SFX", "Voice"]

## toggle_fullscreen comes first so Alt+Enter counts as fullscreen, not advance_dialogue.
const WATCHED_ACTIONS := [
	"toggle_fullscreen", "pause_menu", "interact", "examine", "advance_dialogue",
	"toggle_satchel", "toggle_scroll", "toggle_map", "potters_eye", "show_hotspots",
	"hint", "toggle_debug_console", "cursor_left", "cursor_right", "cursor_up", "cursor_down",
]

const BASE_SIZE := Vector2i(480, 270)
const PORTRAIT_SIZE := 64
const UI_LAYER := 10  # HUD layer, see the CanvasLayer table in CLAUDE.md
const FONT_SIZE := 8
const TEXT_COLOR := Color(1.0, 0.98, 0.92)
const OUTLINE_COLOR := Color(0.12, 0.08, 0.16)
const FRAME_COLOR := Color(0.23, 0.16, 0.10)
const PANEL_COLOR := Color(0.10, 0.09, 0.15, 0.88)

var _players: Dictionary = {}  # physical keycode -> AudioStreamPlayer
var _label_settings: LabelSettings
var _info: Label
var _melo: Sprite2D
var _melo_base_y := 0.0
var _time := 0.0
var _last_action := "none yet"
var _last_sound := "none yet"


func _ready() -> void:
	_label_settings = LabelSettings.new()
	_label_settings.font_size = FONT_SIZE
	_label_settings.font_color = TEXT_COLOR
	_label_settings.outline_size = 2
	_label_settings.outline_color = OUTLINE_COLOR

	_build_world()
	_build_ui()
	_build_audio()
	get_tree().root.size_changed.connect(_refresh_info)
	_refresh_info()
	print("[Diagnostics] Stage 0 self-test running. Placeholders in use: %d" % AssetLoader.get_missing_assets().size())


func _process(delta: float) -> void:
	_time += delta
	# Melo floats gently beside Itaios. The bob snaps to whole art pixels.
	_melo.position.y = _melo_base_y + roundf(sin(_time * 2.2) * 2.0)


func _unhandled_input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event != null and key_event.pressed and not key_event.echo:
		if _players.has(key_event.physical_keycode):
			_play_test_sound(key_event.physical_keycode)
			return

	for action: String in WATCHED_ACTIONS:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			_last_action = action
			if action == "toggle_fullscreen":
				_toggle_fullscreen()
			elif action == "pause_menu":
				get_tree().quit()
			_refresh_info()
			return


# --- World layer (pixel art, 480x270) ----------------------------------------

func _build_world() -> void:
	var background := Sprite2D.new()
	background.name = "Background"
	background.centered = false
	background.texture = AssetLoader.load_texture(BACKGROUND)
	add_child(background)

	# Equal partners: same 48x64 canvas, side by side, left of the background's
	# centred label so it stays readable. Melo floats a little higher.
	_show_first_frame(_add_sprite("Itaios", ITAIOS_STANDEE, Vector2(64, 128)))
	_melo = _add_sprite("Melo", MELO_STANDEE, Vector2(120, 124))
	_show_first_frame(_melo)
	_melo_base_y = _melo.position.y

	# 24x24 item icons on the right side.
	for i in ITEM_ICONS.size():
		_add_sprite("Item%d" % i, ITEM_ICONS[i], Vector2(356 + i * 32, 134))


## Character art is a sprite sheet of 48x64 cells; show just the first idle frame.
func _show_first_frame(sprite: Sprite2D) -> void:
	var size := sprite.texture.get_size()
	sprite.hframes = maxi(1, floori(size.x / CHARACTER_FRAME.x))
	sprite.vframes = maxi(1, floori(size.y / CHARACTER_FRAME.y))
	sprite.frame = 0


func _add_sprite(node_name: String, path: String, at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = node_name
	sprite.texture = AssetLoader.load_texture(path)
	sprite.position = at
	add_child(sprite)
	return sprite


# --- UI layer (separate CanvasLayer) -------------------------------------------

func _build_ui() -> void:
	var ui := CanvasLayer.new()
	ui.name = "UI"
	ui.layer = UI_LAYER
	add_child(ui)

	_info = _make_label(Vector2(6, 4), Vector2(236, 72), HORIZONTAL_ALIGNMENT_LEFT)
	ui.add_child(_info)

	var help := _make_label(Vector2(238, 4), Vector2(236, 62), HORIZONTAL_ALIGNMENT_RIGHT)
	help.text = "\n".join(PackedStringArray([
		"1 / 2 / 3: Music / SFX / Voice blip",
		"F11 or Alt+Enter: fullscreen",
		"Click, right-click, I, J, M, E, H, Tab:",
		"input test",
		"Esc: quit",
	]))
	ui.add_child(help)

	# Mock dialogue row: identical frames for both partners, text panel between.
	_add_portrait_frame(ui, "ItaiosPortrait", ITAIOS_PORTRAIT, Vector2(8, 194))
	_add_portrait_frame(ui, "MeloPortrait", MELO_PORTRAIT, Vector2(404, 194))

	var panel := ColorRect.new()
	panel.name = "DialoguePanel"
	panel.color = PANEL_COLOR
	panel.position = Vector2(80, 194)
	panel.size = Vector2(320, 68)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(panel)

	var line := _make_label(Vector2(86, 198), Vector2(308, 60), HORIZONTAL_ALIGNMENT_LEFT)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.text = "ITAIOS: Melo, the pictures are missing!\nMELO: No worries, the placeholders keep everything running."
	ui.add_child(line)


func _make_label(at: Vector2, box: Vector2, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.position = at
	label.size = box
	label.horizontal_alignment = align
	label.label_settings = _label_settings
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _add_portrait_frame(parent: Node, node_name: String, path: String, at: Vector2) -> void:
	var frame := ColorRect.new()
	frame.name = node_name
	frame.color = FRAME_COLOR
	frame.position = at
	frame.size = Vector2(PORTRAIT_SIZE + 4, PORTRAIT_SIZE + 4)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(frame)

	var portrait := TextureRect.new()
	portrait.texture = AssetLoader.load_texture(path)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_SCALE
	portrait.position = Vector2(2, 2)
	portrait.size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(portrait)


# --- Audio -------------------------------------------------------------------

func _build_audio() -> void:
	for keycode: int in AUDIO_TESTS:
		var test: Array = AUDIO_TESTS[keycode]
		var player := AudioStreamPlayer.new()
		player.name = "%sTest" % test[0]
		player.bus = test[0]
		player.stream = AssetLoader.load_audio(test[1])
		add_child(player)
		_players[keycode] = player


func _play_test_sound(keycode: int) -> void:
	var player: AudioStreamPlayer = _players[keycode]
	player.play()
	_last_sound = "%s bus" % player.bus
	_refresh_info()


# --- Helpers -----------------------------------------------------------------

func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _refresh_info() -> void:
	var window := DisplayServer.window_get_size()
	var pixel_scale := maxi(1, mini(
		floori(float(window.x) / float(BASE_SIZE.x)),
		floori(float(window.y) / float(BASE_SIZE.y))
	))
	var nearest := int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", -1)) == 0

	var buses := PackedStringArray()
	for bus: String in REQUIRED_BUSES:
		buses.append("%s %s" % [bus, "OK" if AudioServer.get_bus_index(bus) >= 0 else "MISSING"])

	var actions_ok := 0
	for action: String in WATCHED_ACTIONS:
		if InputMap.has_action(action):
			actions_ok += 1

	_info.text = "\n".join(PackedStringArray([
		"ITAIOS & MELO - Stage 0 Diagnostics",
		"Window %dx%d | Pixel scale x%d | Filter %s" % [window.x, window.y, pixel_scale, "Nearest" if nearest else "NOT NEAREST"],
		"Buses: " + ", ".join(buses),
		"Input actions %d/%d | Placeholders %d" % [actions_ok, WATCHED_ACTIONS.size(), AssetLoader.get_missing_assets().size()],
		"Last action: %s" % _last_action,
		"Last sound: %s" % _last_sound,
	]))
