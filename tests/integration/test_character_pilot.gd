extends "res://tests/support/city_test.gd"
## Character pilot (a visual experiment): the developer tools put Danny and everybody else in
## the 3D-baked look and back; the tilted sheet's frame follows the facing and the pose, the
## sprite is never turned; the line-up comes and goes. A smoke check, not a full suite.


func after_each() -> void:
	super()
	PilotLook.on_danny = false
	PilotLook.on_everyone = false
	PilotLook.size = 1.0
	PilotLook.tilted = true


func test_danny_in_the_pilot_look_and_back() -> void:
	await at_the_streetcar_stop()
	var old_texture := walker().sprite.texture
	main.dev.run("pilot_danny")
	assert_not_null(walker().pilot, "in the pilot look")
	assert_eq(walker().sprite.vframes, PilotLook.DIRS)
	# walking east: the east row, a walking column, the sprite upright
	await hold(Vector2.RIGHT, 40)
	cmd = PlayerCommand.make(Vector2.RIGHT, false, false, walker().global_position + Vector2(200, 0))
	await wait_physics_frames(6)
	var f := walker().sprite.frame
	assert_eq(f / PilotLook.COLS, 0, "facing east: the first row")
	assert_between(f % PilotLook.COLS, 1, 8, "a walking frame")
	assert_eq(walker().sprite.rotation, 0.0, "never turned")
	# the gun out, facing south: the south row, the gun held out
	cmd = PlayerCommand.make(Vector2.ZERO, false, false, walker().global_position + Vector2(0, 200))
	await draw_gun()
	await wait_physics_frames(12)
	f = walker().sprite.frame
	assert_eq(f / PilotLook.COLS, 4, "facing south: row 4")
	assert_eq(f % PilotLook.COLS, 9, "standing with the gun held out")
	assert_false(walker().pistol.visible, "the gun is in the baked figure's hand")
	main.dev.run("pilot_size_130")
	assert_almost_eq(walker().sprite.scale.x, PilotLook.BASE_WORLD / PilotLook.CELL * 1.3, 0.001)
	main.dev.run("pilot_tilt")
	assert_eq(walker().sprite.vframes, 1, "the flat sheet")
	await wait_physics_frames(3)
	assert_almost_eq(walker().sprite.rotation, walker().model.facing, 0.01, "turned like the old sprites")
	main.dev.run("pilot_danny")
	assert_null(walker().pilot)
	assert_eq(walker().sprite.texture, old_texture, "the painted sprite back")


func test_everybody_and_the_line_up() -> void:
	await at_the_streetcar_stop()
	main.dev.run("pilot_everyone")
	var cop: PoliceOfficer = main.officer
	assert_not_null(cop.body.pilot, "the beat cop in the pilot look")
	assert_eq(cop.body.pilot.who, "cop")
	assert_null(walker().pilot, "Danny has his own switch")
	main.dev.run("pilot_lineup")
	var l: PilotLineup = main.dev.lineup
	assert_not_null(l)
	assert_eq(l._figures.size(), 20, "four people, five looks each")
	for m in PilotLineup.MODES.size():
		l.next_mode()
		await wait_frames(3)
	main.dev.run("pilot_lineup_clear")
	await wait_frames(2)
	assert_false(is_instance_valid(l), "gone")
	main.dev.run("pilot_everyone")
	assert_null(cop.body.pilot, "back to the painted copper")
