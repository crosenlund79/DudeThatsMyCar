class_name NightRules
extends Resource
## The hours of the henchman's night (minutes after midnight; hours after
## midnight count past 24 * 60). M018: the clock no longer stops at dawn - a
## night's clock runs a whole day, from the evening through the small hours,
## dawn and the day to the next evening (start_minute + DAY_MINUTES), when the
## next night begins. ALL VALUES PROVISIONAL.

## One turn of the clock (M018).
const DAY_MINUTES := 24 * 60

## When every night begins (19:30 = 7:30 pm).
@export var start_minute := 19 * 60 + 30
## From here on the card game breaks up and the gaming room empties (04:00 = 4 am).
@export var home_minute := 24 * 60 + 4 * 60
## M010: the old drowsy hour (03:30) - the hour a man who woke at the start of
## the night grows drowsy; M018 counts hours awake instead (awake_drowsy).
@export var drowsy_minute := 24 * 60 + 3 * 60 + 30
## The sky starts to pale (05:30).
@export var dawn_minute := 24 * 60 + 5 * 60 + 30
## Game minutes per real second (1.0: a whole day takes 24 real minutes).
@export var minutes_per_second := 1.0
## M018: minutes awake before he grows drowsy (13 hours: a man up at dusk
## flags in the morning), and fully drowsy (18 hours).
@export var awake_drowsy := 13 * 60
@export var awake_spent := 18 * 60
## M018: the weekday of night 1's evening (0 Monday ... 4 Friday).
@export var first_weekday := 4
## M018: the hours the bed wakes him at (minutes after midnight, 0..1439).
@export var wake_morning := 8 * 60
@export var wake_noon := 12 * 60
