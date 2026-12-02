class_name ZoneAudio
extends Node2D
## M016: plays the city's zone sounds (AudioZones) where the user has
## supplied them - and nothing, without a single error, where nobody has:
## each zone's bed, gliding with its weight at the listener, the hour, indoors
## or out and the rain (the Ambience level); a room's bed inside an ordinary
## room; now and then one of a zone's one-shots a little way off in the
## street (a dog, a tug's horn), heard from where it happens (the Ambience
## level, falling off with distance); and the event cues the game asks for
## (`cue`). Files are looked up once (AssetResolver.find_audio): a zone with
## no file has no player. Presentation only.
##
## Soundscape Preparation: the zones' beds and one-shots play through the
## street's bus, so a room's walls and a car's body dull them exactly as they
## dull the street's own bed (the low-pass glided at the door), and they step
## back under speech with the rest (`duck_db`); a door retargets them at once
## and they glide through it at the door's pace; the one-shots keep to the
## street's traffic rules (OneShotGate, shared with the soundscape's distant
## sounds) and never play the same one twice running; the cues play from a
## small pool (never piling up) and are heard even in the menu (the Journal's
## pencil). They pause with the game. A supplied waterfront bed tells the
## soundscape how much of the river's bed it has taken over (`cover`). For
## listening tests (the developer tools): the layers (AudioLayers) and a zone
## forced on wherever Danny stands (`force`).

const LOOK_EVERY := 0.5
const GLIDE := 1.2
## Through a door: the glide's pace for a moment after it (s), as the soundscape's.
const DOOR_GLIDE := 0.4
const DOOR_TIME := 1.0
## A room's own bed (dB).
const ROOM_DB := -18.0
const EMIT_DB := -8.0
## A one-shot the gate refused is tried again after this (s).
const RETRY := Vector2(2.0, 4.0)
## Forced (a listening test): one of the zone's one-shots in turn, this often (s).
const FORCED_EVERY := Vector2(4.0, 6.0)
## The same cue is not played again within this (s); cues at once, at most.
const CUE_AGAIN := 0.4
const CUE_PLAYERS := 2

var stats := {"beds": 0, "emitted": 0, "cues": 0, "refused": 0}
## The weights and levels last worked out (tests read them).
var weights := {}
var levels := {}
## Soundscape Preparation: what speech takes off (dB, set every frame), the
## layers for listening tests (null: the normal mix), the street's traffic
## rules for one-shots (null: none), and the zone forced on ("" none).
var duck_db := 0.0
var layers: AudioLayers
var gate: OneShotGate
var forced := ""
## The last one-shot played (its name; tests and the readout).
var last_emitted := ""
var _resolver: AssetResolver
var _beds := {}  # zone or room kind -> AudioStreamPlayer (only for files that exist)
var _target := {}
var _left := 0.0
var _emit_left := 20.0
var _rng := RandomNumberGenerator.new()
var _emitter: AudioStreamPlayer2D
var _sources := {}  # district -> sources
var _was := ""  # indoors and the room kind last time (a door: retargeted at once)
var _door_left := 0.0
var _cover := 0.0
var _forced_turn := 0
var _cues: Array = []  # [AudioStreamPlayer, AudioStreamPlayer2D] pairs, reused
var _cue_at := {}  # cue -> when last played (s, game-independent)


func setup(resolver: AssetResolver) -> void:
	name = "ZoneAudio"
	process_mode = Node.PROCESS_MODE_PAUSABLE  # (the beds wait with the rest under the menu)
	_resolver = resolver
	_rng.seed = 1932016
	for k in AudioZones.KINDS:
		_bed_for(k, AudioZones.BEDS[k][0], _street_bus())
	for k in AudioZones.ROOMS:
		_bed_for(k, AudioZones.ROOM_BEDS[k][0], "Ambience")


## The street's bus (dull indoors and in a car), or the Ambience level when it is not there (a test without the soundscape).
static func _street_bus() -> String:
	return Soundscape.BUS_STREET if AudioServer.get_bus_index(Soundscape.BUS_STREET) >= 0 else "Ambience"


