extends GutTest
## M016 AudioZones (pure): every district has its zones - the yards are
## industrial, the river's edge is waterfront, the El and the tracks are
## railway, the clubs and hotels nightlife; a zone fades with distance from
## its places; a room is a business or a home; levels follow the weight, the
## hour, indoors and the rain; every optional file is listed once.

var layouts := {}
var dir: BuildingDirectory


func before_all() -> void:
	var all := CityPlan.layouts(RiversideWard.create())
	for l in all:
		layouts[l.id] = l
	dir = BuildingDirectory.new(all)


func _mix(district: String, p: Vector2) -> Dictionary:
	return AudioZones.mix_at(p, district, AudioZones.sources(layouts[district], dir.by_district[district]))


func test_each_district_sounds_like_itself() -> void:
	var yards: DistrictLayout = layouts.yards
	var m := _mix("yards", yards.spawn)
	assert_gt(float(m.industrial), float(m.residential), "the yards are industrial")
	var ward: DistrictLayout = layouts.riverside
	var owl: InteriorPlan = null
	for p in ward.interiors:
		if p.id == "copper_owl":
			owl = p
	var at_owl := _mix("riverside", owl.outside_door(0, 20.0))
	assert_gt(float(at_owl.nightlife), 0.8, "nightlife at the Copper Owl's door")
	var far := _mix("riverside", owl.outside_door(0, 20.0) + Vector2(0, 1400))
	assert_lt(float(far.nightlife), float(at_owl.nightlife), "and less of it two blocks off")


func test_the_water_and_the_rails() -> void:
	for id in layouts:
		var l: DistrictLayout = layouts[id]
		if not l.water.is_empty():
			var r: Rect2 = l.water[0]
			var edge := Vector2(r.position.x - 40.0, r.get_center().y) if r.position.x > l.bounds.position.x + 50.0 else Vector2(r.end.x + 40.0, r.get_center().y)
			assert_gt(float(_mix(id, edge).waterfront), 0.6, "%s: the water's edge" % id)
		if l.el_line.size() > 1:
			assert_gt(float(_mix(id, l.el_line[0]).railway), 0.8, "%s: under the El" % id)


func test_rooms_levels_and_the_list() -> void:
	assert_eq(AudioZones.room_kind("stair_hall"), "apartment")
	assert_eq(AudioZones.room_kind("corner_shop"), "business")
	assert_eq(AudioZones.room_kind(""), "")
	assert_gt(AudioZones.level_db(1.0, 21 * 60.0, false, 0.0), AudioZones.level_db(0.3, 21 * 60.0, false, 0.0))
	assert_gt(AudioZones.level_db(1.0, 21 * 60.0, false, 0.0), AudioZones.level_db(1.0, 27.5 * 60.0, false, 0.0), "quieter late")
	assert_gt(AudioZones.level_db(1.0, 21 * 60.0, false, 0.0), AudioZones.level_db(1.0, 21 * 60.0, true, 0.0), "the street muffled indoors")
	assert_gt(AudioZones.level_db(1.0, 21 * 60.0, false, 0.0), AudioZones.level_db(1.0, 21 * 60.0, false, 1.0), "the rain covers it")
	assert_eq(AudioZones.level_db(0.0, 21 * 60.0, false, 0.0), -80.0)
	var names := {}
	for e in AudioZones.inventory():
		assert_false(names.has(e.name), e.name)
		names[e.name] = true
		assert_ne(String(e.use), "")
	assert_eq(names.size(), 6 + 2 + 14 + 4, "six zone beds, two room beds, fourteen one-shots, four cues")
