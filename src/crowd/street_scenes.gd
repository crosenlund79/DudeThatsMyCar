class_name StreetScenes
extends Node2D
## Streets Alive: a district's small street scenes (ScenePlan) made near the
## camera and nowhere else - the people, their carts and crates, the pigeons and
## the rats - and what they do: a newsboy crying the headlines, a food cart, a
## musician with a few listeners, a preacher on a crate, children at play, men
## arguing by a truck or moving crates, a drunk asleep in an alley, a meeting
## that breaks up when Danny comes near, a watcher in a doorway, a dice game,
## somebody asking for a dime or the way, a drunk bothering a woman, a dropped
## delivery; pigeons that scatter, rats that run for cover. A pickpocket works
## the busy pavements by day and evening: on a stranger (a shout, a run, the
## copper's whistle), or on Danny himself - only on foot in a crowd, with a
## warning first and a chance to step away, catch him or let him go.
##
## The scene's people are ordinary passers-by (Pedestrian: they scatter at
## gunfire, get out of a car's way, can be hurt); nothing here is saved - a
## scene seen to its end stays over for the night, and what Danny buys or gives
## is his own money (Rackets.money), counted when it happens.

## Made within the view grown by SIM; put away (out of sight) beyond GONE.
const SIM := 380.0
const GONE := 820.0
const HIDE := 80.0
## E reaches a scene's person this far.
const REACH := 34.0
## Prices and gifts (cents).
const PAPER := 2
const RED_HOT := 5
const APPLES := 3
const TIP := 5
const DIME := 10
const DICE_STAKE := 10
## The pickpocket: what he takes of Danny's money (at most), and the least worth his while.
const DIP_SHARE := 0.15
const DIP_MOST := 200
const DIP_LEAST := 25
## Danny is crowded when this many people are within CROWDED_R of him.
const CROWDED := 3
const CROWDED_R := 150.0
## The warning comes this far off; the lift is made this close; it fails if Danny is
## further than LIFT_SLIP when it would be made.
const DIP_WARN := 95.0
const DIP_LIFT := 16.0
const DIP_SLIP := 34.0
## Gone with the money beyond this, out of sight.
const DIP_LOST := 600.0
## No pickpocket starts where a copper is this close.
const COPPER_NEAR := 360.0

var street: StreetLife
var crowd: Crowd
var game: Game
var layout: DistrictLayout
var scenes: Array = []
var people: Array[Pedestrian] = []
## scene id -> {scene, people: Array[Pedestrian], props: Array[Node2D], birds: Array, t: float, state}
var live := {}
## Scenes over for the night (a meeting broken up, a delivery picked up, a game played).
var over := {}
var stats := {"made": 0, "lifts": 0, "lifts_on_danny": 0}
var _night := -1
var _resolver: AssetResolver
var _rng := RandomNumberGenerator.new()
var _serial := 0
var _last_centre := Vector2.INF
var _line_t := 0.0
var _nod := {}
## People no longer in a scene (the pickpocket let go): put away once far out of sight.
var _loose: Array[Pedestrian] = []

# the pickpocket
var dip: Pedestrian = null
## "prowl", "close" (on a mark), "run", "caught"
var dip_state := ""
var dip_mark: Node2D = null
var dip_taken := 0
var dip_warned := false
var _dip_t := 0.0
var _dip_route := PackedVector2Array()
var _dip_index := 0
var _dip_cooldown := 0.0
## The night Danny last had his pocket picked here (once a night at most).
var _dipped_night := -1


func setup(p_street: StreetLife, p_crowd: Crowd, p_game: Game) -> void:
	name = "StreetScenes"
	street = p_street
	crowd = p_crowd
	game = p_game
	layout = p_street.layout
	_resolver = p_game.resolver
	_rng.seed = hash(layout.id) + 7193
	_dip_cooldown = _rng.randf_range(60.0, 140.0)


func _minute() -> float:
	return game.clock.minute if game.clock != null else 1290.0


func _rain() -> float:
	return float(crowd.rain.call()) if crowd != null and crowd.rain.is_valid() else 0.0


# ------------------------------------------------------------------ made and put away

## Every couple of seconds (StreetLife.recount).
func update(view: Rect2, minute: float) -> void:
	if not Crowd.enabled or not street.enabled or crowd == null or not crowd._lanes():
		release_all()
		return
	var night: int = game.rackets.night if game.rackets != null else 1
	if night != _night:
		release_all()
		_night = night
		over.clear()
		scenes = ScenePlan.plan(layout.id, crowd.lanes, crowd.chunks, crowd.keep_clear, night)
	var centre := view.get_center()
	var jumped := _last_centre == Vector2.INF or _last_centre.distance_to(centre) > Crowd.JUMP
	_last_centre = centre
	var hour := CrowdPlan.hour_of(minute)
	var wet := _rain()
	var area := view.grow(SIM)
	var far := view.grow(GONE)
	var sight := view.grow(HIDE)
	for s in scenes:
		var pos: Vector2 = s.pos
		var on := ScenePlan.in_hours(s.hours, hour) and not over.has(s.id) and not (wet > 0.45 and String(s.kind) in
			["musician", "preacher", "children", "stall", "pigeons", "newsboy"])
		if live.has(s.id):
			if (not on or not far.has_point(pos)) and not sight.has_point(pos):
				_release(s.id)
		elif on and area.has_point(pos) and (jumped or not sight.has_point(pos)):
			_make(s)
	for p in _loose.duplicate():
		if not is_instance_valid(p) or not far.has_point(p.body.global_position):
			_loose.erase(p)
			people.erase(p)
			if is_instance_valid(p):
				p.queue_free()
	_dip_update(view, minute)


