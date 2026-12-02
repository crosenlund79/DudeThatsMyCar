class_name NightCycle
extends RefCounted
## M014 (from main): the time in the game - the clock moving on (and the
## ward's businesses, the incidents, the weather and its thunder, the jobs with
## it), the reminders, the tables closing at the hour, sitting with Space held
## to let the time pass (M010) without skipping a moment that must not be
## missed, and sleeping. M018: the clock runs the whole day; at the next
## evening the night turns over (turn_over) - in his sleep with everything that
## starts every night afresh, in the order it always did; awake, only what
## nobody sees change. The bed sleeps him to the morning, noon or the evening,
## the city's time passing a minute at a time meanwhile.

## M010: how fast time passes while he sits with Space held (game minutes per game minute).
const FAST_TIME := 20.0
## M015: at the card table the night goes at a quarter of its pace while the
## hand plays, and stands still while a beat waits for Space (the game still
## breaks up at four).
const POKER_TIME := 0.25
## M018: the bed never wakes him less than this after he lies down (game minutes).
const MIN_SLEEP := 60.0

var game: Game
## Reminders given this night (bits): 1 "tired", 2 "dawn", 4 "dusk".
var warned := 0
## Game minutes of moments fast time must not skip (the cafe job's blast, ...).
var moments: Array[float] = []
## M018: called with every minute that passes (pass_minutes and every frame):
## the city's life by the hour (CityDay).
var on_minute: Callable


func _init(p_game: Game) -> void:
	game = p_game


## The clock (`running`: not under the menu, not during the opening), then the
## hour's consequences and the clock on the HUD.
func update(delta: float, running: bool) -> void:
	var clock := game.clock
	var hud := game.hud
	if running:
		var before := clock.minute
		clock.advance(delta * time_scale())
		_moved(before, delta)
		if clock.minute >= clock.end_minute():
			turn_over(false)  # M018: the next evening came round while he was out
	if clock.minute >= float(game.night_rules.home_minute):
		game.back_rooms.closing_time()  # M010: the card game breaks up at four (and stays shut through the day); M013: the wheel's last round
	var dawn := float(game.night_rules.dawn_minute)
	if warned & 2 == 0 and clock.minute >= dawn and clock.minute < dawn + 90.0:
		warned |= 2
		hud.show_notice("Dawn's breaking over the El. The city's waking up.")
	elif clock.is_late() and warned & 1 == 0:
		warned |= 1
		hud.show_notice("You've been up a long time. Bed's calling.")
	clock.held_off = game.rackets.quarters.lift(clock.minute)  # M015.12: the coffee
	hud.set_clock(day_label(), clock.text(), clock.is_late())


## The clock moved from `before`: everything that moves with it.
func _moved(before: float, delta: float) -> void:
	var clock := game.clock
	if clock.minute <= before:
		return
	game.rackets.town.advance(clock.minute - before)  # the club serves its customers as the night goes on
	game.incident_director.advance()
	var weather := game.weather
	weather.advance(clock.minute)  # M010
	var claps := weather.thunder_between(before, clock.minute)  # M012: thunder in a downpour
	if not claps.is_empty() and delta > 0.0:  # one at a time, however fast the night runs
		game.soundscape.thunder(claps[-1].near)
		game.weather_view.lightning(claps[-1].near)
	game.missions.clock(clock.minute, delta)  # M009-M012: too late is too late; the truck; the cafe
	if on_minute.is_valid():
		on_minute.call(before, clock.minute)


## M018: "FRIDAY EVENING", "SATURDAY MORNING"; the small hours belong to the
## night they follow ("FRIDAY NIGHT" at 1 am).
func day_label() -> String:
	var clock := game.clock
	var p := clock.period()
	var at := clock.minute - (300.0 if p == "night" and clock.hour() < 5.0 else 0.0)
	return "%s %s" % [clock.weekday_at(game.rackets.night, at), p.to_upper()]


## M015 (developer tools), M016 (a cab ride), M018 (sleeping): `minutes`
## pass at once, a minute at a time, with everything that moves with the
## clock (the ward's businesses, the incidents, the weather, the jobs, the
## city's day) - turning the night over at the next evening (`asleep`: the
## whole of it). Then the hour's consequences and the clock on the HUD.
func pass_minutes(minutes: float, asleep := false) -> void:
	var clock := game.clock
	var left := minutes
	while left > 0.0:
		var step := minf(1.0, left)
		var before := clock.minute
		clock.set_time(clock.minute + step)
		_moved(before, 0.0)
		if clock.minute >= clock.end_minute():
			_last_news = turn_over(asleep)
		left -= step
	update(0.0, false)


## M010: sitting with Space held, the night passes FAST_TIME times as fast -
## but never past the next moment that must not be missed (it slows to normal
## a couple of minutes before). M015: at the card table, POKER_TIME (0 while
## a beat waits for Space).
func time_scale() -> float:
	if game.back_rooms != null and game.back_rooms.playing_poker():
		return 0.0 if game.hud.poker_view.pacing.waiting() else POKER_TIME
	var player := game.player
	if player.seat.is_empty() or not player.passing_time or game.films.of("cafe") != null:
		return 1.0
	if next_moment() - game.clock.minute < 2.0:
		return 1.0
	return FAST_TIME


## The game minute of the next moment fast time must not skip (INF: none).
func next_moment() -> float:
	var next := INF
	for m in moments:
		if m >= game.clock.minute - 0.01:
			next = minf(next, m)
	return next


