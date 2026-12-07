class_name StreetTalk
extends JobDirector
## M016: the street's short exchanges near Danny (ExchangeBook), chosen by how
## the people there see him (Standing): two passers-by about him as he goes
## by, an acquaintance's good evening and his answer, two strangers about the
## night or the rain, two working men about the job, a word by an open door,
## the beat cop's remark. One exchange at a time, a line every couple of
## seconds over the speakers' heads (the street's RoomLines); a while between
## exchanges (GAP); an exchange not again for COOLDOWN game minutes; nobody
## speaks in two exchanges a night; nothing while he talks, sits at a table,
## watches a film, is in a room or drives fast. A line plays its recording
## when one exists (voice/street/<exchange>_<n>, AssetResolver.find_audio -
## none ships) and is shown as words either way. Deterministic for a night
## (its own generator, seeded by the night). Presentation and talk only:
## nothing here changes the books.

## Real seconds between exchanges (a range), between the lines of one.
const GAP := Vector2(26.0, 50.0)
const LINE_GAP := 2.4
## An exchange is not heard again for this many game minutes.
const COOLDOWN := 120.0
## Speakers within this of Danny; two speakers within PAIR of each other.
const NEAR := 240.0
const PAIR := 120.0
## Too fast to listen (px/s at the wheel).
const FAST := 120.0
const VOICE_DB := -6.0
## Soundscape Preparation: after a recorded line, the next waits until it has
## been said and this much more (s) - a longer recording is never cut off.
const AFTER_VOICE := 0.35

var game: Game
var enabled := true
var stats := {"exchanges": 0, "lines": 0, "voiced": 0}
## Exchange id -> the game minute it was last heard; speakers who have spoken tonight.
var heard := {}
var spoke := {}
## The lines still to come: [{who: Node2D, text, voice}].
var queue: Array = []
## The last exchange (tests read it): {id, kind, group, mood, district}.
var last := {}
var _left := 12.0
var _line_left := 0.0
var _night := -1
var _rng := RandomNumberGenerator.new()
var _standing := {}
var _standing_left := 0.0


func _init(p_game: Game) -> void:
	game = p_game


func id() -> String:
	return "street_talk"


func new_night() -> void:
	spoke.clear()
	heard.clear()
	queue.clear()


## Every frame while the night runs.
func clock(minute: float, delta: float) -> void:
	if _night != game.rackets.night:
		_night = game.rackets.night
		_rng.seed = hash("street_talk") + _night * 7919
		spoke.clear()
	_standing_left -= delta
	if not queue.is_empty():
		_line_left -= delta
		if _line_left <= 0.0:
			_next_line()
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = _rng.randf_range(GAP.x, GAP.y) / _busy()  # M018: talk comes oftener in the busy hours, seldom in the small ones
	if enabled and _can_listen() and (game.town_voices == null or game.town_voices.talk_allowed()):
		try_exchange(minute)


## How the people of `district` see Danny now (worked out again every few seconds).
func standing(district: String) -> Dictionary:
	if _standing_left <= 0.0:
		_standing.clear()
		_standing_left = 5.0
	if not _standing.has(district):
		_standing[district] = Standing.read(game.rackets, district)
	return _standing[district]


## For the Journal's "the word on you": each district that knows something of
## him (his own always): [{name, moods: {group: mood}, reasons}].
func standing_rows() -> Array:
	var out := []
	for district in (game.world.order if game.world != null else [Standing.HOME]):
		var s := Standing.read(game.rackets, district)
		if district != Standing.HOME and int(s.known) == 0 and (s.reasons as Array).is_empty():
			continue
		var l: DistrictLayout = game.world.layouts[district] if game.world != null else game.layout
		out.append({"name": l.name, "moods": s.moods, "reasons": s.reasons})
	return out


func _can_listen() -> bool:
	var player := game.player
	if player == null or game.walker == null or game.interiors.current != null:
		return false
	if game.dialogue.talking != "" or game.films.playing() or game.back_rooms.at_a_game():
		return false
	if not player.on_foot() and player.car != null and player.car.model.velocity.length() > FAST:
		return false
	return true


