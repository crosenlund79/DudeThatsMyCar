extends "res://tests/support/city_test.gd"
## M016 Danny's home: the flat on Marlowe Avenue has a front room and a
## bedroom, walked through from the street door to the bed with the normal
## controls, things of his own to look at; his door has its own canopy; his
## space at the kerb is painted with his name, the sedan starts in it and the
## location line says whose it is; a car he leaves anywhere - another
## district included - stays there through the night and a save, the space
## stays empty (it never fetches his car), and a car somebody else leaves in
## it is not moved out either.

var _save := ""


func after_each() -> void:
	super()
	if _save != "" and FileAccess.file_exists(_save):
		DirAccess.remove_absolute(_save)


func _home() -> InteriorPlan:
	return main.interiors.plan_named("home")


func _bay() -> Rect2:
	for b in main.layout.bays:
		if b.owner == "danny":
			return b.rect
	return Rect2()


func _cars_in_bay() -> Array:
	var bay: Rect2 = _bay()
	return main.fleet.cars.filter(func(c: Car) -> bool: return bay.has_point(c.global_position))


func test_two_rooms_from_the_street_door_to_the_bed() -> void:
	var p: InteriorPlan = _home()
	assert_eq(p.partitions.size(), 1, "a wall between the front room and the bedroom")
	assert_true(p.room.has_point(main.layout.spawn), "the night begins inside")
	assert_lt(main.layout.spawn.y, p.room.end.y)
	assert_gt(main.layout.spawn.y, (p.partitions[0].a as Vector2).y, "in the front room")
	var bed := {}
	for s in p.spots:
		if s.id == "bed":
			bed = s
	assert_lt((bed.pos as Vector2).y, (p.partitions[0].a as Vector2).y, "the bed is in the bedroom")
	assert_eq(RoomPaths.problems(p), [] as Array[String], "every place in it can be reached")
	assert_true(await walk_in_to(p, "bed"), "from the street through the front room to the bed")
	assert_eq(main.interiors.current, p)
	await press_e()
	assert_eq(main.dialogue.talking, "bed", "the bed as before")
	await press_e()
	for thing in ["home_photos", "home_paper"]:
		await talk_to("home", thing)
		assert_eq(main.dialogue.talking, thing)
		assert_ne(main.hud.line_label.text, "", "%s has something to say" % thing)
		await press_e()


func test_his_door_and_his_space() -> void:
	var canopy: Array = main.layout.props.filter(func(pr: Dictionary) -> bool: return pr.kind == "props/canopy_home")
	assert_eq(canopy.size(), 1, "a canopy over his door")
	assert_lt((canopy[0].pos as Vector2).distance_to(_home().outside_door(0, 12.0)), 20.0, "over the street door")
	var bay: Rect2 = _bay()
	assert_ne(bay, Rect2(), "a space of his own")
	assert_true(main.layout.decals.any(func(d: Dictionary) -> bool: return d.kind == "decals/parking_bay" and bay.has_point(d.pos)),
		"painted on the street")
	assert_true(main.layout.is_open_ground(bay.get_center(), 10.0), "in the street, not in a building")
	assert_eq(_cars_in_bay(), [main.fleet.my_car()], "the sedan starts a game in it")
	walker().place(bay.get_center() + Vector2(-50, 0), 0.0)
	await wait_physics_frames(3)
	assert_eq(main.hud.place_label.text, "Your parking space", "the location line says whose it is")
	walker().place(bay.get_center() + Vector2(0, 200), 0.0)
	await wait_physics_frames(3)
	assert_ne(main.hud.place_label.text, "Your parking space")
	assert_eq(main.layout.location_name(bay.get_center() + Vector2(0, 200)), main.layout.place_name(bay.get_center() + Vector2(0, 200)))


func test_his_car_stays_where_he_left_it() -> void:
	_save = OS.get_user_data_dir().path_join("test_home_%d.json" % Time.get_ticks_usec())
	main.save_path = _save
	main.world.load_now("halloran")
	var sedan: Car = main.fleet.my_car()
	var h: DistrictLayout = main.world.layouts.halloran
	var marlowe: Rect2
	for st in h.streets:
		if st.name == "Marlowe Avenue":
			marlowe = st.rect
	var far: Vector2 = Vector2(marlowe.end.x - 400.0, marlowe.get_center().y + 30.0)
	await park(sedan, far, PI)
	var left_at: Vector2 = sedan.global_position
	# somebody else's car in his space
	var other: Car = roadster()
	await park(other, _bay().get_center(), PI)
	var other_at: Vector2 = other.global_position
	await talk_to("home", "bed")
	await answer_with("sleep")
	await wait_physics_frames(5)
	assert_lt(sedan.global_position.distance_to(left_at), 1.0, "across town the next evening, not fetched home")
	assert_lt(other.global_position.distance_to(other_at), 1.0, "the stranger's car left in his space")
	assert_false(_cars_in_bay().has(sedan))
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
	await wait_physics_frames(5)
	assert_lt(main.fleet.my_car().global_position.distance_to(left_at), 1.0, "and after loading the game")
	assert_eq(main.fleet.cars.filter(func(c: Car) -> bool: return main.fleet.thefts.is_dannys(main.fleet.cars.find(c))).size(), 1,
		"one sedan, never two")
	main.save_path = ""
