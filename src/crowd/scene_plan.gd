class_name ScenePlan
extends RefCounted
## Streets Alive (pure): the small scenes of a district's streets for one night -
## who is where, doing what, between which hours. Placed on the crowd's lanes
## (CrowdPlan.lanes) by what is round each stretch (its zone) and kept apart and
## clear of the places the game's own business uses; a fresh arrangement every
## night (seeded by district and night), so a corner is not always the same.
##
## Pavement scenes: a newsboy, a food cart, market stalls (Canal Market), a
## street musician, a preacher on a crate, children at play, and small
## encounters (somebody asking for a dime, a stranger asking the way, a drunk
## bothering a woman, a dropped delivery). Alley scenes: an argument by a truck,
## men moving crates, a drunk asleep against the wall, a meeting that breaks up
## when Danny comes, a watcher in a doorway, a dice game - and some alleys are
## left quiet. Critters: pigeons on the pavements by day, rats in the alleys and
## by the yards and the water after dark. A pickpocket works the busy streets.

## Kinds, with where they may be ("pave" or "alley"), the zones they like, their
## hours ([from, until) by the hour of day, wrapping past midnight) and how many a
## district may have.
const KINDS := {
	"newsboy": {"where": "pave", "zones": ["commercial", "nightlife", "railway"], "hours": [6, 20], "most": 2},
	"food_cart": {"where": "pave", "zones": ["commercial", "nightlife", "industrial", "waterfront"], "hours": [10, 24], "most": 2},
	"stall": {"where": "pave", "zones": ["commercial"], "hours": [7, 18], "most": 2, "districts": ["market"]},
	"musician": {"where": "pave", "zones": ["commercial", "nightlife"], "hours": [11, 23], "most": 1},
	"preacher": {"where": "pave", "zones": ["commercial", "residential"], "hours": [10, 20], "most": 1},
	"children": {"where": "pave", "zones": ["residential"], "hours": [8, 20], "most": 2},
	"asker": {"where": "pave", "zones": ["commercial", "residential", "nightlife"], "hours": [9, 24], "most": 1},
	"lost": {"where": "pave", "zones": ["commercial", "nightlife"], "hours": [10, 22], "most": 1},
	"pester": {"where": "pave", "zones": ["nightlife", "commercial"], "hours": [21, 2], "most": 1},
	"spill": {"where": "pave", "zones": ["commercial", "industrial", "waterfront"], "hours": [7, 17], "most": 1},
	"argument": {"where": "alley", "zones": [], "hours": [15, 23], "most": 1},
	"movers": {"where": "alley", "zones": [], "hours": [7, 17], "most": 1},
	"sleeper": {"where": "alley", "zones": [], "hours": [22, 7], "most": 1},
	"meeting": {"where": "alley", "zones": [], "hours": [21, 3], "most": 1},
	"watcher": {"where": "alley", "zones": [], "hours": [20, 4], "most": 1},
	"dice": {"where": "alley", "zones": [], "hours": [19, 2], "most": 1},
	"pigeons": {"where": "pave", "zones": ["commercial", "residential", "railway", "nightlife"], "hours": [6, 19], "most": 4},
	"rats": {"where": "any", "zones": ["industrial", "waterfront", "railway"], "hours": [20, 6], "most": 4},
}
## A share of the alleys is left quiet.
const QUIET_ALLEYS := 0.4
## Scenes keep this far apart, and this far from the game's own places.
const APART := 170.0
const CLEAR := 64.0
## Critters keep only this far apart.
const CRITTERS_APART := 110.0


## Whether `hour` (0..23.99) falls in [from, until), wrapping past midnight.
static func in_hours(hours: Array, hour: float) -> bool:
	var a := float(hours[0])
	var b := float(hours[1])
	if a <= b:
		return hour >= a and hour < b
	return hour >= a or hour < b


