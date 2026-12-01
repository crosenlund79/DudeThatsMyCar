extends "res://tests/support/city_test.gd"
## M016 the cab: at the stand's sign E hails it and the city map asks where to
## (the places he has found, with the fare and the time); a ride across town
## pays the fare once, moves the night on by its minutes, builds the district
## there and sets him down on the pavement outside; his own car stays where he
## left it, also after a cab home; Esc leaves him at the stand with his money;
## the cabbie refuses a drawn gun and an empty purse; the places he has found
## are kept in a save.

var _save := ""


func after_each() -> void:
	super()
	if _save != "" and FileAccess.file_exists(_save):
		DirAccess.remove_absolute(_save)


func T() -> Travel:
	return main.travel


func _key(action: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	return e


func _stand(district: String) -> Dictionary:
	for s in T().network.stands:
		if s.district == district:
			return s
	return {}


func _at_stand(district: String) -> void:
	var s := _stand(district)
	if district != "riverside":
		main.world.load_now(district)
	walker().place((s.pos as Vector2) + ((s.pos as Vector2) - (s.cab as Vector2)).normalized() * 18.0, 0.0)
	main.camera.snap_to(walker())
	await wait_physics_frames(2)


func _choose(dest_id: String) -> void:
	var cm: CityMap = main.hud.city_map
	for i in cm.fares.size():
		if String(cm.fares[cm.fare_index].id) == dest_id:
			break
		main._unhandled_input(_key("ui_down"))
	assert_eq(String(cm.fares[cm.fare_index].id), dest_id, "chosen on the map")
	main._unhandled_input(_key("ui_accept"))
	await wait_physics_frames(3)


func test_a_cab_across_town() -> void:
	var market := _stand("market")
	T().found[market.id] = true
	await _at_stand("riverside")
	assert_eq(main.interactions.spot().get("id", ""), "taxi", "the sign: a cab to take")
	var sedan: Car = main.fleet.my_car()
	var sedan_at: Vector2 = sedan.global_position
	var money: int = main.rackets.money
	var minute: float = main.clock.minute
	await press_e()
	assert_true(main.modals.map_open, "the city map asks where to")
	var cm: CityMap = main.hud.city_map
	assert_gt(cm.fares.size(), 0)
	var offer: Dictionary = cm.fares.filter(func(f: Dictionary) -> bool: return f.id == market.id)[0]
	await _choose(market.id)
	assert_false(main.modals.map_open, "the map shut")
	assert_false(get_tree().paused)
	assert_eq(cm.fares, [])
	assert_eq(main.rackets.money, money - int(offer.fare), "the fare paid once")
	assert_almost_eq(main.clock.minute, minute + float(offer.minutes), 1.01, "the night moved on by the ride")
	assert_true(main.world.is_ready("market"), "the market built")
	assert_eq(main.world.district_at(walker().global_position), "market")
	assert_lt(walker().global_position.distance_to(T().network.places[market.id].arrive), 2.0, "set down at the stand")
	assert_true(TravelNetwork.safe(main.world.layouts.market, walker().global_position))
	assert_null(main.interiors.current, "in the street")
	assert_lt(sedan.global_position.distance_to(sedan_at), 1.0, "his car where he left it")
	assert_eq(T().stats.rides, 1)


func test_a_cab_home_leaves_the_car_across_town() -> void:
	var sedan: Car = main.fleet.my_car()
	await _at_stand("halloran")
	await park(sedan, (_stand("halloran").pos as Vector2) + Vector2(-260, -40), PI)
	var sedan_at: Vector2 = sedan.global_position
	await press_e()
	var home: String = T().network.places.keys().filter(func(k: String) -> bool: return T().network.places[k].kind == "home")[0]
	await _choose(home)
	var door: Vector2 = main.interiors.plan_named("home").outside_door(0, 34.0)
	assert_lt(walker().global_position.distance_to(door), 2.0, "outside his own door")
	assert_null(main.interiors.current, "on the pavement, not inside")
	assert_lt(sedan.global_position.distance_to(sedan_at), 1.0, "the car still in Halloran Square")
	assert_eq(main.layout.bays.filter(func(b: Dictionary) -> bool: return (b.rect as Rect2).has_point(sedan.global_position)), [],
		"his space at home stays empty")


func test_esc_leaves_him_at_the_stand() -> void:
	T().found[_stand("market").id] = true
	await _at_stand("riverside")
	var money: int = main.rackets.money
	var at: Vector2 = walker().global_position
	await press_e()
	assert_true(main.modals.map_open)
	main._unhandled_input(_key(CityInput.MENU))
	await wait_physics_frames(2)
	assert_false(main.modals.map_open)
	assert_eq(main.hud.city_map.fares, [])
	assert_eq(T().hailed, {})
	assert_eq(main.rackets.money, money)
	assert_lt(walker().global_position.distance_to(at), 4.0, "still at the stand")


func test_the_cabbie_refuses() -> void:
	await _at_stand("riverside")
	walker().gun.draw()
	await press_e()
	assert_false(main.modals.map_open, "no cab for a drawn gun")
	assert_string_contains(main.hud.notice_label.text, "gun")
	walker().gun.holster()
	await wait_physics_frames(2)
	main.rackets.money = 5
	await press_e()
	assert_false(main.modals.map_open, "no cab without the fare")
	assert_string_contains(main.hud.notice_label.text, "price of a cab")


func test_places_found_are_kept() -> void:
	_save = OS.get_user_data_dir().path_join("test_taxi_%d.json" % Time.get_ticks_usec())
	main.save_path = _save
	var owl := "place/vet"  # (Doc Pettibone's, well away from his flat)
	assert_false(T().found.has(owl))
	walker().place(main.interiors.plan_named("vet").outside_door(0, 60.0), 0.0)
	await wait_physics_frames(2)
	T().clock(main.clock.minute, Travel.EVERY + 0.1)
	assert_true(T().found.has(owl), "found by going there")
	main.save_game()
	remove_child(main)
	main.free()
	main = MAIN.instantiate()
	main.command_source = _source
	main.callouts_enabled = callouts
	main.save_path = _save
	main.settings_path = ""
	main.quiet_streets = true
	add_child_autofree(main)
	main.street.clear()
	await wait_physics_frames(3)
	assert_true(main.travel.found.has(owl), "still known after loading")
	assert_true(main.travel.found.values().size() >= 2, "and his flat")
	main.save_path = ""
