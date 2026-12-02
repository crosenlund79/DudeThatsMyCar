class_name AudioManifest
extends RefCounted
## Soundscape Preparation: the list of every sound the game knows
## (AudioCatalogue) as Markdown - docs/AUDIO_MANIFEST.md (written by
## tests/support/audio_manifest_writer.gd from what ships, never from anyone's
## custom/ folder) and, from the developer tools, the same list with what is
## in custom/audio/ on this machine now (`render(resolver)`).

const STATUS_TEXT := {
	"template": "template",
	"recording": "user's recording",
	"no file": "**hook - no file**",
	"custom": "**custom file**",
	"custom (next start)": "**custom file (next start)**",
	"unreadable": "**custom file cannot be played**",
}


## The manifest. With `resolver`, the status of each sound on this machine (its custom/audio/ folder);
## without, what ships with the game.
static func render(resolver: AssetResolver = null) -> String:
	var live := resolver != null
	var out: Array[String] = []
	var all := AudioCatalogue.entries()
	out.append("# Audio manifest - every sound the game knows")
	out.append("")
	if live:
		out.append("Written by the developer tools (Sound: what is there) on %s, from `%s`." % [
			Time.get_datetime_string_from_system(false, true), resolver.override_root.path_join(AssetResolver.AUDIO_DIR)])
	else:
		out.append("Generated from `src/audio/audio_catalogue.gd` (which reads `AssetCatalog.AUDIO`, `AudioZones`, `ExchangeBook`")
		out.append("and `PokerTaunts`) by `tests/support/audio_manifest_writer.gd`; do not edit by hand. The status column says")
		out.append("what ships with the game; the developer tools write the same list with what is in your `custom/audio/` now.")
	out.append("")
	out.append("## Supplying a sound")
	out.append("")
	out.append("- Put a file named after the sound in `custom/audio/` - e.g. `custom/audio/ambience/zone_waterfront.ogg` - in the")
	out.append("  project, or in a `custom/audio/` folder next to the exported game (Windows / Linux). It is read when the game")
	out.append("  starts: restart after adding or changing a file. Nothing else to change: no code, no import.")
	out.append("- Formats: OGG Vorbis (preferred), WAV (PCM) or MP3. If two exist for one sound, `.ogg` wins, then `.wav`, then `.mp3`.")
	out.append("  A file that cannot be read is skipped with a warning and the shipped sound (or silence, for a hook) is heard.")
	out.append("- A *template* is a synthesised placeholder: your file replaces it. A *user's recording* ships under its own name")
	out.append("  (the originals stay untouched in `assets/audio/_inbox/`); a file in `custom/audio/` replaces it the same way.")
	out.append("  A *hook* is wired into the game and silent until a file exists.")
	out.append("- Loops repeat over the whole file: make them seamless, with no silence at either end. One-shots: trim the")
	out.append("  silence at the start. One-shots heard from a place in the street are best mono (the game places them).")
	out.append("- Levels: the game sets each sound's level, its fall-off and its muffling indoors; master at a normal, even level")
	out.append("  (peaks about -1 dBFS, no heavy limiting) and let the Audio Debug's readout show how it sits in the mix.")
	out.append("- Volume levels: each sound plays on one of the player's levels (Music, Ambience, Effects, Voice, Engine; and")
	out.append("  Master over all) and follows its setting.")
	out.append("- Listening: switch the developer tools on (Esc > Developer tools) - the *Hear:* pages play any sound as its")
	out.append("  file is now on disk (no restart needed to audition a replacement); *Sound: the zones* puts a zone around Danny;")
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
	for w in ["template", "recording", "no file", "custom", "custom (next start)", "unreadable"]:
		if counts.has(w):
			out.append("- %s: %d" % [STATUS_TEXT[w].replace("*", ""), counts[w]])
	out.append("")
	for g in AudioCatalogue.GROUPS:
		var rows := all.filter(func(e: Dictionary) -> bool: return e.group == g[0])
		if rows.is_empty():
			continue
		out.append("## %s" % g[1])
		out.append("")
		out.append("| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | What it is |")
		out.append("| --- | --- | --- | --- | --- |")
		for e in rows:
			var plays := "loop" if e.loop else "one-shot"
			if e.positional:
				plays += ", from a place" + ("" if e.loop else " (mono)")
			var what := String(e.use).replace("|", "/")
			if String(e.overlap) != "":
				what += " **Overlap:** " + String(e.overlap)
			out.append("| `%s` | %s | %s | %s | %s |" % [e.name, plays, e.bus, STATUS_TEXT[_word(e, resolver)], what])
		out.append("")
	return "\n".join(out)


static func _word(e: Dictionary, resolver: AssetResolver) -> String:
	if resolver != null:
		return String(AudioCatalogue.status(e, resolver).word)
	if AssetResolver.audio_fallback_path(String(e.name)) != "":
		return "recording" if e.kind == "recording" else "template"
	return "no file"
