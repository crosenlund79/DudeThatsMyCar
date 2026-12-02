extends "res://tests/support/city_test.gd"
## M019: selective-colour noir. On by default (the comparison switch turns it
## off); little colour away from the light at night, most of it by day; the
## game's own lights, people and blood all in its mask; blood in the blood
## channel (always red); the blood marks are shaped and red.


func test_noir_is_the_look_and_can_be_compared() -> void:
	var noir: NoirView = main.game.noir
	assert_not_null(noir)
	assert_true(noir.enabled, "the intended look")
	await wait_process_frames(3)
	assert_true(noir.layer.visible)
	assert_lt(NoirView.base_saturation(), 0.2, "cold and nearly monochrome at night")
	DayLight.daylight = 1.0
	assert_gt(NoirView.base_saturation(), 0.8, "much more colour by day")
	DayLight.daylight = 0.0
	noir.enabled = false
	await wait_process_frames(2)
	assert_false(noir.layer.visible, "the original rendering")


func test_lights_people_and_blood_bring_colour_back() -> void:
	var noir: NoirView = main.game.noir
	noir._gather()
	var kinds := {}
	for s in noir._sources:
		kinds[s.kind] = int(kinds.get(s.kind, 0)) + 1
	assert_gt(int(kinds.get(DayLight.LIGHTS, 0)), 5, "the street lamps")
	assert_gt(int(kinds.get(NoirView.NOIR_KEEP, 0)), 0, "people and cars")
	Blood.instance.shot(walker().global_position + Vector2(80, 0), Vector2.RIGHT)
	noir._gather()
	assert_true(noir._sources.any(func(s: Dictionary) -> bool: return s.kind == NoirView.NOIR_BLOOD), "blood in the blood mask")


func test_blood_is_red_and_shaped() -> void:
	var img := Blood.splat_image(64, 1932, false)
	var centre := img.get_pixel(20, 32)
	assert_gt(centre.a, 0.5, "a mark")
	assert_gt(centre.r, centre.g * 4.0, "red")
	assert_eq(img.get_pixel(1, 1).a, 0.0, "a shape, not a square")
	var pool := Blood.splat_image(64, 7700, true)
	assert_eq(pool.get_pixel(0, 63).a, 0.0)
	assert_gt(pool.get_pixel(32, 32).a, 0.5)
