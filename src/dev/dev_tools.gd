class_name DevTools
extends RefCounted
## M015: the developer tools - for testing the game, not part of it. Shown in
## the game menu (Developer tools) once switched on there (a preference that
## holds across games). Each tool goes through the game's own systems (the
## night's clock with everything that moves with it, the fleet, the films,
## the jobs' own models) and says what it did; nothing is written to the save
## until the game saves as it always does. A tool that throws something away
## (a job started over, what people remember) is marked and asks first.
##
## A new tool: one entry in the list its category builds below - {id, name,
## "ask" (a warning: asked twice) or "", run: Callable() -> Dictionary
## {text, close (the menu shuts: the tool needs the street)}}.

var game: Game


func _init(p_game: Game) -> void:
	game = p_game


## The categories and their tools, in the menu's order:
## [{name, tools: [{id, name, ask, run}]}].
func catalogue() -> Array:
	return [
		{"name": "Money", "tools": _money()},
		{"name": "Time", "tools": _time()},
		{"name": "Weather", "tools": _weather()},
		{"name": "Look: noir", "tools": _noir()},  # M019
		{"name": "Go to a district", "tools": _districts()},
		{"name": "Go to a place", "tools": _places()},
		{"name": "Go into a room", "tools": _rooms()},
		{"name": "Cars", "tools": _cars()},
		{"name": "Danny", "tools": _danny()},
		{"name": "Character art", "tools": _pilot()},  # the 3D-baked people against the painted ones
		{"name": "Police", "tools": _police()},
		{"name": "Jobs and errands", "tools": _jobs()},
		{"name": "Films", "tools": _films()},
		{"name": "The tables", "tools": _tables()},
		{"name": "People", "tools": _people()},
		# Soundscape Preparation: the Audio Debug (src/dev/audio_debug.gd)
		{"name": "Sound: what is there", "tools": _sound_status()},
		{"name": "Sound: mute a layer", "tools": _sound_layers()},
		{"name": "Sound: hear one layer alone", "tools": _sound_solo()},
		{"name": "Sound: the zones", "tools": _sound_zones()},
		{"name": "Hear: music and voices", "tools": _hear(["music", "voices"])},
		{"name": "Hear: street, weather and places", "tools": _hear(["ambience"])},
		{"name": "Hear: the clubs and the tables", "tools": _hear(["clubs", "tables"])},
		{"name": "Hear: cars, guns and events", "tools": _hear(["cars", "guns", "events"])},
		{"name": "Hear: zone hooks", "tools": _hear(["zone_beds", "zone_oneshots", "cues"])},
		{"name": "Hear: street voices", "tools": _hear(["street_voices"])},
		{"name": "Hear: townsfolk and Augie", "tools": _hear(["town_voices"])},  # M017
		{"name": "Hear: card players' taunts", "tools": _hear(["poker_taunts"])},
		{"name": "Developer tools", "tools": [_tool("dev_off", "Switch the developer tools off", func() -> Dictionary:
			game.prefs.set_pref("dev_tools", false)
			game.hud.game_menu.dev_on = false
			return _said("Developer tools switched off."))]},
	]


## The catalogue as the menu shows it (no code in it): [{name, tools: [{id, name, ask}]}].
## `fresh`: the sounds' words looked up first, all at once (the menu itself passes false: the
## words come a slice a frame under its progress bar when a "Hear:" page is shown - see sound_look_up).
func menu_list(fresh := true) -> Array:
	if fresh and game.audio_debug != null:
		game.audio_debug.status_words()
	var out := []
	for cat in catalogue():
		out.append({"name": cat.name, "tools": (cat.tools as Array).map(func(t: Dictionary) -> Dictionary:
			return {"id": t.id, "name": t.name, "ask": t.ask})})
	return out


## Runs tool `id`. Returns {text, close}.
func run(id: String) -> Dictionary:
	for cat in catalogue():
		for t in cat.tools:
			if t.id == id:
				var out: Dictionary = (t.run as Callable).call()
				out.merge({"text": "", "close": false})
				return out
	return {"text": "No such tool: " + id, "close": false}


## Whether tool `id` asks before it runs ("" = it does not; else the warning).
func asks(id: String) -> String:
	for cat in catalogue():
		for t in cat.tools:
			if t.id == id:
				return String(t.ask)
	return ""


