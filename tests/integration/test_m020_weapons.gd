extends "res://tests/support/city_test.gd"
## M020: guns are drawn deliberately - 1-9 the gun in that slot (again: away), 0 away; a left
## click fires only a gun already in hand; the same number keys answer in a talk and never draw.


func test_a_click_never_draws_and_the_numbers_do() -> void:
	await at_the_streetcar_stop()
	var shots := [0]
	main.player.fired.connect(func(_m: Vector2, _d: Vector2) -> void: shots[0] += 1)
	var pistol: Gun = main.armoury.pistol
	assert_false(walker().gun.is_drawn(), "starts under the coat")
	cmd = PlayerCommand.make(Vector2.ZERO, false, false, STREETCAR_STOP + Vector2(0, 200))
	_fire_pending = true
	await wait_physics_frames(40)
	assert_false(walker().gun.is_drawn(), "a click with the gun away: it stays away")
	assert_eq(shots[0], 0, "and nothing is fired")
	cmd.weapon_slot = 5
	await wait_physics_frames(3)
	assert_false(walker().gun.is_drawn(), "a slot with no gun in it: nothing")
	cmd.weapon_slot = 1
	await wait_physics_frames(30)
	assert_eq(walker().gun, pistol)
	assert_true(walker().gun.is_drawn(), "1: the .45 drawn")
	_fire_pending = true
	await wait_physics_frames(10)
	assert_eq(shots[0], 1, "drawn: the click fires")
	await wait_physics_frames(60 * int(ceil(pistol.rules.holster_after + 1.0)))
	assert_true(walker().gun.is_drawn(), "drawn on purpose: kept out")
	cmd.weapon_slot = 1
	await wait_physics_frames(2)
	assert_false(walker().gun.is_drawn(), "the same number again: put away")
	cmd.weapon_slot = 1
	await wait_physics_frames(2)
	cmd.weapon_slot = 0
	await wait_physics_frames(2)
	assert_false(walker().gun.is_drawn(), "0: put away")
	assert_eq(main.armoury.shown_level(), GunSight.NONE, "nobody sees a gun")


func test_answer_keys_in_a_talk_never_draw() -> void:
	await talk_to("copper_owl", "augie")
	assert_ne(main.dialogue.talking, "", "talking")
	cmd = PlayerCommand.new()
	cmd.weapon_slot = 1  # the 1 key is both "answer 1" and "the .45"
	_choice_pending = 1
	await wait_physics_frames(5)
	assert_false(walker().gun.is_drawn(), "the talk took the key: no gun")