func _bed_for(key: String, logical: String, bus: String) -> void:
	var s := _resolver.find_audio(logical)
	if s == null:
		return
	AssetResolver.set_looping(s)
	var p := AudioStreamPlayer.new()
	p.name = "Zone_" + key
	p.bus = bus
	p.stream = s
	p.volume_db = -80.0
	p.set_meta("sound", logical)
	add_child(p)
	p.play()
	_beds[key] = p
	stats.beds += 1


## Whether a bed was supplied for this zone or room kind.
func has_bed(kind: String) -> bool:
	return _beds.has(kind)


## The sources of a district (given once, from its layout and buildings).
func set_sources(district: String, srcs: Array) -> void:
	_sources[district] = srcs


func has_sources(district: String) -> bool:
	return _sources.has(district)


## A listening test: zone (or room) `kind` heard at full strength wherever
## Danny stands, its one-shots in turn every few seconds ("" - the zones as
## they are). Returns whether there is anything of it to hear.
func force(kind: String) -> bool:
	forced = kind if kind in AudioZones.KINDS or kind in AudioZones.ROOMS else ""
	_left = 0.0
	_emit_left = 0.5
	_forced_turn = 0
	if forced == "":
		return false
	if _beds.has(forced):
		return true
	return (AudioZones.EMITTERS.get(forced, []) as Array).any(func(e: Array) -> bool: return _resolver.find_audio(String(e[0])) != null)


## How much of the river's bed a supplied waterfront bed has taken over here (0..1, smoothed).
func cover(kind: String = "waterfront") -> float:
	return _cover if kind == "waterfront" else 0.0


## Every frame: where the listener is, which district, the ordinary room's template ("" outdoors or a
## hand-made room), indoors at all, the minute and the rain.
func update(p: Vector2, district: String, room_template: String, indoors: bool, minute: float, rain: float, delta: float) -> void:
	_left -= delta
	_door_left -= delta
	var room := AudioZones.room_kind(room_template) if indoors else ""
	var now := "%s|%s" % [indoors, room]
	if now != _was:  # through a door: at once, at the door's pace
		if _was != "":
			_door_left = DOOR_TIME
		_was = now
		_left = 0.0
	if _left <= 0.0:
		_left = LOOK_EVERY
		weights = AudioZones.mix_at(p, district, _sources.get(district, []))
		var out_doors := indoors
		if forced in AudioZones.KINDS:
			for k in AudioZones.KINDS:
				weights[k] = 1.0 if k == forced else 0.0
			out_doors = false
		for k in AudioZones.KINDS:
			_target[k] = AudioZones.level_db(float(weights[k]), minute, out_doors, rain)
		if forced in AudioZones.ROOMS:
			room = forced
		for k in AudioZones.ROOMS:
			_target[k] = ROOM_DB if k == room else -80.0
	var tau := DOOR_GLIDE if _door_left > 0.0 else GLIDE
	for k in _target:
		levels[k] = SoundscapeMix.glide_db(float(levels.get(k, -80.0)), float(_target[k]), delta, tau)
		if _beds.has(k):
			var layer := "room_beds" if k in AudioZones.ROOMS else "zone_beds"
			var db := float(levels[k]) + duck_db + AudioLayers.gain(layers, layer)
			(_beds[k] as AudioStreamPlayer).volume_db = db if db > SoundscapeMix.AUDIBLE_DB else -80.0
	var want := float(weights.get("waterfront", 0.0)) if _beds.has("waterfront") and forced == "" \
		and (layers == null or layers.audible("zone_beds")) else 0.0
	_cover = lerpf(_cover, want, 1.0 - exp(-maxf(delta, 0.0) / tau))
	_emit(p, indoors and forced not in AudioZones.KINDS, delta)


