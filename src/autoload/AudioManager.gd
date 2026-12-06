extends Node
## Plays every sound in the game: music with smooth crossfades, sound effects,
## UI sounds, and the soft procedural "text blips" that stand in for voices.
##
## Autoload (no class_name, see CLAUDE.md section 11).
## - Every file goes through AssetLoader, so a missing file never crashes
##   (CLAUDE.md section 7). It is still logged in AssetLoader.get_missing_assets().
## - Every player is on a named bus, never on Master (CLAUDE.md section 8).
## - Text blips are generated in code. They are not files, so they are never
##   "missing". Voice acting replaces them in a later stage.
## - A few feedback sounds (the "Aha!" chime, "new clue", "not quite") have a
##   built-in chime that plays while their file is missing, like SmartCursor's
##   built-in glyphs. Every other missing file plays AssetLoader's fallback blip.
##
## Examples:
## [codeblock]
## AudioManager.play_music("res://audio/music/mus_ch1_agora.ogg")   # crossfades
## AudioManager.play_ui(AudioManager.SOUND_AHA)
## AudioManager.play_text_blip(AudioManager.BLIP_MELO)
## [/codeblock]

## Bus names (CLAUDE.md section 8). Code elsewhere uses these constants.
const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const BUS_VOICE := &"Voice"
## Text blips are a UI sound for now. Voice acting will use BUS_VOICE.
const TEXT_BLIP_BUS := BUS_SFX

## UI sounds. Missing files fall back to a built-in sound (see the class notes).
const SOUND_INTERACT := "res://audio/sfx/ui_interact.ogg"
const SOUND_AHA := "res://audio/sfx/ui_aha.ogg"
const SOUND_CLUE_ADDED := "res://audio/sfx/ui_clue_added.ogg"
const SOUND_WRONG_CLUE := "res://audio/sfx/ui_wrong_clue.ogg"
## Stage 4: Melo's toolkit and the Potter's Eye.
const SOUND_HINT := "res://audio/sfx/ui_hint.ogg"
const SOUND_DRIADA_SENSE := "res://audio/sfx/ui_driada_sense.ogg"
const SOUND_MYTHIC_MAGIC := "res://audio/sfx/ui_mythic_magic.ogg"
const SOUND_SPARKLE := "res://audio/sfx/ui_sparkle.ogg"
const SOUND_POTTERS_EYE := "res://audio/sfx/ui_potters_eye.ogg"
## Stage 5: flashbacks, mini-games and the end of a chapter.
const SOUND_ITEM_GET := "res://audio/sfx/ui_item_get.ogg"
const SOUND_FLASHBACK := "res://audio/sfx/ui_flashback.ogg"
const SOUND_PAGE_TURN := "res://audio/sfx/ui_page_turn.ogg"
const SOUND_CLAY_CLINK := "res://audio/sfx/sfx_clay_clink.ogg"
const SOUND_PIECE_LIFT := "res://audio/sfx/sfx_piece_lift.ogg"
const SOUND_CHAPTER_COMPLETE := "res://audio/sfx/ui_chapter_complete.ogg"
## Stage 9: the Sky Dome's three star-rings each sing their own chord as they lock.
const SOUND_STAR_CHORDS: Array[String] = [
	"res://audio/sfx/sfx_star_chord_1.ogg",
	"res://audio/sfx/sfx_star_chord_2.ogg",
	"res://audio/sfx/sfx_star_chord_3.ogg",
]
## Stage 10: the Olympian Crest Lock chimes one bell per matched symbol, rising
## up a C-major scale (the first match plays the first, and so on).
const SOUND_CREST_CHIMES: Array[String] = [
	"res://audio/sfx/sfx_crest_chime_1.ogg",
	"res://audio/sfx/sfx_crest_chime_2.ogg",
	"res://audio/sfx/sfx_crest_chime_3.ogg",
	"res://audio/sfx/sfx_crest_chime_4.ogg",
	"res://audio/sfx/sfx_crest_chime_5.ogg",
	"res://audio/sfx/sfx_crest_chime_6.ogg",
	"res://audio/sfx/sfx_crest_chime_7.ogg",
	"res://audio/sfx/sfx_crest_chime_8.ogg",
]
## Stage 6: an achievement unlocked, and menu buttons (title screen, Settings).
const SOUND_ACHIEVEMENT := "res://audio/sfx/ui_achievement.ogg"
const SOUND_MENU_SELECT := "res://audio/sfx/ui_menu_select.ogg"
const SOUND_MENU_BACK := "res://audio/sfx/ui_menu_back.ogg"

