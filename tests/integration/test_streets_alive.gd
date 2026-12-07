extends "res://tests/support/city_test.gd"
## Streets Alive: the crowd by place and hour, the districts' differences, the
## street scenes (a paper bought, a pickpocket warned of, felt and caught),
## gunfire breaking a scene up, districts let go and built again, traffic that
## keeps moving, and nothing of it in the save.


func before_each() -> void:
	quiet_streets = false
	crowd = true
	await super.before_each()


## Clock minutes for an hour of the day (the night's clock runs 7:30 pm .. 7:30 pm).
func _at_hour(h: float) -> float:
	var m := h * 60.0
	return m + 1440.0 if m < 1170.0 else m


func _go(id: String, at: Vector2, hour: float) -> StreetLife:
	main.weather.force("clear")  # (the musician and the pigeons stay in out of the rain)
	main.clock.set_time(_at_hour(hour))
	main.dev.go_to_point(at, id)
	await wait_physics_frames(3)
	var s := _street(id)
	for k in 3:
		s.recount()
		await wait_physics_frames(1)
	return s


func _street(id: String) -> StreetLife:
	for s in main.districts.streets():
		if s.layout.id == id:
			return s
	return null


func _pavement(id: String) -> Vector2:
	var l: DistrictLayout = main.world.layouts[id]
	return StreetLife.point_along(l.walk_routes[0], 0.5)


func test_the_crowd_follows_the_hour() -> void:
	var s := await _go("riverside", _pavement("riverside"), 21.5)
	var view: Rect2 = main.camera.view_rect()
	var evening := s.crowd.wanted(view, _at_hour(21.5))
	var late := s.crowd.wanted(view, _at_hour(3.5))
	var noon := s.crowd.wanted(view, _at_hour(12.0))
	assert_gt(evening, late, "the ward's evening busier than half past three")
	assert_gt(noon, late, "and the day too")
	assert_gt(s.crowd.people.size(), 0, "people out round the camera")
	assert_lte(s.crowd.people.size(), Crowd.MAX_PEOPLE)
	for p in s.crowd.people:
		assert_false(main.layout.is_in_building(p.body.global_position), "on the pavements, never in a building")


func test_each_district_has_its_own_streets() -> void:
	var zones := {}
	for id in ["riverside", "yards", "halloran", "market", "terrace"]:
		var s := await _go(id, _pavement(id), 12.0)
		assert_not_null(s.crowd)
		assert_true(s.crowd._lanes(), "%s: its lanes" % id)
		var count := {}
		for c in s.crowd.chunks:
			count[c.zone] = int(count.get(c.zone, 0)) + 1
		var top := ""
		for z in count:
			if top == "" or int(count[z]) > int(count[top]):
				top = z
		zones[id] = top
	assert_true(zones.yards in ["industrial", "waterfront", "railway"], "the yards are works and water: %s" % zones.yards)
	assert_ne(zones.yards, zones.market, "the yards are not the market")
	var extra := {}
	for id in ["riverside", "yards", "halloran", "market", "terrace"]:
		extra[id] = CrowdPlan.extra_traffic(main.world.layouts[id]).size()
	assert_gt(extra.riverside, 0, "more traffic on the ward's streets")


func test_the_scenes_are_new_each_night_and_keep_clear() -> void:
	var s := await _go("riverside", _pavement("riverside"), 12.0)
	var one := ScenePlan.plan("riverside", s.crowd.lanes, s.crowd.chunks, s.crowd.keep_clear, 1)
	var two := ScenePlan.plan("riverside", s.crowd.lanes, s.crowd.chunks, s.crowd.keep_clear, 2)
	assert_gt(one.size(), 4, "scenes in the ward")
	var same := 0
	for a in one:
		for b in two:
			if a.kind == b.kind and (a.pos as Vector2).distance_to(b.pos) < 1.0:
				same += 1
	assert_lt(same, one.size(), "another night, another arrangement")
	for a in one:
		for c in s.crowd.keep_clear:
			assert_gte((a.pos as Vector2).distance_to(c), ScenePlan.CLEAR - 0.01, "%s clear of the game's places" % a.kind)
	var quiet := 0
	var alleys := s.crowd.chunks.filter(func(c: Dictionary) -> bool: return bool(c.alley)).size()
	var in_alleys := one.filter(func(a: Dictionary) -> bool: return bool(a.alley) and a.kind != "rats").size()
	assert_lt(in_alleys, alleys, "some alleys stay quiet")


