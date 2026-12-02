extends "res://tests/support/city_test.gd"
## M017 the city heard: the regulars now and then in their own (pool) voices;
## a shot and the street holds its breath - the talk stops, someone near cries
## out in a voice that fits them, a dog and a window where people live, then
## talk comes back by degrees; Augie greets Danny as he walks into the Copper
## Owl; a shop near Danny pulls its shutter down when it closes; a delivery
## man's crate is heard set down; somebody nearly run down shouts; a beat cop's
## remark in his voice; the river by the yards' water; the template tug gives
## way to the recorded one.


func TV() -> TownVoices:
	return main.game.town_voices


func before_each() -> void:
	quiet_streets = false
	await super()


func _local_with(text_start: String) -> Pedestrian:
	for s in main.districts.streets():
		for p in s.locals:
			if p.lines.any(func(t: String) -> bool: return t.begins_with(text_start)):
				return p
	return null


func _passer(g: String) -> Pedestrian:
	for s in main.districts.streets():
		for p in s.pedestrians:
			if p.active and not p.body.down and VoiceCast.gender_of_look(p.look) == g:
				return p
	return null


func test_the_regulars_heard_now_and_then() -> void:
	var newsboy := _local_with("Extra!")
	assert_not_null(newsboy, "the ward's newsboy")
	walker().place(newsboy.body.global_position + Vector2(80, 0), 0.0)
	await wait_physics_frames(2)
	var line: String = newsboy.lines[0]
	TV().chatter(newsboy.body, line)
	assert_eq(main.street_lines.line_of(newsboy.body), line)
	assert_eq(TV().last, VoiceCast.town_name(line), "his voice")
	assert_true(TV().speaking())
	var voiced: int = TV().stats.voiced
	TV().chatter(newsboy.body, newsboy.lines[1])
	assert_eq(TV().stats.voiced, voiced, "the next only in words: not every line is voiced")


func test_a_shot_and_the_street_holds_its_breath() -> void:
	main.clock.set_time(21 * 60.0)
	walker().place(Vector2(1900, 600), 0.0)
	var woman := _passer("f")
	assert_not_null(woman)
	woman.body.place(Vector2(1960, 600), 0.0)
	await wait_physics_frames(25)
	TV().gunfire(Vector2(1900, 600))
	assert_eq(TV().stats.cries, 1, "someone near cries out")
	assert_true(TV().last.begins_with("voice/town/"))
	var said := ""
	for r in VoiceCast.GUNFIRE.f:
		if TV().last == VoiceCast.town_name(r[0]):
			said = r[0]
	assert_ne(said, "", "in a woman's voice, a woman's words")
	assert_false(TV().talk_allowed(), "nobody chats")
	assert_true(main.game.zone_audio.hush_until > 0.0, "the zone's one-shots hold off")
	var local := _local_with("Extra!")
	TV().chatter(local.body, local.lines[0])
	assert_eq(main.street_lines.line_of(local.body), "", "the newsboy keeps quiet")
	TV()._clock += TownVoices.HUSH + TownVoices.RESUME + 1.0
	assert_true(TV().talk_allowed(), "talk comes back")


func test_augie_says_hello_as_danny_walks_in() -> void:
	var plan: InteriorPlan = main.interiors.plan_named("copper_owl")
	walker().place(plan.outside_door(0, 40.0), 0.0)
	await wait_physics_frames(5)
	assert_true(await walk_in_to(plan, "augie"))
	await wait_physics_frames(5)
	assert_eq(TV().stats.augie, 1, "Augie looks up")
	assert_true(String(main.voice.current).begins_with("file:voice/augie/"), "in his own voice")
	assert_eq(main.overhead.speaker, main.interiors.view_of("copper_owl").people.augie, "the words over his head")
	assert_true(VoiceCast.AUGIE_HELLOS.has(main.overhead.label.text))
	assert_false(TV().greet_at_the_owl(), "not again at once")


func test_a_shop_pulls_its_shutter_down_at_closing() -> void:
	var shop := {}
	for r in main.buildings.directory.by_district.riverside:
		if String(r.template) in Buildings.SHUTTER_SHOPS and (r.hours as Array).size() == 2:
			shop = r
			break
	assert_false(shop.is_empty(), "a ward shop with hours")
	walker().place((shop.entrance as Vector2) + (shop.side as Vector2) * 60.0, 0.0)
	await wait_physics_frames(3)
	var close := float(shop.hours[1])
	main.buildings._shutters(close - 1.0)
	main.buildings._shutters(close + 0.5)
	assert_eq(main.buildings.shutters, 1, "its shutter, as its hours end")
	main.buildings._shutters(close + 120.0)
	assert_eq(main.buildings.shutters, 1, "not across a jump of the clock")


func test_a_crate_set_down_and_a_shout_at_a_car() -> void:
	walker().place(Vector2(1900, 600), 0.0)
	await wait_physics_frames(3)
	TV().delivered(Vector2(1950, 620))
	assert_eq(TV().stats.deliveries, 1, "the crate heard where it is set down")
	# Danny at the wheel, fast, a passer-by jumping out of the way
	var car := roadster()
	await seat_in(car)
	var man := _passer("m")
	car.place(Transform2D(0.0, Vector2(2200, 600)))
	man.body.place(Vector2(2280, 610), 0.0)
	car.model.velocity = Vector2(200, 0)
	TV()._shout_at = -1000.0
	TV().dodged(man)
	assert_eq(TV().stats.shouts, 1, "he shouts at the car")
	assert_ne(main.street_lines.line_of(man.body), "")


func test_a_coppers_remark_in_his_voice() -> void:
	var o: PoliceOfficer = main.police.officer
	walker().place(o.body.global_position + Vector2(50, 0), 0.0)
	await wait_physics_frames(30)
	var his := []
	for mood in PoliceForce.MOODS:
		for t in PoliceForce.MOODS[mood]:
			his.append(VoiceCast.town_name(t))
	for pp in main.layout.police_posts:
		his.append(VoiceCast.town_name(pp.line))
	assert_true(his.has(TV().last), "the beat cop's word, in his voice: " + TV().last)


func test_the_river_by_every_districts_water_and_one_tug() -> void:
	var yards: DistrictLayout = main.world.layouts.yards
	assert_false(yards.water.is_empty())
	var w: Rect2 = yards.water[0]
	var by_water := Vector2(w.get_center().x, w.position.y - 40.0) if w.position.y > yards.bounds.position.y + 50.0 \
		else Vector2(w.position.x - 40.0, w.get_center().y)
	var l := SoundscapeMix.listen(main.layout, null, by_water, null, false, 1.0, main.soundscape.waters)
	assert_gt(float(l.river), 0.5, "the river heard by the yards' water")
	walker().place(Vector2(1900, 600), 0.0)
	await wait_physics_frames(5)
	assert_true(bool(main.soundscape.distant_yield.get("foghorn", false)), "the recorded tug's horn ships: the template one gives way")
