class_name Motorists
extends RefCounted
## M020R: the drivers of the street's cars in the game - what they do when Danny shoots at
## their car or pulls their door open (the rules are the pure Motorist). One set of rules
## for both, in every built district: a driver who has had enough stops, gets out where
## there is room (ExitFinder, never into a wall) and runs; a hothead comes to have it out
## with Danny with his fists (a fistfight, Fights); a man with a gun gets out with it
## (an armed stranger with Lefty's rules, Rival). The car they leave is a parked car like
## any other from then on (Fleet.adopt: stealable, saved, never made twice); a car Danny
## takes is never his. Only a round whose line reaches the seat wounds the driver.
## Event-driven: nothing here searches the city every frame.

## Within this of a shot's line (px), a car's driver flinches (a near miss).
const NEAR_MISS := 44.0
const NOTICE_RANGE := 520.0
## The street's cars Danny could reach on foot (px from him).
const REACH := 90.0
## A driver gets out once the car is nearly still, or after this long anyway (s).
const STOP_SPEED := 12.0
const STOP_WAIT := 4.0
## A hothead gives it up after this long (s), or sooner when Danny drives off.
const CONFRONT_FOR := 18.0
const PUNCH_RANGE := 34.0
## With a gun on him, a hothead keeps this far off (px) and gives it up after this long (s).
const STAND_OFF := 90.0
const GUN_STARE := 5.0
## An armed driver who has cooled off goes home once out of sight this long (s).
const GUNMAN_GONE := 20.0

const LOOKS := {
	Motorist.Temper.TIMID: ["characters/patron_man", "characters/clerk", "characters/lady", "characters/patron_woman"],
	Motorist.Temper.HOTHEAD: ["characters/worker", "characters/patron_man"],
	Motorist.Temper.HOOD: ["characters/rival"],
}
const FEMALE := ["characters/lady", "characters/patron_woman"]
## Words only (no new recordings): what a driver says over the car or their head.
const LINES := {
	"freeze": ["Don't shoot! Don't shoot!", "Mother of God...", "I ain't got nothing!"],
	"hurt": ["I'm hit! I'm hit!", "Aagh - my arm!", "God, I'm bleeding!"],
	"confront": ["Hey! You put a hole in my car, you lunatic!", "What's the big idea, pal?", "You and me, right now!"],
	"threaten": ["Back off, mister. I mean it.", "Take one more step. Go on."],
	"comply": ["Okay, okay! Take it! Take it!", "Don't hurt me - it's yours!", "Easy, easy - I'm getting out!"],
	"drive_off": ["Like hell!", "Not on your life!"],
	"fight": ["Get your hands off my car!", "You picked the wrong fella!"],
	"draw": ["Wrong car, sap.", "You want it? Come and get it."],
}

var game: Game
var _rng := RandomNumberGenerator.new()
## Drivers waiting for their car to stop before they get out: {car, street, act, t}.
var _waiting: Array = []
## Hotheads on foot coming to have it out: {p: Pedestrian, street, t, said, car (a carjacking) or null}.
var _confronting: Array = []
## Armed drivers out of their cars: {rival: Rival, t (s out of sight, calm)}.
var _gunmen: Array = []
var _seed := 7100
var _tidy := 0.0
## Tests: the next draw (>= 0: used once, instead of a random one).
var force_roll := -1.0
## For tests and notices: the reactions so far.
var reactions: Array[String] = []


func _init(p_game: Game) -> void:
	game = p_game
	_rng.randomize()


## Wired once the game is built.
func setup() -> void:
	game.bullets.struck.connect(_on_struck)
	game.player.fired.connect(_on_fired)
	game.player.street_cars = street_cars_near
	game.player.take_street_car = take


## Seeds the draws (tests).
func seed_with(value: int) -> void:
	_rng.seed = value


## The street life that keeps car `c` (null for a parked car of the Fleet).
func street_of(c: Car) -> StreetLife:
	if game.districts == null:
		return null
	for s in game.districts.streets():
		if s.owns(c):
			return s
	return null


