class_name AudioDebug
extends Node
## Soundscape Preparation: the developer tools' Audio Debug - for listening
## tests while the user and their collaborators make the game's sounds; not
## part of the game, nothing of it is saved.
##   - Listen to any sound the game knows (AudioCatalogue) as its file is now
##     on disk - the user's own in custom/audio/ if there is one (read fresh,
##     so a file just replaced is heard without restarting), else the one that
##     ships - at its recorded level on its own volume level, even with the
##     menu open; and see which are there, which are hooks waiting for a file.
##   - Hear a zone (AudioZones) wherever Danny stands, its one-shots in turn;
##     or go where a zone is strongest and hear it as the game mixes it.
##   - Mute any layer of the sound (AudioLayers), or hear one alone; the
##     readout on the screen shows every layer, what it plays, at what level
##     and how loud that comes out after the volume levels and the distance.
##   - Back to the normal mix in one step (the player's own volume settings
##     as they were).

const EVERY := 0.25
## The readout's longest list (lines).
const MAX_LINES := 26

var game: Game
var layers: AudioLayers
var player: AudioStreamPlayer
var previewing := ""
var view: AudioDebugView
var _left := 0.0
var _words := {}
## (Final angle & menu responsiveness) the words are looked up once per opening of the menu, a
## slice a frame (look_up_step), not every 1.5 s: the first look decodes the user's recordings
## (about a second), each later one checks some 200 sounds on disk (about 0.2 s).
var _words_root := "\u0000"
var _stale := true
var _pending: Array = []
var _fresh := {}


func _init(p_game: Game) -> void:
	game = p_game
	layers = game.audio_layers
	name = "AudioDebug"
	process_mode = Node.PROCESS_MODE_ALWAYS  # (a preview is heard with the menu open; the readout keeps up)
	player = AudioStreamPlayer.new()
	player.name = "AudioPreview"
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	player.finished.connect(func() -> void: previewing = "")


# ------------------------------------------------------------------ listening to one sound

## Plays sound `name` as its file is now (see above). Returns what is heard, in words.
## City Has a Voice: `file` - one of its files by audio name (a numbered
## variation, a night or day version; AudioVariants) - else its first.
func preview(name: String, file := "") -> String:
	var e := AudioCatalogue.find(name)
	if e.is_empty():
		return "No such sound: " + name
	var st := AudioCatalogue.status(e, game.resolver)
	var files: Array = st.get("files", [])
	var chosen := {}
	for f in files:
		if file == "" or String(f.name) == file:
			chosen = f
			break
	var stream := game.resolver.fresh_audio(String(chosen.name) if not chosen.is_empty() else name, bool(e.loop))
	player.stop()
	if stream == null:
		previewing = ""
		return "%s: no file yet. Put one at %s (.ogg, .wav or .mp3); the game uses it from the next start." % [
			name, _short(game.resolver.audio_override_path(name, "ogg"))]
	var blended := bool(e.loop) and String(e.group) == "zone_beds" and LoopSeam.apply(stream)
	if blended:
		AssetResolver.set_looping(stream)  # (its seam blended, as the game plays it)
	player.stream = stream
	player.bus = String(e.bus) if AudioServer.get_bus_index(String(e.bus)) >= 0 else "Master"
	player.volume_db = 0.0
	player.play()
	previewing = name if chosen.is_empty() or files.size() == 1 else "%s (%s)" % [name, String(chosen.path).get_file()]
	var from := ""
	if not chosen.is_empty() and bool(chosen.custom):
		from = "your file %s" % _short(String(chosen.path))
	elif st.readable:
		from = "your file %s" % _short(String(st.custom))
	elif AudioCatalogue.generated(String(e.name)) and AssetResolver.audio_fallback_path(String(e.name)) != "":
		from = "the recording generated with ElevenLabs that ships (%s)" % (String(chosen.get("path", "")) if not chosen.is_empty()
			else AssetResolver.audio_fallback_path(String(e.name))).trim_prefix("res://")
	else:
		from = "the user's recording that ships" if e.kind == "recording" else "the template that ships"
	if files.size() > 1:
		from += ", one of %d variations" % files.size()
	if not chosen.is_empty() and String(chosen.time) != "":
		from += ", the %s version" % String(chosen.time)
	if blended:
		from += ", its loop's ends blended as the game plays it"
	var note := ""
	if st.word == "unreadable":
		note = "  Your file %s cannot be played: the shipped one is heard." % _short(String(st.custom))
	elif st.word == "custom (next start)":
		note = "  (New since the game started: the game itself uses it from the next start.)"
	return "Playing %s - %s, %.1f s%s, on the %s level, as recorded.%s" % [name, from, stream.get_length(),
		", looping (Stop the preview to end it)" if bool(e.loop) else "", player.bus, note]


