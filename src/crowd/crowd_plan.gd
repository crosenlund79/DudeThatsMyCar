class_name CrowdPlan
extends RefCounted
## Streets Alive (pure): how many people are out where, at what hour, and doing
## what. The crowd walks the city's own pavements - the ring of sidewalk round
## every block and the length of every alley (`lanes`, checked against the
## district's walking grid) - and how busy a stretch is comes from what is
## round it: the zone mix the soundscape already reads from each district
## (AudioZones: residential, commercial, industrial, waterfront, nightlife,
## railway) and the hour (`HOURS`: the shops busy by day, the clubs at night,
## the flats in the morning and evening, the yards at the shift changes, the
## alleys quiet until late and never busy). A lane's density says how many
## people walk or stand on each 1000 px of it; the game keeps that many round
## the camera (Crowd), never the whole city.
##
## Kinds (`kind_weights`): a walker on their own (stroll, brisk), a couple, two
## or three people standing and talking, someone waiting or leaning by a wall,
## a worker carrying something, a drunk, a customer going in at a door; in the
## rain more of them stand under cover and the rest hurry.

const KINDS := ["stroll", "brisk", "couple", "group", "wait", "lean", "carry", "drunk", "visit"]

## Busy-ness by the hour of the day (0..23), 10 = a crowded pavement.
const HOURS := {
	"residential": [1.2, 0.7, 0.4, 0.3, 0.3, 0.6, 2.0, 5.0, 5.0, 3.0, 2.5, 3.0, 3.5, 3.0, 2.5, 3.0, 4.0, 6.0, 6.0, 4.5, 3.5, 2.8, 2.0, 1.5],
	"commercial": [1.0, 0.6, 0.4, 0.3, 0.3, 0.4, 1.0, 3.0, 6.0, 8.0, 9.0, 10.0, 11.0, 10.0, 9.0, 9.0, 10.0, 11.0, 9.0, 7.0, 5.5, 4.0, 3.0, 1.8],
	"nightlife": [7.0, 5.0, 3.0, 1.5, 0.6, 0.3, 0.3, 1.0, 2.0, 2.5, 3.0, 3.5, 4.0, 3.5, 3.0, 3.5, 4.0, 5.0, 6.5, 8.5, 10.0, 11.0, 11.0, 9.0],
	"industrial": [0.8, 0.6, 0.5, 0.5, 0.5, 1.5, 6.5, 5.0, 4.0, 4.0, 4.0, 4.0, 5.0, 4.0, 6.5, 4.0, 4.0, 4.5, 3.0, 1.5, 1.0, 0.8, 1.0, 0.8],
	"waterfront": [0.6, 0.4, 0.3, 0.3, 0.3, 1.0, 3.5, 3.0, 2.5, 2.5, 2.5, 2.5, 3.0, 2.5, 3.5, 2.5, 2.5, 2.5, 2.0, 1.2, 0.8, 0.6, 0.6, 0.6],
	"railway": [0.4, 0.3, 0.2, 0.2, 0.2, 0.8, 2.5, 2.0, 1.6, 1.6, 1.6, 1.6, 2.0, 1.6, 2.5, 1.6, 1.6, 1.6, 1.2, 0.6, 0.5, 0.4, 0.4, 0.4],
}
## An alley's own life: nearly nobody by day, a few after dark, the odd one late.
const ALLEY_HOURS := [1.4, 1.4, 1.2, 0.8, 0.5, 0.3, 0.3, 0.4, 0.4, 0.4, 0.4, 0.5, 0.6, 0.5, 0.4, 0.4, 0.5, 0.6, 0.8, 1.0, 1.2, 1.4, 1.5, 1.5]
## People on 1000 px of pavement at busy-ness 10.
const PER_1000 := 5.0
## How far apart the lane points are, and how far from the curb the pavement's middle is (px).
const STEP := 24.0
const INSET := 23.0
## Where people stand against a wall: this far in from the curb.
const WALL_INSET := 33.0
## A lane shorter than this is left out.
const MIN_LANE := 140.0


