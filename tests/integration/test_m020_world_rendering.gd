extends "res://tests/support/city_test.gd"
## M020: the gray patches. (1) A building's room taken away while its roof was fading back in left
## the building see-through or hidden for good (the clear colour showed through its footprint).
## (2) Where four districts meet, only three could be built, so the fourth - on screen - stayed unbuilt.


func test_a_room_removed_mid_fade_puts_its_building_back() -> void:
	var b: Buildings = main.buildings
	var rec: Dictionary = {}
	for r in b.directory.by_district.get("riverside", []):
		if String(r.template) != "" and r.access != "locked":
			rec = r
			break
	assert_false(rec.is_empty(), "an ordinary building with a room")
	for instant in [false, true]:
		var view: InteriorView = b.make(rec)
		var host := view.host
		view.set_inside(true, true)
		view.set_inside(false)  # he steps out; the roof starts fading back
		if not instant:
			await wait_process_frames(2)
		assert_true(b.unmake(rec.id), "the room goes (shut while he was inside)")
		await wait_process_frames(5)
		assert_true(host.visible, "the building is drawn again")
		assert_almost_eq(host.modulate.a, 1.0, 0.001, "and opaque")


func test_every_district_in_view_is_built_where_four_meet() -> void:
	var at := Vector2(-1660, 2660)  # the corner of the ward, the yards, Halloran Square and Canal Market
	walker().place(at, 0.0)
	main.camera.snap_to(walker())
	var four := ["riverside", "yards", "halloran", "market"]
	for i in 900:
		await wait_physics_frames(1)
		if four.all(func(id: String) -> bool: return main.world.is_ready(id)):
			break
	main.camera.snap_to(walker())
	await wait_physics_frames(30)
	var view: Rect2 = main.camera.view_rect()
	var seen := 0
	for id in main.world.order:
		if (main.world.layouts[id] as DistrictLayout).bounds.intersects(view):
			seen += 1
			assert_true(main.world.is_ready(id), "%s is on screen and built" % id)
	assert_eq(seen, 4, "all four districts on screen here (%d; view %s)" % [seen, view])
	assert_lte(main.world.loaded.size(), DistrictStreamer.MAX_LOADED)