## The night's scenes: [{id, kind, pos, inward (towards the wall; ZERO in an alley),
## along, hours, zone, alley, lane, index}]. `chunks` and `lanes` as Crowd has them;
## `keep_clear`: the game's own places.
static func plan(district: String, lanes: Array, chunks: Array, keep_clear: Array, night: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(district) * 31 + night * 1009 + 1932
	var out := []
	var taken: Array[Vector2] = []
	# the alleys: each one quiet, or one of the alley scenes (rats besides, after dark)
	var alley_kinds := ["argument", "movers", "sleeper", "meeting", "watcher", "dice"]
	var counts := {}
	var alley_chunks := chunks.filter(func(c: Dictionary) -> bool: return bool(c.alley))
	_shuffle(alley_chunks, rng)
	for c in alley_chunks:
		if rng.randf() < QUIET_ALLEYS:
			continue
		var kind: String = alley_kinds[rng.randi() % alley_kinds.size()]
		if int(counts.get(kind, 0)) >= int(KINDS[kind].most):
			continue
		var s := _scene(kind, c, lanes, rng, keep_clear, taken, APART)
		if not s.is_empty():
			counts[kind] = int(counts.get(kind, 0)) + 1
			out.append(s)
	# the pavements: each kind a few times where its zones are
	var pave := chunks.filter(func(c: Dictionary) -> bool: return not bool(c.alley))
	for kind in ["stall", "newsboy", "food_cart", "musician", "preacher", "children", "asker", "lost", "pester", "spill"]:
		var k: Dictionary = KINDS[kind]
		if k.has("districts") and not district in (k.districts as Array):
			continue
		var fit := pave.filter(func(c: Dictionary) -> bool: return String(c.zone) in (k.zones as Array))
		_shuffle(fit, rng)
		var made := 0
		for c in fit:
			if made >= int(k.most):
				break
			var s := _scene(kind, c, lanes, rng, keep_clear, taken, APART)
			if not s.is_empty():
				out.append(s)
				made += 1
	# critters: pigeons on the pavements, rats in the alleys and by the yards and the water
	for kind in ["pigeons", "rats"]:
		var k: Dictionary = KINDS[kind]
		var fit := chunks.filter(func(c: Dictionary) -> bool:
			return (kind == "rats" and bool(c.alley)) or (not bool(c.alley) and String(c.zone) in (k.zones as Array)))
		_shuffle(fit, rng)
		var made := 0
		var mine: Array[Vector2] = []
		for c in fit:
			if made >= int(k.most):
				break
			var s := _scene(kind, c, lanes, rng, keep_clear, mine, CRITTERS_APART)
			if not s.is_empty():
				out.append(s)
				made += 1
	for i in out.size():
		out[i].id = "%s/%s%d" % [district, out[i].kind, i]
	return out


static func _scene(kind: String, c: Dictionary, lanes: Array, rng: RandomNumberGenerator, keep_clear: Array, taken: Array[Vector2],
		apart: float) -> Dictionary:
	var lane: Dictionary = lanes[int(c.lane)]
	var pts: PackedVector2Array = lane.points
	var ins: PackedVector2Array = lane.inward
	var lo := int(c.from) + 1
	var hi := int(c.to) - 1
	if hi < lo:
		return {}
	var i := rng.randi_range(lo, hi)
	var at := pts[i]
	var along := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
	if along == Vector2.ZERO:
		return {}
	for t in taken:
		if t.distance_to(at) < apart:
			return {}
	for p in keep_clear:
		if (p as Vector2).distance_to(at) < CLEAR:
			return {}
	taken.append(at)
	return {"id": "", "kind": kind, "pos": at, "inward": ins[i], "along": along, "hours": KINDS[kind].hours,
		"zone": String(c.zone), "alley": bool(c.alley), "lane": int(c.lane), "index": i}


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


# ------------------------------------------------------------------ what is said and sold

## 1932 front pages a newsboy cries (local, national and fictional; nothing a man in
## 1932 could not read).
const HEADLINES := [
	"CITY TEACHERS GO UNPAID AGAIN - BOARD BLAMES TAX STRIKE",
	"DRY AGENTS SMASH WEST SIDE BREWERY - 40 VATS EMPTIED",
	"HALSTED STREET BANK CLOSES ITS DOORS",
	"RELIEF ROLLS GROW - COUNTY ASKS STATE FOR FUNDS",
	"FAIR BOARD SAYS '33 EXPOSITION WILL OPEN ON TIME",
	"RIVER WARD GROCER BEATEN - POLICE HAVE NO LEADS",
	"WETS RALLY AT COLISEUM - 'BRING BACK BEER'",
	"STOCKYARDS CUT WAGES TEN PER CENT",
	"COLD SNAP COMING, SAYS WEATHER BUREAU",
	"ALDERMAN DENIES CONTRACT DEAL",
	"CUBS WIN IN TENTH - CROWD OF 30,000",
	"HUNGER MARCHERS AT CITY HALL",
]
## (Written as the M017 / M018 recordings are, so the newsboy and the carts are heard where a recording fits.)
const NEWSBOY_CALLS := ["Paper, mister? Two cents!", "Extra! Extra! Council fight at City Hall!", "Late edition! Read all about it!",
	"Cubs drop another one! Paper, mister?", "Getcha Trib! Getcha Daily News!"]
const CART_CALLS := ["Red hots! Get 'em hot!", "Hot chestnuts! A nickel a bag!", "Chestnuts, roasted! Warm your hands, mister!", "Hot dogs, mustard and onions!"]
const STALL_CALLS := ["Apples, three cents!", "Fresh eggs, fresh this morning!", "Last of the cabbages, cheap, cheap!"]
const PREACHER_LINES := [
	"Repent! The wages of sin is death, and Chicago pays on time!",
	"You men with your hip flasks - the Lord sees the bottom of every glass!",
	"Babylon had its gangsters too, brothers, and where is Babylon now?",
	"Ye cannot serve God and the syndicate!",
	"The banks have failed you - the Lord never closes His doors!",
]
const LISTENER_LINES := ["Amen, brother.", "Here we go again.", "He's right, you know.", "Somebody give him a nickel."]
const MUSIC_LINES := ["He plays it nice.", "That's an old one.", "Ma used to sing that."]
const CHILD_LINES := ["Tag! You're it!", "Can't catch me!", "No fair!", "Olly olly oxen free!", "My turn! My turn!"]
const ASKER_LINES := ["Brother, can you spare a dime?", "Mister - a dime for a cup of coffee?", "Spare a little something, friend?"]
const LOST_LINES := ["Pardon me - which way to the El?", "Say, is this the way to the depot?", "I'm turned around. Which way's the river?"]
const PESTER_LINES := ["Aw, c'mon, sweetheart, one little dance...", "Leave me alone!", "Whassa matter, I'm not good enough?"]
const SPILL_LINES := ["Aw, for crying out loud!", "There goes the morning's wages.", "Don't just stand there gawking!"]
const ARGUMENT_LINES := ["You call that a full load?", "I'm telling you, it was eleven crates!", "Count 'em yourself, then!",
	"You'll be hearing from the boss!", "Go ahead, tell him!"]
const MOVER_LINES := ["Mind your end.", "Up on three.", "Who packed this thing, a mule?"]
const MEETING_LINES := ["Not here.", "Later.", "Beat it, we're closed."]
const WATCHER_LINES := ["Keep walkin', pal.", "Nothin' to see.", "You lost?"]
const DICE_LINES := ["Come on, seven!", "Snake eyes - pay up.", "Baby needs new shoes!", "Shoot or pass, Mickey."]
const SLEEPER_LINES := ["Mmph...", "...not my turn...", "Five more minutes, Ma."]
const POLICE_NOD := ["Evening, officer.", "Here comes the law.", "Look sharp - flatfoot.", "Morning, officer."]
