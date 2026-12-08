class_name MarketInteriors
extends RefCounted
## M015: the rooms you can walk into in Canal Market (data only; see
## InteriorPlan), written in the market's own coordinates and moved with it.
## Each sits in a building of CanalMarket, which keeps its outside look.


static func add_to(d: DistrictLayout) -> void:
	d.interiors.append(market_hall(d))
	d.interiors.append(golden_lantern(d))
	d.interiors.append(pawnshop(d))
	d.interiors.append(bohemia(d))  # M019: Madame Lavigne's house
	d.interiors.append(bohemia_upstairs(d))  # M020R: and its upper floor


## The Canal Market Hall under its glass roof: two rows of stalls either side
## of a sawdust aisle, most of them shut for the night under their canvas,
## the night trade still going - Josef Hrabal's butcher's stall, Mrs.
## Dvorak's coffee urn at the far end, crates and sacks, the market's
## noticeboard by the door. The main door on Market Street, the back door
## onto Foundry Street where the barrels come in.
static func market_hall(d: DistrictLayout) -> InteriorPlan:
	var p := InteriorPlan.new("market_hall", CanalMarket.MARKET_HALL)
	p.building = d.building_named(CanalMarket.MARKET_HALL)
	p.building_rect = d.buildings[p.building].rect  # x 691..1269, y 921..1169 (the front on Market Street)
	p.room = p.building_rect
	p.marker = "ui/marker_market"
	p.floor = "interiors/floor_concrete"
	p.doors = [{"side": Vector2.UP, "at": 980.0, "width": 44.0}, {"side": Vector2.DOWN, "at": 900.0, "width": 28.0}]
	p.furniture = [
		# the north row of stalls (the door's way kept clear)
		{"kind": "props/stall_a", "pos": Vector2(760, 960), "rot": PI, "box": Vector2(70, 34)},
		{"kind": "interiors/shop_counter", "pos": Vector2(870, 975), "box": Vector2(70, 20)},  # Hrabal's block
		{"kind": "props/stall_b", "pos": Vector2(1100, 960), "rot": PI, "box": Vector2(70, 34)},
		{"kind": "props/stall_a", "pos": Vector2(1200, 960), "rot": PI, "box": Vector2(70, 34)},
		# the south row (the back door's way kept clear)
		{"kind": "props/stall_b", "pos": Vector2(780, 1130), "box": Vector2(70, 34)},
		{"kind": "props/stall_a", "pos": Vector2(1030, 1130), "box": Vector2(70, 34)},
		{"kind": "props/stall_b", "pos": Vector2(1130, 1130), "box": Vector2(70, 34)},
		{"kind": "interiors/produce", "pos": Vector2(1215, 1125), "box": Vector2(30, 30)},
		# the coffee stand at the far end of the aisle
		{"kind": "interiors/clerk_counter", "pos": Vector2(1228, 1045), "rot": PI / 2, "box": Vector2(150, 20)},
		{"kind": "interiors/stool", "pos": Vector2(1196, 1028), "radius": 6.0},
		{"kind": "interiors/stool", "pos": Vector2(1196, 1062), "radius": 6.0},
		{"kind": "interiors/noticeboard", "pos": Vector2(702, 1045), "rot": -PI / 2},
		{"kind": "interiors/crate_stack", "pos": Vector2(712, 1000), "box": Vector2(28, 28)},
		{"kind": "interiors/sacks", "pos": Vector2(712, 1090), "box": Vector2(26, 26)},
		{"kind": "interiors/crate_stack", "pos": Vector2(960, 1150), "box": Vector2(28, 28)},
	]
	p.lamps = [
		{"pos": Vector2(800, 1045), "color": Color(1.0, 0.82, 0.55), "energy": 0.75, "radius": 170.0},
		{"pos": Vector2(1000, 1045), "color": Color(1.0, 0.82, 0.55), "energy": 0.75, "radius": 170.0},
		{"pos": Vector2(1200, 1045), "color": Color(1.0, 0.8, 0.5), "energy": 0.85, "radius": 150.0},  # over the coffee
		{"pos": Vector2(870, 975), "color": Color(1.0, 0.9, 0.7), "energy": 0.6, "radius": 80.0},  # the butcher's bulb
	]
	p.people = [
		{"id": "hrabal", "name": "Josef Hrabal", "look": "characters/dutch", "pos": Vector2(870, 950), "facing": PI / 2},
		{"id": "dvorak", "name": "Mrs. Dvorak", "look": "characters/patron_woman", "pos": Vector2(1252, 1045), "facing": PI},
		{"id": "shopper_a", "name": "", "look": "characters/lady", "pos": Vector2(900, 1012), "facing": -PI / 2},
		{"id": "shopper_b", "name": "", "look": "characters/worker", "pos": Vector2(1180, 1045), "facing": 0.0},
	]
	p.spots = [
		{"id": "hrabal", "pos": Vector2(870, 1008), "radius": 20.0, "prompt": "Talk to the butcher"},
		{"id": "dvorak", "pos": Vector2(1176, 1045), "radius": 20.0, "prompt": "Talk to the coffee woman"},
		{"id": "hall_board", "pos": Vector2(722, 1045), "radius": 18.0, "prompt": "Read the market noticeboard"},
	]
	return p