## (Final angle & menu responsiveness) How the menu should run tool `id` when it is slow now:
## {say, step: Callable -> float (how far: 0..1, -1 not measurable, 1 done), done: Callable ->
## {text, close}} - or {} (quick: run it at once). Measured slow: a jump into a district that is
## not built (it is built a slice a frame meanwhile) and the long jumps of the clock (the city
## catches up on the frames after; the first daylight reads the day's recordings).
const SLOW_TIME := ["time_plus_180", "time_to_late", "time_to_morning", "time_to_noon", "time_to_evening", "time_new_night"]

func staged(id: String) -> Dictionary:
	if game.modals == null or not game.modals.paused:
		return {}  # (only under the open menu: with the world running, the streamer has its own plans)
	if id.begins_with("go_"):
		var pid := (id.trim_prefix("go_district_") + "/spawn") if id.begins_with("go_district_") else id.trim_prefix("go_")
		var district := CityLocations.district_of(pid) if game.locations.has(pid) else ""
		if district != "" and game.world.layouts.has(district) and not game.world.is_ready(district):
			var l: DistrictLayout = game.world.layouts[district]
			return {"say": "Preparing %s..." % l.name, "step": func() -> float: return game.world.build_step(district, game.world.step_budget_usec),
				"done": func() -> Dictionary: return run(id)}
	if id in SLOW_TIME:
		var calls := [0]
		var out := [{}]
		return {"say": "Updating the city...", "step": func() -> float:
				calls[0] += 1
				if calls[0] == 1:
					out[0] = run(id)  # (the bar is on the screen already)
				return 1.0 if calls[0] >= 3 else -1.0,  # (and two frames for the city to catch up under it)
			"done": func() -> Dictionary: return out[0]}
	return {}


## Whether the menu should look the sounds up (a slice a frame) before showing category `name`.
func sound_look_up(name: String) -> bool:
	return name.begins_with("Hear:") and game.audio_debug != null and not game.audio_debug.words_ready()


static func _tool(id: String, name: String, run: Callable, ask := "") -> Dictionary:
	return {"id": id, "name": name, "run": run, "ask": ask}


static func _said(text: String, close := false) -> Dictionary:
	return {"text": text, "close": close}


# ------------------------------------------------------------------ money

func _money() -> Array:
	return [
		_tool("money_plus_10", "Add $10", func() -> Dictionary: return _give(1000)),
		_tool("money_plus_100", "Add $100", func() -> Dictionary: return _give(10000)),
		_tool("money_minus_10", "Take $10 away", func() -> Dictionary: return _give(-1000)),
		_tool("money_empty", "Empty his pockets", func() -> Dictionary: return _give(-game.rackets.money),
			"Every cent he carries goes."),
	]


func _give(cents: int) -> Dictionary:
	var r := game.rackets
	r.money = maxi(0, r.money + cents)
	game.show_purse()
	return _said("Money: %s in his pocket." % Rackets.dollars(r.money))


# ------------------------------------------------------------------ time

func _time() -> Array:
	return [
		_tool("time_plus_30", "Half an hour later", func() -> Dictionary: return _later(30.0)),
		_tool("time_plus_60", "An hour later", func() -> Dictionary: return _later(60.0)),
		_tool("time_plus_180", "Three hours later", func() -> Dictionary: return _later(180.0)),
		_tool("time_to_late", "On to half past three", func() -> Dictionary:
			return _later(fposmod(27 * 60 + 30.0 - game.clock.minute, 1440.0))),
		_tool("time_to_morning", "On to eight in the morning (awake)", func() -> Dictionary:
			return _later(game.night.wake_minute("morning") - game.clock.minute)),
		_tool("time_to_noon", "On to noon (awake)", func() -> Dictionary:
			return _later(game.night.wake_minute("noon") - game.clock.minute)),
		_tool("time_to_evening", "On to the evening (awake: the night turns over)", func() -> Dictionary:
			return _later(game.night.wake_minute("evening") - game.clock.minute)),
		_tool("time_new_night", "Sleep: the next night begins", func() -> Dictionary:
			game.modals.open_menu(false)
			game.night.sleep()
			return _said("Night %d." % game.rackets.night, true),
			"He goes to bed: the rest of tonight is skipped."),
	]


