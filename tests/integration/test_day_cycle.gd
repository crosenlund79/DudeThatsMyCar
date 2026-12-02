extends "res://tests/support/city_test.gd"
## M018: the city never sleeps. The clock runs from the evening through dawn
## and the whole day; the bed sleeps him to the morning, noon or evening, the
## city's time passing meanwhile; at the next evening the night turns over -
## in his sleep as it always did, awake without moving anything in front of
## him; the time and how long he has been up are in the save.

var _save := ""


func before_each() -> void:
	await super()
	_save = OS.get_user_data_dir().path_join("test_day_cycle_%d.json" % Time.get_ticks_usec())
	main.save_path = _save


func after_each() -> void:
	super()
	if FileAccess.file_exists(_save):
		DirAccess.remove_absolute(_save)


func _reload() -> void:
	main.save_game()
	remove_child(main)
	main.free()
	main = MAIN.instantiate()
	main.command_source = _source
	main.callouts_enabled = false
	main.opening_enabled = false
	main.save_path = _save
	main.settings_path = ""
	main.quiet_streets = true
	add_child_autofree(main)
	main.street.clear()
	await wait_physics_frames(3)


func test_the_clock_runs_on_past_dawn_into_the_day() -> void:
	main.night.pass_minutes(main.clock.rules.dawn_minute - main.clock.minute + 150.0)  # to 8 am, awake
	assert_eq(main.clock.text(), "8:00 AM")
	assert_eq(main.rackets.night, 1, "still the first night's day")
	assert_string_contains(main.hud.clock_label.text, "SATURDAY MORNING")
	await wait_physics_frames(5)
	assert_eq(main.clock.text(), "8:00 AM", "the clock keeps running (no stop at dawn)")


func test_sleeping_till_morning_wakes_him_at_eight_the_same_night() -> void:
	var before: int = main.rackets.night
	main.night.sleep("morning")
	assert_eq(main.clock.text(), "8:00 AM")
	assert_eq(main.rackets.night, before, "the night has not turned over")
	assert_eq(main.clock.awake, 0.0, "rested")
	assert_true(main.hud.wake_label.text.begins_with("SATURDAY MORNING"))
	assert_eq(walker().global_position, main.layout.spawn, "at home")


func test_sleeping_till_evening_is_the_next_night_as_always() -> void:
	main.night.pass_minutes(300.0)  # half past midnight
	main.night.sleep("evening")
	assert_eq(main.rackets.night, 2)
	assert_eq(main.clock.text(), "7:30 PM")
	assert_true(main.hud.wake_label.text.begins_with("SATURDAY EVENING"))


func test_awake_the_night_turns_over_without_moving_him() -> void:
	walker().place(STREETCAR_STOP, 0.0)
	await wait_physics_frames(2)
	main.night.pass_minutes(main.clock.end_minute() - main.clock.minute)
	assert_eq(main.rackets.night, 2, "the next night began")
	assert_eq(main.clock.text(), "7:30 PM")
	assert_eq(walker().global_position, STREETCAR_STOP, "he is where he was")
	assert_gt(main.clock.awake, 1400.0, "and has been up all along")
	assert_true(main.clock.is_late(), "tired")


func test_the_time_of_day_is_in_the_save() -> void:
	main.night.sleep("noon")
	main.night.pass_minutes(95.0)  # 1:35 pm, up an hour and a half
	walker().place(STREETCAR_STOP, 0.0)
	await wait_physics_frames(2)
	await _reload()
	assert_eq(main.clock.text(), "1:35 PM")
	assert_almost_eq(main.clock.awake, 95.0, 1.0)
	assert_eq(main.rackets.night, 1)