func release_all() -> void:
	for id in live.keys():
		_release(id)
	_drop_dip()
	for p in _loose:
		people.erase(p)
		if is_instance_valid(p):
			p.queue_free()
	_loose.clear()
	_nod.clear()


func _release(id: String) -> void:
	var l: Dictionary = live.get(id, {})
	live.erase(id)
	for p in l.get("people", []):
		people.erase(p)
		if is_instance_valid(p):
			p.queue_free()
	for n in l.get("props", []):
		if is_instance_valid(n):
			n.queue_free()


func _person(look: String, at: Vector2, spec: Dictionary, lines: Array = [], appearance := "", route := PackedVector2Array()) -> Pedestrian:
	_serial += 1
	var p := Pedestrian.new()
	p.appearance = appearance
	add_child(p)
	p.setup(_resolver, look, route if route.size() > 0 else PackedVector2Array([at]), at, 7000 + _rng.randi() % 100000)
	p.name = "Scene%d" % _serial
	var s := spec.duplicate()
	s.lines = lines
	p.configure(s, _resolver)
	if String(spec.get("kind", "")) == "stand":
		p.brain.face = Vector2.from_angle(float(spec.get("face", 0.0)))
	p.set_meta("scene", true)
	people.append(p)
	return p


func _prop(kind: String, at: Vector2, rot: float, z := Layers.Z_PROP, size := Vector2.ZERO) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _resolver.get_texture(kind)
	if s.texture != null:
		var want := size if size != Vector2.ZERO else AssetCatalog.display_size(kind)
		s.scale = want / Vector2(s.texture.get_size())
	s.position = at
	s.rotation = rot
	s.z_as_relative = false
	s.z_index = z
	add_child(s)
	if z == Layers.Z_PROP:
		FigureDepth.add_object(s, kind)  # (Good Night) in front of the people behind it, like the street's own
	return s


func _stand(look: String, at: Vector2, face: Vector2, lines: Array = [], appearance := "") -> Pedestrian:
	return _person(look, at, {"kind": "stand", "face": face.angle()}, lines, appearance)


