class_name BaseRoom
extends Node2D
## Base class for every room. Rooms are scenes that inherit scenes/core/BaseRoom.tscn.
##
## Layers (in draw order):
## - Background (Sprite2D): art/backgrounds/bg_<room_id>.png via AssetLoader.
##   Optional placeholder geometry goes in nodes in the "blockout" group; it is
##   shown only while the background art is missing.
## - WalkableArea (NavigationRegion2D): the floor. Draw its outline; furniture on
##   the floor is cut out with NavigationObstacle2D children that have
##   "Affect Navigation Mesh" on. The floor is re-baked when the room loads.
## - DepthBounds/TopY and BottomY (Marker2D): character scale goes from
##   [member scale_at_top] at TopY (back wall) to [member scale_at_bottom] at BottomY.
## - YSortEntities (y-sorted): Itaios, Melo, NPCs and props people can walk behind.
## - ForegroundProps: always drawn in front of characters.
## - Hotspots: clickable Hotspot areas. They do not draw.
## - EntryMarkers: EntryMarker spawn points used by SceneRouter ("default" and
##   one per room you can arrive from).
## - Camera2D: follows Itaios, clamped to the background, whole-pixel positions.
##
## The cursor, subtitles, satchel, map and Detective Scroll are persistent UI
## owned by SceneRouter (scenes/ui/GameUI.tscn); the room tells them what is
## under the mouse.
##
## Clicking the floor walks Itaios there (and cancels any queued interaction).
## Clicking a hotspot walks him to its walk marker first, then the hotspot acts.
## MELO_REACH hotspots send Melo flying instead.
## While an item from the satchel is held, clicking a hotspot uses the item on
## it, and clicking empty space puts the item back.
## While subtitles are showing, a click skips to the next line instead.
## While a conversation, the Detective Scroll or Potter's Eye is open, the room
## ignores clicks ([method is_world_input_blocked]).
##
## Melo's toolkit (Stage 4): [method use_driada_sense] sends out her olive-leaf
## ring, [method celebrate_melo] is her flutter and sparkles when she reaches
## something, and [method say_beat] plays her hints.
##
## Stage 7: [member arrival_conversation_id] starts a conversation by itself when
## the room has faded in (a cutscene), while [member arrival_condition] holds.
## Driada Sense also plays a hotspot's "sensed" lines the first time it reaches
## it (Hotspot.sensed_flag), and a magic hotspot's own "sensed" lines replace the
## chapter's "real magic" bark the first time.

## Emitted when a partner reaches a clicked hotspot, just before it acts.
## [param partner] is the Itaios or Melo node that got there.
signal hotspot_reached(hotspot: Hotspot, partner: Node2D)
## Emitted when Driada Sense starts. [param found_magic] is true if any hotspot
## here has mythic magic.
signal driada_sense_started(found_magic: bool)

## Input action names (CLAUDE.md section 9). They move to an input singleton later.
const ACTION_INTERACT := &"interact"
const BACKGROUND_PATH := "res://art/backgrounds/bg_%s.png"
const BLOCKOUT_GROUP := &"blockout"
## A click within this many pixels of the walkable floor counts as "on the floor".
const FLOOR_PICK_DISTANCE := 1.5

