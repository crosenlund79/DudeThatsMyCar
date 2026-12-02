class_name BuildingCatalog
extends RefCounted
## M016: every building's identity, independent of how its inside looks
## (pure, deterministic, made from a district's layout): a stable id
## ("<district>/<index>"), its address and name, what kind of place it is and
## what it is for, its street door (side, position, the point outside it),
## the interior template its room is made from, who is in it, whether its door
## opens (a business or a public hall), opens on a place where Danny is not
## welcome (restricted: a warehouse with its night watchman) or stays shut (a
## private residence, a business closed for the night), its opening hours,
## and what the game's business has to do with it. The handcrafted rooms (the
## Copper Owl, the Paradise, ...) keep their own plans and are not listed;
## neither are the embankments, bridges, towers and gated houses.
##
## A record:
##   {id, district, index, name, label, address, kind, purpose, template,
##    access ("open" | "restricted" | "locked"), hours ([] or [open, close] on
##    the night clock), closed_text, side, door_at, door_width, door (centre on
##    the wall), entrance (outside it), rect, room, seed, occupants: [{role,
##    name, look}], associations: [String]}

const WALL := InteriorPlan.WALL
## The point outside a door, and how far a door keeps from lamps, props and other doors.
const ENTRANCE := 24.0
const CLEAR_LAMP := 44.0
const CLEAR_PROP := 52.0
const CLEAR_DOOR := 64.0

## Each template's room: [depth into the building, widest, narrowest, shallowest].
const TEMPLATE_SIZE := {
	"stair_hall": [130.0, 260.0, 110.0, 90.0], "flat": [170.0, 300.0, 140.0, 110.0],
	"corner_shop": [170.0, 360.0, 140.0, 110.0], "diner": [190.0, 400.0, 170.0, 120.0],
	"hotel_lobby": [200.0, 440.0, 180.0, 115.0], "rooming_house": [180.0, 340.0, 160.0, 120.0],
	"office": [160.0, 320.0, 140.0, 110.0], "storage": [220.0, 460.0, 160.0, 110.0],
	"workshop": [220.0, 460.0, 170.0, 115.0], "pool_hall": [200.0, 420.0, 190.0, 120.0],
	"nightclub": [230.0, 460.0, 220.0, 150.0], "chapel": [260.0, 400.0, 180.0, 160.0],
}
const TEMPLATES := ["stair_hall", "flat", "corner_shop", "diner", "hotel_lobby", "rooming_house", "office", "storage",
	"workshop", "pool_hall", "nightclub", "chapel"]

## The night clock's minutes (7:30 pm is 1170, midnight 1440, 3 am 1620).
const ALL_NIGHT := []

