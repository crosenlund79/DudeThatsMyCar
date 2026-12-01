extends "res://tests/support/city_test.gd"
## M016 the city's ordinary buildings in the game: every district has street
## doors of its own (open, staff only, shut); a building far away is only a
## record, and its room is made as Danny comes near its door (quickly, its
## graphics fetched ahead), walked into with the normal controls, its people
## and things there; two rooms from the same template keep their own state
## (the lights, what was read, who was met); a room left behind goes after a
## while and comes back as it was left; a home's door and a shop shut for the
## night stay shut and say why; a restricted place lets him in and its people
## tell him so; a game saved inside such a room loads there, as it was.

var _save := ""


func after_each() -> void:
	super()
	if _save != "" and FileAccess.file_exists(_save):
		DirAccess.remove_absolute(_save)


func B() -> Buildings:
	return main.buildings


## The first ward record matching `cond`.
func _rec(cond: Callable, district: String = "riverside") -> Dictionary:
	for r in B().directory.by_district[district]:
		if cond.call(r):
			return r
	return {}


func _near(r: Dictionary) -> void:
	if r.district != "riverside":
		main.world.load_now(r.district)
	walker().place(r.entrance + (r.side as Vector2) * 30.0, (-(r.side as Vector2)).angle())
	main.camera.snap_to(walker())
	await wait_physics_frames(2)
	B().update(walker().global_position, main.clock.minute)
	await wait_physics_frames(1)


func test_every_district_has_doors_of_its_own() -> void:
	var total := 0
	for district in main.world.order:
		var c := B().directory.counts(district)
		assert_gt(c.doors, 10, "%s has street doors" % district)
		assert_gt(c.open + c.restricted, 2, "%s has doors that open" % district)
		assert_gt(c.locked, 2, "%s has doors that stay shut" % district)
		total += c.doors
	assert_gt(total, 140, "a substantial share of the city's buildings")
	gut.p("doors: %s" % [main.world.order.map(func(d: String) -> String: return "%s %s" % [d, B().directory.counts(d)])])


func test_a_room_is_made_near_its_door_and_walked_into() -> void:
	var r := _rec(func(x: Dictionary) -> bool: return x.template == "corner_shop" and BuildingCatalog.opens(x, 21.0 * 60.0))
	assert_false(r.is_empty(), "a shop in the ward")
	main.clock.set_time(21.0 * 60.0)
	walker().place(main.layout.spawn, 0.0)
	await wait_physics_frames(2)
	B().update(walker().global_position, main.clock.minute)
	if (r.entrance as Vector2).distance_to(walker().global_position) > Buildings.PREPARE:
		assert_false(B().rooms.has(r.id), "far away: only a record")
	await _near(r)
	assert_true(B().rooms.has(r.id), "made as he comes near")
	var plan: InteriorPlan = main.interiors.plan_named("bld/" + r.id)
	assert_not_null(plan)
	gut.p("rooms made %d, worst %.1f ms, mean %.1f ms" % [B().stats.made, B().stats.usec_worst / 1000.0,
		B().stats.usec_total / 1000.0 / maxi(1, B().stats.made)])
	assert_lt(B().stats.usec_worst, 40000, "no long pause making a room")
	var read_id := "read/" + String(r.id)
	assert_true(await walk_in_to(plan, read_id), "walked in to the price card")
	assert_eq(main.interiors.current, plan, "inside")
	await press_e()
	assert_eq(main.dialogue.talking, read_id)
	assert_ne(main.hud.line_label.text, "")
	await answer_with("bye")
	assert_true(B().directory.states.visited(r.id))
	assert_true(B().directory.states.was_read(r.id))
	for s in plan.spots:
		if String(s.id).begins_with("occ/") and main.interiors.view_of(plan.id).person_ok(s.id):
			await talk_to(plan.id, s.id)
			assert_eq(main.dialogue.talking, s.id, "talking to the shop's people")
			await answer_with("bye")


func test_rooms_in_a_streamed_district() -> void:
	var r := _rec(func(x: Dictionary) -> bool: return BuildingCatalog.opens(x, 22.0 * 60.0), "market")
	assert_false(r.is_empty(), "an open door in Canal Market")
	main.clock.set_time(22.0 * 60.0)
	await _near(r)
	assert_true(B().rooms.has(r.id), "made in a streamed district")
	assert_string_contains(main.interiors.plan_named("bld/" + r.id).name, String(r.kind).capitalize().substr(0, 4) if String(r.name) == "" else String(r.name))
	# the district let go: its rooms go with it
	walker().place(main.layout.spawn, 0.0)
	main.world.unload("market")
	await wait_physics_frames(3)
	assert_false(B().rooms.has(r.id), "gone with its district")
	assert_null(main.interiors.plan_named("bld/" + r.id))


