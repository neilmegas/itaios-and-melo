class_name AssetLoader
extends RefCounted
## Zero-crash loader for every texture and audio file in Itaios & Melo.
##
## LOCKED RULE (CLAUDE.md section 7): all art and audio MUST be loaded through
## this class. If a file is missing, unreadable, or the wrong type, a clean
## labeled placeholder texture or a soft fallback blip is returned instead.
## [method load_texture] and [method load_audio] never return null and never crash.
##
## Examples:
## [codeblock]
## sprite.texture = AssetLoader.load_texture("res://art/items/clay_shard.png")
## voice_player.stream = AssetLoader.load_audio("res://audio/voice/ch1/ch1_agora_0001.ogg")
## [/codeblock]
##
## Notes:
## - Uses [method ResourceLoader.exists], which also works in exported builds
##   (raw .png/.ogg files are remapped to imported resources inside the .pck).
##   Never use FileAccess.file_exists() for art or audio.
## - Generated placeholders and blips are cached. Real resources are cached by Godot.
## - Call from the main thread only.

## Which fallback blip to generate. AUTO picks one from the file's folder.
enum AudioKind { AUTO, SFX, MUSIC, VOICE, UI }

## Tried in order when the requested file is missing (e.g. foo.png -> foo.webp).
const TEXTURE_EXTENSIONS := ["png", "webp"]
const AUDIO_EXTENSIONS := ["ogg", "wav", "mp3"]
const FONT_EXTENSIONS := ["ttf", "otf", "woff2", "woff"]

## Default placeholder canvas per art folder (see the art canvas table in CLAUDE.md).
const DEFAULT_SIZES := {
	"res://art/backgrounds/": Vector2i(480, 270),
	"res://art/characters/": Vector2i(48, 64),
	"res://art/portraits/": Vector2i(64, 64),
	"res://art/items/": Vector2i(24, 24),
	"res://art/ui/": Vector2i(16, 16),
}
const FALLBACK_SIZE := Vector2i(32, 32)
const MIN_PLACEHOLDER_SIZE := 4
const MAX_PLACEHOLDER_SIZE := 2048

const _BLIP_MIX_RATE := 22050

## Tiny 3x5 pixel font used to print labels onto placeholder textures.
## Each glyph is 5 rows x 3 columns, read left-to-right, top-to-bottom.
const _FONT_3X5 := {
	"A": "010101111101101", "B": "110101110101110", "C": "011100100100011",
	"D": "110101101101110", "E": "111100110100111", "F": "111100110100100",
	"G": "011100101101011", "H": "101101111101101", "I": "111010010010111",
	"J": "001001001101010", "K": "101101110101101", "L": "100100100100111",
	"M": "101111111101101", "N": "110101101101101", "O": "010101101101010",
	"P": "110101110100100", "Q": "010101101110011", "R": "110101110101101",
	"S": "011100010001110", "T": "111010010010010", "U": "101101101101111",
	"V": "101101101101010", "W": "101101111111101", "X": "101101010101101",
	"Y": "101101010010010", "Z": "111001010100111",
	"0": "111101101101111", "1": "010110010010111", "2": "110001010100111",
	"3": "110001010001110", "4": "101101111001001", "5": "111100110001110",
	"6": "011100111101111", "7": "111001010010010", "8": "111101111101111",
	"9": "111101111001110",
	"_": "000000000000111", "-": "000000111000000", ".": "000000000000010",
	"/": "001001010100100", ":": "000010000010000", "'": "010010000000000",
	"!": "010010010000010", "?": "110001010000010", " ": "000000000000000",
}

static var _placeholder_cache: Dictionary = {}  # "path|WxH" -> ImageTexture
static var _blip_cache: Dictionary = {}  # AudioKind -> AudioStreamWAV
static var _missing: Dictionary = {}  # requested path -> "texture" or "audio"


# --- Public API ---------------------------------------------------------------

## Returns the texture at [param path], or a labeled placeholder if it is missing.
## [param placeholder_size] overrides the folder default for odd-sized art.
static func load_texture(path: String, placeholder_size: Vector2i = Vector2i.ZERO) -> Texture2D:
	var real_path := resolve_path(path, TEXTURE_EXTENSIONS)
	if not real_path.is_empty():
		var texture := ResourceLoader.load(real_path, "Texture2D") as Texture2D
		if texture != null:
			return texture
	_report_missing(path, "texture")
	var size := _placeholder_size_for(path, placeholder_size)
	var key := "%s|%dx%d" % [path, size.x, size.y]
	if not _placeholder_cache.has(key):
		_placeholder_cache[key] = make_placeholder_texture(_label_for(path), size, path)
	var placeholder: ImageTexture = _placeholder_cache[key]
	return placeholder