func _later(minutes: float) -> Dictionary:
	game.night.pass_minutes(minutes)
	return _said("The time: %s." % game.clock.text())


# ------------------------------------------------------------------ noir (M019)

func _noir() -> Array:
	var out := [_tool("noir_toggle", "Noir on / off (compare with the original)", func() -> Dictionary:
		game.noir.enabled = not game.noir.enabled
		game.prefs.set_pref("noir", game.noir.enabled)
		return _said("Selective-colour noir %s." % ("on" if game.noir.enabled else "off (the original rendering)"), true))]
	for pct in [25, 50, 75, 100]:
		out.append(_tool("noir_%d" % pct, "Noir intensity %d%%" % pct, func() -> Dictionary:
			game.noir.enabled = true
			game.noir.intensity = pct / 100.0
			game.prefs.set_pref("noir", true)
			game.prefs.set_pref("noir_intensity", game.noir.intensity)
			return _said("Noir at %d%%." % pct, true)))
	return out


# ------------------------------------------------------------------ weather

func _weather() -> Array:
	var out := []
	for w in [["clear", "Clear"], ["rain", "Rain"], ["fog", "Fog"], ["rain_fog", "Rain and fog"]]:
		var state: String = w[0]
		out.append(_tool("weather_" + state, String(w[1]) + " all night", func() -> Dictionary:
			game.weather.force(state)
			return _said("The weather: %s, held all night." % String(w[1]).to_lower())))
	out.append(_tool("weather_own", "The night's own weather", func() -> Dictionary:
		game.weather.force("")
		return _said("The weather goes its own way again.")))
	return out


# ------------------------------------------------------------------ going places

func _districts() -> Array:
	var out := []
	for id in game.world.order:
		var l: DistrictLayout = game.world.layouts[id]
		out.append(_tool("go_district_" + String(id), l.name, func() -> Dictionary: return go_to(String(id) + "/spawn")))
	return out


## The places worth going to: every named place of every district.
func _places() -> Array:
	var out := []
	for pid in game.locations.ids():
		if String(pid).contains("/place/"):
			out.append(_tool("go_" + String(pid), _words(String(pid)), func() -> Dictionary: return go_to(String(pid))))
	return out


## Every room in the city.
func _rooms() -> Array:
	var out := []
	for pid in game.locations.ids():
		if String(pid).contains("/room/"):
			out.append(_tool("go_" + String(pid), _words(String(pid)), func() -> Dictionary: return go_to(String(pid))))
	return out


static func _words(pid: String) -> String:
	var parts := pid.split("/")
	return "%s  (%s)" % [parts[parts.size() - 1].replace("_", " ").capitalize(), parts[0].capitalize()]


## Danny (on foot, or in his car) put down at place `pid`: its district built
## first, the rooms told where he is, the camera with him.
func go_to(pid: String) -> Dictionary:
	if not game.locations.has(pid):
		return _said("No such place: " + pid)
	go_to_point(game.locations.at(pid), CityLocations.district_of(pid), game.locations.facing(pid))
	return _said("Went to %s." % _words(pid), true)


## Danny (on foot, or in his car) put down at `at` in `district` (built first), facing `facing`; the menu shut.
func go_to_point(at: Vector2, district: String, facing: float = 0.0) -> void:
	if not game.world.is_ready(district):
		game.world.load_now(district)
	var player := game.player
	if player.car != null:
		player.car.place(Transform2D(facing, at))
	else:
		game.walker.place(at, facing)
	game.interiors.update_player(at if player.car == null else Vector2.INF)
	game.interiors.snap()
	game.camera.snap_to(player.body())
	game.modals.open_menu(false)


# ------------------------------------------------------------------ cars

