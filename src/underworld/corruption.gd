class_name Corruption
extends RefCounted
## M019: the city's corruption as Danny meets it (pure; kept in Rackets as
## `underworld`, saved with it). Not one meter: people, each with their own
## disposition, and what passes between them and Danny - a night's blind eye
## bought, a weekly arrangement (dearer each time it is renewed), favours
## owed, secrets known and used, trust gained and lost - and what the precinct
## has noticed (`heat`, never shown as a number). Every night it moves on by
## itself (new_night): arrangements fall due and lapse, heat cools, the
## Bohemia is raided unless somebody has squared it, a crossed sergeant sells
## Danny out. What it returns, the game shows and acts on (UnderworldLife).

## Each district's beat copper: [name, disposition]. honest: never takes;
## frightened: takes only while things are quiet; opportunist: takes;
## kept: already takes Madame Lavigne's envelope (and Danny's too); rourke:
## takes, and Rourke hears about it.
const BEATS := {
	"riverside": ["Patrolman Duffy", "opportunist"],
	"halloran": ["Patrolman Kearney", "honest"],
	"market": ["Patrolman Sobieski", "kept"],
	"terrace": ["Patrolman Whitlock", "frightened"],
	"yards": ["Patrolman Hagan", "rourke"],
}
## Money (cents): a night's blind eye; a week's arrangement and what each renewal adds.
const SQUARE := 500
const WEEKLY := 1500
const RISE := 500
## The Bohemia's protection through Sergeant Malloy: a week, and his rise.
const HOUSE_WEEKLY := 4000
const HOUSE_RISE := 1000
const WEEK := 7
## Above this the coppers won't be seen taking anything from him.
const TOO_HOT := 4.0
## Heat lost every night.
const COOL := 0.75
## The secrets there are to learn: id -> what Danny knows then.
const SECRETS := {
	"quilty_bohemia": "Alderman Quilty is a Tuesday regular at the Bohemia. Madame Lavigne keeps his name in her book.",
	"malloy_nell": "Sergeant Malloy takes a cut of Nell Brannigan's liquor money to leave her trucks alone.",
	"pettit_book": "Inspector Pettit of the city licensing office owes Clara Voss three hundred dollars on the horses.",
	"market_beat": "Patrolman Sobieski collects an envelope at the Bohemia's door every night at ten.",
}
const PEOPLE := {"odette": "Madame Lavigne", "lottie": "Lottie Sayers", "nell": "Nell Brannigan", "clara": "Clara Voss",
	"malloy": "Sergeant Malloy", "gus": "Gus", "mae": "Mae", "quilty": "Alderman Quilty", "pettit": "Inspector Pettit"}

var heat := 0.0
## district -> the night its copper looks away (a night's blind eye).
var squared := {}
## key ("beat:<district>", "house") -> {amount, paid_until (night), renewals, lapsed}
var arrangements := {}
## secret id -> {night (learnt), used}
var secrets := {}
## who -> trust (-3 .. 3)
var trust := {}
## who -> how much attention their dealings have drawn
var scrutiny := {}
## the story's state: odette_job (""/asked/paid/done/crossed), lottie (""/asked/freed/told), nell
## (""/pressing/deal/refused/rousted), malloy_knows (bool), money held for Malloy (cents), raid_night ...
var flags := {}
## What came of it lately: [{night, text}] (the journal's last few lines).
var log: Array = []


static func beat_name(district: String) -> String:
	return String(BEATS.get(district, ["The patrolman", "opportunist"])[0])


static func disposition(district: String) -> String:
	return String(BEATS.get(district, ["", "opportunist"])[1])


## Whether `district`'s copper looks away from a minor offence of Danny's tonight.
func looks_away(district: String, night: int) -> bool:
	if heat >= TOO_HOT:
		return false
	return int(squared.get(district, -1)) == night or active("beat:" + district, night)


## An arrangement that holds tonight.
func active(key: String, night: int) -> bool:
	var a: Dictionary = arrangements.get(key, {})
	return not a.is_empty() and not bool(a.get("lapsed", false)) and int(a.paid_until) >= night


## What the next week of `key` costs (the first at the base price, dearer each
## renewal after - unless Malloy's price was frozen by what Danny knows).
func price(key: String) -> int:
	var base := HOUSE_WEEKLY if key == "house" else WEEKLY
	var rise := HOUSE_RISE if key == "house" else RISE
	if not arrangements.has(key) or (key == "house" and bool(flags.get("malloy_locked", false))):
		return base
	return base + rise * (int(arrangements[key].get("renewals", 0)) + 1)


