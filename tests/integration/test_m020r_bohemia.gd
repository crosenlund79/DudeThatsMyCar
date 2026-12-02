extends "res://tests/support/city_test.gd"
## M020R: the Hotel Bohemia. The stairs open off the lobby (not behind the
## desk, never through Gus); E takes Danny up to a real upper floor - a
## landing, a corridor, rooms (two open, the rest locked or taken) - and down
## again; the rooms upstairs are heard by where he stands; a save upstairs
## loads upstairs. All walked with the normal movement.

const SAVE := "user://test_m020r_bohemia.json"


func after_each() -> void:
	super()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


func _plan(id: String) -> InteriorPlan:
	var l: DistrictLayout = main.world.layouts["market"]
	return l.interiors.filter(func(p: InteriorPlan) -> bool: return p.id == id)[0]


func _open_house() -> void:
	main.rackets.underworld.flags.bohemia_known = true
	var ground := _plan("bohemia")
	walker().place(ground.outside_door(0, 60.0), 0.0)
	main.world.load_now("market")
	main.camera.snap_to(walker())
	await wait_physics_frames(5)


func _walk_in_plan(plan: InteriorPlan, to: Vector2, reach: float) -> void:
	for p in path_in_room(plan, walker().global_position, to, reach):
		await walk_to(p, 4.0, 120)
	await wait_physics_frames(2)


func test_up_the_stairs_round_the_floor_and_down() -> void:
	await _open_house()
	var ground := _plan("bohemia")
	var up := _plan("bohemia_upstairs")
	assert_true(await walk_in_to(ground, "bohemia_up"), "from the street to the foot of the stairs, walking")
	var gus: Walker = main.interiors.person("bohemia", "gus")
	assert_gt(walker().global_position.distance_to(gus.global_position), 40.0, "the stairs are nowhere near Gus")
	assert_string_contains(main.interactions.prompt(), "Go upstairs")
	await press_e()
	assert_eq(main.interiors.floor_level, 1, "upstairs")
	assert_eq(main.interiors.current, up, "on the upper floor")
	assert_false(main.interiors.view_of("bohemia").visible, "the ground floor is not drawn")
	assert_true(main.interiors.view_of("bohemia_upstairs").visible, "the upper floor is")
	# along the corridor and into room 4 (the counter and Gus are below: nothing of theirs in the way)
	var room4 := MarketInteriors.bohemia_room_centre(up, 4)
	await _walk_in_plan(up, room4, 12.0)
	assert_eq(main.game.underworld_life.room_at(walker().global_position), 4, "in room 4, an open room")
	# the rooms heard by where he stands
	var ul: UnderworldLife = main.game.underworld_life
	var door1 := MarketInteriors.bohemia_room_door(up, 1)
	var through_wall: float = ul.room_heard(1, walker().global_position).db
	var at_door: Dictionary = ul.room_heard(1, door1 + Vector2(0, 14))
	var down_corridor: Dictionary = ul.room_heard(1, Vector2(up.room.end.x - 20.0, door1.y + 16.0) + Vector2(0, 0))
	assert_gt(float(at_door.db), float(down_corridor.db), "outside its door, clearer than down the corridor")
	assert_gt(float(at_door.db), through_wall, "and clearer than through a wall")
	assert_lt(float(at_door.hz), VoiceSpace.OPEN_HZ, "still muffled by the door")
	assert_ne(ul.room_heard(1, door1).db, ul.room_heard(3, door1).db, "the rooms are told apart")
	# a locked door
	await _walk_in_plan(up, door1 + Vector2(0, 15), 8.0)
	assert_string_contains(main.interactions.prompt(), "Room 1")
	await press_e()
	assert_string_contains(main.hud.notice_label.text, "Room 1")
	assert_eq(main.interiors.current, up, "a locked door stays shut")
	# saved upstairs, loaded upstairs
	var here := walker().global_position
	main.save_path = SAVE
	main.save_game()
	assert_eq(int(JSON.parse_string(FileAccess.get_file_as_string(SAVE)).place.floor), 1)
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
	await wait_physics_frames(5)
	assert_eq(main.interiors.floor_level, 1, "loaded upstairs")
	assert_eq(main.interiors.current.id, "bohemia_upstairs")
	assert_almost_eq(walker().global_position.distance_to(here), 0.0, 2.0, "where he stood")
	# down again, and on to Madame Lavigne's office
	up = main.interiors.plan_named("bohemia_upstairs")
	ground = main.interiors.plan_named("bohemia")
	var stairs_up := Vector2(up.room.position.x + 50.0, up.room.position.y + MarketInteriors.STAIRS_Y)
	await _walk_in_plan(up, stairs_up, 8.0)
	assert_string_contains(main.interactions.prompt(), "Go downstairs")
	await press_e()
	assert_eq(main.interiors.floor_level, 0, "downstairs")
	assert_eq(main.interiors.current.id, "bohemia")
	var odette: Vector2 = ground.spots.filter(func(s: Dictionary) -> bool: return s.id == "odette")[0].pos
	await _walk_in_plan(ground, odette, 8.0)
	assert_true(main.interactions.prompt().contains("Madame Lavigne"), "her office still reached (%s)" % main.interactions.prompt())


func test_downstairs_the_rooms_are_faint_and_clearer_by_the_stairs() -> void:
	await _open_house()
	var ground := _plan("bohemia")
	assert_true(await walk_in_to(ground, "gus"))
	var ul: UnderworldLife = main.game.underworld_life
	var at_desk: Dictionary = ul.room_heard(1, walker().global_position)
	var stairs := Vector2(ground.room.position.x + 50.0, ground.room.position.y + MarketInteriors.STAIRS_Y)
	var at_stairs: Dictionary = ul.room_heard(1, stairs)
	assert_lt(float(at_desk.db), -20.0, "faint through the floor")
	assert_lte(float(at_desk.hz), 900.0, "and dull")
	assert_gt(float(at_stairs.db), float(at_desk.db), "clearer at the foot of the stairs")
	walker().place(ground.outside_door(0, 60.0), 0.0)
	main.interiors.update_player(walker().global_position)
	assert_lte(float(ul.room_heard(1, walker().global_position).db), -79.0, "not at all from the street")
