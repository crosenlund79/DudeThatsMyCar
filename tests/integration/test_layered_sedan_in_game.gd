extends "res://tests/support/city_test.gd"
## Consolidation (audio + layered car): Danny's own sedan in the real game is
## the approved layered, destructible 1932 sedan - real crashes damage the
## zone they strike, a totalled car's engine dies and it rolls to a halt, the
## engine sound falls silent, and the developer tools repair it.


func mine() -> Car:
	return main.fleet.my_car()


func wreck_of(c: Car) -> CarWreckage:
	return c.get_node_or_null("Wreckage") as CarWreckage


func test_his_own_sedan_is_the_layered_car() -> void:
	var c := mine()
	assert_not_null(c, "Danny has his own car")
	assert_eq(c.vehicle.params.display_name, "Sedan")
	var w := wreck_of(c)
	assert_not_null(w, "his sedan carries the layered car")
	assert_false(c.sprite.visible, "the flat sprite is hidden")
	assert_false(c.shadow.visible, "the layered car paints its own shadow")
	assert_eq(w.stage_name(), "INTACT")
	var others: Array = main.fleet.cars.filter(func(o: Car) -> bool: return o != c and wreck_of(o) != null)
	assert_eq(others.size(), 1, "M018: one other sedan in the ward is layered (in another paint)")
	assert_eq(others[0].vehicle.params.display_name, "Sedan", "only sedans: the collision footprint is the sedan's")
	assert_gt(wreck_of(others[0]).look.paint, 0)


func test_a_real_crash_damages_the_struck_zone() -> void:
	var c := mine()
	var w := wreck_of(c)
	await park(c, Vector2(2720, 600), -PI / 2)  # heading north at the row east of the Copper Owl
	await seat_in(c)
	await hold(Vector2(0, -1), 180)  # into the front wall at y 439
	assert_gt(float(w.look.damage.front), 0.0, "the nose took the blow")
	assert_eq(float(w.look.damage.rear), 0.0, "the tail did not")


func test_totalled_the_engine_dies_and_it_rolls_to_a_halt() -> void:
	var c := mine()
	var w := wreck_of(c)
	await park(c, Vector2(1000, 1500), 0.0)  # middle of Pruitt Street
	await seat_in(c)
	main.vehicle_audio.attach(c)
	await hold(Vector2(0, -1), 90)
	assert_gt(c.model.forward_speed(), 150.0)
	for i in 4:
		w.blow("front", 400.0)  # the closing speed of a hard crash
	assert_eq(w.stage_name(), "TOTALLED")
	assert_true(c.engine_dead, "the engine died")
	var before := c.model.forward_speed()
	await hold(Vector2(0, -1), 30)
	assert_lt(c.model.forward_speed(), before, "W does nothing: it coasts and slows")
	await hold(Vector2(0, -1), 600)
	assert_true(w.disabled, "it rolled to a halt")
	assert_eq(c.model.velocity, Vector2.ZERO)
	assert_lt(main.vehicle_audio.engine.volume_db, -30.0, "the engine sound fell silent")
	w.repair()
	assert_eq(w.stage_name(), "INTACT")
	assert_false(c.engine_dead)
	await hold(Vector2(0, -1), 60)
	assert_gt(c.model.forward_speed(), 60.0, "repaired, it drives again")


func test_the_developer_tool_repairs_it() -> void:
	var w := wreck_of(mine())
	w.look.set_stage(2, false)
	assert_eq(w.stage_name(), "WRECKED")
	for cat in DevTools.new(main.game).catalogue():
		for t in cat.tools:
			if t.id == "car_mine_repair":
				t.run.call()
	assert_eq(w.stage_name(), "INTACT")


## M018: a car driving into the parked sedan damages the side it struck.
func test_a_parked_sedan_is_damaged_when_rammed() -> void:
	var c := mine()
	var w := wreck_of(c)
	await park(c, Vector2(1000, 1500), 0.0)  # middle of Pruitt Street, heading east
	var other := roadster()
	await park(other, Vector2(1000, 1420), PI / 2)  # north of it, heading south into its left side
	await seat_in(other)
	await hold(Vector2(0, -1), 90)
	assert_gt(float(w.look.damage.left), 0.0, "the left side took the blow")
	assert_eq(float(w.look.damage.right), 0.0)


## M018: bullets damage the panel they strike; broken headlamps give no light.
func test_gunfire_and_broken_headlamps() -> void:
	var c := mine()
	var w := wreck_of(c)
	for i in 4:
		c.hit_by_bullet(c.global_position + c.global_transform.x * 30.0, -c.global_transform.x)
	assert_almost_eq(float(w.look.damage.front), 4 * CarWreckage.BULLET_BLOW, 0.001, "four bullets into the nose")
	var lights := c.get_node("Lights") as VehicleLights
	lights.set_on(true)
	w.look.set_damage({"front": 0.9})  # crushed: both headlamps gone
	await wait_frames(2)
	assert_false(w.look.headlamp_working("l"))
	assert_false(lights.beam.enabled, "no headlamp, no beam")


## M018: the damage is in the save and comes back, a totalled car dead where it stands.
func test_damage_survives_the_save() -> void:
	var c := mine()
	var w := wreck_of(c)
	w.look.set_damage({"rear": 1.0, "left": 0.3})
	var saved: Dictionary = main.fleet.to_save()
	assert_true(saved.wrecks.has(main.fleet.ids[main.fleet.cars.find(c)]))
	var json: Dictionary = JSON.parse_string(JSON.stringify(saved))
	w.repair()
	main.fleet.restore_wrecks(json)
	assert_eq(w.stage_name(), "TOTALLED")
	assert_almost_eq(float(w.look.damage.left), 0.3, 0.001)
	assert_true(c.engine_dead, "a totalled car is still dead after loading")