## Room ID from data/chN/rooms.json, for example "ch1_workshop".
@export var room_id: String = ""
## Background art. Empty = art/backgrounds/bg_<room_id>.png.
@export_file("*.png", "*.webp") var background_path: String = ""
## Room size in pixels, used while the background art is missing.
## Real art sets the size itself. Wider than 480 = a scrolling room.
@export var room_size: Vector2i = Vector2i(480, 270)
## Character scale at TopY (the back wall). Stage 13: 0.86 (was 0.78), so the
## scale is 1.0 at mid-floor, where the art is drawn at its own size: adults
## about a third of the room's height, the partners about 75-80% of an adult.
@export_range(0.25, 2.0, 0.01) var scale_at_top: float = 0.86
## Character scale at BottomY (the foreground). Stage 13: 1.14 (was 1.05).
@export_range(0.25, 2.0, 0.01) var scale_at_bottom: float = 1.14
## How quickly the camera catches up with Itaios. 0 = locked to him.
@export_range(0.0, 30.0, 0.5) var camera_follow_speed: float = 6.0
## A conversation (data/chN/dialogue/<id>.json) that starts by itself once the
## room has faded in, for example a cutscene on the first visit. (Stage 7)
@export var arrival_conversation_id: String = ""
## The arrival conversation only starts while this flag condition holds, for
## example "!ch1_saw_arrest". Let the conversation set that flag, so it plays
## once. Empty = every time the partners arrive. (Stage 7)
@export var arrival_condition: String = ""

var _camera_position: Vector2 = Vector2.ZERO
var _blockout_shown: bool = true

@onready var background: Sprite2D = $Background
@onready var walkable_area: NavigationRegion2D = $WalkableArea
@onready var top_y: Marker2D = $DepthBounds/TopY
@onready var bottom_y: Marker2D = $DepthBounds/BottomY
@onready var entities: Node2D = $YSortEntities
@onready var camera: Camera2D = $Camera2D
@onready var itaios: Itaios = %Itaios
@onready var melo: Melo = %Melo
@onready var entry_markers: Node = get_node_or_null("EntryMarkers")

var _beat_counters: Dictionary = {}  # line key -> how many beats have played
var _driada_sense: DriadaSense


func _ready() -> void:
	process_priority = 10  # after the characters have moved this frame
	_setup_background()
	_bake_walkable_area()

	for child: Node in entities.get_children():
		if child.has_method("attach_to_room"):
			child.call("attach_to_room", self)
	melo.follow(itaios)
	var entry := SceneRouter.register_room(self)
	if not entry.is_empty():
		place_party_at_entry(entry)

	_setup_camera()
	if not arrival_conversation_id.is_empty():
		if SceneRouter.is_transitioning():
			SceneRouter.room_change_finished.connect(_on_room_change_finished, CONNECT_ONE_SHOT)
		else:
			_start_arrival_conversation.call_deferred()  # a room run on its own (F6)


func _exit_tree() -> void:
	SceneRouter.unregister_room(self)


func _process(delta: float) -> void:
	_update_camera(delta)


func _unhandled_input(event: InputEvent) -> void:
	if is_world_input_blocked():
		return  # the dialogue box or the Scroll reads this click instead
	if event.is_action_pressed(ACTION_INTERACT):
		get_viewport().set_input_as_handled()
		if SceneRouter.is_transitioning():
			return
		var ui := SceneRouter.get_ui()
		if ui != null and ui.subtitles.is_playing():
			ui.subtitles.skip_line()
			return
		click_at(get_global_mouse_position())


# --- Public API ---------------------------------------------------------------

## Does what a left-click at [param world_pos] does: walk on the floor, or go to
## the hotspot there and interact (using the held satchel item, if any).
## Any queued interaction is cancelled first.
func click_at(world_pos: Vector2) -> void:
	if not is_navigation_ready():
		return
	var held_item := _get_held_item()
	var hotspot := hotspot_at(world_pos)
	if hotspot == null:
		if not held_item.is_empty():
			_put_item_back()  # clicking empty space puts the item back in the satchel
			return
		melo.follow(itaios)
		itaios.walk_to(closest_floor_point(world_pos))  # no callback: cancels a queued one
		return
	_put_item_back()  # the item is "in hand" for this interaction now
	if hotspot.is_melo_reach():
		itaios.stop()
		itaios.face_towards(hotspot.get_walk_point().x)
		melo.fly_to(hotspot.get_walk_point(), _on_partner_arrived.bind(hotspot, melo, held_item))
	else:
		melo.follow(itaios)
		itaios.walk_to(closest_floor_point(hotspot.get_walk_point()), _on_partner_arrived.bind(hotspot, itaios, held_item))