## The street's own cars near `at`: the traffic (with its drivers) and the delivery vans.
func street_cars_near(at: Vector2) -> Array:
	var out := []
	if game.districts == null:
		return out
	for s in game.districts.streets():
		for c: Car in s.traffic + s.service:
			if c.visible and c.global_position.distance_to(at) < REACH:
				out.append(c)
	return out


## Whether Danny stands on the driver's side of `c` (left-hand drive: the car's left).
func _drivers_side(c: Car) -> bool:
	var local := c.global_transform.affine_inverse() * game.walker.global_position
	return local.y < 0.0


## What E would do at the street's car `c`.
func prompt_for(c: Car) -> String:
	var s := street_of(c)
	var m := s.motorist_of(c) if s != null else null
	var what := c.vehicle.params.display_name
	if m == null or m.gone:
		return "E   Take the %s (not yours)" % what
	if not _drivers_side(c):
		return "The %s's driver's door is on the other side" % what
	return "E   Pull the driver out of the %s" % what


# ------------------------------------------------------------------ carjacking

## E at the street's car `c`: a van with nobody in it is simply taken; a car with its driver
## at the wheel - he has his say (Motorist.carjacked).
func take(c: Car) -> void:
	var s := street_of(c)
	if s == null:
		return
	var m := s.motorist_of(c)
	if m == null or m.gone:
		_adopt(s, c)
		game.player.enter(c)
		return
	if not _drivers_side(c):
		game.hud.show_notice("The driver's door is on the other side.")
		return
	var gun_out := game.walker.gun != null and game.walker.gun.is_drawn()
	var act := m.carjacked(gun_out, not c.engine_dead, _roll())
	reactions.append("carjack:" + act)
	game.police.witness_violence(c.global_position, game.walker.global_position)  # a man dragged out of his car
	match act:
		"comply":
			s.panic(c, "stop", INF)
			if _step_out(s, c, m, "flee") == null:
				s.calm(c)
				game.hud.show_notice("No room to drag him out here.")
				return
			_say(c, "comply")
			_shout_theft(c)
			game.fleet.carjacked = true
			game.player.enter(c)
		"drive_off":
			_say(c, "drive_off")
			m.shaken = true
			s.panic(c, "flee", 6.0, _swerve())
			game.hud.show_notice("He floors it - the door's torn out of your hand.")
		"fight":
			s.panic(c, "stop", INF)
			var p := _step_out(s, c, m, "fight")
			if p == null:
				s.calm(c)
				game.hud.show_notice("No room to drag him out here.")
				return
			_say_body(p.body, "fight")
			_confronting.append({"p": p, "street": s, "t": 0.0, "said": true, "car": c})
		"draw":
			s.panic(c, "stop", INF)
			_say(c, "draw")
			if _step_out(s, c, m, "gunman", true) == null:
				s.panic(c, "flee", 6.0, _swerve())
			else:
				game.hud.show_notice("He comes out of the car with a gun!")


# ------------------------------------------------------------------ gunfire

func _on_struck(collider: Object, at: Vector2, direction: Vector2, shooter: Node) -> void:
	if shooter != game.walker or not (collider is Car):
		return
	var c := collider as Car
	var s := street_of(c)
	var m := s.motorist_of(c) if s != null else null
	if m == null or m.gone:
		return
	var inv := c.global_transform.affine_inverse()
	_react(s, c, m, Motorist.cabin_hit(inv * at, inv.basis_xform(direction), c.vehicle.size))


