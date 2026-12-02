class_name TownVoices
extends Node
## M017: the townsfolk heard as well as read. One street voice at a time,
## from where the speaker stands (the Voice level, fading with distance, dull
## indoors and in a car like the street), never over another voice of the
## same weight: the regulars' chatter now and then (not every line - the
## rest stay words on the screen), the street's exchanges, a beat cop's
## remark; an urgent line (a cry at gunfire, a shout at a car that nearly ran
## someone down, a copper's warning) cuts in. Lines come from VoiceCast: a
## man's recording only from a man, a woman's from a woman.
##
## Danger: a shot near Danny and the street holds its breath - the talk stops
## mid-line, someone close by cries out, a dog starts up and a window slams
## where people live (ZoneAudio.startle), and for HUSH seconds nobody chats;
## then talk comes back by degrees over RESUME seconds. Augie greets Danny as
## he comes into the Copper Owl (his hello, in his own voice) once he knows
## him, at most every AUGIE_AGAIN seconds. Presentation only; paused with the game.
##
## M020: heard from where Danny stands (VoiceSpace): the level falls with his
## distance from the speaker, a wall between them or his car's shell makes it
## quieter and duller (the voice's own bus, VoiceWorld, carries the low-pass),
## all glided as the speaker walks; while Danny talks to someone the street's
## voices step back to about a fifth - but never a cry or a warning.

const CHATTER := 0
const TALK := 1
const URGENT := 2
const DB := -4.0
## Heard this far from Danny (px).
const REACH := 950.0
## A regular's line is voiced at most this often (s); the others stay words.
const CHATTER_EVERY := Vector2(9.0, 16.0)
## After a shot: no chatter or exchanges for HUSH s, then back by degrees over RESUME s.
const HUSH := 35.0
const RESUME := 40.0
## A shot this far from Danny hushes the street (px); a passer-by this near the shot may cry out.
const HUSH_REACH := 1100.0
const CRY_REACH := 480.0
## Reactions at most this often (s): cries, shouts at a car.
const CRY_AGAIN := 6.0
const SHOUT_AGAIN := 12.0
## A car this near and this fast is one somebody shouts at (px, px/s).
const SHOUT_NEAR := 230.0
const SHOUT_SPEED := 90.0
## Augie's greeting at most this often (s).
const AUGIE_AGAIN := 600.0
## M020: the street voice's own bus (a low-pass for walls and the car), into Voice.
const BUS := "VoiceWorld"
## How fast the level and the dullness follow (s).
const GLIDE := 0.12
## Standing this near a door (px) is standing in the doorway.
const DOORWAY_REACH := 34.0

var game: Game
var player: AudioStreamPlayer2D
var who: Node2D = null
var priority := -1
var stats := {"voiced": 0, "words_only": 0, "cries": 0, "shouts": 0, "hushes": 0, "deliveries": 0, "augie": 0}
## The last line voiced (tests and the readout).
var last := ""
var _clock := 0.0
var _hush_at := -1000.0
var _chatter_at := -1000.0
var _chatter_wait := 0.0
var _cry_at := -1000.0
var _shout_at := -1000.0
var _augie_at := -1000.0
var _room := ""
var _rng := RandomNumberGenerator.new()
## M020: where the voice stands now - its level (dB) from distance and walls, its brightness (Hz) - and the
## target it glides to (tests read these).
var space_db := 0.0
var space_hz := VoiceSpace.OPEN_HZ
var target := {"db": 0.0, "hz": VoiceSpace.OPEN_HZ}


func _init(p_game: Game) -> void:
	game = p_game
	name = "TownVoices"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rng.seed = 1932017
	player = AudioStreamPlayer2D.new()
	player.name = "StreetVoice"
	_ensure_bus()
	player.bus = BUS
	# M020: the level is worked out from Danny (VoiceSpace); the 2D player only pans it
	player.max_distance = 100000.0
	player.attenuation = 1.0
	add_child(player)


static func _ensure_bus() -> void:
	if AudioServer.get_bus_index(BUS) != -1:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, BUS)
	AudioServer.set_bus_send(i, "Voice" if AudioServer.get_bus_index("Voice") >= 0 else "Master")
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = VoiceSpace.OPEN_HZ
	lp.resonance = 0.7
	AudioServer.add_bus_effect(i, lp, 0)


func _listener() -> Vector2:
	return game.player.body().global_position if game.player != null else Vector2.INF


