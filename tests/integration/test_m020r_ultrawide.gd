extends "res://tests/support/city_test.gd"
## M020R: wide screens. The picture's height stays put and a wider window shows
## more of the city to each side (nothing stretched, no bars); the HUD's corner
## panels stay inside a 21:9 frame; the districts the camera sees are built.

var _before := Vector2i.ZERO


func before_each() -> void:
	super()
	_before = get_tree().root.size


func after_each() -> void:
	get_tree().root.size = _before
	super()


func _shape(w: int, h: int) -> void:
	get_tree().root.size = Vector2i(w, h)
	await wait_physics_frames(3)


func test_wider_shows_more_world_not_stretched() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "expand")
	var seen := {}
	for shape in [[1920, 1080], [2560, 1440], [3840, 2160], [2560, 1080], [3440, 1440], [3840, 1080], [5120, 1440]]:
		await _shape(shape[0], shape[1])
		var vis := get_viewport().get_visible_rect().size
		var aspect := float(shape[0]) / float(shape[1])
		assert_almost_eq(vis.y, 720.0, 1.0, "%s: the height stays the base 720" % [shape])
		assert_almost_eq(vis.x / vis.y, aspect, 0.02, "%s: the full width is used, no bars" % [shape])
		var view: Rect2 = main.camera.view_rect()
		assert_almost_eq(view.size.x / view.size.y, aspect, 0.02, "%s: the camera sees the screen's shape" % [shape])
		seen[shape[0] * 10000 + shape[1]] = view.size.x
	assert_gt(seen[38401080], seen[19201080] * 1.9, "32:9 shows about twice as much city across as 16:9")
	assert_gt(seen[25601080], seen[19201080] * 1.25, "21:9 shows more than 16:9")


func test_hud_corners_stay_in_a_comfortable_frame() -> void:
	await _shape(1920, 1080)
	var f: Rect2 = main.hud.frame()
	assert_almost_eq(f.size.x, 1280.0, 1.0, "16:9: the whole width")
	await _shape(3840, 1080)
	await wait_frames(2)
	var vis := get_viewport().get_visible_rect().size
	f = main.hud.frame()
	assert_almost_eq(f.size.x / f.size.y, 21.0 / 9.0, 0.01, "32:9: corners in a 21:9 frame")
	assert_almost_eq(f.get_center().x, vis.x * 0.5, 1.0, "centred")
	assert_gt(main.hud.minimap.position.x, f.position.x, "the minimap inside it")
	assert_gt(main.hud.top_left.position.x, vis.x * 0.1, "the place and purse not at the far edge")
	assert_lt(main.hud.help_panel.position.x + main.hud.help_panel.size.x, vis.x * 0.9, "nor the help on the right")
	main.modals.open_menu(true)
	await wait_frames(2)
	assert_almost_eq(main.hud.game_menu.size.x, vis.x, 1.0, "the menu's page fills the screen")
	main.modals.open_menu(false)


func test_the_districts_in_view_are_built_on_a_super_ultrawide() -> void:
	await _shape(5120, 1440)
	var at := Vector2(-1660, 2660)  # where four districts meet: the hardest view
	walker().place(at, 0.0)
	main.camera.snap_to(walker())
	for i in 900:
		await wait_physics_frames(1)
		var view: Rect2 = main.camera.view_rect()
		if main.world.order.all(func(id: String) -> bool:
				return not (main.world.layouts[id] as DistrictLayout).bounds.intersects(view) or main.world.is_ready(id)):
			break
	main.camera.snap_to(walker())
	await wait_physics_frames(30)
	var view: Rect2 = main.camera.view_rect()
	var seen := 0
	for id in main.world.order:
		if (main.world.layouts[id] as DistrictLayout).bounds.intersects(view):
			seen += 1
			assert_true(main.world.is_ready(id), "%s is on a 32:9 screen and built" % id)
	assert_gte(seen, 4)
	assert_lte(main.world.loaded.size(), DistrictStreamer.MAX_LOADED, "within the cap")


func test_the_mouse_aims_across_the_whole_width() -> void:
	await _shape(3840, 1080)
	var vis := get_viewport().get_visible_rect().size
	var cam: CityCamera = main.camera
	var far_right := Vector2(vis.x - 10.0, vis.y * 0.5)
	var world_pt: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * far_right
	assert_gt(world_pt.x, cam.get_screen_center_position().x + cam.view_rect().size.x * 0.45, "the screen's right edge is the world's")
