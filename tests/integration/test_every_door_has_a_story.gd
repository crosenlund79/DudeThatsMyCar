extends "res://tests/support/city_test.gd"
## M016 the playthrough: two nights through the city's doors with the normal
## controls, three saves and loads, Danny's money counted to the cent.
## Night one: he wakes in the front room of his flat and reads the Tribune;
## Rourke offers the Lindqvist job and he takes it; in the Journal he follows
## it and the dots lead him out of his door towards Lindqvist Hardware; he
## walks into an ordinary shop on Marlowe Avenue (made as he nears its door),
## reads its price card and switches its lights off; saved and loaded inside
## it, the lights still off. He leaves his sedan in Halloran Square and takes
## a cab from City Hall's stand back to Marlowe Avenue - the fare paid
## once, the night moved on, his space at home empty and the sedan where he
## left it. Word of his beating Lefty Moran goes round the ward, and the
## Journal's "word on you" says so; home to bed through the bedroom door.
## Night two: the sedan still in Halloran Square, the shop's lights still off,
## the places he found still known, the job still followed; saved and loaded
## once more; the street's exchanges talk about him as the ward now sees him.

const SAVE := "user://test_every_door_has_a_story.json"


func before_each() -> void:
	quiet_streets = false
	await super()


func after_each() -> void:
	super()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


func _reload() -> void:
	main.save_game()
	remove_child(main)
	main.free()
	main = MAIN.instantiate()
	main.command_source = _source
	main.callouts_enabled = false
	main.street_talk_enabled = false
	main.save_path = SAVE
	main.settings_path = ""
	main.quiet_streets = true
	add_child_autofree(main)
	main.street.clear()
	await wait_physics_frames(5)