func stop_preview() -> String:
	var was := previewing
	player.stop()
	previewing = ""
	return "Stopped %s." % was if was != "" else "Nothing was playing."


static func _short(path: String) -> String:
	var i := path.find("custom/")
	return path.substr(i) if i >= 0 else path


## Every sound's state in a word (AudioCatalogue.status), by name - looked up now (all at once)
## unless already looked up since the menu was opened (and for the same custom/ folder).
func status_words() -> Dictionary:
	if not words_ready():
		_pending = []
		while look_up_step(1 << 30) < 1.0:
			pass
	return _words


## The words as last looked up ({} before the first look), without looking.
func known_words() -> Dictionary:
	return _words


func words_ready() -> bool:
	return not _stale and _words_root == game.resolver.override_root


## The menu was opened: the next words wanted are looked up again (a file may have been added).
func mark_stale() -> void:
	_stale = true


## Looks up the sounds for at most `budget_usec`; returns how far it has got (1.0: done, the
## words ready). Called a frame at a time while the menu shows its progress bar.
func look_up_step(budget_usec: int) -> float:
	var all := AudioCatalogue.entries()
	if _pending.is_empty():
		_pending = all.duplicate()
		_fresh = {}
	var t0 := Time.get_ticks_usec()
	while not _pending.is_empty():
		var e: Dictionary = _pending.pop_back()
		_fresh[e.name] = String(AudioCatalogue.status(e, game.resolver).word)
		if String(e.group) in AudioCatalogue.VARIANT_GROUPS:
			game.resolver.variant_files(String(e.name))  # (its files found once, for the tools' list)
		if Time.get_ticks_usec() - t0 >= budget_usec:
			break
	if not _pending.is_empty():
		return 1.0 - float(_pending.size()) / float(maxi(1, all.size()))
	_words = _fresh
	_words_root = game.resolver.override_root
	_stale = false
	return 1.0


## Counts of every sound by what is there, in words.
func summary_text() -> String:
	var s := AudioCatalogue.summary(game.resolver)
	var parts := ["%d sounds: %d templates, %d recordings that ship, %d generated with ElevenLabs that ship, %d hooks with no file yet" % [
		s.sounds, s.template, s.recording, s.generated, s["no file"]]]
	parts.append("%d replaced or supplied in custom/audio/" % s.custom)
	if s["custom (next start)"] > 0:
		parts.append("%d new since the game started (heard from the next start)" % s["custom (next start)"])
	if s.unreadable > 0:
		parts.append("%d custom files that cannot be played" % s.unreadable)
	return "; ".join(parts) + ". Folder: %s." % _short(game.resolver.override_root.path_join(AssetResolver.AUDIO_DIR))


## Writes the list of every sound and what is there now to `path` (Markdown). Returns the file's full path ("" on failure).
func write_status(path: String = "user://audio_status.md") -> String:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(AudioManifest.render(game.resolver))
	f.close()
	return ProjectSettings.globalize_path(path)


# ------------------------------------------------------------------ zones

## Zone (or room) `kind` heard at full strength wherever Danny stands ("" - as they are).
func force_zone(kind: String) -> String:
	var za := game.zone_audio
	if za == null:
		return "No zone sounds in this game."
	var any := za.force(kind)
	if kind == "":
		return "The zones as they are again."
	var files := []
	var list: Array = [AudioZones.BEDS.get(kind, AudioZones.ROOM_BEDS.get(kind, ["", ""]))[0]]
	for e in AudioZones.EMITTERS.get(kind, []):
		list.append(e[0])
	for n in list:
		files.append("%s %s" % [n, "(there)" if game.resolver.find_audio(String(n)) != null else "(no file)"])
	return "The %s %s at full strength here%s: %s.%s" % [kind, "room" if kind in AudioZones.ROOMS else "zone",
		", its one-shots in turn" if kind in AudioZones.KINDS else "", ", ".join(files),
		"" if any else " Nothing of it is there yet (files read at the start): only silence to hear."]


