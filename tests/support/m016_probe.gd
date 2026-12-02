extends SceneTree
## M016 measurements (needs a display, e.g. xvfb-run):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/support/m016_probe.gd
## The ordinary buildings' rooms: made near their doors while walking Marlowe
## Avenue (how many, how long each took, the worst, memory and nodes), then
## every room that opens in each of the five districts made and let go in
## turn; the cache full (MAX_ROOMS) against none. The route guidance: how
## long a route takes to work out on foot and at the wheel, the car grid's
## build on its thread. A cab ride across the city (the district built on
## arrival). Standing with a long night's talk. Frame rates on Marlowe Avenue
## with and without the route's dots and the street's exchanges.

var main: Node2D
var cmd := PlayerCommand.new()


func _initialize() -> void:
	main = load("res://src/main/main.tscn").instantiate()
	main.save_path = ""
	main.settings_path = ""
	main.opening_enabled = false
	main.callouts_enabled = false
	main.command_source = func(_c): return cmd
	root.add_child(main)
	_run.call_deferred()


func _mem_mb() -> float:
	return Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0


func _nodes() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _fps(label: String, seconds: float = 3.0) -> void:
	await _frames(15)
	var t0 := Time.get_ticks_usec()
	var frames := 0
	var worst := 0
	var last := t0
	while Time.get_ticks_usec() - t0 < int(seconds * 1000000.0):
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
		frames += 1
	print("  %-58s %5.1f fps   worst frame %5.1f ms" % [label, frames / seconds, worst / 1000.0])


