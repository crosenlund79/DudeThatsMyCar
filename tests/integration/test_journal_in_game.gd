extends "res://tests/support/city_test.gd"
## M016 the Journal in the game: the menu's page in three sections (Tab the
## next, Left / Right the cases), T follows the case on show and T again stops;
## the followed job's mark is drawn apart (street, minimap, city map) and its
## arrow shows at any distance; following ends by itself when the job is
## done; it is saved with the game; marks of several cases at one door are
## one mark; the maps show the ordinary doors open tonight, never a shut one.

var _save := ""


func after_each() -> void:
	super()
	if _save != "" and FileAccess.file_exists(_save):
		DirAccess.remove_absolute(_save)


func _key(action: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	return e


func _t() -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = KEY_T
	e.physical_keycode = KEY_T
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


func _close_menu() -> void:
	main._unhandled_input(_key(CityInput.MENU))
	main._unhandled_input(_key(CityInput.MENU))


func test_follow_a_job_from_the_journal() -> void:
	main.rackets.job.stage = RourkeJob.Stage.ACCEPTED  # under way
	main.rackets.cafe.stage = CafeJob.Stage.OFFERED  # available
	var menu := _open_journal()
	assert_eq(GameMenu.ENTRIES.filter(func(e: Array) -> bool: return e[0] == "notebook")[0][1], "Journal")
	assert_eq(menu.section_counts(), {"active": 1, "available": 1, "completed": 0})
	assert_eq(menu.cases[menu.case_index].section, Casebook.ACTIVE, "under way first")
	main._unhandled_input(_key(CityInput.SWITCH))
	assert_eq(menu.cases[menu.case_index].section, Casebook.AVAILABLE, "Tab: the next section")
	assert_eq(menu.cases[menu.case_index].id, "rourke_cafe")
	main._unhandled_input(_t())
	assert_eq(main.casework.tracked, "rourke_cafe", "T: followed")
	assert_eq(menu.tracked, "rourke_cafe")
	assert_string_contains(menu.status, "Following: Duggan's Packard")
	main._unhandled_input(_key(CityInput.SWITCH))
	assert_true(menu.on_standing, "after the sections: the word on him")
	main._unhandled_input(_key(CityInput.SWITCH))
	assert_false(menu.on_standing)
	assert_eq(menu.cases[menu.case_index].section, Casebook.ACTIVE, "round again")
	main._unhandled_input(_t())
	assert_eq(main.casework.tracked, "rourke_lindqvist", "another job followed instead (one at a time)")
	main._unhandled_input(_t())
	assert_eq(main.casework.tracked, "", "T again: followed no more")
	main._unhandled_input(_t())
	_close_menu()
	assert_false(main.modals.paused)
	main.casework.refresh()
	var followed: Array = main.casework.marks.filter(func(m: Dictionary) -> bool: return m.tracked)
	assert_eq(followed.size(), 1, "one mark drawn apart")
	assert_eq(WorkMarkers.icon_kind(followed[0]), "tracked")
	assert_eq(main.work_markers.marks, main.casework.marks)
	assert_eq(main.hud.minimap.work, main.casework.marks)
	assert_eq(main.hud.city_map.tracked_title, "Collecting at Lindqvist's")
	assert_eq((main.casework.target().pos as Vector2), main.game.locations.at(Casebook.HARDWARE_DOOR), "where the job points next")
	for k in ["available", "hunch", "active", "tracked"]:
		assert_not_null(main.work_markers.icons.get(k), "the %s mark painted" % k)


func test_the_followed_job_has_its_arrow_at_any_distance() -> void:
	main.rackets.job.stage = RourkeJob.Stage.ACCEPTED
	main.rackets.loan.out = true
	main.rackets.loan.since = main.rackets.night - 5  # overdue: a sure mark at Eddie's
	main.casework.refresh()
	main.world.load_now("halloran")
	var far: Vector2 = main.game.locations.at(Casebook.CAFE_BENCH)
	walker().place(far, 0.0)
	main.camera.snap_to(walker())
	await wait_physics_frames(2)
	main.casework.refresh()
	await wait_process_frames(3)
	assert_gt(far.distance_to(main.game.locations.at(Casebook.HARDWARE_DOOR)), WorkArrows.RANGE, "well beyond the arrows' reach")
	assert_eq(main.hud.work_arrows.arrows, [], "nothing followed: no arrow from here")
	assert_true(main.casework.track("rourke_lindqvist"))
	await wait_process_frames(3)
	var arrows: Array = main.hud.work_arrows.arrows
	assert_eq(arrows.size(), 1, "the followed job's arrow")
	assert_true(arrows[0].tracked)
	var toward: Vector2 = (main.casework.target().pos - walker().global_position).normalized()
	assert_gt((arrows[0].dir as Vector2).dot(toward), 0.8, "pointing the way")
	assert_eq(String(arrows[0].away), "Riverside Ward", "Good Night: work in another district says which")
	var followed: Array = main.hud.minimap.work.filter(func(m: Dictionary) -> bool: return bool(m.tracked))
	assert_eq(followed.size(), 1, "the minimap has the followed job (drawn last, on its rim)")


func test_following_ends_when_the_job_is_done() -> void:
	main.rackets.job.stage = RourkeJob.Stage.ACCEPTED
	main.casework.refresh()
	assert_true(main.casework.track("rourke_lindqvist"))
	assert_false(main.casework.track("no_such_case"), "only a case he knows")
	main.rackets.job.stage = RourkeJob.Stage.DECLINED
	main.casework.refresh()
	assert_eq(main.casework.tracked, "", "settled: followed no more")
	assert_string_contains(main.hud.notice_label.text, "no longer followed")
	assert_eq(main.casework.target(), {})
	assert_false(main.casework.track("rourke_lindqvist"), "a completed case cannot be followed")


func test_the_followed_job_is_saved_and_loaded() -> void:
	_save = OS.get_user_data_dir().path_join("test_journal_%d.json" % Time.get_ticks_usec())
	main.save_path = _save
	main.rackets.job.stage = RourkeJob.Stage.ACCEPTED
	main.casework.refresh()
	assert_true(main.casework.track("rourke_lindqvist"))
	main.save_game()
	remove_child(main)
	main.free()
	main = MAIN.instantiate()
	main.command_source = _source
	main.callouts_enabled = callouts
	main.save_path = _save
	main.settings_path = ""
	main.quiet_streets = true
	add_child_autofree(main)
	main.street.clear()
	await wait_physics_frames(3)
	assert_eq(main.casework.tracked, "rourke_lindqvist", "still followed after loading")
	assert_true(main.casework.marks.any(func(m: Dictionary) -> bool: return m.tracked))
	main.save_path = ""


func test_marks_at_one_door_are_one_mark() -> void:
	main.rackets.job.stage = RourkeJob.Stage.OFFERED  # Rourke, at the Copper Owl
	main.rackets.cafe.stage = CafeJob.Stage.OFFERED  # Rourke again
	main.rackets.quarters.leads.card = QuarterLeads.Card.CARRYING  # the Bird, at the Copper Owl
	main.casework.refresh()
	var owl: Vector2 = main.game.locations.at(Casebook.OWL_DOOR)
	var there: Array = main.casework.marks.filter(func(m: Dictionary) -> bool: return (m.pos as Vector2).distance_to(owl) < 4.0)
	assert_eq(there.size(), 1, "one mark over the club's door")
	assert_eq(there[0].kind, Casebook.ACTIVE, "the most pressing kind: the card he is carrying")
	assert_string_contains(String(there[0].label), "The Bird")
	assert_string_contains(String(there[0].label), "Rourke")
	assert_eq(String(there[0].label).count("Rourke"), 1, "Rourke named once")


func test_the_maps_show_the_doors_open_tonight() -> void:
	main.clock.set_time(22.0 * 60.0)
	main.buildings.clock(main.clock.minute, Buildings.PLATES_EVERY + 0.1)
	var doors: Array = main.hud.minimap.doors
	assert_gt(doors.size(), 60, "the city's open doors")
	assert_eq(main.hud.city_map.doors, doors)
	var by_entrance := {}
	for r in main.buildings.directory.records:
		by_entrance[r.entrance] = r
	for d in doors:
		var r: Dictionary = by_entrance[d.pos]
		assert_ne(r.access, "locked", "%s: never a shut door" % r.id)
		assert_true(BuildingCatalog.opens(r, main.clock.minute))
		assert_eq(bool(d.open), r.access == "open")
