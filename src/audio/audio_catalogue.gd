class_name AudioCatalogue
extends RefCounted
## Soundscape Preparation: every sound the game knows by name, in one list -
## for the developer tools' Audio Debug (listen to any of them, see what is
## there) and docs/AUDIO_MANIFEST.md (generated from it). Three kinds:
##   template  - a synthesised placeholder that ships (AssetCatalog.AUDIO)
##   recording - the user's own recording that ships under its own name
##   hook      - a sound the game is ready for but which ships with no file:
##               the zones' beds, room beds, one-shots and event cues
##               (AudioZones), the street's voice lines (ExchangeBook), the
##               card players' taunts (PokerTaunts). Silent until supplied.
## Any of them is replaced or supplied by a file of the same name in
## custom/audio/ (OGG, WAV or MP3), read at the next start. Pure, but for
## `status`, which looks at the files.
## City Has a Voice: a hook may also ship a recording generated with
## ElevenLabs (GENERATED, "generated"), and any sound may be supplied as
## numbered variations, night and day versions or under an alias
## (AudioVariants) - `status` counts them all and lists the files.

const GROUPS := [
	["music", "Music"],
	["voices", "Recorded voices"],
	["ambience", "Street, weather and places"],
	["clubs", "The clubs and back rooms"],
	["tables", "The tables"],
	["cars", "Cars"],
	["guns", "Guns, fights and the police"],
	["events", "Doors, dealings and events"],
	["zone_beds", "Zone and room beds (hooks)"],
	["zone_oneshots", "Zone one-shots (hooks)"],
	["cues", "Event cues (hooks)"],
	["street_voices", "Street voices (hooks)"],
	["town_voices", "Townsfolk and Augie (M017 voices)"],
	["poker_taunts", "Card players' taunts (hooks)"],
]
## M017: sounds of things happening that are not in the asset catalogue (generated where none existed).
const EVENTS := {"places/crate_down": "M017: a delivery man sets a crate down at a door (heard where it happens).",
	"radio/news": "Streets Alive: the radio's news on the hour (a room's set; numbered variations; until supplied the user's radio_playing recordings play).",
	"radio/music": "Streets Alive: the radio's dance music (a room's set; numbered variations).",
	"radio/commercial": "Streets Alive: a sponsor's word on the radio (a room's set; numbered variations).",
	"radio/sports": "Streets Alive: the ball scores, afternoons (a room's set; numbered variations).",
	"radio/serial": "Streets Alive: the evening serial (a room's set; numbered variations).",
	"radio/weather": "Streets Alive: the weather at a quarter to (a room's set; numbered variations).",
	"radio/signoff": "Streets Alive: the station signing off at one (a room's set)."}

## The sounds heard from a place in the world (a positional player): the
## game places them itself, so a one-shot among them is best delivered mono.
const POSITIONAL := ["ambience/horn", "ambience/foghorn", "ambience/clatter", "gaming/laugh", "gaming/chips_stack",
	"gaming/murmur", "gaming/shuffle", "gaming/glass", "gaming/chair", "places/cleaver", "places/cup", "fx/el_train",
	"music/paradise_band", "vehicles/engine_loop", "fx/fire", "emergency/siren", "emergency/bell", "roulette/spin",
	"roulette/ball_drop", "roulette/ball_rest"]

