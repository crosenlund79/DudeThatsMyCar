class_name UnderworldLife
extends JobDirector
## M019: the underworld in the game. The "underworld" effect of UnderworldTalk's
## pages (notices, the Journal, police attention); a word with any district's
## beat copper in the street (Interactions asks beat_spot); whether a copper
## looks away from a minor offence of Danny's (PoliceForce.looks_away, asked
## by the theft, run-down, gun-seen and shopkeeper checks); the precinct's
## attention rising from what the police and the street see (heat); every
## night's consequences (Corruption.new_night) shown and acted on - a raid
## closing the Bohemia, a lapsed arrangement, Malloy's tip or his betrayal,
## Nell's men; the nightly envelope at the Bohemia's door (and what Danny
## learns if he is there to see it); and the house's sound: a phonograph in
## the lounge, a telephone in the office, doors and footsteps on the stairs,
## and - only when a room is taken, behind the closed doors upstairs, muffled -
## what goes on in the rooms.

var game: Game
## The house's sounds: {phonograph, rooms: [players], phone, door}
var _house := {}
var _plan: InteriorPlan = null
var _sound_left := 8.0
var _rng := RandomNumberGenerator.new()
## The envelope at the door seen tonight.
var _payoff_seen := -1
## A copper's "didn't see a thing", not more than once a minute or so.
var _blind_said := 0.0


func _init(p_game: Game) -> void:
	game = p_game
	_rng.seed = 19320019


func id() -> String:
	return "underworld"


## Wired once the game is built: a theft somebody saw warms the precinct up.
func setup() -> void:
	game.fleet.car_taken.connect(func(_i: int, seen: bool) -> void:
		if seen:
			heat(1.0))


func effects() -> Dictionary:
	return {"underworld": _on_effect}


func _on_effect(v: Variant, _effects: Dictionary) -> void:
	var d: Dictionary = v
	if String(d.get("notice", "")) != "":
		game.hud.show_notice(String(d.notice))
	if d.get("rourke_hears", false):
		game.rackets.memory.remember("rourke", "bought_copper", game.rackets.night)
	if d.get("case", false) and game.casework != null:
		game.casework.refresh()
	sync_people()


# ------------------------------------------------------------------ the beat

## A word with the district's beat copper in the street, standing near him and not on his tail.
func beat_spot(at: Vector2) -> Dictionary:
	for o in game.police.officers():
		if o.is_down() or o.brain.is_hunting() or o.body.global_position.distance_to(at) > 34.0:
			continue
		var district := game.world.district_at(o.body.global_position)
		if district == "":
			continue
		return {"id": "beat:" + district, "prompt": "Talk to %s" % Corruption.beat_name(district), "routine": true,
			"pos": o.body.global_position}
	return {}


## Whether copper `o` looks away from a minor offence of Danny's (a night's
## money, or a week's arrangement, and not while the precinct is watching).
func looks_away(o: PoliceOfficer) -> bool:
	var district := game.world.district_at(o.body.global_position) if game.world != null else ""
	if district == "" or not game.rackets.underworld.looks_away(district, game.rackets.night):
		return false
	if game.street_lines != null and Time.get_ticks_msec() / 1000.0 - _blind_said > 20.0:
		_blind_said = Time.get_ticks_msec() / 1000.0
		game.street_lines.say(o.body, ["Didn't see a thing.", "Lovely night for it.", "Must've been looking the other way."][_rng.randi() % 3])
	return true


## The precinct notices (a theft seen, a shooting): `why` for the log.
func heat(amount: float) -> void:
	game.rackets.underworld.add_heat(amount)


# ------------------------------------------------------------------ the nights

