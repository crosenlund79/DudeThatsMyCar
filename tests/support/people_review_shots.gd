extends SceneTree
## Character art review: the people in ten real scenes of Chicago, the same camera, hour and
## weather for every run (needs a display, e.g. xvfb-run):
##     godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s tests/support/people_review_shots.gd -- --shots=<folder> [--painted]
## 01 Mercer beside his sedan; 02 passers-by walking together; 03 Mercer aiming his revolver;
## 04 a patrolman by the squad car; 05 under a street lamp; 06 rain on the pavement; 07 heavy noir
## in the alley, late; 08 noon; 09 the Copper Owl; 10 the Hotel Bohemia's lobby and stairs.
## Every shot is centred where the camera would be in play, the HUD hidden. --painted draws
## everybody with the old painted sprites (the comparison the developer tools keep); --angle=10 / 15 / 20
## draws the people from their sheets baked at that tilt, where they have them.

var main: Node2D
var dir := ""
var marker: Node2D
var extras: Array[Walker] = []
## [walker, facing, walked px (< 0 standing), aiming] for everyone posed in the scene.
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


func _look_setup() -> void:
	# LOOK_SETUP (the people's look for this run)
	if "--no-depth" in OS.get_cmdline_user_args():
		FigureDepth.enabled = false
	var tilt := int(_arg("--angle=", str(PilotLook.ANGLE)))
	if tilt != PilotLook.angle:
		PilotLook.angle = tilt  # the comparison bakes (where an appearance has them)
		PilotLook.refresh(main)
	if "--painted" in OS.get_cmdline_user_args():
		PilotLook.on_danny = false
		PilotLook.on_everyone = false
		PilotLook.refresh(main)


func _run() -> void:
	dir = _arg("--shots=", "user://people_review")
	DirAccess.make_dir_recursive_absolute(dir)
	var only := _arg("--only=", "")
	for i in 10:
		await process_frame
	_look_setup()
	main.hud.visible = false
	main.street.clear()
	if main.officer != null:
		main.officer.body.visible = false
		main.officer.set_physics_process(false)
		main.officer.body.set_physics_process(false)
		main.officer.body.place(Vector2(-1400, -700), 0.0)
	marker = Node2D.new()
	main.add_child(marker)
	# in the order of the night (the clock only goes forward)
	var scenes := ["01_sedan", "02_walking", "03_aiming", "04_patrolman", "05_lamp", "06_rain", "09_copper_owl",
		"10_bohemia", "11_doorway", "12_behind", "13_tables", "07_noir", "08_noon"]
	for scene in scenes:
		if only != "" and not scene.contains(only):
			continue
		main.game.noir.enabled = true
		main.game.noir.intensity = 1.0
		match scene:
			"01_sedan": await _sedan()
			"02_walking": await _walking()
			"03_aiming": await _aiming()
			"04_patrolman": await _patrolman()
			"05_lamp": await _lamp("clear")
			"06_rain": await _lamp("rain")
			"07_noir": await _noir()
			"08_noon": await _noon()
			"09_copper_owl": await _copper_owl()
			"10_bohemia": await _bohemia()
			"11_doorway": await _doorway()
			"12_behind": await _behind()
			"13_tables": await _tables()
		await _shoot(scene)
	quit()


# ------------------------------------------------------------------ the scenes

func _extra(look: String, at: Vector2, facing: float, walked := -1.0, aiming := false) -> Walker:
	var w := Walker.create(main.game.resolver, look)
	w.name = "Extra%d" % extras.size()
	w.rng.seed = extras.size() * 7 + 3  # the same appearances every run
	main.add_child(w)
	w.place(at, facing)
	w.set_physics_process(false)
	extras.append(w)
	posed.append([w, facing, walked, aiming])
	return w


func _clear() -> void:
	for w in extras:
		w.queue_free()
	extras.clear()
	posed.clear()


func _danny(at: Vector2, facing: float, walked := -1.0, aiming := false, district := "riverside") -> void:
	main.game.dev.go_to_point(at, district, facing)
	main.walker.place(at, facing)
	main.walker.set_physics_process(false)
	posed.append([main.walker, facing, walked, aiming])
	marker.global_position = at


func _sedan() -> void:
	_clear()
	await _when("clear", 270.0)
	var car: Car = main.fleet.my_car()
	car.place(Transform2D(0.0, Vector2(2230, 694)))
	_danny(Vector2(2226, 664), PI * 0.5)
	_extra("characters/patron_man", Vector2(2290, 668), PI)
	_extra("characters/lady", Vector2(2262, 740), PI)
	await _settle()


func _walking() -> void:
	_clear()
	await _when("clear", 275.0)
	_danny(Vector2(2480, 734), PI, 30.0)
	_extra("characters/worker", Vector2(2410, 728), 0.0, 70.0)
	_extra("characters/patron_woman", Vector2(2392, 742), 0.0, 20.0)
	_extra("characters/patron_man", Vector2(2540, 728), PI, 50.0)
	_extra("characters/lady", Vector2(2566, 742), PI, 0.0)
	_extra("characters/clerk", Vector2(2340, 734), 0.0, 40.0)
	await _settle()


func _aiming() -> void:
	_clear()
	await _when("clear", 280.0)
	_danny(Vector2(2140, 640), -0.35, -1.0, true)
	_extra("characters/rival", Vector2(2260, 596), PI - 0.35, -1.0, true)
	await _settle()


func _patrolman() -> void:
	_clear()
	await _when("clear", 285.0)
	_danny(Vector2(1900, 1120), PI)
	_extra("characters/police", Vector2(1850, 1032), PI * 0.5)
	_extra("characters/police", Vector2(1790, 1100), 0.0, 40.0)
	await _settle()


