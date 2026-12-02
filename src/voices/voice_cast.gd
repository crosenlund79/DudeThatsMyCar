class_name VoiceCast
extends RefCounted
## M017: who speaks with which voice, and where each recorded line lives.
##
## Named characters keep their own established ElevenLabs voices (never
## replaced automatically): Danny, Rourke, Augie, Eddie and the Bird. Nobody
## else named has a voice yet - their lines stay text. The townsfolk (the
## street's regulars, passers-by in the exchanges, beat cops, delivery men)
## speak with a small pool of the account's premade voices, chosen by look
## and role; a recording made with a man's voice is only ever played from a
## man, a woman's from a woman (otherwise the words stay on screen alone).
##
## The lines are the game's own authored text (DistrictLayout.locals and
## deliveries, ExchangeBook, PoliceForce, GunWatch, the police posts,
## Augie's hello page) plus a handful of short reactions (gunfire, a car too
## close) written for M017. A line's file is named from its text
## (`voice/town/<slug>`), so a line and its recording cannot drift apart; the
## exchanges keep their M016 hook names (`voice/street/<exchange>_<n>`).
## `script()` lists every line that is cast, for the generation tool
## (tools/voices/generate_lines.py) and docs/ELEVENLABS_VOICES.md. Pure.

## The ElevenLabs model every M017 line is made with (named explicitly).
const MODEL := "eleven_multilingual_v2"

## The established character voices.
const CHARACTERS := {
	"danny": "6fWIqx8LhfF4dga0Rcjh",
	"rourke": "DiAI4FeM1yynN0W9Ems0",
	"augie": "vdrfprs7rlxmbCHQ3A06",
	"eddie": "4GYbwpr5Ndt2VxEypJ9o",
	"bird": "lhZ2y2xXabTTF2I4CUxc",
}
## Saved in the account, kept, not cast.
const SAVED := {"miller": "v35eKafjnDKMrFqUAj82", "ada": "ral6VzPRIbrGHUj22BzM", "eli": "la3ZAVeXlCQswvU4CJLE"}

## The townsfolk pool: role -> [voice id, the voice's name, "m" / "f"].
const POOL := {
	"old_man": ["pqHfZKP75CvOlQylNhV4", "Bill", "m"],
	"cop": ["nPczCjzI2devNBz1zQrb", "Brian", "m"],
	"worker": ["N2lVS1w4EtoT3dr4eOWO", "Callum", "m"],
	"man": ["iP95p4xoKVk53GoZ742B", "Chris", "m"],
	"young_man": ["bIHbv24MWmeRgasZH58o", "Will", "m"],
	"older_woman": ["XrExE9yKIg1WjnnlVkGX", "Matilda", "f"],
	"woman": ["EXAVITQu4vr4xnSDxMaL", "Sarah", "f"],
	"young_woman": ["cgSgspJ2msm6clMCkdW9", "Jessica", "f"],
}
const WOMEN_LOOKS := ["characters/lady", "characters/patron_woman", "characters/singer"]

## The exchanges' speakers: exchange id -> {a: role, b: role} (Danny's lines are his own).
## The two with Lefty Moran stay text (he has no voice yet).
const EXCHANGE_CAST := {
	"about.curious.1": {"a": "young_woman", "b": "man"},
	"about.curious.2": {"a": "man", "b": "woman"},
	"about.curious.3": {"a": "woman", "b": "man"},
	"about.wary.1": {"a": "man", "b": "woman"},
	"about.wary.2": {"a": "man", "b": "older_woman"},
	"about.wary.3": {"a": "young_woman", "b": "man"},
	"about.stranger.1": {"a": "woman", "b": "man"},
	"about.stranger.2": {"a": "man", "b": "old_man"},
	"greet.familiar.1": {"a": "man"},
	"greet.familiar.2": {"a": "old_man"},
	"greet.warm.1": {"a": "young_man"},
	"greet.warm.2": {"a": "older_woman"},
	"greet.admiring.1": {"a": "man"},
	"greet.admiring.2": {"a": "young_man"},
	"greet.curious.1": {"a": "woman"},
	"pair.late.1": {"a": "woman", "b": "man"},
	"pair.late.2": {"a": "man", "b": "old_man"},
	"pair.early.1": {"a": "young_woman", "b": "young_man"},
	"pair.rain.1": {"a": "man", "b": "old_man"},
	"pair.rain.2": {"a": "woman", "b": "man"},
	"pair.money.1": {"a": "man", "b": "woman"},
	"pair.money.2": {"a": "young_man", "b": "man"},
	"pair.dry.1": {"a": "man", "b": "old_man"},
	"pair.dry.2": {"a": "woman", "b": "man"},
	"work.yards.1": {"a": "worker", "b": "old_man"},
	"work.yards.2": {"a": "worker", "b": "man"},
	"work.yards.3": {"a": "man", "b": "worker"},
	"work.market.1": {"a": "worker", "b": "old_man"},
	"work.any.1": {"a": "man", "b": "worker"},
	"work.any.2": {"a": "worker", "b": "old_man"},
	"shop.open.1": {"a": "older_woman"},
	"shop.open.2": {"a": "old_man"},
	"shop.open.3": {"a": "woman", "b": "man"},
	"cop.watch.1": {"a": "cop"},
	"cop.watch.2": {"a": "cop"},
	"cop.suspect.1": {"a": "cop"},
	"cop.suspect.2": {"a": "cop"},
	"cop.hostile.1": {"a": "cop"},
	"cop.stranger.1": {"a": "cop"},
}

