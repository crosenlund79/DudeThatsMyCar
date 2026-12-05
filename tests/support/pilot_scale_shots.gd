extends SceneTree
## Character pilot, scale and coherence: the same scenes, camera, hour and weather in six variants
## (needs a display, e.g. xvfb-run):
##     godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s tests/support/pilot_scale_shots.gd -- --shots=<folder>
## Variants: A 100 % people in the world as it is; B 90 % people; C and D the world 10 % and 15 %
## larger (shown exactly by zooming the camera in and drawing the people smaller by as much:
## DevTools.pilot_world); E 100 % people baked 20 degrees off straight down instead of 30 (a
## diagnostic); P today's painted people. Scenes: beside a car, along a pavement, at a street door,
## at the bar, by the stairs, in a corridor. Every shot is centred on Danny, as in play.
## Writes <scene>_<variant>.png; tools/character_baker/scale_sheets.py makes the comparison sheets.

const VARIANTS := [
	# id, size, world, 20-degree sheets, pilot look
	["A", 1.0, 1.0, false, true],
	["B", 0.9, 1.0, false, true],
	["C", 1.0, 1.1, false, true],
	["D", 1.0, 1.15, false, true],
	["E", 1.0, 1.0, true, true],
	["P", 1.0, 1.0, false, false],
]

var main: Node2D
var dir := ""
var marker: Node2D
var extras: Array[Walker] = []
## [walker, facing, walked px (< 0 standing)] for everyone posed in the scene (Danny first).
var posed: Array = []


func _initialize() -> void:
	main = load("res://src/main/main.tscn").instantiate()
	main.save_path = ""
	main.settings_path = ""
	main.opening_enabled = false
	main.callouts_enabled = false
	main.street_talk_enabled = false
	main.command_source = func(_c): return PlayerCommand.new()
	root.add_child(main)
	_run.call_deferred()


func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback


func _run() -> void:
	dir = _arg("--shots=", "user://pilot_scale")
	DirAccess.make_dir_recursive_absolute(dir)
	var only := _arg("--only=", "")
	for i in 10:
		await process_frame
	main.hud.visible = false
	main.street.clear()
	if main.officer != null:
		main.officer.body.visible = false
		main.officer.set_physics_process(false)
		main.officer.body.set_physics_process(false)
		main.officer.body.place(Vector2(-1400, -700), 0.0)
	marker = Node2D.new()
	main.add_child(marker)
	main.weather.force("clear")
	await _time(270.0)  # midnight
	for scene in ["1_car", "2_pavement", "3_door", "4_bar", "5_stairs", "6_corridor"]:
		if only != "" and not scene.contains(only):
			continue
		match scene:
			"1_car": await _stage_car()
			"2_pavement": await _stage_pavement()
			"3_door": await _stage_door()
			"4_bar": await _stage_bar()
			"5_stairs": await _stage_stairs()
			"6_corridor": await _stage_corridor()
		for v in VARIANTS:
			await _apply(v)
			await _shoot("%s_%s" % [scene, v[0]])
		_apply_now(VARIANTS[0])
	quit()


# ------------------------------------------------------------------ the scenes

func _extra(look: String, at: Vector2, facing: float, walked := -1.0) -> void:
	var w := Walker.create(main.game.resolver, look)
	main.add_child(w)
	w.place(at, facing)
	w.set_physics_process(false)
	extras.append(w)
	posed.append([w, facing, walked])


func _clear() -> void:
	for w in extras:
		w.queue_free()
	extras.clear()
	posed.clear()


func _danny(at: Vector2, facing: float, walked := -1.0, district := "riverside") -> void:
	main.game.dev.go_to_point(at, district, facing)
	main.walker.place(at, facing)
	main.walker.set_physics_process(false)
	posed.append([main.walker, facing, walked])
	marker.global_position = at


## Danny at the driver's door of his sedan, parked at Marlowe Avenue's south kerb; a patrolman,
## a woman and a working man round it.
func _stage_car() -> void:
	_clear()
	var car: Car = main.fleet.my_car()
	car.place(Transform2D(0.0, Vector2(2230, 694)))
	_danny(Vector2(2226, 664), PI * 0.5)
	_extra("characters/police", Vector2(2180, 740), 0.0)
	_extra("characters/lady", Vector2(2262, 738), PI)
	_extra("characters/worker", Vector2(2298, 668), PI)
	await _settle()


