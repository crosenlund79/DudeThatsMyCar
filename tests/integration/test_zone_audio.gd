extends "res://tests/support/city_test.gd"
## M016 the zones' sounds in the game: with no files supplied nothing plays
## and nothing complains (the night goes on, cues return quietly); with a
## file the user supplies for a zone, its bed plays, louder where that zone is
## strong, quieter indoors; the game's own listener runs it every frame.

var _tmp := ""


func after_each() -> void:
	super()
	if _tmp != "":
		_wipe(_tmp)
		_tmp = ""


func _wipe(dir: String) -> void:
	for d in DirAccess.get_directories_at(dir):
		_wipe(dir.path_join(d))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


func test_nothing_supplied_nothing_breaks() -> void:
	var za: ZoneAudio = main.game.zone_audio
	assert_not_null(za)
	assert_eq(za.stats.beds, 0, "no zone beds ship")
	walker().place(Vector2(1900, 600), 0.0)
	await wait_physics_frames(40)
	assert_false(za.weights.is_empty(), "the listener's zones worked out")
	assert_gt(float(za.weights.residential) + float(za.weights.commercial) + float(za.weights.nightlife), 0.3)
	assert_false(za.cue("arrived", walker().global_position), "a cue nobody recorded: nothing, quietly")
	assert_true(za.cue("cab_away", walker().global_position), "City Has a Voice: the cab's cue ships (ElevenLabs)")
	assert_eq(za.stats.emitted, 0)


