class_name AudioZones
extends RefCounted
## M016: the city's sound by place, as data (pure) - the foundation the
## soundscape's future layers hang on. Six outdoor zones and two kinds of
## room:
##   residential (tenement blocks, flats), commercial (shops, the market),
##   industrial (the yards' sheds and workshops), waterfront (the river and
##   the canal), nightlife (the clubs, the dance hall, the hotels), railway
##   (the tracks and the El); indoors, a business or a home.
## Each district has a base blend (the yards are industrial through and
## through), and its own places add to it near them with a falloff: the
## water's edges, the rails and the El, the nightlife places and hotels, the
## open shops, the workshops and sheds, the flats. At the listener the zones
## are a set of weights (0..1); a zone's level follows its weight, the hour
## (quieter after one, quieter still after three), indoors or out (a room
## keeps the street out) and the rain (which covers the rest).
##
## The sounds themselves are optional files the user may add (none ship;
## nothing is synthesised for them): a bed per zone and room kind, a few
## one-shots per zone heard now and then near the listener, and cues for
## events. The names, the triggers and the contexts are listed here and in
## docs/AUDIO_HOOKS.md (generated). The existing soundscape (the street's,
## alley's and river's beds, the rain, the clubs, the rooms) is unchanged,
## except that a supplied waterfront bed takes over from the river's bed
## where it is strong (the two never double up).

const KINDS := ["residential", "commercial", "industrial", "waterfront", "nightlife", "railway"]
const ROOMS := ["business", "apartment"]

## Each district's base blend.
const BASE := {
	"riverside": {"residential": 0.5, "commercial": 0.35, "nightlife": 0.15},
	"yards": {"industrial": 0.9, "railway": 0.3},
	"halloran": {"commercial": 0.5, "residential": 0.4},
	"market": {"commercial": 0.7, "residential": 0.25},
	"terrace": {"residential": 0.5, "nightlife": 0.25, "commercial": 0.2},
}

## The files (AssetResolver audio names, all optional) and what they are for.
const BEDS := {
	"residential": ["ambience/zone_residential", "a quiet block of flats at night: a radio through a window, a baby, a door, distant traffic (loop, 30-90 s)"],
	"commercial": ["ambience/zone_commercial", "shopfronts and the market after dark: shutters, a cart, voices at a counter (loop, 30-90 s)"],
	"industrial": ["ambience/zone_industrial", "the yards: a shed's machinery, steam, iron on iron, far off (loop, 30-90 s)"],
	"waterfront": ["ambience/zone_waterfront", "the river and the canal: water against pilings, a rope creaking, a gull (loop, 30-90 s)"],
	"nightlife": ["ambience/zone_nightlife", "outside the clubs and hotels: muffled music, a crowd, cabs pulling up (loop, 30-90 s)"],
	"railway": ["ambience/zone_railway", "by the tracks and under the El: a hum in the rails, a signal bell, far-off wheels (loop, 30-90 s)"],
}
const ROOM_BEDS := {
	"business": ["ambience/room_business", "inside an ordinary shop, lunchroom, office or workshop: a clock, a radiator, the street through the glass (loop)"],
	"apartment": ["ambience/room_apartment", "inside a tenement hall or a flat: pipes, a neighbour through the wall, a creaking stair (loop)"],
}
const EMITTERS := {
	"residential": [["zone/residential_dog", "a dog barks a street away"], ["zone/residential_window", "a window slams"],
		["zone/residential_radio", "a few bars of a dance band from an upstairs radio"]],
	"commercial": [["zone/commercial_shutter", "a shop's shutter rolled down"], ["zone/commercial_cart", "a handcart's wheels on cobbles"]],
	"industrial": [["zone/industrial_clank", "iron dropped in a shed"], ["zone/industrial_steam", "a burst of steam"],
		["zone/industrial_whistle", "a shift whistle, far off"]],
	"waterfront": [["zone/waterfront_horn", "a tug's horn on the river"], ["zone/waterfront_splash", "something heavy into the water"]],
	"nightlife": [["zone/nightlife_laugh", "a burst of laughter from a doorway"], ["zone/nightlife_taxi", "a cab's horn and a door"]],
	"railway": [["zone/railway_whistle", "a locomotive's whistle"], ["zone/railway_couplings", "boxcars bumping together"]],
}
const CUES := {
	"cab_away": ["cues/cab_away", "the cab pulls away after setting Danny down (Travel)"],
	"light_switch": ["cues/light_switch", "a light switched in an ordinary room (Buildings)"],
	"journal_follow": ["cues/journal_follow", "a pencil mark: a job followed in the Journal (Casework)"],
	"arrived": ["cues/arrived", "the followed job's door reached (RouteGuide)"],
}
## Indoors the zones' beds drop this much (dB) and go dull with the street's
## bed behind the room's walls (the Street bus's low-pass, glided at the door).
const INDOOR_DB := 12.0
## Emitters: now and then (s), this far from the listener (px).
const EMIT_EVERY := Vector2(14.0, 32.0)
const EMIT_FROM := Vector2(180.0, 520.0)