## A scene's people, props and creatures, where it stands.
func _make(s: Dictionary) -> void:
	var at: Vector2 = s.pos
	var inward: Vector2 = s.inward
	var along: Vector2 = s.along
	var out_to := -inward if inward != Vector2.ZERO else along.orthogonal()
	var wall := at + inward * (CrowdPlan.WALL_INSET - CrowdPlan.INSET) if inward != Vector2.ZERO else at + along.orthogonal() * 10.0
	var kerb := at - inward * (CrowdPlan.INSET + 14.0) if inward != Vector2.ZERO else at
	var l := {"scene": s, "people": [], "props": [], "birds": [], "t": _rng.randf_range(0.0, 3.0), "state": ""}
	var ps: Array = l.people
	var props: Array = l.props
	var minute := _minute()
	var zone := String(s.zone)
	match String(s.kind):
		"newsboy":
			ps.append(_stand("characters/worker", wall, out_to, ScenePlan.NEWSBOY_CALLS, "boy_a"))
			props.append(_prop("props/papers", wall + along * 13.0 + out_to * 2.0, 0.1))
		"food_cart":
			props.append(_prop("props/food_cart", kerb, along.angle(), Layers.Z_PROP, Vector2(38, 25)))
			props.append(_solid(kerb, along.angle(), Vector2(34, 20)))
			ps.append(_stand("characters/worker", at - inward * 4.0, out_to, ScenePlan.CART_CALLS))
			if _rng.randf() < 0.6:  # a customer at the cart
				ps.append(_stand(CrowdPlan.look_for(_rng, zone, false, minute), at + along * 22.0, -along.rotated(0.4)))
		"stall":
			# at the kerb, its counter to the pavement (the sprite's wall side towards the buildings)
			var stall_at := at - inward * (CrowdPlan.INSET + 16.0)
			props.append(_prop("props/stall_" + ("a" if _rng.randf() < 0.5 else "b"), stall_at, inward.angle() + PI * 0.5,
				Layers.Z_PROP, Vector2(62, 34)))
			props.append(_solid(stall_at, inward.angle() + PI * 0.5, Vector2(58, 28)))
			ps.append(_stand("characters/grocer", at - inward * 6.0, inward, ScenePlan.STALL_CALLS))
			for k in _rng.randi_range(1, 2):
				ps.append(_stand(CrowdPlan.look_for(_rng, "commercial", false, minute), at + inward * 8.0 + along * (k * 20.0 - 16.0), out_to))
		"musician":
			var m := _stand("characters/worker", wall, out_to, [], "worker_c")
			m.set_meta("instrument", _prop("props/accordion", Vector2.ZERO, 0.0, Layers.Z_ACTOR + 2))
			ps.append(m)
			var music := AudioStreamPlayer2D.new()
			music.name = "Accordion"
			music.stream = _resolver.get_audio("street/accordion", true)
			music.bus = Soundscape.BUS_STREET
			music.set_meta("sound", "street/accordion")
			music.max_distance = 760.0
			music.attenuation = 1.5
			music.volume_db = -9.0
			music.position = wall
			add_child(music)
			if music.stream != null:
				music.play(_rng.randf_range(0.0, 15.0))
			props.append(music)
			_audience(ps, wall, out_to, along, zone, minute, ScenePlan.MUSIC_LINES)
		"preacher":
			props.append(_prop("props/crate", wall, along.angle(), Layers.Z_PROP, Vector2(18, 18)))
			ps.append(_stand("characters/patron_man", wall, out_to, ScenePlan.PREACHER_LINES, "gent_c"))
			_audience(ps, wall, out_to, along, zone, minute, ScenePlan.LISTENER_LINES)
		"children":
			var kids := ["boy_b", "girl_a", "boy_a"]
			for k in _rng.randi_range(2, 3):
				var a := at + along * (k * 26.0 - 26.0)
				var route := PackedVector2Array([a - along * 40.0, a + along * 40.0])
				var kid := _person("characters/worker", a, {"kind": "brisk" if k < 2 else "stroll"}, ScenePlan.CHILD_LINES, kids[k], route)
				kid.brain.dir = 1 if k % 2 == 0 else -1
				ps.append(kid)
		"asker":
			var p := _stand("characters/worker", wall, out_to.rotated(0.3), [], "worker_a")
			p.set_meta("asks", ScenePlan.ASKER_LINES[_rng.randi() % ScenePlan.ASKER_LINES.size()])
			ps.append(p)
		"lost":
			var p := _stand(CrowdPlan.look_for(_rng, zone, false, minute), at, along, [], "")
			p.set_meta("asks", ScenePlan.LOST_LINES[_rng.randi() % ScenePlan.LOST_LINES.size()])
			ps.append(p)
		"pester":
			var her := _stand("characters/patron_woman", wall, out_to.rotated(-0.5), [ScenePlan.PESTER_LINES[1]])
			var him := _stand("characters/worker", wall + out_to * 18.0 + along * 6.0, inward, [ScenePlan.PESTER_LINES[0], ScenePlan.PESTER_LINES[2]])
			him.brain.kind = "stand"
			ps.append(her)
			ps.append(him)
		"spill":
			ps.append(_stand("characters/worker", at, along.rotated(0.6), ScenePlan.SPILL_LINES, "worker_b"))
			for k in 3:
				props.append(_prop("props/crate", at + along * (14.0 + k * 9.0) + out_to * _rng.randf_range(-8, 8), _rng.randf_range(-0.6, 0.6),
					Layers.Z_PROP, Vector2(16, 16)))
		"argument":
			props.append(_prop("props/crates", at + along * 46.0, along.angle(), Layers.Z_PROP, Vector2(40, 38)))
			props.append(_prop("props/barrel", at + along * 70.0, 0.0, Layers.Z_PROP, Vector2(18, 18)))
			ps.append(_stand("characters/worker", at - along * 10.0, along, ScenePlan.ARGUMENT_LINES, "worker_b"))
			ps.append(_stand("characters/worker", at + along * 10.0, -along, ScenePlan.ARGUMENT_LINES, "worker_c"))
		"movers":
			var stack := at + along * 60.0
			props.append(_prop("props/crates", stack, 0.2, Layers.Z_PROP, Vector2(36, 34)))
			for k in 2:
				var route := PackedVector2Array([stack - along * 22.0 + along.orthogonal() * (k * 10.0 - 5.0), at - along * 50.0])
				var mover := _person("characters/worker", route[0], {"kind": "carry"}, ScenePlan.MOVER_LINES, "", route)
				mover.brain.index = 1
				mover.brain.carrying = k == 0
				ps.append(mover)
		"sleeper":
			var p := _stand("characters/worker", at + along.orthogonal() * 12.0, -along.orthogonal(), [], "worker_a")
			p.body.seated = true
			p.set_meta("sleeping", true)
			ps.append(p)
			props.append(_prop("props/papers", p.position + along * 12.0, 0.6, Layers.Z_PROP, Vector2(10, 10)))
		"meeting":
			var hoods := ["hood_a", "hood_b"]
			ps.append(_stand("characters/rival", at - along * 9.0, along, [], hoods[0]))
			ps.append(_stand("characters/rival", at + along * 9.0, -along, [], hoods[1]))
			props.append(_prop("props/parcel", at + along.orthogonal() * 5.0, 0.3, Layers.Z_PROP, Vector2(12, 10)))
		"watcher":
			var p := _stand("characters/rival", at + along.orthogonal() * 12.0, -along.orthogonal(), [], "hood_b")
			ps.append(p)
		"dice":
			var c := at
			for k in 3:
				var a := TAU * k / 3.0 + 0.4
				var spot := c + Vector2.from_angle(a) * 15.0
				ps.append(_stand("characters/worker", spot, (c - spot), ScenePlan.DICE_LINES, ["worker_a", "worker_b", "worker_c"][k]))
		"pigeons":
			for k in _rng.randi_range(5, 8):
				l.birds.append(_bird("critters/pigeon", at + Vector2(_rng.randf_range(-26, 26), _rng.randf_range(-12, 12)), 3))
			for b in l.birds:
				props.append(b.node)
		"rats":
			for k in _rng.randi_range(1, 2):
				var spot := (wall if inward != Vector2.ZERO else at + along.orthogonal() * 14.0) + along * _rng.randf_range(-16, 16)
				l.birds.append(_bird("critters/rat", spot, 2))
			for b in l.birds:
				props.append(b.node)
	for p in ps:
		(p as Pedestrian).set_meta("scene_id", s.id)
	live[s.id] = l
	stats.made += 1