## The district's lanes: [{points: PackedVector2Array, inward: PackedVector2Array
## (towards the wall at each point; ZERO in an alley), alley: bool, length,
## mid: Vector2}]. `open(p)` says whether someone can stand at p.
static func lanes(l: DistrictLayout, open: Callable) -> Array:
	var out := []
	for r in l.blocks:
		var block: Rect2 = r
		if block.size.x < 2.0 * INSET + STEP or block.size.y < 2.0 * INSET + STEP:
			continue
		var q := block.grow(-INSET)
		var ring := PackedVector2Array()
		var inward := PackedVector2Array()
		var corners := [q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]
		var ins := [Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.RIGHT]
		for k in 4:
			var a: Vector2 = corners[k]
			var b: Vector2 = corners[(k + 1) % 4]
			var n := maxi(1, int(a.distance_to(b) / STEP))
			for i in n:
				ring.append(a.lerp(b, float(i) / n))
				inward.append(ins[k])
		out.append_array(_runs(ring, inward, open, true, false))
	for a in l.alleys:
		var rect: Rect2 = a.rect
		var along_x := rect.size.x >= rect.size.y
		var from := Vector2(rect.position.x + 10.0, rect.get_center().y) if along_x else Vector2(rect.get_center().x, rect.position.y + 10.0)
		var to := Vector2(rect.end.x - 10.0, rect.get_center().y) if along_x else Vector2(rect.get_center().x, rect.end.y - 10.0)
		var n := maxi(1, int(from.distance_to(to) / STEP))
		var pts := PackedVector2Array()
		var ins := PackedVector2Array()
		for i in n + 1:
			pts.append(from.lerp(to, float(i) / n))
			ins.append(Vector2.ZERO)
		out.append_array(_runs(pts, ins, open, false, true))
	return out


## The open stretches of a line of points (a closed ring wraps round).
static func _runs(pts: PackedVector2Array, ins: PackedVector2Array, open: Callable, closed: bool, alley: bool) -> Array:
	var n := pts.size()
	var ok: Array[bool] = []
	for p in pts:
		ok.append(bool(open.call(p)))
	var start := 0
	if closed:
		start = ok.find(false)
		if start < 0:  # open all the way round: one lane, closed by its first point again
			var all_p := pts.duplicate()
			all_p.append(pts[0])
			var all_i := ins.duplicate()
			all_i.append(ins[0])
			return [_lane(all_p, all_i, alley)]
	var out := []
	var cur := PackedVector2Array()
	var cur_i := PackedVector2Array()
	for k in (n + 1 if closed else n):
		var i := (start + k) % n if closed else k
		if ok[i]:
			cur.append(pts[i])
			cur_i.append(ins[i])
		elif not cur.is_empty():
			if _length(cur) >= MIN_LANE:
				out.append(_lane(cur, cur_i, alley))
			cur = PackedVector2Array()
			cur_i = PackedVector2Array()
	if _length(cur) >= MIN_LANE:
		out.append(_lane(cur, cur_i, alley))
	return out


static func _lane(pts: PackedVector2Array, ins: PackedVector2Array, alley: bool) -> Dictionary:
	return {"points": pts, "inward": ins, "alley": alley, "length": _length(pts), "mid": pts[pts.size() / 2]}


static func _length(pts: PackedVector2Array) -> float:
	var out := 0.0
	for i in range(1, pts.size()):
		out += pts[i - 1].distance_to(pts[i])
	return out


## The hour of the day (0..23) at a minute of the game's clock.
static func hour_of(minute: float) -> int:
	return posmod(int(floor(minute / 60.0)), 24)


## How busy (0..~11) a place with zone mix `mix` is at `minute`; an alley by its own hours.
static func busy(mix: Dictionary, minute: float, alley: bool) -> float:
	var h := hour_of(minute)
	var t := fposmod(minute / 60.0, 1.0)
	if alley:
		return lerpf(float(ALLEY_HOURS[h]), float(ALLEY_HOURS[(h + 1) % 24]), t)
	var out := 0.0
	var total := 0.0
	for z in mix:
		if not HOURS.has(z):
			continue
		var w := float(mix[z])
		var curve: Array = HOURS[z]
		out += w * lerpf(float(curve[h]), float(curve[(h + 1) % 24]), t)
		total += w
	return out / maxf(total, 0.001) if total > 0.0 else 1.0


