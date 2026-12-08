extends SceneTree
## Good Night Build screenshots (needs a display):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/support/good_night_shots.gd -- <dir> [sections]
## Sections: nav (the job Danny follows: in the street, off screen, on the city map), stairs (the
## Bohemia's two floors by the stairs), market (a busy pavement with its scenes by day).

var main: Node2D


func _initialize() -> void:
	NightClock.never_sleepy = true
	main = load("res://src/main/main.tscn").instantiate()
	main.save_path = ""
	main.settings_path = ""
	main.opening_enabled = false
	main.callouts_enabled = false
	main.command_source = func(_c): return PlayerCommand.new()
	root.add_child(main)
	_run.call_deferred()


func _shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(name + ".png"))
	print("shot ", name)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _go(at: Vector2, district: String, minute: float) -> void:
	main.weather.force("clear")
	main.clock.set_time(minute)
	main.dev.go_to_point(at, district)
	await _frames(60)


func _run() -> void:
	await _frames(30)
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if args.size() > 0 else "user://good_night"
	var only := args[1].split(",") if args.size() > 1 else PackedStringArray()
	DirAccess.make_dir_recursive_absolute(dir)
	if only.is_empty() or "nav" in only:
		await _nav(dir)
	if only.is_empty() or "stairs" in only:
		await _stairs(dir)
	if only.is_empty() or "market" in only:
		await _market(dir)
	quit()


func _nav(dir: String) -> void:
	main.rackets.job.stage = RourkeJob.Stage.ACCEPTED
	main.rackets.loan.out = true
	main.rackets.loan.since = main.rackets.night - 5
	main.casework.refresh()
	if not main.casework.track("rourke_lindqvist"):
		push_warning("the job could not be followed")
	main.hud.help_panel.visible = false
	# from Halloran Square: the job lies in the ward, off screen
	await _go(main.game.locations.at(Casebook.CAFE_BENCH), "halloran", 1320.0)
	main.casework.refresh()
	await _frames(20)
	await _shot(dir, "nav_off_screen_other_district")
	main.hud.show_map(true, main.player.body().global_position)
	await _frames(5)
	await _shot(dir, "nav_city_map")
	main.hud.show_map(false)
	# near it in the ward: the minimap and the street mark
	var door: Vector2 = main.game.locations.at(Casebook.HARDWARE_DOOR)
	await _go(door + Vector2(-420, 60), "riverside", 1320.0)
	main.casework.refresh()
	await _frames(20)
	await _shot(dir, "nav_near_in_ward")


func _stairs(dir: String) -> void:
	main.clock.set_time(1335.0)
	main.weather.force("clear")
	main.world.load_now("market")
	await _frames(10)
	var plan: InteriorPlan = null
	for p in main.world.layouts["market"].interiors:
		if p.id == "bohemia":
			plan = p
	main.walker.place(Vector2(plan.room.position.x + 52.0, plan.room.position.y + 108.0), PI)
	main.interiors.update_player(main.walker.global_position)
	main.camera.snap_to(main.walker)
	await _frames(90)
	await _shot(dir, "stairs_bohemia_ground")
	var up: Dictionary = main.interactions.spot()
	if String(up.get("id", "")) == "bohemia_up":
		main.interactions.use(main.walker.global_position)
		await _frames(90)
		await _shot(dir, "stairs_bohemia_upstairs")


func _market(dir: String) -> void:
	main.interiors.set_floor(0)
	var l: DistrictLayout = main.world.layouts["market"]
	await _go(StreetLife.point_along(l.walk_routes[0], 0.5), "market", 11.0 * 60.0 + 1440.0)
	for s in main.districts.streets():
		s.recount_locals(true)
		s.recount()
	await _frames(120)
	await _shot(dir, "market_11")