func _key(action: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	return e


func _key_t() -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = KEY_T
	e.physical_keycode = KEY_T
	e.pressed = true
	return e


func _shop() -> Dictionary:
	for r in main.buildings.directory.by_district.riverside:
		if r.template in ["corner_shop", "diner"] and r.access == "open" and BuildingCatalog.opens(r, main.clock.minute):
			return r
	return {}


func test_two_nights_through_the_citys_doors() -> void:
	main.save_path = SAVE
	var money: int = main.rackets.money
	# ---- night one: home
	assert_eq(main.interiors.current.id, "home", "the night begins at home")
	await talk_to("home", "home_paper")
	assert_eq(main.dialogue.talking, "home_paper")
	await press_e()
	# Rourke's job, taken at his table
	assert_true(await walk_in_to(main.interiors.plan_named("copper_owl"), "rourke"))
	await press_e()
	assert_eq(main.dialogue.talking, "rourke")
	await answer_with("job_offer")
	await answer_with("job_accept")
	await press_e()
	assert_eq(main.rackets.job.stage, RourkeJob.Stage.ACCEPTED)
	# followed from the Journal, the dots out of the door
	main._unhandled_input(_key(CityInput.MENU))
	var menu: GameMenu = main.hud.game_menu
	while menu.current() != "notebook":
		main._unhandled_input(_key("ui_down"))
	main._unhandled_input(_key("ui_accept"))
	while String(menu.cases[menu.case_index].id) != "rourke_lindqvist":
		main._unhandled_input(_key("ui_right"))
	main._unhandled_input(_key_t())
	assert_eq(main.casework.tracked, "rourke_lindqvist")
	main._unhandled_input(_key(CityInput.MENU))
	main._unhandled_input(_key(CityInput.MENU))
	walker().place(main.interiors.plan_named("copper_owl").outside_door(0, 60.0), PI * 0.5)
	await wait_physics_frames(3)
	main.route_guide.update(RouteGuide.EVERY)
	assert_true(main.route_guide.dots.visible, "the way to Lindqvist's shown")
	assert_lt(main.route_guide.route[main.route_guide.route.size() - 1].distance_to(main.game.locations.at(Casebook.HARDWARE_DOOR)), 1.0)
	# an ordinary shop: walked into, read, lights off
	var shop := _shop()
	assert_false(shop.is_empty())
	walker().place(shop.entrance + (shop.side as Vector2) * 40.0, 0.0)
	await wait_physics_frames(3)
	main.buildings.update(walker().global_position, main.clock.minute)
	var plan: InteriorPlan = main.interiors.plan_named("bld/" + String(shop.id))
	assert_not_null(plan, "its room made as he comes near")
	assert_true(await walk_in_to(plan, "read/" + String(shop.id)))
	await press_e()
	await answer_with("bye")
	assert_true(await walk_in_to(plan, "lights/" + String(shop.id)))
	await press_e()
	assert_false(main.buildings.directory.states.lights_on(shop.id))
	await _reload()
	assert_eq(main.interiors.current.id, "bld/" + String(shop.id), "loaded inside the shop")
	assert_false(main.buildings.directory.states.lights_on(shop.id), "its lights as he left them")
	assert_eq(main.casework.tracked, "rourke_lindqvist", "still following")
	assert_eq(main.rackets.money, money)
	# the sedan to Halloran Square, a cab home
	main.world.load_now("halloran")
	var sedan: Car = main.fleet.my_car()
	var stand: Dictionary = main.travel.network.stands.filter(func(s: Dictionary) -> bool: return s.district == "halloran")[0]
	await park(sedan, (stand.pos as Vector2) + Vector2(-260, -40), PI)
	var sedan_at: Vector2 = sedan.global_position
	walker().place((stand.pos as Vector2) + ((stand.pos as Vector2) - (stand.cab as Vector2)).normalized() * 18.0, 0.0)
	await wait_physics_frames(3)
	main.travel.found[main.travel.network.stands.filter(func(s: Dictionary) -> bool: return s.district == "riverside")[0].id] = true
	var before: float = main.clock.minute
	await press_e()
	assert_true(main.modals.map_open, "where to?")
	var cm: CityMap = main.hud.city_map
	var ward_stand: String = main.travel.network.stands.filter(func(s: Dictionary) -> bool: return s.district == "riverside")[0].id
	while String(cm.fares[cm.fare_index].id) != ward_stand:
		main._unhandled_input(_key("ui_down"))
	var fare := int(cm.fares[cm.fare_index].fare)
	main._unhandled_input(_key("ui_accept"))
	await wait_physics_frames(3)
	money -= fare
	assert_eq(main.rackets.money, money, "the fare paid once")
	assert_gt(main.clock.minute, before + 5.0, "the night moved on")
	assert_eq(main.world.district_at(walker().global_position), "riverside")
	assert_lt(sedan.global_position.distance_to(sedan_at), 1.0, "the sedan in Halloran Square")
	assert_false((main.layout.bays[0].rect as Rect2).has_point(sedan.global_position), "his space at home empty")
	# the ward hears of the fight; the Journal says so
	main.rackets.job.learn("culprit")
	main.rackets.rumours.start("job_beaten", "lefty", main.rackets.night).known.append("eddie")
	main.modals.open_menu(true)
	menu = main.hud.game_menu  # (the menu of the game loaded since)
	assert_true((menu.standing[0].reasons as Array).has("you beat Lefty Moran with your fists"))
	assert_eq(menu.standing[0].moods.gangsters, "respectful")
	main.modals.open_menu(false)
	# home to bed, through the bedroom door
	assert_true(await walk_in_to(main.interiors.plan_named("home"), "bed"))
	await press_e()
	await answer_with("sleep")
	await wait_physics_frames(5)
	# ---- night two
	assert_eq(main.rackets.night, 2)
	assert_lt(main.fleet.my_car().global_position.distance_to(sedan_at), 1.0, "where he left it, the next evening")
	assert_false(main.buildings.directory.states.lights_on(shop.id), "the shop's lights still off")
	assert_true(main.travel.found.has(ward_stand), "the places he found, still known")
	assert_eq(main.casework.tracked, "rourke_lindqvist", "the job still followed")
	var money2: int = main.rackets.money
	await _reload()
	assert_eq(main.rackets.money, money2, "to the cent")
	assert_lt(main.fleet.my_car().global_position.distance_to(sedan_at), 1.0)
	var word := Standing.read(main.rackets, "riverside")
	assert_true((word.reasons as Array).has("you beat Lefty Moran with your fists"), "the word still about")
	assert_between(float(word.respect), 1.0, 2.0, "a night older, counting a little less")