func _cars() -> Array:
	return [
		_tool("car_mine_here", "His own sedan here", func() -> Dictionary: return _car_here(game.fleet.my_car(), "His sedan")),
		_tool("car_mine_repair", "Repair his sedan (the layered car)", func() -> Dictionary:
			var mine := game.fleet.my_car()
			var wreck := mine.get_node_or_null("Wreckage") as CarWreckage if mine != null else null
			if wreck == null:
				return _said("His sedan is not the layered car.")
			wreck.repair()
			return _said("His sedan is as new; the engine runs again.")),
		_tool("car_lefty_here", "Lefty's speedster here", func() -> Dictionary:
			return _car_here(game.leftys_car.car(), "Lefty's speedster")),
		_tool("cars_parked", "Every car back at its parking place", func() -> Dictionary:
			var fleet := game.fleet
			for i in fleet.cars.size():
				var c := fleet.cars[i]
				if c == game.player.car:
					continue
				c.place(Transform2D(float(fleet.specs[i].rot), fleet.specs[i].pos))
				fleet.put_away(c, not game.world.is_ready(game.world.district_at(c.global_position)))
			return _said("Every car (but the one he sits in) is back at its parking place. (Only his own sedan takes damage: Repair his sedan.)"),
			"Every car he moved goes back where its owner parked it."),
	]


func _car_here(c: Car, words: String) -> Dictionary:
	if c == null:
		return _said("There is no such car.")
	if c == game.player.car:
		return _said("He is sitting in it.")
	var me := game.player.body().global_position
	for off in [Vector2(70, 0), Vector2(-70, 0), Vector2(0, 60), Vector2(0, -60), Vector2(110, 40), Vector2(-110, -40)]:
		var p: Vector2 = me + off
		if game.fleet.can_stand(c, p):
			if c.has_meta("away"):
				game.fleet.put_away(c, false)
			c.place(Transform2D(0.0, p))
			return _said("%s is beside him." % words)
	return _said("No room for a car here.")


# ------------------------------------------------------------------ Danny

func _danny() -> Array:
	return [
		_tool("danny_heal", "Patch him up", func() -> Dictionary:
			game.walker.condition.heal_all()
			return _said("Not a scratch on him.")),
		_tool("danny_never_sleepy", "Never Sleepy: %s (switch)" % ("ON" if NightClock.never_sleepy else "OFF"), func() -> Dictionary:
			NightClock.never_sleepy = not NightClock.never_sleepy  # M020R: this run of the program only
			return _said("Never Sleepy is on: no drowsiness, the clock goes on. (Not saved; off when the game is started again.)"
				if NightClock.never_sleepy else "Never Sleepy is off: he is as tired as his hours awake make him.")),
		_tool("danny_ammo", "Fill his guns", func() -> Dictionary:
			var a := game.armoury
			for g in [a.pistol, a.thompson]:
				if g != null:
					g.ammo = g.rules.magazine
					if g.spare >= 0:
						g.spare = maxi(g.spare, g.rules.magazine * 3)
			return _said("A full magazine, and rounds to spare%s." % (" - the Thompson's too" if a.thompson != null else ""))),
	]


# ------------------------------------------------------------------ character art

## The character art (src/pilot/): the 3D-baked people are how everybody looks; here they can be
## compared with the painted sprites they replaced. Nothing here is saved; restarting the game
## puts everything back as it was.
var lineup: PilotLineup


