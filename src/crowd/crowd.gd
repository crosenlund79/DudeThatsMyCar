class_name Crowd
extends Node2D
## Streets Alive: a district's ordinary crowd - the people who are simply out,
## as many as the place and the hour say (CrowdPlan), kept round the camera and
## nowhere else. They are ordinary passers-by (Pedestrian: they dodge cars,
## scatter at gunfire, stare at a drawn gun, can be knocked down, are seen by
## the coppers' witness rules) but nobody remembers them: none is saved, and
## those left far behind go home. New ones come out of sight - walking in from
## beyond the edge of the view, or out of an open door - except when the view
## has jumped (a new game, a load, a taxi, a cut), when the street is filled at
## once ("already awake").
##
## Kinds (CrowdPlan.kind_weights): walkers on their own (strolling, hurrying,
## a drunk weaving), couples, two or three people standing and talking by a
## wall, someone waiting or leaning by a wall (in the rain: under cover), a
## worker carrying something between two points, a customer going in at an
## open door or coming out of one. Standing people keep clear of doors, cab
## stands, parking spaces and every place the game's jobs and talks use, and
## stand on the wall side of the pavement so the way past stays open.

## Off unless switched on (scene tests, like the street's own quiet_streets).
static var enabled := true
## The most people one district's crowd keeps out at once.
const MAX_PEOPLE := 34
## Kept within the view grown by SIM; gone (out of sight) beyond GONE.
const SIM := 300.0
const GONE := 780.0
## Never come out within this much of the view's edge (unless filling a jumped view).
const HIDE := 90.0
const SPAWN_PER_STEP := 5
## A view that moved this far between two looks has jumped.
const JUMP := 1300.0
## Standing people keep this far from the places the game uses.
const CLEAR := 46.0
## Chunks of a lane (points) for the zone mix along it.
const CHUNK := 10
## The kinds of ordinary room customers go in and out of.
const BUSINESS := ["corner_shop", "diner", "pool_hall", "hotel_lobby", "nightclub", "office", "workshop"]

var street: StreetLife
var layout: DistrictLayout
var people: Array[Pedestrian] = []
## [{lane, from, to, mid, mix, zone, alley, length}]
var chunks: Array = []
var lanes: Array = []
## Places standing people keep clear of.
var keep_clear: Array[Vector2] = []
## Open doors people go in at or come out of: [{pos: outside, door: at the door, record}].
var doors: Array = []
## () -> float: how hard it is raining (0..1).
var rain: Callable
## (rec: Dictionary, minute: float) -> bool: a door is open now.
var opens: Callable
var stats := {"spawned": 0, "released": 0, "filled": 0, "peak": 0}
var _rng := RandomNumberGenerator.new()
var _last_centre := Vector2.INF
var _serial := 0
var _resolver: AssetResolver


## `navigator`: () -> CityNavigator (null until the district's walking grid is made);
## `records`: () -> Array, the district's building records (BuildingDirectory).
## The lanes, zones and doors are worked out at the first look once both are there.
func setup(p_street: StreetLife, l: DistrictLayout, resolver: AssetResolver, navigator: Callable, records: Callable) -> void:
	name = "Crowd"
	street = p_street
	layout = l
	_resolver = resolver
	_navigator = navigator
	_records = records
	_rng.seed = hash(l.id) + 1932 * 7


var _navigator: Callable
var _records: Callable
var _laned := false


