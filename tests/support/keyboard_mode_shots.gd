extends SceneTree
## Keyboard-only test mode screenshots (needs a display):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/support/keyboard_mode_shots.gd -- <dir>
## The street with the arrows' aim and the keyboard card, the game menu's Controls page and the
## Options' Controls page (the mode's switch and sensitivity).

var main: Node2D


func _initialize() -> void:
	NightClock.never_sleepy = true
	main = load("res://src/main/main.tscn").instantiate()
	main.save_path = ""
	main.settings_path = ""
	main.opening_enabled = false
	main.callouts_enabled = false
	main.command_source = func(c: PlayerController) -> PlayerCommand: return c.read_devices()
	root.add_child(main)
	_run.call_deferred()


func _shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(name + ".png"))
	print("shot ", name)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	await _frames(30)
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if args.size() > 0 else "user://keyboard_mode"
	DirAccess.make_dir_recursive_absolute(dir)
	CityInput.use_profile(true)
	main.weather.force("clear")
	main.dev.go_to_point(Vector2(2350, 600), "riverside")
	await _frames(60)
	main.player.select_weapon(1)
	Input.action_press(CityInput.LOOK_RIGHT)
	await _ticks(40)
	Input.action_release(CityInput.LOOK_RIGHT)
	Input.action_press(CityInput.LOOK_UP)
	await _ticks(12)
	Input.action_release(CityInput.LOOK_UP)
	if not main.hud.help_panel.visible:
		main.hud.toggle_help()
	main.hud.help_label.text = Hud.KEYBOARD_HELP_TEXT
	await _frames(10)
	await _shot(dir, "street_arrow_aim")
	main.hud.help_panel.visible = false
	main.modals.open_menu(true)
	var menu: GameMenu = main.hud.game_menu
	menu.selected = GameMenu.ENTRIES.size() - 1
	menu.show_page("controls")
	await _frames(5)
	await _shot(dir, "menu_controls")
	main.modals.open_menu(false)
	main.modals.open_menu(true)
	main.modals.open_options()
	var v: OptionsView = main.modals.overlay
	v.show_tab("controls")
	await _frames(5)
	await _shot(dir, "options_controls")
	v.queue_free()
	CityInput.use_profile(false)
	quit()
