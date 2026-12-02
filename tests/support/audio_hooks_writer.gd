extends SceneTree
## Writes docs/AUDIO_HOOKS.md - every optional sound the city's audio zones
## and event cues will play once somebody supplies it (AudioZones), and where
## the street's voice lines are listed:
##   godot --headless --path . -s tests/support/audio_hooks_writer.gd
## tests/unit/test_audio_hooks_doc.gd checks the file stays in step.

const OUT := "res://docs/AUDIO_HOOKS.md"
const KIND_TEXT := {
	"bed": "a zone's bed - loops under the street wherever that zone is strong (Ambience level)",
	"room": "a room's bed - loops inside an ordinary room of that kind (Ambience level)",
	"emitter": "a one-shot heard now and then a little way off where that zone is strongest (Ambience level, falls off with distance)",
	"cue": "an event's sound, played when it happens (Effects level)",
}


func _initialize() -> void:
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(render())
	f.close()
	print("wrote ", OUT)
	quit()


static func render() -> String:
	var out: Array[String] = []
	out.append("# Audio hooks - sounds the city is ready for")
	out.append("")
	out.append("Generated from `src/audio/audio_zones.gd` by `tests/support/audio_hooks_writer.gd`; do not edit by hand.")
	out.append("")
	out.append("M016 lays the foundation for the city's sound by place: six outdoor zones (residential, commercial,")
	out.append("industrial, waterfront, nightlife, railway), worked out from each district's own places (the water's")
	out.append("edges, the rails and the El, the clubs and hotels, the open shops, the workshops and sheds, the flats)")
	out.append("and blended at the listener with distance, the hour (quieter after one and after three), indoors or out")
	out.append("and the rain; and two kinds of ordinary room (a business, a home). Nothing is synthesised for these")
	out.append("sounds: a hook with no file is silent and the game plays what it did before (the street's, alley's and")
	out.append("river's beds, the rain, the clubs and rooms are unchanged). City Has a Voice: the user's recordings for the")
	out.append("beds and the residential one-shots are in this repository's `custom/audio/`; the other one-shots and three")
	out.append("cues ship as recordings generated with ElevenLabs (`assets/audio/zone/`, `assets/audio/cues/`); the")
	out.append("status of each, and the exact files, are in `docs/AUDIO_MANIFEST.md`.")
	out.append("")
	out.append("To supply one, put a file named for it in `custom/audio/` - e.g. `custom/audio/ambience/zone_waterfront.ogg`")
	out.append("(`.ogg`, `.wav` or `.mp3`) - next to the exported game or in the project. It is picked up at the next")
	out.append("start; a bed loops over its whole length. A file that cannot be read is skipped with a warning. Several")
	out.append("recordings of one sound are numbered (`zone/residential_dog_1.wav` ... `_12`: one at random, never the same")
	out.append("twice running); a bed may come as `_night` and `_day` versions, cross-faded with the daylight (the game's")
	out.append("nights are night through); a few hooks also take the names the user's recordings carry")
	out.append("(`zone/dog_barking_1.wav`; `AudioVariants.ALIASES`). The user's files always come before those that ship.")
	out.append("")
	out.append("How they sit in the mix: the zone beds and one-shots play through the street's bus, so a room's walls and a")
	out.append("car's body dull them like the street's own bed (glided at the door); they step back under speech with the")
	out.append("rest; a supplied waterfront bed takes over from the river's bed where it is strong; the one-shots keep to the")
	out.append("street's traffic rules (never two starting together, two at most at once) and each rests between turns")
	out.append("(`AudioZones.EMIT_AGAIN`: a dog at most every minute and a half, a whistle every few minutes), a zone's chosen")
	out.append("by its strength where Danny is; the cues play from a small pool. To audition them, see the developer tools' Audio Debug")
	out.append("(`docs/AUDIO_MANIFEST.md`, which lists every sound in the game with what ships and what is a hook).")
	out.append("")
	out.append("The street's short exchanges have their own list of lines to record: `docs/STREET_VOICES.md`.")
	out.append("")
	for kind in ["bed", "room", "emitter", "cue"]:
		out.append("## %s" % {"bed": "Zone beds", "room": "Room beds", "emitter": "Zone one-shots", "cue": "Event cues"}[kind])
		out.append("")
		out.append(KIND_TEXT[kind] + ".")
		out.append("")
		out.append("| File (`custom/audio/...`) | Zone / event | What it is |")
		out.append("| --- | --- | --- |")
		for e in AudioZones.inventory():
			if e.kind == kind:
				out.append("| `%s` | %s | %s |" % [e.name, e.zone, e.use])
		out.append("")
	out.append("Suggested lengths: beds 30-90 s, seamless; one-shots 1-4 s; cues under 2 s. Levels: the game sets them")
	out.append("(beds about -14 to -32 dB by the zone's weight; a WAV bed far quieter than about -26 dB mean is brought part")
	out.append("way up, `BedLevel`); master them at a normal level without limiting.")
	out.append("")
	return "\n".join(out)