## The lanes and their chunks, once the walking grid is there (true when they are).
func _lanes() -> bool:
	if _laned:
		return true
	var nav: CityNavigator = _navigator.call() if _navigator.is_valid() else null
	if nav == null:
		return false
	var records: Array = _records.call() if _records.is_valid() else []
	_laned = true
	var l := layout
	_keep_clear(l, records)
	var zone_sources := AudioZones.sources(l, records)
	lanes = CrowdPlan.lanes(l, func(p: Vector2) -> bool: return l.play_area.has_point(p) and nav.is_open(p))
	for li in lanes.size():
		var lane: Dictionary = lanes[li]
		var pts: PackedVector2Array = lane.points
		var i := 0
		while i < pts.size() - 1:
			var j := mini(i + CHUNK, pts.size() - 1)
			var mid := pts[(i + j) / 2]
			var mix := AudioZones.mix_at(mid, l.id, zone_sources)
			var length := 0.0
			for k in range(i + 1, j + 1):
				length += pts[k - 1].distance_to(pts[k])
			chunks.append({"lane": li, "from": i, "to": j, "mid": mid, "mix": mix, "zone": CrowdPlan.main_zone(mix),
				"alley": bool(lane.alley), "length": length})
			i = j
	return true


## The places the game's own business uses: nobody stands about on them.
func _keep_clear(l: DistrictLayout, records: Array) -> void:
	for k in l.places:
		keep_clear.append(l.places[k])
	for s in l.incident_spots + l.contacts + l.errands + l.cafe + l.taxi_stands + l.bays + l.police_posts + l.locked_doors:
		if s is Dictionary and (s as Dictionary).has("pos"):
			keep_clear.append(s.pos)
	for s in l.locals:
		if s.has("pos"):
			keep_clear.append(s.pos)
	for plan in l.interiors:
		var p: InteriorPlan = plan
		for d in p.doors.size():
			keep_clear.append(p.outside_door(d, 20.0))
	for r in records:
		if r.has("entrance"):
			keep_clear.append(r.entrance)
			if String(r.get("template", "")) in BUSINESS:
				doors.append({"pos": r.entrance, "door": r.get("door_at", r.entrance), "record": r})


## How many people this district's crowd wants out round `view` at `minute`.
func wanted(view: Rect2, minute: float) -> int:
	var area := view.grow(SIM)
	var wet := float(rain.call()) if rain.is_valid() else 0.0
	var n := 0.0
	for c in chunks:
		if area.has_point(c.mid):
			n += CrowdPlan.people_on(float(c.length), CrowdPlan.busy(c.mix, minute, bool(c.alley)), wet)
	return mini(MAX_PEOPLE, roundi(n))


## Every couple of seconds (StreetLife.recount): the far ones home, new ones out.
func update(view: Rect2, minute: float, danny: Vector2) -> void:
	if not enabled or not street.enabled or not _lanes():
		if not people.is_empty():
			release_all()
		return
	var centre := view.get_center()
	var jumped := _last_centre == Vector2.INF or _last_centre.distance_to(centre) > JUMP
	_last_centre = centre
	if jumped:
		release_all()
	var far := view.grow(GONE)
	var sight := view.grow(HIDE)
	for p in people.duplicate():
		if not is_instance_valid(p):
			people.erase(p)
			continue
		var at: Vector2 = p.body.global_position
		if not sight.has_point(at) and (not far.has_point(at) or not p.active):
			release(p)
	var want := wanted(view, minute)
	var have := people.size()
	if have > want + 3:  # too many for the hour now: the out-of-sight ones go home
		for p in people.duplicate():
			if have <= want:
				break
			if is_instance_valid(p) and not sight.has_point(p.body.global_position) and p.companion == null:
				release(p)
				have -= 1
	var budget := 999 if jumped else SPAWN_PER_STEP
	var tries := 0
	while have < want and budget > 0 and tries < 40:
		tries += 1
		var made := _spawn(view, minute, jumped, danny)
		have += made
		budget -= maxi(made, 1)
	if jumped:
		stats.filled += 1
	stats.peak = maxi(int(stats.peak), people.size())


