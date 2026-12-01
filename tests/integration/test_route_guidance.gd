extends "res://tests/support/city_test.gd"
## M016 the route guidance in the game: with a job followed, small dots on
## the ground lead from Danny to its door along a way he can walk - never
## through a building - dropping what he has passed as he goes and worked
## out again only when he leaves the line (or the target or district
## changes); gone when he gets there, steps inside, or follows nothing; the
## three settings (dots, the mark only, off); across a district border to the
## way out, and on to the door once the next district is built; at the wheel,
## a way with room for a car.


func G() -> RouteGuide:
	return main.route_guide


func before_each() -> void:
	await super()
	main.game.prefs.set_pref(RouteGuide.PREF, "route")


func _follow_lindqvist() -> void:
	main.rackets.job.stage = RourkeJob.Stage.ACCEPTED  # "ask Mr. Lindqvist": his shop's door
	main.casework.refresh()
	assert_true(main.casework.track("rourke_lindqvist"))


func _look() -> void:
	G().update(RouteGuide.EVERY)


func _assert_never_through_a_building(route: PackedVector2Array, margin: float = 0.0) -> void:
	var bad := 0
	for i in range(1, route.size()):
		var a := route[i - 1]
		var b := route[i]
		var n := maxi(1, int(a.distance_to(b) / 8.0))
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			var l: DistrictLayout = main.world.layout_at(p)
			if l != null and l.is_in_building(p, margin):
				bad += 1
	assert_eq(bad, 0, "never through a building")


func test_dots_lead_to_the_door_of_the_followed_job() -> void:
	_follow_lindqvist()
	walker().place(Vector2(2600, 600), 0.0)  # outside his flat, along Marlowe Avenue
	await wait_physics_frames(2)
	_look()
	var door: Vector2 = main.game.locations.at(Casebook.HARDWARE_DOOR)
	assert_gt(G().route.size(), 0, "a way worked out")
	assert_lt(G().route[G().route.size() - 1].distance_to(door), 1.0, "to the shop's door")
	assert_true(G().dots.visible)
	assert_lt(G().dots.points[0].distance_to(walker().global_position), 1.0, "starting where he stands")
	_assert_never_through_a_building(G().route)
	await wait_process_frames(2)
	assert_gt(G().dots.current().size(), 10, "dots on the ground")


func test_the_route_follows_him_without_being_worked_out_again() -> void:
	_follow_lindqvist()
	walker().place(Vector2(2600, 600), 0.0)
	await wait_physics_frames(2)
	_look()
	assert_eq(G().stats.routes, 1)
	for i in 5:
		_look()
	assert_eq(G().stats.routes, 1, "standing still: the same route")
	var along: PackedVector2Array = RoutePlan.rest_from(walker().global_position, G().route)
	var ahead: Vector2 = along[0].move_toward(along[1], 120.0)
	walker().place(ahead, 0.0)
	await wait_physics_frames(2)
	_look()
	assert_eq(G().stats.routes, 1, "walking along it: no new route")
	assert_lt(G().dots.points[0].distance_to(ahead), 1.0, "the dots start where he is now")
	assert_lt(RoutePlan.length(G().dots.points), RoutePlan.length(RoutePlan.rest_from(Vector2(2600, 600), G().route)), "what he passed is dropped")
	walker().place(ahead + Vector2(0, -110), 0.0)  # across the street, off the line
	await wait_physics_frames(2)
	_look()
	assert_eq(G().stats.routes, 2, "off the line: worked out again")
	assert_lt(G().stats.usec_worst, 30000, "quickly")


func test_gone_on_arrival_inside_or_when_nothing_is_followed() -> void:
	_follow_lindqvist()
	walker().place(Vector2(2600, 600), 0.0)
	await wait_physics_frames(2)
	_look()
	assert_true(G().dots.visible)
	walker().place(main.game.locations.at(Casebook.HARDWARE_DOOR) + Vector2(0, 10), 0.0)
	await wait_physics_frames(2)
	_look()
	assert_false(G().dots.visible, "there")
	walker().place(Vector2(2600, 600), 0.0)
	await wait_physics_frames(2)
	_look()
	assert_true(G().dots.visible)
	main.casework.track("")
	_look()
	assert_false(G().dots.visible, "following nothing")
	assert_true(main.casework.track("rourke_lindqvist"))
	assert_true(await walk_in_to(main.interiors.plan_named("home"), "home_paper"))
	_look()
	assert_false(G().dots.visible, "indoors")


func test_the_three_settings() -> void:
	_follow_lindqvist()
	walker().place(Vector2(2600, 600), 0.0)
	await wait_physics_frames(2)
	_look()
	assert_true(G().dots.visible)
	assert_eq(G().cycle_mode(), "marker")
	assert_false(G().dots.visible, "the mark only: no dots")
	assert_true(main.casework.marks.any(func(m: Dictionary) -> bool: return m.tracked), "the mark drawn apart")
	assert_eq(G().cycle_mode(), "off")
	assert_false(G().dots.visible)
	assert_false(main.casework.marks.any(func(m: Dictionary) -> bool: return m.tracked), "off: drawn like any other")
	assert_eq(main.casework.tracked, "rourke_lindqvist", "still followed in the Journal")
	assert_eq(main.hud.city_map.tracked_title, "Collecting at Lindqvist's", "and named on the map")
	assert_eq(G().cycle_mode(), "route")
	_look()
	assert_true(G().dots.visible)


func test_across_a_district_border() -> void:
	main.rackets.cafe.stage = CafeJob.Stage.ACCEPTED
	main.rackets.parcels = 1  # the parcel in his coat: the Packard outside Rosie's
	main.casework.refresh()
	assert_true(main.casework.track("rourke_cafe"))
	var packard: Vector2 = main.game.locations.at(Casebook.CAFE_CAR)
	walker().place(Vector2(600, 600), 0.0)  # the ward's west end
	await wait_physics_frames(2)
	if main.world.is_ready("halloran"):
		main.world.unload("halloran")
		await wait_physics_frames(3)
	_look()
	var r: PackedVector2Array = G().route
	assert_gt(r.size(), 0)
	var end := r[r.size() - 1]
	assert_eq(main.world.district_at(end + Vector2(-8, 0)), "halloran", "to the border with Halloran Square, not built yet")
	walker().place(Vector2(-1450, 600), 0.0)  # near the border, where the square is built
	main.world.load_now("halloran")
	await wait_physics_frames(2)
	_look()
	r = G().route
	assert_lt(r[r.size() - 1].distance_to(packard), 1.0, "and on to the Packard once it is")
	_assert_never_through_a_building(r)


func test_at_the_wheel_a_way_with_room_for_a_car() -> void:
	_follow_lindqvist()
	var sedan: Car = main.fleet.my_car()
	await seat_in(sedan)
	assert_false(player().on_foot())
	_look()
	assert_gt(G().route.size(), 0, "the walking grid meanwhile")
	for i in 200:
		_look()
		if G().stats.car_grids > 0:
			break
		await wait_process_frames(1)
	assert_eq(G().stats.car_grids, 1, "a car's grid made on a worker thread")
	_look()
	assert_gt(G().route.size(), 0)
	_assert_never_through_a_building(G().route, RouteGuide.CAR_CLEARANCE - CityNavigator.CELL * 0.75)