## Named buildings: name -> [kind, template, access, hours, purpose, closed text].
const NAMED := {
	"Hotel Marlowe": ["hotel", "hotel_lobby", "open", [], "A narrow six-storey hotel, the night clerk at the desk.", ""],
	"Doyle's Garage": ["garage", "workshop", "restricted", [], "Doyle's repair shop; a mechanic works late on a customer's Hudson.", ""],
	"The Morgue": ["morgue", "", "locked", [], "The county morgue.", "The morgue's night door. Nobody comes in here who can walk out again on his own, the joke goes. It's locked."],
	"Lakeshore Cold Storage": ["cold storage", "storage", "restricted", [], "A cold-storage warehouse; ice and sides of beef.", ""],
	"Great Lakes Tanning Co.": ["tannery", "workshop", "restricted", [], "The tannery's finishing floor; the night shift.", ""],
	"Dutch's Night Lunch": ["lunch counter", "", "locked", [], "Dutch's night lunch.", "Dutch serves from his counter on the street; the door behind him only goes to his kitchen."],
	"Brennan Coal & Ice": ["coal yard", "office", "restricted", [], "Brennan's yard office: the scale book and the stove.", ""],
	"Rosie's Café": ["café", "", "locked", [], "Rosie's Café.", "Closed. The chairs are up on the tables and the coffee urn is cold."],
	"Halloran Drugs": ["drugstore", "corner_shop", "open", [], "An all-night drugstore: the soda counter, the prescription window.", ""],
	"The Bijou": ["picture house", "", "locked", [], "The Bijou picture house.", "The last show let out an hour ago. The doors are chained."],
	"Kowalski Bakery": ["bakery", "corner_shop", "open", [1620.0, 1800.0], "Kowalski's bakery; the ovens are lit at three.", "The bakery's dark. The bakers come in at three."],
	"St. Brendan's Church": ["church", "chapel", "open", [], "St. Brendan's, the parish church; open all night for whoever needs it.", ""],
	"Rubin's Delicatessen": ["delicatessen", "corner_shop", "open", [1170.0, 1500.0], "Rubin's delicatessen, open late for the El crowd.", "Rubin's has put the shutters up for the night."],
	"Novotny Hardware": ["hardware store", "", "locked", [], "Novotny's hardware store.", "Closed. A hand-lettered card: OPEN 7 A.M. - J. NOVOTNY."],
	"Sokol Hall": ["gymnastic society", "pool_hall", "open", [1170.0, 1560.0], "The Sokol society's hall; the members play cards and billiards late.", "The Sokol hall is dark. The members have gone home."],
	"Dvorak's Bakery": ["bakery", "corner_shop", "open", [1620.0, 1800.0], "Dvorak's bakery; the ovens are lit at three.", "The bakery's dark. The bakers come in at three."],
	"Hotel Bohemia": ["hotel", "hotel_lobby", "open", [], "A cheap hotel over the market, rooms by the night or the week.", ""],
	"Market Street Garage": ["garage", "workshop", "restricted", [], "A garage under the El; trucks for the market.", ""],
	"Canal Street Baths": ["bathhouse", "hotel_lobby", "open", [], "The Canal Street baths, open all night for the late shifts.", ""],
	"Hradek Cooperage": ["cooperage", "workshop", "restricted", [], "Hradek's cooperage: barrels for the breweries, before Prohibition and since.", ""],
	"St. Casimir's Church": ["church", "chapel", "open", [], "St. Casimir's, the Polish parish; open all night.", ""],
	"The Oak Park Arms": ["apartment house", "hotel_lobby", "restricted", [], "A good apartment house with a doorman.", ""],
	"The Drake Arms": ["apartment house", "hotel_lobby", "restricted", [], "A good apartment house with a doorman.", ""],
	"Riverside Towers": ["apartment tower", "hotel_lobby", "restricted", [], "A new apartment tower; the lobby has a night man.", ""],
	"Wharf Street Apartments": ["apartment house", "hotel_lobby", "restricted", [], "An apartment house by the river.", ""],
	"Terrace Public Library": ["library", "", "locked", [], "The public library.", "The library is closed. Hours 9 to 9, the brass plate says."],
	"The Calumet Club": ["gentlemen's club", "", "locked", [], "The Calumet Club.", "Members only. Nobody answers the bell for a man who isn't one."],
	"The Silver Slipper": ["night club", "nightclub", "open", [1170.0, 1620.0], "The Silver Slipper, a supper club for the Terrace crowd.", "The Silver Slipper has closed for the night."],
	"Chez Antoine": ["restaurant", "diner", "open", [1170.0, 1500.0], "Chez Antoine: French cooking, Chicago prices.", "Chez Antoine has closed. Through the glass, a waiter stacks chairs."],
	"Terrace Motor Livery": ["motor livery", "workshop", "restricted", [], "A livery garage for the Terrace's limousines.", ""],
	"Lakeside Florist": ["florist", "", "locked", [], "A florist's shop.", "Closed. Lilies in the dark window."],
	"The Old Water Tower": ["water tower", "", "locked", [], "The old water tower.", "The tower's iron door is chained shut."],
}
## M018: the day's hours (on the night's clock: 6 am is 1800, noon 2160, the next
## 7:30 pm 2610), beside the night's: name -> [open, close] or [open, close,
## template, access] for a place that only opens by day (the hardware store).
const DAY_NAMED := {
	"Kowalski Bakery": [1800.0, 2280.0],
	"Dvorak's Bakery": [1800.0, 2280.0],
	"Rubin's Delicatessen": [1980.0, 2610.0],
	"Novotny Hardware": [1860.0, 2490.0, "corner_shop", "open"],
	"Lakeside Florist": [1980.0, 2460.0, "corner_shop", "open"],
	"Sokol Hall": [2400.0, 2610.0],
	"Chez Antoine": [2160.0, 2310.0],
}
## M018: the small shops' day, by kind ([] keeps its night hours alone).
const DAY_SHOPS := {
	"cigar store": [1860.0, 2610.0], "tailor": [1980.0, 2460.0], "laundry": [1860.0, 2520.0],
	"shoe repair": [1920.0, 2460.0], "candy store": [2040.0, 2610.0], "dry goods": [1980.0, 2460.0],
	"delicatessen": [1980.0, 2580.0], "billiard parlor": [2160.0, 2610.0],
}

