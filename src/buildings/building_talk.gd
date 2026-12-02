class_name BuildingTalk
extends RefCounted
## M016: what the people and things in the city's ordinary rooms say (pages
## like Conversations', which hands them on to this). A keeper or a neighbour
## speaks by the room's kind - a night clerk, a watchman, a tenant on the
## stairs, a woman in her own kitchen who wants to know what Danny is doing in
## it - and remembers having met him (BuildingStates); a thing to read gives
## words made for its building (the names on the mailboxes, the price card,
## the register). Nothing changes hands here. Text only; every line has a
## stable id for a recording later (VoiceHooks).

const READ_NAMES := {
	"stair_hall": "The mailboxes", "flat": "The letter", "corner_shop": "The price card", "diner": "The menu board",
	"hotel_lobby": "The register", "rooming_house": "The house rules", "office": "The papers", "storage": "The shipping tags",
	"workshop": "The chalkboard", "pool_hall": "The slate", "nightclub": "The drinks card", "chapel": "The parish notices",
}

const PRICES := {
	"cigar store": "CREMO 5c - EL PRODUCTO 10c - THE TRIBUNE 2c - TELEPHONE 5c. A card under it: NO CREDIT, NO KIDDING.",
	"tailor": "SUITS PRESSED 35c - CUFFS TURNED 50c - ALTERATIONS WHILE YOU WAIT. Somebody's best suit hangs ready, a ticket on the sleeve.",
	"laundry": "SHIRTS 10c - COLLARS 2c - NO TICKET, NO LAUNDRY. The irons tick as they cool.",
	"shoe repair": "HALF SOLES 60c - HEELS 25c - SHINE 5c. A row of shoes with chalk marks on the soles.",
	"candy store": "PENNY CANDY - EGG CREAM 5c - MALTED 10c. The jars have been fingered all day.",
	"dry goods": "THREAD 5c - BUTTONS BY THE CARD - CALICO 15c A YARD. CASH ONLY.",
	"delicatessen": "CORNED BEEF 35c LB - PICKLES 2 FOR 5c - RYE 10c. A salami hangs over the slicer like a promise.",
	"drugstore": "BROMO-SELTZER 25c - MALTED MILK 15c - PRESCRIPTIONS AFTER HOURS: RING TWICE.",
	"bakery": "RYE 10c - KAISER ROLLS 2c - POPPYSEED CAKE 25c. The first loaves come out at four.",
}

const LETTERS := [
	"A letter from the old country, in Polish, folded and unfolded so often it is soft as cloth. A photograph of a girl in a white dress is tucked in it.",
	"A rent notice: PAYMENT OVERDUE - FINAL NOTICE. Somebody has done sums on the back in pencil and given up halfway.",
	"A pawn ticket, a wedding ring, $4. Due Saturday.",
	"A letter from a son in Detroit: the Ford plant is laying off, he says, but don't worry, Ma.",
]

const OFFICE_PAPERS := [
	"Invoices, a scale book, a calendar from a coal company with the wrong month showing. A memo: SEE MR. B ABOUT THE TRUCK.",
	"A ledger left open: credits in black, debits in red, more red than black. Someone has underlined a total twice.",
	"Shipping orders and a list of names with amounts beside them. Some names have a tick. One has a cross.",
]

const SHIPPING := [
	"Tags in a grease-pencil hand: CANNED TOMATOES - ROSELAND. MACHINE PARTS - RETURN TO SENDER. One crate has no tag at all.",
	"BURLAP 40 BALES - HOLD FOR PICKUP. A note pinned to a crate: NOT THESE. ASK FIRST.",
	"Crates stencilled HARDWARE that clink like no hardware ever did.",
]

const WORKSHOP_JOBS := [
	"The chalkboard: HUDSON - BRAKES - THURS. PACKARD - DON'T TOUCH (OWNER). REO TRUCK - WAITING ON PARTS.",
	"The chalkboard: 40 BARRELS - BREWERY (NEAR BEER) - FRIDAY. A cartoon of the foreman, rubbed half out.",
	"The chalkboard: NIGHT SHIFT - 6 MEN. Underneath: KOWALCZYK OWES THE KITTY 50c.",
]

