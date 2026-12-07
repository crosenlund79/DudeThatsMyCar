extends "res://tests/support/city_test.gd"
## Streets Alive: the ordinary rooms inhabited while Danny is in them - a club's
## drinkers, a lunchroom's customers, a lodging's parlour, a workshop's hands -
## by the hour, never at the door, coming and going, out of the door at a shot,
## gone when he leaves; a radio playing the programme with its words, ducked
## under a conversation, fading with distance; his own set turned on with E.


func before_each() -> void:
	crowd = true
	await super.before_each()


func B() -> Buildings:
	return main.buildings


func _at_hour(h: float) -> float:
	var m := h * 60.0
	return m + 1440.0 if m < 1170.0 else m


## A room of `template` open at `hour` in any district, made, with Danny standing inside its door.
func _enter(template: String, hour: float) -> InteriorPlan:
	main.weather.force("clear")
	main.clock.set_time(_at_hour(hour))
	for district in main.world.order:
		for r in B().directory.by_district.get(district, []):
			if r.template != template or (r.access == "restricted" and not template in ["workshop", "storage"]) or not BuildingCatalog.opens(r, main.clock.minute):
				continue
			if district != "riverside":
				main.world.load_now(district)
			walker().place((r.entrance as Vector2) + (r.side as Vector2) * 30.0, 0.0)
			main.camera.snap_to(walker())
			await wait_physics_frames(2)
			B().update(walker().global_position, main.clock.minute)
			await wait_physics_frames(1)
			var plan: InteriorPlan = main.interiors.plan_named("bld/" + String(r.id))
			if plan == null:
				continue
			walker().place(plan.inside_door(0, 30.0), -PI / 2)
			await wait_physics_frames(4)
			if main.interiors.current == plan:
				return plan
	return null


func test_each_kind_of_room_is_inhabited_by_the_hour() -> void:
	for t in [["nightclub", 23.0, 2], ["diner", 12.5, 1], ["rooming_house", 20.0, 1], ["workshop", 15.0, 1]]:
		var plan := await _enter(String(t[0]), float(t[1]))
		if plan == null:
			gut.p("no open %s found" % t[0])
			continue
		var life := B().life
		assert_not_null(life, "%s has its life" % t[0])
		gut.p("%s %s: %d places, %d people, radio %s" % [t[0], plan.id, life.places.size(), life.people.size(), life.radio != null])
		assert_gt(life.places.size(), 0, "%s has places to be" % t[0])
		assert_true(life.people.size() >= mini(int(t[2]), life.places.size()), "%s has people at this hour" % t[0])
		var door := plan.door_centre(0)
		for p in life.people:
			assert_gt((p.w as Walker).global_position.distance_to(door), RoomLife.DOOR_FREE - 1.0, "nobody stands in the doorway")
		walker().place(plan.outside_door(0, 40.0), PI / 2)
		await wait_physics_frames(3)
		await wait_seconds(1.0)
		assert_false(is_instance_valid(life), "%s's people go when he leaves" % t[0])


func test_a_quiet_hour_is_quiet() -> void:
	var plan := await _enter("diner", 4.5)
	if plan == null:
		plan = await _enter("diner", 6.5)
	assert_not_null(plan, "an open lunchroom")
	var busy_now := B().life.people.size()
	var plan2 := await _enter("diner", 12.5)
	assert_not_null(plan2)
	gut.p("early %d, noon %d" % [busy_now, B().life.people.size()])
	assert_true(B().life.people.size() >= busy_now, "noon at least as busy as the small hours")


func test_people_come_and_go_and_run_at_a_shot() -> void:
	var plan := await _enter("nightclub", 23.0)
	assert_not_null(plan, "an open club")
	var life := B().life
	life._next_churn = 0.0
	life._t = 0.0
	for p in life.people:
		p.until = 0.5  # (they have stayed their time)
	await wait_seconds(4.0)
	assert_gt(life.stats.left + life.stats.came, life.people.size() - 1, "some left or came")
	var before := life.people.size()
	main.player.fired.emit(walker().global_position, Vector2.RIGHT)
	await wait_physics_frames(2)
	if before > 0:
		assert_eq(life.people.filter(func(p: Dictionary) -> bool: return p.state == "flee").size(), life.people.size(), "every one making for the door")
	await wait_seconds(6.0)
	gut.p("came %d left %d fled %d, still %d" % [life.stats.came, life.stats.left, life.stats.fled, life.people.size()])
	assert_eq(life.people.filter(func(p: Dictionary) -> bool: return not (p.w as Walker).down).size(), 0, "out of the door")


func test_the_radio_plays_the_programme_and_ducks() -> void:
	var plan := await _enter("diner", 12.5)
	assert_not_null(plan, "an open lunchroom")
	var life := B().life
	assert_not_null(life.radio, "a set on the back bar")
	assert_true(life.radio_on, "on in the day")
	await wait_physics_frames(3)
	assert_ne(life.caption, "", "its words: %s" % life.caption)
	assert_eq(RadioPlan.programme(12.0 * 60.0 + 1.0), "news")
	assert_eq(RadioPlan.programme(15.0 * 60.0 + 20.0), "sports")
	assert_eq(RadioPlan.programme(20.0 * 60.0 + 20.0), "serial")
	assert_eq(RadioPlan.programme(3.0 * 60.0), "", "off the air at three in the morning")
	assert_eq(RadioPlan.programme(59.0), "signoff")
	# a conversation ducks it (the music level's step back)
	life.radio.stream = AudioStreamGenerator.new()
	life.radio.play()
	await wait_physics_frames(2)
	var open_db := life.radio.volume_db
	main.soundscape.talk = 1.0
	await wait_physics_frames(2)
	assert_lt(life.radio.volume_db, open_db - 3.0, "down under a conversation")
	main.soundscape.talk = 0.0
	assert_eq(life.radio.bus, "Music", "on the Music level")
	assert_eq(life.radio.max_distance, RoomLife.RADIO_REACH, "fades across the room")


func test_his_own_radio_and_the_odd_rat() -> void:
	var home: InteriorPlan = null
	for p in main.interiors.plans:
		if p.is_home:
			home = p
	assert_not_null(home)
	main.clock.set_time(_at_hour(23.5))
	walker().place(home.inside_door(0, 30.0), -PI / 2)
	await wait_physics_frames(4)
	assert_eq(main.interiors.current, home)
	var life := B().life
	assert_not_null(life, "his flat has its life")
	assert_not_null(life.radio, "his set")
	assert_false(life.radio_on, "off until he turns it on")
	walker().place(life.radio_node.global_position + Vector2(0, 18), -PI / 2)
	await wait_physics_frames(2)
	var s: Dictionary = main.interactions.spot()
	assert_eq(String(s.get("id", "")), "radio", "E at his radio")
	await press_e()
	assert_true(life.radio_on, "on")
	await press_e()
	assert_false(life.radio_on, "off again")
	life._rat_at = 0.0
	await wait_physics_frames(3)
	assert_eq(life.stats.rats, 1, "a rat late at night")
	walker().place(life._rat.global_position + Vector2(20, 0), 0.0)
	await wait_seconds(2.0)
	assert_null(life._rat, "into the skirting when he comes near")
