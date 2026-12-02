extends "res://tests/support/city_test.gd"
## Soundscape Preparation: the Audio Debug in the developer tools - every
## sound listed with what is there and playable from the menu (on its own
## volume level, with the world paused); a hook with no file says where it
## goes; a file put in custom/audio/ is seen and heard; layers muted or heard
## alone, the whole-level ones by their bus, and back to the normal mix with
## the player's own settings kept; a zone heard wherever Danny stands, and the
## place where a zone is strongest; the readout; the list written to a file.

var _tmp := ""


func after_each() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Effects"), false)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Engine"), false)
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


func AD() -> AudioDebug:
	return main.game.audio_debug


func _category(name: String) -> Dictionary:
	for c in main.game.dev.menu_list():
		if c.name == name:
			return c
	return {}


func test_every_sound_on_the_developer_tools_pages() -> void:
	for want in ["Sound: what is there", "Sound: mute a layer", "Sound: hear one layer alone", "Sound: the zones",
			"Hear: music and voices", "Hear: zone hooks", "Hear: street voices", "Hear: card players' taunts"]:
		assert_false(_category(want).is_empty(), want)
	var rows := 0
	var waiting := 0
	for c in main.game.dev.menu_list():
		if String(c.name).begins_with("Hear:"):
			rows += (c.tools as Array).size()
			for t in c.tools:
				if String(t.name).ends_with("- no file"):
					waiting += 1
	assert_eq(rows, AudioCatalogue.entries().size(), "every sound once")
	assert_eq(waiting, AudioCatalogue.summary(main.resolver)["no file"], "the hooks shown waiting for a file")
	var generated := AudioCatalogue.entries().filter(func(e: Dictionary) -> bool:
		return AudioCatalogue.generated(String(e.name)) and AssetResolver.audio_fallback_path(String(e.name)) != "").size()
	assert_eq(AudioCatalogue.summary(main.resolver).generated, generated, "the generated ones ship")
	assert_gt(generated, AudioCatalogue.GENERATED.size(), "M017: the townsfolk's voices too")
	assert_string_contains(main.game.dev.run("audio_count").text, "hooks with no file yet")


func test_listening_with_the_menu_open() -> void:
	main.modals.open_menu(true)
	var out: Dictionary = main.game.dev.run("audio_hear_ambience/street_night")
	assert_string_contains(String(out.text), "Playing ambience/street_night - the template that ships")
	assert_false(bool(out.close), "the menu stays open")
	assert_true(AD().player.playing, "heard with the world paused under the menu")
	assert_eq(AD().player.process_mode, Node.PROCESS_MODE_ALWAYS)
	assert_eq(AD().player.bus, "Ambience", "on its own volume level")
	assert_eq(AD().previewing, "ambience/street_night")
	assert_string_contains(String(main.game.dev.run("audio_hear_ambience/zone_waterfront").text), "no file yet")
	assert_false(AD().player.playing, "a hook with no file: silence")
	main.game.dev.run("audio_hear_voice/augie_greeting")
	assert_eq(AD().player.bus, "Voice")
	assert_string_contains(String(main.game.dev.run("audio_hear_voice/street/about_curious_1_1").text), "generated with ElevenLabs")
	assert_string_contains(String(main.game.dev.run("audio_hear_voice/poker/irv_fold_1").text), "custom/audio/voice/poker/irv_fold_1.ogg")
	main.game.dev.run("audio_hear_music/copper_owl_jazz")
	assert_string_contains(String(main.game.dev.run("audio_stop").text), "Stopped music/copper_owl_jazz")
	assert_false(AD().player.playing)
	main.modals.open_menu(false)


func test_a_file_in_custom_audio_is_seen_and_heard() -> void:
	_tmp = OS.get_user_data_dir().path_join("dbg_%d" % Time.get_ticks_usec())
	var root := _tmp.path_join("custom")
	DirAccess.make_dir_recursive_absolute(root.path_join("audio/ambience"))
	var f := FileAccess.open(root.path_join("audio/ambience/zone_nightlife.wav"), FileAccess.WRITE)
	f.store_buffer(_wav_bytes(44100))
	f.close()
	main.resolver.override_root = root
	var row := ""
	for t in _category("Hear: zone hooks").tools:
		if t.id == "audio_hear_ambience/zone_nightlife":
			row = t.name
	assert_string_contains(row, "custom (next start)", "seen at once; in the game from the next start")
	var text := String(main.game.dev.run("audio_hear_ambience/zone_nightlife").text)
	assert_string_contains(text, "your file custom/audio/ambience/zone_nightlife.wav")
	assert_string_contains(text, "looping")
	assert_true(AD().player.playing)
	var blended := LoopSeam.FADE if AD().player.stream.has_meta("seam_smoothed") else 0.0  # (City Has a Voice: as the game plays it)
	assert_almost_eq(AD().player.stream.get_length(), 2.0 - blended, 0.05, "the file on disk now")
	assert_string_contains(AD().summary_text(), "1 new since the game started")
	var path := AD().write_status("user://test_audio_status.md")
	assert_ne(path, "")
	var list := FileAccess.get_file_as_string("user://test_audio_status.md")
	assert_string_contains(list, "| `ambience/zone_nightlife` |")
	assert_string_contains(list, "custom file (next start)")
	DirAccess.remove_absolute(path)
	AD().stop_preview()