func _run() -> void:
	await _frames(30)
	var B: Buildings = main.buildings
	print("M016 PROBE")
	print("doors per district:")
	for d in main.world.order:
		print("  %-10s %s" % [d, B.directory.counts(d)])
	# ---- rooms made while walking Marlowe Avenue (as the game does, every EVERY seconds)
	main.clock.set_time(21 * 60.0)
	var m0 := _mem_mb()
	var n0 := _nodes()
	B.stats = {"made": 0, "unmade": 0, "usec_total": 0, "usec_worst": 0, "prefetched": 0, "hits": 0}
	var worst_frame := 0
	var worst_at := 0
	var slow := 0
	var last := Time.get_ticks_usec()
	var t_walk := last
	var n_frames := 0
	var made_before := 0
	var room_frames := []
	for x in range(3200, -1400, -12):
		main.walker.place(Vector2(x, 470), PI)
		main.camera.snap_to(main.walker)
		await process_frame
		var now := Time.get_ticks_usec()
		if now - last > worst_frame:
			worst_frame = now - last
			worst_at = x
		if now - last > 33000:
			slow += 1
		n_frames += 1
		if B.stats.made > made_before:
			room_frames.append(now - last)
			made_before = B.stats.made
		last = now
	var rf := 0
	var rf_total := 0
	for v in room_frames:
		rf = maxi(rf, v)
		rf_total += v

	print("walking Marlowe Avenue east to west (4800 px):")
	print("  rooms made %d, let go %d, graphics fetched ahead %d; worst %.1f ms, mean %.1f ms a room" % [
		B.stats.made, B.stats.unmade, B.stats.prefetched, B.stats.usec_worst / 1000.0,
		B.stats.usec_total / 1000.0 / maxi(1, B.stats.made)])
	print("  %d frames, mean %.1f ms; worst %.1f ms (at x %d), %d over 33 ms; frames in which a room was made: mean %.1f ms, worst %.1f ms" % [
		n_frames, (last - t_walk) / 1000.0 / maxi(1, n_frames), worst_frame / 1000.0, worst_at, slow,
		rf_total / 1000.0 / maxi(1, room_frames.size()), rf / 1000.0])
	print("  rooms held at the end %d (at most %d); memory %+.1f MB, nodes %+d" % [B.rooms.size(), Buildings.MAX_ROOMS,
		_mem_mb() - m0, _nodes() - n0])
	# ---- every open room of every district, made and let go
	print("every room that opens at 9 pm, made and let go, by district:")
	for d in main.world.order:
		main.walker.place((main.world.layouts[d] as DistrictLayout).spawn, 0.0)  # there, so it stays built
		main.camera.snap_to(main.walker)
		if not main.world.is_ready(d):
			main.world.load_now(d)
		await _frames(5)
		var made := 0
		var total := 0
		var worst := 0
		for r in B.directory.by_district[d]:
			if String(r.template) == "" or not BuildingCatalog.opens(r, main.clock.minute):
				continue
			var t0 := Time.get_ticks_usec()
			if B.make(r) != null:
				var us := Time.get_ticks_usec() - t0
				made += 1
				total += us
				worst = maxi(worst, us)
				B.unmake(r.id)
		print("  %-10s %3d rooms   mean %5.2f ms   worst %5.2f ms" % [d, made, total / 1000.0 / maxi(1, made), worst / 1000.0])
	# ---- the cache full against empty
	main.walker.place(main.layout.spawn, 0.0)
	await _frames(5)
	for rid in B.rooms.keys():
		B.unmake(rid)
	await _frames(5)
	var m1 := _mem_mb()
	var n1 := _nodes()
	var k := 0
	for r in B.directory.by_district.riverside:
		if k >= Buildings.MAX_ROOMS:
			break
		if String(r.template) != "" and BuildingCatalog.opens(r, main.clock.minute) and B.make(r) != null:
			k += 1
	await _frames(5)
	print("the cache full (%d ward rooms) against none: memory %+.1f MB, nodes %+d" % [k, _mem_mb() - m1, _nodes() - n1])
	for rid in B.rooms.keys():
		B.unmake(rid)
	# ---- routes
	print("routes from the ward's spawn street to each district's cab stand:")
	var from := Vector2(2300, 600)
	main.walker.place(from, 0.0)
	await _frames(3)
	var G: RouteGuide = main.route_guide
	for s in main.travel.network.stands:
		if not main.world.is_ready(String(s.district)):
			main.world.load_now(String(s.district))
		var t0 := Time.get_ticks_usec()
		var r := G.compute(from, s.pos, false)
		var walk_us := Time.get_ticks_usec() - t0
		print("  on foot to %-28s %6.2f ms   %3d points   %6.0f px" % [s.label, walk_us / 1000.0, r.size(), RoutePlan.length(r)])
	var t1 := Time.get_ticks_usec()
	G.navigator("riverside", true)
	while G._building.has("riverside"):
		G._collect_car_grids()
		await process_frame
	print("  the ward's car grid built on a worker thread in %.1f ms (wall time, frames kept running)" % ((Time.get_ticks_usec() - t1) / 1000.0))
	var t2 := Time.get_ticks_usec()
	var rc := G.compute(from, main.travel.network.stands[0].pos, true)
	print("  at the wheel to the first stand: %.2f ms, %d points" % [(Time.get_ticks_usec() - t2) / 1000.0, rc.size()])
	# ---- a cab ride to the far side of the city
	for pid in main.travel.network.places:
		main.travel.found[pid] = true
	for d in main.world.order:
		if d != "riverside" and main.world.is_ready(d):
			main.world.unload(d)
	await _frames(10)
	var hotel: Dictionary = main.travel.network.stands.filter(func(s: Dictionary) -> bool: return s.district == "riverside")[0]
	main.walker.place((hotel.pos as Vector2) + ((hotel.pos as Vector2) - (hotel.cab as Vector2)).normalized() * 18.0, 0.0)
	await _frames(3)
	main.travel.hailed = hotel
	var market: Dictionary = main.travel.network.stands.filter(func(s: Dictionary) -> bool: return s.district == "market")[0]
	var t3 := Time.get_ticks_usec()
	main.travel.ride(market.id)
	print("a cab from Marlowe & Wharf to the Market Hall (the market not built): %.1f ms for the ride (the district built at once), %.1f game minutes" % [
		(Time.get_ticks_usec() - t3) / 1000.0, main.travel.stats.minutes])
	main.modals.show_map(false)
	# ---- standing with a long night's talk
	var rk: Rackets = main.rackets
	for i in 200:
		rk.rumours.start(["shot", "favour", "paid", "threat", "job_beaten"][i % 5], ["novak", "sal", "augie", "dutch", "feeney"][i % 5], rk.night)
	var t4 := Time.get_ticks_usec()
	for i in 10:
		for d in main.world.order:
			Standing.read(rk, d)
	print("Standing for every district with 200 rumours: %.3f ms each" % ((Time.get_ticks_usec() - t4) / 1000.0 / (10 * main.world.order.size())))
	# ---- frame rate with the dots and the exchanges
	main.walker.place(Vector2(2300, 600), 0.0)
	main.camera.snap_to(main.walker)
	main.rackets.job.stage = RourkeJob.Stage.ACCEPTED
	main.casework.refresh()
	main.casework.track("rourke_lindqvist")
	print("frame rates on Marlowe Avenue (by the Copper Owl):")
	main.game.prefs.set_pref(RouteGuide.PREF, "off")
	main.street_talk.enabled = false
	G.update(1.0)
	await _fps("no route, no exchanges")
	main.game.prefs.set_pref(RouteGuide.PREF, "route")
	G.update(1.0)
	await _fps("the route's dots to Lindqvist's")
	main.street_talk.enabled = true
	main.street_talk._left = 0.0
	await _fps("the dots and the street's exchanges")
	print("memory now %.1f MB static, %d nodes" % [_mem_mb(), _nodes()])
	quit()