## True while a conversation, the Detective Scroll or Potter's Eye is open, so
## clicks must not walk the partners around behind it.
func is_world_input_blocked() -> bool:
	if DialogueManager.is_active():
		return true
	var ui := SceneRouter.get_ui()
	return ui != null and ui.is_modal_open()


## What a click at [param world_pos] would do, for the cursor:
## {"verb": StringName, "name": String, "hotspot": Hotspot or null}.
func describe_point(world_pos: Vector2) -> Dictionary:
	var hotspot := hotspot_at(world_pos)
	if hotspot != null:
		return {"verb": hotspot.get_cursor_verb(), "name": hotspot.display_name, "hotspot": hotspot}
	var verb := SmartCursor.VERB_WALK if is_on_floor(world_pos) else SmartCursor.VERB_DEFAULT
	return {"verb": verb, "name": "", "hotspot": null}


## Plays the next beat of [param beats] as subtitles over the speakers' heads.
## Beats cycle per [param key], so clicking again gives the next lines.
## Lines by anyone but Itaios and Melo appear over [param anchor].
## [param on_finished] runs after the last line (at once if there are no lines).
func say_next(key: String, beats: Array, anchor: Node2D = null, on_finished: Callable = Callable()) -> void:
	var ui := SceneRouter.get_ui()
	if beats.is_empty() or ui == null:
		if on_finished.is_valid():
			on_finished.call()
		return
	var index: int = _beat_counters.get(key, 0)
	_beat_counters[key] = index + 1
	var beat: Array = beats[index % beats.size()]
	ui.subtitles.play(beat, {"itaios": itaios, "melo": melo}, anchor, on_finished)


## Plays one [param beat] (a list of lines) as subtitles, for example one of
## Melo's hints. Lines by anyone but Itaios and Melo appear over [param anchor].
func say_beat(beat: Array, anchor: Node2D = null, on_finished: Callable = Callable()) -> void:
	var ui := SceneRouter.get_ui()
	if beat.is_empty() or ui == null:
		if on_finished.is_valid():
			on_finished.call()
		return
	ui.subtitles.play(beat, {"itaios": itaios, "melo": melo}, anchor, on_finished)


## A burst of twinkling pixel stars at [param world_pos] in this room
## (SparkleBurst.GOLD, or SparkleBurst.MAGIC for purple and gold).
func spawn_sparkles(world_pos: Vector2, palette: Array[Color] = SparkleBurst.GOLD) -> SparkleBurst:
	return SparkleBurst.spawn(self, world_pos, palette)


## Melo's happy flutter with a burst of sparkles and a sparkle sound (when she
## reaches a MELO_REACH hotspot).
func celebrate_melo() -> void:
	melo.flutter()
	spawn_sparkles(melo.get_body_center())
	AudioManager.play_ui(AudioManager.SOUND_SPARKLE)


## Every Hotspot in this room (hidden ones included).
func get_hotspots() -> Array[Hotspot]:
	var result: Array[Hotspot] = []
	for node: Node in find_children("*", "Area2D", true, false):
		var hotspot := node as Hotspot
		if hotspot != null:
			result.append(hotspot)
	return result