## City Has a Voice: the zones' beds by night (0), by day (1) or by the clock (-1), for listening.
func set_time_of_day(light: float) -> String:
	var za := game.zone_audio
	if za == null:
		return "No zone sounds in this game."
	za.daylight_override = light
	if light < 0.0:
		return "The zones' beds by the clock again (the game's nights are night through)."
	var time := "day" if light >= 0.5 else "night"
	var own := []
	var shared := []
	for k in AudioZones.KINDS + AudioZones.ROOMS:
		var logical: String = AudioZones.BEDS[k][0] if k in AudioZones.KINDS else AudioZones.ROOM_BEDS[k][0]
		var files := game.resolver.variant_files(logical)
		if files.is_empty():
			continue
		if files.any(func(f: Dictionary) -> bool: return f.time == time):
			own.append(k)
		else:
			shared.append(k)
	return "The zones' beds by %s (cross-fading over %d s). With a %s recording: %s. The same file at all hours: %s." % [
		time, int(ZoneAudio.DAY_GLIDE), time, ", ".join(own) if not own.is_empty() else "none",
		", ".join(shared) if not shared.is_empty() else "none"]


## Where zone `kind` is strongest, nearest Danny: {district, pos} - a spot
## on open ground by the strongest of the zone's places in any district (the
## water's edge, the rails, a club's door...), weighed as the game weighs
## them ({} when the zone is nowhere).
func zone_spot(kind: String) -> Dictionary:
	var me: Vector2 = game.player.body().global_position if game.player != null else Vector2.ZERO
	var top := 0.0
	var found := []
	for d in game.world.layouts:
		var l: DistrictLayout = game.world.layouts[d]
		var srcs := AudioZones.sources(l, game.buildings.directory.by_district.get(d, []) if game.buildings != null else [])
		for s in srcs:
			if s.kind != kind:
				continue
			if float(s.weight) > top + 0.001:
				top = float(s.weight)
				found.clear()
			if float(s.weight) >= top - 0.001:
				found.append({"district": d, "pos": s.pos, "srcs": srcs})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return me.distance_to(a.pos) < me.distance_to(b.pos))
	for f in found:
		var l: DistrictLayout = game.world.layouts[f.district]
		for r in [0.0, 30.0, 60.0, 90.0, 120.0, 160.0, 200.0]:
			for k in (1 if r == 0.0 else 16):
				var q: Vector2 = (f.pos as Vector2) + Vector2.from_angle(TAU * k / 16.0) * r
				if TravelNetwork.safe(l, q) and float(AudioZones.mix_at(q, f.district, f.srcs)[kind]) >= top * 0.75:
					return {"district": f.district, "pos": q}
	return {}


# ------------------------------------------------------------------ layers

func toggle_mute(id: String) -> String:
	var on := layers.toggle_mute(id)
	apply()
	return "%s %s. Now: %s." % [AudioLayers.name_of(id), "muted" if on else "heard again", layers.describe()]


func toggle_solo(id: String) -> String:
	var on := layers.toggle_solo(id)
	apply()
	var extra := ""
	if on and AudioLayers.ON_BUS.has(id):
		extra = " (The rest of the Effects level stays open with it.)"
	return "%s%s. Now: %s.%s" % [AudioLayers.name_of(id), " heard alone" if on else ": everything heard again",
		layers.describe(), extra]


## The normal mix: no layer muted or alone, no zone forced, the time of day
## by the clock, no preview; the player's own volume settings as they were.
func normal() -> String:
	layers.clear()
	if game.zone_audio != null:
		game.zone_audio.force("")
		game.zone_audio.daylight_override = -1.0
	player.stop()
	previewing = ""
	apply()
	if game.settings != null:
		game.settings.apply()
	return "Back to the normal mix."


## Puts the layers' state into effect: the buses of the whole-level layers
## (with the player's own settings), and the sounds already playing (a layer's
## players set their own level from now on).
func apply() -> void:
	_apply_buses()
	for pair in players():
		var layer: String = pair[0]
		var p: Node = pair[1]
		if AudioLayers.BUS_LAYERS.has(layer) or not is_instance_valid(p):
			continue
		if not layers.audible(layer):
			if float(p.get("volume_db")) > AudioLayers.SILENT_DB + 1.0:
				p.set_meta("debug_db", p.get("volume_db"))
				p.set("volume_db", AudioLayers.SILENT_DB)
		elif p.has_meta("debug_db"):
			if float(p.get("volume_db")) <= AudioLayers.SILENT_DB + 1.0:
				p.set("volume_db", p.get_meta("debug_db"))
			p.remove_meta("debug_db")