## The Golden Lantern: a narrow chop-suey house, red paper lanterns low over
## four tables, the counter at the back with the register and the till's
## brass bell, the kitchen's steam through the hatch. Henry Chu keeps it
## open until the El stops running and hears everything said at his tables.
static func golden_lantern(d: DistrictLayout) -> InteriorPlan:
	var p := InteriorPlan.new("golden_lantern", CanalMarket.LANTERN)
	p.building = d.building_named(CanalMarket.LANTERN)
	p.building_rect = d.buildings[p.building].rect  # x 2381..2661, y 453..599 (the front on Market Street)
	p.room = p.building_rect
	p.marker = "ui/marker_eats"
	p.floor = "interiors/floor_tile"
	p.doors = [{"side": Vector2.DOWN, "at": 2500.0, "width": 28.0}]
	p.furniture = [
		{"kind": "interiors/shop_counter", "pos": Vector2(2590, 478), "box": Vector2(100, 20)},
		{"kind": "interiors/radio", "pos": Vector2(2640, 470), "box": Vector2(14, 12)},
		{"kind": "interiors/table_club", "pos": Vector2(2420, 500), "radius": 15.0},
		{"kind": "interiors/chair", "pos": Vector2(2420, 476)},
		{"kind": "interiors/chair", "pos": Vector2(2420, 524), "rot": PI},
		{"kind": "interiors/table_club", "pos": Vector2(2420, 560), "radius": 15.0},
		{"kind": "interiors/chair", "pos": Vector2(2444, 560), "rot": PI / 2},  # Kaz's
		{"kind": "interiors/table_club", "pos": Vector2(2580, 560), "radius": 15.0},
		{"kind": "interiors/chair", "pos": Vector2(2556, 560), "rot": -PI / 2},
		{"kind": "interiors/chair", "pos": Vector2(2604, 560), "rot": PI / 2},
		{"kind": "interiors/smoke", "pos": Vector2(2620, 470), "z": 11},
	]
	p.lamps = [
		{"pos": Vector2(2430, 530), "color": Color(1.0, 0.45, 0.3), "energy": 0.85, "radius": 110.0},
		{"pos": Vector2(2590, 540), "color": Color(1.0, 0.45, 0.3), "energy": 0.85, "radius": 110.0},
		{"pos": Vector2(2590, 478), "color": Color(1.0, 0.8, 0.5), "energy": 0.6, "radius": 80.0},
	]
	p.people = [
		{"id": "chu", "name": "Henry Chu", "look": "characters/clerk", "pos": Vector2(2590, 464), "facing": PI / 2},
		{"id": "diner_a", "name": "", "look": "characters/patron_man", "pos": Vector2(2420, 476), "facing": PI / 2},
		{"id": "diner_b", "name": "", "look": "characters/patron_woman", "pos": Vector2(2556, 560), "facing": 0.0},
		# M015.13: Kaz Wrobel at the corner table after his rounds (eleven to two)
		{"id": "kaz", "name": "Kaz Wrobel", "look": "characters/patron_man", "pos": Vector2(2444, 560), "facing": PI},
		# M019: Nell Brannigan, whose rye the Lantern pours, at her table from nine to three
		{"id": "nell", "name": "Nell Brannigan", "look": "characters/lady", "pos": Vector2(2604, 560), "facing": PI},
	]
	p.spots = [
		{"id": "chu", "pos": Vector2(2590, 505), "radius": 20.0, "prompt": "Talk to Mr. Chu"},
		{"id": "kaz", "pos": Vector2(2470, 530), "radius": 18.0, "prompt": "Talk to the man at the corner table"},
		{"id": "nell", "pos": Vector2(2620, 530), "radius": 18.0, "prompt": "Talk to the woman with the rye"},
	]
	return p