## Where two sounds could tell the same thing at once (duplicated ambience):
## what the game does about it, or what to keep in mind when making them.
const OVERLAPS := {
	"ambience/zone_waterfront": "Takes over from `ambience/river` where it is strong: the river's bed steps back as this one comes in (never both at full).",
	"ambience/zone_residential": "Sits over `ambience/street_night` (the city's distant traffic, everywhere outdoors): leave general traffic hum out of it.",
	"ambience/zone_commercial": "Sits over `ambience/street_night`: leave general traffic hum out of it.",
	"ambience/zone_industrial": "Sits over `ambience/street_night`: leave general traffic hum out of it.",
	"ambience/zone_nightlife": "Near the Copper Owl its song and crowd come through the walls, near the Paradise its band: keep music out of this bed or it will clash with them.",
	"ambience/zone_railway": "In Canal Market the El has its own rumble (`fx/el_train`) when a train passes: keep this bed to the rails' hum and signals. The zone follows the streetcar tracks in the ward, Halloran Square and elsewhere only faintly and close by (AudioZones.STREETCAR_WEIGHT): this bed as a low hum there, the railway one-shots only by the yards' sidings and the El.",
	"zone/waterfront_horn": "The same idea as `ambience/foghorn` (a tug on the river; the template still plays): make the two alike or replace both.",
	"zone/nightlife_taxi": "Close to `ambience/horn` (a car horn streets away), which still plays: vary them.",
	"zone/residential_radio": "A dance band from a window: keep it short and thin so it never competes with the clubs' music.",
	"ambience/river": "Steps back where a supplied `ambience/zone_waterfront` is strong.",
	"ambience/foghorn": "Shares its job with the hook `zone/waterfront_horn` once that is supplied.",
	"ambience/horn": "Shares its job with the hook `zone/nightlife_taxi` once that is supplied.",
}

## City Has a Voice: hooks that ship a recording generated with ElevenLabs
## (res://assets/audio/<name>.ogg; the generated originals, their prompts and
## credits in assets/audio/_inbox/elevenlabs/). A file in custom/audio/ still
## replaces each.
const GENERATED := ["zone/commercial_shutter", "zone/commercial_cart", "zone/industrial_clank", "zone/industrial_steam",
	"zone/industrial_whistle", "zone/waterfront_horn", "zone/waterfront_splash", "zone/nightlife_laugh",
	"zone/nightlife_taxi", "zone/railway_whistle", "zone/railway_couplings", "cues/cab_away", "cues/light_switch",
	"cues/journal_follow"]

## The groups whose sounds are found under the naming convention (AudioVariants:
## numbered variations, night / day, aliases) - the zones' beds, one-shots and cues.
const VARIANT_GROUPS := ["zone_beds", "zone_oneshots", "cues"]

## The user's recordings that ship under their own names (not templates).
const RECORDINGS := ["music/copper_owl_jazz", "voice/danny_opening", "voice/augie_greeting", "voice/rourke_greeting",
	"voice/eddie_greeting", "voice/eddie_sales", "voice/bird_greeting", "voice/bird_interrupted"]


static var _entries: Array = []


## Every sound: [{name, group, kind ("template", "recording", "hook"), use, bus,
## loop, positional, overlap}], in the groups' order (made once; the data never changes).
static func entries() -> Array:
	if _entries.is_empty():
		_entries = _make()
	return _entries


static func _make() -> Array:
	var by_group := {}
	for g in GROUPS:
		by_group[g[0]] = []
	for name in AssetCatalog.AUDIO:
		var a: Dictionary = AssetCatalog.AUDIO[name]
		by_group[_group_of(name)].append(_entry(name, _group_of(name), "recording" if name in RECORDINGS else "template",
			String(a.notes), String(a.bus), bool(a.loop)))
	for e in AudioZones.inventory():
		match String(e.kind):
			"bed":
				by_group.zone_beds.append(_entry(e.name, "zone_beds", "hook", "Zone bed, %s: %s" % [e.zone, e.use], "Ambience", true))
			"room":
				by_group.zone_beds.append(_entry(e.name, "zone_beds", "hook", "Room bed, %s: %s" % [e.zone, e.use], "Ambience", true))
			"emitter":
				by_group.zone_oneshots.append(_entry(e.name, "zone_oneshots", "hook", "%s zone: %s" % [String(e.zone).capitalize(), e.use],
					"Ambience", false))
			"cue":
				by_group.cues.append(_entry(e.name, "cues", "hook", e.use, "Effects", false))
	for l in ExchangeBook.all_lines():
		by_group.street_voices.append(_entry(l.voice, "street_voices", "hook", "%s (%s): \"%s\" - %s" % [l.id, l.speaker, l.text, l.note],
			"Voice", false))
	for name in EVENTS:
		by_group.events.append(_entry(name, "events", "hook", EVENTS[name], "Ambience", false))
	for l in VoiceCast.script(VoiceCast.layouts()):
		if String(l.file).begins_with("voice/street/"):
			continue  # (listed with the street's exchanges)
		by_group.town_voices.append(_entry(l.file, "town_voices", "hook", "%s, %s (%s): \"%s\"" % [l.source, l.role,
			VoiceCast.voice_name(l.role), l.text], "Voice", false))
	for player in PokerTaunts.LINES:
		for situation in PokerTaunts.LINES[player]:
			for line in PokerTaunts.LINES[player][situation]:
				by_group.poker_taunts.append(_entry(PokerTaunts.audio_name(line), "poker_taunts", "hook",
					"%s, %s: \"%s\" - %s" % [player, situation, line.text, line.note], "Voice", false))
	var out := []
	for g in GROUPS:
		out.append_array(by_group[g[0]])
	return out


