class_name DayStreet
extends RefCounted
## M018 (pure): the street by day, written from each district's own routes,
## stands, delivery doors and police posts - so the layouts (and their
## fingerprints) stay as they were and the day's people walk where the
## night's do. Everything here keeps day hours on the night's clock (dawn
## 1770 .. the next evening 2610): the night's streets are as they were.
##   locals:     morning and evening commuters, shoppers, a lunchtime crowd, a
##               street sweeper, a day newsboy, loafers on the corner; at the
##               yards, the shift coming on at six and changing at two.
##   deliveries: each district's delivery door gets its morning van.
##   traffic:    a few vehicles that only run by day (a school bus at school
##               times, delivery vans, coal trucks in the yards).
##   posts:      the beat cop on point duty at the busy hours.

const COMMUTE := ["Late again. The foreman'll have my hide.", "Mornin'.", "Another day, another dollar.",
	"Heard they're laying off at the stockyards."]
const SHOPPERS := ["They've put the price of bread up again.", "Two pounds of potatoes, and he wants change!",
	"Have you seen the hats at Field's?", "I'll be late for the matinee."]
const LUNCH := ["Coffee and a sinker, that's lunch.", "Hot one today.", "The Cubs'll take it this year, you'll see."]
const NEWSBOY := ["Extra! Morning edition! Read all about it!", "Paper, mister? Two cents!", "Afternoon edition! Trouble at City Hall!"]
const SWEEPER := ["Mind your feet, mister.", "Look at this mess. Every night the same."]
const LOAFERS := ["Seen any work going?", "Nice day for it.", "Brother, can you spare a dime?"]
const SHIFT := ["Six o'clock whistle. Here we go.", "Another day on the line."]
## (a woman's own: a recorded line is only ever said by a speaker of the same sex)
const HOMEWARD := ["Home at last, and the stew not on.", "My feet! Eight hours behind the counter."]
const DELIVERY := ["Morning delivery!", "Sign here, pal."]
const POINT_DUTY := "Keep it moving. Keep it moving."

static var _cache := {}


## The day's regulars of district `l`.
static func locals(l: DistrictLayout) -> Array:
	var key := "locals/" + l.id
	if _cache.has(key):
		return _cache[key]
	var out := []
	var routes := l.walk_routes.size()
	if routes > 0:
		var r := func(k: int) -> int: return k % routes
		for k in 3:  # to work in the morning, home in the evening
			out.append({"look": ["characters/worker", "characters/clerk", "characters/worker"][k], "kind": "brisk",
				"route": r.call(k), "at": 0.2 + 0.3 * k, "hours": [1830.0 + k * 10.0, 1950.0 + k * 10.0], "lines": COMMUTE})
			out.append({"look": ["characters/clerk", "characters/worker", "characters/lady"][k], "kind": "brisk",
				"route": r.call(k + 1), "at": 0.7 - 0.2 * k, "hours": [2460.0 + k * 10.0, 2560.0 + k * 10.0],
				"lines": HOMEWARD if k == 2 else COMMUTE})
		for k in 2:  # shoppers through the working day
			out.append({"look": ["characters/lady", "characters/patron_woman"][k], "kind": "stroll", "route": r.call(k + 2),
				"at": 0.3 + 0.4 * k, "hours": [1980.0 + k * 45.0, 2400.0 + k * 30.0], "lines": SHOPPERS})
		out.append({"look": "characters/clerk", "kind": "stroll", "route": r.call(1), "at": 0.5,
			"hours": [2160.0, 2250.0], "lines": LUNCH})  # the lunch hour
		out.append({"look": "characters/patron_man", "kind": "stroll", "route": r.call(2), "at": 0.1,
			"hours": [2170.0, 2240.0], "lines": LUNCH})
		out.append({"look": "characters/worker", "kind": "brisk", "route": r.call(0), "at": 0.6,
			"hours": [1800.0, 1890.0], "lines": SWEEPER})  # the street sweeper at six
	var stand := _a_stand(l)
	if not stand.is_empty():
		out.append({"look": "characters/worker", "kind": "stand", "pos": stand.pos, "face": float(stand.face),
			"hours": [1830.0, 2550.0], "lines": NEWSBOY})
		out.append({"look": "characters/patron_man", "kind": "stand", "pos": (stand.pos as Vector2) + Vector2(26, 8),
			"face": float(stand.face) + 2.6, "hours": [2100.0, 2460.0], "lines": LOAFERS})
	if l.id == "yards" and routes > 0:
		for k in 5:  # the day shift on at six, the change at two
			out.append({"look": "characters/worker", "kind": "brisk", "route": k % routes, "at": 0.15 * k,
				"hours": [1760.0 + k * 6.0, 1830.0 + k * 6.0], "lines": SHIFT})
			out.append({"look": "characters/worker", "kind": "brisk", "route": (k + 1) % routes, "at": 0.9 - 0.15 * k,
				"hours": [2250.0 + k * 6.0, 2320.0 + k * 6.0], "lines": SHIFT})
	_cache[key] = out
	return out