## The whole-level layers' buses: muted for the test, or as the player's own settings have them.
func _apply_buses() -> void:
	for bl in AudioLayers.BUS_LAYERS:
		var bus: String = AudioLayers.BUS_LAYERS[bl]
		var i := AudioServer.get_bus_index(bus)
		if i < 0:
			continue
		var own := false
		if game.settings != null:
			own = bool(game.settings.muted.get(bus, false)) or float(game.settings.volume.get(bus, 1.0)) <= 0.0
		AudioServer.set_bus_mute(i, own or layers.bus_muted(bl))


## Every player of the game's sound with its layer: [[layer, player]].
func players() -> Array:
	var out := []
	if game.soundscape != null:
		out.append_array(game.soundscape.layer_players())
	if game.zone_audio != null:
		out.append_array(game.zone_audio.layer_players())
	if game.street_talk != null:
		out.append_array(game.street_talk.layer_players())
	if game.voice != null and game.voice.player != null:
		out.append(["voices", game.voice.player])
	var opening: Opening = game.films.of("opening") as Opening if game.films != null else null
	if opening != null and opening.voice != null:
		out.append(["voices", opening.voice])
	if game.quarter_life != null and game.quarter_life.band != null and is_instance_valid(game.quarter_life.band):
		out.append(["music", game.quarter_life.band])
	if game.world != null:
		for id in game.world.ready_ids():
			var c := game.world.city_of(id)
			if c != null and c.el_train != null and c.el_train.rumble != null:
				out.append(["traffic", c.el_train.rumble])
	if game.city != null and game.city.el_train != null and game.city.el_train.rumble != null:
		out.append(["traffic", game.city.el_train.rumble])
	var va := game.vehicle_audio
	if va != null:
		for p in [va.engine, va.load_layer]:
			if p != null:
				out.append(["engine", p])
	return out


# ------------------------------------------------------------------ the readout

func show_readout(on: bool) -> void:
	if on and view == null:
		view = AudioDebugView.new()
		add_child(view)
	if view != null:
		view.visible = on
		_left = 0.0


func readout_on() -> bool:
	return view != null and view.visible


func _process(delta: float) -> void:
	if not layers.is_normal():
		_apply_buses()  # (kept so if the Sound page sets a level meanwhile)
	if view == null or not view.visible:
		return
	view.get_child(0).visible = game.modals == null or not game.modals.paused  # (out of the menu's way)
	_left -= delta
	if _left > 0.0:
		return
	_left = EVERY
	view.show_text(readout())


## Where the 2D sounds are heard from (the camera's centre).
func _listener() -> Vector2:
	return game.camera.get_screen_center_position() if game.camera != null else Vector2.ZERO


## How loud a player comes out (dB before the file's own level): its level,
## the fall-off with distance (2D), and every volume level on its way to the
## master (-80 when any is muted or it is out of reach).
static func effective_db(p: Node, listener: Vector2) -> float:
	var db := float(p.get("volume_db"))
	if p is AudioStreamPlayer2D:
		var p2 := p as AudioStreamPlayer2D
		var d := p2.global_position.distance_to(listener)
		if d >= p2.max_distance:
			return AudioLayers.SILENT_DB
		db += linear_to_db(maxf(pow(1.0 - d / p2.max_distance, p2.attenuation), 0.00001))
	var bus := String(p.get("bus"))
	var guard := 0
	while bus != "" and guard < 8:
		var i := AudioServer.get_bus_index(bus)
		if i < 0:
			break
		if AudioServer.is_bus_mute(i):
			return AudioLayers.SILENT_DB
		db += AudioServer.get_bus_volume_db(i)
		if i == 0:
			break
		bus = String(AudioServer.get_bus_send(i))
		guard += 1
	return maxf(db, AudioLayers.SILENT_DB)


## The low-pass on a bus's way to the master, in words ("" none).
static func _dulled(bus: String) -> String:
	var guard := 0
	while bus != "" and guard < 8:
		var i := AudioServer.get_bus_index(bus)
		if i <= 0:
			break
		for k in AudioServer.get_bus_effect_count(i):
			var fx := AudioServer.get_bus_effect(i, k)
			if fx is AudioEffectLowPassFilter and AudioServer.is_bus_effect_enabled(i, k) \
					and (fx as AudioEffectLowPassFilter).cutoff_hz < SoundscapeMix.OPEN * 0.9:
				return " LP %d Hz" % int((fx as AudioEffectLowPassFilter).cutoff_hz)
		bus = String(AudioServer.get_bus_send(i))
		guard += 1
	return ""