const LOCAL_TALK := {
	"riverside": ["The Copper Owl's never dark before four.", "Rourke's people keep the ward quiet. Mostly.",
		"The beat cop on Marlowe takes his coffee at Novak's."],
	"yards": ["The night freight comes through at two. You can set your watch by the shaking.",
		"The union men are talking strike again. They always are.", "Dutch's coffee would strip paint."],
	"halloran": ["The alderman's men were round with the turkeys already. Election's coming.",
		"The Bijou's showing the gangster picture again. Everybody's an expert now.", "City Hall works all night. On what, nobody says."],
	"market": ["The El shakes the plates off the shelf, but you get used to it.",
		"Somebody's been collecting from the stalls who isn't the market master.", "St. Casimir's bell is cracked. You can hear it."],
	"terrace": ["The Belvedere's guests don't walk. They get driven two blocks.",
		"The Paradise girls work harder than the men at the yards.", "The police come round here when they're asked. Politely."],
}

## M016: who keeps a place (and greets him by what the district has heard of him), and how by mood.
const KEEPERS := ["shopkeeper", "counterman", "night clerk", "landlady", "proprietor", "bartender", "sexton"]
const KEEPER_MOODS := {
	"deferential": ["\"Evening, Mr. Mercer. What can I do for you?\" Straightening up as he says it.",
		"\"Mr. Mercer. Always a pleasure.\" It sounds rehearsed."],
	"friendly": ["\"Dimes! Come in, come in. What'll it be?\"", "A real smile. \"Mr. Mercer. Good to see you, honest.\""],
	"frightened": ["The colour goes out of a face. \"Mr. Mercer. W-what can I do for you? Anything at all.\"",
		"Hands flat on the counter where you can see them. \"We don't want no trouble, Mr. Mercer.\""],
}

const ROLE_HELLO := {
	"tenant": ["A tenant on the stairs stops, a bag of washing on her hip. \"You lost, mister? Nobody here owes anybody money. Not this week.\"",
		"A man coming down the stairs in his undershirt looks you over. \"Who you looking for at this hour?\""],
	"resident": ["Somebody's home - and it's not yours. \"What are you doing in here? This is my home! Get out before I call the police!\"",
		"\"Mister, this is a private flat. Whatever you want, it's not here.\" The voice shakes, but the hand on the poker doesn't."],
	"shopkeeper": ["The shopkeeper puts down his paper. \"Evening. What can I get you?\"",
		"\"Help you, mister? We close soon.\""],
	"counterman": ["The counterman wipes the same patch of counter. \"Coffee? Pie's apple, or apple.\"",
		"\"Sit anywhere. The chili's been on since noon, it's only getting better.\""],
	"night clerk": ["The night clerk looks up from a racing form. \"A room? We've got rooms. Cash in advance.\"",
		"\"Evening. Visiting a guest? I'll need a name.\""],
	"landlady": ["The landlady looks over her spectacles. \"Rooms are four dollars the week, no cooking, no women, no musicians.\"",
		"\"If it's about the room on the second floor, it's taken. If it's about Mr. Brennan, he's paid.\""],
	"clerk": ["A clerk working late jumps. \"We're closed! I mean - can I help you?\"",
		"\"The office is closed, mister. I'm only finishing the books.\""],
	"night watchman": ["The night watchman gets up from beside the stove, slowly. \"Staff only, mister. You got business here?\"",
		"\"This ain't a public place. Who sent you?\""],
	"mechanic": ["The mechanic wipes his hands on a rag that makes them dirtier. \"If it's about a car, come back in the morning.\"",
		"\"Staff only back here. You want a car fixed or you want trouble?\""],
	"proprietor": ["The proprietor racks the balls without looking up. \"Table's two bits an hour. Settle with me, not the kid.\"",
		"\"You shoot, or you just watch?\""],
	"bartender": ["The bartender sets out a glass of ice and a bottle of ginger ale. \"Setups only, mister. What you put in it's your business.\"",
		"\"Evening. The band's on its break. You look like a man who needs a setup.\""],
	"sexton": ["An old man straightening the hymnals looks up. \"Church is open all night. God doesn't keep hours.\"",
		"\"Light a candle, if you like. A nickel in the box, if you've got one.\""],
	"customer": ["A customer gives you the once-over and goes back to minding his own business.",
		"\"Don't mind me, I'm just waiting on my order.\""],
	"worshipper": ["A woman in the front pew doesn't look round. Her lips keep moving.",
		"An old man with his hat in his hands nods to you, once."],
}

