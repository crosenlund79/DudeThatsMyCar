extends GutTest
## Soundscape Preparation: the street's occasional sounds never pile up
## (pure) - two never start together, no more than two at once, the same one
## not again soon; thunder always goes, and the others wait for it.


func test_two_never_start_together() -> void:
	var g := OneShotGate.new()
	assert_true(g.try_start("ambience/horn", 1.0))
	assert_false(g.try_start("ambience/clatter", 1.0), "a moment later: held back")
	g.tick(OneShotGate.MIN_GAP + 0.01)
	assert_true(g.try_start("ambience/clatter", 1.0))
	assert_eq(g.stats.passed, 2)
	assert_eq(g.stats.refused, 1)


func test_no_more_than_two_at_once() -> void:
	var g := OneShotGate.new()
	assert_true(g.try_start("a", 10.0))
	g.tick(2.0)
	assert_true(g.try_start("b", 10.0))
	g.tick(2.0)
	assert_eq(g.sounding(), 2)
	assert_false(g.try_start("c", 1.0), "two sounding already")
	g.tick(6.5)
	assert_eq(g.sounding(), 1, "the first has ended")
	assert_true(g.try_start("c", 1.0))


func test_the_same_sound_not_again_soon() -> void:
	var g := OneShotGate.new()
	assert_true(g.try_start("zone/residential_dog", 1.0))
	g.tick(5.0)
	assert_false(g.try_start("zone/residential_dog", 1.0), "the dog again so soon")
	assert_true(g.try_start("zone/residential_window", 1.0), "another sound may")
	g.tick(OneShotGate.REPEAT)
	assert_true(g.try_start("zone/residential_dog", 1.0))


func test_thunder_goes_and_the_others_wait() -> void:
	var g := OneShotGate.new()
	assert_true(g.try_start("ambience/horn", 4.0))
	g.note("weather/thunder_near", 6.0)  # (never refused)
	assert_eq(g.sounding(), 2)
	g.tick(OneShotGate.MIN_GAP + 0.5)
	assert_false(g.try_start("ambience/clatter", 1.0), "thunder still rolling with the horn")
	g.tick(4.0)
	assert_true(g.try_start("ambience/clatter", 1.0))


func test_the_soundscapes_own_spacing_is_never_cut_by_the_repeat_rule() -> void:
	for kind in ["horn", "foghorn", "clatter"]:
		assert_gt(SoundscapeMix.next_gap(kind, 1.0, 0.0), OneShotGate.REPEAT, kind)