## Two or three people stopped to watch, in an arc in front of `at`.
func _audience(ps: Array, at: Vector2, out_to: Vector2, along: Vector2, zone: String, minute: float, lines: Array) -> void:
	var n := _rng.randi_range(1, 3)
	for k in n:
		var a := (k - (n - 1) * 0.5) * 0.6
		var spot := at + out_to.rotated(a) * 38.0
		if not _clear(spot):
			continue
		ps.append(_stand(CrowdPlan.look_for(_rng, zone, false, minute), spot, at - spot, lines))


func _clear(p: Vector2) -> bool:
	for c in crowd.keep_clear:
		if c.distance_to(p) < 30.0:
			return false
	return true


## Something solid for cars and people (a cart): a static box, put away with its scene.
func _solid(at: Vector2, rot: float, size: Vector2) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = Layers.WORLD
	b.collision_mask = 0
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	shape.shape = r
	b.add_child(shape)
	b.position = at
	b.rotation = rot
	add_child(b)
	return b


## A pigeon or a rat: {node, home, state ("idle", "off", "gone"), vel, t, frames}.
func _bird(kind: String, at: Vector2, frames: int) -> Dictionary:
	var s := Sprite2D.new()
	s.texture = _resolver.get_texture(kind)
	s.hframes = frames
	if s.texture != null:
		var want := AssetCatalog.display_size(kind)
		s.scale = want / (Vector2(s.texture.get_size()) / Vector2(frames, 1))
	s.position = at
	s.rotation = _rng.randf_range(-PI, PI)
	s.z_as_relative = false
	s.z_index = Layers.Z_PROP + 4
	add_child(s)
	return {"node": s, "home": at, "state": "idle", "vel": Vector2.ZERO, "t": _rng.randf_range(0.0, 2.0), "kind": kind}


# ------------------------------------------------------------------ every tick

func tick(dt: float, movers: Array, danny_gun: Dictionary) -> void:
	if live.is_empty() and dip == null:
		return
	var me: Vector2 = game.walker.global_position if game.walker != null else Vector2.INF
	var on_foot: bool = game.player != null and game.player.on_foot()
	var view := street.view
	for p in people:
		if is_instance_valid(p) and not p.has_meta("held"):
			p.tick(dt, movers, danny_gun)
	_line_t -= dt
	for id in live:
		var l: Dictionary = live[id]
		l.t = float(l.t) + dt
		var s: Dictionary = l.scene
		match String(s.kind):
			"pigeons", "rats":
				_critters(l, dt, me, movers)
			"musician":
				var m: Pedestrian = l.people[0]
				if is_instance_valid(m) and m.has_meta("instrument"):
					var inst: Sprite2D = m.get_meta("instrument")
					inst.visible = m.active and not m.body.down and m.brain.state != PedestrianBrain.State.FLEE
					var f := Vector2.from_angle(m.body.model.facing)
					inst.global_position = m.body.global_position + f * 7.0 + Vector2(0, -6) + Vector2(sin(float(l.t) * 3.0) * 1.2, 0)
					inst.rotation = f.angle() + PI * 0.5
					inst.scale.x = absf(inst.scale.x) * (1.0 + 0.12 * sin(float(l.t) * 2.6))
				var music: Node = _music_of(l)
				if music != null and is_instance_valid(m):
					(music as AudioStreamPlayer2D).stream_paused = m.body.down or m.brain.state == PedestrianBrain.State.FLEE
			"meeting":
				if l.state == "" and me.distance_to(s.pos) < 160.0 and on_foot:
					l.state = "broken"
					over[id] = true
					_say(l.people[0], ScenePlan.MEETING_LINES[_rng.randi() % ScenePlan.MEETING_LINES.size()])
					_walk_off(l, s)
			"watcher":
				if me.distance_to(s.pos) < 90.0 and float(l.t) > 6.0:
					l.t = 0.0
					_say(l.people[0], ScenePlan.WATCHER_LINES[_rng.randi() % ScenePlan.WATCHER_LINES.size()])
			"sleeper":
				if me.distance_to(s.pos) < 60.0 and float(l.t) > 9.0:
					l.t = 0.0
					_say(l.people[0], ScenePlan.SLEEPER_LINES[_rng.randi() % ScenePlan.SLEEPER_LINES.size()])
			"asker", "lost":
				var p: Pedestrian = l.people[0]
				if l.state == "" and is_instance_valid(p) and on_foot and me.distance_to(p.body.global_position) < 70.0 and float(l.t) > 4.0:
					l.t = 0.0
					l.state = "asked"
					p.brain.face = (me - p.body.global_position).normalized()
					_say(p, String(p.get_meta("asks")))
			"argument", "dice", "children", "pester", "newsboy", "food_cart", "stall", "preacher", "musician", "movers":
				if float(l.t) > _rng.randf_range(4.0, 8.0) and view.grow(40.0).has_point(s.pos):
					l.t = 0.0
					var who: Pedestrian = l.people[_rng.randi() % l.people.size()]
					if is_instance_valid(who) and not who.lines.is_empty():
						_say(who, String(who.lines[_rng.randi() % who.lines.size()]))
	_police_nods()
	_dip_tick(dt, me, on_foot)