## Text blip voices. Every speaker uses one of these (data/ui/speakers.json).
const BLIP_ITAIOS := &"itaios"
const BLIP_MELO := &"melo"
const BLIP_NPC := &"npc"

## Default crossfade time in seconds.
const MUSIC_FADE_SECONDS := 1.5
## Volume used for "silent" (fully faded out) players.
const SILENT_DB := -80.0
## Blips closer together than this are skipped, so fast text never buzzes.
const BLIP_MIN_INTERVAL_MSEC := 45
## Each blip's pitch varies randomly by up to this much, so it sounds like speech.
const BLIP_PITCH_JITTER := 0.07

const _MIX_RATE := 22050
const _SFX_POOL_SIZE := 6
const _BLIP_POOL_SIZE := 3

## Built-in voices for text blips. Each note: [start_s, start_hz, end_hz, length_s, overtone].
## Itaios: warm and mid. Melo: light and airy, a little higher. NPCs: lower and rounder.
const _BLIP_NOTES := {
	&"itaios": [[0.0, 300.0, 330.0, 0.05, 0.30]],
	&"melo": [[0.0, 640.0, 720.0, 0.045, 0.12]],
	&"npc": [[0.0, 205.0, 190.0, 0.06, 0.40]],
}
const _BLIP_VOLUME := 0.16