## One kind of person (or a couple, or a little group) at a place round the view; how many came out.
func _spawn(view: Rect2, minute: float, anywhere: bool, danny: Vector2) -> int:
	var area := view.grow(SIM)
	var sight := view.grow(HIDE)
	var wet := float(rain.call()) if rain.is_valid() else 0.0
	# a chunk round the view, by how busy it is
	var pool := []
	var total := 0.0
	for c in chunks:
		if area.has_point(c.mid):
			var w := CrowdPlan.people_on(float(c.length), CrowdPlan.busy(c.mix, minute, bool(c.alley)), wet)
			if w > 0.0:
				pool.append([c, w])
				total += w
	if pool.is_empty():
		return 0
	var x := _rng.randf() * total
	var chunk: Dictionary = pool[0][0]
	for e in pool:
		x -= float(e[1])
		if x <= 0.0:
			chunk = e[0]
			break
	var lane: Dictionary = lanes[int(chunk.lane)]
	var pts: PackedVector2Array = lane.points
	var i := _rng.randi_range(int(chunk.from), int(chunk.to))
	var at := pts[i]
	var kind := CrowdPlan.pick(_rng, CrowdPlan.kind_weights(String(chunk.zone), minute, bool(chunk.alley), wet))
	if kind == "visit":
		return _visit(view, minute, chunk, at)
	if (not anywhere and sight.has_point(at)) or at.distance_to(danny) < 120.0:
		return 0
	var zone := String(chunk.zone)
	var alley := bool(chunk.alley)
	var look := CrowdPlan.look_for(_rng, zone, alley, minute)
	var lines := CrowdPlan.lines_for(zone, alley, wet)
	match kind:
		"couple":
			var lead := _make(look if look != "characters/patron_woman" and look != "characters/lady" else "characters/patron_man",
				pts, at, {"kind": "stroll"}, [])
			var her := _make("characters/patron_woman" if zone == "nightlife" or CrowdPlan.hour_of(minute) >= 19 else "characters/lady",
				pts, at + Vector2(10, 6), {"kind": "stroll"}, lines)
			her.companion = lead
			lead.set_meta("pair", her)
			her.set_meta("pair", lead)
			lead.brain.dir = 1 if _rng.randf() < 0.5 else -1
			return 2
		"group", "wait", "lean":
			var inward: Vector2 = (lane.inward as PackedVector2Array)[i]
			var along := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			if along == Vector2.ZERO:
				return 0
			var spot := at + inward * (CrowdPlan.WALL_INSET - CrowdPlan.INSET) if inward != Vector2.ZERO else at + along.orthogonal() * 8.0
			if not _clear_spot(spot):
				return 0
			var out_to := -inward if inward != Vector2.ZERO else along.orthogonal()
			if kind != "group":
				var face := out_to.rotated(_rng.randf_range(-0.5, 0.5)) if kind == "wait" else along.rotated(_rng.randf_range(-0.3, 0.3)) * (1 if _rng.randf() < 0.5 else -1)
				_make(look, PackedVector2Array([spot]), spot, {"kind": "stand", "face": face.angle()}, lines)
				return 1
			var n := 2 if _rng.randf() < 0.65 else 3
			var spots := [spot - along * 11.0, spot + along * 11.0]
			if n == 3:
				spots = [spot - along * 15.0, spot + along * 15.0, spot + out_to * 15.0]
			var centre := spot + out_to * 4.0
			var made := 0
			for s in spots:
				var p: Vector2 = s
				if n == 3 and made == 2 and not _clear_spot(p):
					break
				var lk := look if made == 0 else CrowdPlan.look_for(_rng, zone, alley, minute)
				_make(lk, PackedVector2Array([p]), p, {"kind": "stand", "face": (centre - p).angle()}, lines)
				made += 1
			return made
		"carry":
			var j := clampi(i + (_rng.randi_range(3, 6) * (1 if _rng.randf() < 0.5 else -1)), 0, pts.size() - 1)
			if j == i:
				return 0
			var p := _make("characters/worker", PackedVector2Array([pts[i], pts[j]]), at, {"kind": "carry"}, [])
			p.brain.carrying = _rng.randf() < 0.5
			return 1
		_:
			var p := _make(look, pts, at, {"kind": kind}, lines if kind != "brisk" else [])
			p.brain.dir = 1 if _rng.randf() < 0.5 else -1
			p.brain.index = clampi(i + p.brain.dir, 0, pts.size() - 1)
			return 1


