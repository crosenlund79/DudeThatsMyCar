class_name AudioManifest
extends RefCounted
## Soundscape Preparation: the list of every sound the game knows
## (AudioCatalogue) as Markdown - docs/AUDIO_MANIFEST.md (written by
## tests/support/audio_manifest_writer.gd) and, from the developer tools, the
## same list with what is in custom/audio/ on this machine now
## (`render(resolver)`).
## City Has a Voice: docs/AUDIO_MANIFEST.md is written with the files
## committed in this repository's custom/audio/ (the user's recordings) as
## well as what ships, and lists for each zone sound the exact files that
## supply it - their source (the user's recording, ElevenLabs, a template),
## their time (night, day or any) and how many variations - the ElevenLabs
## generation record, and the soundscape's known limitations.

const STATUS_TEXT := {
	"template": "template",
	"recording": "user's recording",
	"generated": "generated (ElevenLabs)",
	"no file": "**hook - no file**",
	"custom": "**custom file**",
	"custom (next start)": "**custom file (next start)**",
	"unreadable": "**custom file cannot be played**",
}
const GENERATION_LOG := "res://assets/audio/_inbox/elevenlabs/generation_log.json"


## The manifest. With `resolver`, the status of each sound with that
## resolver's custom/audio/ folder (`stamped`: when and from where, for the
## developer tools' copy); without, what ships with the game alone.
static func render(resolver: AssetResolver = null, stamped := true) -> String:
	var live := resolver != null
	var files_from := resolver if live else AssetResolver.new(OS.get_user_data_dir().path_join("no_custom_for_the_manifest"))
	var out: Array[String] = []
	var all := AudioCatalogue.entries()
	out.append("# Audio manifest - every sound the game knows")
	out.append("")
	if live and stamped:
		out.append("Written by the developer tools (Sound: what is there) on %s, from `%s`." % [
			Time.get_datetime_string_from_system(false, true), resolver.override_root.path_join(AssetResolver.AUDIO_DIR)])
	elif live:
		out.append("Generated from `src/audio/audio_catalogue.gd` (which reads `AssetCatalog.AUDIO`, `AudioZones`, `ExchangeBook`")
		out.append("and `PokerTaunts`) and the files in this repository - what ships in `assets/audio/` and the user's recordings")
		out.append("committed in `custom/audio/` - by `tests/support/audio_manifest_writer.gd`; do not edit by hand. The developer")
		out.append("tools write the same list with what is in the `custom/audio/` folder the game is using.")
	else:
		out.append("Generated from `src/audio/audio_catalogue.gd` (which reads `AssetCatalog.AUDIO`, `AudioZones`, `ExchangeBook`")
		out.append("and `PokerTaunts`); the status column says what ships with the game.")
	out.append("")
	out.append("## Supplying a sound")
	out.append("")
	out.append("- Put a file named after the sound in `custom/audio/` - e.g. `custom/audio/ambience/zone_waterfront.ogg` - in the")
	out.append("  project, or in a `custom/audio/` folder next to the exported game (Windows / Linux). It is read when the game")
	out.append("  starts: restart after adding or changing a file. Nothing else to change: no code, no import.")
	out.append("- Formats: OGG Vorbis (preferred), WAV (PCM) or MP3. If two exist for one sound, `.ogg` wins, then `.wav`, then `.mp3`.")
	out.append("  A file that cannot be read is skipped with a warning and the shipped sound (or silence, for a hook) is heard.")
	out.append("- Several recordings of one zone sound (a bed, a one-shot, a cue): number them - `zone/residential_dog_1.wav` ...")
	out.append("  `_12` (gaps allowed). The game")
	out.append("  picks one at random each time and never the same one twice running. The plain name (`residential_dog.wav`)")
	out.append("  counts as one more.")
	out.append("- Night and day: `ambience/zone_residential_night.wav` and `ambience/zone_residential_day.wav` (each may be numbered")
	out.append("  too). A file with neither is for any time; with only one of them, it is heard at both. The beds cross-fade")
	out.append("  with the daylight (`AudioZones.daylight`): M018's clock runs the whole day, so the day's beds play from dawn to dusk.")
	out.append("- Other names: a few hooks also take the names recordings were made under (`AudioVariants.ALIASES`), shown as")
	out.append("  *Also* below - e.g. `zone/dog_barking_1.wav` serves `zone/residential_dog`.")
	out.append("- Your files in `custom/audio/` always come first: when any of them supplies a sound, nothing that ships is used")
	out.append("  for it.")
	out.append("- A *template* is a synthesised placeholder: your file replaces it. A *user's recording* ships under its own name")
	out.append("  (the originals stay untouched in `assets/audio/_inbox/`); a file in `custom/audio/` replaces it the same way.")
	out.append("  *Generated (ElevenLabs)* ships under its own name too (originals, prompts and credits in")
	out.append("  `assets/audio/_inbox/elevenlabs/`). A *hook* is wired into the game and silent until a file exists.")
	out.append("- Loops repeat over the whole file: make them seamless, with no silence at either end (a WAV bed whose ends do")
	out.append("  not meet is blended over half a second where it is played: `LoopSeam`). One-shots: trim the silence at the")
	out.append("  start. One-shots heard from a place in the street are best mono (the game places them).")
	out.append("- Levels: the game sets each sound's level, its fall-off and its muffling indoors; master at a normal, even level")
	out.append("  (peaks about -1 dBFS, no heavy limiting) and let the Audio Debug's readout show how it sits in the mix. Quiet")
	out.append("  recordings are never raised; a few loud one-shots are trimmed (`AudioZones.TRIM_DB`).")
	out.append("- Volume levels: each sound plays on one of the player's levels (Music, Ambience, Effects, Voice, Engine; and")
	out.append("  Master over all) and follows its setting.")
	out.append("- Listening: switch the developer tools on (Esc > Developer tools) - the *Hear:* pages play any sound as its")
	out.append("  file is now on disk (no restart needed to audition a replacement), each numbered variation and day / night")
	out.append("  version on its own; *Sound: the zones* puts a zone around Danny and switches the beds between night and day;")
	out.append("  *Sound: mute a layer* / *hear one layer alone* and the on-screen readout isolate what you are working on;")
	out.append("  *Back to the normal mix* undoes it all.")
	out.append("")
	out.append("## Summary")
	out.append("")
	var counts := {}
	for e in all:
		var w := _word(e, resolver)
		counts[w] = int(counts.get(w, 0)) + 1
	out.append("%d sounds in %d groups:" % [all.size(), AudioCatalogue.GROUPS.size()])
	for w in ["template", "recording", "generated", "no file", "custom", "custom (next start)", "unreadable"]:
		if counts.has(w):
			out.append("- %s: %d" % [STATUS_TEXT[w].replace("*", ""), counts[w]])
	out.append("")
	for g in AudioCatalogue.GROUPS:
		var rows := all.filter(func(e: Dictionary) -> bool: return e.group == g[0])
		if rows.is_empty():
			continue
		var with_files := String(g[0]) in ["zone_beds", "zone_oneshots", "cues"]
		out.append("## %s" % g[1])
		out.append("")
		if with_files:
			out.append("| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | Files in use (source, time) | What it is |")
			out.append("| --- | --- | --- | --- | --- | --- |")
		else:
			out.append("| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | What it is |")
			out.append("| --- | --- | --- | --- | --- |")
		for e in rows:
			var plays := "loop" if e.loop else "one-shot"
			if e.positional:
				plays += ", from a place" + ("" if e.loop else " (mono)")
			var what := String(e.use).replace("|", "/")
			if String(e.overlap) != "":
				what += " **Overlap:** " + String(e.overlap)
			var aliases: Array = (AudioVariants.ALIASES.get(String(e.name), []) as Array)
			if not aliases.is_empty():
				what += " *Also:* " + ", ".join(aliases.map(func(a: String) -> String: return "`%s`" % a))
			if with_files:
				out.append("| `%s` | %s | %s | %s | %s | %s |" % [e.name, plays, e.bus, STATUS_TEXT[_word(e, resolver)],
					files_cell(e, files_from), what])
			else:
				out.append("| `%s` | %s | %s | %s | %s |" % [e.name, plays, e.bus, STATUS_TEXT[_word(e, resolver)], what])
		out.append("")
	out.append_array(_generated_section())
	out.append_array(_limitations())
	return "\n".join(out)


