extends "res://tests/support/city_test.gd"
## M020R: the developer tools' "Never Sleepy". On: no drowsiness, no sway, no
## "time to go home", while the clock, the hours awake and his wounds go on as
## they are; nothing of it in a save. Off: as tired as his hours awake say.

const SAVE := "user://test_m020r_never_sleepy.json"


func after_each() -> void:
	NightClock.never_sleepy = false
	super()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


func _tool_name(id: String) -> String:
	for cat in main.dev.menu_list():
		for t in cat.tools:
			if t.id == id:
				return String(t.name)
	return ""


func test_never_sleepy_on_and_off() -> void:
	assert_false(NightClock.never_sleepy, "off when the program starts")
	assert_string_contains(_tool_name("danny_never_sleepy"), "OFF")
	walker().condition.hurt("left_leg", 50)
	var minute_before: float = main.clock.minute
	main.clock.awake = 16.5 * 60.0
	assert_gt(main.clock.drowsiness(), 0.0, "drowsy after 16 hours up")
	main.dev.run("danny_never_sleepy")
	assert_true(NightClock.never_sleepy)
	assert_string_contains(_tool_name("danny_never_sleepy"), "ON", "the menu shows it")
	main.night.pass_minutes(60.0)
	await wait_physics_frames(20)
	assert_gt(main.clock.minute, minute_before, "the clock goes on")
	assert_eq(main.clock.drowsiness(), 0.0, "no drowsiness")
	assert_false(main.clock.is_late(), "no 'time to go home'")
	assert_eq(main.camera.offset, Vector2.ZERO, "no sway")
	assert_gt(main.clock.awake, 17.0 * 60.0, "the hours awake still count")
	assert_eq(walker().condition.level("left_leg"), BodyCondition.Level.WOUNDED, "his wounds are his wounds")
	main.save_path = SAVE
	main.save_game()
	assert_false(FileAccess.get_file_as_string(SAVE).to_lower().contains("sleepy"), "never in a save")
	main.dev.run("danny_never_sleepy")
	assert_false(NightClock.never_sleepy)
	assert_gt(main.clock.drowsiness(), 0.5, "switched off: as tired as he really is")
	assert_true(main.clock.is_late())
