extends "res://tests/support/city_test.gd"
## Streets Alive: the Journal's crash report. Every page of the Journal opened,
## turned and closed in the states a playtest reaches - no work, work in every
## section, the M019 underworld's lines (arrangements, secrets, favours, heat),
## a followed job, the city map, a save and a load - without a script error.


func _key(action: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	return e


func _letter(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	return e


func _open_journal() -> GameMenu:
	main._unhandled_input(_key(CityInput.MENU))
	var menu: GameMenu = main.hud.game_menu
	while menu.current() != "notebook":
		main._unhandled_input(_key("ui_down"))
	main._unhandled_input(_key("ui_accept"))
	assert_eq(menu.page, "notebook")
	return menu


func _underworld() -> void:
	var u: Corruption = main.rackets.underworld
	u.arrangements["house"] = {"amount": 500, "paid_until": main.rackets.night + 6}
	u.secrets[u.SECRETS.keys()[0]] = {"used": false}
	u.flags["favour_nell"] = 1
	u.heat = 1.5
	u.log.append({"text": "Malloy took his envelope."})


func test_the_word_on_him_with_the_underworld_lines() -> void:
	_underworld()
	main.rackets.job.stage = RourkeJob.Stage.ACCEPTED
	var menu := _open_journal()
	for i in 6:
		main._unhandled_input(_key(CityInput.SWITCH))
		await wait_physics_frames(1)
		for k in ["ui_down", "ui_down", "ui_up", "ui_left", "ui_right"]:
			main._unhandled_input(_key(k))
	assert_true(menu.standing.size() > 0)


const SAVE := "user://test_journal_stability.json"


func after_each() -> void:
	super()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


func _start(text: String) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	remove_child(main)
	main.free()
	main = MAIN.instantiate()
	main.command_source = _source
	main.callouts_enabled = false
	main.save_path = SAVE
	main.settings_path = ""
	main.quiet_streets = true
	add_child_autofree(main)
	main.street.clear()


## A random walk through the Journal through the real viewport: keys of every
## kind the page knows and clicks on whatever is under the labels it shows.
func _fuzz(rng: RandomNumberGenerator, steps: int) -> void:
	var vp := main.get_viewport()
	var actions := [CityInput.SWITCH, "ui_up", "ui_down", "ui_left", "ui_right", "ui_accept", CityInput.UP,
		CityInput.DOWN, CityInput.LEFT, CityInput.RIGHT, CityInput.INTERACT, CityInput.MENU]
	var menu: GameMenu = main.hud.game_menu
	for i in steps:
		var r := rng.randi_range(0, 9)
		if not main.modals.paused:
			main._unhandled_input(_key(CityInput.MENU))
		if menu.page != "notebook" and r < 9:
			menu.show_page("notebook")
		if r <= 4:
			vp.push_input(_key(actions[rng.randi_range(0, actions.size() - 1)]))
		elif r <= 6:
			vp.push_input(_letter(KEY_T if r == 5 else KEY_G))
		else:
			var labels: Array = menu.find_children("*", "Label", true, false).filter(
				func(l: Label) -> bool: return l.is_visible_in_tree() and l.mouse_filter == Control.MOUSE_FILTER_STOP)
			if not labels.is_empty():
				var l: Label = labels[rng.randi_range(0, labels.size() - 1)]
				for pressed in [true, false]:
					var m := InputEventMouseButton.new()
					m.button_index = MOUSE_BUTTON_LEFT
					m.pressed = pressed
					m.position = l.get_global_rect().get_center()
					m.global_position = m.position
					vp.push_input(m)
		if i % 7 == 0:
			await wait_physics_frames(1)


func test_a_random_walk_through_the_journal_in_many_states() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1932
	for fixture in ["m010", "m012", "m013"]:
		await _start(FileAccess.get_file_as_string("res://tests/fixtures/saves/%s.json" % fixture))
		await wait_physics_frames(5)
		_underworld()
		for stage in [RourkeJob.Stage.OFFERED, RourkeJob.Stage.ACCEPTED, RourkeJob.Stage.REPORTED]:
			main.rackets.job.stage = stage
			main.rackets.cafe.stage = CafeJob.Stage.OFFERED
			await _fuzz(rng, 120)
			if main.modals.paused:
				main.modals.open_menu(false)
			await wait_physics_frames(4)
	assert_true(true, "no script error on any page")


## A job in another district followed, driven towards it (the car's grid made on
## its thread, districts built on the way), the city map opened and shut, the
## game saved and loaded with the job followed, the Journal turned again.
func test_following_driving_the_map_and_a_reload() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	main.save_path = SAVE
	_underworld()
	main.rackets.job.stage = RourkeJob.Stage.ACCEPTED
	main.rackets.cafe.stage = CafeJob.Stage.ACCEPTED
	main.casework.refresh()
	assert_true(main.casework.track("rourke_cafe"), "the café job followed")
	var c := roadster()
	seat_in(c)
	for i in 8:
		hold(Vector2(0, -1) if i % 2 == 0 else Vector2(1, 0), 40)
		await wait_physics_frames(40)
		main._unhandled_input(_key(CityInput.MAP))
		await wait_physics_frames(2)
		main._unhandled_input(_key(CityInput.MAP))
		await _fuzz(rng, 25)
		main.modals.open_menu(false)
	assert_true(main.casework.track("rourke_cafe"), "followed again (the walk may have pressed T)")
	main.save_game()
	await _start(FileAccess.get_file_as_string(SAVE))
	await wait_physics_frames(10)
	assert_eq(main.casework.tracked, "rourke_cafe", "still followed after loading")
	await _fuzz(rng, 80)
	assert_true(true)