## Melo's Driada Sense: a golden olive-leaf ring grows out from her and every
## interactive hotspot here twinkles with an outline for DriadaSense.DURATION
## seconds. If any of them has mythic magic it glows purple and gold, the magic
## chime plays, Melo says her "real magic" bark, and that hotspot's
## magic_sensed_flag is set. Returns null (and does nothing) while one is running.
func use_driada_sense() -> DriadaSense:
	if is_instance_valid(_driada_sense):
		return null
	var active: Array[Hotspot] = []
	for hotspot: Hotspot in get_hotspots():
		if hotspot.is_active():
			active.append(hotspot)
	_driada_sense = DriadaSense.new()
	_driada_sense.name = "DriadaSense"
	_driada_sense.setup(melo.get_body_center(), active)
	_driada_sense.hotspot_revealed.connect(_on_hotspot_revealed)
	_driada_sense.magic_revealed.connect(_on_magic_revealed)
	add_child(_driada_sense)
	melo.flutter()
	AudioManager.play_ui(AudioManager.SOUND_DRIADA_SENSE)
	var found_magic := _driada_sense.found_magic()
	print("[%s] Driada Sense: %d hotspots, mythic magic: %s" % [room_id, _driada_sense.get_target_count(), found_magic])
	driada_sense_started.emit(found_magic)
	AchievementManager.record(AchievementManager.STAT_DRIADA_SENSE_USED)
	return _driada_sense


## True while Driada Sense is on screen.
func is_driada_sense_active() -> bool:
	return is_instance_valid(_driada_sense)


## Plays the current chapter's next witty fallback line of [param kind]
## (GameData.FALLBACK_ITEM_WITH_ITEM or FALLBACK_ITEM_ON_HOTSPOT).
func say_fallback(kind: String, anchor: Node2D = null, on_finished: Callable = Callable()) -> void:
	say_next("fallback:" + kind, GameData.get_fallback_beats(GameState.current_chapter, kind), anchor, on_finished)


## Sends Melo back to Itaios' side if she is still waiting where she flew to.
func return_melo() -> void:
	if melo.mode == Melo.Mode.HOLD:
		melo.follow(itaios)


## The EntryMarker with [param entry_id], or null.
func find_entry_marker(entry_id: String) -> EntryMarker:
	if entry_markers == null:
		return null
	for child: Node in entry_markers.get_children():
		var marker := child as EntryMarker
		if marker != null and marker.get_entry_id() == entry_id:
			return marker
	return null


## Moves Itaios to the EntryMarker [param entry_id] at once, facing the way it
## says, with Melo beside him. A missing marker falls back to "default" (with a
## red error), then to the positions saved in the scene.
func place_party_at_entry(entry_id: String) -> void:
	var marker := find_entry_marker(entry_id)
	if marker == null and entry_id != EntryMarker.DEFAULT_ID:
		push_error("BaseRoom '%s': no EntryMarker '%s', using '%s'." % [room_id, entry_id, EntryMarker.DEFAULT_ID])
		marker = find_entry_marker(EntryMarker.DEFAULT_ID)
	if marker == null:
		return
	itaios.teleport_to(marker.global_position, marker.facing_left)
	melo.place_beside(itaios)


## Character scale for a feet position at [param world_y], from DepthBounds.
func depth_scale_at(world_y: float) -> float:
	var top := top_y.global_position.y
	var bottom := bottom_y.global_position.y
	if is_equal_approx(top, bottom):
		return scale_at_bottom
	var t := clampf(inverse_lerp(top, bottom, world_y), 0.0, 1.0)
	return lerpf(scale_at_top, scale_at_bottom, t)


## The topmost enabled hotspot under [param world_pos], or null.
func hotspot_at(world_pos: Vector2) -> Hotspot:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = world_pos
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = 1 << (Hotspot.COLLISION_LAYER - 1)
	var best: Hotspot = null
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_point(query, 32):
		var hotspot := hit.get("collider") as Hotspot
		if hotspot == null or not hotspot.is_active() or not is_ancestor_of(hotspot):
			continue
		if best == null or hotspot.hover_priority > best.hover_priority:
			best = hotspot
	return best


## The walkable point closest to [param world_pos].
func closest_floor_point(world_pos: Vector2) -> Vector2:
	if not is_navigation_ready():
		return world_pos
	return NavigationServer2D.map_get_closest_point(walkable_area.get_navigation_map(), world_pos)


