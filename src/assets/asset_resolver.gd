class_name AssetResolver
extends RefCounted
## Single entry point for replaceable graphics and audio (contract: assets/README.md).
##
## A logical name such as "cars/car_player" resolves to:
##   1. user override  <override_root>/graphics/cars/car_player.png
##   2. packaged fallback  res://assets/graphics/cars/template_car_player.png
## Audio works the same way under <override_root>/audio/ (OGG Vorbis or WAV,
## both loadable at runtime in Godot 4.7) with fallbacks in res://assets/audio/.
## Missing or invalid overrides fall back with a warning. Results are cached for
## the session; override changes take effect after a game restart.

const GRAPHICS_DIR := "graphics"
const FALLBACK_ROOT := "res://assets/graphics"
## Supported override formats for graphics.
const GRAPHICS_EXTENSIONS: Array[String] = ["png"]
const AUDIO_DIR := "audio"
const AUDIO_FALLBACK_ROOT := "res://assets/audio"
## Supported override formats for audio, in lookup order.
const AUDIO_EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]

var override_root: String
var _cache: Dictionary = {}
var _overridden: Dictionary = {}
var _audio_cache: Dictionary = {}
var _variant_cache: Dictionary = {}
var _readable_cache: Dictionary = {}


func _init(p_override_root: String = "") -> void:
	if p_override_root.is_empty():
		override_root = compute_override_root(
			OS.has_feature("editor"),
			OS.get_executable_path(),
			ProjectSettings.globalize_path("res://custom"))
	else:
		override_root = p_override_root


## Editor/development: the project's custom/ folder. Exported game: custom/ next to the executable.
static func compute_override_root(is_editor: bool, executable_path: String, project_custom_dir: String) -> String:
	if is_editor:
		return project_custom_dir
	return executable_path.get_base_dir().path_join("custom")


func get_texture(logical_name: String) -> Texture2D:
	if _cache.has(logical_name):
		return _cache[logical_name]
	var texture := _load_override(logical_name)
	if texture == null:
		texture = _load_fallback(logical_name)
	else:
		_overridden[logical_name] = true
	_cache[logical_name] = texture
	return texture