## A shot of Danny's: the cars it passes close by flinch (those on its line are struck instead);
## an armed driver it passes close to turns on him.
func _on_fired(muzzle: Vector2, direction: Vector2) -> void:
	if game.districts == null:
		return
	var d := direction.normalized()
	for s in game.districts.streets():
		for c: Car in s.traffic.duplicate():
			if not c.visible or c.global_position.distance_to(muzzle) > NOTICE_RANGE:
				continue
			var t := (c.global_position - muzzle).dot(d)
			if t <= 0.0:
				continue
			var off := (muzzle + d * t).distance_to(c.global_position)
			if off < c.vehicle.size.y * 0.5 + 4.0 or off > NEAR_MISS:
				continue
			var m := s.motorist_of(c)
			if m != null and not m.gone:
				_react(s, c, m, false)
	for g in _gunmen:
		var r: Rival = g.rival
		if is_instance_valid(r) and not r.is_down() and r.near_miss(muzzle, direction):
			r.provoke()


func _react(s: StreetLife, c: Car, m: Motorist, reached: bool) -> void:
	var danny := game.player.body().global_position
	var act := m.shot(reached, danny.distance_to(c.global_position), c.speed(), not c.engine_dead, _roll())
	reactions.append(("hit:" if reached else "shot:") + act)
	if reached:
		game.police.witness_violence(c.global_position, game.walker.global_position)  # a man shot at his wheel
		if game.underworld_life != null:
			game.underworld_life.heat(1.5)
		_say(c, "hurt")
	match act:
		"flee":
			s.panic(c, "flee", 7.0, _swerve())
			if not reached:
				_cry(c)
		"freeze":
			s.panic(c, "stop", INF)
			_say(c, "freeze")
		"lose_control":
			s.panic(c, "skid", 1.2, _swerve() * 1.4)
			_wait(s, c, "abandon")
		_:
			if s.panicking(c) != "stop":
				s.panic(c, "stop", INF)
			_wait(s, c, act)
			if act == "abandon" and not reached:
				_cry(c)


func _wait(s: StreetLife, c: Car, act: String) -> void:
	for w in _waiting:
		if w.car == c:
			w.act = act
			return
	_waiting.append({"car": c, "street": s, "act": act, "t": 0.0})


func _get_out(w: Dictionary) -> void:
	var s: StreetLife = w.street
	var c: Car = w.car
	var m := s.motorist_of(c)
	if m == null or m.gone:
		return
	match String(w.act):
		"confront":
			var p := _step_out(s, c, m, "confront")
			if p != null:
				_confronting.append({"p": p, "street": s, "t": 0.0, "said": false, "car": null})
		"threaten":
			if _step_out(s, c, m, "gunman", false) != null:
				game.hud.show_notice("The driver gets out with a gun in his hand.")
		"return_fire":
			if _step_out(s, c, m, "gunman", true) != null:
				game.hud.show_notice("The driver comes out shooting!")
		_:
			_step_out(s, c, m, "flee")


## The driver gets out of `c` where there is room (beside the car, on open ground): as
## `how` - "flee" (runs), "confront" / "fight" (moved by this director for now), "gunman"
## (an armed stranger; `provoked`: shooting at once). Returns the person (a Pedestrian or
## a Rival), or null when there is no room to get out (they stay in the car).
func _step_out(s: StreetLife, c: Car, m: Motorist, how: String, provoked := false) -> Node:
	var spot: Variant = ExitFinder.find(c.global_transform, c.vehicle.size * 0.5,
		func(p: Vector2) -> bool: return game.player.spot_clear(p, c))
	if spot == null:
		return null
	var at: Vector2 = spot
	_seed += 1
	var looks: Array = LOOKS[m.temper]
	var look: String = looks[_seed % looks.size()]
	m.gone = true
	if how != "fight":
		_adopt(s, c)  # the car stands where it stopped, nobody's at the wheel
	if how == "gunman":
		var r := Rival.new()
		s.add_child(r)
		var post: Array[Vector2] = [at]
		r.setup(game.resolver, game.gun_rules, post, game.world.navigator_of(s.layout.id), game.bullets,
			game.player.body, "characters/rival", 7000 + _seed)
		r.name = "ArmedDriver%d" % _seed
		r.danny = game.walker
		_wire_gunman(r)
		if m.wounds > 0:
			r.body.condition.hurt("left_arm", 45 * m.wounds)
		if provoked:
			r.provoke()
		else:
			_say_body(r.body, "threaten")
		_gunmen.append({"rival": r, "t": 0.0})
		return r
	var p := s.add_on_foot(look, at, 900 + _seed, how != "flee")
	p.look = look
	if m.wounds > 0:
		p.body.condition.hurt("torso" if m.wounds > 1 else "left_arm", 45 * m.wounds)
	if how == "flee":
		p.brain.scare(at, game.player.body().global_position, 520.0, 8.0)
	return p