func new_night() -> void:
	var r := game.rackets
	for e in r.underworld.new_night(r.night):
		if game.city_day != null:
			game.city_day.note(game.clock.minute, "market", String(e.text))
		if e.kind in ["raid", "betrayal", "tip", "lapsed", "nell"]:
			game.hud.show_notice(String(e.text))
		if e.kind == "raid" and bool(r.underworld.flag("odette_lied", false)):
			r.underworld.flags.odette_job = "crossed"  # she knows now who took her fifty dollars
		if e.kind == "betrayal":
			for o in game.police.officers():
				o.brain.armed = true  # the precinct has his name: they come armed tonight
	# an inspection, once the house knows him, unless Pettit has been dealt with
	var u := r.underworld
	if bool(u.flag("bohemia_known", false)) and String(u.flag("inspection")) == "" and r.night >= int(u.flag("bohemia_night", r.night)) + 2:
		u.flags.inspection = "pending"
		u.flags.inspection_night = r.night
		u.note(r.night, "Inspector Pettit of the licensing office has written up the Bohemia. It could lose its hotel license.")
	elif String(u.flag("inspection")) == "pending" and r.night - int(u.flag("inspection_night", r.night)) >= 3:
		u.flags.inspection = "closed"
		u.flags.raid_night = r.night
		u.change_trust("odette", -1)
		u.note(r.night, "The city closed the Bohemia for a night: Inspector Pettit's report went through.")
	sync_people()


## Who is in the house (and at the Lantern) tonight: on a raid night only
## Madame and Gus; Lottie gone for good once she caught her train.
func sync_people() -> void:
	var u := game.rackets.underworld
	var v := game.interiors.view_of("bohemia") if game.interiors != null else null
	if v == null:
		return
	var minute := game.clock.minute
	var closed := u.bohemia_closed(game.rackets.night)
	for who in ["lottie", "mae", "clara", "malloy"]:
		var away := not Routines.in_room(who, minute) or closed
		if who == "lottie" and String(u.flag("lottie")) == "freed" and game.rackets.night > int(u.flag("lottie_night", 0)):
			away = true
		v.set_away(who, away)


func clock(minute: float, delta: float) -> void:
	sync_people()
	_payoff(minute)
	_sounds(minute, delta)


## The house is open for business (its night, not raided).
func open_now(minute: float) -> bool:
	return Routines.in_room("lottie", minute) and not game.rackets.underworld.bohemia_closed(game.rackets.night)


# ------------------------------------------------------------------ the envelope at the door

## The Bohemia's door, outside (world), or Vector2.INF.
func door_outside() -> Vector2:
	if _plan == null:
		return Vector2.INF
	return _plan.outside_door(0, 30.0)


## Ten o'clock: the market's patrolman takes up his "post" at the Bohemia's door (PoliceForce reads posts()).
const PAYOFF := [1320.0, 1332.0]


static func posts(l: DistrictLayout) -> Array:
	if l.id != "market":
		return []
	for p in l.interiors:
		if (p as InteriorPlan).id == "bohemia":
			var plan: InteriorPlan = p
			var at := plan.outside_door(0, 34.0)
			return [{"pos": at, "face": at + (plan.room.get_center() - at).normalized() * 40.0,
				"from": PAYOFF[0], "until": PAYOFF[1], "line": "Evening, Gus. Madame's compliments, is it?"}]
	return []


func _payoff(minute: float) -> void:
	if minute < PAYOFF[0] or minute >= PAYOFF[1] or _payoff_seen == game.rackets.night or _plan == null:
		return
	var door := door_outside()
	var cop := game.police.officer_of("market")
	if cop == null or cop.body.global_position.distance_to(door) > 60.0:
		return
	var me := game.player.body().global_position
	if me.distance_to(door) < 380.0:
		_payoff_seen = game.rackets.night
		if game.rackets.underworld.learn("market_beat", game.rackets.night):
			game.hud.show_notice("You watched Gus pass Patrolman Sobieski an envelope at the Bohemia's door.")
			if game.casework != null:
				game.casework.refresh()


# ------------------------------------------------------------------ the house's sound