## The files that supply a sound, with their source and time - "none" for a hook waiting.
static func files_cell(e: Dictionary, resolver: AssetResolver) -> String:
	var files: Array = AudioCatalogue.status(e, resolver).files
	if files.is_empty():
		return "none"
	var parts := []
	for f in files:
		var source := "user's recording" if bool(f.custom) else ("ElevenLabs" if String(e.name) in AudioCatalogue.GENERATED else (
			"template" if String(f.path).get_file().begins_with("template_") else "recording"))
		var time: String = {"": "any time", "night": "night", "day": "day"}[String(f.time)]
		var flag := "" if bool(f.get("readable", true)) else ", CANNOT BE PLAYED"
		parts.append("`%s` (%s, %s%s)" % [short_path(String(f.path)), source, time, flag])
	var head := "%d variations: " % files.size() if files.size() > 1 else ""
	return head + "<br>".join(parts)


## A file's path from the project's root (custom/... or assets/...).
static func short_path(path: String) -> String:
	if path.begins_with("res://"):
		return path.trim_prefix("res://")
	var i := path.find("custom/")
	return path.substr(i) if i >= 0 else path


static func _generated_section() -> Array[String]:
	var out: Array[String] = []
	out.append("## Generated with ElevenLabs")
	out.append("")
	out.append("Sound effects for hooks that had no recording, made with the ElevenLabs sound-generation API (one candidate each;")
	out.append("a second only where the first could not be used). The originals (MP3, 44.1 kHz) and their record are in")
	out.append("`assets/audio/_inbox/elevenlabs/` (not imported by Godot); the game plays mono OGG copies with the leading silence")
	out.append("trimmed, under `assets/audio/zone/` and `assets/audio/cues/`. Credits are as ElevenLabs reported for each request.")
	out.append("")
	if not FileAccess.file_exists(GENERATION_LOG):
		out.append("(The generation record `%s` is missing.)" % GENERATION_LOG.trim_prefix("res://"))
		out.append("")
		return out
	var record: Variant = JSON.parse_string(FileAccess.get_file_as_string(GENERATION_LOG))
	if not record is Dictionary:
		out.append("(The generation record cannot be read.)")
		out.append("")
		return out
	out.append("| Hook | Requested | Credits | Prompt | Original | Note |")
	out.append("| --- | --- | --- | --- | --- | --- |")
	for s in (record as Dictionary).get("sounds", []):
		out.append("| %s | %.1f s | %d | %s | `%s` | %s |" % [s.hook, float(s.duration_s), int(s.credits),
			String(s.prompt).replace("|", "/"), s.file, String(s.get("note", "used")).replace("|", "/")])
	out.append("")
	out.append("Total: %d credits." % int((record as Dictionary).get("total_credits", 0)))
	out.append("")
	return out


