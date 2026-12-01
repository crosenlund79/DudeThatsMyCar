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

const LOOK_EVERY := 0.5
const GLIDE := 1.2

var stats := {"beds": 0, "emitted": 0, "cues": 0}
## The weights and levels last worked out (tests read them).
var weights := {}
var levels := {}
var _resolver: AssetResolver
var _beds := {}  # zone or room kind -> AudioStreamPlayer (only for files that exist)
var _target := {}
var _left := 0.0
var _emit_left := 20.0
var _rng := RandomNumberGenerator.new()
var _emitter: AudioStreamPlayer2D
var _sources := {}  # district -> sources


func setup(resolver: AssetResolver) -> void:
	name = "ZoneAudio"
	_resolver = resolver
	_rng.seed = 1932016
	for k in AudioZones.KINDS:
		_bed_for(k, AudioZones.BEDS[k][0])
	for k in AudioZones.ROOMS:
		_bed_for(k, AudioZones.ROOM_BEDS[k][0])


func _bed_for(key: String, logical: String) -> void:
	var s := _resolver.find_audio(logical)
	if s == null:
		return
	AssetResolver.set_looping(s)
	var p := AudioStreamPlayer.new()
	p.name = "Zone_" + key
	p.bus = "Ambience"
	p.stream = s
	p.volume_db = -80.0
	add_child(p)
	p.play()
	_beds[key] = p
	stats.beds += 1


## The sources of a district (given once, from its layout and buildings).
func set_sources(district: String, srcs: Array) -> void:
	_sources[district] = srcs


func has_sources(district: String) -> bool:
	return _sources.has(district)


## Every frame: where the listener is, which district, the ordinary room's template ("" outdoors or a
## hand-made room), indoors at all, the minute and the rain.
func update(p: Vector2, district: String, room_template: String, indoors: bool, minute: float, rain: float, delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_left = LOOK_EVERY
		weights = AudioZones.mix_at(p, district, _sources.get(district, []))
		for k in AudioZones.KINDS:
			_target[k] = AudioZones.level_db(float(weights[k]), minute, indoors, rain)
		var room := AudioZones.room_kind(room_template) if indoors else ""
		for k in AudioZones.ROOMS:
			_target[k] = -18.0 if k == room else -80.0
	for k in _target:
		levels[k] = lerpf(float(levels.get(k, -80.0)), float(_target[k]), 1.0 - exp(-delta / GLIDE))
		if _beds.has(k):
			(_beds[k] as AudioStreamPlayer).volume_db = levels[k]
	_emit(p, indoors, delta)


## Now and then one of the strongest zone's one-shots, a little way off.
func _emit(p: Vector2, indoors: bool, delta: float) -> void:
	_emit_left -= delta
	if _emit_left > 0.0 or indoors or weights.is_empty():
		return
	_emit_left = _rng.randf_range(AudioZones.EMIT_EVERY.x, AudioZones.EMIT_EVERY.y)
	var best := ""
	var w := 0.25
	for k in AudioZones.KINDS:
		if float(weights[k]) > w:
			w = float(weights[k])
			best = k
	if best == "":
		return
	var options: Array = AudioZones.EMITTERS[best]
	var pick: Array = options[_rng.randi() % options.size()]
	var s := _resolver.find_audio(String(pick[0]))
	if s == null:
		return
	if _emitter == null:
		_emitter = AudioStreamPlayer2D.new()
		_emitter.name = "ZoneEmitter"
		_emitter.bus = "Ambience"
		_emitter.max_distance = 1400.0
		add_child(_emitter)
	_emitter.global_position = p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(AudioZones.EMIT_FROM.x, AudioZones.EMIT_FROM.y)
	_emitter.stream = s
	_emitter.volume_db = -8.0
	_emitter.play()
	stats.emitted += 1


## An event's cue (AudioZones.CUES), at `at` (or everywhere): played if somebody has made it.
func cue(cue_name: String, at: Vector2 = Vector2.INF) -> bool:
	var c: Array = AudioZones.CUES.get(cue_name, [])
	if c.is_empty() or _resolver == null:
		return false
	var s := _resolver.find_audio(String(c[0]))
	if s == null:
		return false
	if at != Vector2.INF:
		var p2 := AudioStreamPlayer2D.new()
		p2.bus = "Effects"
		p2.stream = s
		add_child(p2)
		p2.global_position = at
		p2.finished.connect(p2.queue_free)
		p2.play()
	else:
		var p1 := AudioStreamPlayer.new()
		p1.bus = "Effects"
		p1.stream = s
		add_child(p1)
		p1.finished.connect(p1.queue_free)
		p1.play()
	stats.cues += 1
	return true
