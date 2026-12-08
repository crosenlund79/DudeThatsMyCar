extends GutTest
## Keyboard-only test mode: the aim the arrows turn (KeyboardAim) and the input profile (CityInput).

const DT := 1.0 / 60.0


func after_each() -> void:
	CityInput.use_profile(false)


func test_right_turns_clockwise_slowly_then_at_full_rate() -> void:
	var a := KeyboardAim.new()
	a.step(DT, Vector2(1, 0), Vector2.ZERO, false)
	var first := a.angle
	assert_gt(first, 0.0, "Right turns the aim clockwise on screen (y down)")
	assert_almost_eq(first, KeyboardAim.TURN_RATE * KeyboardAim.START_SHARE * DT, 0.01, "a tap turns it a little")
	for i in 60:
		a.step(DT, Vector2(1, 0), Vector2.ZERO, false)
	var before := a.angle
	a.step(DT, Vector2(1, 0), Vector2.ZERO, false)
	assert_almost_eq(wrapf(a.angle - before, -PI, PI), KeyboardAim.TURN_RATE * DT, 0.001, "held: the full rate")
	var b := KeyboardAim.new()
	b.step(DT, Vector2(-1, 0), Vector2.ZERO, false)
	assert_lt(b.angle, 0.0, "Left the other way")


func test_sensitivity_scales_the_turn() -> void:
	var slow := KeyboardAim.new()
	var fast := KeyboardAim.new()
	for i in 30:
		slow.step(DT, Vector2(1, 0), Vector2.ZERO, false, 0.5)
		fast.step(DT, Vector2(1, 0), Vector2.ZERO, false, 2.0)
	assert_almost_eq(fast.angle, slow.angle * 4.0, 0.01)


func test_up_and_down_change_the_reach_within_limits() -> void:
	var a := KeyboardAim.new()
	var r := a.reach
	a.step(DT, Vector2(0, 1), Vector2.ZERO, false)
	assert_gt(a.reach, r, "Up: further")
	for i in 600:
		a.step(DT, Vector2(0, 1), Vector2.ZERO, false)
	assert_eq(a.reach, KeyboardAim.REACH_MAX)
	for i in 600:
		a.step(DT, Vector2(0, -1), Vector2.ZERO, false)
	assert_eq(a.reach, KeyboardAim.REACH_MIN)


func test_the_aim_follows_the_walk_only_with_the_gun_away() -> void:
	var a := KeyboardAim.new()
	for i in 60:
		a.step(DT, Vector2.ZERO, Vector2(0, 1), true)
	assert_almost_eq(a.angle, PI * 0.5, 0.001, "gun away: he looks where he walks")
	var b := KeyboardAim.new()
	for i in 60:
		b.step(DT, Vector2.ZERO, Vector2(0, 1), false)
	assert_eq(b.angle, 0.0, "gun in hand: the aim stays where the arrows put it")
	for i in 3:
		a.step(DT, Vector2(-1, 0), Vector2(0, 1), true)
	assert_lt(a.angle, PI * 0.5, "an arrow held wins over the walk")


func _keys(action: String) -> Array:
	var out := []
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			out.append((e as InputEventKey).physical_keycode)
	return out


func test_the_profile_moves_the_arrows_and_adds_f() -> void:
	CityInput.ensure_actions()
	CityInput.use_profile(false)
	assert_has(_keys(CityInput.UP), KEY_UP, "standard: the arrows walk")
	assert_has(_keys(CityInput.UP), KEY_W)
	assert_does_not_have(_keys(CityInput.FIRE), KEY_F, "standard: no F")
	CityInput.use_profile(true, 1.5)
	assert_true(CityInput.keyboard_only)
	assert_eq(CityInput.look_speed, 1.5)
	for a in [CityInput.UP, CityInput.DOWN, CityInput.LEFT, CityInput.RIGHT]:
		assert_eq(_keys(a).size(), 1, "%s: WASD only" % a)
	assert_has(_keys(CityInput.FIRE), KEY_F, "F shoots")
	assert_has(_keys(CityInput.SECONDARY), KEY_Q, "Q is the right button")
	CityInput.use_profile(true)
	assert_eq(_keys(CityInput.FIRE).count(KEY_F), 1, "switched on twice: F bound once")
	Input.action_press(CityInput.LOOK_RIGHT)
	Input.action_press(CityInput.LOOK_UP)
	assert_eq(CityInput.look_axes(), Vector2(1, 1))
	Input.action_release(CityInput.LOOK_RIGHT)
	Input.action_release(CityInput.LOOK_UP)
	CityInput.use_profile(false)
	assert_has(_keys(CityInput.LEFT), KEY_LEFT, "off again: the arrows walk again")
	assert_does_not_have(_keys(CityInput.FIRE), KEY_F)
	assert_eq(CityInput.look_axes(), Vector2.ZERO, "and they do not aim")


func test_from_the_preferences() -> void:
	var p := Preferences.new()
	CityInput.use_prefs(p)
	assert_false(CityInput.keyboard_only, "off by default")
	p.set_pref("keyboard_only", true)
	p.set_pref("keyboard_look", 0.75)
	CityInput.use_prefs(p)
	assert_true(CityInput.keyboard_only)
	assert_eq(CityInput.look_speed, 0.75)


func test_every_roulette_place_can_be_reached_with_the_arrows() -> void:
	var places := RouletteView.places()
	for n in 37:
		assert_true(places.has("straight:%d" % n), "number %d" % n)
	for k in ["red", "black", "odd", "even", "low", "high", "dozen:1", "dozen:3", "column:1", "column:3"]:
		assert_true(places.has(k), k)
	# a walk with the arrows from red reaches every place
	var seen := {"red": true}
	var todo := ["red"]
	while not todo.is_empty():
		var at: String = todo.pop_back()
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var nxt := RouletteView.next_place(at, d)
			if not seen.has(nxt):
				seen[nxt] = true
				todo.append(nxt)
	assert_eq(seen.size(), places.size(), "nothing out of reach")
	assert_eq(RouletteView.next_place("straight:17", Vector2.RIGHT), "split:17-20", "Right from 17: the split with 20")
