class_name Routines
extends RefCounted
## M012: where a few named people are at this hour (pure, by the clock alone -
## nothing is simulated while Danny is elsewhere; what he finds when he gets
## there is simply where they would be by now). Alderman Quilty keeps his
## office until one, then goes home to bed; Leon Sobczak at North Branch
## Freight takes his coffee at Dutch's counter for a while after midnight.
## M018: the city's day. The night people sleep through the morning and come
## in through the afternoon and evening - Augie opens up the Copper Owl at
## four, Rourke keeps his table from one, the Bird and the Paradise's band
## from seven; the alderman keeps office hours from ten; the night clerk hands
## over to the day; Leon goes off shift at six in the morning and back at five.
## Every one of them is where he always was at night: the day's absences all
## fall between dawn and the evening. A named person is in one place only.

## Quilty goes home at this minute (1 AM) - M018: and is back at his desk at ten.
const QUILTY_HOME := 25 * 60.0
const QUILTY_BACK := 34 * 60.0
## Leon's coffee at Dutch's (12:00 to 12:25 AM).
const LEON_COFFEE := [24 * 60.0, 24 * 60.0 + 25.0]
## (Where Leon stands at Dutch's counter: the yards' named place "leon_at_dutch".)

## M018: who is away from their room by day: id -> [[from, until, words], ...]
## on the night's clock (dawn 1770 .. the next evening 2610); `words` what
## the room says while they are out.
const DAY := {
	"augie": [[1800.0, 2400.0, "Augie opens up at four. The chairs are still on the tables."]],
	"rourke": [[1770.0, 2220.0, "Rourke doesn't keep his table till one in the afternoon."]],
	"bird": [[1770.0, 2580.0, "The Bird sings from seven. The bandstand is empty, the piano covered."]],
	"bandleader": [[1770.0, 2580.0, "The band comes in at seven."]],
	"nightclerk": [[1860.0, 2520.0, "The night clerk's off till six. The day man has stepped out."]],
	"leon": [[1800.0, 2460.0, "Leon's off shift. The night dispatcher is back at five."]],
	# M019: Madame Lavigne's house keeps the night; Madame does her books in the afternoon
	"odette": [[1770.0, 2340.0, "Madame Lavigne sees nobody before three in the afternoon, Gus says."]],
	"gus": [[1770.0, 2400.0, ""]],
	"lottie": [[1740.0, 2580.0, ""]],
	"mae": [[1740.0, 2580.0, ""]],
	"clara": [[1680.0, 2460.0, ""]],
	"malloy": [[1170.0, 1320.0, ""], [1530.0, 2610.0, ""]],
	"nell": [[1170.0, 1260.0, ""], [1620.0, 2610.0, ""]],
}


## Where `who` is at `minute`: "room" (in their own room), "dutch" (Leon at
## the night lunch), "home" (gone for the night - or, M018, the day).
static func where(who: String, minute: float) -> String:
	match who:
		"quilty":
			return "home" if minute >= QUILTY_HOME and minute < QUILTY_BACK else "room"
		"leon":
			if minute >= LEON_COFFEE[0] and minute < LEON_COFFEE[1]:
				return "dutch"
	for w in DAY.get(who, []):
		if minute >= float(w[0]) and minute < float(w[1]):
			return "home"
	return "room"


## Whether `who` is in their room now.
static func in_room(who: String, minute: float) -> bool:
	return where(who, minute) == "room"


## M018: the people with hours, and their rooms (plan ids).
const ROOMS := {"quilty": "quilty_office", "leon": "dispatch_office", "augie": "copper_owl", "rourke": "copper_owl",
	"bird": "copper_owl", "bandleader": "paradise", "nightclerk": "city_hall",
	"odette": "bohemia", "gus": "bohemia", "lottie": "bohemia", "mae": "bohemia", "clara": "bohemia", "malloy": "bohemia",
	"nell": "golden_lantern"}


## M018: when `who` is next in their room after `minute` (-1: they are in now).
static func back_at(who: String, minute: float) -> float:
	if in_room(who, minute):
		return -1.0
	var t := minute
	for i in 48:  # at most a day, half an hour at a time
		t = floorf(t / 30.0) * 30.0 + 30.0
		if in_room(who, t):
			return t
	return -1.0


## M018: what the room says about `who` while they are out (by day), or "".
static func away_words(who: String, minute: float) -> String:
	for w in DAY.get(who, []):
		if minute >= float(w[0]) and minute < float(w[1]):
			return String(w[2])
	if who == "quilty" and not in_room("quilty", minute):
		return "The alderman's office is dark. Office hours from ten, the card on the door says."
	return ""
