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
## M020R: the upper floor's plan (bohemia_upstairs), and Gus's eye on the stairs tonight.
var _up: InteriorPlan = null
var _gus_saw_night := -1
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
		elif (p as InteriorPlan).id == "bohemia_upstairs":
			_up = p
	if _plan == null:
		return
	var r := _plan.room
	_house = {"rooms": []}
	var phono := _player(node, "music/copper_owl_jazz", Vector2(r.end.x - 108.0, r.get_center().y), true, 520.0)
	if phono != null:
		phono.volume_db = -19.0
		phono.pitch_scale = 0.92  # an old record, a little slow
		_house.phonograph = phono
	for k in 3:  # M020R: in the street rooms upstairs, each on its own (muffled) line
		var at := MarketInteriors.bohemia_room_centre(_up, k + 1) if _up != null else r.get_center()
		var room := _player(node, "house/room_%d" % (k + 1), at, true, 100000.0)
		if room != null:
			room.volume_db = -60.0
			room.attenuation = 0.0  # its level is worked out here (where Danny stands, the floor, the door)
			room.bus = _room_bus(k)
			_house.rooms.append(room)
	_house.murmur = _player(node, "house/murmur", r.get_center() + Vector2(60, 0), true, 360.0)
	_house.one = _player(node, "", r.get_center(), false, 600.0)


func district_unloading(district: String) -> void:
	if district == "market":
		_house = {}
		_plan = null
		_up = null
		if game.interiors != null and game.interiors.floor_level != 0:
			game.interiors.set_floor(0)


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
	var upstairs := game.interiors.current != null and game.interiors.current.id == "bohemia_upstairs"
	var me := game.walker.global_position
	for k in (_house.rooms as Array).size():
		var pl: AudioStreamPlayer2D = _house.rooms[k]
		var heard := room_heard(k + 1, me) if room_taken(k, minute) and (inside or upstairs) else {"db": -80.0, "hz": 400.0}
		var want := float(heard.db) > -60.0
		var target := float(heard.db) if want else -60.0
		pl.volume_db = move_toward(pl.volume_db, target, delta * 25.0)
		_set_cutoff(_room_bus(k), float(heard.hz), delta)
		if want and not pl.playing:
			pl.play()
		elif pl.volume_db <= -59.0 and pl.playing:
			pl.stop()
	# M020R: from upstairs, the lounge's phonograph and talk come up through the floor
	var floor_db := VoiceSpace.FLOOR_DB if upstairs else 0.0
	if phono != null and open:
		phono.volume_db = -19.0 + floor_db
	if murmur != null and open:
		murmur.volume_db = -20.0 + floor_db
	# now and then: the office telephone, a door, someone on the stairs
	_sound_left -= delta
	if _sound_left <= 0.0 and (inside or upstairs) and open:
		_sound_left = _rng.randf_range(18.0, 40.0)
		var one: AudioStreamPlayer2D = _house.get("one")
		var picks := ["house/telephone", "house/door_upstairs", "house/footsteps"]
		for t in UnderworldTalk.MADAM_LINES:
			picks.append("house/madam_" + VoiceCast.slug(t).substr(0, 24))
		var pick: String = picks[_rng.randi() % picks.size()]
		var s := game.resolver.find_audio(pick)
		if one != null and s != null:
			one.stream = s
			one.volume_db = -10.0 + floor_db  # (from upstairs: through the floor)
			one.set_meta("sound", pick)
			var r := _plan.room
			one.position = Vector2(r.end.x - 50.0, r.end.y - 30.0) if pick == "house/telephone" or pick.begins_with("house/madam_") else Vector2(r.position.x + 30.0, r.end.y - 20.0)
			one.play()


# ------------------------------------------------------------------ M020R: upstairs