## Built-in chimes for UI sounds whose file is missing. Same note format.
const _BUILTIN_CHIMES := {
	"res://audio/sfx/ui_aha.ogg": [  # bright rising arpeggio: C5 E5 G5 C6
		[0.00, 523.25, 523.25, 0.30, 0.25],
		[0.07, 659.25, 659.25, 0.30, 0.25],
		[0.14, 783.99, 783.99, 0.32, 0.25],
		[0.21, 1046.5, 1046.5, 0.50, 0.20],
	],
	"res://audio/sfx/ui_clue_added.ogg": [  # little sparkle: G5 then D6
		[0.00, 783.99, 783.99, 0.18, 0.20],
		[0.09, 1174.66, 1174.66, 0.32, 0.15],
	],
	"res://audio/sfx/ui_wrong_clue.ogg": [  # gentle, playful "bwoop bwoop"
		[0.00, 440.0, 415.3, 0.14, 0.30],
		[0.16, 349.23, 329.63, 0.24, 0.30],
	],
	"res://audio/sfx/ui_hint.ogg": [  # Melo's friendly "ting-ting": E5 then A5
		[0.00, 659.25, 698.46, 0.16, 0.15],
		[0.09, 880.0, 880.0, 0.26, 0.10],
	],
	"res://audio/sfx/ui_driada_sense.ogg": [  # an airy rising swirl of leaves
		[0.00, 392.0, 523.25, 0.40, 0.08],
		[0.10, 587.33, 783.99, 0.42, 0.08],
		[0.22, 880.0, 1174.66, 0.46, 0.05],
	],
	"res://audio/sfx/ui_mythic_magic.ogg": [  # shimmering E-major chime with a slow beat
		[0.00, 329.63, 329.63, 0.95, 0.35],
		[0.00, 659.25, 659.25, 0.50, 0.15],
		[0.00, 665.0, 665.0, 0.50, 0.15],
		[0.10, 830.61, 830.61, 0.55, 0.12],
		[0.10, 837.0, 837.0, 0.55, 0.12],
		[0.20, 987.77, 987.77, 0.60, 0.10],
		[0.30, 1318.51, 1318.51, 0.70, 0.05],
		[0.30, 1327.0, 1327.0, 0.70, 0.05],
	],
	"res://audio/sfx/ui_sparkle.ogg": [  # three tiny high twinkles
		[0.00, 1318.51, 1318.51, 0.12, 0.10],
		[0.06, 1760.0, 1760.0, 0.16, 0.08],
		[0.12, 2093.0, 2093.0, 0.24, 0.05],
	],
	"res://audio/sfx/ui_potters_eye.ogg": [  # a bright glint of the golden glass
		[0.00, 880.0, 1318.51, 0.22, 0.20],
		[0.08, 1318.51, 1760.0, 0.30, 0.10],
	],
	"res://audio/sfx/ui_flashback.ogg": [  # a dreamy harp run up into a memory
		[0.00, 392.0, 392.0, 0.60, 0.10],
		[0.08, 493.88, 493.88, 0.60, 0.10],
		[0.16, 587.33, 587.33, 0.60, 0.08],
		[0.24, 783.99, 783.99, 0.70, 0.06],
		[0.32, 987.77, 987.77, 0.80, 0.05],
	],
	"res://audio/sfx/ui_page_turn.ogg": [  # a soft papery swish
		[0.00, 260.0, 520.0, 0.12, 0.45],
		[0.05, 700.0, 380.0, 0.10, 0.45],
	],
	"res://audio/sfx/sfx_clay_clink.ogg": [  # a bright little clay "tink" with a soft knock
		[0.00, 196.0, 174.61, 0.05, 0.55],
		[0.00, 1567.98, 1520.0, 0.09, 0.40],
		[0.02, 2349.32, 2300.0, 0.12, 0.25],
	],
	"res://audio/sfx/sfx_piece_lift.ogg": [  # a tiny wooden tick
		[0.00, 880.0, 784.0, 0.04, 0.50],
	],
	"res://audio/sfx/ui_chapter_complete.ogg": [  # a happy fanfare: C E G, then a bright C chord
		[0.00, 523.25, 523.25, 0.20, 0.25],
		[0.12, 659.25, 659.25, 0.20, 0.25],
		[0.24, 783.99, 783.99, 0.20, 0.25],
		[0.40, 523.25, 523.25, 0.90, 0.20],
		[0.40, 659.25, 659.25, 0.90, 0.18],
		[0.40, 783.99, 783.99, 0.90, 0.16],
		[0.40, 1046.5, 1046.5, 1.00, 0.10],
	],
	"res://audio/sfx/ui_achievement.ogg": [  # a warm lyre flourish: G5 B5 D6, then a soft G6
		[0.00, 783.99, 783.99, 0.30, 0.18],
		[0.08, 987.77, 987.77, 0.30, 0.18],
		[0.16, 1174.66, 1174.66, 0.40, 0.15],
		[0.26, 1567.98, 1567.98, 0.60, 0.08],
		[0.26, 783.99, 783.99, 0.60, 0.12],
	],
	"res://audio/sfx/ui_menu_select.ogg": [  # a soft wooden "tock" with a high ping
		[0.00, 587.33, 659.25, 0.08, 0.35],
		[0.03, 1174.66, 1174.66, 0.12, 0.15],
	],
	"res://audio/sfx/sfx_star_chord_1.ogg": [  # a lyre strum into a C-major chord: C5 E5 G5
		[0.00, 523.25, 523.25, 0.90, 0.22],
		[0.04, 659.25, 659.25, 0.86, 0.20],
		[0.08, 783.99, 783.99, 0.82, 0.18],
	],
	"res://audio/sfx/sfx_star_chord_2.ogg": [  # the same strum, F major: F5 A5 C6
		[0.00, 698.46, 698.46, 0.90, 0.22],
		[0.04, 880.0, 880.0, 0.86, 0.20],
		[0.08, 1046.5, 1046.5, 0.82, 0.18],
	],
	"res://audio/sfx/sfx_star_chord_3.ogg": [  # and G major, a little brighter: G5 B5 D6 G6
		[0.00, 783.99, 783.99, 0.95, 0.22],
		[0.04, 987.77, 987.77, 0.90, 0.20],
		[0.08, 1174.66, 1174.66, 0.86, 0.18],
		[0.12, 1567.98, 1567.98, 0.80, 0.08],
	],
	"res://audio/sfx/sfx_crest_chime_1.ogg": [  # a golden bell, C5, with a soft octave and fifth above it (the scale rises with each match)
		[0.00, 523.25, 523.25, 0.80, 0.12],
		[0.00, 1046.5, 1046.5, 0.40, 0.06],
		[0.05, 784.88, 784.88, 0.30, 0.04],
	],
	"res://audio/sfx/sfx_crest_chime_2.ogg": [  # a golden bell, D5, with a soft octave and fifth above it
		[0.00, 587.33, 587.33, 0.80, 0.12],
		[0.00, 1174.66, 1174.66, 0.40, 0.06],
		[0.05, 881.0, 881.0, 0.30, 0.04],
	],
	"res://audio/sfx/sfx_crest_chime_3.ogg": [  # a golden bell, E5, with a soft octave and fifth above it
		[0.00, 659.25, 659.25, 0.80, 0.12],
		[0.00, 1318.5, 1318.5, 0.40, 0.06],
		[0.05, 988.88, 988.88, 0.30, 0.04],
	],
	"res://audio/sfx/sfx_crest_chime_4.ogg": [  # a golden bell, F5, with a soft octave and fifth above it
		[0.00, 698.46, 698.46, 0.80, 0.12],
		[0.00, 1396.92, 1396.92, 0.40, 0.06],
		[0.05, 1047.69, 1047.69, 0.30, 0.04],
	],
	"res://audio/sfx/sfx_crest_chime_5.ogg": [  # a golden bell, G5, with a soft octave and fifth above it
		[0.00, 783.99, 783.99, 0.80, 0.12],
		[0.00, 1567.98, 1567.98, 0.40, 0.06],
		[0.05, 1175.99, 1175.99, 0.30, 0.04],
	],
	"res://audio/sfx/sfx_crest_chime_6.ogg": [  # a golden bell, A5, with a soft octave and fifth above it
		[0.00, 880.0, 880.0, 0.80, 0.12],
		[0.00, 1760.0, 1760.0, 0.40, 0.06],
		[0.05, 1320.0, 1320.0, 0.30, 0.04],
	],
	"res://audio/sfx/sfx_crest_chime_7.ogg": [  # a golden bell, B5, with a soft octave and fifth above it
		[0.00, 987.77, 987.77, 0.80, 0.12],
		[0.00, 1975.54, 1975.54, 0.40, 0.06],
		[0.05, 1481.65, 1481.65, 0.30, 0.04],
	],
	"res://audio/sfx/sfx_crest_chime_8.ogg": [  # a golden bell, C6, with a soft octave and fifth above it
		[0.00, 1046.5, 1046.5, 0.80, 0.12],
		[0.00, 2093.0, 2093.0, 0.40, 0.06],
		[0.05, 1569.75, 1569.75, 0.30, 0.04],
	],
	"res://audio/sfx/ui_menu_back.ogg": [  # the same, falling
		[0.00, 659.25, 587.33, 0.08, 0.35],
		[0.03, 880.0, 830.61, 0.12, 0.15],
	],
}
const _CHIME_VOLUME := 0.17