func _music_of(l: Dictionary) -> Node:
	for n in l.props:
		if n is AudioStreamPlayer2D:
			return n
	return null


func _say(p: Pedestrian, text: String) -> void:
	if p != null and is_instance_valid(p) and p.active and not p.body.down and street.say.is_valid():
		street.say.call(p.body, text)


## The meeting breaks up: one each way along the alley, the parcel with them.
func _walk_off(l: Dictionary, s: Dictionary) -> void:
	var along: Vector2 = s.along
	for k in (l.people as Array).size():
		var p: Pedestrian = l.people[k]
		if not is_instance_valid(p):
			continue
		var sign := -1.0 if k == 0 else 1.0
		var at: Vector2 = p.body.global_position
		p.brain = PedestrianBrain.new(PackedVector2Array([at, at + along * sign * 420.0]), p.brain._rng.seed)
		p.brain.kind = "brisk"
		p.brain.index = 1
		p.brain.dir = 1
	for n in l.props:
		if n is Sprite2D and is_instance_valid(n):
			(n as Sprite2D).visible = false


## Pigeons pecking and scattering; rats twitching and running for cover.
func _critters(l: Dictionary, dt: float, me: Vector2, movers: Array) -> void:
	var rat := String(l.scene.kind) == "rats"
	var flee_r := 110.0 if rat else 80.0
	for b in l.birds:
		var s: Sprite2D = b.node
		if not is_instance_valid(s):
			continue
		b.t = float(b.t) + dt
		var at: Vector2 = s.position
		match String(b.state):
			"idle":
				var threat := Vector2.INF
				if me.distance_to(at) < flee_r:
					threat = me
				for m in movers:
					if (m.pos as Vector2).distance_to(at) < 70.0 and (m.vel as Vector2).length() > 40.0:
						threat = m.pos
				for p in people:
					if is_instance_valid(p) and not rat and p.active and p.brain.kind != "stand" \
							and p.body.global_position.distance_to(at) < 22.0:
						threat = p.body.global_position
				if threat != Vector2.INF:
					_scatter(b, threat, rat)
					continue
				if rat:  # a twitch now and then
					s.frame = 0
					if fmod(float(b.t), 2.3) < dt:
						s.rotation += _rng.randf_range(-0.6, 0.6)
				else:  # pecking about, a hop now and then
					s.frame = 0
					if fmod(float(b.t), 1.7) < dt:
						var hop := Vector2.from_angle(_rng.randf_range(-PI, PI)) * _rng.randf_range(2.0, 6.0)
						if (at + hop).distance_to(b.home) < 30.0:
							s.position += hop
							s.rotation = hop.angle()
			"off":
				s.position += (b.vel as Vector2) * dt
				if rat:
					s.frame = int(float(b.t) * 14.0) % 2
					s.rotation = (b.vel as Vector2).angle()
					if float(b.t) > 0.6:
						s.modulate.a = maxf(0.0, s.modulate.a - dt * 3.0)
				else:
					s.frame = 1 + int(float(b.t) * 12.0) % 2
					s.scale = s.scale * (1.0 + dt * 0.35)
					s.modulate.a = maxf(0.0, s.modulate.a - dt * 0.8)
				if s.modulate.a <= 0.0:
					b.state = "gone"
					b.t = 0.0
			"gone":
				if float(b.t) > (55.0 if rat else 35.0) and me.distance_to(b.home) > 200.0:
					b.state = "idle"
					b.t = 0.0
					s.position = b.home
					s.modulate.a = 1.0
					s.frame = 0
					var want := AssetCatalog.display_size(String(b.kind))
					s.scale = want / (Vector2(s.texture.get_size()) / Vector2(s.hframes, 1)) if s.texture != null else s.scale


func _scatter(b: Dictionary, from: Vector2, rat: bool) -> void:
	var s: Sprite2D = b.node
	var away := (s.position - from).normalized()
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	b.state = "off"
	b.t = 0.0
	if rat:
		b.vel = away.rotated(_rng.randf_range(-0.5, 0.5)) * 170.0
		if _rng.randf() < 0.5 and game.soundscape != null:
			game.soundscape.play_at("street/squeak", s.position, -14.0)
	else:
		b.vel = away.rotated(_rng.randf_range(-0.7, 0.7)) * _rng.randf_range(150.0, 230.0)
		if game.soundscape != null and fmod(float(Time.get_ticks_msec()), 1000.0) < 400.0:
			game.soundscape.play_at("street/wings", s.position, -10.0)


## Gunfire: the pigeons go, the rats run (the people scatter as everyone does).
func hear_gunshot(at: Vector2) -> void:
	for id in live:
		var l: Dictionary = live[id]
		var rat := String(l.scene.kind) == "rats"
		for b in l.birds:
			if String(b.state) == "idle" and (b.node as Sprite2D).position.distance_to(at) < 700.0:
				_scatter(b, at, rat)
		var m := _music_of(l)
		if m != null and (l.scene.pos as Vector2).distance_to(at) < 700.0:
			(m as AudioStreamPlayer2D).stop()  # the music stops dead
	if dip != null and dip_state != "run":
		_dip_run(at)


