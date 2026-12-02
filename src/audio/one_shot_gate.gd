class_name OneShotGate
extends RefCounted
## Soundscape Preparation: the traffic rules for the street's occasional
## sounds, shared by everything that plays one now and then outdoors (the
## soundscape's distant horn, tug and clatter, the zones' one-shots, thunder):
## two never start within MIN_GAP of each other, no more than AT_ONCE sound
## together, and the same sound is not played again within REPEAT. A sound
## the gate refuses is simply skipped (or tried again a little later); thunder
## is never refused but counts, so the others wait for it. Its own clock,
## advanced once a frame by the soundscape. Pure.

const MIN_GAP := 1.5
const AT_ONCE := 2
## (s) - shorter than the soundscape's own spacing of any one distant sound,
## so it only keeps a zone's one-shots from repeating.
const REPEAT := 12.0

var now := 0.0
var stats := {"passed": 0, "refused": 0}
var _ends: Array[float] = []
var _last_start := -1000.0
var _last_of := {}


func tick(delta: float) -> void:
	now += maxf(delta, 0.0)


## Whether `name` may start now.
func can_start(name: String) -> bool:
	_ends = _ends.filter(func(t: float) -> bool: return t > now)
	if now - _last_start < MIN_GAP:
		return false
	if _ends.size() >= AT_ONCE:
		return false
	if _last_of.has(name) and now - float(_last_of[name]) < REPEAT:
		return false
	return true


## `name` starts if it may (it lasts `length` s). Returns whether it did.
func try_start(name: String, length: float) -> bool:
	if not can_start(name):
		stats.refused += 1
		return false
	note(name, length)
	stats.passed += 1
	return true


## `name` starts whatever the rules say (thunder): the others wait for it.
func note(name: String, length: float) -> void:
	_last_start = now
	_last_of[name] = now
	_ends.append(now + maxf(length, 0.0))


## How many are sounding now.
func sounding() -> int:
	return _ends.filter(func(t: float) -> bool: return t > now).size()