## A. Feld, Loans: a pawnshop's front - the long counter with its brass
## grille, shelves to the ceiling of other people's things (clocks, horns,
## a saxophone, wedding rings in a tray), the safe, a rack of tickets. Abe
## Feld buys anything, sells most things and remembers everybody.
static func pawnshop(d: DistrictLayout) -> InteriorPlan:
	var p := InteriorPlan.new("pawnshop", CanalMarket.PAWN)
	p.building = d.building_named(CanalMarket.PAWN)
	p.building_rect = d.buildings[p.building].rect  # x 1531..1711, y 1431..1557 (the front on Foundry Street)
	p.room = p.building_rect
	p.marker = "ui/marker_pawn"
	p.floor = "interiors/floor_boards"
	p.doors = [{"side": Vector2.UP, "at": 1620.0, "width": 28.0}]
	p.furniture = [
		{"kind": "interiors/shop_counter", "pos": Vector2(1620, 1505), "box": Vector2(130, 18)},
		{"kind": "interiors/shelf_hardware", "pos": Vector2(1580, 1546), "rot": PI, "box": Vector2(60, 14)},
		{"kind": "interiors/records_shelf", "pos": Vector2(1660, 1546), "rot": PI, "box": Vector2(60, 14)},
		{"kind": "interiors/safe", "pos": Vector2(1698, 1530), "box": Vector2(18, 18)},
		{"kind": "interiors/tall_clock", "pos": Vector2(1542, 1452), "radius": 7.0},
		{"kind": "interiors/wall_prints", "pos": Vector2(1660, 1440)},
		{"kind": "interiors/gun_crate", "pos": Vector2(1690, 1462), "box": Vector2(24, 18)},
	]
	p.lamps = [
		{"pos": Vector2(1620, 1505), "color": Color(1.0, 0.85, 0.6), "energy": 0.8, "radius": 110.0},
	]
	p.people = [
		{"id": "feld", "name": "Abe Feld", "look": "characters/feeney", "pos": Vector2(1620, 1526), "facing": -PI / 2},
	]
	p.spots = [
		{"id": "feld", "pos": Vector2(1620, 1482), "radius": 20.0, "prompt": "Talk to the pawnbroker"},
	]
	return p