## A copper passing a knot of people gets looked at and a word.
func _police_nods() -> void:
	if game.police == null or fmod(float(Time.get_ticks_msec()) / 1000.0, 1.5) > 0.05:
		return
	for o in game.police.officers():
		if o.is_down():
			continue
		var op: Vector2 = o.body.global_position
		for p in people + crowd.people:
			if not is_instance_valid(p) or p.brain.kind != "stand" or not p.active or p.body.down:
				continue
			var at: Vector2 = p.body.global_position
			if at.distance_to(op) < 110.0 and not _nod.has(p):
				_nod[p] = true
				p.brain.face = (op - at).normalized()
				var h := CrowdPlan.hour_of(_minute())
				var line: String = ScenePlan.POLICE_NOD[3 if h >= 5 and h < 12 else _rng.randi() % 3]
				_say(p, line)
				return


# ------------------------------------------------------------------ E

## What E would do at `at` (Interactions, after the cab stand and before a door): {} when nothing.
func spot_at(at: Vector2) -> Dictionary:
	if dip != null and dip_state in ["run", "close"] and dip.active and not dip.body.down \
			and dip.body.global_position.distance_to(at) < REACH:
		return {"id": "street", "scenes": self, "what": "dip", "pos": dip.body.global_position, "prompt": "Grab the pickpocket"}
	for id in live:
		var l: Dictionary = live[id]
		var s: Dictionary = l.scene
		if (s.pos as Vector2).distance_to(at) > 120.0 or over.has(id):
			continue
		for p in l.people:
			if not is_instance_valid(p) or not p.active or p.body.down or p.brain.state == PedestrianBrain.State.FLEE:
				continue
			var near := (p.body.global_position as Vector2).distance_to(at) < REACH
			if not near:
				continue
			var prompt := _prompt_for(l, p)
			if prompt != "":
				return {"id": "street", "scenes": self, "what": id, "person": p, "pos": p.body.global_position, "prompt": prompt}
	return {}


func _prompt_for(l: Dictionary, p: Pedestrian) -> String:
	var s: Dictionary = l.scene
	var first: bool = p == l.people[0]
	match String(s.kind):
		"newsboy":
			return "Buy a paper   %s" % Rackets.dollars(PAPER)
		"food_cart":
			return ("Buy a red hot   %s" % Rackets.dollars(RED_HOT)) if first else ""
		"stall":
			return ("Buy apples   %s" % Rackets.dollars(APPLES)) if first else ""
		"musician":
			return ("Toss him a nickel") if first else ""
		"preacher":
			return "Listen a while" if first else ""
		"asker":
			return "Give him a dime" if l.state != "given" else ""
		"lost":
			return "Point the way" if l.state != "told" else ""
		"pester":
			return "Tell him to beat it" if l.state == "" else ""
		"spill":
			return "Help him pick it up" if l.state == "" else ""
		"dice":
			return ("Put a dime on the shooter") if l.state == "" else ""
	return ""


## E at a scene's spot.
func use(s: Dictionary) -> void:
	var r: Rackets = game.rackets
	var hud: Hud = game.hud
	if String(s.what) == "dip":
		_dip_caught()
		return
	if not live.has(s.what):
		return
	var l: Dictionary = live[s.what]
	var p: Pedestrian = s.person
	var kind := String(l.scene.kind)
	match kind:
		"newsboy":
			if not _pay(r, PAPER):
				return
			var h: String = ScenePlan.HEADLINES[_rng.randi() % ScenePlan.HEADLINES.size()]
			_say(p, "Thanks, mister!")
			hud.show_notice("The front page: %s" % h)
		"food_cart":
			if not _pay(r, RED_HOT):
				return
			_say(p, "Mustard's on the house.")
			hud.show_notice("A red hot in a paper twist, onions and mustard. %s." % Rackets.dollars(RED_HOT))
		"stall":
			if not _pay(r, APPLES):
				return
			_say(p, "Good ones, those.")
			hud.show_notice("Three apples in a paper bag. %s." % Rackets.dollars(APPLES))
		"musician":
			if not _pay(r, TIP):
				return
			_say(p, "God bless you, mister.")
			game.soundscape.play("slots/coin", -14.0)
		"preacher":
			_say(p, ScenePlan.PREACHER_LINES[_rng.randi() % ScenePlan.PREACHER_LINES.size()])
		"asker":
			if not _pay(r, DIME):
				return
			l.state = "given"
			_say(p, "Thank you, friend. Thank you.")
		"lost":
			l.state = "told"
			hud.show_notice("You point him the way. He tips his hat and goes.")
			_say(p, "Much obliged.")
			_leave(p, l.scene)
		"pester":
			l.state = "done"
			over[s.what] = true
			var him: Pedestrian = l.people[1]
			_say(him, "Awright, awright. No need to get sore.")
			_leave(him, l.scene)
			_say(l.people[0], "Thank you, mister.")
		"spill":
			l.state = "done"
			over[s.what] = true
			for n in l.props:
				if n is Sprite2D:
					(n as Sprite2D).visible = false
			_say(p, "Obliged, mister. Not many'd stop.")
			hud.show_notice("You help him stack the crates back up.")
		"dice":
			if r.money < DICE_STAKE:
				hud.show_notice("You haven't the dime.")
				return
			l.state = "played"
			over[s.what] = true
			var won := _rng.randf() < 0.5
			r.money += DICE_STAKE if won else -DICE_STAKE
			_say(p, "Seven! Pay the man." if won else "Craps! Tough luck, pal.")
			hud.show_notice(("Your dime rides with the shooter - and wins. +%s." if won else "Your dime rides with the shooter - and goes. -%s.") \
				% Rackets.dollars(DICE_STAKE))


