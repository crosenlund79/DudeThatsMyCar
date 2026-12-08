extends SceneTree
## Good Night Build: where a busy street's frame goes (headless is enough):
##   godot --headless --path . -s tests/support/cost_probe.gd [-- --district=market --hour=11]
## Danny stands on a pavement; for a few seconds every script's _process and _physics_process
## are switched off and called from here instead, timed and added up by script (the main scene's
## own frame - its directors - counts as main.gd). The order of the calls changes a little; the
## measurement is of where the time goes, not of the game's exact behaviour.

var main: Node2D
var _proc_nodes: Array = []
var _phys_nodes: Array = []
var _cost := {}  # script file -> [usec in _process, usec in _physics_process, nodes]
var _frames := 0
var _ticks := 0
var _timing := false
var _driver: Node


class Driver extends Node:
	var probe
	func _process(dt: float) -> void:
		probe._run_process(dt)
	func _physics_process(dt: float) -> void:
		probe._run_physics(dt)


func _initialize() -> void:
	NightClock.never_sleepy = true
	main = load("res://src/main/main.tscn").instantiate()
	main.save_path = ""
	main.settings_path = ""
	main.opening_enabled = false
	main.callouts_enabled = false
	main.command_source = func(_c): return PlayerCommand.new()
	root.add_child(main)
	_driver = Driver.new()
	_driver.probe = self
	_driver.process_priority = -100
	_driver.process_physics_priority = -100
	root.add_child(_driver)
	_run.call_deferred()


func _collect(n: Node) -> void:
	for c in [n] + n.get_children() if n == main else n.get_children():
		if c in _proc_nodes or c in _phys_nodes:
			continue
		if c != _driver and c.get_script() != null:
			if c.is_physics_processing() and c.has_method("_physics_process"):
				c.set_physics_process(false)
				_phys_nodes.append(c)
			if c.is_processing() and c.has_method("_process"):
				c.set_process(false)
				_proc_nodes.append(c)
		if c != n:
			_collect(c)


func _key(n: Object) -> String:
	return (n.get_script() as Script).resource_path.get_file()


func _refresh() -> void:
	_proc_nodes = _proc_nodes.filter(func(n) -> bool: return is_instance_valid(n))
	_phys_nodes = _phys_nodes.filter(func(n) -> bool: return is_instance_valid(n))
	_collect(main)


func _add(key: String, i: int, us: int) -> void:
	if not _cost.has(key):
		_cost[key] = [0, 0]
	_cost[key][i] += us


func _run_process(dt: float) -> void:
	if not _timing:
		return
	_frames += 1
	if _frames % 20 == 1:
		_refresh()
	for n in _proc_nodes:
		if is_instance_valid(n) and n.is_inside_tree():
			var t := Time.get_ticks_usec()
			n._process(dt)
			_add(_key(n), 0, Time.get_ticks_usec() - t)


func _run_physics(dt: float) -> void:
	if not _timing:
		return
	_ticks += 1
	for n in _phys_nodes:
		if is_instance_valid(n) and n.is_inside_tree():
			var t := Time.get_ticks_usec()
			n._physics_process(dt)
			_add(_key(n), 1, Time.get_ticks_usec() - t)


func _run() -> void:
	for i in 30:
		await process_frame
	var district := "market"
	var hour := 11.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--district="):
			district = a.trim_prefix("--district=")
		if a.begins_with("--hour="):
			hour = float(a.trim_prefix("--hour="))
	var l: DistrictLayout = main.world.layouts[district]
	main.dev.go_to_point(StreetLife.point_along(l.walk_routes[0], 0.5), district)
	var m := hour * 60.0
	main.clock.minute = m + 1440.0 if m < 1170.0 else m
	for k in 4:
		for s in main.districts.streets():
			s.recount_locals(true)
			s.recount()
		await process_frame
	for i in 200:
		await process_frame
	_refresh()
	_timing = true
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < 6000000:
		await process_frame
	_timing = false
	var people := 0
	for s in main.districts.streets():
		people += s.everyone().filter(func(p) -> bool: return p.active).size()
	print("cost probe %s %02d:%02d  frames %d  physics ticks %d  people %d" % [district, int(hour), int(fmod(hour, 1.0) * 60.0), _frames, _ticks, people])
	var rows := []
	var total := [0.0, 0.0]
	for k in _cost:
		var p := float(_cost[k][0]) / 1000.0 / _frames
		var q := float(_cost[k][1]) / 1000.0 / maxi(_ticks, 1)
		total[0] += p
		total[1] += q
		rows.append([k, p, q])
	rows.sort_custom(func(a, b) -> bool: return float(a[1]) + float(a[2]) > float(b[1]) + float(b[2]))
	print("  all scripts: _process %.2f ms a frame, _physics_process %.2f ms a tick" % total)
	for r in rows.slice(0, 18):
		print("  %-32s process %6.3f ms   physics %6.3f ms" % r)
	if "PROF" in main:  # (a temporary breakdown of main.gd's own frame, when it is instrumented)
		var prof: Dictionary = main.PROF
		var keys := prof.keys()
		keys.sort_custom(func(a, b) -> bool: return int(prof[a]) > int(prof[b]))
		for k in keys.slice(0, 16):
			print("    main line %d: %.3f ms" % [k, float(prof[k]) / 1000.0 / _frames])
	quit()
