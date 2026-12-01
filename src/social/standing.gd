class_name Standing
extends RefCounted
## M016: how the people of a district see Danny, worked out (pure) from what
## they could know - never from what he did where nobody saw or heard:
## - the talk that has reached somebody of that district (Rumours: what one
##   person knows the people they talk to hear the next night), older talk
##   counting less;
## - that he is Rourke's man, which his own ward knows (he lives there; the
##   other districts only once talk of him reaches them);
## - work he has done there (Leon's freight in the yards, the Bijou's reel in
##   Halloran Square, Kaz Wrobel in the market...);
## - what a copper saw (at Duggan's Packard) - the police go by evidence.
## Out of it come a few plain quantities - how well he is known there, fear,
## goodwill, respect, evidence - with the reasons in words, and from those a
## mood for each kind of person: civilians (indifferent, curious, wary),
## shopkeepers (polite, deferential, friendly, frightened), gangsters
## (competitive, respectful, wary), the police (indifferent, watchful,
## suspicious, hostile) and his acquaintances in the ward (familiar, warm,
## admiring). There is no score for "good" or "bad" and nobody knows more than
## the talk has told them. The street's exchanges, the shopkeepers' greetings
## and the beat cops' remarks follow these moods; the Journal shows them.

const GROUPS := ["civilians", "shopkeepers", "gangsters", "police", "acquaintances"]
## Who belongs to which district, for the talk that reaches it.
const PEOPLE := {
	"riverside": ["novak", "sal", "augie", "lindqvist", "eddie", "rourke", "quilty", "lefty", "pettibone", "bird"],
	"yards": ["dutch", "leon", "walt"],
	"halloran": ["feeney"],
	"market": [],
	"terrace": [],
}
const HOME := "riverside"
## A rumour's weight on fear, goodwill and respect - and what people say it is.
const TALK := {
	"threat": [1.0, -0.5, 0.3, "you lean on shopkeepers"],
	"shot": [2.5, -1.5, 0.5, "there was shooting, and your name in it"],
	"ran_down": [1.0, -1.0, 0.0, "you ran somebody down"],
	"ran_down_dead": [2.5, -2.0, 0.0, "you ran a man down and killed him"],
	"job_beaten": [1.5, 0.0, 2.0, "you beat Lefty Moran with your fists"],
	"job_killed": [3.0, -1.0, 1.5, "Lefty Moran is dead, and you know why"],
	"job_backed_down": [1.0, 0.0, 1.5, "Lefty Moran backed down to you"],
	"job_deal": [0.0, 0.5, 0.5, "you talked Lefty Moran round"],
	"job_returned": [0.0, 1.0, 0.5, "you got Lindqvist's money back"],
	"cafe_seen": [2.0, -1.0, 1.0, "you were seen by Duggan's Packard"],
	"favour": [0.0, 1.0, 0.0, "you did a shopkeeper a good turn"],
	"paid": [0.0, 0.5, 0.0, "you pay what you owe"],
	"crate_run": [0.0, 0.5, 0.2, "you run errands for the yards"],
	"reel_returned": [0.0, 1.0, 0.0, "you found the Bijou's reel"],
	"freight_squared": [0.0, 1.0, 0.5, "you squared the freight business"],
	"freight_paid": [0.0, 1.0, 0.3, "you paid the shed gang out of your own pocket"],
	"freight_leaned": [1.0, -0.5, 1.0, "you showed Walt Haney your gun"],
	"freight_beaten": [1.0, 0.0, 1.5, "you beat Walt Haney"],
	"lefty_car_back": [0.0, 0.5, 0.0, "you gave Lefty his car back"],
	"lie": [0.0, -1.0, -0.5, "you lied to Rourke"],
	"short": [0.0, -0.5, 0.0, "you came up short"],
	"crate_dropped": [0.0, -0.5, -0.3, "you let Dutch down"],
	"reel_cancelled": [0.0, -0.5, 0.0, "you let Mr. Feeney down"],
	"freight_lapsed": [0.0, -0.5, -0.3, "you let Leon Sobczak down"],
}
const FADE := 0.85


