extends SceneTree
## Final angle & menu responsiveness: what the game menu, the Journal and the developer tools cost.
##   godot --headless --path . -s tests/support/menu_probe.gd [-- --dev=0|1 --repeat=5]
## Danny stands on a pavement in the ward; the menu is opened and closed, the Journal opened,
## its sections and cases switched and its sheet scrolled, the developer tools' page opened and
## every category stepped through, and the menu left idle on each page. For each action: the
## time the call itself takes, the next frame's process time, and the objects and nodes it leaves
## behind. The median of --repeat runs is printed (headless: the game's own work, no drawing).
## "frame ms" of an idle row is Performance.TIME_PROCESS averaged (unreliable headless); its
## "call ms" is the wall time a frame (capped by the frame pacing) - and "objects" what idling made.

var main: Node2D
var dev := true
var repeat := 5
var _rows := {}  # action -> [[call_us, frame_us, objects, nodes], ...]
var _order: Array[String] = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dev="):
			dev = a.trim_prefix("--dev=") == "1"
		elif a.begins_with("--repeat="):
			repeat = int(a.trim_prefix("--repeat="))
	NightClock.never_sleepy = true
	main = load("res://src/main/main.tscn").instantiate()
	main.save_path = ""
	main.settings_path = ""
	main.opening_enabled = false
	main.callouts_enabled = false
	main.command_source = func(_c): return PlayerCommand.new()
	root.add_child(main)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## Times `what` (a Callable) and the frame after it.
func _time(action: String, what: Callable) -> void:
	await _frames(2)
	var objs := Performance.get_monitor(Performance.OBJECT_COUNT)
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var t0 := Time.get_ticks_usec()
	what.call()
	var call_us := Time.get_ticks_usec() - t0
	var f0 := Time.get_ticks_usec()
	await process_frame
	var frame_us := Time.get_ticks_usec() - f0
	await _frames(1)
	var row := [call_us, frame_us, Performance.get_monitor(Performance.OBJECT_COUNT) - objs,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT) - nodes]
	if not _rows.has(action):
		_rows[action] = []
		_order.append(action)
	_rows[action].append(row)


## The menu left alone for 60 frames: the average frame and what is made meanwhile.
func _idle(action: String) -> void:
	await _frames(3)
	var objs := Performance.get_monitor(Performance.OBJECT_COUNT)
	var t0 := Time.get_ticks_usec()
	var proc := 0.0
	for i in 60:
		await process_frame
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
	var row := [int((Time.get_ticks_usec() - t0) / 60.0), int(proc / 60.0 * 1e6),
		Performance.get_monitor(Performance.OBJECT_COUNT) - objs, 0]
	if not _rows.has(action):
		_rows[action] = []
		_order.append(action)
	_rows[action].append(row)


## Real time passing (the menu as it is) - a player reading the page, or playing between two openings.
func _play(msec: int) -> void:
	var until := Time.get_ticks_msec() + msec
	while Time.get_ticks_msec() < until:
		await process_frame


func _key(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	var what: String = main.hud.game_menu.handle_key(ev)
	if what != "" and what != "sound":
		main.modals.menu_action(what)


func _run() -> void:
	await _frames(30)
	main.game.prefs.set_pref("dev_tools", dev)
	var menu: GameMenu = main.hud.game_menu
	var nb: int = GameMenu.ENTRIES.map(func(e): return e[0]).find("notebook")
	var ch: int = GameMenu.ENTRIES.map(func(e): return e[0]).find("cheats")
	for r in repeat:
		await _idle("street, menu shut (reference)")
		await _time("open the menu", func(): main.modals.open_menu(true))
		await _idle("menu idle on its list")
		await _time("close the menu", func(): main.modals.open_menu(false))
		await _time("open the menu again", func(): main.modals.open_menu(true))
		await _time("close it again", func(): main.modals.open_menu(false))
		await _play(2000)
		await _time("open the menu after 2 s of play", func(): main.modals.open_menu(true))
		await _time("open the Journal", func(): menu.choose(nb))
		await _idle("Journal idle")
		await _time("Journal: next section (Tab)", func(): _key(CityInput.SWITCH))
		await _time("Journal: next section (Tab) 2", func(): _key(CityInput.SWITCH))
		await _time("Journal: next case (Right)", func(): _key(&"ui_right"))
		await _time("Journal: scroll down", func(): _key(&"ui_down"))
		await _time("Journal: scroll up", func(): _key(&"ui_up"))
		await _time("Journal: back to the list (Esc)", func(): _key(CityInput.MENU))
		await _time("open the developer tools' page", func(): menu.choose(ch))
		await _idle("developer tools idle")
		for c in 6:
			await _time("dev tools: next category (Right)", func(): _key(&"ui_right"))
		await _time("dev tools: next tool (Down)", func(): _key(&"ui_down"))
		if dev:
			await _play(2000)
			await _time("dev tools: a quick tool (money +$10)", func(): main.modals.menu_action("dev:money_plus_10"))
		await _time("close the menu from the dev page", func(): main.modals.open_menu(false))
	print("\nmenu probe  dev tools %s  (median of %d)" % ["ON" if dev else "off", repeat])
	print("%-42s %10s %10s %8s %6s" % ["action", "call ms", "frame ms", "objects", "nodes"])
	for a in _order:
		var rows: Array = _rows[a]
		var med := func(i: int) -> float:
			var v := rows.map(func(x): return float(x[i]))
			v.sort()
			return v[v.size() / 2]
		print("%-42s %10.2f %10.2f %8d %6d" % [a, med.call(0) / 1000.0, med.call(1) / 1000.0, int(med.call(2)), int(med.call(3))])
	quit()
