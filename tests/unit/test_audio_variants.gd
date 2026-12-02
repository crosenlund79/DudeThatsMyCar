extends GutTest
## City Has a Voice: the names one sound may be supplied under (AudioVariants) -
## its own and its aliases, numbered variations, night and day versions - and
## the picking of one recording at a time, never the same twice running.


func test_the_names_looked_for_in_order() -> void:
	var c := AudioVariants.candidates("zone/residential_dog")
	var names := c.map(func(e: Dictionary) -> String: return e.name)
	assert_eq(names[0], "zone/residential_dog", "its own name first")
	assert_true(names.has("zone/residential_dog_1"))
	assert_true(names.has("zone/residential_dog_%d" % AudioVariants.MAX_NUMBER))
	assert_false(names.has("zone/residential_dog_%d" % (AudioVariants.MAX_NUMBER + 1)))
	assert_true(names.has("zone/dog_barking_4"), "the user's own name for it")
	assert_lt(names.find("zone/residential_dog_12"), names.find("zone/dog_barking"), "its own names before an alias")
	assert_true(names.has("zone/residential_dog_night_2"))
	for e in c:
		assert_true(e.time in ["", "night", "day"])
		if String(e.name).ends_with("_day") or String(e.name).contains("_day_"):
			assert_eq(e.time, "day", e.name)
	assert_eq(AudioVariants.names("ambience/room_apartment"), ["ambience/room_apartment", "ambience/zone_apartment",
		"ambience/zone_room_apartment"])
	assert_eq(AudioVariants.names("zone/railway_whistle"), ["zone/railway_whistle"], "no alias: its own name only")


func test_the_files_for_the_time_of_day() -> void:
	var night := {"name": "n", "time": "night"}
	var day := {"name": "d", "time": "day"}
	var any := {"name": "a", "time": ""}
	assert_eq(AudioVariants.bed_for([night, day], "night"), night)
	assert_eq(AudioVariants.bed_for([night, day], "day"), day)
	assert_eq(AudioVariants.bed_for([any, night], "day"), any, "none for the day: the one for any time")
	assert_eq(AudioVariants.bed_for([night], "day"), night, "only a night version: heard by day too")
	assert_true(AudioVariants.bed_for([], "day").is_empty())
	assert_eq(AudioVariants.for_time([night, day, any], "night"), [night, any])
	assert_eq(AudioVariants.for_time([night], "day"), [night], "nothing for the day: the night's rather than silence")


func test_one_at_random_never_the_same_twice_running() -> void:
	assert_eq(AudioVariants.pick(0, -1, 0.5), -1)
	assert_eq(AudioVariants.pick(1, 0, 0.5), 0, "only one: that one again")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var last := -1
	var seen := {}
	for i in 400:
		var k := AudioVariants.pick(4, last, rng.randf())
		assert_ne(k, last, "never twice running")
		assert_between(k, 0, 3)
		seen[k] = int(seen.get(k, 0)) + 1
		last = k
	for k in 4:
		assert_between(int(seen.get(k, 0)), 70, 130, "each of four about a quarter of the time")
	assert_eq(AudioVariants.pick(4, 2, 0.999), 3)
	assert_eq(AudioVariants.pick(4, 2, 0.0), 0)
