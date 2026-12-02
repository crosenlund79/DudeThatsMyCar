extends "res://tests/support/city_test.gd"
## M016 the street's exchanges in the game: two people near Danny talk about
## him as their district sees him (curious in his own ward; wary once talk of
## a shooting has gone round), the beat cop has a word and Danny answers, one
## line at a time over their heads; an exchange is not heard again soon and
## nobody speaks in two; nothing while he talks to somebody; a line plays its
## recording when somebody has made one (and only the words otherwise);
## shopkeepers greet him by what the ward has heard; the Journal has the word
## on him.

var _tmp := ""


func before_each() -> void:
	street_talk = true
	quiet_streets = false
	await super()


func after_each() -> void:
	super()
	if _tmp != "":
		for f in DirAccess.get_files_at(_tmp.path_join("audio/voice/street")):
			DirAccess.remove_absolute(_tmp.path_join("audio/voice/street").path_join(f))


func S() -> StreetTalk:
	return main.street_talk


## Two of the ward's passers-by brought to Danny, a step apart.
func _two_beside_him() -> Array:
	var out := []
	for life in main.districts.streets():
		if life.layout.id != "riverside":
			continue
		for p in life.pedestrians:
			if p.active and not p.body.down and p.look != "characters/worker" and out.size() < 2:
				out.append(p)
	assert_eq(out.size(), 2, "two passers-by in the ward")
	var at := walker().global_position
	out[0].body.place(at + Vector2(60, 0), 0.0)
	out[1].body.place(at + Vector2(110, 10), 0.0)
	return out


## Everybody else well out of earshot (somewhere else in the ward).
func _away_from_everyone_else(at: Vector2) -> void:
	var far := Vector2(-1200, 1450) if at.x > 600.0 else Vector2(3300, 1450)
	for o in main.police.officers():
		if o.body.global_position.distance_to(at) < 600.0:
			o.body.place(far, 0.0)
	for life in main.districts.streets():
		for p in life.everyone():
			if p.body.global_position.distance_to(at) < 600.0:
				p.body.place(far + Vector2(0, 40), 0.0)


func test_two_passers_by_about_him_as_his_ward_sees_him() -> void:
	main.clock.set_time(21 * 60.0)
	walker().place(Vector2(1900, 600), 0.0)
	_away_from_everyone_else(walker().global_position)
	var pair := _two_beside_him()
	await wait_physics_frames(2)
	var kinds := {}
	for i in 12:
		S().spoke.clear()
		S().queue.clear()
		if i % 4 == 0:
			S().heard.clear()  # (each exchange rests a while after it is heard)
		assert_true(S().try_exchange(main.clock.minute), "something to say")
		kinds[S().last.kind] = true
		assert_eq(S().last.district, "riverside")
		if S().last.kind == "about":
			assert_true(String(S().last.id).begins_with("about.curious"), "his own ward knows his face: %s" % S().last.id)
	assert_true(kinds.has("about") or kinds.has("pair") or kinds.has("greet"))
	assert_gt(main.street_lines.speaking(), 0, "said over their heads")
	# word of a shooting goes round the ward: now they keep their distance
	main.rackets.rumours.start("shot", "novak", main.rackets.night)
	S()._standing_left = 0.0
	var wary := 0
	for i in 12:
		S().spoke.clear()
		S().heard.clear()
		S().queue.clear()
		S().try_exchange(main.clock.minute)
		assert_eq(S().last.mood, "wary" if S().last.group == "civilians" else S().last.mood)
		if S().last.kind == "about":
			assert_true(String(S().last.id).begins_with("about.wary"), S().last.id)
			wary += 1
	assert_gt(wary, 0, "they talk about him warily")


