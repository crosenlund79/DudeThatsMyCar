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
##
## City Has a Voice: every sound is found under the naming convention
## (AudioVariants, AssetResolver.variant_files) - the user's recordings first,
## then the recordings that ship. A zone's bed may come in a night and a day
## version: both loop all the time once started (never restarted when Danny
## walks from one block to the next) and cross-fade with the daylight
## (AudioZones.daylight; the game's nights are dark through, so the day's file
## is only read the first time daylight comes - `daylight_override` for a
## listening test). A bed whose loop jumps where its end meets its start is
## smoothed in memory (LoopSeam), and a bed recorded far quieter than the mix
## expects is brought part of the way up (BedLevel); where the supplied beds
## are strong the street's general hum gives way a little (`street_cover`).
## One-shots: a zone is chosen by its strength
## where Danny is (the strongest most often), one of its sounds that has not
## been heard for a while (AudioZones.emit_again), and one of that sound's
## recordings at random, never the same recording twice running; two players,
## so a long one is not cut off by the next; each sound has its own trim.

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
## City Has a Voice: one-shots at once, at most (the gate's own limit); a zone is a candidate from this weight.
const EMITTERS := 2
const EMIT_MIN_WEIGHT := 0.25
## A one-shot rests AudioZones.emit_again times 1 to this between turns (no clockwork barking).
const REST_SPREAD := 1.5
## Night to day (or back) when the time is forced: this long (s).
const DAY_GLIDE := 3.0

var stats := {"beds": 0, "day_beds": 0, "seams": 0, "emitted": 0, "cues": 0, "refused": 0}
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
## The last one-shot played (its sound's name; tests and the readout) and the recording it was.
var last_emitted := ""
var last_file := ""
## City Has a Voice: how much it is day for the beds (0..1, glided) and a time
## forced for a listening test (-1 the clock's own, 0 night, 1 day).
var daylight := 0.0
var daylight_override := -1.0
var _resolver: AssetResolver
var _beds := {}  # zone or room kind -> AudioStreamPlayer: the night's (or any time's) file
var _day_beds := {}  # -> AudioStreamPlayer: the day's own file, once wanted
var _day_files := {}  # -> [audio name, bus] of a day file not read yet
var _target := {}
var _left := 0.0
var _emit_left := 20.0
var _rng := RandomNumberGenerator.new()
var _emitters: Array = []  # AudioStreamPlayer2D, reused
var _sources := {}  # district -> sources
var _was := ""  # indoors and the room kind last time (a door: retargeted at once)
var _door_left := 0.0
var _cover := 0.0
var _street_cover := 0.0
var _forced_turn := 0
var _cues: Array = []  # [AudioStreamPlayer, AudioStreamPlayer2D] pairs, reused
var _cue_at := {}  # cue -> when last played (s, game-independent)
var _clock := 0.0  # (s) the zone's own time, paused with the game
var _emitted_at := {}  # one-shot -> when last heard (_clock)
var _rest_until := {}  # one-shot -> not before this (_clock)
var _last_file_of := {}  # one-shot -> its recording last heard
## M017: no zone one-shots before this (_clock): after a shot nearby the street holds its breath.
var hush_until := -1.0
var _district := ""
var _listener := Vector2.ZERO
var _pending: Array = []  # [{t (_clock), sound}] a dog, a window, after a shot
var _startled_at := -1000.0


func setup(resolver: AssetResolver) -> void:
	name = "ZoneAudio"
	process_mode = Node.PROCESS_MODE_PAUSABLE  # (the beds wait with the rest under the menu)
	_resolver = resolver
	_rng.seed = 1932016
	for k in AudioZones.KINDS:
		_beds_for(k, AudioZones.BEDS[k][0], _street_bus())
	for k in AudioZones.ROOMS:
		_beds_for(k, AudioZones.ROOM_BEDS[k][0], "Ambience")


## The street's bus (dull indoors and in a car), or the Ambience level when it is not there (a test without the soundscape).
static func _street_bus() -> String:
	return Soundscape.BUS_STREET if AudioServer.get_bus_index(Soundscape.BUS_STREET) >= 0 else "Ambience"


