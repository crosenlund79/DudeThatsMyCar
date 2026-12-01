extends GutTest
## M016 Standing (pure): how each district's people see Danny comes only from
## what they could know - his own ward knows he is Rourke's man, a stranger
## district knows nothing until the talk reaches somebody there; violence
## makes people wary and shopkeepers frightened, good turns make them
## friendly, beating a rival earns the outfits' respect, what a copper saw
## makes the police hostile; the same facts give different groups different
## moods (no single good-or-bad score); old talk counts less.


func _rackets() -> Rackets:
	return Rackets.new(EconomyRules.new())


func test_his_own_ward_knows_him_a_stranger_district_does_not() -> void:
	var r := _rackets()
	var ward := Standing.read(r, "riverside")
	assert_eq(ward.known, 2)
	assert_eq(ward.moods.civilians, "curious")
	assert_eq(ward.moods.shopkeepers, "deferential")
	assert_eq(ward.moods.police, "watchful")
	assert_eq(ward.moods.acquaintances, "familiar")
	var yards := Standing.read(r, "yards")
	assert_eq(yards.known, 0, "nobody in the yards has heard of him")
	assert_eq(yards.moods.civilians, "indifferent")
	assert_eq(yards.moods.police, "indifferent")
	assert_eq(yards.reasons, [])


func test_talk_reaches_a_district_only_through_its_people() -> void:
	var r := _rackets()
	var item := r.rumours.start("shot", "novak", r.night)
	assert_true((Standing.read(r, "riverside").reasons as Array).any(func(x: String) -> bool: return x.contains("shooting")))
	assert_eq(Standing.read(r, "yards").reasons, [], "the yards have not heard")
	(item.known as Array).append("dutch")  # Dutch hears it over the counter
	assert_true((Standing.read(r, "yards").reasons as Array).any(func(x: String) -> bool: return x.contains("shooting")),
		"now the yards have")


func test_violence_and_good_turns_and_respect() -> void:
	var r := _rackets()
	r.rumours.start("shot", "novak", r.night)
	var s := Standing.read(r, "riverside")
	assert_eq(s.moods.civilians, "wary", "a shooting: people keep out of his way")
	assert_eq(s.moods.shopkeepers, "frightened")
	assert_eq(s.moods.police, "suspicious", "the beat hears the street")
	var g := _rackets()
	g.rumours.start("favour", "novak", g.night)
	g.rumours.start("paid", "sal", g.night)
	assert_eq(Standing.read(g, "riverside").moods.shopkeepers, "friendly")
	var f := _rackets()
	f.rumours.start("job_beaten", "lefty", f.night).known.append("eddie")
	var fs := Standing.read(f, "riverside")
	assert_eq(fs.moods.gangsters, "respectful", "beating Lefty earns the outfits' respect")
	assert_ne(fs.moods.gangsters, fs.moods.civilians, "the same facts, different groups, different moods")


func test_the_police_go_by_evidence() -> void:
	var r := _rackets()
	r.cafe.seen = true
	assert_eq(Standing.read(r, "halloran").moods.police, "hostile", "a copper saw him by the Packard")
	assert_true((Standing.read(r, "halloran").reasons as Array).has("a copper saw you by Duggan's Packard"))
	assert_eq(Standing.read(r, "yards").moods.police, "indifferent", "the yards' coppers never heard")


func test_old_talk_counts_less() -> void:
	var r := _rackets()
	r.rumours.start("shot", "novak", r.night)
	var fresh := float(Standing.read(r, "riverside").fear)
	r.night += 6
	assert_lt(float(Standing.read(r, "riverside").fear), fresh * 0.5)
