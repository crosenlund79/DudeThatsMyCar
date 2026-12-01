class_name ExchangeBook
extends RefCounted
## M016: the street's short exchanges, as data (pure) - two or three lines
## between people near Danny, or to him and his answer. Each has a stable id,
## its kind and who speaks it, the conditions it needs, and its lines; every
## line has its own id ("<exchange>/<n>"), a speaker and a delivery note for
## whoever may record it one day (StreetTalk plays a recording when one exists
## at voice/street/<exchange>_<n>, and shows the words either way).
##
## Kinds: "about" - two passers-by about Danny as he goes by; "greet" - somebody
## says good evening to him and he answers; "pair" - two strangers about the
## night; "work" - two working men about the job; "shop" - one remark near an
## open door; "cop" - a beat cop to Danny and his answer.
## Conditions: the speakers' `group` (Standing.GROUPS, or "workers"), the
## `moods` of that group towards Danny (any if none), `districts`, the hours
## (`from` / `until`, minutes on the night clock), `rain`.
## Speakers in the lines: "a", "b" (the people), "danny".

const EXCHANGES := [
	# ---------------------------------------------------------------- about Danny, as he passes
	{"id": "about.curious.1", "kind": "about", "group": "civilians", "moods": ["curious"],
		"lines": [["a", "Ain't that Dimes Mercer?", "a loud whisper, impressed"], ["b", "Don't stare, Edie.", "low, embarrassed"]]},
	{"id": "about.curious.2", "kind": "about", "group": "civilians", "moods": ["curious"],
		"lines": [["a", "That's Rourke's fella. The one from the Copper Owl.", "matter-of-fact"],
			["b", "Looks like anybody else.", "unimpressed"], ["a", "That's the idea.", "knowing"]]},
	{"id": "about.curious.3", "kind": "about", "group": "civilians", "moods": ["curious"],
		"lines": [["a", "My cousin says he's all right. Pays his tab.", "defending him"], ["b", "Your cousin says a lot of things.", "dry"]]},
	{"id": "about.wary.1", "kind": "about", "group": "civilians", "moods": ["wary"],
		"lines": [["a", "Cross the street.", "urgent, quiet"], ["b", "Why? Oh. Him.", "catching on, scared"]]},
	{"id": "about.wary.2", "kind": "about", "group": "civilians", "moods": ["wary"],
		"lines": [["a", "That's the one they're talking about.", "barely audible"], ["b", "Keep walking. Don't look.", "tight"]]},
	{"id": "about.wary.3", "kind": "about", "group": "civilians", "moods": ["wary"],
		"lines": [["a", "I heard what he did.", "nervous"], ["b", "You didn't hear nothing.", "firm, scared"]]},
	{"id": "about.stranger.1", "kind": "about", "group": "civilians", "moods": ["indifferent"],
		"lines": [["a", "Who's the sharp dresser?", "idle curiosity"], ["b", "Search me. Not from round here.", "shrug"]]},
	{"id": "about.stranger.2", "kind": "about", "group": "civilians", "moods": ["indifferent"],
		"lines": [["a", "Fella's got a walk on him like he owns the block.", "amused"], ["b", "Maybe he does.", "half-joking"]]},
	# ---------------------------------------------------------------- greetings, and his answer
	{"id": "greet.familiar.1", "kind": "greet", "group": "acquaintances", "moods": ["familiar"],
		"lines": [["a", "Evening, Dimes.", "easy, neighbourly"], ["danny", "Evening.", "a nod"]]},
	{"id": "greet.familiar.2", "kind": "greet", "group": "acquaintances", "moods": ["familiar"],
		"lines": [["a", "Out late again, Dimes?", "teasing"], ["danny", "Somebody's got to be.", "dry"]]},
	{"id": "greet.warm.1", "kind": "greet", "group": "acquaintances", "moods": ["warm"],
		"lines": [["a", "Dimes! Good to see you, pal.", "genuinely pleased"], ["danny", "Keep your nose clean, kid.", "friendly"]]},
	{"id": "greet.warm.2", "kind": "greet", "group": "acquaintances", "moods": ["warm"],
		"lines": [["a", "Thanks again for the other night, Mr. Mercer.", "grateful"], ["danny", "Forget it.", "brushing it off"]]},
	{"id": "greet.admiring.1", "kind": "greet", "group": "acquaintances", "moods": ["admiring"],
		"lines": [["a", "Evening, Mr. Mercer. Anything you need, you ask.", "eager, a little in awe"],
			["danny", "I'll remember.", "cool"]]},
	{"id": "greet.admiring.2", "kind": "greet", "group": "acquaintances", "moods": ["admiring"],
		"lines": [["a", "They're saying you're going places, Mr. Mercer.", "admiring"], ["danny", "They talk too much.", "flat"]]},
	{"id": "greet.curious.1", "kind": "greet", "group": "civilians", "moods": ["curious"],
		"lines": [["a", "Evening, Mr. Mercer.", "polite, a touch nervous"], ["danny", "Evening.", "short"]]},
	{"id": "greet.respect.1", "kind": "greet", "group": "gangsters", "moods": ["respectful"],
		"lines": [["a", "Mercer.", "a nod between equals"], ["danny", "How's business?", "level"], ["a", "Can't complain. Wouldn't do no good.", "wry"]]},
	{"id": "greet.compete.1", "kind": "greet", "group": "gangsters", "moods": ["competitive"],
		"lines": [["a", "Rourke's errand boy. Out for a stroll?", "needling"], ["danny", "Out for air. Yours smells.", "cold"]]},
	# ---------------------------------------------------------------- two strangers about the night
	{"id": "pair.late.1", "kind": "pair", "group": "civilians", "from": 23 * 60,
		"lines": [["a", "Ain't you got a home to go to?", "joshing"], ["b", "Not one I like.", "rueful"]]},
	{"id": "pair.late.2", "kind": "pair", "group": "civilians", "from": 24 * 60,
		"lines": [["a", "What time you make it?", "squinting"], ["b", "Late. Later'n yesterday.", "tired"]]},
	{"id": "pair.early.1", "kind": "pair", "group": "civilians", "until": 22 * 60 + 30,
		"lines": [["a", "We'll miss the picture.", "hurrying"], ["b", "So we'll see the next one.", "unbothered"]]},
	{"id": "pair.rain.1", "kind": "pair", "group": "civilians", "rain": true,
		"lines": [["a", "Some weather.", "grumbling"], ["b", "Lake's coming down to see us.", "wry"]]},
	{"id": "pair.rain.2", "kind": "pair", "group": "civilians", "rain": true,
		"lines": [["a", "My good shoes, too.", "despairing"], ["b", "Should've worn your bad ones.", "deadpan"]]},
	{"id": "pair.money.1", "kind": "pair", "group": "civilians",
		"lines": [["a", "They laid off forty at the box works.", "worried"], ["b", "Forty more for the breadline.", "bitter"]]},
	{"id": "pair.money.2", "kind": "pair", "group": "civilians",
		"lines": [["a", "Lend us a nickel?", "hopeful"], ["b", "Lend you a nickel? Lend me a dime.", "scoffing"]]},
	{"id": "pair.dry.1", "kind": "pair", "group": "civilians",
		"lines": [["a", "They'll vote it wet by next year, you watch.", "confident"], ["b", "And put half this town out of work.", "dark joke"]]},
	{"id": "pair.dry.2", "kind": "pair", "group": "civilians", "districts": ["riverside"],
		"lines": [["a", "Copper Owl's busy tonight.", "envious"], ["b", "Copper Owl's always busy. That's the trick of it.", "knowing"]]},
	# ---------------------------------------------------------------- working men
	{"id": "work.yards.1", "kind": "work", "group": "workers", "districts": ["yards"],
		"lines": [["a", "Foreman wants the hides out by two.", "weary"], ["b", "Foreman can carry them himself.", "grumbling"]]},
	{"id": "work.yards.2", "kind": "work", "group": "workers", "districts": ["yards"],
		"lines": [["a", "Union says we hold out for the six.", "determined"], ["b", "Union don't pay my rent.", "sour"],
			["a", "Neither does the six, the way they dock it.", "sardonic"]]},
	{"id": "work.yards.3", "kind": "work", "group": "workers", "districts": ["yards"],
		"lines": [["a", "Boxcar from Omaha's late again.", "resigned"], ["b", "Good. Gives my back a rest.", "relieved"]]},
	{"id": "work.market.1", "kind": "work", "group": "workers", "districts": ["market"],
		"lines": [["a", "Ice wagon's not been.", "anxious"], ["b", "Then sell the fish quick.", "practical"]]},
	{"id": "work.any.1", "kind": "work", "group": "workers",
		"lines": [["a", "Double shift?", "sympathetic"], ["b", "Triple, if you count the walk.", "exhausted joke"]]},
	{"id": "work.any.2", "kind": "work", "group": "workers",
		"lines": [["a", "Foreman's nephew got the job.", "resentful"], ["b", "Foreman's nephew gets every job.", "bitter laugh"]]},
	# ---------------------------------------------------------------- near an open door
	{"id": "shop.open.1", "kind": "shop", "group": "civilians",
		"lines": [["a", "Still open? Thank God.", "relieved"]]},
	{"id": "shop.open.2", "kind": "shop", "group": "civilians",
		"lines": [["a", "Prices in there'd make a bishop swear.", "grumbling"]]},
	{"id": "shop.open.3", "kind": "shop", "group": "civilians", "from": 23 * 60,
		"lines": [["a", "Who keeps a shop open at this hour?", "puzzled"], ["b", "Somebody who needs the money.", "plain"]]},
	# ---------------------------------------------------------------- the beat cop
	{"id": "cop.watch.1", "kind": "cop", "group": "police", "moods": ["watchful"],
		"lines": [["a", "Evening, Mercer. Behaving yourself?", "dry, unfriendly"], ["danny", "Always, officer.", "too polite"]]},
	{"id": "cop.watch.2", "kind": "cop", "group": "police", "moods": ["watchful"],
		"lines": [["a", "Give my regards to Rourke.", "sour"], ["danny", "He'll be touched.", "deadpan"]]},
	{"id": "cop.suspect.1", "kind": "cop", "group": "police", "moods": ["suspicious"],
		"lines": [["a", "I've got my eye on you, Mercer.", "hard"], ["danny", "Lucky eye.", "insolent"]]},
	{"id": "cop.suspect.2", "kind": "cop", "group": "police", "moods": ["suspicious"],
		"lines": [["a", "Where were you around midnight, Mercer?", "probing"], ["danny", "Home. Ask my landlady.", "smooth"],
			["a", "I might.", "unconvinced"]]},
	{"id": "cop.hostile.1", "kind": "cop", "group": "police", "moods": ["hostile"],
		"lines": [["a", "One of these nights, Mercer. One of these nights.", "quiet menace"], ["danny", "Not tonight, though.", "cool"]]},
	{"id": "cop.stranger.1", "kind": "cop", "group": "police", "moods": ["indifferent"],
		"lines": [["a", "Move along, mister.", "routine"], ["danny", "Moving.", "unbothered"]]},
]