var _music_players: Array[AudioStreamPlayer] = []
var _music_tweens: Dictionary = {}  # AudioStreamPlayer -> Tween
var _music_current: int = 0  # index into _music_players
var _music_path: String = ""
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_next: int = 0
var _blip_players: Array[AudioStreamPlayer] = []
var _blip_next: int = 0
var _blip_streams: Dictionary = {}  # voice -> AudioStreamWAV
var _chime_streams: Dictionary = {}  # path -> AudioStreamWAV
var _last_blip_msec: int = -BLIP_MIN_INTERVAL_MSEC


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # fades keep running while the game is paused
	for i in 2:
		_music_players.append(_make_player("Music%d" % i, BUS_MUSIC))
	for i in _SFX_POOL_SIZE:
		_sfx_players.append(_make_player("Sfx%d" % i, BUS_SFX))
	for i in _BLIP_POOL_SIZE:
		_blip_players.append(_make_player("Blip%d" % i, TEXT_BLIP_BUS))
	for voice: StringName in _BLIP_NOTES:
		_blip_streams[voice] = _synth(_BLIP_NOTES[voice], _BLIP_VOLUME)


# --- Music --------------------------------------------------------------------

## Crossfades to the track at [param path] over [param fade_seconds].
## Real tracks loop. A missing track plays AssetLoader's two-note blip once.
## Asking for the track that is already playing does nothing.
func play_music(path: String, fade_seconds: float = MUSIC_FADE_SECONDS) -> void:
	if path.is_empty():
		stop_music(fade_seconds)
		return
	if path == _music_path and _music_players[_music_current].playing:
		return
	var has_file := AssetLoader.has_audio(path)
	var stream := AssetLoader.load_audio(path, AssetLoader.AudioKind.MUSIC)
	if has_file:
		_set_looping(stream)

	var outgoing := _music_players[_music_current]
	_music_current = 1 - _music_current
	var incoming := _music_players[_music_current]
	incoming.stream = stream
	incoming.volume_db = SILENT_DB
	incoming.play()
	_fade(incoming, 1.0, fade_seconds, false)
	_fade(outgoing, 0.0, fade_seconds, true)
	_music_path = path