func _pay(r: Rackets, cents: int) -> bool:
	if r.money < cents:
		game.hud.show_notice("Not enough in your pocket.")
		return false
	r.money -= cents
	return true


## Off along the pavement and gone.
func _leave(p: Pedestrian, s: Dictionary) -> void:
	var at: Vector2 = p.body.global_position
	var along: Vector2 = s.along
	p.brain = PedestrianBrain.new(PackedVector2Array([at, at + along * 500.0]), p.brain._rng.seed)
	p.brain.kind = "stroll"
	p.brain.index = 1
	p.brain.dir = 1


# ------------------------------------------------------------------ the pickpocket

func _danny_crowded(me: Vector2) -> bool:
	var n := 0
	for p in street.everyone():
		if p != dip and p.active and not p.body.down and p.body.global_position.distance_to(me) < CROWDED_R:
			n += 1
	return n >= CROWDED


func _copper_near(at: Vector2) -> bool:
	if game.police == null:
		return false
	for o in game.police.officers():
		if not o.is_down() and o.body.global_position.distance_to(at) < COPPER_NEAR:
			return true
	return false


## Every couple of seconds: one comes out on a busy pavement near the view, out of sight.
func _dip_update(view: Rect2, minute: float) -> void:
	if dip != null:
		if not is_instance_valid(dip):
			_drop_dip()
		elif dip_state == "run" and dip.body.global_position.distance_to(game.walker.global_position) > DIP_LOST \
				and not view.grow(HIDE).has_point(dip.body.global_position):
			if dip_mark == game.walker and dip_taken > 0:
				game.hud.show_notice("The dip's gone, and your %s with him." % Rackets.dollars(dip_taken))
			_drop_dip()
		elif dip_state in ["prowl", "close", "down"] and not view.grow(GONE).has_point(dip.body.global_position):
			_drop_dip()
		return
	_dip_cooldown -= StreetLife.RECOUNT
	if _dip_cooldown > 0.0:
		return
	var h := CrowdPlan.hour_of(minute)
	if h < 10 or h >= 23 or _rain() > 0.45:
		return
	var sight := view.grow(HIDE)
	var area := view.grow(SIM)
	var best := {}
	var tries := 0
	while tries < 12:
		tries += 1
		if crowd.chunks.is_empty():
			return
		var c: Dictionary = crowd.chunks[_rng.randi() % crowd.chunks.size()]
		if bool(c.alley) or not String(c.zone) in ["commercial", "nightlife"] or not area.has_point(c.mid) or sight.has_point(c.mid):
			continue
		if CrowdPlan.busy(c.mix, minute, false) < 5.0:
			continue
		best = c
		break
	if best.is_empty():
		return
	_dip_cooldown = _rng.randf_range(90.0, 200.0)
	var lane: Dictionary = crowd.lanes[int(best.lane)]
	_dip_route = lane.points
	_dip_index = clampi(int(best.from), 0, _dip_route.size() - 1)
	dip = _person("characters/worker", _dip_route[_dip_index], {"kind": "stroll"}, [], "worker_a")
	dip.set_meta("held", true)  # steered here, not by his brain
	dip.set_meta("dip", true)
	dip_state = "prowl"
	dip_mark = null
	dip_taken = 0
	dip_warned = false
	_dip_t = 0.0


func _drop_dip() -> void:
	if dip != null:
		people.erase(dip)
		if is_instance_valid(dip):
			dip.queue_free()
	dip = null
	dip_state = ""
	dip_mark = null
	dip_taken = 0


func _go(p: Pedestrian, to: Vector2, speed: float) -> void:
	var at := p.body.global_position
	p.body.model.walk_speed = speed
	p.body.move = (to - at).normalized() if at.distance_to(to) > 2.0 else Vector2.ZERO
	p.body.aim_point = to


