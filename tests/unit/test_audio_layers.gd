extends GutTest
## Soundscape Preparation: the sound's layers for listening tests (pure) -
## muted, heard alone, the whole-level layers' buses, back to the normal mix.


func test_the_normal_mix() -> void:
	var l := AudioLayers.new()
	assert_true(l.is_normal())
	for id in AudioLayers.ids():
		assert_true(l.audible(id), id)
		assert_eq(l.db(id), 0.0)
	assert_eq(AudioLayers.gain(null, "music"), 0.0, "no layers given: the normal mix")
	assert_eq(l.describe(), "the normal mix")


func test_muting_a_layer() -> void:
	var l := AudioLayers.new()
	assert_true(l.toggle_mute("street_beds"))
	assert_false(l.audible("street_beds"))
	assert_eq(l.db("street_beds"), AudioLayers.SILENT_DB)
	assert_true(l.audible("music"), "the others go on")
	assert_string_contains(l.describe(), "muted: Street beds")
	assert_false(l.toggle_mute("street_beds"), "again: heard again")
	assert_true(l.is_normal())


func test_hearing_one_layer_alone() -> void:
	var l := AudioLayers.new()
	l.toggle_mute("zone_beds")
	assert_true(l.toggle_solo("zone_beds"), "alone (and no longer muted)")
	assert_true(l.audible("zone_beds"))
	for id in AudioLayers.ids():
		if id != "zone_beds":
			assert_false(l.audible(id), id)
	l.add_solo("zone_oneshots")
	assert_true(l.audible("zone_oneshots"), "two alone together")
	assert_true(l.toggle_solo("street_beds"), "another alone instead")
	assert_false(l.audible("zone_beds"))
	assert_false(l.toggle_solo("street_beds"), "the only one alone, again: everything heard")
	assert_true(l.is_normal())


func test_the_whole_level_layers() -> void:
	var l := AudioLayers.new()
	assert_false(l.bus_muted("effects"))
	l.toggle_mute("effects")
	assert_true(l.bus_muted("effects"))
	l.clear()
	l.toggle_solo("street_beds")
	assert_true(l.bus_muted("effects"), "another alone: the Effects level is silent")
	assert_true(l.bus_muted("engine"))
	l.toggle_solo("cues")
	assert_false(l.bus_muted("effects"), "the cues alone: their Effects level stays open")
	assert_true(l.bus_muted("engine"))
	l.clear()
	assert_true(l.is_normal())


func test_every_layer_named_and_described() -> void:
	var seen := {}
	for row in AudioLayers.LAYERS:
		assert_false(seen.has(row[0]), "once: " + row[0])
		seen[row[0]] = true
		assert_ne(AudioLayers.name_of(row[0]), row[0])
		assert_ne(AudioLayers.what_of(row[0]), "")
	for bl in AudioLayers.BUS_LAYERS:
		assert_true(seen.has(bl))