## A district's sound sources: [{kind, pos, radius, weight}] (world), from its
## layout and its buildings' records (BuildingCatalog).
static func sources(l: DistrictLayout, records: Array) -> Array:
	var out := []
	for w in l.water:
		var r: Rect2 = w
		for edge in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.position.x, r.end.y), r.end],
				[r.position, Vector2(r.position.x, r.end.y)], [Vector2(r.end.x, r.position.y), r.end]]:
			_along(out, "waterfront", edge[0], edge[1], 320.0, 1.0)
	for seg in l.rails:
		_along(out, "railway", seg[0], seg[1], 240.0, 0.8)
	for i in range(1, l.el_line.size()):
		_along(out, "railway", l.el_line[i - 1], l.el_line[i], 280.0, 1.0)
	for plan in l.interiors:
		var p: InteriorPlan = plan
		if p.id in ["copper_owl", "paradise", "golden_lantern", "belvedere"]:
			out.append({"kind": "nightlife", "pos": p.outside_door(0, 20.0), "radius": 340.0, "weight": 1.0})
	for rec in records:
		match String(rec.template):
			"hotel_lobby", "nightclub":
				out.append({"kind": "nightlife", "pos": rec.entrance, "radius": 260.0, "weight": 0.8})
			"corner_shop", "diner", "pool_hall":
				out.append({"kind": "commercial", "pos": rec.entrance, "radius": 200.0, "weight": 0.6})
			"workshop", "storage":
				out.append({"kind": "industrial", "pos": rec.entrance, "radius": 240.0, "weight": 0.7})
			"stair_hall", "flat":
				out.append({"kind": "residential", "pos": rec.entrance, "radius": 180.0, "weight": 0.5})
	return out


static func _along(out: Array, kind: String, a: Vector2, b: Vector2, radius: float, weight: float) -> void:
	var n := maxi(1, int(a.distance_to(b) / 300.0))
	for k in n + 1:
		out.append({"kind": kind, "pos": a.lerp(b, float(k) / n), "radius": radius, "weight": weight})


## The zones' weights (0..1) at p in `district` from its `srcs`.
static func mix_at(p: Vector2, district: String, srcs: Array) -> Dictionary:
	var out := {}
	for k in KINDS:
		out[k] = float((BASE.get(district, {}) as Dictionary).get(k, 0.0)) * 0.6
	for s in srcs:
		var d := p.distance_to(s.pos)
		var r := float(s.radius)
		if d >= r:
			continue
		var w := float(s.weight) * (1.0 - smoothstep(r * 0.35, r, d))
		out[s.kind] = maxf(float(out[s.kind]), w)
	return out


## The kind of an ordinary room for its bed ("" for the hand-made rooms, which have their own sound).
static func room_kind(template: String) -> String:
	match template:
		"stair_hall", "flat":
			return "apartment"
		"":
			return ""
	return "business"


## A zone bed's level (dB) for its weight, the minute of the night, indoors or out and the rain (0..1).
static func level_db(weight: float, minute: float, indoors: bool, rain: float) -> float:
	if weight <= 0.02:
		return -80.0
	var db := lerpf(-34.0, -15.0, clampf(weight, 0.0, 1.0))
	if minute >= 25 * 60:
		db -= 3.0
	if minute >= 27 * 60:
		db -= 3.0
	if indoors:
		db -= INDOOR_DB  # (and the street's low-pass: the beds play through the Street bus)
	return db - 5.0 * clampf(rain, 0.0, 1.0)


## Every optional file, for the inventory: [{name, kind ("bed", "room", "emitter", "cue"), zone, use}].
static func inventory() -> Array:
	var out := []
	for k in KINDS:
		out.append({"name": BEDS[k][0], "kind": "bed", "zone": k, "use": BEDS[k][1]})
	for k in ROOMS:
		out.append({"name": ROOM_BEDS[k][0], "kind": "room", "zone": k, "use": ROOM_BEDS[k][1]})
	for k in KINDS:
		for e in EMITTERS[k]:
			out.append({"name": e[0], "kind": "emitter", "zone": k, "use": e[1]})
	for c in CUES:
		out.append({"name": CUES[c][0], "kind": "cue", "zone": c, "use": CUES[c][1]})
	return out