func _dip_tick(dt: float, me: Vector2, on_foot: bool) -> void:
	if dip == null or not is_instance_valid(dip):
		return
	if dip.body.down or not dip.active:
		if dip_state == "run" and dip_mark == game.walker and dip_taken > 0 and dip.body.down:
			_money_back()
		dip_state = "down"
		return
	_dip_t += dt
	var at := dip.body.global_position
	match dip_state:
		"prowl":
			# along the pavement, eyes open; a mark: Danny (crowded, on foot, worth it) or someone standing about
			var target := _dip_route[_dip_index]
			if at.distance_to(target) < 6.0:
				_dip_index = (_dip_index + 1) % _dip_route.size()
			_go(dip, target, PedestrianBrain.STROLL)
			if _dip_t < 2.0:
				return
			_dip_t = 0.0
			if _copper_near(at):
				return
			var danny_ok: bool = on_foot and game.interiors.current == null and game.dialogue.talking == "" \
				and game.rackets.money >= DIP_LEAST and _dipped_night != _night and me.distance_to(at) < 300.0 \
				and int((street.gun_shown.call() if street.gun_shown.is_valid() else {}).get("level", 0)) == 0 and _danny_crowded(me)
			if danny_ok and _rng.randf() < 0.7:
				dip_mark = game.walker
				dip_state = "close"
				return
			for p in people + crowd.people:
				if is_instance_valid(p) and p != dip and p.brain.kind == "stand" and p.active and not p.body.down \
						and p.body.global_position.distance_to(at) < 260.0 and _rng.randf() < 0.35:
					dip_mark = p.body
					dip_state = "close"
					return
		"close":
			if dip_mark == null or not is_instance_valid(dip_mark):
				dip_state = "prowl"
				return
			var mp := dip_mark.global_position
			var d := at.distance_to(mp)
			if dip_mark == game.walker:
				if not on_foot or game.interiors.current != null:
					dip_state = "prowl"
					return
				if not dip_warned and d < DIP_WARN:
					dip_warned = true  # the warning: a man crowding him, a word, a hand near his coat
					_say(dip, "'Scuse me, mister - pardon me...")
					game.hud.show_notice("A fellow in a cap is crowding you, close - mind your pockets.")
				if d < DIP_LIFT:
					_dip_lift()
					return
				if dip_warned and d > DIP_SLIP and _dip_t > 2.5:
					dip_state = "prowl"  # Danny stepped away: no chance, try elsewhere
					_dip_t = 0.0
					dip_mark = null
					return
				_go(dip, mp, PedestrianBrain.STROLL * 1.15)
			else:
				if d < DIP_LIFT:
					_dip_lift()
					return
				_go(dip, mp, PedestrianBrain.STROLL)
			if _dip_t > 14.0:
				dip_state = "prowl"
				dip_mark = null
		"run":
			var target := _dip_route[_dip_index]
			if at.distance_to(target) < 10.0:
				_dip_index = (_dip_index + _dip_dir) % _dip_route.size()
				if _dip_index < 0:
					_dip_index += _dip_route.size()
			_go(dip, target, PedestrianBrain.RUN * 1.25)
		"caught", "down":
			dip.body.move = Vector2.ZERO


var _dip_dir := 1


func _dip_lift() -> void:
	stats.lifts += 1
	if dip_mark == game.walker:
		var r: Rackets = game.rackets
		dip_taken = clampi(int(r.money * DIP_SHARE), mini(10, r.money), DIP_MOST)
		r.money -= dip_taken
		_dipped_night = _night
		stats.lifts_on_danny += 1
		game.hud.show_notice("Your pocket's lighter - %s gone! The dip in the cap is off and running." % Rackets.dollars(dip_taken))
	else:
		var victim := dip_mark
		for p in people + crowd.people:
			if is_instance_valid(p) and p.body == victim and _rng.randf() < 0.6:
				_say(p, "Thief! Stop that man!")
				street.scare(victim.global_position, 140.0)
	_dip_run(dip_mark.global_position if dip_mark != null else dip.body.global_position)


func _dip_run(from: Vector2) -> void:
	dip_state = "run"
	_dip_t = 0.0
	# round the block, away from where it happened
	var at := dip.body.global_position
	var nearest := 0
	var nd := INF
	for k in _dip_route.size():
		var dk := _dip_route[k].distance_to(at)
		if dk < nd:
			nd = dk
			nearest = k
	_dip_index = nearest
	var ahead := _dip_route[(nearest + 1) % _dip_route.size()]
	_dip_dir = 1 if (ahead - at).dot(at - from) >= 0.0 else -1
	if game.police != null:
		for o in game.police.officers():
			if not o.is_down() and o.body.global_position.distance_to(at) < 520.0:
				if street.say.is_valid():
					street.say.call(o.body, "Stop! Stop, thief!")
				break


## Danny's hand on his collar: the money back (his own), the dip let go with a flea in his ear.
func _dip_caught() -> void:
	if dip == null:
		return
	if dip_state == "close" and dip_mark == game.walker:
		_say(dip, "Hey, I didn't do nothin'!")
		game.hud.show_notice("You catch his wrist before it reaches your coat. He wriggles free and makes himself scarce.")
	elif dip_mark == game.walker and dip_taken > 0:
		_money_back()
		_say(dip, "Awright! Awright! Here - take it!")
	else:
		_say(dip, "It ain't yours, mister - lemme go!")
		game.hud.show_notice("You shake him till the wallet drops. Its owner snatches it up.")
	dip_state = "caught"
	dip.set_meta("held", false)
	dip.brain = PedestrianBrain.new(PackedVector2Array([dip.body.global_position, dip.body.global_position + Vector2.from_angle(_rng.randf() * TAU) * 400.0]), 99)
	dip.brain.kind = "brisk"
	dip.brain.index = 1
	dip.remove_meta("dip")
	_dipped_night = _night
	_loose.append(dip)
	dip = null
	dip_mark = null
	dip_taken = 0


func _money_back() -> void:
	if dip_taken > 0:
		game.rackets.money += dip_taken
		game.hud.show_notice("Your %s back in your pocket." % Rackets.dollars(dip_taken))
		dip_taken = 0