func test_one_line_at_a_time_and_not_again_soon() -> void:
	main.clock.set_time(21 * 60.0)
	walker().place(Vector2(1900, 600), 0.0)
	_away_from_everyone_else(walker().global_position)
	var pair := _two_beside_him()
	await wait_physics_frames(2)
	assert_true(S().try_exchange(main.clock.minute))
	var first: String = S().last.id
	var lines_before: int = S().stats.lines
	assert_eq(lines_before, 1, "the first line at once")
	S().clock(main.clock.minute, StreetTalk.LINE_GAP + 0.1)
	assert_eq(S().stats.lines, 2, "the next a moment later")
	assert_true(S().spoke.has(pair[0].body.get_instance_id()) or S().spoke.has(pair[1].body.get_instance_id()))
	S().queue.clear()
	# the same two have had their say tonight
	assert_false(S().try_exchange(main.clock.minute) and (S().last.kind in ["about", "pair"]), "nobody speaks in two exchanges a night")
	S().spoke.clear()
	S().queue.clear()
	for i in 8:
		S().spoke.clear()
		S().queue.clear()
		if S().try_exchange(main.clock.minute + 1.0):
			assert_ne(String(S().last.id), first, "not the same exchange again so soon")


func test_the_beat_cop_has_a_word_and_danny_answers() -> void:
	var at: Vector2 = main.police.officer.body.global_position + Vector2(40, 0)
	_away_from_everyone_else(at)
	main.police.officer.body.place(at - Vector2(40, 0), 0.0)
	walker().place(at, 0.0)
	await wait_physics_frames(2)
	assert_true(S().try_exchange(main.clock.minute))
	assert_eq(S().last.kind, "cop")
	assert_eq(S().last.mood, "watchful", "he knows Rourke's man when he sees him")
	assert_ne(main.street_lines.line_of(main.police.officer.body), "", "the copper speaks")
	S().clock(main.clock.minute, StreetTalk.LINE_GAP + 0.1)
	assert_ne(main.street_lines.line_of(walker()), "", "Danny answers")


## M017: the exchanges' lines ship recorded (VoiceCast): a woman's line from a woman, a man's from a man - the
## two put the right way round - and a line whose voice does not fit the speaker stays words only.
func test_a_recorded_line_plays_from_someone_it_fits() -> void:
	main.clock.set_time(21 * 60.0)
	walker().place(Vector2(1900, 600), 0.0)
	_away_from_everyone_else(walker().global_position)
	var woman := _one("f", Vector2(60, 0))
	var man := _one("m", Vector2(110, 10))
	await wait_physics_frames(2)
	var e: Dictionary = ExchangeBook.EXCHANGES.filter(func(x: Dictionary) -> bool: return x.id == "about.curious.1")[0]
	S().play(e, man.body, woman.body, main.clock.minute)  # (passed the wrong way round)
	assert_eq(main.street_lines.line_of(woman.body), "Ain't that Dimes Mercer?", "the woman's line is hers")
	assert_eq(S().stats.voiced, 1, "and in a woman's voice")
	assert_eq(main.game.town_voices.last, "voice/street/about_curious_1_1")
	# two men: the woman's line stays words
	main.game.town_voices.stop()
	var other := _one("m", Vector2(60, 40), man)
	S().queue.clear()
	var voiced: int = S().stats.voiced
	S().play(e, other.body, man.body, main.clock.minute)
	assert_ne(main.street_lines.line_of(other.body) + main.street_lines.line_of(man.body), "", "the words are said")
	assert_eq(S().stats.voiced, voiced, "but not in a woman's voice")


## A passer-by of sex `g` in the ward put beside Danny at `off` (not `but`).
func _one(g: String, off: Vector2, but: Pedestrian = null) -> Pedestrian:
	for life in main.districts.streets():
		if life.layout.id != "riverside":
			continue
		for p in life.pedestrians + life.locals:
			if p != but and p.active and not p.body.down and VoiceCast.gender_of_look(p.look) == g and p.lines.is_empty():
				p.body.place(walker().global_position + off, 0.0)
				return p
	assert_true(false, "a %s passer-by in the ward" % g)
	return null