static func _entry(name: String, group: String, kind: String, use: String, bus: String, loop: bool) -> Dictionary:
	return {"name": name, "group": group, "kind": kind, "use": use, "bus": bus, "loop": loop,
		"positional": name in POSITIONAL or group in ["zone_oneshots", "street_voices"] or name.begins_with("voice/town/")
			or name in EVENTS, "overlap": String(OVERLAPS.get(name, ""))}


static func _group_of(name: String) -> String:
	var dir := name.get_slice("/", 0)
	match dir:
		"music":
			return "music"
		"voice":
			return "voices"
		"ambience", "weather":
			return "clubs" if name in ["ambience/club_crowd", "ambience/gaming_room"] else "ambience"
		"gaming":
			return "clubs"
		"roulette", "slots", "poker":
			return "tables"
		"vehicles":
			return "cars"
		"weapons", "fight", "police":
			return "guns"
	if name == "fx/el_train":
		return "ambience"
	return "events"


static func group_name(group: String) -> String:
	for g in GROUPS:
		if g[0] == group:
			return g[1]
	return group


static func find(name: String) -> Dictionary:
	for e in entries():
		if e.name == name:
			return e
	return {}


## What the game expects of a file for this entry.
static func format_of(e: Dictionary) -> String:
	var out := "OGG, WAV (PCM) or MP3"
	if bool(e.loop):
		out += "; loops over its whole length - make it seamless"
	else:
		out += "; one-shot"
	if bool(e.positional):
		out += "; heard from a place in the street" + ("" if bool(e.loop) else " - mono is best")
	return out


## The sound's state with `resolver` (AssetResolver.audio_status) and a short
## word for it: "custom" (the user's file, heard), "custom (next start)",
## "unreadable" (a custom file that cannot be played: the shipped one, or
## nothing, is heard), "template", "recording", "generated" (ElevenLabs,
## ships) or "no file" (a hook waiting).
static func status(e: Dictionary, resolver: AssetResolver) -> Dictionary:
	var s := resolver.audio_status(String(e.name), String(e.group) in VARIANT_GROUPS)
	var word := ""
	if s.readable:
		word = "custom (next start)" if s.pending else "custom"
	elif s.custom != "":
		word = "unreadable"
	elif s.packaged != "":
		word = "recording" if e.kind == "recording" else ("generated" if generated(String(e.name)) else "template")
	else:
		word = "no file"
	s["word"] = word
	return s


## Whether a shipped sound was made with ElevenLabs (the City Has a Voice's effects, M017's lines and crate).
static func generated(name: String) -> bool:
	return name in GENERATED or name in EVENTS or name.begins_with("voice/town/") or name.begins_with("voice/augie/") \
		or name.begins_with("voice/street/")


## Counts of the words over every entry.
static func summary(resolver: AssetResolver) -> Dictionary:
	var out := {"sounds": 0, "template": 0, "recording": 0, "generated": 0, "custom": 0, "custom (next start)": 0,
		"unreadable": 0, "no file": 0, "hooks": 0}
	for e in entries():
		out.sounds += 1
		if e.kind == "hook":
			out.hooks += 1
		out[status(e, resolver).word] += 1
	return out
