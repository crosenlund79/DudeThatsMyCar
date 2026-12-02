extends GutTest
## M003 the clock: every night starts in the evening and runs while you play.
## M018: it runs the whole day to the next evening (no stop at dawn), knows
## the weekday and the part of the day, how much daylight there is, and
## counts how long Danny has been awake (drowsiness and the "tired" reminder).


func test_a_night_starts_in_the_evening() -> void:
	var c := NightClock.new()
	assert_eq(c.text(), "7:30 PM")
	assert_false(c.is_late())
	assert_eq(c.activity(), 1.0, "a lively evening")
	assert_eq(c.period(), "evening")
	assert_eq(c.weekday(1), "FRIDAY", "night 1 is a Friday evening")


func test_time_runs_and_reads_like_a_clock() -> void:
	var c := NightClock.new()
	c.advance(30.0 / c.rules.minutes_per_second)  # thirty game minutes
	assert_eq(c.text(), "8:00 PM")
	c.set_time(24 * 60 + 5)
	assert_eq(c.text(), "12:05 AM")
	assert_eq(c.weekday(1), "SATURDAY", "past midnight it is the next day")
	c.set_time(24 * 60 + 60 + 10)
	assert_eq(c.text(), "1:10 AM")


func test_the_clock_runs_through_dawn_into_the_day() -> void:
	var c := NightClock.new()
	c.set_time(c.rules.dawn_minute)
	assert_true(c.is_dawn())
	c.advance(240.0 / c.rules.minutes_per_second)
	assert_eq(c.text(), "9:30 AM", "no stop at dawn")
	assert_eq(c.period(), "morning")
	assert_eq(c.daylight(), 1.0, "broad daylight")
	c.advance(1e6)
	assert_eq(c.minute, c.end_minute(), "it stops only at the next evening, for the night to turn over")
	c.turn_over()
	assert_eq(c.text(), "7:30 PM")
	assert_eq(c.weekday(2), "SATURDAY", "night 2 is Saturday evening")


func test_daylight_and_warmth_follow_the_sun() -> void:
	var c := NightClock.new()
	assert_eq(c.daylight(), 0.0, "7:30 pm is dark")
	c.set_time(24 * 60 + 2 * 60)
	assert_eq(c.daylight(), 0.0)
	c.set_time(24 * 60 + 12 * 60)
	assert_eq(c.daylight(), 1.0, "noon")
	assert_eq(c.warmth(), 0.0, "no warmth at noon")
	c.set_time(24 * 60 + 18 * 60 + 45)
	assert_gt(c.warmth(), 0.9, "the low sun of the late afternoon")


func test_drowsiness_follows_hours_awake_not_the_hour() -> void:
	var c := NightClock.new()
	c.set_time(24 * 60 + 5 * 60)  # 5 am, up since 7:30 pm: nine and a half hours
	assert_eq(c.drowsiness(), 0.0)
	assert_false(c.is_late())
	c.set_time(24 * 60 + 9 * 60)  # 9 am: thirteen and a half hours
	assert_true(c.is_late())
	assert_gt(c.drowsiness(), 0.0)
	c.awake = 0.0  # he slept
	assert_eq(c.drowsiness(), 0.0)
	c.awake = float(c.rules.awake_spent)
	assert_eq(c.drowsiness(), 1.0)


func test_the_streets_quieten_in_the_small_hours_and_fill_by_day() -> void:
	var c := NightClock.new()
	var last := 2.0
	for m in [21 * 60, 23 * 60, 24 * 60 + 60, 24 * 60 + 180, c.rules.dawn_minute]:
		c.set_time(m)
		assert_lte(c.activity(), last)
		last = c.activity()
	assert_lt(last, 0.4, "nearly empty before dawn")
	assert_gt(last, 0.0, "but never dead")
	c.set_time(24 * 60 + 8 * 60)
	assert_eq(c.activity(), 1.0, "the morning rush")
	c.set_time(24 * 60 + 17 * 60 + 30)
	assert_eq(c.activity(), 1.0, "and the evening's")


func test_the_hours_are_configurable() -> void:
	var r := NightRules.new()
	r.start_minute = 21 * 60
	r.minutes_per_second = 2.0
	var c := NightClock.new(r)
	assert_eq(c.text(), "9:00 PM")
	c.advance(30.0)
	assert_eq(c.text(), "10:00 PM")
	assert_eq(c.end_minute(), 21 * 60 + 1440.0)
