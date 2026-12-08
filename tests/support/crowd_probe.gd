extends SceneTree
## Streets Alive measurements (needs a display, e.g. xvfb-run):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s tests/support/crowd_probe.gd [-- --label=<name>]
## Danny stands on a pavement in each of the five districts at three hours (11 am,
## 9:30 pm, 2:30 am); for each the frame rate, the worst frame, how many people and
## cars are out in the built districts and in view, the node count and memory.

var main: Node2D


func _initialize() -> void:
	main = load("res://src/main/main.tscn").instantiate()
	main.save_path = ""
	main.settings_path = ""
	main.opening_enabled = false
	main.callouts_enabled = false
	main.command_source = func(_c): return PlayerCommand.new()
	root.add_child(main)
	_run.call_deferred()


func _people(view: Rect2) -> Vector2i:
	var out := Vector2i.ZERO
	for s in main.districts.streets():
		for p in s.everyone():
			if p.active and p.visible:
				out.x += 1
				if view.has_point(p.body.global_position):
					out.y += 1
		if s.has_method("extra_scenes"):
			pass
	return out


func _cars(view: Rect2) -> Vector2i:
	var out := Vector2i.ZERO
	for s in main.districts.streets():
		for c in s.traffic:
			if c.visible:
				out.x += 1
				if view.has_point(c.global_position):
					out.y += 1
	return out


## [fps, worst frame ms, mean process ms, mean physics ms] (the last two: the game's own CPU work a frame,
## whatever draws it).
func _measure(seconds: float) -> Array:
	for i in 150:  # (the clock's jump caught up first)
		await process_frame
	var t0 := Time.get_ticks_usec()
	var frames := 0
	var worst := 0
	var last := t0
	var proc := 0.0
	var phys := 0.0
	while Time.get_ticks_usec() - t0 < int(seconds * 1000000.0):
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
		frames += 1
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	return [frames / seconds, worst / 1000.0, proc / frames * 1000.0, phys / frames * 1000.0]


func _run() -> void:
	for i in 30:
		await process_frame
	var label := "now"
	var ids: Array = ["riverside", "market", "halloran", "yards", "terrace"]
	var minutes: Array = [2100.0, 1290.0, 1590.0]
	var shots := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--label="):
			label = a.trim_prefix("--label=")
		if a.begins_with("--shots="):  # a screenshot of each (needs a display)
			shots = a.trim_prefix("--shots=")
		if a.begins_with("--districts="):  # (Good Night) fewer places, for a quick comparison
			ids = Array(a.trim_prefix("--districts=").split(","))
		if a.begins_with("--minutes="):
			minutes = Array(a.trim_prefix("--minutes=").split(",")).map(func(x: String) -> float: return float(x))
	print("crowd probe: %s" % label)
	var fps_all := []
	for id in ids:
		var l: DistrictLayout = main.world.layouts[id]
		var route: PackedVector2Array = l.walk_routes[0]
		var at := StreetLife.point_along(route, 0.5)
		main.dev.go_to_point(at, id)
		for minute in minutes:
			main.clock.minute = minute
			for s in main.districts.streets():
				s.recount_locals(true)
				s.recount()
			for k in 3:
				for s in main.districts.streets():
					s.recount()
				await process_frame
			var r := await _measure(2.0)
			var view: Rect2 = main.camera.view_rect()
			var p := _people(view)
			var c := _cars(view)
			fps_all.append(r[2] + r[3])
			if shots != "" and DisplayServer.get_name() != "headless":
				DirAccess.make_dir_recursive_absolute(shots)
				root.get_texture().get_image().save_png(shots.path_join("%s_%d.png" % [id, int(minute) % 1440 / 60]))
			print("  %-10s %s  %5.1f fps  worst %5.1f ms  cpu %4.1f + %4.1f ms  people %3d (in view %2d)  cars %2d (in view %d)  nodes %5d  mem %5.0f MB  tex %5.0f MB" % [
				id, main.clock.text(), r[0], r[1], r[2], r[3], p.x, p.y, c.x, c.y, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
				Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	var sum := 0.0
	for f in fps_all:
		sum += f
	print("  mean game cpu (process + physics) %.2f ms a frame over %d samples" % [sum / fps_all.size(), fps_all.size()])
	quit()