## Plays `logical` from `body` if it is recorded, close enough and the voice is free (or `prio` is URGENT).
## Returns how long it lasts (0: not voiced - the words alone).
func speak(body: Node2D, logical: String, prio: int) -> float:
	if body == null or not is_instance_valid(body):
		return 0.0
	if prio < URGENT and not talk_allowed():
		return 0.0
	if player.playing and (prio < URGENT and prio <= priority):
		return 0.0
	var at := _listener()
	if at != Vector2.INF and body.global_position.distance_to(at) > REACH:
		return 0.0
	var s: AudioStream = game.resolver.find_audio(logical) if game.resolver != null else null
	if s == null:
		stats.words_only += 1
		return 0.0
	player.stop()
	player.stream = s
	player.global_position = body.global_position
	player.set_meta("sound", logical)
	who = body
	priority = prio
	target = where(body)
	space_db = target.db  # (from the first syllable where it stands; then glided)
	space_hz = target.hz
	_level()
	player.play()
	last = logical
	stats.voiced += 1
	return s.get_length()


func speaking() -> bool:
	return player.playing


func stop() -> void:
	player.stop()
	who = null
	priority = -1


## Whether the street is talking again after a shot (by degrees once the hush is over).
func talk_allowed() -> bool:
	var t := _clock - _hush_at
	if t < HUSH:
		return false
	if t < HUSH + RESUME:
		return _rng.randf() < (t - HUSH) / RESUME
	return true


func hushed() -> bool:
	return _clock - _hush_at < HUSH


## The regulars' chatter (StreetLife.say): the words over the head, and now and then the voice.
func chatter(body: Node2D, text: String) -> void:
	if not talk_allowed():
		return  # (the street is holding its breath)
	if game.street_lines != null:
		game.street_lines.say(body, text)
	if _clock - _chatter_at < _chatter_wait or player.playing:
		return
	if speak(body, VoiceCast.town_name(text), CHATTER) > 0.0:
		_chatter_at = _clock
		_chatter_wait = _rng.randf_range(CHATTER_EVERY.x, CHATTER_EVERY.y) / clampf(0.25 + game.clock.activity(), 0.5, 1.25)  # M018: by the hour


## A shot at `at` (Danny's, a copper's, Lefty's): near Danny, the talk stops,
## someone near the shot cries out, a dog and a window where people live.
func gunfire(at: Vector2) -> void:
	var me := _listener()
	if me == Vector2.INF or at.distance_to(me) > HUSH_REACH:
		return
	if not hushed():
		stats.hushes += 1
	_hush_at = _clock
	if player.playing and priority < URGENT:
		stop()
	if game.street_talk != null:
		game.street_talk.hush()
	if game.zone_audio != null:
		game.zone_audio.startle(at)
	if _clock - _cry_at < CRY_AGAIN:
		return
	var p := _passer_near(at, CRY_REACH)
	if p == null:
		return
	var r := VoiceCast.reaction("gunfire", VoiceCast.gender_of_look(p.look), _rng.randf())
	if game.street_lines != null:
		game.street_lines.say(p.body, String(r[0]))
	speak(p.body, VoiceCast.town_name(r[0]), URGENT)
	_cry_at = _clock
	stats.cries += 1


## The passer-by nearest `at` (within `reach`) who could cry out: about, on their feet, not a copper.
func _passer_near(at: Vector2, reach: float) -> Pedestrian:
	var best: Pedestrian = null
	var d := reach
	for s in game.districts.streets():
		for p in s.everyone():
			if not p.active or p.body.down or p.brain.brave:
				continue
			var dd := p.body.global_position.distance_to(at)
			if dd < d:
				d = dd
				best = p
	return best


## Somebody got out of a car's way (StreetLife.dodged): if it was Danny's, coming fast, they shout.
func dodged(p: Pedestrian) -> void:
	var car: Car = game.player.car if game.player != null else null
	if car == null or p == null or p.body.down or _clock - _shout_at < SHOUT_AGAIN:
		return
	if car.global_position.distance_to(p.body.global_position) > SHOUT_NEAR or car.speed() < SHOUT_SPEED:
		return
	var r := VoiceCast.reaction("near_miss", VoiceCast.gender_of_look(p.look), _rng.randf())
	if game.street_lines != null:
		game.street_lines.say(p.body, String(r[0]))
	speak(p.body, VoiceCast.town_name(r[0]), URGENT)
	_shout_at = _clock
	stats.shouts += 1


