class_name UnderworldTalk
extends RefCounted
## M019: the words of Chicago's underworld - Madame Lavigne's house at the
## Bohemia (Gus at the door, the madam in her office, Lottie and Mae in the
## lounge, Clara Voss and her book, Sergeant Malloy in his corner), Nell
## Brannigan at the Golden Lantern, and every district's beat copper. What
## Danny chooses moves the Corruption state (Rackets.underworld) and the money
## here; anything the game must show or do goes out as the "underworld" effect
## (UnderworldLife). Adults, adult business, nothing explicit: the house is
## what it is, and its people are people.

const NAMES := {"odette": "Madame Lavigne", "lottie": "Lottie Sayers", "mae": "Mae", "gus": "Gus", "clara": "Clara Voss",
	"malloy": "Sgt. Malloy", "nell": "Nell Brannigan"}
const PEOPLE := ["odette", "lottie", "mae", "gus", "clara", "malloy", "nell"]
const READS := {"bohemia_stairs": "The stairs go up into lamplight and closed doors. Gus watches you look at them."}

## Provisional casting (for the user's review; existing voices of the account,
## none created): who -> [voice id, voice name]. Madame Lavigne speaks with the
## saved "Ada" voice; the rest with townsfolk voices of the right age and sex.
## Mae stays text (no woman's voice is spare).
const VOICES := {
	"odette": ["ral6VzPRIbrGHUj22BzM", "Ada"],
	"lottie": ["cgSgspJ2msm6clMCkdW9", "Jessica"],
	"nell": ["XrExE9yKIg1WjnnlVkGX", "Matilda"],
	"clara": ["EXAVITQu4vr4xnSDxMaL", "Sarah"],
	"gus": ["N2lVS1w4EtoT3dr4eOWO", "Callum"],
	"malloy": ["pqHfZKP75CvOlQylNhV4", "Bill"],
}
## The pages recorded (their spoken words only): who -> steps.
const VOICED := {
	"gus": ["hello", "upstairs"],
	"odette": ["hello", "house", "take_job", "done"],
	"lottie": ["hello", "how", "stay", "free"],
	"clara": ["hello", "selling"],
	"malloy": ["hello"],
	"nell": ["hello", "road", "bohemia"],
}
## Madame's voice through the office door, now and then (UnderworldLife's house sounds).
const MADAM_LINES := ["Gus! Room three wants fresh towels, and tell the gentleman in two that his hour is up.",
	"Bohemia Hotel. No, Mr. Quilty is not here. Nobody is ever here."]


## The words spoken in a page: what is inside its quotation marks (the rest is told, not said).
static func spoken(text: String) -> String:
	var parts: Array[String] = []
	var i := text.find("\"")
	while i >= 0:
		var j := text.find("\"", i + 1)
		if j < 0:
			break
		parts.append(text.substr(i + 1, j - i - 1))
		i = text.find("\"", j + 1)
	return " ".join(parts).strip_edges()


## Where `who`'s recording of a page with `text` lives.
static func voice_file(who: String, text: String) -> String:
	return "voice/underworld/%s_%s" % [who, VoiceCast.slug(spoken(text))]


var _conv: WeakRef
var rackets: Rackets


func _init(p_conv: Conversations) -> void:
	_conv = weakref(p_conv)
	rackets = p_conv.rackets


func conv() -> Conversations:
	return _conv.get_ref() as Conversations


static func handles(who: String) -> bool:
	return PEOPLE.has(who) or READS.has(who) or who.begins_with("beat:")


static func speaker(who: String) -> String:
	if who.begins_with("beat:"):
		return Corruption.beat_name(who.trim_prefix("beat:"))
	return String(NAMES.get(who, who.capitalize()))


func u() -> Corruption:
	return rackets.underworld


func say(who: String, step: String, ctx: Dictionary) -> Dictionary:
	if READS.has(who):
		return _told(who, READS[who], [{"id": "bye", "text": "Leave it."}]) if step == "hello" else {}
	if who.begins_with("beat:"):
		return _beat(who.trim_prefix("beat:"), step, ctx)
	match who:
		"gus":
			return _gus(step, ctx)
		"odette":
			return _odette(step, ctx)
		"lottie":
			return _lottie(step, ctx)
		"mae":
			return _mae(step)
		"clara":
			return _clara(step, ctx)
		"malloy":
			return _malloy(step, ctx)
		"nell":
			return _nell(step, ctx)
	return {}