## Walking along Marlowe Avenue's north pavement by the lamp, the mailbox and the hydrant at
## Kessler Street.
func _stage_pavement() -> void:
	_clear()
	_danny(Vector2(1450, 462), 0.0, 30.0)
	_extra("characters/worker", Vector2(1392, 452), PI, 70.0)
	_extra("characters/lady", Vector2(1500, 468), 0.0, 10.0)
	_extra("characters/police", Vector2(1566, 454), PI)
	await _settle()


## A step from the vet's street door on Pruitt Street (no awning or marquee over it: the Copper
## Owl's marquee is drawn over its doorstep and the people on it); a woman by the door.
func _stage_door() -> void:
	_clear()
	_danny(Vector2(2189, 1398), -PI * 0.5, 40.0)
	_extra("characters/lady", Vector2(2160, 1381), PI * 0.5)
	_extra("characters/police", Vector2(2244, 1394), PI)
	_extra("characters/worker", Vector2(2118, 1400), 0.0, 60.0)
	await _settle()


## At the Copper Owl's bar, between the stools, Augie behind it; the patrons and Rourke at their tables.
func _stage_bar() -> void:
	_clear()
	_danny(Vector2(2255, 254), -PI * 0.5)
	await _settle()


## The Hotel Bohemia's lobby, Danny at the foot of the stairs.
func _stage_stairs() -> void:
	_clear()
	var pid := ""
	for id in main.game.locations.ids():
		if String(id).contains("/room/") and String(id).contains("bohemia"):
			pid = id
			break
	main.game.dev.go_to(pid)
	await _settle()
	var base: Vector2 = main.game.underworld_life._plan.room.position
	_danny(base + Vector2(50, 118), PI, -1.0, CityLocations.district_of(pid))
	await _settle()


## Upstairs, in the corridor between the rooms.
func _stage_corridor() -> void:
	main.game.underworld_life.stairs(true)
	posed.clear()
	var base: Vector2 = main.game.underworld_life._plan.room.position
	var at := base + Vector2(136, 86)
	main.walker.place(at, 0.0)
	main.walker.set_physics_process(false)
	main.game.interiors.update_player(at)
	posed.append([main.walker, 0.0, 30.0])
	marker.global_position = at
	await _settle()


# ------------------------------------------------------------------ the variants

func _apply_now(v: Array) -> void:
	PilotLook.on_danny = v[4]
	PilotLook.on_everyone = v[4]
	PilotLook.size = v[1]
	PilotLook.low_tilt = v[3]
	PilotLook.tilted = true
	main.game.dev.pilot_world(v[2])  # the camera's zooms, PilotLook.world, every Walker re-dressed
	for p in posed:
		_pose(p[0], p[1], p[2])
	var cam: CityCamera = main.camera
	cam._zoom = cam.foot_zoom
	cam.zoom = Vector2(cam.foot_zoom, cam.foot_zoom)


func _apply(v: Array) -> void:
	_apply_now(v)
	await _settle()


func _pose(w: Walker, facing: float, walked: float) -> void:
	w.model.facing = facing
	if w.pilot != null:
		w.pilot.show(w.sprite, facing, walked, false)
	else:
		w.sprite.frame = 1 + int(walked / Walker.STRIDE) % 4 if walked >= 0.0 else 0
		w.sprite.rotation = facing
	if w.pistol != null:
		w.pistol.visible = false


func _settle() -> void:
	for i in 6:
		await process_frame


func _time(after_dusk: float) -> void:
	var target := 1170.0 + after_dusk
	if target > main.clock.minute:
		main.night.pass_minutes(target - main.clock.minute)
	main.clock.awake = 0.0
	for i in 20:
		await process_frame


func _shoot(name: String) -> void:
	main.camera.snap_to(marker)
	main.clock.awake = 0.0
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(name + ".png"))
	print("shot ", name, " ", main.clock.text())