## M019: the Hotel Bohemia - rooms by the night or the week, and Madame Odette
## Lavigne's house. The ground floor: the front desk where Gus keeps the door,
## the lounge (a piano, a phonograph, Lottie and Mae between guests, Clara
## Voss's book in the corner, Sergeant Malloy after ten), and the madam's
## office at the back. Upstairs - the rooms - is behind the stairs and closed
## doors: heard, not entered. The rest of the building stays as it was.
## M020R: the Bohemia's stairs, how far in from the street wall (px).
const STAIRS_Y := 108.0
## The rooms upstairs: across the corridor, the three street rooms (the house's
## trade: taken now and then, always locked), and at the back room 4 (vacant,
## open), the linen room (open) and Madame's own rooms (private).
const UP_CORRIDOR := [70.0, 102.0]
const UP_LANDING := 64.0
const UP_ROOM_W := 92.0
const UP_ROOMS := [
	{"n": 1, "row": "front", "k": 0, "door": 62.0, "access": "trade", "name": "Room 1"},
	{"n": 2, "row": "front", "k": 1, "door": 62.0, "access": "trade", "name": "Room 2"},
	{"n": 3, "row": "front", "k": 2, "door": 62.0, "access": "trade", "name": "Room 3"},
	{"n": 4, "row": "back", "k": 0, "door": 30.0, "access": "open", "name": "Room 4"},
	{"n": 5, "row": "back", "k": 1, "door": 30.0, "access": "open", "name": "The linen room"},
	{"n": 6, "row": "back", "k": 2, "door": 30.0, "access": "private", "name": "Madame's rooms"},
]


