extends SceneTree
## Streets Alive screenshots (needs a display):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/support/streets_shots.gd -- <dir> [kinds]
## Finds each kind of street scene in the districts at an hour it is out, puts Danny a
## little off it and takes a picture; then a few busy streets by the hour.

var main: Node2D
const KINDS := {"newsboy": 10.0, "food_cart": 13.0, "stall": 11.0, "musician": 15.0, "preacher": 12.0, "children": 16.0,
	"asker": 18.0, "pester": 22.5, "spill": 9.0, "argument": 18.0, "movers": 10.0, "sleeper": 1.0, "meeting": 23.0,
	"watcher": 23.0, "dice": 22.0, "pigeons": 10.0, "rats": 23.5}


func _initialize() -> void:
	NightClock.never_sleepy = true  # (no heavy eyes over the pictures)
	main = load("res://src/main/main.tscn").instantiate()
	main.save_path = ""
	main.settings_path = ""
	main.opening_enabled = false
	main.callouts_enabled = false
	main.command_source = func(_c): return PlayerCommand.new()
	root.add_child(main)
	_run.call_deferred()


func _at_hour(h: float) -> float:
	var m := h * 60.0
	return m + 1440.0 if m < 1170.0 else m


func _street(id: String) -> StreetLife:
	for s in main.districts.streets():
		if s.layout.id == id:
			return s
	return null


func _settle(id: String, at: Vector2, hour: float) -> StreetLife:
	main.weather.force("clear")
	main.clock.set_time(_at_hour(hour))
	main.dev.go_to_point(at, id)
	for i in 4:
		await process_frame
	var s := _street(id)
	if s != null:
		s.crowd._last_centre = Vector2.INF
		s.scenes._last_centre = Vector2.INF
		s.recount_locals(true)
		s.recount()
	for i in 90:
		await process_frame
	return s


func _shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(name + ".png"))
	print("shot ", name)


func _run() -> void:
	for i in 30:
		await process_frame
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if args.size() > 0 else "user://streets"
	var only := args[1].split(",") if args.size() > 1 else PackedStringArray()
	DirAccess.make_dir_recursive_absolute(dir)
	var ids := ["riverside", "halloran", "market", "terrace", "yards"]
	for kind in KINDS:
		if not only.is_empty() and not kind in only:
			continue
		var hour: float = KINDS[kind]
		var done := false
		for id in ids:
			if done:
				break
			var l: DistrictLayout = main.world.layouts[id]
			var s := await _settle(id, StreetLife.point_along(l.walk_routes[0], 0.5), hour)
			if s == null:
				continue
			for sc in s.scenes.scenes:
				if sc.kind != kind:
					continue
				var off := -(sc.inward as Vector2) * 30.0 + (sc.along as Vector2) * 70.0 if sc.inward != Vector2.ZERO else (sc.along as Vector2) * 70.0
				await _settle(id, sc.pos + off, hour)
				await _shot(dir, "%s_%s" % [kind, id])
				done = true
				break
	if only.is_empty():
		for spec in [["riverside", 21.5], ["market", 11.0], ["halloran", 17.5], ["yards", 7.0], ["terrace", 22.5], ["riverside", 3.5]]:
			var l: DistrictLayout = main.world.layouts[spec[0]]
			await _settle(spec[0], StreetLife.point_along(l.walk_routes[0], 0.5), spec[1])
			await _shot(dir, "street_%s_%02d" % [spec[0], int(spec[1])])
	quit()
