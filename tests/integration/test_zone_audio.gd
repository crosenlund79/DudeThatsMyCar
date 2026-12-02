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
	assert_eq(za.stats.beds, 0, "no zone files ship")
	walker().place(Vector2(1900, 600), 0.0)
	await wait_physics_frames(40)
	assert_false(za.weights.is_empty(), "the listener's zones worked out")
	assert_gt(float(za.weights.residential) + float(za.weights.commercial) + float(za.weights.nightlife), 0.3)
	assert_false(za.cue("cab_away", walker().global_position), "a cue nobody recorded: nothing, quietly")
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