func _page(who: String, text: String, options: Array = [], effects: Dictionary = {}) -> Dictionary:
	return conv()._page(who, text, options, effects)


func _told(who: String, text: String, options: Array = [], effects: Dictionary = {}) -> Dictionary:
	return conv()._told(who, text, options, effects)


func _night(ctx: Dictionary) -> int:
	return int(ctx.get("night", rackets.night))


func _pay(cents: int) -> bool:
	if rackets.money < cents:
		return false
	rackets.money -= cents
	return true


static func _fx(d: Dictionary) -> Dictionary:
	return {"underworld": d}


# ------------------------------------------------------------------ the door

func _gus(step: String, ctx: Dictionary) -> Dictionary:
	u().flags.bohemia_known = true
	if not u().flags.has("bohemia_night"):
		u().flags.bohemia_night = _night(ctx)
	match step:
		"hello":
			if u().bohemia_closed(_night(ctx)):
				return _page("gus", "\"Closed tonight. The precinct came through at nine with axe handles. Madame's counting what's broke.\"")
			var opts := [{"id": "madame", "text": "I'd like a word with Madame."}, {"id": "upstairs", "text": "What goes on upstairs?"}]
			return _page("gus", "\"Evening. This is Madame Lavigne's house. You here to spend money, or to talk?\"", opts)
		"madame":
			return _page("gus", "\"Office at the back. Knock first. She doesn't care for surprises - the last man who surprised her "
				+ "is still looking for his teeth.\"", [{"id": "upstairs", "text": "What goes on upstairs?"}])
		"upstairs":
			return _page("gus", "\"What goes on upstairs is between the guests, the girls and Madame. You want to go up, you settle "
				+ "it with her first, and you treat the girls like you'd want your sister treated. Anybody forgets that, I remind him.\"")
	return {}


# ------------------------------------------------------------------ Madame Lavigne

