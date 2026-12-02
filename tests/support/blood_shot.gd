extends SceneTree
## M019: blood under noir (needs a display): godot --path . -s tests/support/blood_shot.gd -- --shots=<dir> [--noir=0]
## At midnight a passer-by on Marlowe Avenue is shot down, away from the lamps: the spatter and the pool stay red.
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
	var dir := _arg("--shots=", "user://blood")
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 10:
		await process_frame
	main.game.noir.enabled = _arg("--noir=", "1") == "1"
	main.weather.force("clear")
	main.night.pass_minutes(270.0)
	var at := Vector2(1900, 610)
	main.walker.place(at + Vector2(-150, 60), 0.0)
	main.camera.snap_to(main.walker)
	var victim := Walker.create(main.resolver, "characters/patron_man", {"glow": false})
	main.add_child(victim)
	victim.place(at, 0.0)
	for k in 8:
		if victim.down:
			break
		victim.hit_by_bullet(at + Vector2(-6, 0), Vector2.RIGHT, main.walker)
		main.game.noir.get_node(".")  # (nothing)
		Blood.instance.shot(at, Vector2.RIGHT.rotated(randf_range(-0.3, 0.3)))
	for i in 240:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join("blood_noir_%s.png" % ("on" if main.game.noir.enabled else "off")))
	print("blood marks ", Blood.instance.count(), " victim down ", victim.down)
	quit()