## How room `n` (1-3, the street rooms) is heard from where Danny stands:
## {db, hz}. Downstairs, faint and dull through the floor (a little clearer at
## the foot of the stairs); upstairs, by how far he is from its door (clearest
## just outside it, still through the door); from inside another room, through
## the wall; out in the street, not at all.
func room_heard(n: int, me: Vector2) -> Dictionary:
	if _up == null or _plan == null:
		return {"db": -80.0, "hz": 400.0}
	var cur := game.interiors.current
	var door := MarketInteriors.bohemia_room_door(_up, n)
	if cur == _plan:
		var stairs := Vector2(_plan.room.position.x + 50.0, _plan.room.position.y + MarketInteriors.STAIRS_Y)
		var near := 1.0 - clampf((me.distance_to(stairs) - 30.0) / 90.0, 0.0, 1.0)
		var m := VoiceSpace.muffle("bohemia_up", "bohemia", false, false, 1)
		return {"db": -13.0 + float(m.db) + 6.0 * near, "hz": lerpf(float(m.hz), 850.0, near)}
	if cur != _up:
		return {"db": -80.0, "hz": 400.0}
	var in_room := room_at(me)
	if in_room != 0 and in_room != n:  # in room 4 or the linen room: through the wall
		var w := VoiceSpace.muffle("room_%d" % n, "room_%d" % in_room, false)
		return {"db": -13.0 + float(w.db) - 4.0, "hz": float(w.hz) * 0.6}
	var d := me.distance_to(door)
	var t := clampf((d - 30.0) / 260.0, 0.0, 1.0)  # at the door .. down the corridor
	return {"db": lerpf(-13.0 + VoiceSpace.DOOR_DB - 2.0, -28.0, t), "hz": lerpf(1900.0, 650.0, t)}


## Which room upstairs Danny stands in (1-6), 0 for the corridor or the landing.
func room_at(p: Vector2) -> int:
	if _up == null:
		return 0
	for n in range(1, 7):
		var c := MarketInteriors.bohemia_room_centre(_up, n)
		var half := Vector2(MarketInteriors.UP_ROOM_W * 0.5, 34.0)
		if Rect2(c - half, half * 2.0).has_point(p):
			return n
	return 0


static func _room_bus(k: int) -> String:
	var bus := "HouseRoom%d" % (k + 1)
	Soundscape._ensure_bus(bus, "Ambience", false)
	return bus


static func _set_cutoff(bus: String, hz: float, delta: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	var lp := AudioServer.get_bus_effect(i, 0) as AudioEffectLowPassFilter
	if lp != null:
		lp.cutoff_hz = VoiceSpace.glide(lp.cutoff_hz, hz, delta, 0.15)


## The spots upstairs and at the stairs: is this one of them?
static func handles_spot(id: String) -> bool:
	return id == "bohemia_up" or id == "bohemia_down" or id.begins_with("bohemia_room_")


## E at the stairs (up or down) or at a door upstairs.
func use_spot(s: Dictionary) -> void:
	var id := String(s.id)
	if id == "bohemia_up":
		stairs(true)
	elif id == "bohemia_down":
		stairs(false)
	elif id.begins_with("bohemia_room_"):
		try_door(int(id.substr(13)))


## Up or down the Bohemia's stairs: the other storey, at the head or the foot of them.
func stairs(up: bool) -> void:
	if _plan == null or _up == null:
		return
	var walker := game.walker
	var base := _plan.room.position
	game.interiors.set_floor(1 if up else 0)
	if up:
		walker.place(base + Vector2(48.0, 74.0), 0.0)  # on the landing, facing the corridor
	else:
		walker.place(base + Vector2(52.0, 76.0), -PI / 2)  # at the foot of the stairs, facing the street door
	walker.aim_point = walker.global_position + Vector2.from_angle(walker.model.facing) * 60.0
	game.interiors.update_player(walker.global_position)
	game.interiors.snap()
	game.camera.snap_to(walker)
	var steps := game.resolver.find_audio("house/footsteps")
	if steps != null and not _house.is_empty() and _house.get("one") != null:
		var one: AudioStreamPlayer2D = _house.one
		one.stream = steps
		one.volume_db = -12.0
		one.position = walker.global_position
		one.play()
	var gus := game.interiors.person("bohemia", "gus")
	if up and _gus_saw_night != game.rackets.night and gus != null and gus.visible and not gus.down:
		_gus_saw_night = game.rackets.night
		game.hud.show_notice("Gus watches you go up. He doesn't stop you - but Madame will hear of it.")


## E at a shut door upstairs: what is behind it, as far as Danny can tell.
func try_door(n: int) -> void:
	game.soundscape.play("places/door", -12.0)  # the handle turns, and no further
	var words := ""
	if n >= 1 and n <= 3:
		words = ("Room %d. Somebody's in there - the door's locked, and you leave it be." % n
			if room_taken(n - 1, game.clock.minute) else "Room %d. Locked - nobody in it just now." % n)
	elif n == 6:
		words = "Madame Lavigne's own rooms. Locked, and Gus has the only other key."
	game.hud.show_notice(words)
