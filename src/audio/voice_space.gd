class_name VoiceSpace
extends RefCounted
## M020: how a voice in the world reaches Danny's ears (pure). Distance from
## Danny himself (not the camera), a smooth fall from NEAR to REACH; a wall
## between them (one of them in a room the other is not in) and the shell of
## his car both make it quieter and duller. And while Danny is in a
## conversation the rest steps back: unrelated voices to about a fifth,
## the city's ambience to about two fifths, the music to about half; going
## down in TALK_DOWN s, coming back in TALK_UP s. Danger (gunfire, a cry, a
## siren) is never ducked. Narration is not in the world and is not touched.

## Full level this close (px); silent from REACH (px).
const NEAR := 90.0
const REACH := 950.0
## Between the street and a room: this much quieter (dB) and no brighter than this (Hz).
const WALL_DB := -12.0
const WALL_HZ := 650.0
## Between two rooms (a partition, an inner door).
const ROOM_DB := -7.0
const ROOM_HZ := 1300.0
## Through an open doorway (one of them standing in it or just outside it).
const DOOR_DB := -3.0
const DOOR_HZ := 3200.0
## M020R: a floor between them (the Bohemia's rooms heard from downstairs).
const FLOOR_DB := -14.0
const FLOOR_HZ := 500.0
## Inside a car, a voice outside.
const CAR_DB := -5.0
const CAR_HZ := 1600.0
const OPEN_HZ := 20000.0
## What is left of each kind while Danny talks (linear amplitude).
const TALK_LEFT := {"voices": 0.2, "ambience": 0.4, "music": 0.5}
const TALK_DOWN := 0.3
const TALK_UP := 0.8
const SILENT_DB := -80.0


## The level (dB) a voice `d` px from Danny is heard at: 0 within NEAR, falling smoothly to silence at REACH.
static func distance_db(d: float) -> float:
	if d <= NEAR:
		return 0.0
	if d >= REACH:
		return SILENT_DB
	var amp := pow(1.0 - smoothstep(NEAR, REACH, d), 1.6)
	return maxf(linear_to_db(amp), SILENT_DB)


## What lies between them: {db, hz}. `speaker_room` / `listener_room`: the rooms' ids ("" outdoors);
## `doorway`: one of them in or at the doorway between the two.
static func muffle(speaker_room: String, listener_room: String, in_car: bool, doorway := false, floors := 0) -> Dictionary:
	var db := 0.0
	var hz := OPEN_HZ
	if floors != 0:  # M020R: a storey between them: through the floor, whatever else
		db += FLOOR_DB * absi(floors)
		hz = FLOOR_HZ
	elif speaker_room != listener_room:
		if doorway:
			db += DOOR_DB
			hz = DOOR_HZ
		elif speaker_room != "" and listener_room != "":
			db += ROOM_DB
			hz = ROOM_HZ
		else:
			db += WALL_DB
			hz = WALL_HZ
	if in_car:
		db += CAR_DB
		hz = minf(hz, CAR_HZ)
	return {"db": db, "hz": hz}


## How far `kind` ("voices", "ambience", "music") is down (dB) at conversation level `talk` (0..1).
static func talk_db(kind: String, talk: float) -> float:
	var left := float(TALK_LEFT.get(kind, 1.0))
	return linear_to_db(lerpf(1.0, left, clampf(talk, 0.0, 1.0)))


## The conversation level one step on: down in TALK_DOWN s, back up in TALK_UP s.
static func step_talk(talk: float, on: bool, delta: float) -> float:
	return move_toward(talk, 1.0, delta / TALK_DOWN) if on else move_toward(talk, 0.0, delta / TALK_UP)


## A level glided toward its target (dB), smooth over `tau` s (no clicks as a speaker walks or a door opens).
static func glide(now: float, target: float, delta: float, tau: float) -> float:
	return lerpf(now, target, 1.0 - exp(-delta / maxf(tau, 0.001)))
