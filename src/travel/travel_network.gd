class_name TravelNetwork
extends RefCounted
## M016: getting about the city other than on foot or at the wheel, as data
## (pure). A way of travelling is a `method`: where it is taken from (its
## stops), what it costs, how long it takes; only the cab exists now - taken
## from the cab stands (DistrictLayout.taxi_stands) - but a later way (the El
## from its stations) is another method with its own stops and prices, and
## the rest stays as it is.
##
## Where to: the places Danny has found (the cab stands themselves, the
## places with their own badge - his flat, the Copper Owl, the vet's, the
## market hall... - and the job he follows). Each has an arrival point on the
## pavement outside, checked to be open ground and never inside a building:
## a private or locked door is never a destination, only the street before a
## place. The trip is priced and timed by the road distance (the straight
## line made longer for the corners).

## The cab: the flag, so much a mile (per 1000 px of road), the cabbie's
## time to pull out, and how fast it goes (px of road per game minute).
const METHODS := {
	"cab": {"name": "cab", "flag": 15, "per_1000": 5, "pickup": 2.0, "px_per_minute": 300.0},
}
## Roads are not straight lines.
const ROAD := 1.3
## Too near to bother (px).
const TOO_NEAR := 300.0

## Every place the city can be travelled to: id -> {id, label, district, pos (where it is),
## arrive (where Danny is set down), kind ("stand", "place", "home")}.
var places := {}
## The cab stands: [{id, label, district, pos, cab, rot, method}].
var stands: Array = []


func _init(layouts: Array = []) -> void:
	for l in layouts:
		add_district(l)


func add_district(l: DistrictLayout) -> void:
	for s in l.taxi_stands:
		var id := "stand/%s/%s" % [l.id, s.id]
		var away: Vector2 = ((s.pos as Vector2) - (s.cab as Vector2)).normalized()
		var arrive: Vector2 = (s.pos as Vector2) + away * 16.0
		stands.append({"id": id, "label": "Cab stand, %s" % s.name, "district": l.id, "pos": s.pos, "cab": s.cab,
			"rot": s.rot, "method": "cab"})
		_add(l, id, "Cab stand, %s" % s.name, s.pos, arrive, "stand")
	for plan in l.interiors:
		var p: InteriorPlan = plan
		if p.marker == "" or p.doors.is_empty():
			continue
		var label := "Home - your flat" if p.is_home else p.name
		_add(l, "place/" + p.id, label, p.outside_door(0, 14.0), p.outside_door(0, 34.0), "home" if p.is_home else "place")


func _add(l: DistrictLayout, id: String, label: String, pos: Vector2, arrive: Vector2, kind: String) -> void:
	if not safe(l, arrive):
		arrive = _nearest_safe(l, arrive)
		if arrive == Vector2.INF:
			return
	places[id] = {"id": id, "label": label, "district": l.id, "pos": pos, "arrive": arrive, "kind": kind}


## A place to set someone down: open ground, never inside a building.
static func safe(l: DistrictLayout, p: Vector2) -> bool:
	return l.bounds.has_point(p) and l.is_open_ground(p, 10.0) and not l.is_in_building(p, 6.0)


static func _nearest_safe(l: DistrictLayout, p: Vector2) -> Vector2:
	for r in [12.0, 24.0, 36.0, 48.0]:
		for k in 12:
			var q: Vector2 = p + Vector2.from_angle(TAU * k / 12.0) * r
			if safe(l, q):
				return q
	return Vector2.INF


## The stand within `reach` of p ({} none).
func stand_near(p: Vector2, reach: float = 34.0) -> Dictionary:
	for s in stands:
		if (s.pos as Vector2).distance_to(p) <= reach:
			return s
	return {}


## The trip from `from` to `to` by `method`: {road (px), minutes, fare (cents)}.
static func trip(from: Vector2, to: Vector2, method: String = "cab") -> Dictionary:
	var m: Dictionary = METHODS[method]
	var road := maxf(from.distance_to(to) * ROAD, 400.0)
	return {"road": road, "minutes": float(m.pickup) + road / float(m.px_per_minute),
		"fare": int(m.flag) + int(m.per_1000) * ceili(road / 1000.0)}


## Where Danny could go from `from` (the places he has found - `found` ids -
## not too near), nearest first: [{id, label, district, pos, arrive, kind, minutes, fare}].
func destinations(from: Vector2, found: Dictionary, method: String = "cab") -> Array:
	var out := []
	for id in places:
		var p: Dictionary = places[id]
		if not found.has(id) or (p.arrive as Vector2).distance_to(from) < TOO_NEAR:
			continue
		var t := trip(from, p.arrive, method)
		var d := p.duplicate()
		d["minutes"] = t.minutes
		d["fare"] = t.fare
		out.append(d)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.minutes) < float(b.minutes))
	return out


## The ids of the places within `reach` of p (found by being there).
func near(p: Vector2, reach: float) -> Array:
	var out := []
	for id in places:
		if (places[id].pos as Vector2).distance_to(p) <= reach:
			out.append(id)
	return out
