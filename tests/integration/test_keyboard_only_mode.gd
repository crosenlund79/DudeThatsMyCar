extends "res://tests/support/city_test.gd"
## Keyboard-only test mode in the game: the arrows aim (and no longer walk), F shoots,
## the reticle follows the arrows' aim, Tab / Shift+Tab and Enter work the game menu
## (Q no longer quits), the arrows move the city map and = / - zoom it, and the
## Options' Controls page switches the mode and keeps it.


func after_each() -> void:
	for k in [KEY_RIGHT, KEY_LEFT, KEY_UP, KEY_DOWN, KEY_F, KEY_1]:
		_key(k, false)
	CityInput.use_profile(false)
	super.after_each()


func _key(k: int, down: bool, shift := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	e.shift_pressed = shift
	Input.parse_input_event(e)
	return e


func _on_the_keyboard() -> void:
	CityInput.use_profile(true)
	player().command_source = func(c: PlayerController) -> PlayerCommand: return c.read_devices()


func test_the_arrows_aim_and_f_shoots() -> void:
	await at_the_streetcar_stop()
	_on_the_keyboard()
	var shots := [0]
	player().fired.connect(func(_m: Vector2, _d: Vector2) -> void: shots[0] += 1)
	var start := walker().global_position
	_key(KEY_UP, true)
	await wait_physics_frames(20)
	_key(KEY_UP, false)
	assert_almost_eq(walker().global_position.distance_to(start), 0.0, 1.0, "Up no longer walks")
	assert_gt(player().key_aim.reach, 150.0, "it pushes the aim further")
	_key(KEY_1, true)
	await wait_physics_frames(2)
	_key(KEY_1, false)
	await wait_physics_frames(20)
	assert_true(walker().gun.is_drawn(), "1 draws the .45, as ever")
	var before := (walker().aim_point - walker().global_position).angle()
	_key(KEY_RIGHT, true)
	await wait_physics_frames(30)
	_key(KEY_RIGHT, false)
	await wait_physics_frames(1)
	var after := (walker().aim_point - walker().global_position).angle()
	assert_gt(wrapf(after - before, -PI, PI), 0.5, "Right held: the aim turns clockwise, smoothly")
	await wait_frames(2)
	var reticle: Control = main.hud.crosshair
	var on_screen := main.get_viewport().get_canvas_transform() * walker().aim_point
	assert_almost_eq((reticle.position + reticle.size * 0.5) * main.hud.scale.x, on_screen, Vector2(3, 3),
		"the reticle where the arrows aim, not at the mouse")
	_key(KEY_F, true)
	await wait_physics_frames(3)
	_key(KEY_F, false)
	await wait_physics_frames(3)
	assert_eq(shots[0], 1, "F fires")
	var held := walker().global_position
	_key(KEY_W, true)
	await wait_physics_frames(20)
	_key(KEY_W, false)
	assert_gt(held.distance_to(walker().global_position), 10.0, "W still walks")


func test_tab_and_enter_work_the_game_menu_and_q_does_not_quit() -> void:
	await at_the_streetcar_stop()
	_on_the_keyboard()
	main.modals.open_menu(true)
	var menu: GameMenu = main.hud.game_menu
	menu.selected = 0
	menu.handle_key(_key(KEY_TAB, true))
	assert_eq(menu.selected, 1, "Tab: the next line")
	menu.handle_key(_key(KEY_TAB, true, true))
	assert_eq(menu.selected, 0, "Shift+Tab: back")
	assert_eq(menu.handle_key(_key(KEY_Q, true)), "", "Q is the right button here, never Quit")
	assert_eq(menu.handle_key(_key(KEY_ENTER, true)), "resume", "Enter chooses the line")
	main.modals.open_menu(false)
	CityInput.use_profile(false)
	assert_eq(menu.handle_key(_key(KEY_Q, true)), "quit", "the standard controls keep Q")


func test_the_arrows_move_the_city_map() -> void:
	await at_the_streetcar_stop()
	_on_the_keyboard()
	main.modals.show_map(true)
	var map: CityMap = main.hud.city_map
	var scale := map.scale_px
	main.modals.route(_key(KEY_EQUAL, true))
	assert_lt(map.scale_px, scale, "= zooms in")
	main.modals.route(_key(KEY_MINUS, true))
	main.modals.route(_key(KEY_MINUS, true))
	assert_gt(map.scale_px, scale, "- zooms out")
	for i in 4:
		main.modals.route(_key(KEY_EQUAL, true))
	var centre := map.centre
	Input.action_press(CityInput.LOOK_RIGHT)
	for i in 10:
		main.modals.update_map()
	Input.action_release(CityInput.LOOK_RIGHT)
	assert_gt(map.centre.x, centre.x, "Right: the map moves on east")
	main.modals.show_map(false)


func test_the_options_switch_it_and_keep_it() -> void:
	var prefs := Preferences.new()
	var v := OptionsView.open(self, AudioSettings.new(""), prefs, DisplaySettings.new(""))
	v.show_tab("controls")
	assert_true(v.work.has("prefs/keyboard_only"), "on the Controls page")
	v._put("prefs/keyboard_only", true)
	v._put("prefs/keyboard_look", 1.5)
	v.apply()
	assert_true(bool(prefs.get_pref("keyboard_only")), "kept in the preferences")
	assert_true(CityInput.keyboard_only, "and in force at once")
	assert_eq(CityInput.look_speed, 1.5)
	v.reset_defaults()
	v.apply()
	assert_false(CityInput.keyboard_only, "the defaults: the mouse again")
	v.queue_free()
