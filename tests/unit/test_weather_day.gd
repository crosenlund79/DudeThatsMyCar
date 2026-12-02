extends GutTest
## M018: the day has its own weather, from the night's seed: never stuck on
## the night's last state, and varied from day to day.


func test_the_day_has_its_own_weather() -> void:
	var states := {}
	for n in range(1, 30):
		var w := Weather.new()
		w.begin_night(n, 1170.0)
		w.advance(1170.0 + 600.0 + 330.0)  # 11 am
		states[w.target_state()] = true
	assert_true(states.has("clear"), "fair days")
	assert_gt(states.size(), 1, "and not every day the same")


func test_a_turnover_awake_keeps_the_levels() -> void:
	var w := Weather.new()
	w.begin_night(1, 1170.0)
	assert_eq(w.rain, 1.0, "night 1 starts wet")
	w.begin_night(2, 1170.0, true)
	assert_eq(w.rain, 1.0, "they carry on and change gradually")
	w.advance(1170.0 + 40.0)
	assert_eq(w.rain, 0.0, "to night 2's clear evening")