## A delivery man has set his crate down at the door (StreetLife.delivered).
func delivered(at: Vector2) -> void:
	var me := _listener()
	if me == Vector2.INF or at.distance_to(me) > REACH or game.zone_audio == null:
		return
	if game.zone_audio.play_event("places/crate_down", at):
		stats.deliveries += 1


## Whether Augie has just greeted Danny (his hello page is not voiced twice running).
func augie_just_spoke() -> bool:
	return _clock - _augie_at < 90.0


## How `body`'s voice reaches Danny: {db, hz} from the distance, the walls between them and his car.
func where(body: Node2D) -> Dictionary:
	var me := _listener()
	if me == Vector2.INF or body == null or not is_instance_valid(body):
		return {"db": 0.0, "hz": VoiceSpace.OPEN_HZ}
	var mine := ""
	var theirs := ""
	var doorway := false
	if game.interiors != null:
		var my_room: InteriorPlan = game.interiors.current
		mine = my_room.id if my_room != null else ""
		var ip := game.interiors.plan_at(body.global_position)
		theirs = ip.id if ip != null else ""
		if theirs != mine:  # one of them at the door between: an open doorway, not a wall
			var room: InteriorPlan = ip if ip != null else my_room
			doorway = room != null and (_at_door(room, body.global_position) or _at_door(room, me))
	var m := VoiceSpace.muffle(theirs, mine, game.player != null and game.player.car != null, doorway)
	return {"db": VoiceSpace.distance_db(body.global_position.distance_to(me)) + float(m.db), "hz": float(m.hz)}


static func _at_door(room: InteriorPlan, p: Vector2) -> bool:
	for i in room.doors.size():
		if p.distance_to(room.door_centre(i)) <= DOORWAY_REACH:
			return true
	return false


## The voice's level now: where it stands, the conversation Danny is in (not for a cry), the layer.
func _level() -> void:
	var talk: float = game.soundscape.talk if game.soundscape != null else 0.0
	var duck := 0.0 if priority >= URGENT else VoiceSpace.talk_db("voices", talk)
	player.volume_db = maxf(DB + space_db + duck, VoiceSpace.SILENT_DB) + AudioLayers.gain(game.audio_layers, "street_voices")
	var i := AudioServer.get_bus_index(BUS)
	if i >= 0:
		(AudioServer.get_bus_effect(i, 0) as AudioEffectLowPassFilter).cutoff_hz = clampf(space_hz, 20.0, VoiceSpace.OPEN_HZ)


func _process(delta: float) -> void:
	_clock += delta
	if player.playing and who != null and is_instance_valid(who):
		player.global_position = who.global_position
		target = where(who)
		space_db = VoiceSpace.glide(space_db, target.db, delta, GLIDE)
		space_hz = exp(VoiceSpace.glide(log(space_hz), log(float(target.hz)), delta, GLIDE))
		_level()
	elif not player.playing:
		priority = -1
	var room: String = game.interiors.current.id if game.interiors != null and game.interiors.current != null else ""
	if room != _room:
		_room = room
		if room == "copper_owl":
			greet_at_the_owl()


## Danny comes into the Copper Owl: Augie, who knows him, looks up and says hello.
func greet_at_the_owl() -> bool:
	if _clock - _augie_at < AUGIE_AGAIN or game.voice == null or game.voice_lines == null:
		return false
	if game.voice_lines.due("augie_greeting") or game.dialogue.talking != "" or game.films.playing():
		return false  # (they have not met: that greeting is his recorded one, when Danny speaks to him)
	var view := game.interiors.view_of("copper_owl")
	if view == null or not view.person_ok("augie"):
		return false
	var body: Walker = view.people.get("augie")
	if body == null or not body.visible:
		return false
	var page: Dictionary = game.talk.open("augie", game.dialogue.context())
	var text := String(page.get("text", ""))
	if text == "" or not VoiceCast.AUGIE_HELLOS.has(text):
		return false
	game.overhead.say(body, text)
	game.voice.say_file(VoiceCast.augie_name(text), 0.0, body, game.player.body())  # M020: from the bar, by distance
	_augie_at = _clock
	stats.augie += 1
	return true


## Every player with its layer, for the Audio Debug's readout.
func layer_players() -> Array:
	return [["street_voices", player]]