## The bed of `key`: its night's (or any time's) file playing from now on, its day's own file noted for when it is wanted.
func _beds_for(key: String, logical: String, bus: String) -> void:
	var files := _resolver.variant_files(logical)
	if files.is_empty():
		return
	var night := AudioVariants.bed_for(files, "night")
	var day := AudioVariants.bed_for(files, "day")
	var day_name := String(day.name)
	var p := _make_bed(key, String(night.name), bus)
	if p == null and day_name != String(night.name):
		p = _make_bed(key, day_name, bus)  # (the night's file cannot be played: the day's at all hours)
		day_name = ""
	if p == null:
		return
	_beds[key] = p
	stats.beds += 1
	if day_name != "" and day_name != String(night.name):
		_day_files[key] = [day_name, bus]


func _make_bed(key: String, file: String, bus: String, suffix := "") -> AudioStreamPlayer:
	var s := _resolver.find_audio(file)
	if s == null:
		return null
	if LoopSeam.apply(s):
		stats.seams += 1
	if not s.has_meta("makeup_db"):
		s.set_meta("makeup_db", BedLevel.makeup_db(BedLevel.mean_db(s)))  # (a quiet recording brought part way up)
	AssetResolver.set_looping(s)
	var p := AudioStreamPlayer.new()
	p.name = "Zone_" + key + suffix
	p.bus = bus
	p.stream = s
	p.volume_db = -80.0
	p.set_meta("sound", file)
	add_child(p)
	p.play()
	return p


## The day's own file of `key`, read the first time daylight comes (null: none).
func _day_bed(key: String) -> AudioStreamPlayer:
	if _day_beds.has(key):
		return _day_beds[key]
	if not _day_files.has(key) or daylight <= 0.01:
		return null
	var f: Array = _day_files[key]
	_day_files.erase(key)
	var p := _make_bed(key, String(f[0]), String(f[1]), "_day")
	if p != null:
		_day_beds[key] = p
		stats.day_beds += 1
	return p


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
	return (AudioZones.EMITTERS.get(forced, []) as Array).any(func(e: Array) -> bool: return not _resolver.variant_files(String(e[0])).is_empty())


## How much of the river's bed a supplied waterfront bed has taken over here (0..1, smoothed).
func cover(kind: String = "waterfront") -> float:
	return _cover if kind == "waterfront" else 0.0


## City Has a Voice: how strong the supplied zone beds are here (0..1, smoothed) - the street's general hum gives way
## a little to them (Soundscape.street_cover), so a block sounds like itself.
func street_cover() -> float:
	return _street_cover


## Every frame: where the listener is, which district, the ordinary room's template ("" outdoors or a
## hand-made room), indoors at all, the minute and the rain.
func update(p: Vector2, district: String, room_template: String, indoors: bool, minute: float, rain: float, delta: float) -> void:
	_left -= delta
	_door_left -= delta
	_clock += maxf(delta, 0.0)
	_district = district
	_listener = p
	_startled(p)
	var light := daylight_override if daylight_override >= 0.0 else AudioZones.daylight(minute)
	daylight = move_toward(daylight, clampf(light, 0.0, 1.0), maxf(delta, 0.0) / DAY_GLIDE) if daylight_override >= 0.0 else light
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
	var night_db := linear_to_db(maxf(cos(daylight * PI * 0.5), 0.0001))
	var day_db := linear_to_db(maxf(sin(daylight * PI * 0.5), 0.0001))
	for k in _target:
		levels[k] = SoundscapeMix.glide_db(float(levels.get(k, -80.0)), float(_target[k]), delta, tau)
		if not _beds.has(k):
			continue
		var layer := "room_beds" if k in AudioZones.ROOMS else "zone_beds"
		var db := float(levels[k]) + duck_db + AudioLayers.gain(layers, layer)
		var day_bed := _day_bed(k)
		if day_bed == null:
			_set_db(_beds[k], db)
		else:  # night and day cross-fading, equal power
			_set_db(_beds[k], db + night_db)
			_set_db(day_bed, db + day_db)
	var want := float(weights.get("waterfront", 0.0)) if _beds.has("waterfront") and forced == "" \
		and (layers == null or layers.audible("zone_beds")) else 0.0
	_cover = lerpf(_cover, want, 1.0 - exp(-maxf(delta, 0.0) / tau))
	var strongest := 0.0
	if layers == null or layers.audible("zone_beds"):
		for k in AudioZones.KINDS:
			if _beds.has(k) and not (indoors and forced not in AudioZones.KINDS):
				strongest = maxf(strongest, float(weights.get(k, 0.0)))
	_street_cover = lerpf(_street_cover, strongest, 1.0 - exp(-maxf(delta, 0.0) / tau))
	_emit(p, indoors and forced not in AudioZones.KINDS, minute, delta)


