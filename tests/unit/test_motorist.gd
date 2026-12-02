extends GutTest
## M020R: Motorist - who is at the wheel and what they do when Danny shoots at the car or
## pulls the door open (pure).

const CAR := Vector2(44, 20)


func _m(temper: int, armed := false) -> Motorist:
	var m := Motorist.new()
	m.temper = temper
	m.armed = armed
	return m


func test_a_round_reaches_the_driver_only_through_the_seat() -> void:
	var seat := Motorist.seat_of(CAR)
	# from the driver's side, straight through the door at the seat
	assert_true(Motorist.cabin_hit(Vector2(seat.x, -CAR.y * 0.5), Vector2.DOWN, CAR), "through the door: hit")
	# from the driver's side at the boot: the bodywork only
	assert_false(Motorist.cabin_hit(Vector2(-CAR.x * 0.4, -CAR.y * 0.5), Vector2.DOWN, CAR), "the boot: no")
	# the bonnet from in front, off to the passenger side
	assert_false(Motorist.cabin_hit(Vector2(CAR.x * 0.5, CAR.y * 0.3), Vector2.LEFT, CAR), "the far side of the bonnet: no")
	# glancing off going away from the seat
	assert_false(Motorist.cabin_hit(Vector2(seat.x, -CAR.y * 0.5), Vector2.UP, CAR), "going the other way: no")
	# a lorry's cab is well forward
	var lorry := Vector2(112, 44)
	assert_gt(Motorist.seat_of(lorry).x, lorry.x * 0.25)


func test_most_drivers_are_timid_few_carry_guns() -> void:
	var counts := {}
	var armed := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 1000:
		var m := Motorist.make(rng.randf(), rng.randf())
		counts[m.temper] = int(counts.get(m.temper, 0)) + 1
		if m.armed:
			armed += 1
			assert_ne(m.temper, Motorist.Temper.TIMID, "the timid never carry")
	assert_gt(int(counts[Motorist.Temper.TIMID]), 500)
	assert_lt(armed, 150, "not every civilian has a gun")
	assert_gt(armed, 30)


func test_the_timid_run() -> void:
	assert_eq(_m(Motorist.Temper.TIMID).shot(false, 400.0, 120.0, true, 0.9), "flee", "moving: foot down")
	assert_eq(_m(Motorist.Temper.TIMID).shot(false, 100.0, 0.0, true, 0.9), "abandon", "stopped and close: out and run")
	assert_eq(_m(Motorist.Temper.TIMID).shot(false, 400.0, 0.0, true, 0.1), "freeze", "stopped, far: some freeze")
	var m := _m(Motorist.Temper.TIMID)
	m.shot(false, 400.0, 0.0, true, 0.1)
	assert_eq(m.shot(false, 400.0, 0.0, true, 0.9), "abandon", "frozen, then another shot: out and run")
	assert_eq(_m(Motorist.Temper.TIMID).shot(false, 400.0, 120.0, false, 0.9), "abandon", "a car that won't go: on foot")


func test_hotheads_have_it_out_and_hoods_get_away_or_shoot() -> void:
	assert_eq(_m(Motorist.Temper.HOTHEAD).shot(false, 150.0, 0.0, true, 0.5), "confront")
	assert_eq(_m(Motorist.Temper.HOTHEAD).shot(false, 400.0, 0.0, true, 0.5), "flee", "too far to bother")
	assert_eq(_m(Motorist.Temper.HOTHEAD, true).shot(false, 150.0, 0.0, true, 0.5), "threaten", "only the armed threaten")
	assert_eq(_m(Motorist.Temper.HOOD).shot(false, 150.0, 0.0, true, 0.5), "flee", "an unarmed hood gets away")
	assert_eq(_m(Motorist.Temper.HOOD, true).shot(false, 150.0, 0.0, true, 0.5), "return_fire")


func test_a_round_that_reaches_them_wounds() -> void:
	var m := _m(Motorist.Temper.TIMID)
	assert_eq(m.shot(true, 200.0, 80.0, true, 0.5), "lose_control")
	assert_eq(m.wounds, 1)
	var h := _m(Motorist.Temper.HOTHEAD)
	assert_eq(h.shot(true, 200.0, 80.0, true, 0.5), "flee", "a hothead hit drives for it")
	assert_eq(h.shot(true, 200.0, 80.0, true, 0.5), "lose_control", "hit twice, the wheel goes")
	var n := _m(Motorist.Temper.HOTHEAD)
	n.shot(false, 400.0, 0.0, true, 0.5)
	assert_eq(n.wounds, 0, "a round in the bodywork never wounds")


func test_carjacking() -> void:
	assert_eq(_m(Motorist.Temper.TIMID).carjacked(true, true, 0.99), "comply", "a gun in his face: out")
	assert_eq(_m(Motorist.Temper.TIMID).carjacked(false, true, 0.1), "comply")
	assert_eq(_m(Motorist.Temper.TIMID).carjacked(false, true, 0.9), "drive_off", "it does not always work")
	assert_eq(_m(Motorist.Temper.TIMID).carjacked(false, false, 0.9), "comply", "a car that won't go: no driving off")
	assert_eq(_m(Motorist.Temper.HOTHEAD).carjacked(false, true, 0.3), "fight")
	assert_eq(_m(Motorist.Temper.HOOD, true).carjacked(false, true, 0.3), "draw")
	assert_eq(_m(Motorist.Temper.HOOD).carjacked(false, true, 0.3), "fight", "unarmed, he fights")
	var shaken := _m(Motorist.Temper.HOTHEAD)
	shaken.shot(false, 400.0, 0.0, true, 0.5)
	assert_eq(shaken.carjacked(false, true, 0.3), "comply", "shot at already tonight: he gives it up")
