class_name Modals
extends RefCounted
## M014 (from main): what is over the street and has the keys - a fistfight's
## dial (M007), a table (M010-M013), a film (M005, M010, M012), the city map
## (M006, M008), the status screen (M006), a talk, the game menu (M012) - and
## the keys routed to it in one fixed order: the first of these that is up
## takes the key and nothing under it sees it. Opening and closing the map,
## the status screen and the menu pause the world under them and give it back
## (with the click that closed them never firing the gun).

var game: Game
## M012: the game menu is open (the world waits under it).
var paused := false
## M006: the city map, or the status screen, is open (the world is paused under it).
var map_open := false
var status_open := false
## The sound level chosen on the menu's Sound page (index into AudioSettings.BUSES).
var sound_row := 0
## M020: a panel over the game menu (the save slots, the Options, a question) - it has every key
## and click until it closes; on its own layer over the HUD, at the interface scale.
var overlay: Control = null
var _layer: CanvasLayer = null
var _ui: Control = null


func _init(p_game: Game) -> void:
	game = p_game


## What has the keys now, in the order they are routed: "fight", "table",
## "film", "map", "status", "talk", "menu", or "" (Danny in the street).
func top() -> String:
	if game.fights.fighting:
		return "fight"
	if game.back_rooms.at_a_table():
		return "table"
	if game.films.playing() and not (game.films.kind == "bird" and game.dialogue.talking != ""):
		return "film"
	if map_open:
		return "map"
	if status_open:
		return "status"
	if game.dialogue.talking != "":
		return "talk"
	if paused:
		return "menu"
	return ""


## The keyboard-only test mode: how fast the arrows move the city map (screen px a second).
const MAP_PAN_SPEED := 650.0


## A key, a click or a wheel turn not taken by a control on screen.
func route(event: InputEvent) -> void:
	if overlay_open():
		return  # M020: the panel over the menu has the keys
	var hud := game.hud
	var dialogue := game.dialogue
	if game.fights.fighting:
		# only Space, for the dial; no walking, shooting, maps or menus mid-fight
		if event.is_action_pressed(CityInput.HANDBRAKE):
			game.fights.press()
		return
	if game.back_rooms.handle_key(event):
		return  # M010, M011: at a table only the table's keys
	if game.films.skip_input(event):
		return  # a film: E, Esc, Space or a click skips it (M012: the Bird's to her question)
	if map_open and event.is_action_pressed(CityInput.RECENTRE):
		hud.city_map.recentre()
		return
	if map_open and not hud.city_map.fares.is_empty():  # M016: the cab's "where to?"
		if event.is_action_pressed("ui_up") or event.is_action_pressed(CityInput.UP) or event.is_action_pressed("ui_left") \
				or event.is_action_pressed(CityInput.LEFT):
			hud.city_map.step_fare(-1)
			return
		if event.is_action_pressed("ui_down") or event.is_action_pressed(CityInput.DOWN) or event.is_action_pressed("ui_right") \
				or event.is_action_pressed(CityInput.RIGHT):
			hud.city_map.step_fare(1)
			return
		if event.is_action_pressed("ui_accept") or event.is_action_pressed(CityInput.INTERACT):
			hud.city_map.take_fare()
			return
	if map_open and CityInput.keyboard_only and event is InputEventKey and event.pressed:  # the test mode: = / - zoom
		var k := (event as InputEventKey).physical_keycode
		if k in [KEY_EQUAL, KEY_KP_ADD, KEY_PAGEUP, KEY_MINUS, KEY_KP_SUBTRACT, KEY_PAGEDOWN]:
			var zoom_in := k in [KEY_EQUAL, KEY_KP_ADD, KEY_PAGEUP]
			hud.city_map.zoom_at(hud.city_map.map_rect.get_center(), 1.0 / CityMap.ZOOM_STEP if zoom_in else CityMap.ZOOM_STEP)
			return
	if map_open and (event.is_action_pressed(CityInput.MAP) or event.is_action_pressed(CityInput.MENU)):
		show_map(false)
		return
	if status_open and (event.is_action_pressed(CityInput.STATUS) or event.is_action_pressed(CityInput.MENU)):
		show_status(false)
		return
	if map_open or status_open:
		return  # nothing else while one is open
	if event.is_action_pressed(CityInput.MAP) and not paused and dialogue.talking == "":
		show_map(true)
		return
	if event.is_action_pressed(CityInput.STATUS) and not paused and dialogue.talking == "":
		show_status(true)
		return
	if event.is_action_pressed(CityInput.MENU) and dialogue.talking != "":
		dialogue.end()
	elif paused:
		var what := hud.game_menu.handle_key(event)  # M012: the game menu has the keys
		if what == "sound":
			sound_input(event)
		else:
			menu_action(what)
	elif event.is_action_pressed(CityInput.MENU):
		open_menu(true)
	elif event.is_action_pressed(CityInput.HELP):
		hud.toggle_help()


