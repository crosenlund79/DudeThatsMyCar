class_name NightClock
extends RefCounted
## The time (pure). M018: a night's clock starts in the evening and runs a
## whole day - the small hours, dawn, the day - to the next evening, when the
## next night begins (NightCycle turns it over). `minute` keeps counting past
## 24 * 60 the whole way (05:30 is 1770, noon 2160, the next 19:30 2610), so
## every window written for the night still reads as it did. How lively the
## streets are follows the hour (activity); how drowsy Danny is follows how
## long he has been awake.

const WEEKDAYS: Array[String] = ["MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY", "SUNDAY"]
## The streets' liveliness through the day: [hour of day, activity], linear
## between. The night's part (19:30 - 05:30) is the M003 curve unchanged.
const ACTIVITY: Array = [
	[0.0, 0.84], [4.0, 0.2], [5.5, 0.2], [7.0, 0.75], [8.0, 1.0], [9.5, 0.85], [12.0, 0.9],
	[13.0, 1.0], [14.5, 0.85], [17.0, 1.0], [18.5, 1.0], [23.0, 1.0], [24.0, 0.84],
]

var rules: NightRules
## Minutes after midnight of the evening the night began (past 1440 = next day).
var minute := 0.0
## M015.12: game minutes of drowsiness held off (Mrs. Dvorak's coffee; set by the game).
var held_off := 0.0
## M018: game minutes since he last woke.
var awake := 0.0


func _init(p_rules: NightRules = null) -> void:
	rules = p_rules if p_rules != null else NightRules.new()
	reset()


## Back to the start of an evening, just up.
func reset() -> void:
	minute = float(rules.start_minute)
	awake = 0.0


## The last minute of this night's clock: the next evening (M018).
func end_minute() -> float:
	return float(rules.start_minute + NightRules.DAY_MINUTES)


## Time passes (never beyond the turn of the night - NightCycle turns it over).
func advance(seconds: float) -> void:
	var before := minute
	minute = minf(minute + seconds * rules.minutes_per_second, end_minute())
	awake += minute - before


## The clock set to a minute of this night (M018: any time to the next evening).
func set_time(p_minute: float) -> void:
	var before := minute
	minute = clampf(p_minute, float(rules.start_minute), end_minute())
	awake = maxf(0.0, awake + minute - before)


## M018: the next night's clock (it carries on from the evening it reached).
func turn_over() -> void:
	minute = maxf(minute - NightRules.DAY_MINUTES, float(rules.start_minute))


## The hour of the day, 0..24.
func hour() -> float:
	return fposmod(minute, 1440.0) / 60.0


## M020R: the developer tools' "Never Sleepy" - no drowsiness and no tiredness
## while on; the hours awake still count (switched off, he is as tired as he
## really is). One switch for the whole run of the program: kept from one game
## to the next, never in a save, off again when the program starts.
static var never_sleepy := false


## M018: tired - time to head home to bed (he has been up a long time).
func is_late() -> bool:
	if never_sleepy:
		return false
	return awake - maxf(held_off, 0.0) >= rules.awake_drowsy


## M010: how drowsy Danny is (0 until he has been up awake_drowsy, growing to 1 at awake_spent).
func drowsiness() -> float:
	if never_sleepy:
		return 0.0
	var span := float(rules.awake_spent - rules.awake_drowsy)
	var a := awake - maxf(held_off, 0.0)
	if span <= 0.0 or a <= rules.awake_drowsy:
		return 0.0
	var t := clampf((a - rules.awake_drowsy) / span, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## Past this night's dawn (the sky has paled; it stays true through the day).
func is_dawn() -> bool:
	return minute >= rules.dawn_minute


## "7:30 PM", "12:05 AM", "4:00 AM".
func text() -> String:
	return text_of(minute)


static func text_of(m_minute: float) -> String:
	var m := int(m_minute) % (24 * 60)
	var h := m / 60
	var suffix := "AM" if h < 12 else "PM"
	var h12 := h % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, m % 60, suffix]


## M018: the weekday now, in night `night` (it changes at midnight).
func weekday(night: int) -> String:
	return weekday_at(night, minute)


func weekday_at(night: int, at: float) -> String:
	var days := (night - 1) + int(floor(at / 1440.0))  # night 1's evening is first_weekday; past midnight, the next day
	return WEEKDAYS[posmod(rules.first_weekday + days, 7)]


## M018: the part of the day: "dawn", "morning", "afternoon", "evening" or "night".
func period() -> String:
	var h := hour()
	if h >= 5.0 and h < 7.0:
		return "dawn"
	if h >= 7.0 and h < 12.0:
		return "morning"
	if h >= 12.0 and h < 17.0:
		return "afternoon"
	if h >= 17.0 and h < 21.0:
		return "evening"
	return "night"


## M018: how much it is day (0 night .. 1 full day), the one curve the light,
## the sound and the streets share (AudioZones.daylight).
func daylight() -> float:
	return AudioZones.daylight(minute)


## M018: the low sun's warmth (0..1): strongest around sunrise and the
## late afternoon into dusk, none at noon or midnight.
func warmth() -> float:
	var h := hour()
	var dusk := clampf(1.0 - absf(h - 18.75) / 1.6, 0.0, 1.0)
	var dawn := clampf(1.0 - absf(h - 6.25) / 1.1, 0.0, 1.0)
	return maxf(dusk, dawn * 0.8)


## M018: whether `at` (this night's minute) lies in the window [from, until),
## written on the night's clock (19:30 = 1170 .. 2610). Windows are not wrapped.
static func within(at: float, from: float, until: float) -> bool:
	return at >= from and at < until


## How busy the streets are (0.2 .. 1): lively evenings and working days,
## quiet small hours (the M003 night curve, and M018's day).
func activity() -> float:
	return activity_at(hour())


static func activity_at(h: float) -> float:
	for i in ACTIVITY.size() - 1:
		var a: Array = ACTIVITY[i]
		var b: Array = ACTIVITY[i + 1]
		if h >= float(a[0]) and h <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), (h - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001))
	return 1.0