## The rows of the readout: [{layer, name, state, sounds: [{sound, db, out_db, bus}]}] - every layer, and in it what is playing now.
func rows() -> Array:
	var by := {}
	for id in AudioLayers.ids():
		by[id] = []
	var at := _listener()
	for pair in players():
		var p: Node = pair[1]
		if not is_instance_valid(p) or not bool(p.call("is_playing")) or p.get("stream") == null:
			continue
		var bus := String(p.get("bus"))
		(by[pair[0]] as Array).append({"sound": String(p.get_meta("sound", "?")), "db": float(p.get("volume_db")),
			"out_db": effective_db(p, at), "bus": bus + _dulled(bus)})
	var out := []
	for id in AudioLayers.ids():
		var state := "on"
		if layers.muted.has(id):
			state = "MUTED"
		elif not layers.solo.is_empty():
			state = "ALONE" if layers.solo.has(id) else "silent"
		elif AudioLayers.BUS_LAYERS.has(id) and layers.bus_muted(id):
			state = "MUTED"
		out.append({"layer": id, "name": AudioLayers.name_of(id), "state": state, "sounds": by[id]})
	return out


## The readout as text.
func readout() -> String:
	var lines := ["SOUND - %s" % layers.describe().to_upper()]
	var levels := []
	for bus in AudioSettings.BUSES:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0:
			levels.append("%s %s" % [bus, "off" if AudioServer.is_bus_mute(i) else "%+.0f" % AudioServer.get_bus_volume_db(i)])
	lines.append("Levels (dB): " + "  ".join(levels))
	for r in rows():
		var sounds: Array = (r.sounds as Array).filter(func(s: Dictionary) -> bool:
			return r.state != "on" or s.db > AudioLayers.SILENT_DB + 1.0)  # (at rest: waiting for its moment)
		if sounds.is_empty() and r.state == "on":
			continue
		lines.append("%s [%s]%s" % [r.name, r.state, "" if not sounds.is_empty() else " - nothing playing"])
		for i in mini(sounds.size(), 4):
			var s: Dictionary = sounds[i]
			lines.append("  %-30s %+6.1f -> %+6.1f dB  %s" % [s.sound, s.db, s.out_db, s.bus])
		if sounds.size() > 4:
			lines.append("  ... and %d more" % (sounds.size() - 4))
	var za := game.zone_audio
	if za != null and not za.weights.is_empty():
		var ws := []
		for k in AudioZones.KINDS:
			if float(za.weights[k]) > 0.02:
				ws.append("%s %.2f" % [k, float(za.weights[k])])
		lines.append("Zones here: %s%s" % [", ".join(ws) if not ws.is_empty() else "none",
			"   (forced: %s)" % za.forced if za.forced != "" else ""])
		lines.append("Zone files: %d beds (+%d by day, %d seams smoothed); one-shots %d played, %d held back; cues %d" % [
			za.stats.beds, za.stats.day_beds, za.stats.seams, za.stats.emitted, za.stats.refused, za.stats.cues])
		lines.append("Time of day: %s (daylight %.2f%s)%s" % [AudioZones.time_of(za.daylight), za.daylight,
			", forced" if za.daylight_override >= 0.0 else "", "   last one-shot: " + za.last_file if za.last_file != "" else ""])
	if game.soundscape != null:
		var g := game.soundscape.gate
		lines.append("Street one-shots: %d played, %d held back (%d sounding)%s" % [g.stats.passed, g.stats.refused, g.sounding(),
			"; river bed %d%% under the waterfront bed" % roundi(game.soundscape.river_cover * 100.0) if game.soundscape.river_cover > 0.01 else ""])
	if previewing != "":
		lines.append("Preview: %s" % previewing)
	if lines.size() > MAX_LINES:
		lines = lines.slice(0, MAX_LINES - 1) + ["  ... (%d lines more)" % (lines.size() - MAX_LINES + 1)]
	return "\n".join(lines)


func _exit_tree() -> void:
	if not layers.is_normal() and game.settings != null:
		layers.clear()
		game.settings.apply()  # (the buses as the player set them)