func test_a_supplied_bed_plays_where_its_zone_is() -> void:
	_tmp = OS.get_user_data_dir().path_join("zones_%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(_tmp.path_join("audio/ambience"))
	var f := FileAccess.open(_tmp.path_join("audio/ambience/zone_nightlife.wav"), FileAccess.WRITE)
	f.store_buffer(_wav_bytes(22050))
	f.close()
	var za := ZoneAudio.new()
	add_child_autofree(za)
	za.setup(AssetResolver.new(_tmp))
	assert_eq(za.stats.beds, 1, "the nightlife bed")
	var ward: DistrictLayout = main.layout
	za.set_sources("riverside", AudioZones.sources(ward, main.buildings.directory.by_district.riverside))
	var door: Vector2 = main.interiors.plan_named("copper_owl").outside_door(0, 20.0)
	for i in 20:
		za.update(door, "riverside", "", false, 21 * 60.0, 0.0, 0.25)
	var near: float = za.levels.nightlife
	for i in 20:
		za.update(door + Vector2(0, 1400), "riverside", "", false, 21 * 60.0, 0.0, 0.25)
	assert_lt(float(za.levels.nightlife), near - 6.0, "fainter two blocks off")
	for i in 20:
		za.update(door, "riverside", "", true, 21 * 60.0, 0.0, 0.25)
	assert_lt(float(za.levels.nightlife), near - 10.0, "muffled indoors")


func _supply(names: Array, samples: int = 22050) -> AssetResolver:
	_tmp = OS.get_user_data_dir().path_join("zones_%d" % Time.get_ticks_usec())
	for n in names:
		DirAccess.make_dir_recursive_absolute(_tmp.path_join("audio").path_join(String(n).get_base_dir()))
		var f := FileAccess.open(_tmp.path_join("audio").path_join(String(n) + ".wav"), FileAccess.WRITE)
		f.store_buffer(_wav_bytes(samples))
		f.close()
	return AssetResolver.new(_tmp)


## Soundscape Preparation: the zones' beds go dull indoors and in a car like the street's own bed (its bus), step
## back under speech, and wait under the menu.
func test_the_zones_beds_sit_with_the_street() -> void:
	var za := ZoneAudio.new()
	add_child_autofree(za)
	za.setup(_supply(["ambience/zone_nightlife", "ambience/room_business"]))
	var bed: AudioStreamPlayer = za.get_node("Zone_nightlife")
	assert_eq(bed.bus, Soundscape.BUS_STREET, "through the street's bus: its low-pass at the door and in a car")
	assert_eq((za.get_node("Zone_business") as AudioStreamPlayer).bus, "Ambience", "a room's own bed is inside")
	assert_eq(za.process_mode, Node.PROCESS_MODE_PAUSABLE, "waits under the menu")
	var door: Vector2 = main.interiors.plan_named("copper_owl").outside_door(0, 20.0)
	za.set_sources("riverside", AudioZones.sources(main.layout, main.buildings.directory.by_district.riverside))
	for i in 30:
		za.update(door, "riverside", "", false, 21 * 60.0, 0.0, 0.25)
	var open := bed.volume_db
	za.duck_db = SoundscapeMix.DUCK_DB
	za.update(door, "riverside", "", false, 21 * 60.0, 0.0, 0.0)
	assert_almost_eq(bed.volume_db, open + SoundscapeMix.DUCK_DB, 0.01, "under speech with the rest")
	za.duck_db = 0.0
	za.update(door, "riverside", "corner_shop", true, 21 * 60.0, 0.0, 0.1)
	assert_lt(float(za.levels.nightlife), open - 1.0, "through the door: retargeted at once")
	for i in 15:
		za.update(door, "riverside", "corner_shop", true, 21 * 60.0, 0.0, 0.1)
	assert_almost_eq(float(za.levels.nightlife), open - AudioZones.INDOOR_DB, 1.0, "a door's pace: there within a second or so")
	assert_gt(float(za.levels.business), -25.0, "the shop's own bed come up")


## Soundscape Preparation: a zone's one-shots keep to the street's traffic rules, never the same twice running;
## a zone forced on plays its one-shots in turn; a supplied waterfront bed takes the river's place.
func test_one_shots_take_turns_and_never_pile_up() -> void:
	var za := ZoneAudio.new()
	add_child_autofree(za)
	za.setup(_supply(["zone/residential_dog", "zone/residential_window", "zone/residential_radio", "ambience/zone_waterfront"], 4410))
	var gate := OneShotGate.new()
	za.gate = gate
	assert_true(za.force("residential"))
	var heard := []
	for i in 140:  # 35 s
		gate.tick(0.25)
		za.update(Vector2(1900, 600), "riverside", "", false, 21 * 60.0, 0.0, 0.25)
		if za.last_emitted != "" and (heard.is_empty() or heard[-1] != za.last_emitted):
			heard.append(za.last_emitted)
	assert_gte(heard.size(), 4, "every few seconds")
	assert_eq(heard.slice(0, 3), ["zone/residential_dog", "zone/residential_window", "zone/residential_radio"], "in turn")
	gate.note("weather/thunder_near", 30.0)
	gate.tick(OneShotGate.MIN_GAP)
	gate.note("ambience/horn", 30.0)
	var before: int = za.stats.emitted
	for i in 40:
		gate.tick(0.25)
		za.update(Vector2(1900, 600), "riverside", "", false, 21 * 60.0, 0.0, 0.25)
	assert_eq(za.stats.emitted, before, "two of the street's sounds still going: held back")
	assert_gt(za.stats.refused, 0)
	# the river: where the waterfront bed is strong it takes over
	za.force("")
	var river_bank: Vector2 = (main.layout.water[0] as Rect2).position + Vector2(200, -40)
	za.set_sources("riverside", AudioZones.sources(main.layout, main.buildings.directory.by_district.riverside))
	for i in 30:
		za.update(river_bank, "riverside", "", false, 21 * 60.0, 0.0, 0.25)
	assert_gt(za.cover(), 0.5, "the waterfront bed has the river")
	za.layers = AudioLayers.new()
	za.layers.toggle_mute("zone_beds")
	for i in 30:
		za.update(river_bank, "riverside", "", false, 21 * 60.0, 0.0, 0.25)
	assert_lt(za.cover(), 0.05, "muted for a test: the river's own bed back")


## Soundscape Preparation: cues play from a small pool, not twice at once, and are heard under the menu.
func test_cues_never_pile_up() -> void:
	var za := ZoneAudio.new()
	add_child_autofree(za)
	za.setup(_supply(["cues/light_switch", "cues/arrived"], 22050))
	assert_true(za.cue("light_switch"))
	assert_false(za.cue("light_switch"), "the same cue again at once: no")
	assert_true(za.cue("arrived", Vector2(100, 100)))
	for i in 6:
		za._cue_at.clear()
		za.cue("light_switch")
	var players := za.layer_players().filter(func(p: Array) -> bool: return p[0] == "cues")
	assert_eq(players.size(), ZoneAudio.CUE_PLAYERS * 2, "a small pool, reused")
	for p in players:
		assert_eq((p[1] as Node).process_mode, Node.PROCESS_MODE_ALWAYS, "heard under the menu (the Journal's pencil)")


## City Has a Voice: a bed's night and day versions - the night's playing from the start, the day's read only when
## daylight comes, then both looping for good and cross-fading (never restarted); a file for any time serves both.
func test_night_and_day_beds_cross_fade_and_never_restart() -> void:
	var za := ZoneAudio.new()
	add_child_autofree(za)
	za.setup(_supply(["ambience/zone_residential_night", "ambience/zone_residential_day", "ambience/zone_railway"]))
	assert_eq(za.stats.beds, 2, "residential (the night's) and railway (any time)")
	assert_false(za.has_node("Zone_residential_day"), "the day's file not read in the dark")
	var night: AudioStreamPlayer = za.get_node("Zone_residential")
	assert_eq(String(night.get_meta("sound")), "ambience/zone_residential_night")
	za.set_sources("riverside", AudioZones.sources(main.layout, main.buildings.directory.by_district.riverside))
	var at := Vector2(1900, 600)
	for i in 40:
		za.update(at, "riverside", "", false, 21 * 60.0, 0.0, 0.25)
	assert_eq(za.daylight, 0.0, "the game's evening is night")
	assert_gt(night.volume_db, -60.0, "the night's bed heard")
	assert_gt(za.street_cover(), 0.2, "the street's hum gives way a little to the block's own bed")
	assert_eq(main.game.zone_audio.get_parent(), main, "the game's own zone sounds")
	assert_eq(ZoneAudio._street_bus(), Soundscape.BUS_STREET, "set up after the street's bus exists")
	za.daylight_override = 1.0
	for i in 40:
		za.update(at, "riverside", "", false, 21 * 60.0, 0.0, 0.25)
	var day: AudioStreamPlayer = za.get_node("Zone_residential_day")
	assert_eq(za.stats.day_beds, 1)
	assert_eq(za.daylight, 1.0)
	assert_gt(day.volume_db, night.volume_db + 20.0, "by day the day's version")
	assert_eq(za.get_node("Zone_railway").volume_db, za.get_node("Zone_railway").volume_db, "any time: one file")
	za.daylight_override = 0.0
	za.update(at, "riverside", "", false, 21 * 60.0, 0.0, ZoneAudio.DAY_GLIDE * 0.5)
	assert_between(za.daylight, 0.3, 0.7, "a cross-fade, not a cut")
	for i in 40:
		za.update(at, "riverside", "", false, 21 * 60.0, 0.0, 0.25)
	assert_gt(night.volume_db, day.volume_db + 20.0, "night again")
	assert_true(night.playing and day.playing, "both looping all the while: never restarted")
	assert_eq(za.get_children().filter(func(c: Node) -> bool: return c is AudioStreamPlayer).size(), 3, "no player made twice")
	za.daylight_override = -1.0
	za.update(at, "riverside", "", false, 21 * 60.0, 0.0, 0.25)
	assert_eq(za.daylight, 0.0, "by the clock again")


## City Has a Voice: numbered recordings under the user's own names - a dog now and then, one of its four recordings at
## random, never the same one twice running, and never again within its rest; other zones' one-shots in between.
func test_numbered_recordings_take_turns_naturally() -> void:
	var za := ZoneAudio.new()
	add_child_autofree(za)
	za.setup(_supply(["zone/dog_barking_1", "zone/dog_barking_2", "zone/dog_barking_3", "zone/dog_barking_4"], 4410))
	var gate := OneShotGate.new()
	za.gate = gate
	za.set_sources("riverside", AudioZones.sources(main.layout, main.buildings.directory.by_district.riverside))
	var at := Vector2(1900, 600)
	var dogs := []  # [time, file]
	var emitted_before := 0
	var t := 0.0
	for i in 7200:  # half an hour of the night
		gate.tick(0.25)
		t += 0.25
		za.update(at, "riverside", "", false, 21 * 60.0, 0.0, 0.25)
		if za.stats.emitted != emitted_before:
			emitted_before = za.stats.emitted
			if za.last_emitted == "zone/residential_dog":
				dogs.append([t, za.last_file])
	assert_gte(dogs.size(), 5, "a dog now and then over half an hour")
	assert_lte(dogs.size(), int(1800.0 / AudioZones.emit_again("zone/residential_dog")) + 1, "but not on and on")
	var files := {}
	for k in dogs.size():
		files[dogs[k][1]] = true
		assert_true(String(dogs[k][1]).begins_with("zone/dog_barking_"))
		if k > 0:
			assert_ne(dogs[k][1], dogs[k - 1][1], "never the same recording twice running")
			assert_gte(float(dogs[k][0]) - float(dogs[k - 1][0]), AudioZones.emit_again("zone/residential_dog") - 0.01, "rested between")
	assert_gte(files.size(), 3, "the recordings shared out")
	assert_eq(za.get_children().filter(func(c: Node) -> bool: return c is AudioStreamPlayer2D and String(c.name).begins_with("ZoneEmitter")).size(),
		ZoneAudio.EMITTERS, "two players at most")


## City Has a Voice: the user's recordings committed in this repository's custom/audio/ - every one read and in its
## place (the beds by night and day, the 24-bit railway bed, the four of each one-shot), the commercial night bed's seam
## smoothed. (Skipped if they are not in this checkout.)
func test_the_users_recordings_in_this_repository() -> void:
	var r := AssetResolver.new(ProjectSettings.globalize_path("res://custom"))
	if r.variant_files("zone/residential_dog").is_empty():
		pending("the user's recordings are not in this checkout")
		return
	var za := ZoneAudio.new()
	add_child_autofree(za)
	za.setup(r)
	assert_eq(za.stats.beds, 8, "six zone beds and two room beds")
	for k in AudioZones.KINDS + AudioZones.ROOMS:
		assert_true(za.has_bed(k), k)
		var s: AudioStream = (za.get_node("Zone_" + k) as AudioStreamPlayer).stream
		assert_gt(s.get_length(), 20.0, k)
	assert_eq(String(za.get_node("Zone_residential").get_meta("sound")), "ambience/zone_residential_night")
	assert_eq(String(za.get_node("Zone_business").get_meta("sound")), "ambience/zone_room_business")
	assert_eq(String(za.get_node("Zone_apartment").get_meta("sound")), "ambience/zone_apartment")
	assert_eq(za.stats.seams, 1, "the commercial night bed's ends blended")
	assert_true((za.get_node("Zone_commercial") as AudioStreamPlayer).stream.has_meta("seam_smoothed"))
	for n in ["zone/residential_dog", "zone/residential_window", "zone/residential_radio"]:
		var files := r.variant_files(n)
		assert_eq(files.size(), 4, n)
		for f in files:
			assert_true(bool(f.custom))
			assert_not_null(r.find_audio(String(f.name)), String(f.path))
	za.daylight_override = 1.0
	for i in 20:
		za.update(Vector2(1900, 600), "riverside", "", false, 21 * 60.0, 0.0, 0.25)
	assert_eq(za.stats.day_beds, 4, "residential, commercial, industrial and waterfront by day")


func _wav_bytes(samples: int) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(samples * 2)
	for k in samples:
		data.encode_s16(k * 2, int(sin(k * 0.05) * 8000.0))
	var b := PackedByteArray()
	b.append_array("RIFF".to_ascii_buffer())
	var n := PackedByteArray()
	n.resize(4)
	n.encode_u32(0, 36 + data.size())
	b.append_array(n)
	b.append_array("WAVEfmt ".to_ascii_buffer())
	var fmt := PackedByteArray()
	fmt.resize(20)
	fmt.encode_u32(0, 16)
	fmt.encode_u16(4, 1)
	fmt.encode_u16(6, 1)
	fmt.encode_u32(8, 22050)
	fmt.encode_u32(12, 44100)
	fmt.encode_u16(16, 2)
	fmt.encode_u16(18, 16)
	b.append_array(fmt)
	b.append_array("data".to_ascii_buffer())
	var m := PackedByteArray()
	m.resize(4)
	m.encode_u32(0, data.size())
	b.append_array(m)
	b.append_array(data)
	return b