## People wanted on `length` px of a lane at busy-ness `b`; rain thins the street a little.
static func people_on(length: float, b: float, rain: float) -> float:
	return length / 1000.0 * PER_1000 * b / 10.0 * lerpf(1.0, 0.7, clampf(rain, 0.0, 1.0))


## The strongest zone of a mix ("" for none).
static func main_zone(mix: Dictionary) -> String:
	var best := ""
	var w := 0.0
	for z in mix:
		if float(mix[z]) > w:
			w = float(mix[z])
			best = String(z)
	return best


## How likely each kind is, by the lane's zone, the hour and the rain.
static func kind_weights(zone: String, minute: float, alley: bool, rain: float) -> Dictionary:
	var h := hour_of(minute)
	var night := h >= 21 or h < 5
	var rush := h in [7, 8, 17, 18]
	var w := {"stroll": 4.0, "brisk": 2.0, "couple": 1.2, "group": 1.0, "wait": 0.6, "lean": 0.5, "carry": 0.3, "drunk": 0.0, "visit": 0.8}
	match zone:
		"commercial":
			w.visit = 1.6
			w.wait = 0.9
			w.couple = 1.4
			if not night:
				w.carry = 0.6
		"nightlife":
			w.couple = 2.6
			w.group = 1.8
			w.wait = 1.2
			w.visit = 1.4
			w.brisk = 1.0
		"residential":
			w.lean = 0.9
			w.group = 1.2
			w.visit = 1.0
		"industrial", "waterfront", "railway":
			w.brisk = 3.5
			w.carry = 1.6
			w.couple = 0.2
			w.visit = 0.3
			w.group = 1.2
	if rush:
		w.brisk += 3.0
	if night:
		w.drunk = 0.6 if zone in ["nightlife", "residential", "commercial"] else 0.3
		w.carry *= 0.3
		if h >= 1 and h < 5:
			w.couple *= 0.4
			w.visit *= 0.2
			w.drunk += 0.6
	if alley:
		w = {"stroll": 1.0, "brisk": 1.5, "lean": 1.2, "drunk": 1.0 if night else 0.1, "carry": 0.8 if not night else 0.2,
			"group": 0.6 if night else 0.2, "couple": 0.0, "wait": 0.0, "visit": 0.0}
	if rain > 0.3:  # under cover by the walls, or hurrying
		w.lean = float(w.lean) + 2.0 * rain
		w.group = float(w.group) * 1.4
		w.brisk = float(w.brisk) + 2.0 * rain
		w.stroll = float(w.stroll) * 0.5
		w.couple = float(w.couple) * 0.6
	return w


static func pick(rng: RandomNumberGenerator, weights: Dictionary) -> String:
	var total := 0.0
	for k in weights:
		total += maxf(0.0, float(weights[k]))
	var x := rng.randf() * total
	for k in weights:
		x -= maxf(0.0, float(weights[k]))
		if x <= 0.0:
			return String(k)
	return "stroll"


## Who walks there: the painted look (the 3D-baked appearances follow it, Appearances.BY_LOOK).
const LOOKS := {
	"residential": ["characters/worker", "characters/lady", "characters/clerk", "characters/worker", "characters/lady", "characters/patron_man"],
	"commercial": ["characters/lady", "characters/patron_man", "characters/clerk", "characters/worker", "characters/lady", "characters/patron_woman"],
	"nightlife": ["characters/patron_man", "characters/patron_woman", "characters/lady", "characters/patron_man", "characters/patron_woman", "characters/rival"],
	"industrial": ["characters/worker", "characters/worker", "characters/worker", "characters/clerk"],
	"waterfront": ["characters/worker", "characters/worker", "characters/patron_man"],
	"railway": ["characters/worker", "characters/worker", "characters/clerk"],
	"alley": ["characters/worker", "characters/worker", "characters/rival", "characters/clerk"],
}

static func look_for(rng: RandomNumberGenerator, zone: String, alley: bool, minute: float) -> String:
	var list: Array = LOOKS.get("alley" if alley else zone, LOOKS.residential)
	var h := hour_of(minute)
	if not alley and zone in ["commercial", "residential"] and (h >= 20 or h < 4) and rng.randf() < 0.35:
		list = LOOKS.nightlife  # evening clothes out late
	return String(list[rng.randi() % list.size()])


