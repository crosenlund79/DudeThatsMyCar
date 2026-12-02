extends "res://tests/support/city_test.gd"
## M018: Chicago never sleeps. By day the street has its own people (commuters,
## shoppers, the sweeper, a newsboy) and vehicles (the school bus, vans) while
## the night's crowd is in bed; the shops keep day hours and a shut door says
## when it opens; the night people come in through the afternoon (Augie at
## four); the day has its own troubles; waking, Danny hears what the city did
## while he slept; a car stolen in daylight in front of people is seen.


func before_each() -> void:
	quiet_streets = false  # the street's people are the point here
	await super()


func _to(minute: float) -> void:
	main.night.pass_minutes(minute - main.clock.minute)
	main.street.recount_locals(true)
	await wait_physics_frames(3)


func _owl_crowd() -> Array:
	return main.street.locals.filter(func(p: Pedestrian) -> bool: return p.group == "owl")


func test_the_street_by_day_and_by_night() -> void:
	assert_true(_owl_crowd().any(func(p: Pedestrian) -> bool: return p.out_at(main.clock.minute + 120.0)), "the Owl's crowd at nine")
	await _to(2160.0)  # noon
	var out_now: Array = main.street.locals.filter(func(p: Pedestrian) -> bool: return p.active)
	assert_gt(out_now.size(), 2, "the day's regulars are out")
	assert_false(_owl_crowd().any(func(p: Pedestrian) -> bool: return p.active), "the night's crowd is in bed")
	assert_gt(main.street.wanted_pedestrians(), 0)
	var day_cars := 0
	for i in main.street.traffic.size():
		if main.street._traffic_hours[i].x > 0.0:
			day_cars += 1
	assert_gt(day_cars, 0, "the ward has vehicles of the day")


func test_shops_keep_day_hours_and_say_when_they_open() -> void:
	var dir: BuildingDirectory = main.buildings.directory
	var hardware := {}
	var bakery := {}
	for d in dir.by_district:
		for r in dir.by_district[d]:
			if r.name == "Novotny Hardware":
				hardware = r
			elif r.name == "Kowalski Bakery":
				bakery = r
	assert_false(hardware.is_empty())
	assert_false(BuildingCatalog.opens(hardware, 1300.0), "the hardware store is shut at night")
	assert_true(BuildingCatalog.opens(hardware, 2100.0), "and open at eleven in the morning")
	assert_true(BuildingCatalog.opens(bakery, 1700.0), "the bakery from three in the morning")
	assert_true(BuildingCatalog.opens(bakery, 2100.0), "to the early afternoon")
	assert_false(BuildingCatalog.opens(bakery, 2400.0))
	assert_string_contains(BuildingCatalog.closed_words(hardware, 1830.0), "Back at 7:00 AM")


func test_the_night_people_come_in_through_the_afternoon() -> void:
	assert_true(Routines.in_room("augie", 1300.0), "Augie at night, as always")
	assert_false(Routines.in_room("augie", 2000.0), "not at eleven in the morning")
	assert_true(Routines.in_room("augie", 2450.0), "in from four")
	assert_true(Routines.in_room("quilty", 2100.0), "the alderman's office hours")
	assert_false(Routines.in_room("quilty", 1600.0), "home in bed at 2 am, as before")
	assert_eq(Routines.back_at("bird", 2000.0), 2580.0, "the Bird is back at seven")
	await _to(2000.0)
	var owl: InteriorView = main.interiors.view_of("copper_owl")
	assert_true(owl.away.has("augie"))
	assert_true(main.stage.done, "no singing by day")


func test_the_day_has_its_own_troubles() -> void:
	var day: Array = main.incidents.plan.filter(func(p: Dictionary) -> bool: return String(p.id).begins_with("d"))
	assert_gt(day.size(), 3, "a few incidents planned for the day")
	assert_false(day.any(func(p: Dictionary) -> bool: return p.kind == "exchange"), "no deals in daylight")


func test_waking_he_hears_what_the_city_did() -> void:
	main.night.sleep("morning")
	assert_string_contains(main.hud.wake_label.text, "While you slept")
	assert_gt(main.game.city_day.log.size(), 2)


func test_a_car_stolen_in_daylight_is_seen() -> void:
	await _to(2100.0)
	var c := roadster()
	var p: Pedestrian = main.street.pedestrians[0]
	p.set_active(true)
	p.body.place(c.global_position + Vector2(0, -60), 0.0)
	for o in main.police.officers():
		o.body.place(c.global_position + Vector2(-900, 0), 0.0)  # down the avenue, out of sight range
	await seat_in(c)
	assert_eq(main.fleet.thefts_witnessed, 1, "somebody saw it and shouted")