static func bohemia(d: DistrictLayout) -> InteriorPlan:
	var p := InteriorPlan.new("bohemia", CanalMarket.BOHEMIA)
	p.stacked = true  # M020R: with an upper floor (bohemia_upstairs)
	p.building = d.building_named(CanalMarket.BOHEMIA)
	var r: Rect2 = d.buildings[p.building].rect
	p.building_rect = r
	var x0 := r.position.x
	var y0 := r.position.y
	var w := r.size.x
	var deep := minf(170.0, r.size.y - 40.0)
	p.room = Rect2(x0, y0, w, deep)  # the front of the building, on Market Street
	p.marker = "ui/marker_bar"
	p.floor = "interiors/floor_carpet"
	var front: Vector2 = d.buildings[p.building].front
	p.doors = [{"side": front, "at": x0 + 70.0, "width": 28.0}]
	var split := x0 + 150.0  # the front desk | the lounge
	var office := x0 + w - 100.0
	var ty := y0 + 8.0 if front == Vector2.UP else y0 + deep - 8.0  # the street side
	var by := y0 + deep - 8.0 if front == Vector2.UP else y0 + 8.0  # the back
	var dir := 1.0 if front == Vector2.UP else -1.0
	p.partitions = [
		{"a": Vector2(split, y0), "b": Vector2(split, y0 + deep), "door_at": y0 + deep * 0.5, "door_width": 30.0},
		{"a": Vector2(office, y0 + deep * 0.45), "b": Vector2(office, y0 + deep), "door_at": y0 + deep * 0.72, "door_width": 30.0},  # M020: a little wider
		{"a": Vector2(office, y0 + deep * 0.45), "b": Vector2(x0 + w, y0 + deep * 0.45)},  # (no door: the key is the doorway)
	]
	p.furniture = [
		# the front desk (M020R: the stairs open off the lobby by the west wall, the desk across from
		# them on the far side, Gus behind it - nobody squeezes past him to go up)
		{"kind": "interiors/stair_flight", "pos": Vector2(x0 + 20.0, y0 + STAIRS_Y), "box": Vector2(30, 56)},  # (Good Night: a narrow flight that reads as going up)
		{"kind": "interiors/clerk_counter", "pos": Vector2(x0 + 100.0, by - dir * 34.0), "box": Vector2(80, 16)},
		{"kind": "interiors/palm", "pos": Vector2(x0 + 128.0, ty + dir * 18.0), "radius": 8.0},
		{"kind": "interiors/bench", "pos": Vector2(x0 + 108.0, ty + dir * 6.0), "rot": PI, "box": Vector2(30, 10)},
		{"kind": "interiors/coat_rack", "pos": Vector2(x0 + 18.0, ty + dir * 18.0), "radius": 6.0},
		# the lounge
		{"kind": "interiors/rug", "pos": Vector2(split + 70.0, y0 + deep * 0.5)},
		{"kind": "interiors/couch", "pos": Vector2(split + 40.0, ty + dir * 24.0), "box": Vector2(60, 18)},
		{"kind": "interiors/armchair", "pos": Vector2(split + 110.0, ty + dir * 26.0), "radius": 9.0},
		{"kind": "interiors/side_table", "pos": Vector2(split + 75.0, ty + dir * 30.0), "radius": 7.0},
		# M020: the club table and its chairs moved away from the office doorway (they blocked it)
		{"kind": "interiors/table_club", "pos": Vector2(split + 38.0, by - dir * 34.0), "radius": 14.0},
		{"kind": "interiors/chair", "pos": Vector2(split + 14.0, by - dir * 34.0), "rot": PI / 2},
		{"kind": "interiors/piano", "pos": Vector2(office - 30.0, ty + dir * 22.0), "box": Vector2(40, 18)},
		{"kind": "interiors/radio", "pos": Vector2(office - 8.0, y0 + deep * 0.5), "box": Vector2(14, 12)},
		{"kind": "interiors/smoke", "pos": Vector2(split + 38.0, by - dir * 40.0), "z": 11},
		# the office
		{"kind": "interiors/desk", "pos": Vector2(office + 56.0, by - dir * 20.0), "box": Vector2(56, 22)},  # M020: clear of the doorway
		{"kind": "interiors/safe", "pos": Vector2(x0 + w - 16.0, y0 + deep * 0.56), "box": Vector2(18, 18)},
		{"kind": "interiors/filing_cabinet", "pos": Vector2(office + 14.0, y0 + deep * 0.56), "box": Vector2(16, 14)},
		{"kind": "interiors/portrait", "pos": Vector2(office + 50.0, by)},
	]
	var warm := Color(1.0, 0.5, 0.42)
	p.lamps = [
		{"pos": Vector2(x0 + 70.0, y0 + deep * 0.5), "color": Color(1.0, 0.78, 0.55), "energy": 0.75, "radius": 120.0},
		{"pos": Vector2(split + 60.0, y0 + deep * 0.5), "color": warm, "energy": 0.9, "radius": 130.0},
		{"pos": Vector2(office + 50.0, by - dir * 30.0), "color": Color(1.0, 0.85, 0.6), "energy": 0.7, "radius": 80.0},
	]
	p.people = [
		{"id": "gus", "name": "Gus", "look": "characters/bartender", "pos": Vector2(x0 + 100.0, by - dir * 12.0), "facing": -dir * PI / 2},
		{"id": "odette", "name": "Madame Lavigne", "look": "characters/lady", "pos": Vector2(office + 50.0, by - dir * 6.0 + dir * -4.0), "facing": -dir * PI / 2},
		{"id": "lottie", "name": "Lottie Sayers", "look": "characters/patron_woman", "pos": Vector2(split + 40.0, ty + dir * 40.0), "facing": dir * PI / 2},
		{"id": "mae", "name": "Mae", "look": "characters/singer", "pos": Vector2(split + 110.0, ty + dir * 44.0), "facing": PI},
		{"id": "clara", "name": "Clara Voss", "look": "characters/patron_woman", "pos": Vector2(split + 14.0, by - dir * 34.0), "facing": 0.0},
		{"id": "malloy", "name": "Sgt. Malloy", "look": "characters/patron_man", "pos": Vector2(split + 62.0, by - dir * 34.0), "facing": PI},
	]
	p.spots = [
		{"id": "gus", "pos": Vector2(x0 + 100.0, by - dir * 60.0), "radius": 18.0, "prompt": "Talk to the doorman"},
		{"id": "bohemia_up", "pos": Vector2(x0 + 50.0, y0 + STAIRS_Y), "radius": 18.0, "prompt": "Go upstairs"},
		{"id": "odette", "pos": Vector2(office + 50.0, by - dir * 44.0), "radius": 18.0, "prompt": "Talk to Madame Lavigne"},
		{"id": "lottie", "pos": Vector2(split + 40.0, ty + dir * 58.0), "radius": 16.0, "prompt": "Talk to the redhead on the couch"},
		{"id": "mae", "pos": Vector2(split + 110.0, ty + dir * 62.0), "radius": 16.0, "prompt": "Talk to the woman by the piano"},
		{"id": "clara", "pos": Vector2(split + 14.0, by - dir * 58.0), "radius": 16.0, "prompt": "Talk to the woman with the racing form"},
		{"id": "malloy", "pos": Vector2(split + 62.0, by - dir * 58.0), "radius": 16.0, "prompt": "Talk to the man drinking alone"},
	]
	return p


