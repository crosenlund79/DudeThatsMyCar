extends "res://tests/support/city_test.gd"
## M020: a street voice heard from where Danny stands - fainter as he walks off, dull through a
## wall or from inside a car - and stepping back while Danny talks to someone (a cry never does).


func TV() -> TownVoices:
	return main.game.town_voices


func before_each() -> void:
	quiet_streets = false
	await super()


func _newsboy() -> Pedestrian:
	for s in main.districts.streets():
		for p in s.locals:
			if p.lines.any(func(t: String) -> bool: return t.begins_with("Extra!")):
				return p
	return null


func test_heard_from_danny_not_the_camera() -> void:
	var boy := _newsboy()
	assert_not_null(boy)
	boy.brain.set("speed", 0.0)
	walker().place(boy.body.global_position + Vector2(60, 0), 0.0)
	await wait_physics_frames(2)
	TV().chatter(boy.body, boy.lines[0])
	assert_true(TV().speaking())
	await wait_physics_frames(10)
	var near_db: float = TV().player.volume_db
	assert_almost_eq(TV().space_db, 0.0, 1.0, "close by: full")
	assert_almost_eq(TV().space_hz, VoiceSpace.OPEN_HZ, 1.0, "the same street: clear")
	# Danny walks off; the camera is not the ear
	walker().place(boy.body.global_position + Vector2(0, 600), 0.0)
	await wait_physics_frames(40)
	var d := walker().global_position.distance_to(boy.body.global_position)
	assert_almost_eq(TV().space_db, VoiceSpace.distance_db(d), 1.0, "fainter by his distance")
	assert_lt(TV().player.volume_db, near_db - 6.0)
	# in a car: duller
	TV().stop()
	var c := roadster()
	park(c, boy.body.global_position + Vector2(100, 40), 0.0)
	await seat_in(c)
	assert_not_null(player().car)
	TV().chatter(boy.body, boy.lines[0])
	TV()._chatter_at = -1000.0
	if not TV().speaking():
		TV().speak(boy.body, VoiceCast.town_name(boy.lines[0]), TownVoices.TALK)
	await wait_physics_frames(20)
	assert_almost_eq(TV().space_hz, VoiceSpace.CAR_HZ, 50.0, "from inside the car: dull")
	assert_lt(Soundscape.cutoff_of(TownVoices.BUS), 2000.0, "on its bus")


func test_through_a_wall() -> void:
	var boy := _newsboy()
	var plan: InteriorPlan = main.interiors.plan_named("copper_owl")
	walker().place(plan.outside_door(0, 40.0), 0.0)
	await wait_physics_frames(5)
	assert_true(await walk_in_to(plan, "augie"))
	assert_eq(main.interiors.current, plan)
	TV().stop()
	boy.body.place(plan.outside_door(0, 90.0), 0.0)
	TV().speak(boy.body, VoiceCast.town_name(boy.lines[0]), TownVoices.TALK)
	assert_true(TV().speaking())
	await wait_physics_frames(20)
	assert_almost_eq(TV().space_hz, VoiceSpace.WALL_HZ, 30.0, "from the street into the club: dull")
	assert_lt(TV().target.db, VoiceSpace.distance_db(walker().global_position.distance_to(boy.body.global_position)) - 6.0,
		"and quieter")


func test_a_conversation_ducks_the_rest_and_restores_it() -> void:
	await talk_to("copper_owl", "augie")
	assert_ne(main.dialogue.talking, "")
	await wait_physics_frames(25)
	var s: Soundscape = main.soundscape
	assert_almost_eq(s.talk, 1.0, 0.001, "down within 0.3 s")
	assert_almost_eq(db_to_linear(s.back_db("music")), 0.5, 0.02, "music to about half")
	assert_almost_eq(db_to_linear(s.back_db("ambience")), 0.4, 0.02, "ambience to about two fifths")
	# a street voice nearby: a fifth; a cry: untouched
	var boy := _newsboy()
	boy.body.place(walker().global_position + Vector2(30, 0), 0.0)
	TV().speak(boy.body, VoiceCast.town_name(boy.lines[0]), TownVoices.TALK)
	await wait_physics_frames(2)
	var talk_level: float = TV().player.volume_db
	TV().stop()
	TV().speak(boy.body, VoiceCast.town_name(boy.lines[0]), TownVoices.URGENT)
	await wait_physics_frames(2)
	assert_almost_eq(TV().player.volume_db - talk_level, -VoiceSpace.talk_db("voices", 1.0), 0.5,
		"other voices at a fifth; a cry at full")
	TV().stop()
	# walking away: everything comes back
	await press_e()
	assert_eq(main.dialogue.talking, "")
	await wait_physics_frames(int(60 * (VoicePlayer.FADE + 0.85)))  # (his recorded line fades out first)
	assert_almost_eq(s.talk, 0.0, 0.001, "back within 0.8 s of the voice ending")
	assert_eq(s.back_db("music"), 0.0, "restored")
