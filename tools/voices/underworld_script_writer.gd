extends SceneTree
## M019: the underworld's recorded lines (UnderworldTalk.VOICED, their spoken words) as a
## script for tools/voices/generate_lines.py:
##   godot --headless --path . -s tools/voices/underworld_script_writer.gd -- <out.json>


func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://underworld_script.json"
	var r := Rackets.new()
	var conv := Conversations.new(r)
	var talk := conv.underworld()
	var lines := []
	var seen := {}
	for who in UnderworldTalk.VOICED:
		for step in UnderworldTalk.VOICED[who]:
			r.money = 100000
			var page := talk.say(who, step, {"night": 1, "minute": 1300.0})
			var text := UnderworldTalk.spoken(String(page.get("text", "")))
			var file := UnderworldTalk.voice_file(who, String(page.get("text", "")))
			if text == "" or seen.has(file):
				continue
			seen[file] = true
			lines.append({"file": file, "text": text, "role": who, "voice": UnderworldTalk.VOICES[who][0], "gender": "", "source": "M019 %s %s" % [who, step]})
	for t in UnderworldTalk.MADAM_LINES:
		lines.append({"file": "house/madam_" + VoiceCast.slug(t).substr(0, 24), "text": t, "role": "odette",
			"voice": UnderworldTalk.VOICES.odette[0], "gender": "f", "source": "M019 the madam through the office door"})
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"model": VoiceCast.MODEL, "lines": lines}, " "))
	f.close()
	var chars := 0
	for l in lines:
		chars += String(l.text).length()
	print("wrote %d lines, %d characters, to %s" % [lines.size(), chars, out])
	quit()
