extends GutTest
## M020: a voice heard from Danny's place - by distance, through walls, from a car - and the
## conversation's ducking.


func test_distance_falls_smoothly_to_silence() -> void:
	assert_eq(VoiceSpace.distance_db(40.0), 0.0, "close: full")
	var last := 1.0
	for d in range(100, 960, 25):
		var amp := db_to_linear(VoiceSpace.distance_db(d))
		assert_lt(amp, last + 0.0001, "never louder further off")
		assert_lt(last - amp, 0.08, "no sudden drop (%d px)" % d)
		last = amp
	assert_eq(VoiceSpace.distance_db(VoiceSpace.REACH + 1.0), VoiceSpace.SILENT_DB, "out of reach")


func test_walls_and_the_car_muffle() -> void:
	var open := VoiceSpace.muffle("", "", false)
	assert_eq(open.db, 0.0)
	assert_eq(open.hz, VoiceSpace.OPEN_HZ, "same street: clear")
	assert_eq(VoiceSpace.muffle("copper_owl", "copper_owl", false).hz, VoiceSpace.OPEN_HZ, "same room: clear")
	var wall := VoiceSpace.muffle("copper_owl", "", false)
	assert_lt(wall.db, -6.0)
	assert_lt(wall.hz, 1000.0, "through a wall: dull")
	assert_eq(VoiceSpace.muffle("", "copper_owl", false).hz, wall.hz, "either way through")
	var next_room := VoiceSpace.muffle("card_room", "copper_owl", false)
	assert_gt(next_room.db, wall.db, "the next room: less than street and room")
	assert_gt(next_room.hz, wall.hz)
	var door := VoiceSpace.muffle("copper_owl", "", false, true)
	assert_gt(door.db, next_room.db, "through the open doorway: least")
	assert_gt(door.hz, next_room.hz)
	var car := VoiceSpace.muffle("", "", true)
	assert_lt(car.db, 0.0)
	assert_lt(car.hz, VoiceSpace.OPEN_HZ, "from inside the car: dulled")
	assert_lt(VoiceSpace.muffle("copper_owl", "", true).db, wall.db, "a wall and the car: both")


func test_the_conversation_ducks_by_kind_and_times() -> void:
	assert_almost_eq(db_to_linear(VoiceSpace.talk_db("voices", 1.0)), 0.2, 0.001, "other voices to a fifth")
	assert_almost_eq(db_to_linear(VoiceSpace.talk_db("ambience", 1.0)), 0.4, 0.001, "ambience to two fifths")
	assert_almost_eq(db_to_linear(VoiceSpace.talk_db("music", 1.0)), 0.5, 0.001, "music to a half")
	assert_eq(VoiceSpace.talk_db("music", 0.0), 0.0, "no talk: nothing down")
	# down in 0.3 s, back in 0.8 s
	var t := 0.0
	for i in 18:
		t = VoiceSpace.step_talk(t, true, 1.0 / 60.0)
	assert_almost_eq(t, 1.0, 0.001, "down by 0.3 s")
	for i in 30:
		t = VoiceSpace.step_talk(t, false, 1.0 / 60.0)
	assert_between(t, 0.3, 0.5, "half way back at 0.5 s")
	for i in 18:
		t = VoiceSpace.step_talk(t, false, 1.0 / 60.0)
	assert_almost_eq(t, 0.0, 0.001, "back by 0.8 s")
