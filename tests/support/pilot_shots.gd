extends SceneTree
## Character pilot screenshots (needs a display, e.g. xvfb-run):
##     godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s tests/support/pilot_shots.gd -- --shots=<folder>
## The cast lined up on Marlowe Avenue's south pavement, across from the Copper Owl, a car at the kerb:
## painted / 3D flat / 3D 100 / 115 / 130 % for Mercer, a working man, a patrolman and a woman -
## by night (clear, rain, fog), by day, in four poses; then the street itself with Danny and
## everybody painted and in the 3D look at each size.
var main: Node2D
var dir := ""
var marker: Node2D  # what the camera looks at
## Danny's spot in the road; the line-up stands on the pavement north of him.
const AT := Vector2(2350, 600)
const KERB_Y := 738.0


func _initialize() -> void:
	main = load("res://src/main/main.tscn").instantiate()
	main.save_path = ""
	main.settings_path = ""
	main.opening_enabled = false
	main.command_source = func(_c): return PlayerCommand.new()
	root.add_child(main)
	_run.call_deferred()


func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback


func _run() -> void:
	dir = _arg("--shots=", "user://pilot_shots")
	DirAccess.make_dir_recursive_absolute(dir)
	var only := _arg("--only=", "")
	for i in 10:
		await process_frame
	main.game.noir.enabled = _arg("--noir=", "1") == "1"
	main.hud.visible = false
	var tools: DevTools = main.game.dev
	marker = Node2D.new()
	main.add_child(marker)
	# the cast on the pavement, a car at the kerb beside them
	var lineup := tools.pilot_lineup_at(Vector2(AT.x - PilotLineup.GROUP * 2.0 + PilotLineup.DX * 0.5 - 20.0, KERB_Y))
	var car: Car = main.fleet.cars[0]
	car.place(Transform2D(0.0, Vector2(AT.x - 236.0, KERB_Y - 112.0)))
	main.walker.place(AT + Vector2(-330, 120), -PI * 0.5)
	await _time(270.0)  # midnight
	var shots := [
		# name, weather, minute past 7:30 pm, line-up mode, its clock (s)
		["01_lineup_night_front", "clear", 270.0, "front", 0.0],
		["02_lineup_night_walk_east", "clear", 270.0, "walk", 0.55],
		["03_lineup_night_walk_south", "clear", 270.0, "walk", 2.1],
		["04_lineup_night_aim", "clear", 270.0, "aim", 0.0],
		["05_lineup_night_turned_north", "clear", 270.0, "turn", 3.0],
		["06_lineup_rain", "rain", 270.0, "front", 0.0],
		["07_lineup_fog", "fog", 270.0, "walk", 0.55],
		["08_lineup_rain_fog", "rain_fog", 270.0, "aim", 1.2],
		["08b_lineup_night_noir_off", "clear", 275.0, "aim", 0.0, false],
		["street_night", "clear", 280.0],
		["09_lineup_day_noon", "clear", 990.0, "front", 0.0],
		["10_lineup_day_walk", "clear", 990.0, "walk", 2.1],
		["street_day", "clear", 1000.0],
	]
	var n := 11
	for s in shots:
		var street := String(s[0]).begins_with("street")
		if only != "" and not String(s[0]).contains(only):
			continue
		main.weather.force(s[1])
		await _time(s[2])
		if street:
			lineup.visible = false
			for look in [["painted", false, 1.0], ["3d_100", true, 1.0], ["3d_115", true, 1.15], ["3d_130", true, 1.3]]:
				PilotLook.on_danny = look[1]
				PilotLook.on_everyone = look[1]
				PilotLook.size = look[2]
				PilotLook.refresh(main, main.walker)
				_stage_street()
				await _shoot("%02d_%s_%s" % [n, s[0], look[0]], AT + Vector2(0, -20))
				n += 1
			PilotLook.on_danny = false
			PilotLook.on_everyone = false
			PilotLook.refresh(main, main.walker)
			main.walker.place(AT + Vector2(-330, 120), -PI * 0.5)
			lineup.visible = true
			continue
		lineup.mode = s[3]
		lineup.t = s[4]
		lineup.paused = true
		var noir: bool = main.game.noir.enabled
		if s.size() > 5:
			main.game.noir.enabled = s[5]
		await _shoot(s[0], Vector2(AT.x - 16.0, KERB_Y - 70.0))
		main.game.noir.enabled = noir
	quit()


## The street scene: Danny on the kerb aiming down the road, the beat cop coming over, people about.
func _stage_street() -> void:
	main.walker.place(AT + Vector2(-40, -70), 0.3)
	if main.walker.gun != null:
		main.walker.gun.draw()
	main.walker.aim_point = main.walker.global_position + Vector2.from_angle(0.3) * 200.0
	var cop: PoliceOfficer = main.officer
	if cop != null:
		cop.body.place(AT + Vector2(150, -78), PI)
	var s: StreetLife = main.street
	var people := s.everyone()
	var spots := [Vector2(-300, -84), Vector2(-250, -90), Vector2(260, 118), Vector2(330, 112), Vector2(-120, 120), Vector2(40, 116)]
	for i in mini(people.size(), spots.size()):
		var p = people[i]
		if p.body != null:
			p.body.place(AT + spots[i], [0.0, PI, PI, 0.0, PI * 0.5, -PI * 0.5][i])


func _time(after_dusk: float) -> void:
	var target := 1170.0 + after_dusk
	if target > main.clock.minute:
		main.night.pass_minutes(target - main.clock.minute)
	main.clock.awake = 0.0
	for i in 20:
		await process_frame


func _shoot(name: String, centre: Vector2) -> void:
	marker.global_position = centre
	main.camera.snap_to(marker)
	main.clock.awake = 0.0
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join(name + ".png"))
	print("shot ", name, " ", main.clock.text())
