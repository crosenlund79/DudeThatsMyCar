extends GutTest
## Soundscape Preparation: every sound the game knows, in one list - the
## shipped templates and recordings, the hooks (zones, cues, street voices,
## taunts) - and what is there for each: shipped, supplied in custom/audio/,
## unreadable, new since the start, or a hook with no file.

var _tmp := ""


func after_each() -> void:
	if _tmp != "":
		_wipe(_tmp)
		_tmp = ""


func _wipe(dir: String) -> void:
	for d in DirAccess.get_directories_at(dir):
		_wipe(dir.path_join(d))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


func test_every_sound_once_in_a_group() -> void:
	var names := {}
	var groups := AudioCatalogue.GROUPS.map(func(g: Array) -> String: return g[0])
	for e in AudioCatalogue.entries():
		assert_false(names.has(e.name), "once: " + e.name)
		names[e.name] = true
		assert_true(groups.has(e.group), e.name)
		assert_true(e.bus in AudioSettings.BUSES, "%s on a volume level (%s)" % [e.name, e.bus])
		assert_ne(String(e.use), "", e.name)
	for n in AssetCatalog.AUDIO:
		assert_true(names.has(n), "shipped: " + n)
	for e in AudioZones.inventory():
		assert_true(names.has(e.name), "zone hook: " + e.name)
	for l in ExchangeBook.all_lines():
		assert_true(names.has(l.voice), "street voice: " + l.voice)
	var taunts := 0
	for e in AudioCatalogue.entries():
		if e.group == "poker_taunts":
			taunts += 1
			assert_true(String(e.name).begins_with("voice/poker/"))
	assert_gt(taunts, 20)


func test_what_ships() -> void:
	var r := AssetResolver.new(OS.get_user_data_dir().path_join("no_custom_%d" % Time.get_ticks_usec()))
	var shipped := 0
	for e in AudioCatalogue.entries():
		var s := AudioCatalogue.status(e, r)
		match String(e.kind):
			"template":
				assert_eq(s.word, "template", e.name)
			"recording":
				assert_eq(s.word, "recording", e.name)
			"hook":
				if AudioCatalogue.generated(String(e.name)) and AssetResolver.audio_fallback_path(String(e.name)) != "":
					assert_eq(s.word, "generated", e.name + ": ships a recording generated with ElevenLabs")
					shipped += 1
				else:
					assert_eq(s.word, "no file", e.name + ": a hook ships with no file")
	for name in AudioCatalogue.GENERATED:
		assert_ne(AssetResolver.audio_fallback_path(name), "", "generated and shipped: " + name)
	var sum := AudioCatalogue.summary(r)
	assert_eq(sum.sounds, AudioCatalogue.entries().size())
	assert_eq(sum.recording, AudioCatalogue.RECORDINGS.size())
	assert_eq(sum.generated, shipped)
	assert_eq(sum["no file"] + sum.generated, sum.hooks)
	assert_eq(sum.custom, 0)