## Soundscape Preparation: a recorded line longer than the usual pause is said to the end before the next.
func test_a_long_recording_is_never_cut_off() -> void:
	main.clock.set_time(21 * 60.0)
	walker().place(Vector2(1900, 600), 0.0)
	_away_from_everyone_else(walker().global_position)
	var woman := _one("f", Vector2(60, 0))
	var man := _one("m", Vector2(110, 10))
	await wait_physics_frames(2)
	_tmp = OS.get_user_data_dir().path_join("street_voices_%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(_tmp.path_join("audio/voice/street"))
	var f := FileAccess.open(_tmp.path_join("audio/voice/street/about_curious_1_1.wav"), FileAccess.WRITE)
	f.store_buffer(_wav_bytes(22050 * 4))  # four seconds (the user's own, in place of the one that ships)
	f.close()
	main.resolver.override_root = _tmp
	main.resolver._audio_cache.erase("voice/street/about_curious_1_1")
	var e: Dictionary = ExchangeBook.EXCHANGES.filter(func(x: Dictionary) -> bool: return x.id == "about.curious.1")[0]
	S().play(e, woman.body, man.body, main.clock.minute)
	assert_eq(S().stats.voiced, 1)
	var voice: AudioStreamPlayer2D = S().layer_players()[0][1]
	assert_eq(voice.bus, TownVoices.BUS, "M020: its own bus (walls, the car), into Voice")
	assert_eq(AudioServer.get_bus_send(AudioServer.get_bus_index(TownVoices.BUS)), &"Voice")
	assert_eq(main.game.town_voices.process_mode, Node.PROCESS_MODE_PAUSABLE, "waits under the menu")
	S().clock(main.clock.minute, StreetTalk.LINE_GAP + 0.1)
	assert_eq(S().stats.lines, 1, "the usual pause: the recording is still being said")
	S().clock(main.clock.minute, 4.0 + StreetTalk.AFTER_VOICE - StreetTalk.LINE_GAP)
	assert_eq(S().stats.lines, 2, "said to the end, then the answer")


func test_shopkeepers_greet_him_by_what_the_ward_has_heard() -> void:
	var talk: Conversations = main.talk
	var shop := {}
	for r in main.buildings.directory.by_district.riverside:
		if r.template == "corner_shop":
			shop = r
			break
	var keeper := "occ/%s/0" % shop.id
	var page := talk.open(keeper, {"minute": 21 * 60.0})
	assert_string_contains(String(page.text), "Mercer", "the ward knows Rourke's man: Mr. Mercer")
	main.rackets.rumours.start("shot", "novak", main.rackets.night)
	main.rackets.rumours.start("threat", "sal", main.rackets.night)
	page = talk.open(keeper, {"minute": 21 * 60.0})
	assert_true(String(page.text).contains("trouble") or String(page.text).contains("W-what"), "frightened now: %s" % page.text)


func test_the_word_on_him_in_the_journal() -> void:
	main.rackets.rumours.start("job_beaten", "lefty", main.rackets.night).known.append("eddie")
	main.modals.open_menu(true)
	var menu: GameMenu = main.hud.game_menu
	menu.show_page("notebook")
	assert_gt(menu.standing.size(), 0)
	assert_eq(menu.standing[0].name, "Riverside Ward")
	assert_eq(menu.standing[0].moods.gangsters, "respectful")
	assert_true((menu.standing[0].reasons as Array).has("you beat Lefty Moran with your fists"))
	menu.next_section()
	assert_true(menu.on_standing, "Tab: the word on you")
	main.modals.open_menu(false)


## A short mono 16-bit PCM WAV (as test_asset_resolver makes them).
func _wav_bytes(samples: int) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(samples * 2)
	for k in samples:
		data.encode_s16(k * 2, int(sin(k * 0.05) * 8000.0))
	var b := PackedByteArray()
	b.append_array("RIFF".to_ascii_buffer())
	var n := PackedByteArray()
	n.resize(4)
	n.encode_u32(0, 36 + data.size())
	b.append_array(n)
	b.append_array("WAVEfmt ".to_ascii_buffer())
	var fmt := PackedByteArray()
	fmt.resize(20)
	fmt.encode_u32(0, 16)
	fmt.encode_u16(4, 1)
	fmt.encode_u16(6, 1)
	fmt.encode_u32(8, 22050)
	fmt.encode_u32(12, 44100)
	fmt.encode_u16(16, 2)
	fmt.encode_u16(18, 16)
	b.append_array(fmt)
	b.append_array("data".to_ascii_buffer())
	var m := PackedByteArray()
	m.resize(4)
	m.encode_u32(0, data.size())
	b.append_array(m)
	b.append_array(data)
	return b
