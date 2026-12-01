extends GutTest
## M016 ExchangeBook (pure): every exchange has a stable id, a kind, its
## speakers and two or three short lines with delivery notes; Danny answers
## in the greetings and the cop's remarks; the conditions choose (mood,
## district, hour, rain) and what was heard lately is left out; every line has
## its own id and a place for a recording.

const KINDS := ["about", "greet", "pair", "work", "shop", "cop"]


func test_every_exchange_is_well_formed() -> void:
	var ids := {}
	for e in ExchangeBook.EXCHANGES:
		assert_false(ids.has(e.id), "%s once" % e.id)
		ids[e.id] = true
		assert_has(KINDS, e.kind, e.id)
		assert_has(Standing.GROUPS + ["workers"], e.group, e.id)
		var lines: Array = e.lines
		assert_between(lines.size(), 1, 3, "%s: short" % e.id)
		for l in lines:
			assert_has(["a", "b", "danny"], l[0], e.id)
			assert_ne(String(l[1]), "", e.id)
			assert_ne(String(l[2]), "", "%s: a delivery note" % e.id)
			assert_lt(String(l[1]).length(), 90, "%s: a line, not a speech" % e.id)
		if e.kind in ["greet", "cop"]:
			assert_true(lines.any(func(l: Array) -> bool: return l[0] == "danny"), "%s: Danny answers" % e.id)
		if e.kind in ["about", "pair", "work"]:
			assert_true(lines.any(func(l: Array) -> bool: return l[0] == "b"), "%s: two people" % e.id)
			assert_false(lines.any(func(l: Array) -> bool: return l[0] == "danny"), e.id)


func test_conditions_choose() -> void:
	var wary := ExchangeBook.fitting("about", "civilians", "wary", "riverside", 22 * 60.0, false)
	assert_gt(wary.size(), 1)
	assert_true(wary.all(func(e: Dictionary) -> bool: return (e.moods as Array).has("wary")))
	var yards := ExchangeBook.fitting("work", "workers", "", "yards", 22 * 60.0, false)
	assert_true(yards.any(func(e: Dictionary) -> bool: return e.id.begins_with("work.yards")))
	assert_false(ExchangeBook.fitting("work", "workers", "", "halloran", 22 * 60.0, false).any(
		func(e: Dictionary) -> bool: return e.id.begins_with("work.yards")), "the yards' talk in the yards")
	assert_false(ExchangeBook.fitting("pair", "civilians", "", "riverside", 22 * 60.0, false).any(
		func(e: Dictionary) -> bool: return e.id.begins_with("pair.rain")), "no rain talk on a dry night")
	assert_true(ExchangeBook.fitting("pair", "civilians", "", "riverside", 22 * 60.0, true).any(
		func(e: Dictionary) -> bool: return e.id.begins_with("pair.rain")))
	assert_false(ExchangeBook.fitting("pair", "civilians", "", "riverside", 20 * 60.0, false).any(
		func(e: Dictionary) -> bool: return e.id == "pair.late.1"), "not before eleven")
	var all := ExchangeBook.fitting("about", "civilians", "wary", "riverside", 22 * 60.0, false)
	var recent := {all[0].id: true}
	assert_false(ExchangeBook.fitting("about", "civilians", "wary", "riverside", 22 * 60.0, false, recent).any(
		func(e: Dictionary) -> bool: return e.id == all[0].id), "not again so soon")


func test_every_line_has_an_id_and_a_recording_place() -> void:
	var ids := {}
	var voices := {}
	for l in ExchangeBook.all_lines():
		assert_false(ids.has(l.id))
		assert_false(voices.has(l.voice))
		ids[l.id] = true
		voices[l.voice] = true
		assert_true(String(l.voice).begins_with("voice/street/"))
	assert_gt(ids.size(), 60)