func test_muting_hearing_alone_and_the_normal_mix() -> void:
	walker().place(Vector2(1900, 600), 0.0)
	await wait_physics_frames(30)
	var bed: AudioStreamPlayer = main.soundscape.beds.street
	var heard := bed.volume_db
	assert_gt(heard, -60.0, "the street's bed heard")
	main.game.dev.run("audio_mute_street_beds")
	assert_eq(bed.volume_db, -80.0, "at once")
	await wait_physics_frames(3)
	assert_eq(bed.volume_db, -80.0, "and kept so")
	assert_true(_category("Sound: mute a layer").tools.any(func(t: Dictionary) -> bool: return t.name == "Unmute: Street beds   (muted)"))
	main.game.dev.run("audio_mute_street_beds")
	await wait_physics_frames(3)
	assert_almost_eq(bed.volume_db, heard, 1.0, "heard again as before")
	# one layer alone: the rest silent, the whole-level layers by their bus
	var fx := AudioServer.get_bus_index("Effects")
	var engine := AudioServer.get_bus_index("Engine")
	main.game.dev.run("audio_solo_club_room")
	await wait_physics_frames(3)
	assert_eq(bed.volume_db, -80.0)
	assert_gt(main.soundscape.crowd.volume_db, -60.0, "the club's room through its walls")
	assert_true(AudioServer.is_bus_mute(fx), "the Effects level silent")
	assert_true(AudioServer.is_bus_mute(engine))
	assert_true(_category("Sound: hear one layer alone").tools.any(func(t: Dictionary) -> bool:
		return t.name == "Everything again (now alone: The club's room)"))
	main.game.dev.run("audio_solo_cues")
	assert_false(AudioServer.is_bus_mute(fx), "the cues alone: their level open")
	# back to normal
	assert_string_contains(String(main.game.dev.run("audio_normal").text), "normal mix")
	await wait_physics_frames(3)
	assert_almost_eq(bed.volume_db, heard, 1.0)
	assert_false(AudioServer.is_bus_mute(fx))
	assert_false(AudioServer.is_bus_mute(engine))
	assert_true(AD().layers.is_normal())


func test_the_players_own_settings_are_kept() -> void:
	var fx := AudioServer.get_bus_index("Effects")
	main.game.dev.run("audio_mute_effects")
	assert_true(AudioServer.is_bus_mute(fx))
	main.settings.set_volume("Music", 0.5)  # (the Sound page used meanwhile: it sets every level again)
	await wait_frames(2)
	assert_true(AudioServer.is_bus_mute(fx), "the test's mute holds")
	main.game.dev.run("audio_normal")
	assert_false(AudioServer.is_bus_mute(fx))
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), linear_to_db(0.5), 0.01,
		"his Music level as he set it")
	main.settings.set_muted("Effects", true)
	main.game.dev.run("audio_mute_effects")
	main.game.dev.run("audio_normal")
	assert_true(AudioServer.is_bus_mute(fx), "his own mute stands after the test")
	main.settings.set_muted("Effects", false)
	assert_false(AudioServer.is_bus_mute(fx))


func test_a_zone_heard_here_and_where_it_is_strongest() -> void:
	walker().place(Vector2(1900, 600), 0.0)
	await wait_physics_frames(5)
	var text := String(main.game.dev.run("audio_zone_industrial").text)
	assert_string_contains(text, "ambience/zone_industrial (no file)")
	await wait_physics_frames(5)
	assert_eq(main.game.zone_audio.forced, "industrial")
	assert_eq(float(main.game.zone_audio.weights.industrial), 1.0, "at full strength in the ward")
	assert_eq(float(main.game.zone_audio.weights.residential), 0.0)
	main.game.dev.run("audio_zone_off")
	await wait_physics_frames(25)
	assert_eq(main.game.zone_audio.forced, "")
	assert_lt(float(main.game.zone_audio.weights.industrial), 0.5, "the ward as it is")
	var spot := AD().zone_spot("waterfront")
	assert_false(spot.is_empty())
	main.game.dev.run("audio_go_waterfront")
	await wait_physics_frames(25)
	assert_lt(walker().global_position.distance_to(spot.pos), 2.0, "taken there")
	assert_gt(float(main.game.zone_audio.weights.waterfront), 0.5, "by the water")
	for k in AudioZones.KINDS:
		assert_false(AD().zone_spot(k).is_empty(), "somewhere in the city: " + k)


func test_the_readout() -> void:
	walker().place(Vector2(1900, 600), 0.0)
	main.game.dev.run("audio_readout")
	assert_true(AD().readout_on())
	assert_string_contains(_category("Sound: what is there").tools[0].name, "Hide")
	await wait_physics_frames(25)
	var text := AD().view.label.text
	assert_string_contains(text, "SOUND - THE NORMAL MIX")
	assert_string_contains(text, "Levels (dB):")
	assert_string_contains(text, "ambience/street_night")
	assert_string_contains(text, "Zones here:")
	main.game.dev.run("audio_mute_street_beds")
	await wait_physics_frames(25)
	assert_string_contains(AD().view.label.text, "Street beds [MUTED]")
	main.game.dev.run("audio_readout")
	assert_false(AD().readout_on())


func test_the_river_bed_gives_way_to_a_waterfront_bed() -> void:
	walker().place(Vector2(1900, 600), 0.0)
	await wait_physics_frames(10)
	var river: AudioStreamPlayer = main.soundscape.beds.river
	main.soundscape.river_cover = 0.0
	main.soundscape._apply()
	var full := river.volume_db
	main.soundscape.river_cover = 0.5
	main.soundscape._apply()
	if full > -60.0:
		assert_almost_eq(river.volume_db, full - 6.02, 0.1, "half taken over: 6 dB down")
	main.soundscape.river_cover = 1.0
	main.soundscape._apply()
	assert_eq(river.volume_db, -80.0, "fully taken over")
	assert_eq(main.game.zone_audio.cover(), 0.0, "nothing supplied: the river's bed as ever")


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