static func _limitations() -> Array[String]:
	var out: Array[String] = []
	out.append("## Known limitations")
	out.append("")
	out.append("- Nothing here has been listened to by the tools: the development container has no sound output. Levels, trims")
	out.append("  and intervals are set from the files' measured levels; the listening checks are in")
	out.append("  `tests/manual/city_has_a_voice_checklist.md`.")
	out.append("- The user's recordings in `custom/audio/` are overrides: an exported game hears them only with its `custom/`")
	out.append("  folder copied next to the executable (as every override). Packaging them into the game is a separate step.")
	out.append("- The zone beds are WAV files kept in memory once read (about 5 MB each; the day's only when daylight first comes).")
	out.append("- M018: the day's beds and the daylight cross-fade are heard as the game's own day comes round (or with the developer")
	out.append("  tools' time of day, Sound: the zones).")
	out.append("- `cues/arrived` (the followed job's door reached) has no recording: no sound was clearly right for it; it stays a")
	out.append("  silent hook. No zone has a day-only one-shot, and the nightlife zone has no day bed (the night's is heard).")
	out.append("")
	return out


static func _word(e: Dictionary, resolver: AssetResolver) -> String:
	if resolver != null:
		return String(AudioCatalogue.status(e, resolver).word)
	if AssetResolver.audio_fallback_path(String(e.name)) != "":
		return "recording" if e.kind == "recording" else ("generated" if String(e.name) in AudioCatalogue.GENERATED else "template")
	return "no file"