func _adopt(s: StreetLife, c: Car) -> void:
	var key := s.release(c)
	if key == "":
		return
	var owner := "a motorist"
	match c.vehicle.id:
		"taxi":
			owner = "the Yellow Line cab company"
		"bakery_van":
			owner = "a delivery firm"
	game.fleet.adopt(c, s.layout.id, key, owner)


func _wire_gunman(r: Rival) -> void:
	r.fired.connect(game.gunfire.on_fired)
	r.fired.connect(func(muzzle: Vector2, _dir: Vector2) -> void:
		game.police.hear_gunshot(muzzle, game.gun_rules.noise_radius)
		for st in game.districts.streets():
			st.hear_gunshot(muzzle)
		if game.town_voices != null:
			game.town_voices.gunfire(muzzle))
	r.provoked.connect(func() -> void: game.hud.show_notice("The driver goes for his gun!"))
	r.struck_down.connect(func() -> void: game.hud.show_notice("The driver goes down."))


# ------------------------------------------------------------------ every frame (only what is under way)

func update(delta: float) -> void:
	for w in _waiting.duplicate():
		if not is_instance_valid(w.car) or not is_instance_valid(w.street):
			_waiting.erase(w)
			continue
		w.t = float(w.t) + delta
		if (w.car as Car).speed() < STOP_SPEED or float(w.t) > STOP_WAIT:
			_waiting.erase(w)
			_get_out(w)
	for e in _confronting.duplicate():
		_confront(e, delta)
	_tidy -= delta
	if _tidy <= 0.0:
		_tidy = 1.0
		_tidy_gunmen(1.0)


func _confront(e: Dictionary, delta: float) -> void:
	var p: Pedestrian = e.p
	if not is_instance_valid(p) or p.body.down:
		_confronting.erase(e)
		return
	if e.get("fighting", false):
		return  # the dial is up
	e.t = float(e.t) + delta
	var me := p.body.global_position
	var danny := game.player.body().global_position
	if not e.said:
		e.said = true
		_say_body(p.body, "confront")
	var gun := game.armoury.shown_level() != GunSight.NONE
	if float(e.t) > CONFRONT_FOR or (not game.player.on_foot() and float(e.t) > 8.0):
		_let_go(e, false)
		return
	# a gun in Danny's hand: he says his piece from a distance and, if it stays out, thinks better of it
	e.gun_t = float(e.get("gun_t", 0.0)) + delta if gun else 0.0
	if float(e.gun_t) > GUN_STARE:
		_let_go(e, true)
		game.hud.show_notice("He looks at the gun and thinks better of it.")
		return
	if gun and me.distance_to(danny) < STAND_OFF:
		p.body.move = Vector2.ZERO
		p.body.aim_point = danny
		return
	if me.distance_to(danny) > PUNCH_RANGE:
		p.body.model.walk_speed = 95.0
		p.body.move = (danny - me).normalized()
		p.body.aim_point = danny
		return
	p.body.move = Vector2.ZERO
	p.body.aim_point = danny
	if game.player.on_foot() and not game.fights.fighting and float(e.t) > 0.6:
		e.fighting = true
		if not game.fights.start(p.body, "The driver", _fight_over.bind(e)):
			e.fighting = false