func _odette(step: String, ctx: Dictionary) -> Dictionary:
	var c := u()
	var n := _night(ctx)
	var job := String(c.flag("odette_job"))
	match step:
		"hello":
			if job == "crossed":
				return _page("odette", "\"You took my fifty dollars, Mr. Mercer, and the police took my front door off its hinges. "
					+ "I don't do business with a man twice. Gus will see you out.\"")
			var opts := []
			if job == "":
				opts.append({"id": "house", "text": "What kind of house is this?"})
				opts.append({"id": "costs", "text": "Gus says nobody gets hurt here. That must cost."})
			elif job == "asked":
				opts.append({"id": "done", "text": "It's done. Malloy will keep the precinct off your door."})
			if job == "done" and c.active("house", n) and int(c.arrangements.house.paid_until) - n <= 2:
				opts.append({"id": "week", "text": "Malloy's week is nearly up. He wants %s now." % Rackets.dollars(c.price("house"))})
			if String(c.flag("nell")) == "pressing":
				opts.append({"id": "nell", "text": "About Nell Brannigan."})
			if String(c.flag("inspection")) == "pending" and c.knows("pettit_book"):
				opts.append({"id": "pettit", "text": "Inspector Pettit won't trouble you. He owes Clara Voss three hundred dollars."})
			if String(c.flag("lottie")) == "asked":
				opts.append({"id": "tell_lottie", "text": "Lottie's saving to run out on her debt."})
			var greet := "\"Mr. Mercer. Rourke's man, they tell me. Sit. I don't serve drinks in here and I don't give credit.\""
			if job == "done":
				greet = "\"Mr. Mercer.\" She doesn't look up from the ledger. \"The house is quiet. I like it quiet.\""
			if c.bohemia_closed(n):
				greet = "\"Sit down, if you can find a chair they didn't break.\""
			return _page("odette", greet, opts)
		"house":
			return _page("odette", "\"The kind men pay for and pretend not to know about. Clean rooms, a doctor on Thursdays, the "
				+ "girls keep half, and nobody is hurt under my roof. I ran a house on Basin Street for nine years before the "
				+ "reformers came. Chicago is more honest - here they only want to be paid.\"",
				[{"id": "costs", "text": "Who do you pay?"}])
		"costs":
			c.flags.bohemia_known = true
			return _page("odette", "\"The patrolman has his envelope at ten every night - that keeps the street sweet. It does not "
				+ "keep the Captain sweet. Sergeant Malloy can. I want a regular arrangement with Malloy, and I want it to go "
				+ "through a man who isn't me. Forty dollars a week. Here is fifty: the ten is for your trouble.\"",
				[{"id": "take_job", "text": "I'll see Malloy."}, {"id": "bye", "text": "Find somebody else."}])
		"take_job":
			c.flags.odette_job = "asked"
			c.flags.odette_money = 5000
			rackets.money += 5000
			c.note(n, "Madame Lavigne gave you fifty dollars to square Sergeant Malloy for her house.")
			return _page("odette", "\"He drinks in my lounge most nights after ten. He'll tell you he has never seen me. Let him.\"",
				[], _fx({"case": true, "notice": "In your notebook: Madame Lavigne's arrangement."}))
		"done":
			c.flags.odette_job = "done"
			c.change_trust("odette", 1)
			if not c.active("house", n):
				c.flags.odette_lied = true  # she will find out when the precinct comes
			var learnt := c.learn("quilty_bohemia", n)
			return _page("odette", "\"Good.\" She turns the ledger round so you can read one line. A name, a Tuesday, a sum. "
				+ "\"Since you are protecting this house, you may as well know who else it protects. Alderman Quilty "
				+ "likes Mae on Tuesdays. Remember that you never read it.\"",
				[], _fx({"case": true, "notice": "You know something about Alderman Quilty." if learnt else ""}))
		"week":
			var cost := c.price("house")
			rackets.money += cost
			return _page("odette", "\"Of course he does. Every week a little more, like a tide.\" She counts out %s. "
				% Rackets.dollars(cost) + "\"Tell him the French have long memories.\"")
		"nell":
			return _page("odette", "\"Nell Brannigan wants me to buy her rye at twice what it's worth, or my windows start breaking. "
				+ "I have outlasted worse women than Nell. Do I need to?\"",
				[{"id": "nell_talk", "text": "Let me talk to her."}, {"id": "nell_pay", "text": "Pay her. Windows cost more."}])
		"nell_talk":
			c.flags.odette_nell = true
			return _page("odette", "\"She drinks at the Golden Lantern. Be careful - Nell smiles right up until she doesn't.\"")
		"nell_pay":
			c.flags.nell = "deal"
			c.change_trust("odette", -1)
			c.note(n, "Madame Lavigne pays Nell Brannigan's price for her rye, and thinks less of you for the advice.")
			return _page("odette", "\"How very practical of you.\"")
		"pettit":
			c.flags.inspection = "dropped"
			c.use("pettit_book")
			c.change_trust("odette", 1)
			c.flags.favour_odette = int(c.flag("favour_odette", 0)) + 1
			c.note(n, "Inspector Pettit tore up his report on the Bohemia.")
			return _page("odette", "\"Three hundred dollars on the horses. A man who can't pick a horse shouldn't inspect hotels.\" "
				+ "For the first time she smiles. \"I owe you, Mr. Mercer. I pay what I owe.\"", [], _fx({"case": true}))
		"tell_lottie":
			c.flags.lottie = "told"
			c.change_trust("odette", 1)
			c.change_trust("lottie", -3)
			var knew := c.learn("pettit_book", n)
			c.note(n, "You told Madame Lavigne that Lottie Sayers meant to run.")
			return _page("odette", "\"Thank you. Lottie will stay until her board is paid. That's the arrangement she made.\" She "
				+ "writes something down. \"Since we are sharing: Inspector Pettit owes Clara Voss three hundred dollars. "
				+ "Clara thinks I don't know.\"", [], _fx({"case": true, "notice": "You know something about Inspector Pettit." if knew else ""}))
	return {}


# ------------------------------------------------------------------ the lounge