## M008: starts loading these graphics' templates on worker threads (a
## district about to be built), so the build itself does not wait on the
## disk. Overridden graphics and those already loaded are left alone.
func prefetch(logical_names: Array) -> int:
	var started := 0
	for logical_name in logical_names:
		if _cache.has(logical_name) or not AssetCatalog.SPECS.has(logical_name):
			continue
		if GRAPHICS_EXTENSIONS.any(func(e: String) -> bool: return FileAccess.file_exists(override_path(logical_name, e))):
			continue
		var path := fallback_path(logical_name)
		if ResourceLoader.exists(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			if ResourceLoader.load_threaded_request(path) == OK:
				started += 1
	return started


## True when a valid user override supplies this graphic (resolves it if needed).
## True when the user supplies this sound (custom/audio/..., any supported format).
func has_audio_override(logical_name: String) -> bool:
	for extension in AUDIO_EXTENSIONS:
		if FileAccess.file_exists(audio_override_path(logical_name, extension)):
			return true
	return false


func has_override(logical_name: String) -> bool:
	get_texture(logical_name)
	return _overridden.has(logical_name)


func override_path(logical_name: String, extension: String = "png") -> String:
	return override_root.path_join(GRAPHICS_DIR).path_join(logical_name + "." + extension)


static func fallback_path(logical_name: String) -> String:
	var dir := logical_name.get_base_dir()
	var file := "template_" + logical_name.get_file() + ".png"
	return FALLBACK_ROOT.path_join(dir).path_join(file) if not dir.is_empty() else FALLBACK_ROOT.path_join(file)


func _load_override(logical_name: String) -> Texture2D:
	for extension in GRAPHICS_EXTENSIONS:
		var path := override_path(logical_name, extension)
		if not FileAccess.file_exists(path):
			continue
		var bytes := FileAccess.get_file_as_bytes(path)
		var image := Image.new()
		var err := ERR_FILE_CORRUPT
		if bytes.size() >= 8 and bytes.slice(0, 8) == PackedByteArray([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]):
			err = image.load_png_from_buffer(bytes)
		if err != OK or image.is_empty():
			push_warning("AssetResolver: invalid override '%s' (error %d); using template." % [path, err])
			continue
		return ImageTexture.create_from_image(image)
	return null


func _load_fallback(logical_name: String) -> Texture2D:
	var path := fallback_path(logical_name)
	if not ResourceLoader.exists(path):
		push_error("AssetResolver: missing template asset '%s'." % path)
		return null
	return load(path) as Texture2D


## Audio stream for a logical name such as "vehicles/engine_loop". When loop is
## true the stream is set to loop over its whole length (override or template).
func get_audio(logical_name: String, loop: bool = false) -> AudioStream:
	if not _audio_cache.has(logical_name):
		var stream := _load_audio_override(logical_name)
		if stream == null:
			stream = _load_audio_fallback(logical_name)
		_audio_cache[logical_name] = stream
	var result: AudioStream = _audio_cache[logical_name]
	if loop and result != null:
		set_looping(result)
	return result


## M016: the sound for an optional hook - a line somebody may record one day,
## a place's sound the user may add: the user's file in custom/audio/, or one
## that ships with the game - or null, quietly, when there is none (the game
## then goes on without it: the words on the screen, the place's bed).
func find_audio(logical_name: String) -> AudioStream:
	if _audio_cache.has(logical_name):
		return _audio_cache[logical_name]
	var stream := _load_audio_override(logical_name)
	if stream == null and audio_fallback_path(logical_name) != "":
		stream = _load_audio_fallback(logical_name)
	_audio_cache[logical_name] = stream  # (none is remembered too: overrides count from the next start)
	return stream


func audio_override_path(logical_name: String, extension: String) -> String:
	return override_root.path_join(AUDIO_DIR).path_join(logical_name + "." + extension)


## City Has a Voice: every file that supplies sound `logical_name` under the
## naming convention (AudioVariants: its own name and aliases, numbered
## variations, night / day versions): the user's files in custom/audio/ when
## there are any, else those that ship. [{name (an audio name for find_audio),
## path, time ("", "night", "day"), number, custom}] in preference order;
## looked up once a session (as every sound is).
func variant_files(logical_name: String) -> Array:
	if not _variant_cache.has(logical_name):
		var found := _scan_variants(logical_name)
		_variant_cache[logical_name] = found.custom if not (found.custom as Array).is_empty() else found.packaged
	return _variant_cache[logical_name]


## The files on disk now: {custom: [...], packaged: [...]} (entries as variant_files).
func _scan_variants(logical_name: String, variants := true) -> Dictionary:
	var custom := []
	var packaged := []
	var names := AudioVariants.candidates(logical_name) if variants else [{"name": logical_name, "time": "", "number": 0}]
	for c in names:
		for extension in AUDIO_EXTENSIONS:
			var path := audio_override_path(c.name, extension)
			if FileAccess.file_exists(path):
				custom.append({"name": c.name, "path": path, "time": c.time, "number": c.number, "custom": true})
				break
		var shipped := audio_fallback_path(c.name)
		if shipped != "":
			packaged.append({"name": c.name, "path": shipped, "time": c.time, "number": c.number, "custom": false})
	return {"custom": custom, "packaged": packaged}


## Whether the user's file at `path` can be played (decoded once per change of the file).
func readable(path: String) -> bool:
	var stamp := FileAccess.get_modified_time(path)
	if _readable_cache.has(path) and int(_readable_cache[path][0]) == stamp:
		return bool(_readable_cache[path][1])
	var ok := _stream_from_bytes(FileAccess.get_file_as_bytes(path), path.get_extension()) != null
	_readable_cache[path] = [stamp, ok]
	return ok


## Soundscape Preparation: where an audio name stands, for the developer
## tools' Audio Debug and the manifest: {custom: the user's file in
## custom/audio/ ("" none - the first of ogg, wav, mp3 wins), readable: whether
## that file can be played, packaged: the file shipped with the game ("" none),
## heard: what the game uses - "custom", "packaged" or "" (nothing: a hook
## waiting for a file), pending: a custom file that arrived (or changed from
## none) after the game had looked - heard from the next start}.
## City Has a Voice: the files under the naming convention count too
## (AudioVariants: aliases, numbered variations, night / day): `custom` is the
## first of the user's, `readable` whether any of them plays, `packaged` the
## first that ships; `files` lists them all ({name, path, time, number,
## custom, readable}): the user's when there are any, else those that ship.
## Without `variants`, only the sound's own name (as every sound but the zones').
func audio_status(logical_name: String, variants := false) -> Dictionary:
	var found := _scan_variants(logical_name, variants)
	var files := []
	var any_readable := false
	for f in found.custom:
		var g: Dictionary = (f as Dictionary).duplicate()
		g.readable = readable(String(f.path))
		any_readable = any_readable or bool(g.readable)
		files.append(g)
	if files.is_empty():
		for f in found.packaged:
			var g: Dictionary = (f as Dictionary).duplicate()
			g.readable = true
			files.append(g)
	var custom := String(found.custom[0].path) if not (found.custom as Array).is_empty() else ""
	var packaged := String(found.packaged[0].path) if not (found.packaged as Array).is_empty() else ""
	var heard := "custom" if any_readable else ("packaged" if packaged != "" else "")
	var pending := false
	if any_readable:
		var first := String(found.custom[0].name)
		if _audio_cache.has(first):
			var had: AudioStream = _audio_cache[first]
			pending = had == null or had.resource_path != ""  # (nothing, or the shipped file, was loaded at the start)
		elif _variant_cache.has(logical_name):
			pending = not (_variant_cache[logical_name] as Array).any(func(f: Dictionary) -> bool: return bool(f.custom))
	return {"custom": custom, "readable": any_readable, "packaged": packaged, "heard": heard, "pending": pending, "files": files}


## Soundscape Preparation: the sound read from disk now - the user's file, or
## the one shipped - as a fresh copy (looping over its whole length when
## `loop`), or null quietly: for listening to a file just put in custom/audio/
## without restarting (the game itself keeps what it loaded at the start).
func fresh_audio(logical_name: String, loop: bool = false) -> AudioStream:
	var stream := _load_audio_override(logical_name)
	if stream == null:
		var path := audio_fallback_path(logical_name)
		if path != "":
			stream = load(path) as AudioStream
			if stream != null:
				stream = stream.duplicate()
	if stream != null and loop:
		set_looping(stream)
	elif stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = false
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
	return stream


## Packaged sound for an audio name, whichever supported format it uses ("" if
## none): the Claude-made template_<name>, or else a recording the user supplied
## that ships with the game under its own name (the Copper Owl's song, Danny's
## monologue: res://assets/audio/music/copper_owl_jazz.ogg). An override in
## custom/audio/ replaces either kind the same way.
static func audio_fallback_path(logical_name: String) -> String:
	var dir := logical_name.get_base_dir()
	for prefix in ["template_", ""]:
		for extension in AUDIO_EXTENSIONS:
			var file: String = prefix + logical_name.get_file() + "." + extension
			var path := AUDIO_FALLBACK_ROOT.path_join(dir).path_join(file) if not dir.is_empty() else AUDIO_FALLBACK_ROOT.path_join(file)
			if ResourceLoader.exists(path):
				return path
	return ""


static func set_looping(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = true
		stream.loop_offset = 0.0
	elif stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * wav.mix_rate))