## Would `district`'s copper take a night's money now? "" yes, else why not.
func refusal(district: String) -> String:
	match disposition(district):
		"honest":
			return "honest"
		"frightened":
			if heat >= 1.5:
				return "scared"
	if heat >= TOO_HOT:
		return "hot"
	return ""


## A night's blind eye bought (the money is taken by the caller).
func square(district: String, night: int) -> void:
	squared[district] = night
	_scrutinise("beat:" + district, 0.5)
	note(night, "%s looks the other way tonight." % beat_name(district))


## An honest copper was offered money: he remembers, and so does the precinct.
func refused_by(district: String, night: int) -> void:
	add_heat(1.0)
	trust["beat:" + district] = clampi(int(trust.get("beat:" + district, 0)) - 2, -3, 3)
	note(night, "%s turned down your money - and won't forget it." % beat_name(district))


## A week paid on `key` (a new arrangement, or the next week of it).
func pay_week(key: String, night: int) -> void:
	var cost := price(key)
	var a: Dictionary = arrangements.get(key, {"renewals": -1, "paid_until": night - 1})
	a.renewals = int(a.get("renewals", -1)) + 1
	a.amount = cost
	a.paid_until = maxi(int(a.paid_until), night - 1) + WEEK
	a.lapsed = false
	arrangements[key] = a
	_scrutinise(key, 1.0)


func learn(secret: String, night: int) -> bool:
	if secrets.has(secret) or not SECRETS.has(secret):
		return false
	secrets[secret] = {"night": night, "used": false}
	return true


func knows(secret: String) -> bool:
	return secrets.has(secret)


func use(secret: String) -> void:
	if secrets.has(secret):
		secrets[secret].used = true


func used(secret: String) -> bool:
	return secrets.has(secret) and bool(secrets[secret].used)


func trust_of(who: String) -> int:
	return int(trust.get(who, 0))


func change_trust(who: String, by: int) -> void:
	trust[who] = clampi(trust_of(who) + by, -3, 3)


func flag(key: String, default: Variant = "") -> Variant:
	return flags.get(key, default)


func add_heat(amount: float) -> void:
	heat = clampf(heat + amount, 0.0, 10.0)


func _scrutinise(who: String, by: float) -> void:
	scrutiny[who] = float(scrutiny.get(who, 0.0)) + by


func note(night: int, text: String) -> void:
	log.append({"night": night, "text": text})
	if log.size() > 12:
		log = log.slice(log.size() - 12)


## A new night (`night`): the arrangements fall due, the heat cools, the
## Bohemia's luck, Malloy's temper. Returns what happened: [{kind, text}] -
## kinds: lapsed, raid, raid_off, tip, betrayal, nell (the city's own doings).
func new_night(night: int) -> Array:
	var out := []
	heat = maxf(0.0, heat - COOL)
	for who in scrutiny.keys():
		scrutiny[who] = maxf(0.0, float(scrutiny[who]) - 0.25)
	for key in arrangements.keys():
		var a: Dictionary = arrangements[key]
		if not bool(a.get("lapsed", false)) and int(a.paid_until) < night:
			a.lapsed = true
			var who := "Sergeant Malloy" if key == "house" else beat_name(String(key).trim_prefix("beat:"))
			change_trust(key, -1)
			var t := "%s's week ran out unpaid. The arrangement is off." % who
			if key == "house":
				t = "Nobody paid Malloy for the Bohemia this week. The house is on its own again."
				if bool(flags.get("malloy_knows", false)) and heat >= 1.0:
					add_heat(3.0)
					out.append({"kind": "betrayal", "text": "Malloy didn't get his money. He gave the Captain your name instead."})
			note(night, t)
			out.append({"kind": "lapsed", "text": t})
	# the Bohemia: protected, saved by Madame's telephone call, or raided
	if bool(flags.get("bohemia_known", false)) and not active("house", night):
		var rng := RandomNumberGenerator.new()
		rng.seed = 19320190 + night * 104729
		var since := night - int(flags.get("raid_night", -10))
		if since >= 3 and rng.randf() < 0.3 + heat * 0.08:
			if since >= WEEK and not bool(flags.get("quilty_called", false)):
				flags.quilty_called = true
				out.append({"kind": "raid_off", "text": "A raid on the Bohemia was called off at the last minute. Somebody made a telephone call."})
			else:
				flags.raid_night = night
				change_trust("odette", -1)
				out.append({"kind": "raid", "text": "The police raided the Bohemia. Madame Lavigne's house is closed tonight."})
			note(night, String(out[-1].text))
	if night - int(flags.get("raid_night", -10)) >= WEEK:
		flags.quilty_called = false
	# Malloy warns a man who pays him when the precinct is looking his way
	if active("house", night) and heat >= 2.5:
		out.append({"kind": "tip", "text": "A word from Malloy: the Captain's asking about you. Keep your head down tonight."})
	# Nell wants her cut of the Bohemia's liquor
	if bool(flags.get("bohemia_known", false)) and String(flags.get("nell", "")) == "" and night >= int(flags.get("bohemia_night", night)) + 1:
		flags.nell = "pressing"
		out.append({"kind": "nell", "text": "Nell Brannigan's men called at the Bohemia about who supplies its liquor."})
	elif String(flags.get("nell", "")) == "refused" and night - int(flags.get("nell_night", night)) == 1:
		change_trust("odette", -1)
		note(night, "Somebody put a brick through the Bohemia's front window.")
		out.append({"kind": "nell", "text": "Somebody put a brick through the Bohemia's front window. Nell Brannigan sends her regards."})
	return out


