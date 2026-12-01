extends "res://tests/support/city_test.gd"
## M016 the zones' sounds in the game: with no files supplied nothing plays
## and nothing complains (the night goes on, cues return quietly); with a
## file the user supplies for a zone, its bed plays, louder where that zone is
## strong, quieter indoors; the game's own listener runs it every frame.

var _tmp := ""


func after_each() -> void:
	super()
	if _tmp != "":
		var d := _tmp.path_join("audio/ambience")
		for f in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(f))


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