## The exchanges that fit: `kind`, the speakers' `group`, their `mood`, the
## `district`, the `minute`, `rain`; none of those in `recent` (id -> anything).
static func fitting(kind: String, group: String, mood: String, district: String, minute: float, rain: bool,
		recent: Dictionary = {}) -> Array:
	var out := []
	for e in EXCHANGES:
		if e.kind != kind or e.group != group or recent.has(e.id):
			continue
		if e.has("moods") and not (e.moods as Array).has(mood):
			continue
		if e.has("districts") and not (e.districts as Array).has(district):
			continue
		if minute < float(e.get("from", -INF)) or minute >= float(e.get("until", INF)):
			continue
		if bool(e.get("rain", false)) and not rain:
			continue
		out.append(e)
	return out


## Every line, for the recording inventory: [{id, exchange, speaker, text, note, voice}].
static func all_lines() -> Array:
	var out := []
	for e in EXCHANGES:
		for i in (e.lines as Array).size():
			var l: Array = e.lines[i]
			out.append({"id": "%s/%d" % [e.id, i + 1], "exchange": e.id, "speaker": l[0], "text": l[1], "note": l[2],
				"voice": voice_of(e.id, i)})
	return out


## Where a line's recording would be (AssetResolver audio name).
static func voice_of(exchange_id: String, i: int) -> String:
	return "voice/street/%s_%d" % [exchange_id.replace(".", "_"), i + 1]