## M012: the game menu open (Esc) or shut: the world waits under it - the
## clock, the cards, the coppers, every timer - and nothing it does reaches
## the street (the click that closes it never fires the gun).
func open_menu(on: bool) -> void:
	var hud := game.hud
	var save_path := String(game.root.get("save_path"))
	paused = on
	game.root.get_tree().paused = on
	if on:
		hud.game_menu.notebook = Notebook.entries(game.rackets, game.clock.minute)
		game.casework.refresh()  # M015: the case sheets as they stand
		hud.game_menu.cases = game.casework.sheets
		hud.game_menu.markers_on = game.casework.shown()
		hud.game_menu.tracked = game.casework.tracked  # M016
		hud.game_menu.guidance = game.route_guide.mode()
		hud.game_menu.standing = game.street_talk.standing_rows() + game.rackets.underworld.journal_rows(game.rackets.night)  # M016; M019: arrangements, secrets
		hud.game_menu.on_standing = false
		hud.game_menu.can_load = _can_load()
		hud.game_menu.slotted = _slots() != null
		hud.game_menu.can_menu = game.root.get("front_end") != null
		hud.game_menu.dev_on = bool(game.prefs.get_pref("dev_tools"))  # M015
		if game.audio_debug != null:
			game.audio_debug.mark_stale()  # (looked up again, a slice a frame, when a Hear: page is shown)
		hud.game_menu.dev_categories = game.dev.menu_list(false) if hud.game_menu.dev_on else []
	hud.set_paused(on)
	hud.show_sound(game.settings, sound_row)
	game.mouse(on)
	if not on:
		game.player.fire_lock = true


## M012: what the game menu asked for ("resume", "save", "load", "quit"; "" nothing).
func menu_action(what: String) -> void:
	var root := game.root
	var save_path := String(root.get("save_path"))
	var hud := game.hud
	if _slots() != null and what in ["save", "load", "options", "main_menu", "quit"]:
		_slotted_action(what)
		return
	match what:
		"resume":
			open_menu(false)
		"options":
			open_options()
		"save":
			game.save()
			var here_l := game.world.layout_at(game.player.body().global_position)
			var interiors := game.interiors
			var at: String = interiors.current.name if interiors.current != null else (here_l.name if here_l != null else game.layout.name)
			hud.game_menu.say("Saved - Night %d, %s, %s." % [game.rackets.night, game.clock.text(), at] if save_path != ""
				else "Nothing written: this game is not being saved.")
			hud.game_menu.can_load = save_path != "" and FileAccess.file_exists(save_path)
		"load":
			if save_path == "" or not FileAccess.file_exists(save_path):
				return
			root.emit_signal("reload_requested")
			var tree := root.get_tree()
			if tree.current_scene == root:
				tree.paused = false
				tree.reload_current_scene()
		"quit":
			game.save()
			root.get_tree().quit()
		"markers":  # M015: work marked in the street, on or off (a preference)
			game.casework.set_shown(not game.casework.shown())
			hud.game_menu.markers_on = game.casework.shown()
			hud.game_menu.say("Work is marked in the street." if hud.game_menu.markers_on else "No marks in the street - the notebook and the map still have them.")
		"guidance":  # M016: the route guidance - dots, the mark only, or off (a preference)
			hud.game_menu.guidance = game.route_guide.cycle_mode()
			hud.game_menu.say("Route guidance: %s." % RouteGuide.MODE_NAMES[hud.game_menu.guidance] + (
				" The Journal and the map still keep the job." if hud.game_menu.guidance == "off" else ""))
		"dev_on":  # M015: the developer tools switched on (a preference)
			game.prefs.set_pref("dev_tools", true)
			hud.game_menu.dev_on = true
			hud.game_menu.dev_categories = game.dev.menu_list(false)
			hud.game_menu.say("Developer tools switched on - for testing.")
		_:
			if what.begins_with("track:"):  # M016: follow a job from the Journal, or stop
				var id := what.substr(6)
				print("[journal] follow '%s'" % id)  # Streets Alive: a breadcrumb in the log
				var title := ""
				for c in game.casework.sheets:
					if c.id == id:
						title = String(c.title)
				if game.casework.track(id):
					hud.game_menu.tracked = game.casework.tracked
					if id != "" and game.zone_audio != null:
						game.zone_audio.cue("journal_follow")
					hud.game_menu.say(("Following: %s." % title) if id != "" else "Not following any job.")
				return
			if what.begins_with("dev:"):  # M015: a developer tool
				var id := what.substr(4)
				var slow := game.dev.staged(id)
				if not slow.is_empty():  # (Final angle & menu: a slow one - a step a frame under the brass bar)
					hud.game_menu.start_work(String(slow.say), slow.step, func(failed: bool) -> void:
						_dev_done((slow.done as Callable).call() if not failed
							else {"text": "That did not finish (%s) - try again." % String(slow.say).trim_suffix("..."), "close": false}))
					return
				_dev_done(game.dev.run(id))