## Never doors of their own: scenery, towers, gated houses.
const SKIP := ["Railroad embankment", "Marlowe Avenue Bridge", "Bridge tender", "Tannery stack", "St. Brendan's tower",
	"St. Casimir's tower", "Mayor Dunleavy's Residence", "Ashford House", "Whitcombe House", "Van Doren House"]
const SKIP_FACADES := ["steel", "stone", "stack", "market", "lantern"]
const RESIDENTIAL := ["brick_red", "brick_brown", "greystone", "tenement"]

## The small shops an awning means, by chance: [kind, purpose, hours, closed text].
const SHOPS := [
	["cigar store", "A cigar store: cigars, newspapers and a telephone, open late.", [1170.0, 1560.0], "The cigar store's shut. A newspaper is wedged in the door."],
	["tailor", "A tailor's: suits pressed while you wait, alterations.", [1170.0, 1320.0], "The tailor's closed. A dummy in a pinstripe watches from the window."],
	["laundry", "A hand laundry; the irons are going late.", [1170.0, 1440.0], "The laundry's closed. Shirts in brown paper wait on the shelves."],
	["shoe repair", "A shoe-repair shop.", [1170.0, 1290.0], "The cobbler's closed for the night."],
	["candy store", "A candy and soda store.", [1170.0, 1380.0], "The candy store's shut."],
	["dry goods", "A dry-goods store: thread, buttons, cloth by the yard.", [1170.0, 1260.0], "Closed. CASH ONLY, a card in the window says."],
	["delicatessen", "A small delicatessen.", [1170.0, 1440.0], "The delicatessen's closed for the night."],
	["lunchroom", "A lunchroom: coffee, pie and chili all night.", [], ""],
	["billiard parlor", "A billiard parlor.", [1170.0, 1560.0], "The billiard parlor's closed."],
]

## Names for the people in ordinary rooms (fictional).
const FIRST := ["Stan", "Joe", "Frank", "Walter", "Eddie", "Mike", "Tony", "Leo", "Harry", "Pete", "Casimir", "Vince",
	"Sam", "Otto", "Louis", "Ray"]
const FIRST_F := ["Mary", "Helen", "Rose", "Anna", "Dorothy", "Agnes", "Irene", "Sophie", "Ruth", "Lena", "Josephine", "Kitty"]
const LAST := ["Kowalczyk", "O'Dea", "Brandt", "Szabo", "Morelli", "Novak", "Fitzgerald", "Wisniewski", "Greenberg",
	"Lindgren", "Costello", "Hruska", "Daley", "Petrakis", "Schultz", "Moran", "Russo", "Dombrowski", "Quinn", "Kaplan"]
const LOOKS_M := ["characters/patron_man", "characters/worker", "characters/clerk", "characters/grocer", "characters/foreman"]
const LOOKS_F := ["characters/lady", "characters/patron_woman"]

## Who keeps each kind of room: [role, look, female?] (null look: by chance).
const KEEPERS := {
	"stair_hall": ["tenant", "", false], "flat": ["resident", "", false], "corner_shop": ["shopkeeper", "characters/grocer", false],
	"diner": ["counterman", "characters/bartender", false], "hotel_lobby": ["night clerk", "characters/clerk", false],
	"rooming_house": ["landlady", "characters/lady", true], "office": ["clerk", "characters/clerk", false],
	"storage": ["night watchman", "characters/worker", false], "workshop": ["mechanic", "characters/worker", false],
	"pool_hall": ["proprietor", "characters/bartender", false], "nightclub": ["bartender", "characters/bartender", false],
	"chapel": ["sexton", "characters/patron_man", false],
}


## Every building's record in district `d` (placed in the world), in the layout's order.
static func for_district(d: DistrictLayout) -> Array:
	var out := []
	var with_room := {}
	var doors: Array[Vector2] = []
	for plan in d.interiors:
		var p: InteriorPlan = plan
		with_room[p.building] = true
		for i in p.doors.size():
			doors.append(p.outside_door(i, 10.0))
	for l in d.locked_doors:
		doors.append(l.pos)
	for i in d.buildings.size():
		if with_room.has(i):
			continue
		var rec := _record(d, i, doors)
		if rec.is_empty():
			continue
		doors.append(rec.entrance)
		out.append(rec)
	return out