## A customer going in at an open door near `at`, or coming out of one; 0 when no door is open near.
func _visit(view: Rect2, minute: float, chunk: Dictionary, at: Vector2) -> int:
	var best := {}
	var best_d := 260.0
	for d in doors:
		var dd := (d.pos as Vector2).distance_to(at)
		if dd < best_d and (not opens.is_valid() or bool(opens.call(d.record, minute))):
			best = d
			best_d = dd
	if best.is_empty():
		return 0
	var door: Vector2 = best.pos
	var zone := String(chunk.zone)
	var look := CrowdPlan.look_for(_rng, zone, false, minute)
	var sight := view.grow(HIDE)
	if _rng.randf() < 0.5 and not sight.has_point(at):  # walking along to go in
		var p := _make(look, PackedVector2Array([at, door]), at, {"kind": "stroll"}, [])
		p.brain.index = 1
		p.brain.dir = 1
		p.set_meta("visit", door)
		return 1
	# out of the door (in sight or not: people do come out of doors), then off along the pavement
	var lane: Dictionary = lanes[int(chunk.lane)]
	var pts: PackedVector2Array = lane.points
	var nearest := 0
	var nd := INF
	for k in pts.size():
		var dk := pts[k].distance_to(door)
		if dk < nd:
			nd = dk
			nearest = k
	var route := PackedVector2Array([door])
	var step := 1 if _rng.randf() < 0.5 else -1
	var k2 := nearest
	while k2 >= 0 and k2 < pts.size():
		route.append(pts[k2])
		k2 += step
	if route.size() < 3:
		return 0
	var p2 := _make(look, route, door, {"kind": "stroll"}, [])
	p2.brain.index = 1
	p2.brain.dir = 1
	return 1


func _clear_spot(p: Vector2) -> bool:
	for c in keep_clear:
		if c.distance_to(p) < CLEAR:
			return false
	for o in people:
		if is_instance_valid(o) and o.brain.kind == "stand" and o.body.global_position.distance_to(p) < 14.0:
			return false
	return true


func _make(look: String, route: PackedVector2Array, at: Vector2, spec: Dictionary, lines: Array) -> Pedestrian:
	_serial += 1
	var p := Pedestrian.new()
	add_child(p)
	p.setup(_resolver, look, route, at, 9000 + _rng.randi() % 100000)
	p.name = "Crowd%d" % _serial
	var s := spec.duplicate()
	s.lines = lines
	p.configure(s, _resolver)
	if String(spec.kind) == "stand":
		p.brain.face = Vector2.from_angle(float(spec.get("face", 0.0)))
	p.set_meta("crowd", true)
	people.append(p)
	stats.spawned += 1
	return p


## One (and whoever they walk with) gone home.
func release(p: Pedestrian) -> void:
	if not is_instance_valid(p) or not people.has(p):
		return
	people.erase(p)
	stats.released += 1
	var pair: Variant = p.get_meta("pair") if p.has_meta("pair") else null
	p.set_active(false)
	p.queue_free()
	if pair != null and is_instance_valid(pair):
		release(pair)


func release_all() -> void:
	for p in people.duplicate():
		release(p)
	people.clear()


## Every tick: a customer at the door goes in.
func tick() -> void:
	for p in people:
		if p.has_meta("visit") and p.active and not p.body.down \
				and p.body.global_position.distance_to(p.get_meta("visit")) < 9.0:
			p.set_active(false)  # (gone in; released at the next look)


## A line now and then from someone standing or walking in view (with the street's regulars).
func talkers(near: Rect2) -> Array[Pedestrian]:
	var out: Array[Pedestrian] = []
	for p in people:
		if p.active and not p.body.down and not p.lines.is_empty() and near.has_point(p.body.global_position) \
				and p.brain.state != PedestrianBrain.State.FLEE:
			out.append(p)
	return out