## Now and then one of the strongest zone's one-shots, a little way off (never the same twice running).
func _emit(p: Vector2, indoors: bool, delta: float) -> void:
	_emit_left -= delta
	if _emit_left > 0.0 or indoors or weights.is_empty():
		return
	var every := FORCED_EVERY if forced != "" else AudioZones.EMIT_EVERY
	_emit_left = _rng.randf_range(every.x, every.y)
	var best := forced if forced in AudioZones.KINDS else ""
	var w := 0.25
	if best == "":
		for k in AudioZones.KINDS:
			if float(weights[k]) > w:
				w = float(weights[k])
				best = k
	if best == "":
		return
	var options: Array = AudioZones.EMITTERS[best]
	var pick: Array = options[_forced_turn % options.size()] if forced != "" else options[_rng.randi() % options.size()]
	if forced == "" and options.size() > 1 and String(pick[0]) == last_emitted:
		pick = options[(options.find(pick) + 1) % options.size()]  # not the same one twice running
	var s := _resolver.find_audio(String(pick[0]))
	if s == null:
		return
	if gate != null and not gate.try_start(String(pick[0]), s.get_length()):
		stats.refused += 1
		_emit_left = _rng.randf_range(RETRY.x, RETRY.y)
		return
	if _emitter == null:
		_emitter = AudioStreamPlayer2D.new()
		_emitter.name = "ZoneEmitter"
		_emitter.bus = _street_bus()
		_emitter.max_distance = 1400.0
		add_child(_emitter)
	_emitter.global_position = p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(AudioZones.EMIT_FROM.x, AudioZones.EMIT_FROM.y)
	_emitter.stream = s
	_emitter.set_meta("sound", String(pick[0]))
	_emitter.volume_db = EMIT_DB + duck_db + AudioLayers.gain(layers, "zone_oneshots")
	_emitter.play()
	if forced != "":
		_forced_turn += 1  # (the next in turn)
	last_emitted = String(pick[0])
	stats.emitted += 1


## An event's cue (AudioZones.CUES), at `at` (or everywhere): played if somebody has made it.
## The same cue is not played twice within CUE_AGAIN; at most CUE_PLAYERS sound at once (the oldest gives way).
func cue(cue_name: String, at: Vector2 = Vector2.INF) -> bool:
	var c: Array = AudioZones.CUES.get(cue_name, [])
	if c.is_empty() or _resolver == null:
		return false
	var s := _resolver.find_audio(String(c[0]))
	if s == null:
		return false
	var t := Time.get_ticks_msec() / 1000.0
	if _cue_at.has(cue_name) and t - float(_cue_at[cue_name]) < CUE_AGAIN:
		return false
	_cue_at[cue_name] = t
	var positional := at != Vector2.INF
	var p: Node = _cue_player(positional)
	p.set("stream", s)
	p.set("volume_db", AudioLayers.gain(layers, "cues"))
	p.set_meta("sound", String(c[0]))
	p.set_meta("started", t)
	if positional:
		(p as AudioStreamPlayer2D).global_position = at
	p.call("play")
	stats.cues += 1
	return true


func _cue_player(positional: bool) -> Node:
	if _cues.is_empty():
		for i in CUE_PLAYERS:
			var a := AudioStreamPlayer.new()
			var b := AudioStreamPlayer2D.new()
			for q: Node in [a, b]:
				q.name = "Cue%d%s" % [i, "_2d" if q == b else ""]
				q.set("bus", "Effects")
				q.process_mode = Node.PROCESS_MODE_ALWAYS  # (the Journal's pencil, under the menu)
				add_child(q)
			_cues.append([a, b])
	var free: Node = null
	var oldest: Node = null
	for pair in _cues:
		var q: Node = pair[1] if positional else pair[0]
		if not bool(q.call("is_playing")):
			free = q
			break
		if oldest == null or float(q.get_meta("started", 0.0)) < float(oldest.get_meta("started", 0.0)):
			oldest = q
	return free if free != null else oldest


## Soundscape Preparation: every player with its layer, for the Audio Debug's readout: [[layer, player]].
func layer_players() -> Array:
	var out := []
	for k in _beds:
		out.append(["room_beds" if k in AudioZones.ROOMS else "zone_beds", _beds[k]])
	if _emitter != null:
		out.append(["zone_oneshots", _emitter])
	for pair in _cues:
		out.append(["cues", pair[0]])
		out.append(["cues", pair[1]])
	return out