static func _set_db(player: AudioStreamPlayer, db: float) -> void:
	db += float(player.stream.get_meta("makeup_db", 0.0)) if player.stream != null else 0.0
	player.volume_db = db if db > SoundscapeMix.AUDIBLE_DB else -80.0


## Now and then one of the zones' one-shots, a little way off (see the top).
func _emit(p: Vector2, indoors: bool, minute: float, delta: float) -> void:
	_emit_left -= delta
	if _emit_left > 0.0 or indoors or weights.is_empty() or _clock < hush_until:
		return
	var every := FORCED_EVERY if forced != "" else AudioZones.emit_every(minute, daylight)
	_emit_left = _rng.randf_range(every.x, every.y)
	var zone := forced if forced in AudioZones.KINDS else _pick_zone()
	if zone == "":
		return
	var sound := _pick_sound(zone)
	if sound == "":
		return
	var refused: int = stats.refused
	if _play_sound(sound, _spot_for(zone, p)):
		if forced != "":
			_forced_turn += 1  # (the next in turn)
	elif stats.refused > refused:
		_emit_left = _rng.randf_range(RETRY.x, RETRY.y)


## One of `sound`'s recordings (for the hour, not the last again) played from `at`, if the street's
## rules allow (OneShotGate). Returns true when it plays.
func _play_sound(sound: String, at: Vector2) -> bool:
	var files := AudioVariants.for_time(_resolver.variant_files(sound), AudioZones.time_of(daylight))
	if files.is_empty():
		return false
	var last := -1
	for i in files.size():
		if String(files[i].name) == String(_last_file_of.get(sound, "")):
			last = i
	var file: String = files[AudioVariants.pick(files.size(), last, _rng.randf())].name
	var s := _resolver.find_audio(file)
	if s == null:
		return false  # (a file that cannot be played: warned about once, skipped)
	if gate != null and not gate.try_start(sound, s.get_length()):
		stats.refused += 1
		return false
	var em := _emitter()
	em.global_position = at
	em.stream = s
	em.set_meta("sound", file)
	em.set_meta("zone_sound", sound)
	em.set_meta("started", _clock)
	em.volume_db = EMIT_DB + AudioZones.trim_db(sound) + duck_db + AudioLayers.gain(layers, "zone_oneshots")
	em.play()
	last_emitted = sound
	last_file = file
	_last_file_of[sound] = file
	_emitted_at[sound] = _clock
	_rest_until[sound] = _clock + AudioZones.emit_again(sound) * _rng.randf_range(1.0, REST_SPREAD)
	stats.emitted += 1
	return true


## M017: where a zone's one-shot comes from - one of that zone's own places a little way off (a home's door
## for a dog or a radio, a shed for the yard's iron, the water's edge for a tug), else somewhere at random.
func _spot_for(zone: String, p: Vector2) -> Vector2:
	var near := []
	for s in _sources.get(_district, []):
		if String(s.kind) != zone:
			continue
		var d := p.distance_to(s.pos)
		if d >= AudioZones.EMIT_FROM.x * 0.5 and d <= AudioZones.EMIT_FROM.y:
			near.append(s.pos)
	if not near.is_empty():
		return (near[_rng.randi() % near.size()] as Vector2) + Vector2(_rng.randf_range(-24.0, 24.0), _rng.randf_range(-24.0, 24.0))
	return p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(AudioZones.EMIT_FROM.x, AudioZones.EMIT_FROM.y)


## M017: a sound tied to something happening at `at` (a shutter at closing, a crate set down) - played if it
## has a recording, by the street's rules. Returns true when it plays.
func play_event(sound: String, at: Vector2) -> bool:
	if _resolver == null:
		return false
	return _play_sound(sound, at)


## M017: a shot at `at`. Where people live (the residential zone strong here) a dog starts up and,
## often, a window slams shut; a radio playing stops; then the zones' one-shots hold off STARTLE_HUSH s.
const STARTLE_HUSH := 40.0
func startle(at: Vector2) -> void:
	var fresh := _clock - _startled_at > 15.0
	hush_until = _clock + STARTLE_HUSH
	for e: AudioStreamPlayer2D in _emitters:
		if e.playing and String(e.get_meta("zone_sound", "")) == "zone/residential_radio":
			e.stop()
	if not fresh or float(weights.get("residential", 0.0)) < 0.2:
		return
	_startled_at = _clock
	_pending.append({"t": _clock + _rng.randf_range(0.8, 1.6), "sound": "zone/residential_dog", "near": at})
	if _rng.randf() < 0.6:
		_pending.append({"t": _clock + _rng.randf_range(1.8, 3.2), "sound": "zone/residential_window", "near": at})