## True if [param world_pos] is on the walkable floor.
func is_on_floor(world_pos: Vector2) -> bool:
	return is_navigation_ready() and closest_floor_point(world_pos).distance_to(world_pos) <= FLOOR_PICK_DISTANCE


## False for the first frame or two, until the navigation map has synced.
func is_navigation_ready() -> bool:
	return NavigationServer2D.map_get_iteration_id(walkable_area.get_navigation_map()) > 0


## Size of the room in pixels (the background's size).
func get_room_size() -> Vector2i:
	return room_size


# --- Setup --------------------------------------------------------------------

func _setup_background() -> void:
	var path := background_path if not background_path.is_empty() else BACKGROUND_PATH % room_id
	var has_art := AssetLoader.has_texture(path)
	background.centered = false
	background.position = Vector2.ZERO
	background.texture = AssetLoader.load_texture(path, room_size)
	if has_art:
		room_size = Vector2i(background.texture.get_size())

	# Blockout geometry stands in for missing art and hides once real art exists.
	var has_blockout := false
	for node: Node in get_tree().get_nodes_in_group(BLOCKOUT_GROUP):
		if is_ancestor_of(node) and node is CanvasItem:
			(node as CanvasItem).visible = not has_art
			has_blockout = true
	if has_blockout and not has_art:
		background.self_modulate.a = 0.0  # hide the checkerboard, keep the blockout
	_blockout_shown = not has_art
	# The loop above shows every blockout prop, including ones a hotspot has
	# hidden (an item already picked up, a prop that appears later), so the
	# hotspots hide theirs again. (Stage 8)
	var hotspot_parent := get_node_or_null("Hotspots")
	if hotspot_parent != null:
		for child: Node in hotspot_parent.get_children():
			if child is Hotspot:
				(child as Hotspot).refresh_state()


## True while the room shows its blockout geometry (its background art is
## missing). Hotspots use it so a linked blockout prop never shows over real art.
func is_blockout_shown() -> bool:
	return _blockout_shown


func _bake_walkable_area() -> void:
	var navigation := walkable_area.navigation_polygon
	if navigation == null:
		push_error("BaseRoom '%s': WalkableArea has no NavigationPolygon, so nobody can walk." % room_id)
		return
	if navigation.get_outline_count() > 0:
		walkable_area.bake_navigation_polygon(false)  # also cuts out NavigationObstacle2D furniture


func _setup_camera() -> void:
	camera.position_smoothing_enabled = false
	camera.limit_smoothed = false
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = room_size.x
	camera.limit_bottom = room_size.y
	camera.process_priority = process_priority + 1
	camera.make_current()
	_camera_position = _clamp_camera(itaios.global_position)
	camera.global_position = _camera_position.round()


# --- Per frame ----------------------------------------------------------------

func _update_camera(delta: float) -> void:
	var target := _clamp_camera(itaios.global_position)
	if camera_follow_speed <= 0.0:
		_camera_position = target
	else:
		_camera_position = _camera_position.lerp(target, 1.0 - exp(-camera_follow_speed * delta))
	camera.global_position = _camera_position.round()


## Keeps the camera's view inside the room. Rooms narrower than the screen are centred.
func _clamp_camera(point: Vector2) -> Vector2:
	var half := get_viewport_rect().size * 0.5
	var size := Vector2(room_size)
	return Vector2(
		clampf(point.x, half.x, size.x - half.x) if size.x > half.x * 2.0 else size.x * 0.5,
		clampf(point.y, half.y, size.y - half.y) if size.y > half.y * 2.0 else size.y * 0.5
	)