## What people say now and then, by where they are.
const LINES := {
	"residential": ["Mrs. Kowalski's boy got took on at the plant.", "Rent's due Friday. Don't remind me.", "You hear the Doyles at it again last night?",
		"Coal man never came.", "My sister's moving to Gary. Gary!", "Who left the gate open?"],
	"commercial": ["Five cents for a cup of coffee. Five!", "They're giving away dishes at the Bijou tonight.", "I'm only looking.",
		"Marshall Field's has a sale on.", "Half the shops on this street are for rent.", "You got change for a dollar?"],
	"nightlife": ["One more place, then home. I promise.", "The band's hot tonight.", "Who's buying?", "Lend me a fin till Tuesday?",
		"Did you see who walked in with him?", "Don't look now - that's one of Rourke's boys."],
	"industrial": ["Foreman's docking an hour for that.", "Twelve hours and they call it a shift.", "Union says hold tight.",
		"Mind the wagon!", "Coal's late again."],
	"waterfront": ["River stinks tonight.", "Barge come in?", "Nothing moves on the water without somebody paid."],
	"railway": ["Six-fifteen's late.", "Watch the rails."],
	"alley": ["Keep walking, pal.", "You lost?", "This ain't your street.", "Got a match?"],
	"rain": ["Look at it come down!", "My good shoes.", "It'll ease off.", "I'm not walking in that."],
}

static func lines_for(zone: String, alley: bool, rain: float) -> Array:
	var out: Array = (LINES.get("alley" if alley else zone, LINES.residential) as Array).duplicate()
	if rain > 0.3:
		out.append_array(LINES.rain)
	return out


## Streets Alive: more of the street's traffic - cars added to each loop of
## lane points, spaced round it from the cars already written, each with the
## hours it runs ({type, paint, loop, segment, at, hours}); the district's
## character says which kind and when (the yards' trucks by day, the clubs'
## cabs and coupes at night, the market's vans and carts in the morning).
static func extra_traffic(l: DistrictLayout) -> Array:
	var out := []
	var plans := {
		"riverside": [["sedan", 0, 1890.0, 2580.0], ["coupe", 1, 2040.0, 2520.0], ["taxi", 0, 1200.0, 1620.0], ["sedan", 2, 2280.0, 2600.0],
			["bakery_van", 1, 1860.0, 2340.0]],
		"market": [["bakery_van", 2, 1830.0, 2160.0], ["bakery_van", 1, 1860.0, 2400.0], ["sedan", 1, 1950.0, 2520.0], ["taxi", 0, 1170.0, 1500.0],
			["coupe", 2, 2100.0, 2580.0]],
		"halloran": [["sedan", 0, 1890.0, 2580.0], ["coupe", 0, 1980.0, 2400.0], ["taxi", 0, 1170.0, 1560.0], ["sedan", 2, 2160.0, 2600.0]],
		"yards": [["dump_truck", 1, 1800.0, 2400.0], ["bakery_van", 1, 1830.0, 2460.0], ["sedan", 1, 2250.0, 2330.0]],
		"terrace": [["taxi", 0, 1170.0, 1680.0], ["coupe", 2, 1200.0, 1560.0], ["sedan", 1, 1950.0, 2520.0], ["taxi", 0, 2400.0, 2610.0]],
	}
	var mine: Array = plans.get(l.id, [])
	if l.drive_loops.is_empty() or mine.is_empty():
		return out
	for k in mine.size():
		var loop := k % l.drive_loops.size()
		var pts: PackedVector2Array = l.drive_loops[loop]
		var n := pts.size()
		# a segment half way round from the cars already on this loop
		var taken := []
		for t in l.traffic:
			if int(t.loop) == loop:
				taken.append(int(t.segment))
		var seg := (k * 3 + 1 + n / 2) % n
		for tries in n:
			if not taken.has(seg):
				break
			seg = (seg + 1) % n
		taken.append(seg)
		var spec: Array = mine[k]
		out.append({"type": spec[0], "paint": spec[1], "loop": loop, "segment": seg, "at": 0.45, "hours": [spec[2], spec[3]]})
	return out