## Returns the audio stream at [param path], or a soft fallback blip if it is missing.
## [param kind] picks the blip's sound. AUTO uses the folder (music/, voice/, ui_ files).
static func load_audio(path: String, kind: AudioKind = AudioKind.AUTO) -> AudioStream:
	var real_path := resolve_path(path, AUDIO_EXTENSIONS)
	if not real_path.is_empty():
		var stream := ResourceLoader.load(real_path, "AudioStream") as AudioStream
		if stream != null:
			return stream
	_report_missing(path, "audio")
	if kind == AudioKind.AUTO:
		kind = _kind_for(path)
	return make_fallback_blip(kind)


## Returns the font at [param path] (.ttf, .otf or .woff2), or null if there is
## none. Fonts are optional extras (Stage 6: the readable-font setting falls back
## to the computer's own fonts), so a missing font is NOT reported as missing.
static func load_font(path: String) -> Font:
	var real_path := resolve_path(path, FONT_EXTENSIONS)
	if real_path.is_empty():
		return null
	return ResourceLoader.load(real_path, "Font") as Font


## True if a real (non-placeholder) texture can be loaded for [param path].
static func has_texture(path: String) -> bool:
	return not resolve_path(path, TEXTURE_EXTENSIONS).is_empty()


## True if a real (non-fallback) audio file can be loaded for [param path].
static func has_audio(path: String) -> bool:
	return not resolve_path(path, AUDIO_EXTENSIONS).is_empty()


## Returns a loadable path for [param path], trying the alternate [param extensions]
## when the exact file is missing. Returns "" when nothing loadable exists.
static func resolve_path(path: String, extensions: Array = []) -> String:
	if path.is_empty():
		return ""
	if ResourceLoader.exists(path):
		return path
	var base := path.get_basename()
	for extension: String in extensions:
		var candidate := "%s.%s" % [base, extension]
		if candidate != path and ResourceLoader.exists(candidate):
			return candidate
	return ""


## Every asset requested so far that fell back to a placeholder or blip.
## Keys are the requested paths, values are "texture" or "audio".
## Release builds must ship with this list empty (see CLAUDE.md release checklist).
static func get_missing_assets() -> Dictionary:
	return _missing.duplicate()


## Forgets generated placeholders, blips, and the missing-asset log.
static func clear_cache() -> void:
	_placeholder_cache.clear()
	_blip_cache.clear()
	_missing.clear()


## Builds a bright checkerboard texture with a 1px frame and [param label] printed
## in a tiny pixel font. The colour comes from [param seed_text] (or the label),
## so different missing files are easy to tell apart.
static func make_placeholder_texture(label: String, size: Vector2i, seed_text: String = "") -> ImageTexture:
	var width := clampi(size.x, MIN_PLACEHOLDER_SIZE, MAX_PLACEHOLDER_SIZE)
	var height := clampi(size.y, MIN_PLACEHOLDER_SIZE, MAX_PLACEHOLDER_SIZE)
	# Image.create() is the Godot 4.3 API (4.4+ also offers Image.create_empty()).
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)

	var color_seed := seed_text if not seed_text.is_empty() else label
	var hue := float(absi(hash(color_seed)) % 360) / 360.0
	var light := Color.from_hsv(hue, 0.30, 0.97)
	var dark := Color.from_hsv(hue, 0.42, 0.87)
	var ink := Color.from_hsv(hue, 0.70, 0.28)
	var plate := Color.from_hsv(hue, 0.06, 1.0)

	image.fill(light)
	var cell := 8 if mini(width, height) >= 32 else 4
	var row := 0
	for y in range(0, height, cell):
		var column := 0
		for x in range(0, width, cell):
			if (row + column) % 2 == 1:
				image.fill_rect(Rect2i(x, y, cell, cell), dark)
			column += 1
		row += 1

	image.fill_rect(Rect2i(0, 0, width, 1), ink)
	image.fill_rect(Rect2i(0, height - 1, width, 1), ink)
	image.fill_rect(Rect2i(0, 0, 1, height), ink)
	image.fill_rect(Rect2i(width - 1, 0, 1, height), ink)

	_draw_label(image, label.to_upper(), ink, plate)
	return ImageTexture.create_from_image(image)