## A developer tool's result: a notice in the street (it closed the menu) or a line in the menu.
func _dev_done(out: Dictionary) -> void:
	var hud := game.hud
	if bool(out.close):
		if String(out.text) != "":
			hud.show_notice(String(out.text))
	else:
		hud.game_menu.dev_categories = game.dev.menu_list(false)
		hud.game_menu.say(String(out.text))


## (Final angle & menu responsiveness) The developer tools' page shows a category: a "Hear:" page
## wants every sound's state, looked up a slice a frame under the brass bar (once per opening of the menu).
func dev_category_shown(name: String) -> void:
	var menu := game.hud.game_menu
	if menu.working or not game.dev.sound_look_up(name):
		return
	var ad := game.audio_debug
	menu.start_work("Looking up the sound files...", func() -> float: return ad.look_up_step(12000), func(failed: bool) -> void:
		menu.dev_categories = game.dev.menu_list(false)
		menu.say("The sound files could not all be looked up - try again." if failed else ""))


# ---------------------------------------------------------------- M020: slots, options, the main menu

func _slots() -> SaveSlots:
	return game.root.get("slots") as SaveSlots


func _can_load() -> bool:
	var sl := _slots()
	if sl != null:
		return range(1, SaveSlots.COUNT + 1).any(func(k: int) -> bool: return sl.latest_path(k) != "")
	var save_path := String(game.root.get("save_path"))
	return save_path != "" and FileAccess.file_exists(save_path)


func overlay_open() -> bool:
	return overlay != null and is_instance_valid(overlay) and overlay.is_inside_tree()


## The layer the panels go on (made the first time), sized to the screen at the interface scale.
func overlay_root() -> Control:
	if _layer == null or not is_instance_valid(_layer):
		_layer = CanvasLayer.new()
		_layer.name = "MenuOverlays"
		_layer.layer = 100
		_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		game.root.add_child(_layer)
		_ui = Control.new()
		_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(_ui)
		game.root.get_viewport().size_changed.connect(_fit_overlays)  # M020R: a window made wider (21:9, 32:9) while a page is open
	_fit_overlays()
	return _ui


func _fit_overlays() -> void:
	if _ui == null or not is_instance_valid(_ui):
		return
	var s := ui_scale()
	_layer.scale = Vector2(s, s)
	_ui.size = game.root.get_viewport().get_visible_rect().size / s


func ui_scale() -> float:
	return float(game.display.get_value("ui_scale")) if game.display != null else 1.0


func _show(c: Control) -> Control:
	overlay = c
	c.tree_exited.connect(func() -> void:
		if overlay == c:
			overlay = null)
	return c


## The Options panel over the game menu.
func open_options() -> void:
	var v := OptionsView.open(overlay_root(), game.settings, game.prefs, game.display)
	_show(v)
	v.applied.connect(func() -> void:
		var fe: Object = game.root.get("front_end")
		if fe != null:
			fe.call("apply_settings")  # (its brightness; it calls apply_settings here in turn)
		else:
			apply_settings())


## The machine's settings pushed to the running game: the interface scale, the screen shake, the noir.
func apply_settings() -> void:
	var s := ui_scale()
	if game.hud != null:
		game.hud.set_ui_scale(s)
	if _layer != null and is_instance_valid(_layer):
		overlay_root()
	if game.shake != null and game.display != null:
		game.shake.intensity = float(game.display.get_value("shake"))
	if game.noir != null and game.prefs != null:
		game.noir.enabled = bool(game.prefs.get_pref("noir"))
		game.noir.intensity = float(game.prefs.get_pref("noir_intensity"))


