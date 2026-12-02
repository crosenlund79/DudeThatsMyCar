extends "res://tests/support/city_test.gd"
## M020R: the street's cars and their drivers. Shot at, a timid driver bolts and leaves the
## car standing - a car like any other from then on, there to be stolen; a round through
## the window wounds the driver, a round in the bodywork does not; a hothead comes to have
## it out with his fists. E at the driver's door pulls him out - he gives it up, drives off
## or comes out with a gun. A car taken is never Danny's, is remembered stolen across a save
## and is never made twice. A delivery van and the squad car can be had too.

const SAVE := "user://test_m020r_vehicles.json"


func after_each() -> void:
	super()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


## The ward's first car of the traffic, stopped at its own place on the road (as at a
## crossing), with a driver of `temper`.
func _stopped_car(temper: int, armed := false) -> Car:
	var s: StreetLife = main.street
	var c: Car = s.traffic[0]
	s._set_traffic(0, true)
	c.place(s._traffic_start[0])
	s.panic(c, "stop", INF)
	var m := s.motorist_of(c)
	m.temper = temper
	m.armed = armed
	main.camera.snap_to(c)
	await wait_physics_frames(3)
	return c


## Danny on foot `local` from the car's middle (in the car's own frame: -y is the driver's side).
func _stand(c: Car, local: Vector2) -> void:
	walker().place(c.global_transform * local, 0.0)
	main.camera.snap_to(walker())
	await wait_physics_frames(3)


func _until(cond: Callable, ticks := 360) -> bool:
	for i in ticks:
		if cond.call():
			return true
		await wait_physics_frames(1)
	return cond.call()


func test_shot_at_a_timid_driver_bolts_and_the_car_is_there_to_steal() -> void:
	var c := await _stopped_car(Motorist.Temper.TIMID)
	var m: Motorist = main.street.motorist_of(c)
	var half: Vector2 = c.vehicle.size * 0.5
	await _stand(c, Vector2(-half.x * 0.8, -110))  # off the driver's side, by the boot
	await click(c.global_transform * Vector2(-half.x * 0.8, 0.0))  # a round into the boot
	assert_true(await _until(func() -> bool: return main.fleet.cars.has(c)), "he left it: a parked car now")
	assert_true(m.gone, "the driver is out")
	assert_eq(m.wounds, 0, "a round in the bodywork wounds nobody")
	assert_false(main.street.traffic.has(c), "out of the traffic for good")
	assert_eq(main.street.on_foot.size(), 1, "the driver on foot")
	var driver: Pedestrian = main.street.on_foot[0]
	assert_eq(driver.brain.state, PedestrianBrain.State.FLEE, "running")
	assert_true(main.player.spot_clear(driver.body.global_position, c) or driver.body.global_position.distance_to(c.global_position) > 10.0,
		"got out beside the car, not inside a wall")
	assert_lt(c.speed(), 12.0, "the car stands where it stopped")
	# and it can be stolen like any other
	await _stand(c, Vector2(0, -half.y - 16.0))
	assert_string_contains(main.interactions.prompt(), "not yours")
	await press_e()
	assert_eq(player().car, c, "in it")
	var i: int = main.fleet.cars.find(c)
	assert_true(main.fleet.thefts.is_stolen(i), "stolen")
	assert_false(main.fleet.thefts.is_dannys(i), "never his")


func test_a_round_through_the_window_wounds_the_driver() -> void:
	var c := await _stopped_car(Motorist.Temper.HOTHEAD)
	var m: Motorist = main.street.motorist_of(c)
	var seat := Motorist.seat_of(c.vehicle.size)
	await _stand(c, Vector2(seat.x, -130))
	await click(c.global_transform * Vector2(seat.x, seat.y))
	assert_true(await _until(func() -> bool: return m.wounds > 0, 60), "the round reached him")
	assert_true(main.game.motorists.reactions.any(func(r: String) -> bool: return r.begins_with("hit:")))


func test_a_hothead_gets_out_to_have_it_out() -> void:
	var c := await _stopped_car(Motorist.Temper.HOTHEAD)
	var half: Vector2 = c.vehicle.size * 0.5
	await _stand(c, Vector2(-half.x * 0.8, -110))
	await click(c.global_transform * Vector2(-half.x * 0.8, 0.0))
	assert_true(await _until(func() -> bool: return main.game.motorists.confronting() == 1), "out of the car, coming for him")
	cmd = PlayerCommand.new()  # Danny stands his ground (gun back under the coat)
	walker().gun.holster()
	assert_true(await _until(func() -> bool: return main.fights.fighting, 400), "and it comes to fists")
	assert_true(main.fleet.cars.has(c), "his car left standing")


func test_carjacked_at_gunpoint_he_gives_it_up() -> void:
	var c := await _stopped_car(Motorist.Temper.TIMID)
	await draw_gun()
	await _stand(c, Vector2(0, -c.vehicle.size.y * 0.5 - 16.0))
	assert_string_contains(main.interactions.prompt(), "Pull the driver out")
	await press_e()
	assert_eq(player().car, c, "behind the wheel")
	assert_eq(main.street.on_foot.size(), 1, "the owner on the pavement")
	assert_eq(main.street.on_foot[0].brain.state, PedestrianBrain.State.FLEE, "running")
	var i: int = main.fleet.cars.find(c)
	assert_true(main.fleet.thefts.is_stolen(i), "stolen")
	assert_false(main.fleet.thefts.is_dannys(i), "never his")
	assert_eq(main.fleet.theft_incidents, 1)