var conv_ref: WeakRef
var directory: BuildingDirectory
var rackets: Rackets


func _init(p_conv: Conversations, p_directory: BuildingDirectory) -> void:
	conv_ref = weakref(p_conv)
	directory = p_directory
	rackets = p_conv.rackets


static func handles(who: String) -> bool:
	return who.begins_with("occ/") or who.begins_with("read/")


func speaker(who: String) -> String:
	var r := directory.record_of(who)
	if r.is_empty():
		return who
	if who.begins_with("read/"):
		return READ_NAMES.get(r.template, "Something to read")
	var n := BuildingDirectory.occupant_of(who)
	var occ: Array = r.occupants
	if n < 0 or n >= occ.size():
		return "Somebody"
	return String(occ[n].name) if directory.states.has_met(r.id, n) else String(occ[n].role).capitalize()


func _conv() -> Conversations:
	return conv_ref.get_ref() as Conversations


func say(who: String, step: String, context: Dictionary) -> Dictionary:
	var r := directory.record_of(who)
	if r.is_empty():
		return {}
	if who.begins_with("read/"):
		if step != "hello":
			return {}
		directory.states.mark_read(r.id)
		var page := _conv()._told(who, read_text(r), [{"id": "bye", "text": "Leave it be."}])
		page["speaker"] = speaker(who)
		return page
	var n := BuildingDirectory.occupant_of(who)
	var occ: Array = r.occupants
	if n < 0 or n >= occ.size():
		return {}
	var o: Dictionary = occ[n]
	var role := String(o.role)
	var gun := int(context.get("gun_out", 0))
	match step:
		"hello":
			if gun > 0:
				return _page(who, "\"Mister - mister, put that away. I don't want trouble. Please.\"",
					[{"id": "holster", "text": "(Put it away.)"}])
			var first := directory.states.meet(r.id, n)
			var lines: Array = ROLE_HELLO.get(role, ["\"Evening.\""])
			var text: String = lines[(int(r.seed) + n) % lines.size()]
			var mood := "polite"
			if role in KEEPERS:  # M016: what the district has heard of him shows in how he is met
				mood = String(Standing.read(rackets, r.district).moods.shopkeepers)
			if mood != "polite":
				text = KEEPER_MOODS[mood][(int(r.seed) + rackets.night) % (KEEPER_MOODS[mood] as Array).size()]
			elif not first and role in KEEPERS:
				text = "\"You again. %s\"" % ["Evening.", "Back so soon?", "The usual?"][(int(r.seed) + rackets.night) % 3]
			var opts := [{"id": "place", "text": "What sort of place is this?"}]
			if role != "resident":
				opts.append({"id": "talk", "text": "What's the talk around here?"})
			opts.append({"id": "bye", "text": "Wrong door. Sorry." if role == "resident" else "Never mind."})
			return _page(who, text, opts)
		"holster":
			return say(who, "hello", context.merged({"gun_out": 0}, true))
		"place":
			return _page(who, "\"%s\" %s" % [_place_line(r), _hours_line(r, float(context.get("minute", 0.0)))], [{"id": "talk", "text": "What's the talk around here?"}])
		"talk":
			var pool: Array = LOCAL_TALK.get(r.district, LOCAL_TALK.riverside)
			var heard: Array = (Standing.read(rackets, r.district).reasons as Array).filter(
				func(x: String) -> bool: return not x.begins_with("you're Rourke's man"))
			if not heard.is_empty() and (int(r.seed) + rackets.night) % 2 == 0:  # M016: they have heard about him
				var what: String = heard[(int(r.seed) + rackets.night) % heard.size()]
				return _page(who, "\"Folks say %s. Not that I'd repeat it.\" A look that says it just was." % what, [])
			return _page(who, "\"%s\"" % pool[(int(r.seed) + rackets.night) % pool.size()], [])
	return {}


