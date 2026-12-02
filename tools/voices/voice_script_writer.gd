extends SceneTree
## M017: writes the cast lines (VoiceCast.script) as JSON for the generation tool:
##   godot --headless --path . -s tools/voices/voice_script_writer.gd -- <out.json>
## Every line the game will play a recording of, with its file name, text, role and voice.


func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://voice_script.json"
	var lines := VoiceCast.script(VoiceCast.layouts())
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"model": VoiceCast.MODEL, "lines": lines}, " "))
	f.close()
	var chars := 0
	for l in lines:
		chars += String(l.text).length()
	print("wrote %d lines, %d characters, to %s" % [lines.size(), chars, out])
	quit()