## Fades the music out over [param fade_seconds], then stops it.
func stop_music(fade_seconds: float = MUSIC_FADE_SECONDS) -> void:
	for player: AudioStreamPlayer in _music_players:
		_fade(player, 0.0, fade_seconds, true)
	_music_path = ""


## Path of the track playing now ("" if none).
func get_current_music() -> String:
	return _music_path


# --- Sound effects --------------------------------------------------------------

## Plays a sound effect on the SFX bus. [param pitch] 1.0 = normal.
## A missing file plays the fallback for its folder or ui_ prefix (AssetLoader AUTO).
func play_sfx(path: String, pitch: float = 1.0) -> void:
	if path.is_empty():
		return
	_play_on_pool(AssetLoader.load_audio(path), pitch)


## Plays a UI sound on the SFX bus. If the file is missing and a built-in chime
## exists for it (the SOUND_ constants), the chime plays instead of the fallback blip.
func play_ui(path: String) -> void:
	if AssetLoader.has_audio(path) or not _BUILTIN_CHIMES.has(path):
		_play_on_pool(AssetLoader.load_audio(path, AssetLoader.AudioKind.UI), 1.0)
		return
	AssetLoader.load_audio(path, AssetLoader.AudioKind.UI)  # records the missing file
	if not _chime_streams.has(path):
		_chime_streams[path] = _synth(_BUILTIN_CHIMES[path], _CHIME_VOLUME)
	var chime: AudioStreamWAV = _chime_streams[path]
	_play_on_pool(chime, 1.0)


## Plays one soft text blip in [param voice] ([constant BLIP_ITAIOS],
## [constant BLIP_MELO] or [constant BLIP_NPC]). [param pitch] shifts the voice
## (1.0 = normal), and a little random variation is added on top.
## Blips closer together than BLIP_MIN_INTERVAL_MSEC are skipped.
func play_text_blip(voice: StringName, pitch: float = 1.0) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_blip_msec < BLIP_MIN_INTERVAL_MSEC:
		return
	_last_blip_msec = now
	var stream: AudioStreamWAV = _blip_streams.get(voice, _blip_streams[BLIP_NPC])
	var player := _blip_players[_blip_next]
	_blip_next = (_blip_next + 1) % _blip_players.size()
	player.stream = stream
	player.pitch_scale = clampf(pitch, 0.25, 4.0) * randf_range(1.0 - BLIP_PITCH_JITTER, 1.0 + BLIP_PITCH_JITTER)
	player.play()