static func _record(d: DistrictLayout, i: int, doors: Array[Vector2]) -> Dictionary:
	var b: Dictionary = d.buildings[i]
	var name: String = b.name
	var opts: Dictionary = b.opts
	if name in SKIP or opts.get("bare", false) or (b.front as Vector2) == Vector2.ZERO:
		return {}
	if name == "" and (b.facade in SKIP_FACADES):
		return {}
	var rect: Rect2 = b.rect
	for l in d.locked_doors:  # a gate or a door the district already locks has its own words
		if rect.grow(40.0).has_point(l.pos):
			return {}
	var id := "%s/%d" % [d.id, i]
	var seed := _hash(id)
	var kind := ""
	var template := ""
	var access := "open"
	var hours: Array = []
	var purpose := ""
	var closed := ""
	if NAMED.has(name):
		var n: Array = NAMED[name]
		kind = n[0]
		template = n[1]
		access = n[2]
		hours = n[3]
		purpose = n[4]
		closed = n[5]
	elif name != "":
		return {}  # a named place nobody has written up yet stays a facade
	else:
		var r := _classify(b, seed)
		if r.is_empty():
			return {}
		kind = r[0]
		template = r[1]
		access = r[2]
		hours = r[3]
		purpose = r[4]
		closed = r[5]
	var day: Array = []  # M018: the day's hours beside the night's
	var day_access := ""
	if DAY_NAMED.has(name):
		var dn: Array = DAY_NAMED[name]
		day = [float(dn[0]), float(dn[1])]
		if dn.size() > 2:
			template = String(dn[2])
			day_access = String(dn[3])
	elif name == "" and DAY_SHOPS.has(kind):
		day = DAY_SHOPS[kind]
	var side: Vector2 = b.front
	var size: Array = TEMPLATE_SIZE.get(template, [140.0, 260.0, 110.0, 100.0])
	var along_len := rect.size.x if side.y != 0.0 else rect.size.y
	var depth_len := rect.size.y if side.y != 0.0 else rect.size.x
	if along_len < float(size[2]) or depth_len < float(size[3]):
		if template != "" and access != "locked":
			return {}  # too small for its room
	var w := minf(along_len, float(size[1]))
	var dep := minf(depth_len, float(size[0]))
	var room := _room_rect(rect, side, w, dep)
	var door := _door(d, room, side, doors, seed)
	if door.is_empty():
		return {}
	var occupants := _occupants(template, kind, seed)
	var rec := {
		"id": id, "district": d.id, "index": i, "name": name,
		"label": name if name != "" else "%s, %s" % [kind.capitalize(), BuildingNames.address(d, b)],
		"address": BuildingNames.address(d, b), "kind": kind, "purpose": purpose, "template": template,
		"access": access, "hours": hours, "closed_text": closed if closed != "" else _closed_text(kind, access, seed),
		"side": side, "door_at": door.at, "door_width": 36.0 if w >= 260.0 else 28.0, "door": door.centre,
		"entrance": door.centre + side * (WALL * 0.5 + ENTRANCE), "rect": rect, "room": room, "seed": seed,
		"occupants": occupants, "associations": _associations(name),
	}
	if not day.is_empty():
		rec["day"] = day
		if day_access != "":
			rec["day_access"] = day_access
	return rec