## M018: the next night begins (the clock reached the next evening). `asleep`:
## he is in his bed - everything starts afresh as it always did (the people
## back in their rooms, the streets, the cars at rest, the coppers on their
## beats); awake, only the books, the tables, the incidents' plan, the weather's
## course and the jobs - nothing moves in front of him. Returns the news.
func turn_over(asleep: bool) -> String:
	var r := game.rackets
	var night_rules := game.night_rules
	game.clock.turn_over()
	game.club.new_night()  # the Bird is singing when the club opens
	game.casualties.new_night()  # back from the Doc's, patched up (and they remember)
	game.fleet.new_night()  # nothing in a boot (M009)
	if game.motorists != null:
		game.motorists.new_night()  # M020R: the armed drivers and hotheads gone home
	var here := game.interiors.current
	for v in game.interiors.views:
		if asleep or here == null or v.plan != here:
			v.reset_people()  # (not the room he stands in)
	if asleep or not _in_view(game.rival.body):
		game.rival.reset()
	r.end_night()
	game.incidents.begin_night(r.night, float(night_rules.start_minute), float(night_rules.dawn_minute))
	game.weather.begin_night(r.night, float(night_rules.start_minute), not asleep)
	game.weather.force(game.weather_override())
	r.money += game.back_rooms.begin_night(r.night)  # M010-M013: fresh money at the tables, the wheel's cover off
	moments.clear()
	game.missions.new_night()  # the street cleared by morning (M010); the Bird back at her microphone (M012)
	warned = 0
	game.police.cancel_report()
	if asleep:
		if Blood.instance != null:
			Blood.instance.clear()  # M019: the street hosed down while he slept
		game.fleet.back_to_places()
		game.police.new_night()
		game.districts.new_night()  # the street life as every evening; a new man on every beat
	if game.city_day != null:
		game.city_day.new_night(asleep)
	game.hud.set_purse(r.money, r.bottles, r.held)
	var news := ""
	if r.collected > 0:
		news = "Rourke's boys were waiting on the stairs.\nThey took %s off you." % Rackets.dollars(r.collected) if asleep \
			else "Rourke's boys caught up with you.\nThey took %s off you." % Rackets.dollars(r.collected)
	if not asleep:
		game.hud.show_notice("%s. The street lamps are coming on.%s" % [day_label().capitalize(), "\n" + news if news != "" else ""])
		game.save()
	return news


## M018: the minute (of this night's clock) he wakes at, sleeping now until
## `until`: "morning", "noon" or "evening" (the next evening, as the bed always did).
func wake_minute(until: String) -> float:
	var clock := game.clock
	var rules := game.night_rules
	var of_day := float(rules.wake_morning if until == "morning" else (rules.wake_noon if until == "noon" else rules.start_minute))
	var t := of_day + (1440.0 if of_day < rules.start_minute else 0.0)  # on this night's clock
	while t < clock.minute + MIN_SLEEP:
		t += 1440.0
	return t


## M018: what the bed offers now: [{until, text}].
func bed_choices() -> Array:
	var out := []
	for u in ["morning", "noon", "evening"]:
		var hours := (wake_minute(u) - game.clock.minute) / 60.0
		if u != "evening" and hours > 20.0:
			continue  # not a whole day and night on end
		out.append({"until": u, "text": {"morning": "Sleep till morning.", "noon": "Sleep till noon.",
			"evening": "Sleep till evening."}[u] + " (%s, %s)" % [NightClock.text_of(wake_minute(u)), _hours(hours)]})
	return out


static func _hours(h: float) -> String:
	var n := roundi(h)
	return "about an hour" if n <= 1 else "%d hours" % n


## Sleeps until `until` ("morning", "noon", "evening"; M003: the next evening):
## the time passes with the city's life, the night turning over on the way if
## it does (and everything with it, as every night); he wakes at home rested,
## with everything he carries (money, bottles, rounds).
func sleep(until := "evening") -> void:
	var r := game.rackets
	var walker := game.walker
	game.dialogue.end()
	if game.city_day != null:
		game.city_day.lie_down()
	var night_before := r.night
	var target := wake_minute(until)
	var news := ""
	var crossing := target >= game.clock.end_minute()
	if game.city_day != null:
		game.city_day.asleep = true
	_last_news = ""
	if crossing:
		pass_minutes(game.clock.end_minute() - game.clock.minute, true)
		news = _last_news
		target -= 1440.0
	if target > game.clock.minute:
		pass_minutes(target - game.clock.minute, true)
	if game.city_day != null:
		game.city_day.asleep = false
	walker.condition.rest()  # grazes heal overnight; wounds wait for the Doc
	game.clock.awake = 0.0
	warned &= ~1
	if walker.gun != null:
		walker.gun.holster()
	var layout := game.layout
	walker.place(layout.spawn, layout.spawn_facing)
	game.interiors.update_player(walker.global_position)
	game.interiors.snap()
	game.camera.snap_to(walker)
	game.hud.set_purse(r.money, r.bottles, r.held)
	if news == "" and r.night != night_before and r.collected > 0:
		news = "Rourke's boys were waiting on the stairs.\nThey took %s off you." % Rackets.dollars(r.collected)
	if game.city_day != null:
		var seen := game.city_day.while_away(news == "")
		if news == "":
			news = seen
	game.hud.wake_up(day_label(), game.clock.text(), news)
	update(0.0, false)
	game.save()


var _last_news := ""


func _in_view(n: Node2D) -> bool:
	return n != null and n.is_inside_tree() and game.camera != null and game.camera.view_rect().grow(120.0).has_point(n.global_position)
