extends GutTest
## M010 running and tiredness, pure: a run is faster than a walk and stops
## when Shift is let go; drowsiness waits for long hours awake (M018) and
## grows to its fullest when he is spent.


func test_a_run_is_faster_than_a_walk() -> void:
	var m := WalkerModel.new()
	for i in 60:
		m.update(1.0 / 60.0, Vector2.RIGHT)
	var walk := m.speed()
	m.running = true
	for i in 60:
		m.update(1.0 / 60.0, Vector2.RIGHT)
	assert_gt(m.speed(), walk * 1.6, "running")
	m.running = false
	for i in 60:
		m.update(1.0 / 60.0, Vector2.RIGHT)
	assert_almost_eq(m.speed(), walk, 0.5, "back to a walk")


func test_drowsy_only_after_long_hours_awake() -> void:
	# M018: tiredness follows the hours Danny has been up (awake_drowsy to awake_spent),
	# no longer the hour of the night (`test_night_clock` has the rest of the rule)
	var rules := NightRules.new()
	var c := NightClock.new(rules)
	var dusk := c.minute
	assert_eq(c.drowsiness(), 0.0, "fresh at dusk")
	c.set_time(dusk + float(rules.awake_drowsy) - 1.0)
	assert_eq(c.drowsiness(), 0.0, "still fresh after a long night")
	c.set_time(dusk + float(rules.awake_drowsy + rules.awake_spent) * 0.5)
	assert_almost_eq(c.drowsiness(), 0.5, 0.01, "half way to spent")
	c.set_time(dusk + float(rules.awake_spent))
	assert_almost_eq(c.drowsiness(), 1.0, 0.001, "heaviest when spent")
	c.reset()
	assert_eq(c.drowsiness(), 0.0, "a night's sleep")