func _lottie(step: String, ctx: Dictionary) -> Dictionary:
	var c := u()
	var n := _night(ctx)
	match step:
		"hello":
			if String(c.flag("lottie")) == "told":
				return _page("lottie", "\"You told her. Of course you did. Men like you always do the sums.\" She turns back to the window.")
			return _page("lottie", "\"I'm off the clock until somebody settles with Gus. You buying, or just looking at the wallpaper?\"",
				[{"id": "talk", "text": "Just talking."}, {"id": "how", "text": "How did you end up here?"},
				{"id": "stay", "text": "You don't sound like you mean to stay."}])
		"talk":
			return _page("lottie", "\"Talking's free. Most men don't know what to do with free.\"",
				[{"id": "how", "text": "How did you end up here?"}])
		"how":
			return _page("lottie", "\"Four years taxi-dancing at the Paradise, ten cents a song. Ruby's girls. The Bird and me shared "
				+ "a room on Halsted Street when she was nobody - ask her about the landlady's cat. Here the money's better. Madame "
				+ "keeps the books, so Madame keeps us.\"", [{"id": "stay", "text": "You don't sound like you mean to stay."}])
		"stay":
			c.flags.lottie = "asked" if String(c.flag("lottie")) == "" else c.flag("lottie")
			return _page("lottie", "\"I owe Madame sixty dollars board. Every week I pay, and every week it's still sixty. My sister "
				+ "has a room in Milwaukee. You give me sixty and I'm on the morning train - and I'll tell you something about "
				+ "Sergeant Malloy that's worth more than that.\"",
				[{"id": "free", "text": "Here's sixty. Catch your train."}, {"id": "bye", "text": "Not my business."}])
		"free":
			if not _pay(6000):
				return _page("lottie", "\"Come back when your pockets match your manners.\"")
			c.flags.lottie = "freed"
			c.flags.lottie_night = n
			c.change_trust("lottie", 3)
			c.change_trust("odette", -1)
			var learnt := c.learn("malloy_nell", n)
			c.note(n, "You paid Lottie Sayers' board. She's taking the morning train to Milwaukee.")
			return _page("lottie", "She folds the bills twice and puts them in her shoe. \"Malloy takes a cut of Nell Brannigan's "
				+ "liquor money to leave her trucks alone. Every Friday, at the cooperage. Madame doesn't know I know. Thank you, "
				+ "Danny.\" It's the first time anybody here has used your name.",
				[], _fx({"case": true, "notice": "You know something about Sergeant Malloy." if learnt else ""}))
	return {}


func _mae(step: String) -> Dictionary:
	match step:
		"hello":
			return _page("mae", "\"I don't talk to men who haven't settled with Gus. Nothing personal.\"",
				[{"id": "madame", "text": "What's Madame like to work for?"}])
		"madame":
			return _page("mae", "\"Fair, for a woman who owns your debts. She pays the doctor and she pays the police. She also "
				+ "remembers every dollar. Don't get ideas about any of us - Gus has a long memory too.\"")
	return {}


func _clara(step: String, ctx: Dictionary) -> Dictionary:
	var c := u()
	var n := _night(ctx)
	match step:
		"hello":
			var opts := [{"id": "selling", "text": "What are you selling, Clara?"}]
			return _page("clara", "\"Mr. Mercer. Win, place or show? Or are you after something I don't keep on the board?\"", opts)
		"selling":
			if c.knows("pettit_book"):
				return _page("clara", "\"You already bought what I had worth buying. Use it gently. A frightened inspector is worse "
					+ "than an honest one.\"")
			return _page("clara", "\"Names. Debts. Who owes who, and how badly. Thirty dollars buys you a city official who'd sign "
				+ "anything to keep his job and his wife.\"", [{"id": "buy", "text": "Here's thirty."}])
		"buy":
			if not _pay(3000):
				return _page("clara", "\"I don't run a tab, sugar. Not even for Rourke's people.\"")
			var learnt := c.learn("pettit_book", n)
			c.change_trust("clara", 1)
			return _page("clara", "\"Harold Pettit. City licensing - he says which hotels are hotels. He owes me three hundred dollars "
				+ "on horses that are still running somewhere. He'd rather die than have his wife know.\"",
				[], _fx({"case": true, "notice": "You know something about Inspector Pettit." if learnt else ""}))
	return {}


# ------------------------------------------------------------------ Sergeant Malloy

