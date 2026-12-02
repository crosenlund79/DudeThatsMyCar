extends "res://tests/support/city_test.gd"
## M020R: Doc Pettibone's treatment. Paid for, it heals every wound - the head
## too - the status screen says so, a save keeps him healed, and his
## sleepiness is his own business. Going down, he is only dressed in a hurry
## (the fee is for dragging him in), and the wake card, the status screen and
## the Doc all say so; paying the Doc then finishes the job.

const SAVE := "user://test_m020r_medical.json"


func after_each() -> void:
	super()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


func vet() -> InteriorPlan:
	return main.interiors.view_of("vet").plan


func _key(action: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	return e


func _reload() -> void:
	main.save_path = SAVE
	main.save_game()
	var text := FileAccess.get_file_as_string(SAVE)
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
	await wait_physics_frames(2)
	assert_true(text.length() > 0)


func test_a_head_wound_paid_for_is_gone() -> void:
	walker().condition.hurt("head", 60)  # wounded, not fatal
	walker().condition.hurt("right_arm", 45)
	main.clock.awake = 15.0 * 60.0  # drowsy by now
	var drowsy_before: float = main.clock.drowsiness()
	assert_gt(drowsy_before, 0.0)
	main.rackets.money = 5000
	var price: int = walker().condition.treatment_price()
	assert_true(await walk_in_to(vet(), "pettibone"))
	await press_e()
	await answer_with("patch")
	assert_false(walker().condition.is_hurt(), "every wound, the head too")
	assert_eq(walker().condition.level("head"), BodyCondition.Level.FINE)
	assert_eq(walker().condition.speed_factor(), 1.0, "no limp")
	assert_eq(walker().condition.aim_spread(), 0.0, "a steady hand")
	assert_eq(main.rackets.money, 5000 - price, "paid once")
	assert_gte(main.clock.drowsiness(), drowsy_before, "the Doc does not cure sleepiness")
	main.dialogue.end()
	main._unhandled_input(_key(CityInput.STATUS))
	var s: StatusScreen = main.hud.status_screen
	assert_eq(s.tint_of("head"), StatusScreen.TINT[0], "the status screen: the head fine")
	assert_string_contains(" ".join(s.effects()), "Not a scratch")
	main._unhandled_input(_key(CityInput.STATUS))
	await _reload()
	assert_false(walker().condition.is_hurt(), "and still healed after a save and load")


func test_going_down_is_only_a_hurried_dressing_and_says_so() -> void:
	walker().condition.hurt("head", 80)  # the shot that puts him down
	main.rackets.money = 5000
	main.casualties.danny_down()
	assert_eq(walker().condition.level("head"), BodyCondition.Level.GRAZED, "dressed in a hurry: a graze left")
	assert_true(walker().condition.dressed)
	var card: String = main.hud.wake_label.text
	assert_string_contains(card, "in a hurry")
	assert_string_contains(card, "Still sore: head")
	main._unhandled_input(_key(CityInput.STATUS))
	assert_string_contains(" ".join(main.hud.status_screen.effects()), "Dressed in a hurry")
	main._unhandled_input(_key(CityInput.STATUS))
	await press_e()  # he comes to by the Doc
	if main.dialogue.talking != "pettibone":
		await talk_to("vet", "pettibone")
	assert_string_contains(String(main.dialogue.page.text), "field dressing", "the Doc says what he did")
	await answer_with("patch")
	assert_false(walker().condition.is_hurt(), "and paying him finishes the job")
	assert_false(walker().condition.dressed)