func test_the_wrong_side_and_a_driver_who_drives_off() -> void:
	var c := await _stopped_car(Motorist.Temper.TIMID)
	await _stand(c, Vector2(0, c.vehicle.size.y * 0.5 + 16.0))  # the passenger's side
	assert_string_contains(main.interactions.prompt(), "other side")
	await press_e()
	assert_null(player().car, "nothing doing from there")
	await _stand(c, Vector2(0, -c.vehicle.size.y * 0.5 - 16.0))
	main.game.motorists.force_roll = 0.9
	await press_e()
	assert_null(player().car, "he would not give it up")
	assert_true(await _until(func() -> bool: return c.speed() > 40.0, 120), "foot down, gone")
	assert_true(main.street.traffic.has(c), "still his car, still in the traffic")


func test_an_armed_hood_comes_out_with_a_gun() -> void:
	var c := await _stopped_car(Motorist.Temper.HOOD, true)
	await _stand(c, Vector2(0, -c.vehicle.size.y * 0.5 - 16.0))
	main.game.motorists.force_roll = 0.1
	await press_e()
	assert_null(player().car)
	var men: Array[Rival] = main.game.motorists.gunmen()
	assert_eq(men.size(), 1, "out with a gun")
	assert_true(men[0].is_hostile(), "and means it")
	assert_true(main.fleet.cars.has(c), "his car left standing")


func test_a_stolen_car_from_the_traffic_survives_a_save_and_is_not_made_twice() -> void:
	var before: int = main.street.traffic.size()
	var c := await _stopped_car(Motorist.Temper.TIMID)
	await draw_gun()
	await _stand(c, Vector2(0, -c.vehicle.size.y * 0.5 - 16.0))
	await press_e()
	assert_eq(player().car, c)
	var id: String = main.fleet.ids[main.fleet.cars.find(c)]
	assert_string_contains(id, "/t", "a lasting name from the traffic")
	main.save_path = SAVE
	main.save_game()
	remove_child(main)
	main.free()
	main = MAIN.instantiate()
	main.command_source = _source
	main.callouts_enabled = false
	main.save_path = SAVE
	main.settings_path = ""
	main.quiet_streets = true
	add_child_autofree(main)
	main.street.clear()
	await wait_physics_frames(3)
	var i: int = main.fleet.ids.find(id)
	assert_gt(i, -1, "the car is still in the world")
	assert_eq(player().car, main.fleet.cars[i], "and he is behind its wheel")
	assert_true(main.fleet.thefts.is_stolen(i), "still stolen")
	assert_false(main.fleet.thefts.is_dannys(i), "still not his")
	assert_eq(main.street.traffic.size(), before - 1, "and it is not driving round the block as well")


func test_a_delivery_van_and_the_squad_car() -> void:
	var s: StreetLife = main.street
	if s.service.is_empty():
		pending("no delivery van in the ward")
	else:
		s._set_service(0, true)
		var van: Car = s.service[0]
		await _stand(van, Vector2(0, -van.vehicle.size.y * 0.5 - 16.0))
		assert_string_contains(main.interactions.prompt(), "not yours")
		await press_e()
		assert_eq(player().car, van, "a van can be had")
		assert_true(main.fleet.thefts.is_stolen(main.fleet.cars.find(van)))
		await press_e()
		await wait_physics_frames(10)
	var squad := car_of_type("police")
	var cop: PoliceOfficer = main.officer
	cop.body.place(squad.global_position + Vector2(500, 0), 0.0)  # round the corner: he can't see it
	var heat_before: float = main.rackets.underworld.heat
	await _stand(squad, Vector2(0, -squad.vehicle.size.y * 0.5 - 16.0))
	await press_e()
	assert_eq(player().car, squad)
	assert_string_contains(main.hud.notice_label.text, "police car", "missed at once")
	assert_true(cop.brain.is_hunting(), "and the copper is after it")
	assert_gt(main.rackets.underworld.heat, heat_before, "the precinct is warmer for it")


func test_the_same_in_a_streamed_district() -> void:
	var l: DistrictLayout = main.world.layouts["market"]
	walker().place(l.bounds.get_center(), 0.0)
	main.world.load_now("market")
	await wait_physics_frames(3)
	var s: StreetLife = null
	for st in main.districts.streets():
		if st.layout.id == "market":
			s = st
	assert_not_null(s, "Canal Market's street is built")
	var c: Car = s.traffic[0]
	s._set_traffic(0, true)
	c.place(s._traffic_start[0])
	walker().place(c.global_position + Vector2(0, -60), 0.0)
	main.camera.snap_to(walker())
	s.panic(c, "stop", INF)
	s.motorist_of(c).temper = Motorist.Temper.TIMID
	await draw_gun()
	await _stand(c, Vector2(0, -c.vehicle.size.y * 0.5 - 16.0))
	await press_e()
	assert_eq(player().car, c, "carjacked in Canal Market")
	var id: String = main.fleet.ids[main.fleet.cars.find(c)]
	assert_true(id.begins_with("market/t"), "named for its own district")
	assert_eq(c.get_parent(), main, "kept by the game, not the district (it goes on when the district is let go)")