## M020R: the Bohemia's upper floor, over the same footprint (written for a
## street door on the north wall, as the house has): the stairhead at the
## west end above the stairs, a corridor down the middle, three rooms on the
## street side and three at the back. Reached only by the stairs (E).
static func bohemia_upstairs(d: DistrictLayout) -> InteriorPlan:
	var p := InteriorPlan.new("bohemia_upstairs", CanalMarket.BOHEMIA + " - upstairs")
	p.level = 1
	p.stacked = true
	p.building = d.building_named(CanalMarket.BOHEMIA)
	var r: Rect2 = d.buildings[p.building].rect
	p.building_rect = r
	var x0 := r.position.x
	var y0 := r.position.y
	var w := r.size.x
	var deep := minf(170.0, r.size.y - 40.0)
	p.room = Rect2(x0, y0, w, deep)
	p.floor = "interiors/floor_boards"
	var xs := x0 + UP_LANDING
	var c0 := y0 + float(UP_CORRIDOR[0])
	var c1 := y0 + float(UP_CORRIDOR[1])
	p.partitions = []
	for k in 3:
		var x := xs + UP_ROOM_W * k
		p.partitions.append({"a": Vector2(x, y0), "b": Vector2(x, c0)})  # between the street rooms
		p.partitions.append({"a": Vector2(x, c1), "b": Vector2(x, y0 + deep)})  # between the back rooms
	for room in UP_ROOMS:
		var x := xs + UP_ROOM_W * int(room.k)
		var y := c0 if room.row == "front" else c1
		var seg := {"a": Vector2(x, y), "b": Vector2(x + UP_ROOM_W, y)}
		var at := x + float(room.door)
		if room.access == "open":
			seg["door_at"] = at
			seg["door_width"] = 26.0
		else:
			seg["shut_at"] = at
		p.partitions.append(seg)
		var spot_y := c0 + 15.0 if room.row == "front" else c1 - 15.0
		p.spots.append({"id": "bohemia_room_%d" % room.n, "pos": Vector2(at, spot_y), "radius": 14.0,
			"prompt": "Try the door - %s" % room.name if room.access != "open" else ""})
	p.spots = p.spots.filter(func(s: Dictionary) -> bool: return String(s.prompt) != "")
	p.spots.append({"id": "bohemia_down", "pos": Vector2(x0 + 50.0, y0 + STAIRS_Y), "radius": 18.0, "prompt": "Go downstairs"})
	var fr := func(k: int, dx: float, dy: float) -> Vector2: return Vector2(xs + UP_ROOM_W * k + dx, y0 + dy)
	var bk := func(k: int, dx: float, dy: float) -> Vector2: return Vector2(xs + UP_ROOM_W * k + dx, c1 + dy)
	p.furniture = [
		# the stairhead and the landing
		{"kind": "interiors/stair_flight", "pos": Vector2(x0 + 20.0, y0 + STAIRS_Y), "rot": PI, "box": Vector2(30, 56)},  # (going down)
		{"kind": "interiors/palm", "pos": Vector2(x0 + 16.0, y0 + 22.0), "radius": 7.0},
		{"kind": "interiors/side_table", "pos": Vector2(x0 + 46.0, y0 + 14.0), "radius": 6.0},
		{"kind": "interiors/radiator", "pos": Vector2(xs + 150.0, c0 + 4.0), "box": Vector2(24, 6)},
		{"kind": "interiors/wall_prints", "pos": Vector2(xs + 230.0, c1 - 3.0)},
		# the street rooms (seen from above: somebody's hat on a chair, a bed turned down)
		{"kind": "interiors/bed", "pos": fr.call(0, 24.0, 38.0), "box": Vector2(32, 56)},
		{"kind": "interiors/armchair", "pos": fr.call(0, 70.0, 20.0)},
		{"kind": "interiors/bed", "pos": fr.call(1, 24.0, 38.0), "box": Vector2(32, 56)},
		{"kind": "interiors/rug", "pos": fr.call(1, 62.0, 34.0)},
		{"kind": "interiors/bed", "pos": fr.call(2, 24.0, 38.0), "box": Vector2(32, 56)},
		{"kind": "interiors/wardrobe", "pos": fr.call(2, 72.0, 14.0)},
		# room 4, vacant: a bed, a wardrobe, a chair by the window
		{"kind": "interiors/rug", "pos": bk.call(0, 46.0, 34.0)},
		{"kind": "interiors/bed", "pos": bk.call(0, 66.0, 38.0), "box": Vector2(32, 56)},
		{"kind": "interiors/wardrobe", "pos": bk.call(0, 18.0, 54.0), "rot": PI / 2, "box": Vector2(24, 40)},
		{"kind": "interiors/chair", "pos": bk.call(0, 14.0, 22.0), "rot": PI / 2},
		# the linen room: sheets on the shelves, laundry in sacks
		{"kind": "interiors/cabinet", "pos": bk.call(1, 70.0, 52.0), "box": Vector2(30, 24)},
		{"kind": "interiors/sacks", "pos": bk.call(1, 18.0, 50.0), "radius": 11.0},
		{"kind": "interiors/stool", "pos": bk.call(1, 44.0, 52.0)},
		# Madame's own rooms
		{"kind": "interiors/bed", "pos": bk.call(2, 66.0, 38.0), "box": Vector2(32, 56)},
		{"kind": "interiors/couch", "pos": bk.call(2, 26.0, 52.0)},
		{"kind": "interiors/portrait", "pos": bk.call(2, 46.0, 64.0)},
	]
	var dim := Color(1.0, 0.62, 0.42)
	p.lamps = [
		{"pos": Vector2(x0 + 36.0, y0 + 60.0), "color": dim, "energy": 0.5, "radius": 80.0},
		{"pos": Vector2(xs + 70.0, (c0 + c1) * 0.5), "color": dim, "energy": 0.45, "radius": 75.0},
		{"pos": Vector2(xs + 200.0, (c0 + c1) * 0.5), "color": dim, "energy": 0.45, "radius": 75.0},
		{"pos": bk.call(0, 46.0, 34.0), "color": Color(1.0, 0.8, 0.6), "energy": 0.35, "radius": 60.0},
		{"pos": bk.call(1, 46.0, 34.0), "color": Color(1.0, 0.8, 0.6), "energy": 0.3, "radius": 55.0},
	]
	return p


## M020R: the middle of room `n` upstairs (1-6), in the plan's coordinates.
static func bohemia_room_centre(up: InteriorPlan, n: int) -> Vector2:
	for room in UP_ROOMS:
		if int(room.n) == n:
			var x := up.room.position.x + UP_LANDING + UP_ROOM_W * (int(room.k) + 0.5)
			var y := up.room.position.y + (float(UP_CORRIDOR[0]) * 0.5 if room.row == "front"
				else (float(UP_CORRIDOR[1]) + up.room.size.y) * 0.5)
			return Vector2(x, y)
	return up.room.get_center()


## M020R: where room `n`'s door is (the corridor side), in the plan's coordinates.
static func bohemia_room_door(up: InteriorPlan, n: int) -> Vector2:
	for room in UP_ROOMS:
		if int(room.n) == n:
			var x := up.room.position.x + UP_LANDING + UP_ROOM_W * int(room.k) + float(room.door)
			var y := up.room.position.y + float(UP_CORRIDOR[0] if room.row == "front" else UP_CORRIDOR[1])
			return Vector2(x, y)
	return up.room.get_center()