## Whether the Bohemia is closed tonight (a raid).
func bohemia_closed(night: int) -> bool:
	return int(flags.get("raid_night", -10)) == night


## The Journal's lines (THE WORD ON YOU): [kind, text] rows - "h" a heading, "l" a line, "s" small.
func journal_rows(night: int) -> Array:
	var rows := []
	var arr := []
	for key in arrangements:
		var a: Dictionary = arrangements[key]
		if bool(a.get("lapsed", false)):
			continue
		var who := "Sergeant Malloy, for the Bohemia" if key == "house" else "%s (%s)" % [beat_name(String(key).trim_prefix("beat:")), String(key).trim_prefix("beat:").capitalize()]
		arr.append(["l", "%s: %s a week, paid to %s." % [who, Rackets.dollars(int(a.amount)), weekday_of(int(a.paid_until))]])
	for d in squared:
		if int(squared[d]) == night:
			arr.append(["l", "%s looks the other way tonight." % beat_name(d)])
	if not arr.is_empty():
		rows.append(["h", "Arrangements"])
		rows.append_array(arr)
	if not secrets.is_empty():
		rows.append(["h", "What you know"])
		for s in secrets:
			rows.append(["l", String(SECRETS[s]) + (" (used)" if bool(secrets[s].used) else "")])
	var owed := []
	for who in ["nell", "malloy", "lottie", "odette", "clara"]:
		var f := int(flags.get("favour_" + who, 0))
		if f > 0:
			owed.append(["l", "%s owes you a favour." % PEOPLE[who]])
	if not owed.is_empty():
		rows.append(["h", "Favours"])
		rows.append_array(owed)
	if heat >= 1.0:
		rows.append(["s", "The precinct has noticed you." if heat < TOO_HOT else "The precinct is watching you. No copper will take your money now."])
	if not log.is_empty():
		rows.append(["h", "Lately"])
		for e in log.slice(maxi(0, log.size() - 4)):
			rows.append(["s", String(e.text)])
	return rows


static func weekday_of(night: int) -> String:
	return NightClock.WEEKDAYS[posmod(4 + night - 1, 7)].capitalize()


func to_dict() -> Dictionary:
	return {"heat": heat, "squared": squared.duplicate(), "arrangements": arrangements.duplicate(true), "secrets": secrets.duplicate(true),
		"trust": trust.duplicate(), "scrutiny": scrutiny.duplicate(), "flags": flags.duplicate(true), "log": log.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	heat = float(d.get("heat", 0.0))
	for k in ["squared", "arrangements", "secrets", "trust", "scrutiny", "flags"]:
		if d.get(k) is Dictionary:
			set(k, (d[k] as Dictionary).duplicate(true))
	if d.get("log") is Array:
		log = (d.log as Array).duplicate(true)
	# numbers come back from JSON as floats: the nights are ints
	for k in squared:
		squared[k] = int(squared[k])
	for k in arrangements:
		var a: Dictionary = arrangements[k]
		a.paid_until = int(a.get("paid_until", 0))
		a.renewals = int(a.get("renewals", 0))
		a.amount = int(a.get("amount", 0))
	for k in trust:
		trust[k] = int(trust[k])