func _page(who: String, text: String, options: Array) -> Dictionary:
	var page := _conv()._page(who, text, options)
	page["speaker"] = speaker(who)
	return page


func _place_line(r: Dictionary) -> String:
	var name: String = r.name if String(r.name) != "" else "This"
	match String(r.template):
		"stair_hall", "flat":
			return "Flats. Eight families and one bathroom on every floor. %s's no palace." % ("It" if String(r.name) == "" else name)
		"storage":
			return "A warehouse, mister. Things come in, things go out. I watch."
		"workshop":
			return "A shop. We fix what's broke and build what isn't."
		"chapel":
			return "The house of God, son. Even at this hour."
	return String(r.purpose)


func _hours_line(r: Dictionary, minute: float) -> String:
	var h: Array = r.hours
	if BuildingCatalog.in_day(r, minute):  # M018
		return "We close at %s." % _clock(float(r.day[1]))
	if h.is_empty():
		return "We're open all night." if fposmod(minute, 1440.0) < 360.0 or fposmod(minute, 1440.0) >= 1140.0 else "We're open all hours."
	return "We close at %s." % _clock(float(h[1]))


static func _clock(minute: float) -> String:
	var m := int(minute) % (24 * 60)
	var hh := m / 60
	var mm := m % 60
	return "%d:%02d %s" % [12 if hh % 12 == 0 else hh % 12, mm, "AM" if hh < 12 else "PM"]


## The words on the thing to read in building `r` (its own, from its seed and kind).
func read_text(r: Dictionary) -> String:
	var seed := int(r.seed)
	match String(r.template):
		"stair_hall":
			var names: Array = []
			for k in 6:
				names.append(String(BuildingCatalog.LAST[(seed / (k + 3) + k * 7) % BuildingCatalog.LAST.size()]).to_upper())
			return "Six mailboxes, the names on cards: %s - and one card left blank. Somebody has scratched out a name and written MOVED, NO ADDRESS." % ", ".join(names.slice(0, 5))
		"flat":
			return LETTERS[seed % LETTERS.size()]
		"corner_shop":
			return PRICES.get(String(r.kind), "Prices in white paint on the window, backwards from in here.")
		"diner":
			return "CHILI 15c - HAM & EGGS 25c - PIE 10c - COFFEE 5c, BOTTOMLESS (DON'T TEST IT). Chalked underneath: NO CREDIT TO GANGSTERS OR POLICEMEN."
		"hotel_lobby":
			return "The register: four names tonight. %s, Milwaukee. J. Smith, Detroit. J. Smith, Detroit - a different hand. And a line nobody signed, a room paid for in advance." % BuildingCatalog.person_name(seed, false)
		"rooming_house":
			return "HOUSE RULES. Rent in advance. No cooking in rooms. No visitors after ten. No musicians. Lights out at midnight. - MGT."
		"office":
			return OFFICE_PAPERS[seed % OFFICE_PAPERS.size()]
		"storage":
			return SHIPPING[seed % SHIPPING.size()]
		"workshop":
			return WORKSHOP_JOBS[seed % WORKSHOP_JOBS.size()]
		"pool_hall":
			return "The slate: who owes. MICKEY 75c. THE SWEDE 40c. COPPER JOE - FORGET IT. Somebody has added RIVERSIDE - ? and rubbed it out."
		"nightclub":
			return "SETUPS ONLY. Ginger ale 50c, ice 25c, White Rock 50c. The management is not responsible for what you bring."
		"chapel":
			return "Notices: the parish picnic (postponed), a collection for the Hruska family (the fire), confessions Saturday 4 to 6, and in a child's hand, PRAY FOR MY DAD HE IS AT THE YARDS."
	return "Nothing worth reading."