## Generates (and caches) a short, soft, click-free tone used when audio is missing.
## Each kind sounds different, so testers can hear which type of file is missing.
static func make_fallback_blip(kind: AudioKind = AudioKind.SFX) -> AudioStreamWAV:
	if _blip_cache.has(kind):
		var cached: AudioStreamWAV = _blip_cache[kind]
		return cached

	# Each note is [start_hz, end_hz, seconds]. Pitch glides from start to end.
	var notes: Array = []
	var volume := 0.18
	match kind:
		AudioKind.VOICE:
			notes = [[587.33, 659.25, 0.07], [783.99, 739.99, 0.10]]  # "mm-hm" chirp
		AudioKind.MUSIC:
			notes = [[392.0, 392.0, 0.16], [523.25, 523.25, 0.28]]  # gentle G4 -> C5
			volume = 0.12
		AudioKind.UI:
			notes = [[1046.5, 1046.5, 0.04]]  # tiny tick
			volume = 0.12
		_:
			notes = [[880.0, 587.33, 0.12]]  # soft falling "plip"

	var data := PackedByteArray()
	var phase := 0.0
	for note: Array in notes:
		var start_hz: float = note[0]
		var end_hz: float = note[1]
		var seconds: float = note[2]
		var count := int(seconds * _BLIP_MIX_RATE)
		var offset := data.size()
		data.resize(offset + count * 2)
		for i in count:
			var t := float(i) / float(count)
			# Fast fade-in and smooth fade-out: starts and ends at zero, so no clicks.
			var envelope := minf(1.0, t * 12.0) * pow(1.0 - t, 2.0)
			phase = fmod(phase + TAU * lerpf(start_hz, end_hz, t) / float(_BLIP_MIX_RATE), TAU)
			var sample := (sin(phase) * 0.85 + sin(phase * 2.0) * 0.15) * envelope * volume
			data.encode_s16(offset + i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = _BLIP_MIX_RATE
	stream.stereo = false
	stream.data = data
	_blip_cache[kind] = stream
	return stream


# --- Internals ----------------------------------------------------------------

static func _report_missing(path: String, kind: String) -> void:
	if _missing.has(path):
		return
	_missing[path] = kind
	push_warning("AssetLoader: missing %s '%s' - using a placeholder instead." % [kind, path])


static func _label_for(path: String) -> String:
	var label := path.get_file().get_basename()
	return "NO PATH" if label.is_empty() else label.to_upper()


static func _kind_for(path: String) -> AudioKind:
	if path.begins_with("res://audio/voice/"):
		return AudioKind.VOICE
	if path.begins_with("res://audio/music/"):
		return AudioKind.MUSIC
	if path.get_file().begins_with("ui_"):
		return AudioKind.UI
	return AudioKind.SFX


static func _placeholder_size_for(path: String, requested: Vector2i) -> Vector2i:
	var size := requested
	if size.x <= 0 or size.y <= 0:
		size = FALLBACK_SIZE
		for prefix: String in DEFAULT_SIZES:
			if path.begins_with(prefix):
				size = DEFAULT_SIZES[prefix]
				break
	return Vector2i(
		clampi(size.x, MIN_PLACEHOLDER_SIZE, MAX_PLACEHOLDER_SIZE),
		clampi(size.y, MIN_PLACEHOLDER_SIZE, MAX_PLACEHOLDER_SIZE)
	)


## Centres [param label] on a light plate, wrapping and shrinking to fit.
## Adds a "MISSING" header line when there is room for it.
static func _draw_label(image: Image, label: String, ink: Color, plate: Color) -> void:
	var width := image.get_width()
	var height := image.get_height()
	var px := 1  # size of one font pixel
	if width >= 320 and height >= 128:
		px = 3
	elif width >= 160 and height >= 64:
		px = 2
	var advance := 4 * px  # 3px glyph + 1px gap
	var line_height := 6 * px  # 5px glyph + 1px gap
	var max_chars := floori(float(width - 2 - px) / float(advance))
	var max_lines := floori(float(height - 2 - px) / float(line_height))
	if max_chars < 1 or max_lines < 1:
		return

	var lines := _wrap(label, max_chars)
	if max_chars >= 7 and lines.size() < max_lines:
		lines.insert(0, "MISSING")
	if lines.size() > max_lines:
		lines.resize(max_lines)

	var longest := 0
	for line in lines:
		longest = maxi(longest, line.length())
	var block_width := longest * advance - px
	var block_height := lines.size() * line_height - px
	var left := (width - block_width) >> 1
	var top := (height - block_height) >> 1
	image.fill_rect(Rect2i(left - px, top - px, block_width + 2 * px, block_height + 2 * px), plate)
	for i in lines.size():
		var line_width := lines[i].length() * advance - px
		var line_left := left + ((block_width - line_width) >> 1)
		_draw_text(image, lines[i], Vector2i(line_left, top + i * line_height), px, ink)


## Splits [param text] into lines of at most [param max_chars], preferring to
## break just after "_", "-", "/" or a space so words stay whole.
static func _wrap(text: String, max_chars: int) -> PackedStringArray:
	var lines := PackedStringArray()
	var rest := text
	while rest.length() > max_chars:
		var cut := max_chars
		for i in range(max_chars - 1, 1, -1):
			if rest[i] in ["_", "-", "/", " "]:
				cut = i + 1
				break
		lines.append(rest.substr(0, cut).strip_edges())
		rest = rest.substr(cut).lstrip("_-/ ")  # never start a line with a separator
	if not rest.is_empty():
		lines.append(rest)
	return lines


static func _draw_text(image: Image, text: String, origin: Vector2i, px: int, color: Color) -> void:
	var x := origin.x
	for character: String in text:
		var glyph: String = _FONT_3X5.get(character, _FONT_3X5["?"])
		for row in 5:
			for column in 3:
				if glyph[row * 3 + column] == "1":
					image.fill_rect(Rect2i(x + column * px, origin.y + row * px, px, px), color)
		x += 4 * px  # 3px glyph + 1px gap