func _pilot() -> Array:
	var out := [
		_tool("pilot_danny", "Danny: %s (switch)" % ("3D-baked" if PilotLook.on_danny else "painted"), func() -> Dictionary:
			PilotLook.on_danny = not PilotLook.on_danny
			_pilot_refresh()
			return _said("Danny is drawn %s." % ("from the 3D model" if PilotLook.on_danny else "in the old painted sprite"), true)),
		_tool("pilot_everyone", "Everybody else: %s (switch)" % ("3D-baked" if PilotLook.on_everyone else "painted"), func() -> Dictionary:
			PilotLook.on_everyone = not PilotLook.on_everyone
			_pilot_refresh()
			return _said(("Everybody else is drawn from the 3D models." if PilotLook.on_everyone
				else "Everybody else in the old painted sprites."), true)),
	]
	for i in PilotLook.SIZES.size():
		var pct := int(roundf(PilotLook.SIZES[i] * 100.0))
		out.append(_tool("pilot_size_%d" % pct, "Size %d%%%s%s" % [pct, " (the game's)" if i == 0 else "",
				"  (now)" if is_equal_approx(PilotLook.size, pct / 100.0) else ""], func() -> Dictionary:
			PilotLook.size = pct / 100.0
			_pilot_refresh()
			return _said("The 3D-baked people at %d%%." % pct, true)))
	for a in PilotLook.ANGLES:
		out.append(_tool("pilot_angle_%d" % a, "Baked at %d°%s%s" % [a, " (the game's)" if a == PilotLook.ANGLE else "",
				"  (now)" if PilotLook.angle == a else ""], func() -> Dictionary:
			PilotLook.angle = a
			_pilot_refresh()
			return _said("%s drawn as baked %d degrees off straight down%s." % [", ".join(PilotLook.COMPARED),
				a, "" if a == PilotLook.ANGLE else " (the others stay at %d)" % PilotLook.ANGLE], true)))
	out.append_array([
		_tool("pilot_angles", "Line up the angles side by side here", func() -> Dictionary:
			pilot_lineup_at(game.walker.global_position + Vector2(-PilotLineup.DX * 1.6, -150), true)
			return _said("%s at 10, 15 and 20 degrees, just north of Danny (* the game's)." % ", ".join(PilotLook.COMPARED), true)),
		_tool("pilot_lineup", "Line up every appearance here", func() -> Dictionary:
			pilot_lineup_at(game.walker.global_position + Vector2(-PilotLineup.width() * 0.5, -70))
			return _said("Every appearance is lined up just north of Danny (the painted sprites for comparison at the end).", true)),
		_tool("pilot_lineup_mode", "Line-up: %s (next)" % (lineup.mode if is_instance_valid(lineup) else "cycle"), func() -> Dictionary:
			if not is_instance_valid(lineup):
				return _said("No line-up yet.")
			return _said("The line-up: %s." % lineup.next_mode())),
		_tool("pilot_lineup_clear", "Clear the line-up", func() -> Dictionary:
			if is_instance_valid(lineup):
				lineup.queue_free()
			lineup = null
			return _said("Line-up cleared.")),
	])
	return out


func pilot_lineup_at(at: Vector2, angles := false) -> PilotLineup:
	if is_instance_valid(lineup):
		lineup.queue_free()
	lineup = PilotLineup.make(game.resolver, angles)
	lineup.position = at
	game.root.add_child(lineup)
	return lineup


func _pilot_refresh() -> void:
	PilotLook.refresh(game.root)


# ------------------------------------------------------------------ police

func _police() -> Array:
	return [
		_tool("police_after", "A copper comes after him", func() -> Dictionary:
			var me := game.player.body().global_position
			var n := 0
			for o in game.police.officers():
				if o.hear_gunshot(me, 2000.0):
					n += 1
			game.modals.open_menu(false)
			return _said("%d beat cop%s heard a shot where he stands." % [n, "" if n == 1 else "s"], true)),
		_tool("police_off", "Call the police off", func() -> Dictionary:
			for o in game.police.officers():
				if not o.is_down():
					o.reset()
			return _said("Every beat cop is back on his round, nothing on his mind.")),
	]


# ------------------------------------------------------------------ jobs and errands

func _jobs() -> Array:
	return [
		_tool("job_rourke_again", "Rourke's job about Lefty: start it over", func() -> Dictionary:
			game.rackets.job = RourkeJob.new()
			return _said("Rourke will offer the Lindqvist job again (Lefty as he is now)."),
			"Everything done in Rourke's job about Lefty is forgotten."),
		_tool("job_cafe_again", "Rosie's Cafe: start it over", func() -> Dictionary:
			game.rackets.cafe = CafeJob.new()
			game.rackets.parcels = 0
			game.rackets.parcel_wanted = false
			return _said("Rourke will offer the cafe job again."),
			"Everything done in the cafe job is forgotten (a wreck already in the street stays)."),
		_tool("job_freight_again", "Freight Doesn't Walk: start it over", func() -> Dictionary:
			game.rackets.freight = FreightJob.new()
			return _said("Leon at North Branch Freight has his trouble again."),
			"Everything done in the freight job is forgotten."),
		_tool("job_bird_again", "After the Last Song: possible again", func() -> Dictionary:
			game.rackets.bird_scene = ""
			game.rackets.bird_scene_night = -1
			return _said("The Bird may ask him to stay again, after half past one."),
			"What Danny told the Bird is forgotten."),
		_tool("job_lefty_car_forget", "Lefty forgets about his car", func() -> Dictionary:
			game.rackets.lefty_car = LeftysCar.new()
			if game.rival != null:
				game.rival.brain.grudge = false
			return _said("Lefty knows nothing about his car (wherever it stands)."),
			"What Lefty knows about his car is forgotten."),
	]


