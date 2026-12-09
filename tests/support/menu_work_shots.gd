extends SceneTree
## Final angle & menu responsiveness: the developer tools' brass progress bar, as the player sees it.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/support/menu_work_shots.gd -- <dir>
## 1: a jump into a district that is not built (real progress); 2: a "Hear:" page looking up the
## sound files (real progress); 3: a long jump of the clock (not measurable: the bar runs to and fro).

var main: Node2D
var dir := "user://menu_work"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		dir = args[0]
	DirAccess.make_dir_recursive_absolute(dir)
	NightClock.never_sleepy = true
	main = load("res://src/main/main.tscn").instantiate()
	main.save_path = ""
	main.settings_path = ""
	main.opening_enabled = false
	main.callouts_enabled = false
	main.command_source = func(_c): return PlayerCommand.new()
	root.add_child(main)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(name))
	print("shot ", name)


func _open_tools(category: String) -> void:
	main.modals.open_menu(true)
	var menu: GameMenu = main.hud.game_menu
	menu.choose(GameMenu.ENTRIES.map(func(e): return e[0]).find("cheats"))
	menu.dev_cat = maxi(0, menu.dev_categories.map(func(c): return String(c.name)).find(category))
	menu._refresh()
	await _frames(3)


func _wait_done() -> void:
	for i in 900:
		if not main.hud.game_menu.working:
			return
		await process_frame


func _run() -> void:
	await _frames(40)
	main.game.prefs.set_pref("dev_tools", true)
	var menu: GameMenu = main.hud.game_menu
	await _open_tools("Go to a district")
	main.world.step_budget_usec = 1500  # (smaller slices than the game's, so the shot catches it on the way)
	main.modals.menu_action("dev:go_district_market")
	for i in 200:
		await process_frame
		if menu.work_progress > 0.3 or not menu.working:
			break
	await _shot("01_preparing_district.png")
	await _wait_done()
	main.world.step_budget_usec = 12000
	await _frames(20)
	await _open_tools("Hear: zone hooks")
	main.game.audio_debug.mark_stale()
	for i in 200:
		await process_frame
		if menu.work_progress > 0.2 or not menu.working:
			break
	await _shot("02_looking_up_sounds.png")
	await _wait_done()
	await _frames(3)
	await _shot("03_sounds_listed.png")
	await _open_tools("Time")
	main.modals.menu_action("dev:time_to_morning")
	await _frames(1)
	await _shot("04_updating_city.png")
	await _wait_done()
	quit()