## Reactions written for M017 (short, plain, of the period; by the speaker's sex): [text, role].
const GUNFIRE := {
	"m": [["Get down!", "worker"], ["He's shooting!", "man"], ["Run for it!", "old_man"]],
	"f": [["Somebody help!", "woman"], ["Oh my God, run!", "young_woman"], ["Get inside, quick!", "older_woman"]],
}
const NEAR_MISS := {
	"m": [["Hey! Watch where you're going!", "man"], ["You crazy? Slow down!", "worker"]],
	"f": [["Watch it, mister!", "woman"], ["You'll kill somebody!", "older_woman"]],
}
## M018: a car stolen in daylight, in front of somebody.
const THEFT := {
	"m": [["Hey! That's not your car!", "man"], ["Stop him! He's stealing that car!", "worker"]],
	"f": [["Thief! Somebody get a cop!", "woman"], ["Help! He's taking that car!", "older_woman"]],
}

## Augie's hellos at the bar (Conversations' "augie" hello page, word for word), in his own voice.
const AUGIE_HELLOS := [
	"Evening. Keep it down, the swells are dancing.",
	"Dimes. Last time you leaned on me in my own club. I ain't forgot.",
	"Rourke's orders, Dimes: not one more bottle from you till you're square with him.",
	"Thank God. The cellar's near dry and the swells are thirsty.",
	"You again. I paid already, remember?",
	"Evening. What'll it be?",
]


## The districts' layouts as data (for the script and the catalogue; the game uses its own).
static func layouts() -> Array:
	return [RiversideWard.create(), RiverfrontYards.create(), HalloranSquare.create(), CanalMarket.create(), LincolnTerrace.create()]


## The ElevenLabs name of a role's voice.
static func voice_name(role: String) -> String:
	if CHARACTERS.has(role):
		return role.capitalize()
	return String(POOL[role][1]) if POOL.has(role) else ""


static func gender_of_look(look: String) -> String:
	return "f" if look in WOMEN_LOOKS else "m"


static func gender_of_role(role: String) -> String:
	if role == "danny":
		return "m"
	return String(POOL[role][2]) if POOL.has(role) else ""


static func voice_of_role(role: String) -> String:
	if CHARACTERS.has(role):
		return CHARACTERS[role]
	return String(POOL[role][0]) if POOL.has(role) else ""


## A regular's role from their look, kind and lines (the newsboy and the vendors are young men).
static func role_of_local(spec: Dictionary) -> String:
	var look := String(spec.get("look", "characters/worker"))
	var lines: Array = spec.get("lines", [])
	if look == "characters/lady":
		return "older_woman"
	if look == "characters/patron_woman":
		return "young_woman" if String(spec.get("group", "")) in ["paradise", "bijou"] else "woman"
	if String(spec.get("kind", "")) == "drunk":
		return "old_man"
	if lines.any(func(t: String) -> bool: return t.begins_with("Extra!") or t.begins_with("Hot chestnuts")):
		return "young_man"
	if look in ["characters/worker", "characters/foreman"]:
		return "worker"
	return "man"


