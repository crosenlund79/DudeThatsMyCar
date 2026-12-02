extends SceneTree
## M018 screenshots through the day (needs a display, e.g. xvfb-run):
##     godot --path . -s tests/support/day_tour.gd -- --shots=<folder> [--at=x,y] [--weather=clear]
## The same street at dusk, midnight, dawn, morning, noon, late afternoon and evening.
var main: Node2D


func _initialize() -> void:
	main = load("res://src/main/main.tscn").instantiate()
	main.save_path = ""
	main.settings_path = ""
	main.opening_enabled = false
	main.command_source = func(_c): return PlayerCommand.new()
	root.add_child(main)
	_run.call_deferred()


func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback


func _run() -> void:
	var dir := _arg("--shots=", "user://day_tour")
	DirAccess.make_dir_recursive_absolute(dir)
	var at := Vector2(2350, 600)
	var xy := _arg("--at=", "")
	if xy != "":
		at = Vector2(float(xy.get_slice(",", 0)), float(xy.get_slice(",", 1)))
	var w := _arg("--weather=", "clear")
	main.game.noir.enabled = _arg("--noir=", "1") == "1"  # M019: the original rendering to compare
	var only := _arg("--only=", "")
	for i in 10:
		await process_frame
	main.walker.place(at, 0.0)
	main.weather.force(w)
	var times := [["1_dusk_1930", 0.0], ["2_midnight", 270.0], ["3_dawn_0600", 630.0], ["4_morning_0830", 780.0],
		["5_noon", 990.0], ["6_late_afternoon_1800", 1350.0], ["7_evening_1915", 1425.0]]
	for t in times:
		if only != "" and not String(t[0]).contains(only):
			continue
		var target: float = 1170.0 + float(t[1])
		if target > main.clock.minute:
			main.night.pass_minutes(target - main.clock.minute)
		main.walker.place(at, 0.0)
		main.clock.awake = 0.0  # rested (the tour is about the light, not drowsiness)
		main.camera.snap_to(main.walker)
		for i in int(_arg("--settle=", "30")):  # M020: frames to let the districts stream in
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(dir.path_join("%s.png" % t[0]))
		print("shot ", t[0], " ", main.clock.text(), " daylight ", main.clock.daylight())
	quit()