func _malloy(step: String, ctx: Dictionary) -> Dictionary:
	var c := u()
	var n := _night(ctx)
	match step:
		"hello":
			var opts := []
			if String(c.flag("odette_job")) in ["asked", "done"] and not c.active("house", n):
				opts.append({"id": "house", "text": "Madame Lavigne's compliments. Forty a week, through me."})
			elif c.active("house", n) and int(c.arrangements.house.paid_until) - n <= 2:
				opts.append({"id": "house", "text": "The Bohemia's week. %s." % Rackets.dollars(c.price("house"))})
			if c.heat >= 1.0:
				opts.append({"id": "heat", "text": "I need the Department to lose interest in me."})
			if c.knows("malloy_nell") and not c.used("malloy_nell"):
				opts.append({"id": "nell_cut", "text": "Nell Brannigan says hello. Or should I say, her Friday envelope?"})
			if String(c.flag("nell")) == "refused":
				opts.append({"id": "rousting", "text": "Nell Brannigan's men put a brick through the Bohemia's window."})
			return _page("malloy", "\"Mercer. Sit down, you're in my light. I'm not here, by the way. I'm at my sister's in Cicero.\"", opts)
		"house":
			var cost := c.price("house")
			if not _pay(cost):
				return _page("malloy", "\"Come back when you can count to %s.\"" % Rackets.dollars(cost))
			var first := not c.arrangements.has("house")
			c.pay_week("house", n)
			c.flags.malloy_knows = true
			c.note(n, "You paid Sergeant Malloy %s for the Bohemia's week." % Rackets.dollars(cost))
			var rise := Rackets.dollars(c.price("house"))
			return _page("malloy", ("\"Tell the Frenchwoman the precinct has lost interest in her doorstep. " if first else "\"Much obliged. ")
				+ "Next week it's %s. Things get dearer every week, Mercer. You'll find that's true of everything.\"" % rise,
				[], _fx({"case": true}))
		"heat":
			var cost := 2500 * int(ceil(c.heat / 2.0))
			return _page("malloy", "\"Losing interest is expensive. A report gets mislaid, a description stops matching. Call it %s.\""
				% Rackets.dollars(cost), [{"id": "heat_pay", "text": "Done."}, {"id": "bye", "text": "Too rich for me."}])
		"heat_pay":
			var cost := 2500 * int(ceil(c.heat / 2.0))
			if not _pay(cost):
				return _page("malloy", "\"Then the Department stays interested.\"")
			c.heat = maxf(0.0, c.heat - 2.0)
			c.flags.malloy_knows = true
			c._scrutinise("malloy", 1.0)
			c.note(n, "Sergeant Malloy made a report go missing. It cost you %s." % Rackets.dollars(cost))
			return _page("malloy", "\"There. You're a fella who was never there. Like me.\"", [], _fx({"heat": true, "case": true}))
		"nell_cut":
			c.use("malloy_nell")
			c.change_trust("malloy", -2)
			c.flags.malloy_grudge = true
			if c.arrangements.has("house"):
				c.arrangements.house.renewals = 0  # back to the first week's price, for good
				c.flags.malloy_locked = true
			c.note(n, "You let Malloy know you know about Nell Brannigan's Fridays. His price stopped rising. So did his smile.")
			return _page("malloy", "He puts his glass down very carefully. \"You've got a mouth on you, Mercer. Fine. Forty a week "
				+ "for the Frenchwoman, and it stays forty. But a man who keeps that kind of book should keep his own very clean.\"",
				[], _fx({"case": true}))
		"rousting":
			return _page("malloy", "\"Bricks are cheap. A warrant for a warehouse full of Canadian rye - that's thirty dollars of "
				+ "my evening.\"", [{"id": "roust_pay", "text": "Thirty. Pay her a visit."}, {"id": "bye", "text": "Never mind."}])
		"roust_pay":
			if not _pay(3000):
				return _page("malloy", "\"Then Nell keeps her rye and you keep your bricks.\"")
			c.flags.nell = "rousted"
			c.change_trust("nell", -3)
			c.change_trust("odette", 1)
			c.flags.favour_malloy = 0
			c.add_heat(0.5)
			c.note(n, "Malloy's men raided Nell Brannigan's warehouse at the cooperage. She knows who paid for it.")
			return _page("malloy", "\"Friday, then. Nell won't love you for it.\"", [], _fx({"case": true}))
	return {}


# ------------------------------------------------------------------ Nell Brannigan