func test_a_custom_file_is_seen_and_a_bad_one_too() -> void:
	_tmp = OS.get_user_data_dir().path_join("catalogue_%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(_tmp.path_join("audio/ambience"))
	DirAccess.make_dir_recursive_absolute(_tmp.path_join("audio/zone"))
	var r := AssetResolver.new(_tmp)
	assert_null(r.find_audio("ambience/zone_waterfront"), "looked for at the start: nothing")
	_write(_tmp.path_join("audio/ambience/zone_waterfront.wav"), _wav_bytes(2205))
	_write(_tmp.path_join("audio/ambience/street_night.wav"), _wav_bytes(2205))
	var bad := FileAccess.open(_tmp.path_join("audio/zone/residential_dog.ogg"), FileAccess.WRITE)
	bad.store_string("not a sound")
	bad.close()
	var zone := AudioCatalogue.find("ambience/zone_waterfront")
	assert_eq(AudioCatalogue.status(zone, r).word, "custom (next start)", "arrived after the game looked")
	assert_eq(AudioCatalogue.status(AudioCatalogue.find("ambience/street_night"), r).word, "custom", "a template replaced")
	assert_eq(AudioCatalogue.status(AudioCatalogue.find("zone/residential_dog"), r).word, "unreadable")
	assert_not_null(r.fresh_audio("ambience/zone_waterfront"), "but heard fresh from disk at once")
	assert_eq(AudioCatalogue.status(zone, AssetResolver.new(_tmp)).word, "custom", "a new start: in use")
	assert_true(AssetResolver.new(_tmp).find_audio("ambience/zone_waterfront") != null)


## City Has a Voice: a zone sound's numbered variations, night / day versions and aliases are found and listed; the user's
## files come before the ones that ship, which are not used for that sound at all.
func test_variations_versions_and_aliases() -> void:
	_tmp = OS.get_user_data_dir().path_join("catalogue_%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(_tmp.path_join("audio/ambience"))
	DirAccess.make_dir_recursive_absolute(_tmp.path_join("audio/zone"))
	for n in ["zone/dog_barking_1", "zone/dog_barking_3", "ambience/zone_commercial_night", "ambience/zone_commercial_day",
			"ambience/zone_apartment", "zone/industrial_steam_2"]:
		_write(_tmp.path_join("audio/%s.wav" % n), _wav_bytes(2205))
	var r := AssetResolver.new(_tmp)
	var dog := r.variant_files("zone/residential_dog")
	assert_eq(dog.map(func(f: Dictionary) -> String: return f.name), ["zone/dog_barking_1", "zone/dog_barking_3"],
		"an alias, numbered, gaps allowed")
	assert_true(dog.all(func(f: Dictionary) -> bool: return bool(f.custom)))
	var bed := r.variant_files("ambience/zone_commercial")
	assert_eq(bed.map(func(f: Dictionary) -> String: return f.time), ["night", "day"])
	assert_eq(r.variant_files("ambience/room_apartment").size(), 1, "the user's name for the home's bed")
	var steam := r.variant_files("zone/industrial_steam")
	assert_eq(steam.size(), 1, "the user's file only: the generated one that ships is not used for it")
	assert_true(bool(steam[0].custom))
	var st := AudioCatalogue.status(AudioCatalogue.find("zone/residential_dog"), r)
	assert_eq(st.word, "custom")
	assert_eq((st.files as Array).size(), 2)
	assert_eq(AudioCatalogue.status(AudioCatalogue.find("zone/railway_whistle"), r).word, "generated", "nothing of the user's: it ships")
	var cell := AudioManifest.files_cell(AudioCatalogue.find("ambience/zone_commercial"), r)
	assert_string_contains(cell, "2 variations")
	assert_string_contains(cell, "zone_commercial_night.wav` (user's recording, night)")
	assert_string_contains(AudioManifest.files_cell(AudioCatalogue.find("zone/railway_whistle"), r),
		"`assets/audio/zone/railway_whistle.ogg` (ElevenLabs, any time)")


func test_fresh_copies_loop_only_when_asked() -> void:
	var r := AssetResolver.new(OS.get_user_data_dir().path_join("no_custom_%d" % Time.get_ticks_usec()))
	var shared := r.get_audio("ambience/street_night", true)
	var once := r.fresh_audio("ambience/street_night", false)
	assert_not_null(once)
	assert_ne(once, shared, "a copy: the game's own stream untouched")
	assert_false(bool(once.get("loop")))
	assert_true(bool(shared.get("loop")), "the game's still loops")
	assert_true(bool(r.fresh_audio("ambience/street_night", true).get("loop")))
	assert_null(r.fresh_audio("ambience/zone_waterfront"), "a hook: nothing, quietly")


func test_formats_and_overlaps_explained() -> void:
	assert_string_contains(AudioCatalogue.format_of(AudioCatalogue.find("ambience/zone_waterfront")), "seamless")
	assert_string_contains(AudioCatalogue.format_of(AudioCatalogue.find("zone/waterfront_horn")), "mono")
	assert_string_contains(String(AudioCatalogue.find("ambience/zone_waterfront").overlap), "ambience/river")
	for n in AudioCatalogue.OVERLAPS:
		assert_false(AudioCatalogue.find(n).is_empty(), "an overlap note for a real sound: " + n)


func _write(path: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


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