## What an unnamed building is, by its facade, its awning and its size (and a
## little chance): [kind, template, access, hours, purpose, closed text].
static func _classify(b: Dictionary, seed: int) -> Array:
	var r: Rect2 = b.rect
	var big := maxf(r.size.x, r.size.y)
	var u := float(seed % 1000) / 1000.0
	var facade: String = b.facade
	var awning: bool = (b.opts as Dictionary).has("awning")
	if facade in RESIDENTIAL and awning:
		var shop: Array = SHOPS[seed % SHOPS.size()]
		var tpl := "corner_shop"
		if shop[0] == "lunchroom":
			tpl = "diner"
		elif shop[0] == "billiard parlor":
			tpl = "pool_hall"
		return [shop[0], tpl, "open", shop[2], shop[1], shop[3]]
	if facade in RESIDENTIAL:
		if facade == "greystone" and big >= 260.0 and u < 0.35:
			return ["rooming house", "rooming_house", "open", [], "A rooming house: a parlor, a landlady, rooms by the week.", ""]
		if u < 0.55:
			return ["flats", "stair_hall", "open", [], "Flats over each other; the street door opens on the stair hall.", ""]
		if u < 0.65:
			return ["flat", "flat", "restricted", [], "A ground-floor flat; somebody's still up.", ""]
		return ["flats", "flat", "locked", [], "Somebody's home.", ""]
	match facade:
		"warehouse":
			if u < 0.6:
				return ["warehouse", "storage", "restricted", [], "A warehouse; a night watchman by the stove.", ""]
			return ["warehouse", "storage", "locked", [], "A warehouse.", ""]
		"factory":
			if u < 0.5:
				return ["works", "workshop", "restricted", [], "A works floor; the night shift.", ""]
			return ["works", "workshop", "locked", [], "A works.", ""]
		"garage":
			return ["garage", "workshop", "restricted", [], "A garage.", ""]
		"townhouse":
			return ["townhouse", "flat", "locked", [], "A private house.", ""]
		"deco":
			if u < 0.5:
				return ["apartment house", "hotel_lobby", "restricted", [], "An apartment house with a night man in the lobby.", ""]
			return ["offices", "office", "locked", [], "An office building.", ""]
		"civic":
			return ["public building", "office", "locked", [], "A public building.", ""]
		"club":
			return ["night club", "nightclub", "open", [1170.0, 1620.0], "A night club.", "The club has closed for the night."]
	return []


static func _closed_text(kind: String, access: String, seed: int) -> String:
	if access != "locked":
		return ""
	match kind:
		"flats", "flat", "townhouse":
			return ["Somebody's home, and it isn't you. The door is locked.", "A light under the door, a radio going. Locked.",
				"Locked. A woman's voice inside: \"Who's there?\" Nobody you'd want to open the door to.",
				"The door's locked and the hall beyond it is dark."][seed % 4]
		"warehouse", "works":
			return "The doors are padlocked for the night."
		"offices", "public building":
			return "Locked. The offices open at eight."
	return "Locked."


static func _associations(name: String) -> Array:
	match name:
		"Dutch's Night Lunch":
			return ["contact:dutch"]
		"Rosie's Café":
			return ["job:cafe"]
		"The Bijou":
			return ["errand:reel"]
		"St. Brendan's Church":
			return ["errand:film_can"]
		"Doyle's Garage":
			return ["rival:lefty"]
		"Hotel Marlowe":
			return ["incident:hotel_alley"]
	return []


## The room: the front of the building, `w` along the street door's wall (in
## the middle of it), `dep` deep.
static func _room_rect(r: Rect2, side: Vector2, w: float, dep: float) -> Rect2:
	var c := r.get_center()
	match side:
		Vector2.DOWN:
			return Rect2(c.x - w * 0.5, r.end.y - dep, w, dep)
		Vector2.UP:
			return Rect2(c.x - w * 0.5, r.position.y, w, dep)
		Vector2.LEFT:
			return Rect2(r.position.x, c.y - w * 0.5, dep, w)
	return Rect2(r.end.x - dep, c.y - w * 0.5, dep, w)


## Where the street door goes: as near the middle of the room's front wall as
## the pavement allows - clear of lamp posts, solid street furniture and the
## other doors, on open ground. {} when there is no such place.
static func _door(d: DistrictLayout, room: Rect2, side: Vector2, doors: Array[Vector2], seed: int) -> Dictionary:
	var along := Vector2(absf(side.y), absf(side.x))  # x for an UP / DOWN wall, y for LEFT / RIGHT
	var lo := (room.position.x if side.y != 0.0 else room.position.y) + 30.0
	var hi := (room.end.x if side.y != 0.0 else room.end.y) - 30.0
	var mid := (lo + hi) * 0.5
	var wall_coord := 0.0
	match side:
		Vector2.DOWN:
			wall_coord = room.end.y - WALL * 0.5
		Vector2.UP:
			wall_coord = room.position.y + WALL * 0.5
		Vector2.LEFT:
			wall_coord = room.position.x + WALL * 0.5
		_:
			wall_coord = room.end.x - WALL * 0.5
	var sign := 1.0 if seed % 2 == 0 else -1.0
	for k in [0, 1, -1, 2, -2, 3, -3, 4, -4]:
		var at: float = mid + sign * float(k) * 24.0
		if at < lo or at > hi:
			continue
		var centre := Vector2(at, wall_coord) if side.y != 0.0 else Vector2(wall_coord, at)
		var out := centre + side * (WALL * 0.5 + ENTRANCE)
		if not d.is_open_ground(out, 10.0) or not d.is_open_ground(out + side * 16.0, 8.0):
			continue
		var clear := true
		for lamp in d.lamps:
			if (lamp as Vector2).distance_to(out) < CLEAR_LAMP:
				clear = false
				break
		if clear:
			for pr in d.props:
				if (pr.has("box") or pr.has("radius")) and float(pr.get("height", 0.0)) <= 0.0 \
						and (pr.pos as Vector2).distance_to(out) < CLEAR_PROP:
					clear = false
					break
		if clear:
			for other in doors:
				if other.distance_to(out) < CLEAR_DOOR:
					clear = false
					break
		if clear:
			return {"at": at, "centre": centre}
	return {}


