class_name CityDay
extends RefCounted
## M018: the city's day - the game side of Chicago living by the hour, built
## on the systems that already run it (the buildings' hours, the street life,
## the beat cops, the incidents, the weather). It hears every minute the clock
## passes (NightCycle.on_minute) and keeps a short log of what the city did
## (a shop opening, a delivery, the shift changing at the yards, a copper
## breaking something up) so that what happened while Danny slept can be told
## when he wakes (while_away). Nothing here moves a person: the people, cars
## and doors follow the hour where they are drawn.

var game: Game
## He is asleep (the clock is being passed a minute at a time).
var asleep := false
## What the city did this night: [{minute, district, text}], oldest first.
var log: Array = []
## Where the log stood when he lay down.
var _slept_from := 0


func _init(p_game: Game) -> void:
	game = p_game


## The clock passed from `before` to `after` (one frame, or one minute of a skip).
func minute(before: float, after: float) -> void:
	if asleep and _slept_from < 0:
		_slept_from = log.size()
	for e in DayPlan.events_between(game, before, after):
		note(float(e.minute), String(e.district), String(e.text))


## Something the city did, kept for the morning (the most recent few dozen).
func note(at: float, district: String, text: String) -> void:
	log.append({"minute": at, "district": district, "text": text})
	if log.size() > 80:
		_slept_from = maxi(0, _slept_from - (log.size() - 80))
		log = log.slice(log.size() - 80)


## A new night (NightCycle.turn_over): the log starts again, unless he is asleep through it.
func new_night(p_asleep: bool) -> void:
	if not p_asleep:
		log.clear()
		_slept_from = -1


## He woke: a few words on what the city did while he slept (`want`: words
## are wanted - nothing else to tell). The log carries on.
func while_away(want: bool) -> String:
	var from := clampi(_slept_from, 0, log.size())
	_slept_from = -1
	if not want:
		return ""
	var seen := log.slice(from)
	if seen.is_empty():
		return ""
	var picks: Array = []
	for e in seen:
		if picks.size() >= 3:
			break
		if not picks.any(func(p: Dictionary) -> bool: return p.text == e.text):
			picks.append(e)
	var lines: Array = []
	for e in picks:
		lines.append("%s - %s" % [NightClock.text_of(float(e.minute)), e.text])
	return "While you slept:\n" + "\n".join(lines)


## He lay down (before the clock is passed).
func lie_down() -> void:
	_slept_from = log.size()
