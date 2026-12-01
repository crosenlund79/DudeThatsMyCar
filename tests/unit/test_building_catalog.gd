extends GutTest
## M016 BuildingCatalog, InteriorTemplates, BuildingStates and BuildingTalk
## (pure): every building's identity is stable and its own; doors are placed
## on open ground clear of lamp posts and other doors; every room made from a
## template can be walked through to every place in it; the templates are
## used across the city and vary between buildings; per-building state never
## leaks from one building to another and survives a save; the words of
## ordinary rooms.

var layouts: Array
var dir: BuildingDirectory


func before_all() -> void:
	layouts = CityPlan.layouts(RiversideWard.create())
	dir = BuildingDirectory.new(layouts)


func test_identities_are_stable_and_unique() -> void:
	var again := BuildingDirectory.new(CityPlan.layouts(RiversideWard.create()))
	assert_eq(again.records.size(), dir.records.size())
	var ids := {}
	for i in dir.records.size():
		var a: Dictionary = dir.records[i]
		var b: Dictionary = again.records[i]
		assert_eq(a.id, b.id)
		assert_eq(a.door, b.door, "%s: the same door every time" % a.id)
		assert_eq(a.template, b.template)
		assert_false(ids.has(a.id), "%s once" % a.id)
		ids[a.id] = true
		assert_ne(String(a.address), "", "%s has an address" % a.id)
		assert_ne(String(a.kind), "", "%s has a kind" % a.id)
		assert_has(["open", "restricted", "locked"], a.access)


func test_the_handcrafted_rooms_keep_their_own() -> void:
	for l in layouts:
		for p in (l as DistrictLayout).interiors:
			assert_true(dir.record("%s/%d" % [l.id, (p as InteriorPlan).building]).is_empty(),
				"%s keeps its own room" % (p as InteriorPlan).id)


func test_doors_on_open_ground_clear_of_lamps_and_each_other() -> void:
	for l in layouts:
		var d: DistrictLayout = l
		var recs: Array = dir.by_district[d.id]
		for r in recs:
			var out: Vector2 = r.entrance
			assert_true(d.is_open_ground(out, 10.0), "%s: its door opens on the pavement" % r.id)
			assert_false((r.rect as Rect2).has_point(out), "%s: outside its building" % r.id)
			for lamp in d.lamps:
				assert_gte((lamp as Vector2).distance_to(out), BuildingCatalog.CLEAR_LAMP, "%s: no lamp post in its way" % r.id)
			for other in recs:
				if other != r:
					assert_gte((other.entrance as Vector2).distance_to(out), BuildingCatalog.CLEAR_DOOR - 0.01,
						"%s and %s apart" % [r.id, other.id])


func test_every_room_can_be_walked_through() -> void:
	var n := 0
	for r in dir.records:
		var p := InteriorTemplates.plan_for(r)
		if String(r.template) == "":
			assert_null(p)
			continue
		n += 1
		assert_true(p.building_rect.encloses(p.room), "%s: the room inside its building" % r.id)
		assert_eq(RoomPaths.problems(p), [] as Array[String], "%s (%s)" % [r.id, r.template])
	assert_gt(n, 120)


func test_templates_are_used_and_vary() -> void:
	var used := {}
	var floors := {}
	var looks := {}
	for r in dir.records:
		var p := InteriorTemplates.plan_for(r)
		if p == null:
			continue
		used[r.template] = true
		floors[p.floor] = true
		for person in p.people:
			looks[person.look] = true
	assert_gte(used.size(), 10, "at least ten of the twelve templates in use: %s" % [used.keys()])
	assert_gte(floors.size(), 5, "floors vary")
	assert_gte(looks.size(), 6, "people vary")
	var halls := dir.records.filter(func(r: Dictionary) -> bool: return r.template == "stair_hall")
	var differ := 0
	for i in range(1, halls.size()):
		var a := InteriorTemplates.plan_for(halls[i - 1])
		var b := InteriorTemplates.plan_for(halls[i])
		if a.floor != b.floor or a.people.size() != b.people.size() or a.lamps[0].color != b.lamps[0].color:
			differ += 1
	assert_gt(differ, halls.size() / 3, "stair halls are not all alike")


func test_access_and_hours() -> void:
	var bakery := {}
	for r in dir.records:
		if r.kind == "bakery":
			bakery = r
	assert_false(bakery.is_empty(), "a bakery somewhere")
	assert_false(BuildingCatalog.opens(bakery, 23.0 * 60.0), "dark before three")
	assert_true(BuildingCatalog.opens(bakery, 27.5 * 60.0), "the ovens lit at three")
	for r in dir.records:
		if r.access == "locked":
			assert_false(BuildingCatalog.opens(r, 22.0 * 60.0), "%s never opens" % r.id)
			assert_ne(String(r.closed_text), "", "%s says why" % r.id)


func test_state_is_per_building_and_saved() -> void:
	var s := BuildingStates.new()
	assert_true(s.visit("riverside/1", 1))
	assert_false(s.visit("riverside/1", 1), "the first visit once")
	s.toggle_lights("riverside/1")
	s.mark_read("riverside/2")
	assert_true(s.meet("riverside/1", 0))
	assert_false(s.lights_on("riverside/1"))
	assert_true(s.lights_on("riverside/2"), "another building's lights untouched")
	assert_false(s.was_read("riverside/1"))
	assert_false(s.has_met("riverside/2", 0))
	var back := BuildingStates.new()
	back.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(back.visits("riverside/1"), 2)
	assert_false(back.lights_on("riverside/1"))
	assert_true(back.was_read("riverside/2"))
	assert_true(back.has_met("riverside/1", 0))
	var junk := BuildingStates.new()
	junk.from_dict({"x": 3, "riverside/9": {"visits": -4, "met": "nope", "lights_off": true}})
	assert_false(junk.data.has("x"), "a malformed entry dropped")
	assert_eq(junk.visits("riverside/9"), 0)
	assert_false(junk.lights_on("riverside/9"))


func test_the_words_of_ordinary_rooms() -> void:
	var r := Rackets.new()
	var talk := Conversations.new(r)
	talk.buildings = dir
	var seen := {}
	for rec in dir.records:
		var p := InteriorTemplates.plan_for(rec)
		if p == null or seen.has(rec.template):
			continue
		seen[rec.template] = true
		var read := talk.open("read/" + String(rec.id), {})
		assert_true(read.get("narrated", false), "%s: something to read" % rec.template)
		assert_ne(String(read.text), "Nothing worth reading.", rec.template)
		for person in p.people:
			var page := talk.open(person.id, {"minute": 1300.0})
			assert_false(page.is_empty(), "%s: %s speaks" % [rec.template, person.id])
			assert_true((page.options as Array).any(func(o: Dictionary) -> bool: return o.id == "bye"), "and can be left")
			assert_eq(talk.speaker(person.id), String(person.name), "named once met")
	assert_gte(seen.size(), 10)
	var first: Dictionary = dir.records.filter(func(x: Dictionary) -> bool: return not (x.occupants as Array).is_empty())[0]
	var fresh := BuildingDirectory.new([])
	fresh.records = dir.records
	fresh.by_id = dir.by_id
	fresh.by_district = dir.by_district
	var talk2 := Conversations.new(r)
	talk2.buildings = fresh
	assert_eq(talk2.speaker("occ/%s/0" % first.id), String(first.occupants[0].role).capitalize(), "a stranger by his job until met")
