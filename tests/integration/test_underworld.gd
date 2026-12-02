extends "res://tests/support/city_test.gd"
## M019: the price of everything. Madame Lavigne's house at the Bohemia and
## its people; squaring Sergeant Malloy for her (his price rising every week);
## a district's patrolman bought for a night or a week - and looking away from
## a stolen car - or refusing, honest, and remembering; arrangements lapsing;
## raids on an unprotected house; Lottie's train; Nell's brick; what Danny
## knows and has done in the Journal; all of it in the save.


func _u() -> Corruption:
	return main.rackets.underworld


func _say(who: String, step: String) -> Dictionary:
	var ctx: Dictionary = main.dialogue.context()
	ctx["night"] = main.rackets.night
	return main.game.talk.choose(who, step, ctx)


func _next_night() -> void:
	main.night.pass_minutes(main.clock.end_minute() - main.clock.minute)


func test_the_bohemia_is_a_house_with_its_people() -> void:
	var l: DistrictLayout = main.world.layouts["market"]
	var plans := l.interiors.filter(func(p: InteriorPlan) -> bool: return p.id == "bohemia")
	assert_eq(plans.size(), 1, "Madame Lavigne's house in the Hotel Bohemia")
	var ids := (plans[0] as InteriorPlan).people.map(func(p: Dictionary) -> String: return p.id)
	for who in ["gus", "odette", "lottie", "mae", "clara", "malloy"]:
		assert_has(ids, who)
		assert_false(_say(who, "hello").is_empty(), "%s has words" % who)
	assert_true(Routines.in_room("lottie", 1400.0), "the girls at night")
	assert_false(Routines.in_room("lottie", 2160.0), "not at noon")
	assert_true(Routines.in_room("odette", 2400.0), "Madame does her books in the afternoon")


func test_squaring_malloy_for_madame() -> void:
	main.rackets.money = 20000
	_say("gus", "madame")
	_say("odette", "costs")
	_say("odette", "take_job")
	assert_eq(main.rackets.money, 25000, "Madame's fifty dollars")
	var hello := _say("malloy", "hello")
	assert_true((hello.options as Array).any(func(o: Dictionary) -> bool: return o.id == "house"))
	_say("malloy", "house")
	assert_eq(main.rackets.money, 21000, "forty to Malloy")
	assert_true(_u().active("house", main.rackets.night))
	assert_eq(_u().price("house"), Corruption.HOUSE_WEEKLY + Corruption.HOUSE_RISE, "next week it's dearer")
	_say("odette", "done")
	assert_true(_u().knows("quilty_bohemia"), "and she shows him a line of her ledger")


func test_a_patrolman_bought_for_the_night_looks_away() -> void:
	main.rackets.money = 10000
	assert_false(main.police.looks_away(main.officer))
	_say("beat:riverside", "dinner")
	assert_true(_u().looks_away("riverside", main.rackets.night))
	assert_true(main.police.looks_away(main.officer), "Duffy is short-sighted tonight")
	var c := roadster()
	main.officer.body.place(c.global_position + Vector2(0, -80), 0.0)
	await wait_physics_frames(2)
	await seat_in(c)
	assert_eq(main.fleet.thefts_witnessed, 0, "he saw nothing")
	await _next_night()
	assert_false(_u().looks_away("riverside", main.rackets.night), "one night only")


func test_an_honest_patrolman_refuses_and_remembers() -> void:
	main.rackets.money = 10000
	var page := _say("beat:halloran", "dinner")
	assert_string_contains(String(page.text), "Put that away")
	assert_eq(main.rackets.money, 10000, "no money taken")
	assert_gt(_u().heat, 0.0, "the precinct has heard")
	assert_false(_u().looks_away("halloran", main.rackets.night))


func test_an_arrangement_lapses_unpaid_and_raids_follow_an_unprotected_house() -> void:
	main.rackets.money = 10000
	_say("beat:riverside", "regular")
	assert_true(_u().active("beat:riverside", main.rackets.night))
	_say("gus", "hello")
	var raids := 0
	for k in 9:
		await _next_night()
		if _u().bohemia_closed(main.rackets.night):
			raids += 1
	assert_false(_u().active("beat:riverside", main.rackets.night), "a week unpaid: the arrangement is off")
	assert_true(bool(_u().arrangements["beat:riverside"].lapsed))
	assert_gt(raids, 0, "the precinct raids a house nobody has squared")


func test_lottie_takes_her_train_and_nell_sends_a_brick() -> void:
	main.rackets.money = 10000
	_say("lottie", "stay")
	_say("lottie", "free")
	assert_eq(main.rackets.money, 4000)
	assert_true(_u().knows("malloy_nell"), "what she knew about Malloy")
	_u().flags.bohemia_known = true
	_u().flags.nell = "pressing"
	_say("nell", "refuse")
	await _next_night()
	main.game.underworld_life.sync_people()
	var v: InteriorView = main.interiors.view_of("bohemia")
	if v != null:
		assert_true(v.away.has("lottie"), "on the morning train")
	assert_true(_u().log.any(func(e: Dictionary) -> bool: return String(e.text).contains("brick")), "Nell's regards")
	var rows: Array = _u().journal_rows(main.rackets.night)
	assert_true(rows.any(func(r: Array) -> bool: return String(r[1]).contains("Malloy")), "the Journal knows what he knows")


func test_it_is_all_in_the_save() -> void:
	main.rackets.money = 10000
	_say("beat:riverside", "regular")
	_say("clara", "buy")
	_u().add_heat(2.0)
	var d: Dictionary = JSON.parse_string(JSON.stringify(main.rackets.to_dict()))
	var r2 := Rackets.new()
	r2.from_dict(d)
	assert_true(r2.underworld.active("beat:riverside", main.rackets.night))
	assert_true(r2.underworld.knows("pettit_book"))
	assert_almost_eq(r2.underworld.heat, _u().heat, 0.01)
	var old := d.duplicate(true)
	old.erase("underworld")
	var r3 := Rackets.new()
	r3.from_dict(old)
	assert_false(r3.underworld.active("beat:riverside", main.rackets.night), "an older save: nobody bought yet")