## A line's file name part: its words in lower case joined by "_" (at most 48 characters).
static func slug(text: String) -> String:
	var words: Array[String] = []
	var word := ""
	for ch in text.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			word += ch
		elif word != "":
			words.append(word)
			word = ""
	if word != "":
		words.append(word)
	var out := "_".join(words)
	if out.length() > 48:
		out = out.substr(0, 48).rstrip("_")
	return out


## Where a town line's recording lives.
static func town_name(text: String) -> String:
	return "voice/town/" + slug(text)


## Where one of Augie's hellos lives.
static func augie_name(text: String) -> String:
	return "voice/augie/" + slug(text)


## The role that says line `i` of exchange `e` ("danny" for his; "" when not cast).
static func exchange_role(e: Dictionary, i: int) -> String:
	var who: String = (e.lines as Array)[i][0]
	if who == "danny":
		return "danny"
	return String((EXCHANGE_CAST.get(e.id, {}) as Dictionary).get(who, ""))


## Whether speakers `a` and `b` (genders "m" / "f") fit exchange `e`'s cast:
## 2 both, 1 one of them, 0 neither ("danny" lines fit Danny).
static func exchange_fit(e: Dictionary, ga: String, gb: String) -> int:
	var cast: Dictionary = EXCHANGE_CAST.get(e.id, {})
	var n := 0
	if cast.has("a") and gender_of_role(cast.a) == ga:
		n += 1
	if cast.has("b") and gender_of_role(cast.b) == gb:
		n += 1
	return n


## A reaction line for a speaker of sex `g`: [text, role] (picked by `roll` 0..1).
static func reaction(kind: String, g: String, roll: float) -> Array:
	var lists: Dictionary = GUNFIRE if kind == "gunfire" else (THEFT if kind == "theft" else NEAR_MISS)
	var l: Array = lists.get(g, lists.m)
	return l[mini(int(roll * l.size()), l.size() - 1)]


## Every line that is cast, for making the recordings: [{file, text, role, voice, gender, source}],
## from the districts' layouts given (their regulars, deliveries and police posts).
static func script(layouts: Array) -> Array:
	var out := []
	var seen := {}
	var add := func(file: String, text: String, role: String, source: String) -> void:
		if seen.has(file) or voice_of_role(role) == "":
			return
		seen[file] = true
		out.append({"file": file, "text": text, "role": role, "voice": voice_of_role(role), "gender": gender_of_role(role),
			"source": source})
	for l in layouts:
		var dl: DistrictLayout = l
		for spec in dl.locals:
			for t in spec.get("lines", []):
				add.call(town_name(t), t, role_of_local(spec), "%s regular" % dl.id)
		for dv in dl.deliveries:
			for t in dv.get("lines", []):
				add.call(town_name(t), t, "worker", "%s delivery" % dl.id)
		for pp in dl.police_posts:
			if String(pp.get("line", "")) != "":
				add.call(town_name(pp.line), pp.line, "cop", "%s police post" % dl.id)
		# M018: the street by day
		for spec in DayStreet.locals(dl):
			for t in spec.get("lines", []):
				add.call(town_name(t), t, role_of_local(spec), "%s regular by day" % dl.id)
		for dv in DayStreet.deliveries(dl):
			for t in dv.get("lines", []):
				add.call(town_name(t), t, "worker", "%s morning delivery" % dl.id)
		for pp in DayStreet.police_posts(dl):
			add.call(town_name(pp.line), pp.line, "cop", "%s point duty" % dl.id)
	for e in ExchangeBook.EXCHANGES:
		for i in (e.lines as Array).size():
			var role := exchange_role(e, i)
			if role != "":
				add.call(ExchangeBook.voice_of(e.id, i), String(e.lines[i][1]), role, "exchange %s" % e.id)
	for mood in PoliceForce.MOODS:
		for t in PoliceForce.MOODS[mood]:
			add.call(town_name(t), t, "cop", "beat cop (%s)" % mood)
	for t in GunWatch.COP_LINES:
		add.call(town_name(t), t, "cop", "beat cop, a gun seen")
	for kind in ["gunfire", "near_miss", "theft"]:
		var lists: Dictionary = GUNFIRE if kind == "gunfire" else (THEFT if kind == "theft" else NEAR_MISS)
		for g in lists:
			for r in lists[g]:
				add.call(town_name(r[0]), r[0], r[1], "reaction (%s)" % kind)
	for t in AUGIE_HELLOS:
		add.call(augie_name(t), t, "augie", "Augie's hello")
	return out
