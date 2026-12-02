class_name VoicePlayer
extends Node
## Plays the people's recorded lines (VoiceLines) one at a time on the Voice
## bus: a line never overlaps another, lines asked for together are said one
## after the other, and walking away ends the talk (the voice fades out in a
## moment). While someone speaks the soundscape steps back (the composition
## root reads `speaking()`). The words are on the dialogue page being shown
## (Conversations writes a voiced page as the line's transcript). A missing
## recording is skipped without a sound; the moment still counts.

signal line_started(id: String)
signal line_finished(id: String)

const FADE := 0.25

var lines: VoiceLines
var player: AudioStreamPlayer
## The line being said ("" when silent), seconds into it, and those waiting.
var current := ""
var time := 0.0
var queue: Array[String] = []
var _resolver: AssetResolver
var _fading := false
## Soundscape Preparation: the layers for listening tests (null: the normal mix).
var layers: AudioLayers


func setup(resolver: AssetResolver, p_lines: VoiceLines) -> void:
	name = "VoicePlayer"
	_resolver = resolver
	lines = p_lines
	player = AudioStreamPlayer.new()
	player.bus = "Voice" if AudioServer.get_bus_index("Voice") >= 0 else "Master"
	add_child(player)


func speaking() -> bool:
	return current != ""


## Says the lines that are due, in order, after whatever is being said now.
## Returns the ids that will be said.
func say(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		if lines.due(id) and not queue.has(id) and current != id:
			out.append(id)
			queue.append(id)
			lines.mark(id)  # heard from the moment it is due: never twice
	if current == "" and not queue.is_empty():
		_next()
	return out


## M017: a recorded line that is not one of VoiceLines (Augie's hello at the bar),
## said now if nobody is speaking - never queued, never remembered as heard.
## The soundscape steps back under it like any voice. Returns true when it plays.
## M020: `from` (someone in the room, not face to face) and `ear` (Danny): the line falls off with the distance
## between them, followed as they move (VoiceSpace). Without them: a conversation, at full level.
func say_file(logical: String, gain_db: float = 0.0, from: Node2D = null, ear: Node2D = null) -> bool:
	if current != "" or _resolver == null:
		return false
	var s := _resolver.find_audio(logical)
	if s == null:
		return false
	current = "file:" + logical
	time = 0.0
	_fading = false
	player.stream = s
	_gain = gain_db
	_from = from
	_ear = ear
	_place()
	player.set_meta("sound", logical)
	player.play()
	line_started.emit(current)
	return true


## The talk is over: the voice fades out at once and nothing more is said.
func stop() -> void:
	queue.clear()
	if current == "":
		return
	_fading = true
	var t := create_tween()
	t.tween_property(player, "volume_db", -60.0, FADE)
	t.tween_callback(_finish)


func _next() -> void:
	while not queue.is_empty():
		var id: String = queue.pop_front()
		var logical := VoiceLines.logical(id)
		if not _resolver.has_audio_override(logical) and AssetResolver.audio_fallback_path(logical) == "":
			continue  # no recording at all
		var stream := _resolver.get_audio(logical)
		if stream == null:
			continue  # a missing recording: the talk goes on without it
		current = id
		time = 0.0
		_fading = false
		player.stream = stream
		player.volume_db = float(VoiceLines.LINES[id].gain_db) + AudioLayers.gain(layers, "voices")
		player.set_meta("sound", logical)
		player.play()
		line_started.emit(id)
		return


var _gain := 0.0
var _from: Node2D = null
var _ear: Node2D = null


## A recorded line from someone across the room: its level by the distance to Danny.
func _place() -> void:
	var db := _gain
	if _from != null and _ear != null and is_instance_valid(_from) and is_instance_valid(_ear):
		db += VoiceSpace.distance_db(_from.global_position.distance_to(_ear.global_position))
	player.volume_db = maxf(db, VoiceSpace.SILENT_DB) + AudioLayers.gain(layers, "voices")


func _process(delta: float) -> void:
	if current == "":
		return
	if _from != null and not _fading:
		_place()
	var pos := player.get_playback_position() if player.playing else 0.0
	time = pos if pos > time else time + delta
	if not _fading and time >= player.stream.get_length() + 0.15:
		_finish()


func _finish() -> void:
	var done := current
	player.stop()
	current = ""
	_fading = false
	_from = null
	if done != "":
		line_finished.emit(done)
	_next()