## Looks for people near Danny and starts an exchange that fits them (true if one started).
func try_exchange(minute: float) -> bool:
	var focus: Vector2 = game.player.body().global_position
	var district := game.world.district_at(focus) if game.world != null else Standing.HOME
	var s := standing(district)
	var rain: bool = game.weather != null and game.weather.rain_strength() > 0.2
	var near := _people_near(focus)
	var tries := []
	# the beat cop first if he is close, then whoever is about
	for cop in near.police:
		tries.append({"kind": "cop", "group": "police", "a": cop, "b": game.walker})
	for p in near.acquaintances:
		tries.append({"kind": "greet", "group": "acquaintances", "a": p, "b": game.walker})
	for g in near.gangsters:
		tries.append({"kind": "greet", "group": "gangsters", "a": g, "b": game.walker})
	for pair in _pairs(near.civilians):
		tries.append({"kind": "about", "group": "civilians", "a": pair[0], "b": pair[1]})
		tries.append({"kind": "pair", "group": "civilians", "a": pair[0], "b": pair[1]})
	for pair in _pairs(near.workers):
		tries.append({"kind": "work", "group": "workers", "a": pair[0], "b": pair[1]})
	for p in near.civilians:
		tries.append({"kind": "greet", "group": "civilians", "a": p, "b": game.walker})
		if _by_open_door(p.global_position):
			tries.append({"kind": "shop", "group": "civilians", "a": p, "b": p})
	_shuffle(tries)
	var recent := {}
	for eid in heard:
		if minute - float(heard[eid]) < COOLDOWN:
			recent[eid] = true
	for t in tries:
		var mood: String = s.moods.get(t.group, "")
		var options := ExchangeBook.fitting(t.kind, t.group, mood, district, minute, rain, recent)
		if options.is_empty():
			continue
		var e: Dictionary = _fitting(options, t)
		if (e.lines as Array).any(func(l: Array) -> bool: return l[0] == "b") and t.b == game.walker:
			continue
		play(e, t.a, t.b, minute)
		last = {"id": e.id, "kind": e.kind, "group": t.group, "mood": mood, "district": district}
		return true
	return false


## Starts exchange `e` between `a` and `b` (Danny's lines are his).
func play(e: Dictionary, a: Node2D, b: Node2D, minute: float) -> void:
	heard[e.id] = minute
	spoke[a.get_instance_id()] = true
	if b != game.walker:
		spoke[b.get_instance_id()] = true
	queue.clear()
	if b != game.walker and b != a and VoiceCast.exchange_fit(e, gender_of(b), gender_of(a)) > VoiceCast.exchange_fit(e, gender_of(a), gender_of(b)):
		var t := a  # M017: the two the other way round, so the voices fit them
		a = b
		b = t
	for i in (e.lines as Array).size():
		var l: Array = e.lines[i]
		var who: Node2D = a if l[0] == "a" else (game.walker if l[0] == "danny" else b)
		queue.append({"who": who, "text": l[1], "voice": ExchangeBook.voice_of(e.id, i),
			"gender": VoiceCast.gender_of_role(VoiceCast.exchange_role(e, i))})
	stats.exchanges += 1
	_next_line()


## M017: one of `options`, those whose recorded voices best fit the two people first.
func _fitting(options: Array, t: Dictionary) -> Dictionary:
	var ga := gender_of(t.a)
	var gb := gender_of(t.b)
	var best := []
	var top := -1
	for e in options:
		var f := VoiceCast.exchange_fit(e, ga, gb)
		if t.b != game.walker and t.b != t.a:
			f = maxi(f, VoiceCast.exchange_fit(e, gb, ga))
		if f > top:
			top = f
			best = []
		if f == top:
			best.append(e)
	return best[_rng.randi() % best.size()]