func _find(kind: String, hour: float) -> Dictionary:
	for id in ["riverside", "halloran", "market", "terrace", "yards"]:
		var s := await _go(id, _pavement(id), hour)
		for sc in s.scenes.scenes:
			if sc.kind == kind:
				return {"street": s, "scene": sc, "district": id}
	return {}


func test_buying_a_paper_from_the_newsboy() -> void:
	var found := await _find("newsboy", 10.0)
	assert_false(found.is_empty(), "a newsboy somewhere by day")
	if found.is_empty():
		return
	var sc: Dictionary = found.scene
	var s: StreetLife = found.street
	main.dev.go_to_point(sc.pos - (sc.inward as Vector2) * 8.0 + (sc.along as Vector2) * 40.0, found.district)
	await wait_physics_frames(3)
	s.scenes._last_centre = Vector2.INF  # (as after a jump: the street filled at once)
	s.recount()
	await wait_physics_frames(2)
	assert_true(s.scenes.live.has(sc.id), "the newsboy is out")
	var boy: Pedestrian = s.scenes.live[sc.id].people[0]
	assert_eq(boy.body.appearance, "boy_a", "a boy, drawn as one")
	walker().place(boy.body.global_position - (sc.inward as Vector2) * 22.0, 0.0)
	await wait_physics_frames(2)
	main.rackets.money = 100
	var spot: Dictionary = main.interactions.spot()
	assert_eq(String(spot.get("id", "")), "street")
	assert_string_contains(String(spot.get("prompt", "")), "paper")
	await press_e()
	assert_eq(main.rackets.money, 100 - StreetScenes.PAPER, "two cents for the paper, from his own pocket")


func _crowd_round(s: StreetLife, at: Vector2) -> void:
	for k in 5:
		var p := s.crowd._make("characters/lady", PackedVector2Array([at + Vector2(30 + k * 12, 20)]), at + Vector2(30 + k * 12, 20),
			{"kind": "stand", "face": 0.0}, [])
		p.brain.face = Vector2.LEFT


func test_a_pickpocket_is_seen_coming_takes_a_little_and_can_be_caught() -> void:
	var s := await _go("riverside", _pavement("riverside"), 14.0)
	var me: Vector2 = walker().global_position
	_crowd_round(s, me)
	main.rackets.money = 1000
	var sc := s.scenes
	if sc.dip == null:
		sc.dip = sc._person("characters/worker", me + Vector2(-200, 0), {"kind": "stroll"}, [], "worker_a")
		sc.dip.set_meta("held", true)
		sc._dip_route = PackedVector2Array([me + Vector2(-200, 0), me + Vector2(200, 0), me + Vector2(200, 200), me + Vector2(-200, 200)])
		sc._dip_index = 0
	sc.dip.body.place(me + Vector2(-150, 0), 0.0)
	sc.dip_state = "close"
	sc.dip_mark = walker()
	var warned := false
	for i in 60 * 6:
		await wait_physics_frames(1)
		if sc.dip_warned:
			warned = true
		if sc.dip_state == "run":
			break
	assert_true(warned, "a warning before the lift")
	assert_eq(sc.dip_state, "run", "he lifts and runs")
	var taken: int = 1000 - main.rackets.money
	assert_between(taken, 10, StreetScenes.DIP_MOST, "a little, not everything")
	# Danny catches up with him and takes it back
	walker().place(sc.dip.body.global_position + Vector2(10, 0), 0.0)
	await wait_physics_frames(1)
	var spot: Dictionary = main.interactions.spot()
	assert_eq(String(spot.get("what", "")), "dip")
	await press_e()
	assert_eq(main.rackets.money, 1000, "every cent back")
	assert_null(sc.dip, "let go")