func district_ready(district: String, layout: DistrictLayout, node: Node2D) -> void:
	if district != "market":
		return
	for p in layout.interiors:
		if (p as InteriorPlan).id == "bohemia":
			_plan = p
	if _plan == null:
		return
	var r := _plan.room
	var up := _plan.building_rect  # upstairs: behind the back wall, over the rooms we never see
	var back_y := r.end.y + (up.end.y - r.end.y) * 0.5 if up.end.y > r.end.y + 20.0 else r.end.y + 30.0
	_house = {"rooms": []}
	var phono := _player(node, "music/copper_owl_jazz", Vector2(r.end.x - 108.0, r.get_center().y), true, 520.0)
	if phono != null:
		phono.volume_db = -19.0
		phono.pitch_scale = 0.92  # an old record, a little slow
		_house.phonograph = phono
	for k in 3:
		var room := _player(node, "house/room_%d" % (k + 1), Vector2(r.position.x + r.size.x * (0.22 + 0.3 * k), back_y), true, 420.0)
		if room != null:
			room.volume_db = -60.0
			_house.rooms.append(room)
	_house.murmur = _player(node, "house/murmur", r.get_center() + Vector2(60, 0), true, 360.0)
	_house.one = _player(node, "", r.get_center(), false, 600.0)


func district_unloading(district: String) -> void:
	if district == "market":
		_house = {}
		_plan = null


func _player(node: Node2D, logical: String, at: Vector2, loop: bool, reach: float) -> AudioStreamPlayer2D:
	var stream: AudioStream = null
	if logical != "":
		stream = game.resolver.find_audio(logical)
		if stream == null:
			return null
		if loop:
			if stream is AudioStreamOggVorbis:
				(stream as AudioStreamOggVorbis).loop = true
			elif stream is AudioStreamMP3:
				(stream as AudioStreamMP3).loop = true
	var pl := AudioStreamPlayer2D.new()
	pl.stream = stream
	pl.bus = Soundscape.BUS_ROOM_MUSIC
	pl.max_distance = reach
	pl.attenuation = 1.6
	pl.position = at
	pl.set_meta("sound", logical)
	node.add_child(pl)
	return pl


## Which of the three rooms upstairs is taken now (a seeded pattern per night:
## a while taken, a while empty - never all three at once).
func room_taken(k: int, minute: float) -> bool:
	if not open_now(minute):
		return false
	var slot := int(floor((minute - 1260.0 + k * 17.0) / 35.0))
	if slot < 0:
		return false
	var h := fposmod(sin(float(slot * 7 + k * 131 + game.rackets.night * 977)) * 43758.5453, 1.0)
	return h < (0.45 if k != 1 else 0.35)


func _sounds(minute: float, delta: float) -> void:
	if _house.is_empty():
		return
	var open := open_now(minute)
	var inside := game.interiors.current != null and game.interiors.current.id == "bohemia"
	var phono: AudioStreamPlayer2D = _house.get("phonograph")
	if phono != null:
		if open and not phono.playing:
			phono.play()
		elif not open and phono.playing:
			phono.stop()
	var murmur: AudioStreamPlayer2D = _house.get("murmur")
	if murmur != null:
		murmur.volume_db = -20.0 if open else -80.0
		if open and not murmur.playing:
			murmur.play()
	for k in (_house.rooms as Array).size():
		var pl: AudioStreamPlayer2D = _house.rooms[k]
		var want := room_taken(k, minute) and inside
		var target := -13.0 if want else -60.0
		pl.volume_db = move_toward(pl.volume_db, target, delta * 25.0)
		if want and not pl.playing:
			pl.play()
		elif pl.volume_db <= -59.0 and pl.playing:
			pl.stop()
	# now and then: the office telephone, a door, someone on the stairs
	_sound_left -= delta
	if _sound_left <= 0.0 and inside and open:
		_sound_left = _rng.randf_range(18.0, 40.0)
		var one: AudioStreamPlayer2D = _house.get("one")
		var picks := ["house/telephone", "house/door_upstairs", "house/footsteps"]
		for t in UnderworldTalk.MADAM_LINES:
			picks.append("house/madam_" + VoiceCast.slug(t).substr(0, 24))
		var pick: String = picks[_rng.randi() % picks.size()]
		var s := game.resolver.find_audio(pick)
		if one != null and s != null:
			one.stream = s
			one.volume_db = -10.0
			one.set_meta("sound", pick)
			var r := _plan.room
			one.position = Vector2(r.end.x - 50.0, r.end.y - 30.0) if pick == "house/telephone" or pick.begins_with("house/madam_") else Vector2(r.position.x + 30.0, r.end.y - 20.0)
			one.play()
