extends GutTest
## M017: who speaks with which voice (pure) - the five established character
## voices exactly, the townsfolk pool by sex, every cast line shipped as a
## recording, a recording only from someone it fits, Augie's hellos word for
## word as his page says them, file names that follow the text.


func test_the_established_voices_are_kept_exactly() -> void:
	assert_eq(VoiceCast.CHARACTERS, {"danny": "6fWIqx8LhfF4dga0Rcjh", "rourke": "DiAI4FeM1yynN0W9Ems0",
		"augie": "vdrfprs7rlxmbCHQ3A06", "eddie": "4GYbwpr5Ndt2VxEypJ9o", "bird": "lhZ2y2xXabTTF2I4CUxc"})
	assert_eq(VoiceCast.SAVED, {"miller": "v35eKafjnDKMrFqUAj82", "ada": "ral6VzPRIbrGHUj22BzM", "eli": "la3ZAVeXlCQswvU4CJLE"})
	for role in VoiceCast.POOL:
		assert_false(VoiceCast.CHARACTERS.values().has(VoiceCast.POOL[role][0]), "no townsfolk with a character's voice: " + role)
		assert_false(VoiceCast.SAVED.values().has(VoiceCast.POOL[role][0]), role)
	assert_eq(VoiceCast.MODEL, "eleven_multilingual_v2", "a model named, never a default")


func test_every_cast_line_ships_and_named_people_keep_their_voices() -> void:
	var lines := VoiceCast.script(VoiceCast.layouts())
	assert_gt(lines.size(), 150)
	var files := {}
	for l in lines:
		assert_false(files.has(l.file), "one line a file: " + l.file)
		files[l.file] = true
		assert_ne(AssetResolver.audio_fallback_path(l.file), "", "recorded and shipped: %s (\"%s\")" % [l.file, l.text])
		assert_eq(l.voice, VoiceCast.voice_of_role(l.role))
		if String(l.file).begins_with("voice/augie/"):
			assert_eq(l.voice, VoiceCast.CHARACTERS.augie, "Augie in his own voice")
		elif l.role == "danny":
			assert_eq(l.voice, VoiceCast.CHARACTERS.danny)
		else:
			assert_true(VoiceCast.POOL.has(l.role), "townsfolk from the pool: " + l.file)
	for e in ExchangeBook.EXCHANGES:
		if String(e.id).begins_with("greet.respect") or String(e.id).begins_with("greet.compete"):
			for i in (e.lines as Array).size():
				if e.lines[i][0] == "a":
					assert_eq(VoiceCast.exchange_role(e, i), "", "Lefty has no voice yet: his lines stay text")


func test_the_regulars_by_their_look() -> void:
	assert_eq(VoiceCast.gender_of_role(VoiceCast.role_of_local({"look": "characters/lady"})), "f")
	assert_eq(VoiceCast.gender_of_role(VoiceCast.role_of_local({"look": "characters/patron_woman", "group": "paradise"})), "f")
	assert_eq(VoiceCast.role_of_local({"look": "characters/patron_man", "kind": "drunk"}), "old_man")
	assert_eq(VoiceCast.role_of_local({"look": "characters/worker", "lines": ["Extra! Extra! Council fight at City Hall!"]}), "young_man")
	assert_eq(VoiceCast.role_of_local({"look": "characters/foreman"}), "worker")
	for l in VoiceCast.layouts():
		for spec in (l as DistrictLayout).locals:
			var g := VoiceCast.gender_of_role(VoiceCast.role_of_local(spec))
			assert_eq(g, VoiceCast.gender_of_look(String(spec.get("look", ""))), "a regular's voice fits their look")


func test_an_exchange_fits_the_two_who_say_it() -> void:
	var e: Dictionary = ExchangeBook.EXCHANGES.filter(func(x: Dictionary) -> bool: return x.id == "about.curious.1")[0]
	assert_eq(VoiceCast.exchange_fit(e, "f", "m"), 2)
	assert_eq(VoiceCast.exchange_fit(e, "m", "f"), 0)
	assert_eq(VoiceCast.exchange_fit(e, "m", "m"), 1)
	assert_eq(VoiceCast.exchange_role(e, 0), "young_woman")


func test_augies_hellos_are_his_page_word_for_word() -> void:
	var source := FileAccess.get_file_as_string("res://src/economy/conversations.gd")
	for t in VoiceCast.AUGIE_HELLOS:
		assert_true(source.contains("\"%s\"" % t), "Conversations says: " + t)


func test_reactions_by_sex() -> void:
	for kind in ["gunfire", "near_miss"]:
		for g in ["m", "f"]:
			for roll in [0.0, 0.5, 0.99]:
				var r := VoiceCast.reaction(kind, g, roll)
				assert_eq(VoiceCast.gender_of_role(r[1]), g, "%s %s: %s" % [kind, g, r[0]])


func test_file_names_follow_the_words() -> void:
	assert_eq(VoiceCast.slug("Hot chestnuts! A nickel a bag!"), "hot_chestnuts_a_nickel_a_bag")
	assert_eq(VoiceCast.slug("I'm not drunk. I'm *celebrating*."), "i_m_not_drunk_i_m_celebrating")
	assert_eq(VoiceCast.town_name("Get down!"), "voice/town/get_down")
	assert_lte(VoiceCast.slug("The alderman wants every vote counted. Twice, if need be.").length(), 48)
