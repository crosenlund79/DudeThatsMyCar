class_name DayPlan
extends RefCounted
## M018 (pure where it can be): the moments of the city's day that are worth
## a word - what opened or closed, deliveries, shifts - between two minutes of
## a night's clock. Filled in by the city's day (see CityDay).


## The events after `before` up to `after`: [{minute, district, text}].
static func events_between(_game: Game, _before: float, _after: float) -> Array:
	return []
