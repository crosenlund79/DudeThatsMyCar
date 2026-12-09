extends GutTest
## M016 TravelNetwork (pure): a cab stand in every district - its sign on the
## pavement clear of lamp posts and doors, its cab at the kerb clear of the
## traffic's lanes; every place a cab goes has a point on open ground to be
## set down at, never inside a building; his flat is a place; a trip costs
## and takes more the further it goes; only the places he has found are on
## offer, nearest first, none too near.

var layouts: Array
var net: TravelNetwork


func before_all() -> void:
	layouts = CityPlan.layouts(RiversideWard.create())
	net = TravelNetwork.new(layouts)


func test_a_stand_in_every_district() -> void:
	var dir := BuildingDirectory.new(layouts)
	for l in layouts:
		var d: DistrictLayout = l
		assert_eq(d.taxi_stands.size(), 1, "%s has a cab stand" % d.id)
		for s in d.taxi_stands:
			assert_true(d.is_open_ground(s.pos, 4.0), "%s: the sign on open ground" % d.id)
			assert_true(d.is_open_ground(s.cab, 16.0), "%s: the cab in the street" % d.id)
			for lamp in d.lamps:
				assert_gt((lamp as Vector2).distance_to(s.pos), 40.0, "%s: no lamp post at the sign" % d.id)
			for r in dir.by_district[d.id]:
				assert_gt((r.entrance as Vector2).distance_to(s.pos), 60.0, "%s: clear of %s's door" % [d.id, r.id])
			for p in d.interiors:
				if (p as InteriorPlan).doors.is_empty():
					continue  # M020R: an upper floor (the Bohemia's) has no street door
				assert_gt((p as InteriorPlan).outside_door(0, 20.0).distance_to(s.pos), 60.0, "%s: clear of %s" % [d.id, p.id])
			for loop in d.drive_loops:
				var pts: PackedVector2Array = loop
				for i in pts.size():
					var a := pts[i]
					var b := pts[(i + 1) % pts.size()]
					assert_gt(Geometry2D.get_closest_point_to_segment(s.cab, a, b).distance_to(s.cab), 26.0,
						"%s: the cab clear of the traffic" % d.id)
	assert_eq(net.stands.size(), layouts.size())


func test_every_place_is_set_down_on_open_ground() -> void:
	var homes := 0
	for id in net.places:
		var p: Dictionary = net.places[id]
		var l: DistrictLayout = layouts.filter(func(x: DistrictLayout) -> bool: return x.id == p.district)[0]
		assert_true(TravelNetwork.safe(l, p.arrive), "%s: set down on the pavement" % id)
		assert_false(l.is_in_building(p.arrive, 0.0), "%s: never inside" % id)
		if p.kind == "home":
			homes += 1
	assert_eq(homes, 1, "his flat is somewhere to go")
	assert_gt(net.places.size(), 15)


func test_fares_and_times_by_distance() -> void:
	var near := TravelNetwork.trip(Vector2.ZERO, Vector2(800, 0))
	var far := TravelNetwork.trip(Vector2.ZERO, Vector2(6000, 0))
	assert_gt(far.fare, near.fare)
	assert_gt(far.minutes, near.minutes)
	assert_eq(near.fare, 15 + 5 * 2, "the flag and two bits of road")
	assert_almost_eq(float(far.minutes), 2.0 + 6000.0 * 1.3 / 300.0, 0.01)
	assert_lt(float(far.minutes), 40.0, "across the city in well under an hour")


func test_only_the_places_he_has_found() -> void:
	var home: String = net.places.keys().filter(func(k: String) -> bool: return net.places[k].kind == "home")[0]
	var some := {home: true}
	for s in net.stands:
		some[s.id] = true
	var from: Vector2 = net.places[home].arrive
	var out := net.destinations(from, some)
	var expect := some.keys().filter(func(k: String) -> bool: return (net.places[k].arrive as Vector2).distance_to(from) >= TravelNetwork.TOO_NEAR)
	assert_eq(out.size(), expect.size(), "the stands he knows, not his own door")
	assert_false(out.any(func(d: Dictionary) -> bool: return d.id == home), "not where he stands")
	for i in range(1, out.size()):
		assert_lte(float(out[i - 1].minutes), float(out[i].minutes), "nearest first")
	assert_eq(net.destinations(from, {}), [], "nothing found: nowhere to go")
