class_name DayPlan
extends RefCounted
## M018: the moments of the city's day that are worth a word - what opened or
## shut, the shifts at the yards, the Owl opening up, the morning vans - on the
## night's clock (19:30 1170 .. the next evening 2610), and the words for the
## city's own troubles as they end. Read by CityDay for its log (what happened
## while Danny slept); the people and doors themselves follow the hour where
## they are drawn.

## The city's fixed moments: [minute, district, words].
const FIXED := [
	[1770.0, "yards", "The night shift came off at the yards."],
	[1800.0, "yards", "The six o'clock whistle blew at the yards; the day shift went on."],
	[1860.0, "riverside", "The morning vans made their rounds."],
	[1890.0, "riverside", "The school bus went down Marlowe Avenue."],
	[2160.0, "halloran", "The lunch crowd filled Halloran Square."],
	[2280.0, "yards", "The shift changed at the yards at two."],
	[2400.0, "riverside", "Augie opened up the Copper Owl."],
	[2460.0, "halloran", "The evening rush started on the square."],
]

static var _events: Array = []
static var _directory: Object = null


## The moments after `before` up to `after`: [{minute, district, text}].
static func events_between(game: Game, before: float, after: float) -> Array:
	if after <= before:
		return []
	var dir: Object = game.buildings.directory if game != null and game.buildings != null else null
	if dir != _directory or _events.is_empty():
		_directory = dir
		_events = _plan(dir as BuildingDirectory)
	var out := []
	for e in _events:
		if float(e.minute) > before and float(e.minute) <= after:
			out.append(e)
	return out


## Every moment of a day: the fixed ones and each named business opening and shutting.
static func _plan(dir: BuildingDirectory) -> Array:
	var out := []
	for f in FIXED:
		out.append({"minute": float(f[0]), "district": String(f[1]), "text": String(f[2])})
	if dir != null:
		for d in dir.by_district:
			for r in dir.by_district[d]:
				if String(r.name) == "" or not BuildingCatalog.keeps_hours(r):
					continue
				for w in [r.get("day", []), r.hours]:
					if (w as Array).is_empty():
						continue
					var o := float(w[0])
					var c := float(w[1])
					if not BuildingCatalog.opens(r, o - 1.0):  # (not the bakery's day following its night)
						out.append({"minute": o, "district": String(d), "text": "%s opened its doors." % r.name})
					if not BuildingCatalog.opens(r, c + 0.5) and c < 2610.0:
						out.append({"minute": c, "district": String(d), "text": "%s closed up." % r.name})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.minute) < float(b.minute))
	return out


## The words for one of the city's troubles that ended without Danny.
static func incident_words(inc: Dictionary) -> String:
	var place := String(inc.spot.get("place", "in the street"))
	match String(inc.kind):
		"argument":
			match String(inc.outcome):
				"blows":
					return "An argument %s came to blows." % place
				"broken_up":
					return "The beat cop broke up a row %s." % place
			return "Two men had words %s and went their ways." % place
		"stop":
			if String(inc.outcome) == "taken_in":
				return "The beat cop stopped a man %s and took him in." % place
			return "The beat cop stopped and searched a man %s." % place
		"exchange":
			return "Something changed hands %s." % place
	return ""