## The people in a room of this template (a keeper, and sometimes a customer or a neighbour).
static func _occupants(template: String, kind: String, seed: int) -> Array:
	if template == "" or not KEEPERS.has(template):
		return []
	var k: Array = KEEPERS[template]
	var out := []
	var female: bool = k[2] or (k[1] == "" and seed % 3 == 0)
	var look: String = k[1] if k[1] != "" else (LOOKS_F[seed % LOOKS_F.size()] if female else LOOKS_M[seed % LOOKS_M.size()])
	out.append({"role": k[0], "name": person_name(seed, female), "look": look})
	if template in ["diner", "pool_hall", "nightclub", "corner_shop", "chapel", "hotel_lobby"] and (seed / 7) % 2 == 0:
		var f2 := (seed / 11) % 2 == 0
		out.append({"role": "customer" if template != "chapel" else "worshipper",
			"name": person_name(seed / 13, f2), "look": LOOKS_F[(seed / 17) % LOOKS_F.size()] if f2 else LOOKS_M[(seed / 17) % LOOKS_M.size()]})
	return out


static func person_name(seed: int, female: bool) -> String:
	var first: String = FIRST_F[seed % FIRST_F.size()] if female else FIRST[seed % FIRST.size()]
	return "%s %s" % [first, LAST[(seed / 5) % LAST.size()]]


## Whether the door opens at `minute` (an open or restricted place within its
## hours; M018: or its day's hours, with the day's access where it has one).
static func opens(rec: Dictionary, minute: float) -> bool:
	if rec.template == "":
		return false
	if in_day(rec, minute):
		return String(rec.get("day_access", rec.access)) != "locked"
	if rec.access == "locked":
		return false
	var h: Array = rec.hours
	if h.is_empty():
		return true
	return minute >= float(h[0]) and minute < float(h[1])


## M018: within its day's hours.
static func in_day(rec: Dictionary, minute: float) -> bool:
	var d: Array = rec.get("day", [])
	return not d.is_empty() and minute >= float(d[0]) and minute < float(d[1])


## M018: keeps hours at all (a business that opens and shuts).
static func keeps_hours(rec: Dictionary) -> bool:
	return not (rec.hours as Array).is_empty() or rec.has("day")


## M018: the next minute (on this night's clock, possibly the next night's)
## its door opens after `minute`, or -1 if it never does.
static func next_opening(rec: Dictionary, minute: float) -> float:
	var best := -1.0
	for w in [rec.get("day", []), rec.hours]:
		if (w as Array).is_empty():
			continue
		for k in [0.0, 1440.0]:
			var t: float = float(w[0]) + k
			if t > minute and (best < 0.0 or t < best) and opens(rec, t + 0.5 - k):
				best = t
	return best


## M018: the words on a shut door: by day, when it opens again (the night's
## own words at night, as they were written).
static func closed_words(rec: Dictionary, minute: float) -> String:
	var hour := fposmod(minute, 1440.0) / 60.0
	var next := next_opening(rec, minute)
	if hour >= 6.0 and hour < 19.0 and keeps_hours(rec) and next > 0.0:
		var label := String(rec.name) if String(rec.name) != "" else "The %s" % String(rec.kind)
		return "%s is closed. Back at %s, the card on the door says." % [label, NightClock.text_of(next)]
	return String(rec.closed_text)


## A stable number from a string (the same in every run and on every machine).
static func _hash(s: String) -> int:
	var h := 2166136261
	for c in s.to_utf8_buffer():
		h = ((h ^ c) * 16777619) & 0x7fffffff
	return h