func _lamp(weather: String) -> void:
	_clear()
	await _when(weather, 290.0)
	_danny(Vector2(1450, 462), 0.0, 30.0)
	_extra("characters/worker", Vector2(1392, 452), PI, 70.0)
	_extra("characters/lady", Vector2(1500, 468), 0.0, 10.0)
	_extra("characters/police", Vector2(1566, 454), PI)
	await _settle()


func _noir() -> void:
	_clear()
	await _when("clear", 450.0)  # three in the morning
	_danny(Vector2(1900, 1120), PI * 0.75, 20.0)
	_extra("characters/rival", Vector2(1820, 1110), 0.2)
	_extra("characters/patron_woman", Vector2(1960, 1080), PI)
	await _settle()


func _noon() -> void:
	_clear()
	await _when("clear", 990.0)
	_danny(Vector2(1450, 462), 0.0, 30.0)
	_extra("characters/worker", Vector2(1392, 452), PI, 70.0)
	_extra("characters/lady", Vector2(1500, 468), 0.0, 10.0)
	_extra("characters/police", Vector2(1566, 454), PI)
	_extra("characters/patron_man", Vector2(1520, 500), PI * 0.5, 40.0)
	await _settle()


func _copper_owl() -> void:
	_clear()
	await _when("clear", 300.0)
	_danny(Vector2(2255, 254), -PI * 0.5)
	await _settle()


func _bohemia() -> void:
	_clear()
	await _when("clear", 305.0)
	var pid := ""
	for id in main.game.locations.ids():
		if String(id).contains("/room/") and String(id).contains("bohemia"):
			pid = id
			break
	main.game.dev.go_to(pid)
	await _settle()
	var base: Vector2 = main.game.underworld_life._plan.room.position
	_danny(base + Vector2(50, 118), PI, -1.0, false, CityLocations.district_of(pid))
	await _settle()


## Danny at the Copper Owl's street door, a patron beside him: in front of the building's front.
func _doorway() -> void:
	_clear()
	await _when("clear", 308.0)
	var plan: InteriorPlan = main.interiors.plan_named("copper_owl")
	var at := plan.outside_door(0, 12.0)
	var away := (at - plan.door_centre(0)).normalized()
	_danny(at, away.angle() + PI)
	_extra("characters/patron_man", at + away.orthogonal() * 34.0 + away * 4.0, away.angle() + PI * 0.7)
	await _settle()


## People standing just behind street things: a mailbox, a hydrant, a newsstand, a trash can.
func _behind() -> void:
	_clear()
	await _when("clear", 310.0)
	var props: Array = []
	for p in main.layout.props:
		if String(p.kind).get_file() in ["mailbox", "hydrant", "newsstand", "trash_can", "barrel", "crates"]:
			props.append(p)
	var first: Vector2 = props[0].pos
	props.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a.pos as Vector2).distance_to(first) < (b.pos as Vector2).distance_to(first))
	_danny(first + Vector2(0, -12), PI * 0.5)
	var looks := ["characters/worker", "characters/lady", "characters/patron_man"]
	for i in range(1, mini(4, props.size())):
		if (props[i].pos as Vector2).distance_to(first) < 400.0:
			_extra(looks[i - 1], (props[i].pos as Vector2) + Vector2(0, -12), PI * 0.5)
	await _settle()


## In the Copper Owl: people standing just behind its tables and at the bar's far side.
func _tables() -> void:
	_clear()
	await _when("clear", 312.0)
	var plan: InteriorPlan = main.interiors.plan_named("copper_owl")
	var looks := ["characters/patron_man", "characters/patron_woman", "characters/worker", "characters/lady"]
	var n := 0
	var first := Vector2.ZERO
	for f in plan.furniture:
		if String(f.kind).get_file() != "table_club" or n >= 4:
			continue
		var size := AssetCatalog.display_size(f.kind)
		var at: Vector2 = (f.pos as Vector2) + Vector2(10.0 * (n % 2 * 2 - 1), -size.y * 0.25)
		_extra(looks[n], at, PI * 0.5)
		if n == 0:
			first = f.pos
		n += 1
	_danny(first + Vector2(0, 30), -PI * 0.5)
	await _settle()


# ------------------------------------------------------------------ helpers

func _pose(w: Walker, facing: float, walked: float, aiming: bool) -> void:
	w.model.facing = facing
	if w.pilot != null:
		w.pilot.show(w.sprite, facing, walked, aiming)
		w.pilot.depth(w)
		if w.pistol != null:
			w.pistol.visible = false
		return
	w.sprite.frame = 1 + int(walked / Walker.STRIDE) % 4 if walked >= 0.0 else 0
	w.sprite.rotation = facing
	if aiming and w.gun != null:
		w.gun.draw()
		w._pose()
	elif w.pistol != null:
		w.pistol.visible = false


func _settle() -> void:
	for i in 6:
		await process_frame


## The weather and the hour (minutes after dusk, 19:30) for a scene, set the same every run.
func _when(weather: String, after_dusk: float) -> void:
	main.weather.force(weather)
	var target := 1170.0 + after_dusk
	if target > main.clock.minute:
		main.night.pass_minutes(target - main.clock.minute)
	main.clock.awake = 0.0
	for i in 20:
		await process_frame
	main.weather.force(weather)


func _shoot(name: String) -> void:
	for p in posed:
		_pose(p[0], p[1], p[2], p[3])
	main.camera.snap_to(marker)
	main.clock.awake = 0.0
	for i in 8:
		await process_frame
	for p in posed:
		_pose(p[0], p[1], p[2], p[3])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(name + ".png"))
	print("shot ", name, " ", main.clock.text())