# ------------------------------------------------------------------ films

func _films() -> Array:
	return [
		_tool("film_opening", "Play the opening", func() -> Dictionary:
			game.modals.open_menu(false)
			game.films.start_opening(game.ward_plan("copper_owl"))
			return _said("", true)),
		_tool("film_stop", "Stop the film that is playing", func() -> Dictionary:
			var f := game.films.current
			if f == null:
				return _said("No film is playing.")
			f.skip()
			return _said("Skipped.")),
	]


# ------------------------------------------------------------------ the tables

func _tables() -> Array:
	return [
		_tool("tables_show", "How the tables stand", func() -> Dictionary: return _said(_tables_text())),
		_tool("tables_wheel_round", "The wheel: Leo opens a fresh round", func() -> Dictionary:
			var back := game.back_rooms.wheel.begin_night()
			game.rackets.money += back
			game.show_purse()
			return _said("A fresh round at the wheel%s." % (" (%s back to him)" % Rackets.dollars(back) if back > 0 else ""))),
		_tool("tables_lamps_out", "The machines: lamps out, holds off", func() -> Dictionary:
			for m in game.back_rooms.slot_machines:
				if not m.pending:
					m.hold_offered = false
					m.held = [false, false, false]
			return _said("Every machine's HOLD lamps are out.")),
	]


func _tables_text() -> String:
	var b := game.back_rooms
	var w := b.wheel
	var lines := ["The wheel: %s, pace %s, round %d, last numbers %s." % [w.phase_name(), RouletteRules.pace_name(w.pace),
		w.rounds, str(b.roulette.history.slice(0, 6)) if "history" in b.roulette else "-"]]
	for m in b.slot_machines:
		lines.append("%s: stake %s, lamps %s, held %s." % [m.rules.title, Rackets.dollars(m.stake), "lit" if m.hold_offered else "out", str(m.held)])
	lines.append("The cards: %s stakes, %d hands tonight." % [String(PokerNight.LEVELS[b.poker.level].name), b.poker.hands])
	return "  ".join(lines)


# ------------------------------------------------------------------ people

func _people() -> Array:
	return [
		_tool("people_memories", "What people remember of him", func() -> Dictionary: return _said(_memories_text())),
		_tool("people_rourke_trust", "Rourke trusts him again", func() -> Dictionary:
			game.rackets.boss.trust = 80
			game.rackets.boss.patience = 3
			return _said("Rourke's trust 80, his patience 3.")),
		_tool("people_forget", "Everybody forgets Danny's doings", func() -> Dictionary:
			game.rackets.memory = Memories.new()
			game.rackets.rumours = Rumours.new()
			return _said("Nobody remembers a thing about him, and nobody is talking."),
			"Every memory of Danny and all the talk going round are thrown away."),
	]


func _memories_text() -> String:
	var r := game.rackets
	var parts := []
	for who in ["rourke", "augie", "sal", "novak", "eddie", "lefty", "bird", "dutch", "feeney", "leon", "quilty"]:
		var att := r.memory.attitude(who, r.night)
		if not att.is_empty():
			parts.append("%s: %s" % [who.capitalize(), str(att)])
	return "Nobody remembers anything about him." if parts.is_empty() else "  ".join(parts)


# ------------------------------------------------------------------ sound (Soundscape Preparation)

func _sound_status() -> Array:
	var ad := game.audio_debug
	return [
		_tool("audio_readout", ("Hide" if ad.readout_on() else "Show") + " the sound readout on the screen", func() -> Dictionary:
			ad.show_readout(not ad.readout_on())
			return _said("The readout is %s." % ("on: close the menu to see it at the left of the screen - the layers, what each plays and how loud" if ad.readout_on() else "off"))),
		_tool("audio_normal", "Back to the normal mix", func() -> Dictionary: return _said(ad.normal())),
		_tool("audio_stop", "Stop the preview", func() -> Dictionary: return _said(ad.stop_preview())),
		_tool("audio_count", "Count every sound: what is there", func() -> Dictionary: return _said(ad.summary_text())),
		_tool("audio_write", "Write the list of every sound to a file", func() -> Dictionary:
			var path := ad.write_status()
			return _said(("Written: %s (every sound, its file, what is there now)." % path) if path != "" else "Could not write the list.")),
	]