# --- Bus volumes ----------------------------------------------------------------

## Sets a bus volume from 0.0 (silent) to 1.0 (full). For the Settings sliders.
func set_bus_volume(bus: StringName, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		push_error("AudioManager: there is no audio bus called '%s'." % bus)
		return
	var value := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(value) if value > 0.0 else SILENT_DB)


## A bus volume from 0.0 (silent) to 1.0 (full).
func get_bus_volume(bus: StringName) -> float:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return 0.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(index)), 0.0, 1.0)


# --- Internals ------------------------------------------------------------------

func _make_player(player_name: String, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.bus = bus
	add_child(player)
	return player


func _play_on_pool(stream: AudioStream, pitch: float) -> void:
	var player := _sfx_players[_sfx_next]
	for i in _sfx_players.size():  # prefer a player that is free
		var candidate := _sfx_players[(_sfx_next + i) % _sfx_players.size()]
		if not candidate.playing:
			player = candidate
			break
	_sfx_next = (_sfx_players.find(player) + 1) % _sfx_players.size()
	player.stream = stream
	player.pitch_scale = clampf(pitch, 0.25, 4.0)
	player.play()


## Tweens [param player] to [param target] (0.0 to 1.0 loudness).
func _fade(player: AudioStreamPlayer, target: float, seconds: float, stop_after: bool) -> void:
	var old_tween: Tween = _music_tweens.get(player)
	if old_tween != null and old_tween.is_valid():
		old_tween.kill()
	if not player.playing:
		return
	var start := db_to_linear(player.volume_db) if player.volume_db > SILENT_DB else 0.0
	if seconds <= 0.0:
		_set_player_level(target, player)
		if stop_after:
			player.stop()
		return
	var tween := create_tween()
	tween.tween_method(_set_player_level.bind(player), start, target, seconds)
	if stop_after:
		tween.tween_callback(player.stop)
	_music_tweens[player] = tween


func _set_player_level(level: float, player: AudioStreamPlayer) -> void:
	player.volume_db = linear_to_db(level) if level > 0.001 else SILENT_DB


func _set_looping(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			var bytes_per_frame := (2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1) * (2 if wav.stereo else 1)
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = floori(float(wav.data.size()) / float(bytes_per_frame))


## Builds a short, soft, click-free sound from [param notes].
## Each note: [start_s, start_hz, end_hz, length_s, overtone]. The pitch glides
## from start_hz to end_hz; overtone adds a little of the octave above.
func _synth(notes: Array, volume: float) -> AudioStreamWAV:
	var total := 0.0
	for note: Array in notes:
		total = maxf(total, float(note[0]) + float(note[3]))
	var mix := PackedFloat32Array()
	mix.resize(ceili(total * _MIX_RATE) + 1)
	for note: Array in notes:
		var offset := int(float(note[0]) * _MIX_RATE)
		var start_hz: float = note[1]
		var end_hz: float = note[2]
		var count := int(float(note[3]) * _MIX_RATE)
		var overtone: float = note[4]
		var phase := 0.0
		for i in count:
			var t := float(i) / float(count)
			# Quick fade-in and a smooth fade-out: starts and ends at zero, so no clicks.
			var envelope := minf(1.0, t * 14.0) * pow(1.0 - t, 2.0)
			phase = fmod(phase + TAU * lerpf(start_hz, end_hz, t) / float(_MIX_RATE), TAU)
			var sample := sin(phase) * (1.0 - overtone) + sin(phase * 2.0) * overtone
			mix[offset + i] += sample * envelope * volume
	var data := PackedByteArray()
	data.resize(mix.size() * 2)
	for i in mix.size():
		data.encode_s16(i * 2, int(clampf(mix[i], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = _MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream
