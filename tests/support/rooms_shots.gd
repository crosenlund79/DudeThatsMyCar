extends SceneTree
## Streets Alive screenshots of the inhabited rooms (needs a display):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/support/rooms_shots.gd -- <dir>
## A club late, a lunchroom at noon, a lodging in the evening, a workshop in the afternoon, Danny's flat late.

var main: Node2D
const ROOMS := [["nightclub", 23.0], ["pool_hall", 22.0], ["diner", 12.5], ["rooming_house", 20.0], ["workshop", 15.0]]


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


func _at_hour(h: float) -> float:
	var m := h * 60.0
	return m + 1440.0 if m < 1170.0 else m


func _shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(name + ".png"))
	print("shot ", name)


func _enter(template: String, hour: float) -> bool:
	main.weather.force("clear")
	main.clock.set_time(_at_hour(hour))
	for district in main.world.order:
		for r in main.buildings.directory.by_district.get(district, []):
			if r.template != template or (r.access == "restricted" and not template in ["workshop", "storage"]) or not BuildingCatalog.opens(r, main.clock.minute):
				continue
			main.dev.go_to_point((r.entrance as Vector2) + (r.side as Vector2) * 30.0, district)
			for i in 6:
				await process_frame
			main.buildings.update(main.walker.global_position, main.clock.minute)
			await process_frame
			var plan: InteriorPlan = main.interiors.plan_named("bld/" + String(r.id))
			if plan == null:
				continue
			main.walker.place(plan.inside_door(0, 30.0), -PI / 2)
			main.camera.snap_to(main.walker)
			for i in 150:
				await process_frame
			if main.interiors.current == plan:
				return true
	return false


func _run() -> void:
	for i in 30:
		await process_frame
	var dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://rooms"
	DirAccess.make_dir_recursive_absolute(dir)
	for t in ROOMS:
		if await _enter(String(t[0]), float(t[1])):
			await _shot(dir, "%s_%02d" % [t[0], int(t[1])])
	var home: InteriorPlan = null
	for p in main.interiors.plans:
		if p.is_home:
			home = p
	main.clock.set_time(_at_hour(23.5))
	main.dev.go_to_point(home.inside_door(0, 30.0), "riverside")
	for i in 10:
		await process_frame
	if main.buildings.life != null:
		main.buildings.life._rat_at = 0.0
		main.buildings.life.toggle_radio()
	for i in 40:
		await process_frame
	await _shot(dir, "home_23")
	quit()