func _on_partner_arrived(hotspot: Hotspot, partner: Node2D, held_item: String) -> void:
	if not is_instance_valid(hotspot) or not hotspot.is_active():
		return
	# Equal partners: both turn to the object, whoever got there.
	itaios.face_towards(hotspot.global_position.x)
	melo.face_towards(hotspot.global_position.x)
	if partner == melo:
		itaios.face_towards(melo.global_position.x)
	AudioManager.play_ui(AudioManager.SOUND_INTERACT)
	var detail := String(hotspot.get_cursor_verb())
	if not held_item.is_empty():
		detail += ", using " + held_item
	print("[%s] %s reached '%s' (%s)" % [room_id, partner.name, hotspot.hotspot_id, detail])
	hotspot_reached.emit(hotspot, partner)
	if hotspot.interaction_type != Hotspot.InteractionType.DOOR:
		AchievementManager.record(AchievementManager.STAT_HOTSPOTS_USED, hotspot.hotspot_id)  # each thing once
	hotspot.interact(self, partner, held_item)


## The first time Driada Sense reaches a magic hotspot: the purple-gold chime,
## a magic sparkle burst and Melo's bark (or, the first time this hotspot's
## magic is sensed, its own "sensed" lines). Later magic hotspots in the same
## sense only twinkle.
func _on_magic_revealed(hotspot: Hotspot) -> void:
	if not is_instance_valid(_driada_sense) or _driada_sense.has_meta(&"magic_announced"):
		return
	if SceneRouter.is_transitioning() or is_world_input_blocked():
		return  # leaving the room, or something else has the stage: no bark
	_driada_sense.set_meta(&"magic_announced", true)
	AudioManager.play_ui(AudioManager.SOUND_MYTHIC_MAGIC)
	spawn_sparkles(melo.get_body_center(), SparkleBurst.MAGIC)
	melo.face_towards(hotspot.global_position.x)
	var first_time := hotspot.mark_magic_sensed()
	hotspot.mark_sensed()
	AchievementManager.record(AchievementManager.STAT_MYTHIC_MAGIC_SENSED, hotspot.hotspot_id)
	if first_time and hotspot.has_sensed_lines():
		var own := GameData.get_hotspot_beats(hotspot.hotspot_id, GameData.LINES_SENSED)
		say_next("%s:%s" % [hotspot.hotspot_id, GameData.LINES_SENSED], own, hotspot)
		return
	var beats := GameData.get_driada_beats(GameState.current_chapter, GameData.DRIADA_LINES_MAGIC)
	say_next("driada:" + GameData.DRIADA_LINES_MAGIC, beats, hotspot)


## Stage 7: Driada Sense reached a hotspot. A plain (not magic) hotspot sets its
## sensed_flag, records its sensed_clue_id and, the first time, says its "sensed"
## lines. Magic hotspots are handled by [method _on_magic_revealed].
func _on_hotspot_revealed(hotspot: Hotspot) -> void:
	if not is_instance_valid(hotspot) or hotspot.has_mythic_magic:
		return
	if SceneRouter.is_transitioning() or is_world_input_blocked():
		return
	if hotspot.mark_sensed() and hotspot.has_sensed_lines():
		melo.face_towards(hotspot.global_position.x)
		var beats := GameData.get_hotspot_beats(hotspot.hotspot_id, GameData.LINES_SENSED)
		say_next("%s:%s" % [hotspot.hotspot_id, GameData.LINES_SENSED], beats, hotspot)


func _on_room_change_finished(_room_id: String) -> void:
	_start_arrival_conversation()


## Starts [member arrival_conversation_id] if this room is on screen, nothing
## else is talking and [member arrival_condition] holds (Stage 7).
func _start_arrival_conversation() -> void:
	if not is_inside_tree() or SceneRouter.get_current_room() != self:
		return
	if DialogueManager.is_active() or not GameState.check_condition(arrival_condition):
		return
	itaios.stop()
	DialogueManager.start(arrival_conversation_id)


func _get_held_item() -> String:
	var ui := SceneRouter.get_ui()
	return ui.satchel.get_selected_item() if ui != null else ""


func _put_item_back() -> void:
	var ui := SceneRouter.get_ui()
	if ui != null:
		ui.satchel.deselect()