func test_two_rooms_of_one_template_keep_their_own_state() -> void:
	var halls: Array = B().directory.by_district.riverside.filter(func(x: Dictionary) -> bool: return x.template == "stair_hall" and x.access == "open")
	assert_gte(halls.size(), 2)
	var a: Dictionary = halls[0]
	var b: Dictionary = halls[1]
	await _near(a)
	await _near(b)
	var pa: InteriorPlan = main.interiors.plan_named("bld/" + a.id)
	var pb: InteriorPlan = main.interiors.plan_named("bld/" + b.id)
	assert_ne(pa, pb, "two rooms, two plans")
	assert_true(await walk_in_to(pa, "lights/" + String(a.id)))
	await press_e()
	assert_false(B().directory.states.lights_on(a.id), "the lights off in one")
	assert_true(B().directory.states.lights_on(b.id), "not in the other")
	assert_lt(main.interiors.view_of(pa.id).light_scale, 0.5, "dark")
	assert_eq(main.interiors.view_of(pb.id).light_scale, 1.0, "the other as it was")
	B().directory.states.mark_read(b.id)
	assert_false(B().directory.states.was_read(a.id), "read in one, not the other")


func test_a_room_left_behind_goes_and_comes_back_as_it_was() -> void:
	var r := _rec(func(x: Dictionary) -> bool: return x.template == "stair_hall" and x.access == "open")
	await _near(r)
	B().directory.states.toggle_lights(r.id)
	walker().place(r.entrance + Vector2(0, 2000) * (-1.0 if (r.entrance as Vector2).y > 600 else 1.0), 0.0)
	await wait_physics_frames(2)
	B().clock(main.clock.minute, Buildings.CACHE_SECONDS + 1.0)
	B().update(walker().global_position, main.clock.minute)
	assert_false(B().rooms.has(r.id), "let go once he is well away")
	assert_null(main.interiors.plan_named("bld/" + r.id))
	await _near(r)
	assert_true(B().rooms.has(r.id), "made again")
	assert_lt(main.interiors.view_of("bld/" + r.id).light_scale, 0.5, "with its lights as he left them")
	for i in 20:  # however many he passes, only so many are kept
		B().update(walker().global_position, main.clock.minute)
	assert_lte(B().rooms.size(), Buildings.MAX_ROOMS)


func test_a_home_and_a_shut_shop_stay_shut() -> void:
	var home := _rec(func(x: Dictionary) -> bool: return x.access == "locked" and x.kind in ["flats", "flat"])
	assert_false(home.is_empty())
	await _near(home)
	assert_false(B().rooms.has(home.id), "a home's room is never made")
	walker().place(home.entrance, (-(home.side as Vector2)).angle())
	await wait_physics_frames(2)
	assert_eq(main.interactions.spot().get("id", ""), "locked", "a door to try")
	await press_e()
	assert_string_contains(main.hud.notice_label.text, String(home.closed_text).substr(0, 12))
	assert_null(main.interiors.current, "still in the street")
	# a shop with hours: open in the evening, shut after closing
	var shop := _rec(func(x: Dictionary) -> bool: return x.template == "corner_shop" and not (x.hours as Array).is_empty())
	if shop.is_empty():
		return
	main.clock.set_time(float(shop.hours[1]) + 10.0)
	await _near(shop)
	assert_false(B().rooms.has(shop.id), "shut for the night")
	walker().place(shop.entrance, 0.0)
	await wait_physics_frames(2)
	assert_eq(main.interactions.spot().get("id", ""), "locked")


func test_a_restricted_place_lets_him_in_and_says_so() -> void:
	var r := _rec(func(x: Dictionary) -> bool: return x.access == "restricted" and x.template == "storage")
	assert_false(r.is_empty())
	await _near(r)
	var plan: InteriorPlan = main.interiors.plan_named("bld/" + r.id)
	walker().place(plan.inside_door(0, 30.0), 0.0)
	main.interiors.update_player(walker().global_position)
	await wait_physics_frames(2)
	assert_eq(main.interiors.current, plan)
	var v: InteriorView = main.interiors.view_of(plan.id)
	if not v.people.is_empty():
		assert_gt(main.street_lines.speaking(), 0, "the watchman says something")


func test_saved_in_an_ordinary_room_and_loaded_there() -> void:
	_save = OS.get_user_data_dir().path_join("test_buildings_%d.json" % Time.get_ticks_usec())
	main.save_path = _save
	var r := _rec(func(x: Dictionary) -> bool: return x.template == "stair_hall" and x.access == "open")
	await _near(r)
	var plan: InteriorPlan = main.interiors.plan_named("bld/" + r.id)
	assert_true(await walk_in_to(plan, "lights/" + String(r.id)))
	await press_e()
	var at := walker().global_position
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
	assert_lt(walker().global_position.distance_to(at), 2.0, "where he was")
	assert_not_null(main.interiors.current, "inside")
	assert_eq(main.interiors.current.id, "bld/" + String(r.id))
	assert_false(main.buildings.directory.states.lights_on(r.id), "the lights still off")
	assert_lt(main.interiors.view_of("bld/" + String(r.id)).light_scale, 0.5)
	assert_true(main.buildings.directory.states.visited(r.id))
	main.save_path = ""