func _nell(step: String, ctx: Dictionary) -> Dictionary:
	var c := u()
	var n := _night(ctx)
	var state := String(c.flag("nell"))
	match step:
		"hello":
			if state == "rousted":
				return _page("nell", "\"You set Malloy's flatfoots on my warehouse. I lost three trucks and a driver who has a wife. "
					+ "There's no more road for you on this side of the river, Mercer. Walk careful.\"")
			var opts := [{"id": "road", "text": "What's your road, Mrs. Brannigan?"}]
			if state == "pressing":
				opts.append({"id": "bohemia", "text": "Madame Lavigne doesn't want your rye."})
			return _page("nell", "\"You're the fella who carries Rourke's bag. I've nothing against Rourke. I've nothing against anyone "
				+ "who stays out of my road.\"", opts)
		"road":
			return _page("nell", "\"Canadian rye, off the boats at Calumet, through the yards, into half the glasses on this side of "
				+ "the river. Brannigan drove it for ten years and the Outfit shot him for it. I've driven it for three. "
				+ "The Lantern drinks mine. So should the Bohemia.\"")
		"bohemia":
			return _page("nell", "\"Then she can buy her windows by the dozen.\"",
				[{"id": "deal", "text": "Twenty off your price and she takes your rye."}, {"id": "refuse", "text": "Leave her house alone, Nell."}])
		"deal":
			c.flags.nell = "deal"
			c.flags.favour_nell = int(c.flag("favour_nell", 0)) + 1
			c.change_trust("nell", 1)
			c.note(n, "You brokered peace: the Bohemia buys Nell Brannigan's rye at twenty off. Nell owes you one.")
			return _page("nell", "She spits in her palm and holds it out. \"Twenty off. Tell the Frenchwoman my rye is better than "
				+ "her girls' manners. And you - I owe you one. I always pay.\"", [], _fx({"case": true}))
		"refuse":
			c.flags.nell = "refused"
			c.flags.nell_night = n
			c.change_trust("nell", -1)
			c.note(n, "You told Nell Brannigan to leave the Bohemia alone.")
			return _page("nell", "\"Did I ask what you wanted?\" She finishes her drink. \"Go home, Mercer.\"", [], _fx({"case": true}))
	return {}


# ------------------------------------------------------------------ the beat

func _beat(district: String, step: String, ctx: Dictionary) -> Dictionary:
	var c := u()
	var n := _night(ctx)
	var who := "beat:" + district
	var name := Corruption.beat_name(district)
	var disp := Corruption.disposition(district)
	match step:
		"hello":
			if c.looks_away(district, n):
				return _page(who, "\"Mercer. Quiet night. Let's keep it that way.\"", _beat_week_options(district, n))
			if c.trust_of(who) <= -2:
				return _page(who, "\"Move along, Mercer. I remember you.\"")
			var opts := [{"id": "dinner", "text": "Buy yourself a dinner, officer. ($5)"},
				{"id": "regular", "text": "How about a regular understanding? (%s a week)" % Rackets.dollars(c.price(who))}]
			var line: String = {"honest": "\"Evening. Help you with something?\"", "frightened": "\"Evening.\" He glances up the street before he looks at you.",
				"opportunist": "\"Evening, Mercer. Cold enough for you?\"", "kept": "\"Evening. Lot of traffic at the Bohemia tonight.\"",
				"rourke": "\"Mercer. How's the big fella?\""}.get(disp, "\"Evening.\"")
			return _page(who, line, opts)
		"dinner", "regular":
			var why := c.refusal(district)
			if why == "honest":
				c.refused_by(district, n)
				return _page(who, "\"Put that away before I decide I saw it. I'll be remembering your face, Mercer.\"", [], _fx({"heat": true, "case": true}))
			if why == "scared":
				return _page(who, "\"Not tonight. The sergeant's been asking questions up and down the beat.\"")
			if why == "hot":
				return _page(who, "\"With the precinct looking at you? Nobody on this force will be seen taking your money now.\"")
			var cost := Corruption.SQUARE if step == "dinner" else c.price(who)
			if not _pay(cost):
				return _page(who, "\"Generous. Come back when you've got it.\"")
			if step == "dinner":
				c.square(district, n)
			else:
				c.pay_week(who, n)
				c.note(n, "%s: %s a week to look the other way." % [name, Rackets.dollars(cost)])
			var thanks: String = {"kept": "\"Madame's man already sees to me. But a fella can have two friends.\"",
				"rourke": "\"Sure. Rourke'll hear I'm your friend too - that's how it works out here.\"",
				"frightened": "He takes it without looking at it. \"I never saw you.\""}.get(disp, "\"Much obliged. I'm a little short-sighted at night.\"")
			var fx := {"case": true}
			if disp == "rourke":
				fx["rourke_hears"] = true
			return _page(who, thanks, [], _fx(fx))
		"week":
			var cost2 := c.price(who)
			if not _pay(cost2):
				return _page(who, "\"Short this week? So's my eyesight, Mercer.\"")
			c.pay_week(who, n)
			c.note(n, "You paid %s another week: %s." % [name, Rackets.dollars(cost2)])
			return _page(who, "\"Next week it's a little more. Coal's gone up.\"", [], _fx({"case": true}))
	return {}



func _beat_week_options(district: String, n: int) -> Array:
	var key := "beat:" + district
	if u().active(key, n) and int(u().arrangements[key].paid_until) - n <= 2:
		return [{"id": "week", "text": "Here's the week. (%s)" % Rackets.dollars(u().price(key))}]
	return []
