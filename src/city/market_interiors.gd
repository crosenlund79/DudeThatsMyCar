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
static func bohemia(d: DistrictLayout) -> InteriorPlan:
	var p := InteriorPlan.new("bohemia", CanalMarket.BOHEMIA)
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
		# the front desk
		{"kind": "interiors/clerk_counter", "pos": Vector2(x0 + 70.0, by - dir * 46.0), "box": Vector2(90, 16)},
		{"kind": "interiors/staircase", "pos": Vector2(x0 + 26.0, by - dir * 30.0), "box": Vector2(30, 56)},
		{"kind": "interiors/palm", "pos": Vector2(x0 + 128.0, ty + dir * 18.0), "radius": 8.0},
		{"kind": "interiors/bench", "pos": Vector2(x0 + 112.0, by - dir * 10.0), "box": Vector2(50, 12)},  # M020: back to the wall (the way to the stairs)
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
		{"id": "gus", "name": "Gus", "look": "characters/bartender", "pos": Vector2(x0 + 70.0, by - dir * 30.0), "facing": -dir * PI / 2},
		{"id": "odette", "name": "Madame Lavigne", "look": "characters/lady", "pos": Vector2(office + 50.0, by - dir * 6.0 + dir * -4.0), "facing": -dir * PI / 2},
		{"id": "lottie", "name": "Lottie Sayers", "look": "characters/patron_woman", "pos": Vector2(split + 40.0, ty + dir * 40.0), "facing": dir * PI / 2},
		{"id": "mae", "name": "Mae", "look": "characters/singer", "pos": Vector2(split + 110.0, ty + dir * 44.0), "facing": PI},
		{"id": "clara", "name": "Clara Voss", "look": "characters/patron_woman", "pos": Vector2(split + 14.0, by - dir * 34.0), "facing": 0.0},
		{"id": "malloy", "name": "Sgt. Malloy", "look": "characters/patron_man", "pos": Vector2(split + 62.0, by - dir * 34.0), "facing": PI},
	]
	p.spots = [
		{"id": "gus", "pos": Vector2(x0 + 70.0, by - dir * 64.0), "radius": 20.0, "prompt": "Talk to the doorman"},
		{"id": "bohemia_stairs", "pos": Vector2(x0 + 50.0, by - dir * 30.0), "radius": 16.0, "prompt": "Look up the stairs"},
		{"id": "odette", "pos": Vector2(office + 50.0, by - dir * 44.0), "radius": 18.0, "prompt": "Talk to Madame Lavigne"},
		{"id": "lottie", "pos": Vector2(split + 40.0, ty + dir * 58.0), "radius": 16.0, "prompt": "Talk to the redhead on the couch"},
		{"id": "mae", "pos": Vector2(split + 110.0, ty + dir * 62.0), "radius": 16.0, "prompt": "Talk to the woman by the piano"},
		{"id": "clara", "pos": Vector2(split + 14.0, by - dir * 58.0), "radius": 16.0, "prompt": "Talk to the woman with the racing form"},
		{"id": "malloy", "pos": Vector2(split + 62.0, by - dir * 58.0), "radius": 16.0, "prompt": "Talk to the man drinking alone"},
	]
	return p