func _slotted_action(what: String) -> void:
	var hud := game.hud
	var root := game.root
	var sl := _slots()
	var fe: Object = root.get("front_end")
	match what:
		"options":
			open_options()
		"save":
			var v := SaveSlotView.open(overlay_root(), sl, "save", String(root.get("playthrough")), int(root.get("slot")))
			_show(v)
			v.picked.connect(func(k: int, _p: String) -> void:
				var ok: bool = root.call("save_to_slot", k)
				var text := ("Saved in Slot %d - Night %d, %s, %s." % [k, game.rackets.night, game.clock.text(), game.place_name()]) if ok \
					else "The game could not be saved in Slot %d (is the disk full?). Nothing was changed." % k
				v.say(text)
				v.refresh()
				hud.game_menu.say(text)
				hud.game_menu.can_load = _can_load())
		"load":
			if not _can_load():
				return
			var v := SaveSlotView.open(overlay_root(), sl, "load")
			_show(v)
			v.picked.connect(func(k: int, p: String) -> void:
				var box := ConfirmBox.ask(v, "Leave this game and load that one? Where you are now is kept in this game's autosave.",
					"Load", "Stay")
				box.answered.connect(func(yes: bool) -> void:
					if yes and fe != null:
						fe.call("load_from_game", p, k)))
		"main_menu":
			if fe == null:
				return
			var box := ConfirmBox.ask(overlay_root(), "Return to the main menu? Where you are now is kept in this game's autosave.",
				"Main menu", "Stay")
			_show(box)
			box.answered.connect(func(yes: bool) -> void:
				if yes:
					fe.call("return_to_menu"))
		"quit":
			game.save()
			root.get_tree().quit()


## M006: the map of the whole city, on (M) or off (M or Esc). The world waits
## under it: no walking, driving or shooting while it is open.
func show_map(on: bool) -> void:
	var player := game.player
	map_open = on
	if not on and not game.hud.city_map.fares.is_empty():  # M016: shut without a choice: no cab
		game.hud.city_map.offer([])
		if game.travel != null:
			game.travel.cancelled()
	game.root.get_tree().paused = on
	var here := game.world.layout_at(player.body().global_position)
	game.hud.show_map(on, player.body().global_position, here.bounds if here != null else game.layout.bounds)
	if on:
		game.rourke_job.on_map()
		update_map()
	# M008: the mouse drags the city map round while it is open
	game.mouse(on)


## M016: the cab's destination taken on the map: the ride, then the map shut.
func take_cab(dest_id: String) -> void:
	game.hud.city_map.offer([])
	game.travel.ride(dest_id)
	show_map(false)


## M006: how Danny is (C or Esc closes). The world waits meanwhile.
func show_status(on: bool) -> void:
	status_open = on
	game.root.get_tree().paused = on
	game.hud.show_status(on, game.walker.condition)


## The city map's moving parts: Danny (or his car), his own car, the coppers on their feet.
func update_map() -> void:
	var player := game.player
	var look := CityInput.look_axes()  # the keyboard-only test mode: the arrows move the map
	if look != Vector2.ZERO and game.hud.city_map.fares.is_empty():
		game.hud.city_map.pan(-Vector2(look.x, -look.y) * MAP_PAN_SPEED * game.root.get_process_delta_time())
	var mine := game.fleet.my_car()
	var body := player.body()
	var cops := []
	for o in game.police.officers():
		if not o.is_down():
			cops.append(o.body.global_position)
	game.hud.city_map.set_state(body.global_position, game.walker.model.facing if player.on_foot() else player.car.model.heading,
		mine.global_position if mine != null and mine != player.car else Vector2.INF, mine.rotation if mine != null else 0.0, cops)


## On the menu's Sound page: Up / Down choose a sound level, Left / Right change
## it by a tenth (heard at once, kept for next time). True when the key was used.
func sound_input(event: InputEvent) -> bool:
	var settings := game.settings
	var n := AudioSettings.BUSES.size()
	var bus: String = AudioSettings.BUSES[sound_row]
	if event.is_action_pressed("ui_up"):
		sound_row = (sound_row + n - 1) % n
	elif event.is_action_pressed("ui_down"):
		sound_row = (sound_row + 1) % n
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var step := 0.1 if event.is_action_pressed("ui_right") else -0.1
		settings.set_volume(bus, snappedf(settings.volume[bus] + step, 0.1))
		if String(game.root.get("settings_path")) != "":
			settings.save_settings()
	else:
		return false
	game.hud.show_sound(settings, sound_row)
	return true


## M010: while the drowsiness must keep out of the way (talk, the opening or
## the cafe's film, the maps, a fight, a table).
func drowsy_held() -> bool:
	var films := game.films
	return game.dialogue.talking != "" or films.of("opening") != null or map_open or status_open or game.fights.fighting \
		or game.back_rooms.at_a_table() or films.of("cafe") != null


## M012: what Danny is in the middle of, for whoever might call out to him.
func busy() -> Dictionary:
	return {"talking": game.dialogue.talking != "", "busy": game.back_rooms.at_a_table() or not game.player.seat.is_empty(),
		"film": game.films.playing() or game.last_song.scene != "", "fighting": game.fights.fighting,
		"menu": paused or map_open or status_open}