func _sound_layers() -> Array:
	var ad := game.audio_debug
	var out := [_tool("audio_normal_2", "Back to the normal mix", func() -> Dictionary: return _said(ad.normal()))]
	for id in AudioLayers.ids():
		var muted: bool = ad.layers.muted.has(id)
		out.append(_tool("audio_mute_" + String(id), "%s: %s" % ["Unmute" if muted else "Mute", AudioLayers.name_of(id)]
			+ ("   (muted)" if muted else ""), func() -> Dictionary: return _said(ad.toggle_mute(String(id)))))
	return out


func _sound_solo() -> Array:
	var ad := game.audio_debug
	var out := [_tool("audio_normal_3", "Back to the normal mix", func() -> Dictionary: return _said(ad.normal()))]
	for id in AudioLayers.ids():
		var alone: bool = ad.layers.solo.has(id)
		out.append(_tool("audio_solo_" + String(id), ("Everything again (now alone: %s)" if alone else "Hear only: %s") % AudioLayers.name_of(id),
			func() -> Dictionary: return _said(ad.toggle_solo(String(id)))))
	return out


func _sound_zones() -> Array:
	var ad := game.audio_debug
	var out := []
	for k in AudioZones.KINDS:
		out.append(_tool("audio_zone_" + String(k), "Hear the %s zone here" % k, func() -> Dictionary:
			game.modals.open_menu(false)
			return _said(ad.force_zone(String(k)), true)))
	for k in AudioZones.ROOMS:
		out.append(_tool("audio_zone_" + String(k), "Hear a %s's room bed here" % ("home" if k == "apartment" else "business"),
			func() -> Dictionary:
				game.modals.open_menu(false)
				return _said(ad.force_zone(String(k)), true)))
	out.append(_tool("audio_zone_off", "The zones as they are", func() -> Dictionary: return _said(ad.force_zone(""))))
	# City Has a Voice: the beds' night and day versions
	out.append(_tool("audio_time_night", "Zone beds by night", func() -> Dictionary: return _said(ad.set_time_of_day(0.0))))
	out.append(_tool("audio_time_day", "Zone beds by day", func() -> Dictionary: return _said(ad.set_time_of_day(1.0))))
	out.append(_tool("audio_time_clock", "Zone beds by the clock", func() -> Dictionary: return _said(ad.set_time_of_day(-1.0))))
	for k in AudioZones.KINDS:
		out.append(_tool("audio_go_" + String(k), "Go where the %s zone is strongest" % k, func() -> Dictionary:
			var spot := ad.zone_spot(String(k))
			if spot.is_empty():
				return _said("Nowhere in the city is %s." % k)
			ad.force_zone("")
			go_to_point(spot.pos, spot.district)
			return _said("Where the %s zone is strongest (%s): listen." % [k, (game.world.layouts[spot.district] as DistrictLayout).name], true)))
	return out


## Every sound of the groups as a tool that plays it, with what is there.
func _hear(groups: Array) -> Array:
	var ad := game.audio_debug
	var words := ad.known_words()  # (as last looked up: the menu looks them up when a Hear: page is shown)
	var out := []
	for e in AudioCatalogue.entries():
		if not groups.has(e.group):
			continue
		var name := String(e.name)
		var word := String(words.get(name, ""))
		out.append(_tool("audio_hear_" + name, ("%s   - %s" % [name, word]) if word != "" else name,
			func() -> Dictionary: return _said(ad.preview(name))))
		# City Has a Voice: each variation and night / day version on its own (once the files were looked for)
		if String(e.group) in AudioCatalogue.VARIANT_GROUPS and not words.is_empty():
			var files := game.resolver.variant_files(name)
			if files.size() > 1:
				for f in files:
					var file := String(f.name)
					var tag := String(f.path).get_file() + (" (%s)" % f.time if String(f.time) != "" else "")
					out.append(_tool("audio_hear_" + file + "#v", "   %s" % tag, func() -> Dictionary: return _said(ad.preview(name, file))))
	return out