## A standing regular's place to borrow (the first written; {} if none).
static func _a_stand(l: DistrictLayout) -> Dictionary:
	for s in l.locals:
		if String(s.get("kind", "")) == "stand" and s.has("pos"):
			return {"pos": s.pos, "face": s.get("face", 0.0)}
	return {}


## Each delivery door's morning van.
static func deliveries(l: DistrictLayout) -> Array:
	var out := []
	for dv in l.deliveries:
		var d2: Dictionary = dv.duplicate()
		d2.hours = [1860.0, 1950.0]  # 7 to 8:30 am
		d2.lines = DELIVERY
		d2.paint = int(dv.get("paint", 0)) + 1
		out.append(d2)
	return out


## The vehicles that run only by day: {type, paint, loop, segment, at, hours}.
static func traffic(l: DistrictLayout) -> Array:
	var out := []
	if l.drive_loops.is_empty():
		return out
	var loop := 0
	var n: int = (l.drive_loops[0] as PackedVector2Array).size()
	match l.id:
		"riverside":
			out.append({"type": "school_bus", "paint": 0, "loop": loop, "segment": 1 % n, "at": 0.3, "hours": [1890.0, 1965.0]})
			out.append({"type": "school_bus", "paint": 0, "loop": loop, "segment": 2 % n, "at": 0.6, "hours": [2340.0, 2400.0]})
			out.append({"type": "bakery_van", "paint": 0, "loop": loop, "segment": 3 % n, "at": 0.5, "hours": [1830.0, 2280.0]})
		"yards":
			out.append({"type": "dump_truck", "paint": 0, "loop": loop, "segment": 0, "at": 0.2, "hours": [1800.0, 2460.0]})
			out.append({"type": "dump_truck", "paint": 1, "loop": loop, "segment": 2 % n, "at": 0.7, "hours": [1860.0, 2400.0]})
		"market":
			out.append({"type": "bakery_van", "paint": 1, "loop": loop, "segment": 1 % n, "at": 0.4, "hours": [1800.0, 2340.0]})
			out.append({"type": "dump_truck", "paint": 0, "loop": loop, "segment": 3 % n, "at": 0.2, "hours": [1860.0, 2220.0]})
		"halloran":
			out.append({"type": "coupe", "paint": 1, "loop": loop, "segment": 1 % n, "at": 0.5, "hours": [1830.0, 2550.0]})
			out.append({"type": "bakery_van", "paint": 0, "loop": loop, "segment": 2 % n, "at": 0.3, "hours": [1860.0, 2280.0]})
		"terrace":
			out.append({"type": "sedan", "paint": 2, "loop": loop, "segment": 1 % n, "at": 0.5, "hours": [1890.0, 2520.0]})
	return out


## The beat cop's point duty at the busy hours, at the district's own posts.
static func police_posts(l: DistrictLayout) -> Array:
	var key := "posts/" + l.id
	if _cache.has(key):
		return _cache[key]
	var out := []
	for pp in l.police_posts:
		for w in [[1860.0, 1950.0], [2460.0, 2550.0]]:  # the morning and evening rush
			out.append({"pos": pp.pos, "face": pp.face, "from": w[0], "until": w[1], "line": POINT_DUTY})
	_cache[key] = out
	return out
