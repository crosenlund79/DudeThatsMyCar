extends GutTest
## M016 RoutePlan (pure): which districts a route crosses (by their ways out),
## which way out to take, and where a route's dots fall.

var layouts := {}


func before_all() -> void:
	for l in CityPlan.layouts(RiversideWard.create()):
		layouts[l.id] = l


func test_the_districts_a_route_crosses() -> void:
	assert_eq(RoutePlan.district_path(layouts, "riverside", "riverside"), ["riverside"])
	assert_eq(RoutePlan.district_path(layouts, "riverside", "halloran"), ["riverside", "halloran"])
	var to_market := RoutePlan.district_path(layouts, "terrace", "market")
	assert_eq(to_market.size(), 4, "the terrace, the ward, a neighbour, the market")
	assert_eq(to_market[0], "terrace")
	assert_eq(to_market[1], "riverside", "the terrace joins only the ward")
	assert_eq(to_market[3], "market")
	assert_eq(RoutePlan.district_path(layouts, "riverside", "nowhere"), [])


func test_the_way_out_nearest_the_trip() -> void:
	var ward: DistrictLayout = layouts.riverside
	var north := RoutePlan.best_exit(ward, "halloran", Vector2(-1500, -300), Vector2(-2500, -300))
	var south := RoutePlan.best_exit(ward, "halloran", Vector2(-1500, 1500), Vector2(-2500, 1500))
	assert_true(north.has_area() and south.has_area())
	assert_lt(north.get_center().y, south.get_center().y, "the northern way for a trip in the north")
	assert_false(RoutePlan.best_exit(ward, "market", Vector2.ZERO, Vector2.ZERO).has_area(), "no way out into the market")


func test_dots_along_a_route() -> void:
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(100, 100)])
	assert_eq(RoutePlan.length(pts), 200.0)
	var d := RoutePlan.dots(pts, 25.0, 0.0, 1000.0)
	assert_eq(d.size(), 9, "every 25 px, both ends")
	assert_eq(d[4].pos, Vector2(100, 0), "round the corner")
	assert_eq(d[6].pos, Vector2(100, 50))
	assert_eq(RoutePlan.dots(pts, 25.0, 10.0, 1000.0)[0].pos, Vector2(10, 0), "moved along")
	assert_eq(RoutePlan.dots(pts, 25.0, 0.0, 60.0).size(), 3, "no further than its reach")


func test_the_rest_of_a_route() -> void:
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(100, 100)])
	var rest := RoutePlan.rest_from(Vector2(102, 40), pts)
	assert_eq(rest[0], Vector2(102, 40), "from where he is")
	assert_eq(rest.size(), 2, "the corner behind him dropped")
	assert_eq(rest[1], Vector2(100, 100))
	assert_almost_eq(RoutePlan.distance_to(Vector2(50, 30), pts), 30.0, 0.01)
	assert_eq(RoutePlan.distance_to(Vector2(50, 30), PackedVector2Array()), INF)
