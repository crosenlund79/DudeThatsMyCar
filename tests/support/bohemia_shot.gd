extends SceneTree
## M019: inside the Bohemia at night under noir (needs a display):
##     godot --path . -s tests/support/bohemia_shot.gd -- --shots=<dir>
var main: Node2D


func _initialize() -> void:
	main = load("res://src/main/main.tscn").instantiate()
	main.save_path = ""
	main.settings_path = ""
	main.opening_enabled = false
	main.command_source = func(_c): return PlayerCommand.new()
	root.add_child(main)
	_run.call_deferred()


func _run() -> void:
	var dir := "user://bohemia"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			dir = a.trim_prefix("--shots=")
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 10:
		await process_frame
	main.night.pass_minutes(1335.0 - main.clock.minute)  # 10:15 pm: Malloy in his corner
	main.world.load_now("market")
	for i in 10:
		await process_frame
	var plan: InteriorPlan = null
	for p in main.world.layouts["market"].interiors:
		if p.id == "bohemia":
			plan = p
	main.walker.place(plan.room.get_center() + Vector2(-60, 10), 0.0)
	main.interiors.update_player(main.walker.global_position)
	main.camera.snap_to(main.walker)
	for i in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join("bohemia_night_noir.png"))
	print("in ", main.interiors.current.id if main.interiors.current != null else "street", " at ", main.clock.text())
	quit()
