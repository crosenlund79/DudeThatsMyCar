extends SceneTree
## High-speed smoothness probe (needs a display, e.g. xvfb-run):
##     godot --path . -s tests/support/jitter_probe.gd [-- --fps=144]
## Danny's sedan runs flat out along Pruitt Street; for every rendered frame
## it records the screen's scroll speed (the camera's movement / frame time)
## and where the car sits on screen. Smooth motion: a steady scroll speed and
## a car that barely moves on screen from frame to frame. Then the frame rate
## and draw calls with the layered sedan shown and with the flat sprite instead.
var main: Node2D
var cmd := PlayerCommand.new()


func _initialize() -> void:
	main = load("res://src/main/main.tscn").instantiate()
	main.save_path = ""
	main.settings_path = ""
	main.opening_enabled = false
	main.quiet_streets = true
	main.command_source = func(_c): return cmd
	root.add_child(main)
	_run.call_deferred()


func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback


## Where the car is drawn this frame (interpolated, when the game does that).
func _drawn(c: Car) -> Vector2:
	return c.visual_position() if c.has_method("visual_position") else c.global_position


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(_arg("--fps=", "144"))
	var c: Car = main.fleet.my_car()
	var cam: Camera2D = main.camera
	for i in 10:
		await process_frame
	main.walker.place(c.global_position + Vector2(0, -36), 0.0)
	await process_frame
	main.player.enter(c)
	c.place(Transform2D(0.0, Vector2(700, 1500)))  # Pruitt Street, heading east
	c.model.velocity = Vector2(c.model.params.max_speed * 0.95, 0.0)
	cmd = PlayerCommand.make(Vector2(0, -1))
	var warm := Time.get_ticks_usec()
	while Time.get_ticks_usec() - warm < 1200000:  # the camera settles behind the car
		await process_frame
	var speeds: Array[float] = []
	var car_steps: Array[float] = []
	var steps := {0: 0, 1: 0, 2: 0}
	var state := {"cam": cam.global_position, "screen": _drawn(c) - cam.global_position, "tick": Engine.get_physics_frames()}
	# sampled after every node's _process (the camera's included), as the frame will be drawn
	var sampler := Sampler.new()
	sampler.process_priority = 100000
	sampler.on_frame = func(dt: float) -> void:
		var tick := Engine.get_physics_frames()
		var k := mini(tick - int(state.tick), 2)
		steps[k] = int(steps[k]) + 1
		state.tick = tick
		var cp := cam.global_position
		speeds.append(cp.distance_to(state.cam) / maxf(dt, 0.0001))  # dt: the engine's frame time
		state.cam = cp
		var screen := _drawn(c) - cp
		car_steps.append(screen.distance_to(state.screen) * cam.zoom.x)
		state.screen = screen
	root.add_child(sampler)
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < 1500000:
		await process_frame
	sampler.queue_free()
	var car_speed := c.speed()
	var mean := 0.0
	for s in speeds: mean += s
	mean /= speeds.size()
	var dev := 0.0
	var off := 0
	for s in speeds:
		dev += (s - mean) * (s - mean)
		if absf(s - mean) > mean * 0.25: off += 1
	dev = sqrt(dev / speeds.size())
	car_steps.sort()
	var cs_mean := 0.0
	for s in car_steps: cs_mean += s
	cs_mean /= car_steps.size()
	print("frames %d (%.0f fps), physics steps per frame 0/1/2+: %d/%d/%d, car speed %.0f px/s" % [speeds.size(), speeds.size() / 1.5, steps[0], steps[1], steps[2], car_speed])
	print("scroll speed: mean %.0f px/s, variation %.0f%%, frames off by >25%%: %.0f%%" % [mean, dev / mean * 100.0, off * 100.0 / speeds.size()])
	print("car on screen moves per frame: mean %.2f px, 95th pct %.2f px, max %.2f px" % [cs_mean, car_steps[int(car_steps.size() * 0.95)], car_steps[-1]])
	# rendering cost of the layered sedan: shown, then the flat sprite instead
	cmd = PlayerCommand.make(Vector2.ZERO, true)
	Engine.max_fps = 0
	var w := c.get_node_or_null("Wreckage")
	for layered in [true, false]:
		if w != null:
			w.look.visible = layered
			c.sprite.visible = not layered
		for i in 20:
			await process_frame
		var f0 := Time.get_ticks_usec()
		var n := 0
		while Time.get_ticks_usec() - f0 < 2000000:
			await process_frame
			n += 1
		print("%-22s fps %.1f  draw calls %d  objects %d" % ["layered sedan" if layered else "flat sprite", n / 2.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
	quit()


class Sampler extends Node:
	var on_frame: Callable
	func _process(delta: float) -> void:
		on_frame.call(delta)
