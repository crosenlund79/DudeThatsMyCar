class_name Motorist
extends RefCounted
## M020R: the man (or woman) at the wheel of a car in the street, and what they
## do when Danny shoots at the car or pulls the door open (pure, no scene).
## Three tempers: the timid (most people: they run), the hothead (gets out to
## have it out with him, fists only - few carry a gun) and the hood (a man of
## the outfits: he gets away, or he draws). What they do depends on how close
## Danny is, how many shots, whether a round reached them, whether the car can
## still move and whether they are already frightened. Nothing here is kept in
## a save: a night's worth of nerves at most.
##
## A round reaches the driver only if its line passes through the seat
## (cabin_hit): a round in the bodywork frightens, it never wounds.

enum Temper { TIMID, HOTHEAD, HOOD }

## How close (px) Danny must be for a hothead to come and have it out with him.
const CONFRONT_RANGE := 260.0
## Within this a timid driver at a standstill would sooner run on foot.
const BOLT_RANGE := 170.0
## How close (px) to the seat a round's line must pass to reach the driver.
const SEAT_REACH := 6.0

var temper := Temper.TIMID
var armed := false
var shots := 0
## Rounds that reached them (0 none, 1 wounded, 2+ badly hurt).
var wounds := 0
## Frozen at the wheel, or already shaken (any later fright is worse).
var frozen := false
var shaken := false
## They have left the car (it is nobody's at the wheel now).
var gone := false


## A driver for a car: `roll` and `roll2` draws in [0, 1) (seeded by the street, so a car's
## driver is the same each time). Most are timid; a few hotheads; one in eight a hood.
static func make(roll: float, roll2: float) -> Motorist:
	var m := Motorist.new()
	if roll < 0.6:
		m.temper = Temper.TIMID
	elif roll < 0.88:
		m.temper = Temper.HOTHEAD
		m.armed = roll2 < 0.1  # not every civilian has a gun
	else:
		m.temper = Temper.HOOD
		m.armed = roll2 < 0.7
	return m


## Where the driver sits in a car of `size` (length x, width y), its nose to +x:
## left-hand drive, a little ahead of the middle (a lorry's or a bus's cab well forward).
static func seat_of(size: Vector2) -> Vector2:
	var forward := 0.32 if size.x > 80.0 else 0.06
	return Vector2(size.x * forward, -size.y * 0.22)


## Whether a round that struck the car at `local_at` going `local_dir` (the car's own
## frame) goes on through the glass or the door to the seat (not the bodywork alone).
static func cabin_hit(local_at: Vector2, local_dir: Vector2, size: Vector2) -> bool:
	var seat := seat_of(size)
	var d := local_dir.normalized()
	var t := (seat - local_at).dot(d)
	if t < -2.0 or t > size.length():
		return false
	return (local_at + d * t).distance_to(seat) <= SEAT_REACH


## Danny shot at the car: `reached` (the round got to them), `distance` (Danny, px),
## `speed` (the car, px/s), `can_move` (it will still go), `roll` a draw in [0, 1).
## Returns what they do: "flee" (put the foot down, swerving off), "freeze" (stop dead
## and sit), "abandon" (stop, get out and run), "lose_control" (hit: the wheel goes, then
## they stop and stagger out), "confront" (get out and have it out with him), "threaten"
## (get out with a gun and warn him off), "return_fire" (get out shooting).
func shot(reached: bool, distance: float, speed: float, can_move: bool, roll: float) -> String:
	shots += 1
	var out := _shot(reached, distance, speed, roll)
	if out == "flee" and not can_move:
		out = "abandon"
	shaken = true
	frozen = out == "freeze"
	return out


func _shot(reached: bool, distance: float, speed: float, roll: float) -> String:
	if reached:
		wounds += 1
		if wounds >= 2 or temper == Temper.TIMID:
			return "lose_control"
		if temper == Temper.HOOD and armed and wounds == 1 and roll < 0.5:
			return "return_fire"
		return "flee"
	match temper:
		Temper.HOOD:
			return "return_fire" if armed else "flee"
		Temper.HOTHEAD:
			if distance > CONFRONT_RANGE:
				return "flee"
			if shots >= 2:
				return "threaten" if armed else ("abandon" if speed < 20.0 else "flee")
			return "threaten" if armed else "confront"
	# the timid
	if frozen or shots >= 2:
		return "abandon"
	if speed > 60.0:
		return "flee"
	if distance < BOLT_RANGE:
		return "abandon"
	return "freeze" if roll < 0.35 else "flee"


## Danny pulls the driver's door open: `gun_out` (his gun in his hand), `can_move`,
## `roll` a draw in [0, 1). Returns "comply" (out and away), "drive_off" (foot down,
## gone - he did not get the car), "fight" (out swinging) or "draw" (out with a gun).
func carjacked(gun_out: bool, can_move: bool, roll: float) -> String:
	var out := _carjacked(gun_out, roll)
	if out == "drive_off" and not can_move:
		out = "comply"
	return out


func _carjacked(gun_out: bool, roll: float) -> String:
	if wounds > 0 or frozen or (shaken and temper != Temper.HOOD):
		return "comply"  # already had enough tonight
	match temper:
		Temper.HOOD:
			if armed:
				return "draw" if roll < (0.45 if gun_out else 0.75) else "comply"
			return "comply" if gun_out else "fight"
		Temper.HOTHEAD:
			if gun_out:
				return "comply" if roll < 0.8 else "drive_off"
			return "fight" if roll < 0.6 else ("drive_off" if roll < 0.85 else "comply")
	if gun_out:
		return "comply"
	return "comply" if roll < 0.55 else "drive_off"