## M017: "m" or "f" - Danny and the coppers are men; a passer-by by their look.
func gender_of(body: Node2D) -> String:
	if body == null or body == game.walker:
		return "m"
	for s in game.districts.streets():
		for p in s.everyone():
			if p.body == body:
				return VoiceCast.gender_of_look(p.look)
	return "m"


## M017: a shot nearby - the exchange under way stops where it is.
func hush() -> void:
	queue.clear()
	_line_left = 0.0


func _next_line() -> void:
	if queue.is_empty():
		return
	var line: Dictionary = queue.pop_front()
	var said: Variant = line.get("who")
	_line_left = LINE_GAP
	if said == null or not is_instance_valid(said) or not said is Node2D or not (said as Node2D).is_inside_tree() \
			or (said is Walker and (said as Walker).down):
		queue.clear()  # the speaker is gone (Streets Alive: or freed with a district, or sent home by the crowd): the exchange ends there
		return
	var who: Node2D = said
	if game.street_lines != null:
		game.street_lines.say(who, String(line.text))
	stats.lines += 1
	# M017: the line's recording (made, or the user's) from where the speaker stands, if the voice fits them
	var g := String(line.get("gender", ""))
	if game.town_voices != null and (g == "" or g == gender_of(who)):
		var length := game.town_voices.speak(who, String(line.voice), TownVoices.TALK)
		if length > 0.0:
			_line_left = maxf(LINE_GAP, length + AFTER_VOICE)
			stats.voiced += 1


## People near Danny by kind: {civilians, workers, acquaintances: [Walker], police: [Walker], gangsters: [Walker]}.
func _people_near(focus: Vector2) -> Dictionary:
	var out := {"civilians": [], "workers": [], "acquaintances": [], "police": [], "gangsters": []}
	for life in game.districts.streets():
		var home: bool = life.layout.id == Standing.HOME
		for p in life.everyone():
			if not p.active or p.body.down or spoke.has(p.body.get_instance_id()):
				continue
			if p.body.global_position.distance_to(focus) > NEAR or p.brain.state == PedestrianBrain.State.FLEE:
				continue
			var kind := "civilians"
			if p.brain.kind in ["carry", "brisk"] or (p.look == "characters/worker" and life.layout.id in ["yards", "market"]):
				kind = "workers"
			elif home and life.locals.has(p) and p.brain.kind == "stand":
				kind = "acquaintances"
			out[kind].append(p.body)
	if game.police != null:
		for o in game.police.officers():
			if o != null and is_instance_valid(o) and not o.is_down() and not o.brain.is_hunting() \
					and not spoke.has(o.body.get_instance_id()) and o.body.global_position.distance_to(focus) < NEAR * 0.8:
				out.police.append(o.body)
	var rival := game.rival
	if rival != null and not rival.is_down() and not rival.brain.is_hostile() and not spoke.has(rival.body.get_instance_id()) \
			and rival.body.global_position.distance_to(focus) < NEAR * 0.7 and game.rackets.lefty_car.knows != "danny":
		out.gangsters.append(rival.body)
	return out


func _pairs(people: Array) -> Array:
	var out := []
	for i in people.size():
		for j in range(i + 1, people.size()):
			if (people[i] as Node2D).global_position.distance_to((people[j] as Node2D).global_position) < PAIR:
				out.append([people[i], people[j]])
	return out


func _by_open_door(p: Vector2) -> bool:
	if game.buildings == null:
		return false
	var r := game.buildings.directory.door_near(p, 90.0)
	return not r.is_empty() and r.access == "open" and BuildingCatalog.opens(r, game.clock.minute) \
		and r.template in ["corner_shop", "diner", "pool_hall", "hotel_lobby"]


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


## Soundscape Preparation: the voice's player with its layer, for the Audio Debug's readout.
func layer_players() -> Array:
	return game.town_voices.layer_players() if game.town_voices != null else []


func release() -> void:
	queue.clear()


## M018: how busy the hour is for talk (0.5 in the small hours .. 1.25 at the rush).
func _busy() -> float:
	if game == null or game.clock == null:
		return 1.0
	return clampf(0.25 + game.clock.activity(), 0.5, 1.25)