func test_stepping_away_from_the_pickpocket_saves_his_money() -> void:
	var s := await _go("riverside", _pavement("riverside"), 14.0)
	var me: Vector2 = walker().global_position
	_crowd_round(s, me)
	main.rackets.money = 1000
	var sc := s.scenes
	sc.dip = sc._person("characters/worker", me + Vector2(-150, 0), {"kind": "stroll"}, [], "worker_a")
	sc.dip.set_meta("held", true)
	sc._dip_route = PackedVector2Array([me + Vector2(-300, 0), me + Vector2(300, 0)])
	sc._dip_index = 0
	sc.dip_state = "close"
	sc.dip_mark = walker()
	for i in 60 * 4:
		await wait_physics_frames(1)
		if sc.dip_warned:
			break
	assert_true(sc.dip_warned)
	var away := (me - sc.dip.body.global_position).normalized()
	for i in 60 * 3:
		cmd = PlayerCommand.make(away)
		cmd.sprint = true
		await wait_physics_frames(1)
	cmd = PlayerCommand.new()
	assert_eq(main.rackets.money, 1000, "he kept his distance and his money")
	assert_ne(sc.dip_state, "run")


func test_gunfire_breaks_up_a_scene() -> void:
	var found := await _find("musician", 14.0)
	if found.is_empty():
		found = await _find("pigeons", 14.0)
	assert_false(found.is_empty())
	if found.is_empty():
		return
	var sc: Dictionary = found.scene
	var s: StreetLife = found.street
	main.dev.go_to_point(sc.pos + Vector2(0, 60), found.district)
	await wait_physics_frames(3)
	s.scenes._last_centre = Vector2.INF
	s.recount()
	await wait_physics_frames(2)
	assert_true(s.scenes.live.has(sc.id))
	var l: Dictionary = s.scenes.live[sc.id]
	s.hear_gunshot(sc.pos + Vector2(60, 0))
	await wait_physics_frames(2)
	if sc.kind == "musician":
		var music: AudioStreamPlayer2D = s.scenes._music_of(l)
		if music != null:
			assert_false(music.playing, "the music stops")
		for p in l.people:
			assert_eq((p as Pedestrian).brain.state, PedestrianBrain.State.FLEE, "they scatter")
	else:
		for b in l.birds:
			assert_eq(String(b.state), "off", "the pigeons go")


func test_districts_let_go_and_built_again_and_nothing_saved() -> void:
	var s := await _go("market", _pavement("market"), 12.0)
	assert_gt(s.crowd.people.size(), 0)
	main.save_path = OS.get_user_data_dir().path_join("streets_alive_test.json")
	main.saves.write(main.save_path, "manual")
	var text := FileAccess.get_file_as_string(main.save_path)
	assert_false(text.contains("Crowd"), "the crowd is not in the save")
	assert_false(text.contains("Scene"), "nor the scenes")
	# far away: the market is let go with its crowd; back again: a fresh crowd
	await _go("riverside", _pavement("riverside"), 12.0)
	for i in 120:
		await wait_physics_frames(1)
	var back := await _go("market", _pavement("market"), 12.0)
	assert_not_null(back)
	assert_gt(back.crowd.people.size(), 0, "people out again")
	DirAccess.remove_absolute(main.save_path)
	main.save_path = ""


func test_the_traffic_keeps_moving() -> void:
	var s := await _go("riverside", _pavement("riverside"), 17.5)
	var from := {}
	for c in s.traffic:
		if c.visible:
			from[c] = c.global_position
	await wait_physics_frames(60 * 25)
	var moved := 0
	for c in from:
		if (c as Car).global_position.distance_to(from[c]) > 200.0:
			moved += 1
	assert_gt(from.size(), 3, "cars on the ward's streets at half past five")
	assert_gte(moved, int(ceil(from.size() * 0.7)), "and they get somewhere: %d of %d" % [moved, from.size()])