func _startled(p: Vector2) -> void:
	for e in _pending.duplicate():
		if _clock >= float(e.t):
			_pending.erase(e)
			_play_sound(String(e.sound), _spot_for("residential", p))


## The zone a one-shot comes from: one strong here (weight over EMIT_MIN_WEIGHT) with something to play, the stronger the likelier.
func _pick_zone() -> String:
	var total := 0.0
	var options := []
	for k in AudioZones.KINDS:
		var w := float(weights.get(k, 0.0))
		if w <= EMIT_MIN_WEIGHT or not (AudioZones.EMITTERS[k] as Array).any(_has_files):
			continue
		options.append([k, w * w])
		total += w * w
	var roll := _rng.randf() * total
	for o in options:
		roll -= float(o[1])
		if roll <= 0.0:
			return o[0]
	return "" if options.is_empty() else String(options[-1][0])


func _has_files(e: Array) -> bool:
	return not _resolver.variant_files(String(e[0])).is_empty()


## One of `zone`'s sounds with a file: in turn when forced; else one not heard for a while, not the last again.
func _pick_sound(zone: String) -> String:
	var names: Array = (AudioZones.EMITTERS[zone] as Array).filter(_has_files).map(func(e: Array) -> String: return String(e[0]))
	if names.is_empty():
		return ""
	if forced != "":
		return names[_forced_turn % names.size()]
	var rested := names.filter(func(n: String) -> bool: return _clock >= float(_rest_until.get(n, -1.0)))
	if rested.size() > 1:
		rested.erase(last_emitted)
	return "" if rested.is_empty() else String(rested[_rng.randi() % rested.size()])


## A one-shot's player: a free one, else the one playing longest (the gate keeps them to two at once).
func _emitter() -> AudioStreamPlayer2D:
	while _emitters.size() < EMITTERS:
		var e := AudioStreamPlayer2D.new()
		e.name = "ZoneEmitter" if _emitters.is_empty() else "ZoneEmitter%d" % (_emitters.size() + 1)
		e.bus = _street_bus()
		e.max_distance = 1400.0
		add_child(e)
		_emitters.append(e)
	var oldest: AudioStreamPlayer2D = null
	for e: AudioStreamPlayer2D in _emitters:
		if not e.playing:
			return e
		if oldest == null or float(e.get_meta("started", 0.0)) < float(oldest.get_meta("started", 0.0)):
			oldest = e
	return oldest


## An event's cue (AudioZones.CUES), at `at` (or everywhere): played if somebody has made it.
## The same cue is not played twice within CUE_AGAIN; at most CUE_PLAYERS sound at once (the oldest gives way).
## City Has a Voice: a cue with several recordings plays one at random, not the last again.
func cue(cue_name: String, at: Vector2 = Vector2.INF) -> bool:
	var c: Array = AudioZones.CUES.get(cue_name, [])
	if c.is_empty() or _resolver == null:
		return false
	var files := _resolver.variant_files(String(c[0]))
	if files.is_empty():
		return false
	var last := -1
	for i in files.size():
		if String(files[i].name) == String(_last_file_of.get(c[0], "")):
			last = i
	var file := String(files[AudioVariants.pick(files.size(), last, _rng.randf())].name)
	var s := _resolver.find_audio(file)
	if s == null:
		return false
	var t := Time.get_ticks_msec() / 1000.0
	if _cue_at.has(cue_name) and t - float(_cue_at[cue_name]) < CUE_AGAIN:
		return false
	_cue_at[cue_name] = t
	_last_file_of[c[0]] = file
	var positional := at != Vector2.INF
	var p: Node = _cue_player(positional)
	p.set("stream", s)
	p.set("volume_db", AudioZones.trim_db(String(c[0])) + AudioLayers.gain(layers, "cues"))
	p.set_meta("sound", file)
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
	for k in _day_beds:
		out.append(["room_beds" if k in AudioZones.ROOMS else "zone_beds", _day_beds[k]])
	for e in _emitters:
		out.append(["zone_oneshots", e])
	for pair in _cues:
		out.append(["cues", pair[0]])
		out.append(["cues", pair[1]])
	return out