## How the district sees him tonight: {known (0 a stranger .. 3 a name),
## fear, goodwill, respect, evidence, reasons: [String], moods: {group: mood}}.
static func read(r: Rackets, district: String) -> Dictionary:
	var s := {"known": 0, "fear": 0.0, "goodwill": 0.0, "respect": 0.0, "evidence": 0.0, "reasons": []}
	var heard := 0
	if district == HOME:
		s.known = 2
		_reason(s, "you're Rourke's man, and you live here")
	for item in r.rumours.items:
		if not _reached(item, district):
			continue
		var w: Array = TALK.get(String(item.kind), [])
		if w.is_empty():
			continue
		var f := pow(FADE, maxf(0.0, float(r.night - int(item.night))))
		s.fear += float(w[0]) * f
		s.goodwill += float(w[1]) * f
		s.respect += float(w[2]) * f
		heard += 1
		_reason(s, String(w[3]))
		if String(item.kind) in ["shot", "ran_down", "ran_down_dead", "cafe_seen", "job_killed"]:
			s.evidence += 0.5 * f  # the beat hears the street too
	_work_done(r, district, s)
	if r.cafe.seen and district in ["halloran", HOME]:
		s.evidence += 2.0 if district == "halloran" else 1.0
		_reason(s, "a copper saw you by Duggan's Packard")
	if heard >= 2 and district != HOME:
		s.known = maxi(int(s.known), 1)
		_reason(s, "you're Rourke's man - the word has got round")
	s.known = mini(3, int(s.known) + (1 if heard >= 4 else 0) + (1 if s.respect >= 3.0 else 0))
	s["moods"] = {}
	for g in GROUPS:
		s.moods[g] = mood(g, s)
	return s


static func _reached(item: Dictionary, district: String) -> bool:
	for person in item.known:
		if (PEOPLE.get(district, []) as Array).has(person):
			return true
	return false


static func _reason(s: Dictionary, why: String) -> void:
	if not (s.reasons as Array).has(why):
		(s.reasons as Array).append(why)


## The work he has done in a district, which the people there saw for themselves.
static func _work_done(r: Rackets, district: String, s: Dictionary) -> void:
	match district:
		"yards":
			if r.freight.stage == FreightJob.Stage.PAID:
				s.known = maxi(int(s.known), 2)
				s.respect += 1.0
				_reason(s, "you saw to North Branch Freight's crates")
		"halloran":
			if r.cafe.stage >= CafeJob.Stage.DONE:
				s.fear += 1.0
				_reason(s, "Duggan's Packard went up outside Rosie's (nobody says who)")
		"market":
			var L := r.quarters.leads
			if L.stall == QuarterLeads.Stall.SETTLED:
				s.known = maxi(int(s.known), 2)
				s.respect += 1.5
				s.goodwill += 1.0 if L.stall_how != "cut" else -0.5
				_reason(s, "you settled Kaz Wrobel's stall insurance")


## The mood of a kind of person towards him, from what the district knows.
static func mood(group: String, s: Dictionary) -> String:
	var known := int(s.known)
	var fear := float(s.fear)
	var goodwill := float(s.goodwill)
	var respect := float(s.respect)
	match group:
		"civilians":
			if fear >= 2.0:
				return "wary"
			return "curious" if known >= 2 else "indifferent"
		"shopkeepers":
			if fear >= 2.5:
				return "frightened"
			if goodwill >= 1.5:
				return "friendly"
			return "deferential" if known >= 2 else "polite"
		"gangsters":
			if respect >= 2.0:
				return "respectful"
			if fear >= 3.0:
				return "wary"
			return "competitive"
		"police":
			if float(s.evidence) >= 2.0:
				return "hostile"
			if float(s.evidence) >= 0.5:
				return "suspicious"
			return "watchful" if known >= 2 else "indifferent"
		"acquaintances":
			if respect >= 2.0:
				return "admiring"
			return "warm" if goodwill >= 1.0 else "familiar"
	return "indifferent"


## In a line, for the Journal: "Shopkeepers: deferential".
const MOOD_WORDS := {
	"indifferent": "don't know you from Adam", "curious": "know your face, and look twice", "wary": "keep out of your way",
	"polite": "are polite, no more", "deferential": "mind their manners with you", "friendly": "are glad to see you",
	"frightened": "are frightened of you", "competitive": "size you up", "respectful": "give you respect",
	"watchful": "keep an eye on you", "suspicious": "suspect you of something", "hostile": "would like to catch you at something",
	"familiar": "say hello", "warm": "are glad of you", "admiring": "look up to you",
}