func _load_audio_override(logical_name: String) -> AudioStream:
	for extension in AUDIO_EXTENSIONS:
		var path := audio_override_path(logical_name, extension)
		if not FileAccess.file_exists(path):
			continue
		var stream := _stream_from_bytes(FileAccess.get_file_as_bytes(path), extension)
		if stream == null:
			push_warning("AssetResolver: invalid audio override '%s'; using template." % path)
			continue
		return stream
	return null


## A runtime-loaded stream from file bytes (null when they are not that format or empty).
static func _stream_from_bytes(bytes: PackedByteArray, extension: String) -> AudioStream:
	var stream: AudioStream = null
	if extension == "ogg" and bytes.size() > 4 and bytes.slice(0, 4).get_string_from_ascii() == "OggS":
		stream = AudioStreamOggVorbis.load_from_buffer(bytes)
	elif extension == "wav" and bytes.size() > 12 and bytes.slice(0, 4).get_string_from_ascii() == "RIFF" \
			and bytes.slice(8, 12).get_string_from_ascii() == "WAVE":
		stream = AudioStreamWAV.load_from_buffer(bytes)
	elif extension == "mp3" and bytes.size() > 4 and (bytes.slice(0, 3).get_string_from_ascii() == "ID3" \
			or (bytes[0] == 0xFF and (bytes[1] & 0xE0) == 0xE0)):
		stream = AudioStreamMP3.load_from_buffer(bytes)
	if stream == null or stream.get_length() <= 0.0:
		return null
	return stream


func _load_audio_fallback(logical_name: String) -> AudioStream:
	var path := audio_fallback_path(logical_name)
	if path.is_empty():
		push_error("AssetResolver: missing template audio for '%s'." % logical_name)
		return null
	return load(path) as AudioStream