func _fight_over(won: bool, _results: Array, e: Dictionary) -> void:
	e.fighting = false
	var c: Car = e.get("car") as Car if e.get("car") != null and is_instance_valid(e.get("car")) else null
	var s: StreetLife = e.street
	var p: Pedestrian = e.p
	if c == null or not is_instance_valid(s):
		_let_go(e, won)  # he came to have it out: he goes, beaten or satisfied
		if won:
			game.hud.show_notice("He's had enough.")
		return
	if won:  # a carjacking won: he runs, and the car is there for the taking
		_adopt(s, c)
		_let_go(e, true)
		game.hud.show_notice("He's had enough. The car's there for the taking.")
		return
	_confronting.erase(e)  # lost: he gets back in and he's gone
	if is_instance_valid(p):
		s.on_foot.erase(p)
		p.queue_free()
	var m := s.motorist_of(c)
	if m != null:
		m.gone = false
		m.shaken = true
	s.panic(c, "flee", 6.0, _swerve())
	game.hud.show_notice("He climbs back in and he's gone.")


func _let_go(e: Dictionary, scared: bool) -> void:
	_confronting.erase(e)
	var p: Pedestrian = e.p
	if not is_instance_valid(p):
		return
	p.remove_meta("held")
	p.body.move = Vector2.ZERO
	if scared:
		p.brain.scare(p.body.global_position, game.player.body().global_position, 420.0, 6.0)


func _tidy_gunmen(dt: float) -> void:
	var view := game.camera.view_rect().grow(StreetLife.VIEW_MARGIN)
	for g in _gunmen.duplicate():
		var r: Rival = g.rival
		if not is_instance_valid(r):
			_gunmen.erase(g)
			continue
		if r.is_down() or r.is_hostile() or view.has_point(r.body.global_position):
			g.t = 0.0
			continue
		g.t = float(g.t) + dt
		if float(g.t) > GUNMAN_GONE:
			_gunmen.erase(g)
			r.queue_free()


## A new night: the armed drivers and the hotheads have gone home (not one in sight).
func new_night() -> void:
	_waiting.clear()
	for e in _confronting:
		if is_instance_valid(e.p):
			(e.p as Pedestrian).remove_meta("held")
	_confronting.clear()
	var view := game.camera.view_rect()
	for g in _gunmen.duplicate():
		var r: Rival = g.rival
		if is_instance_valid(r) and not view.has_point(r.body.global_position):
			_gunmen.erase(g)
			r.queue_free()


## Armed drivers about (tests).
func gunmen() -> Array[Rival]:
	var out: Array[Rival] = []
	for g in _gunmen:
		if is_instance_valid(g.rival):
			out.append(g.rival)
	return out


func confronting() -> int:
	return _confronting.size()


# ------------------------------------------------------------------ words

func _roll() -> float:
	if force_roll >= 0.0:
		var r := force_roll
		force_roll = -1.0
		return r
	return _rng.randf()


func _swerve() -> float:
	return (1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(0.5, 0.9)


func _line(kind: String) -> String:
	var l: Array = LINES[kind]
	return String(l[_rng.randi() % l.size()])


func _say(c: Car, kind: String) -> void:
	_say_body(c, kind)


func _say_body(body: Node2D, kind: String) -> void:
	if game.street_lines != null and is_instance_valid(body):
		game.street_lines.say(body, _line(kind))


## A recorded cry (the M017 townsfolk's): from the car, as its driver bolts.
func _cry(c: Car) -> void:
	if game.town_voices == null:
		return
	var r := VoiceCast.reaction("gunfire", "m" if _rng.randf() < 0.7 else "f", _rng.randf())
	game.town_voices.speak(c, VoiceCast.town_name(r[0]), TownVoices.URGENT)


## The owner of a car taken from under them, shouting after it (recorded: M017's thief lines).
func _shout_theft(c: Car) -> void:
	if game.town_voices == null:
		return
	var r := VoiceCast.reaction("theft", "m", _rng.randf())
	game.town_voices.speak(c, VoiceCast.town_name(r[0]), TownVoices.URGENT)
