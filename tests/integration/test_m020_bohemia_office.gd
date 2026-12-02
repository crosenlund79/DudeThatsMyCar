extends "res://tests/support/city_test.gd"
## M020: Madame Lavigne's office at the Hotel Bohemia can be walked into (it was blocked by the
## lounge's club table and the desk), round its furniture, and out again - with the normal movement.


func test_the_office_can_be_entered_and_left() -> void:
	var l: DistrictLayout = main.world.layouts["market"]
	var plan: InteriorPlan = l.interiors.filter(func(p: InteriorPlan) -> bool: return p.id == "bohemia")[0]
	main.rackets.underworld.flags.bohemia_known = true
	walker().place(plan.outside_door(0, 60.0), 0.0)
	main.world.load_now("market")
	main.camera.snap_to(walker())
	await wait_physics_frames(5)
	assert_not_null(main.interiors.view_of("bohemia"), "the Bohemia is built")
	assert_true(await walk_in_to(plan, "odette"), "in the office, at Madame Lavigne's desk")
	var office_x: float = plan.partitions[1].a.x
	assert_gt(walker().global_position.x, office_x, "beyond the office partition")
	assert_true(main.interactions.prompt().contains("Madame Lavigne"), "her talk is offered (%s)" % main.interactions.prompt())
	for p in path_in_room(plan, walker().global_position, plan.inside_door(0, 14.0), 8.0):
		await walk_to(p, 4.0, 120)
	await walk_to(plan.outside_door(0, 30.0), 4.0, 240)
	assert_false(plan.room.has_point(walker().global_position), "back out in Market Street")
