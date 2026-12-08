class_name KeyboardAim
extends RefCounted
## Keyboard-only test mode (pure): the aim on foot turned by the arrows instead
## of the mouse. Left / Right turn it round Danny (slowly at first for small
## corrections, then at the full rate), Up / Down push it further or bring it
## nearer. With the gun away and no arrow held it swings round to where he
## walks, so he never walks backwards; with a gun in hand it stays where the
## arrows put it (he can back off with it levelled, as with the mouse).

## Radians a second at full rate and sensitivity 1 (about 150 degrees).
const TURN_RATE := 2.6
## The share of the full rate when an arrow is first pressed, and how long it takes to reach the full rate.
const START_SHARE := 0.3
const RAMP := 0.4
## The aim's distance from Danny (px), and how fast Up / Down change it.
const REACH_MIN := 70.0
const REACH_MAX := 280.0
const REACH_RATE := 260.0
## How fast the aim swings round to the way he walks (radians a second).
const FOLLOW_RATE := 7.0

var angle := 0.0
var reach := 150.0
var _held := 0.0


## One physics tick. look: the arrows (x: -1 left .. +1 right turn; y: +1 further);
## move: the walking keys; follow: swing round to the walk when no arrow turns it.
## Returns the aim's offset from Danny.
func step(delta: float, look: Vector2, move: Vector2, follow: bool, sensitivity: float = 1.0) -> Vector2:
	if absf(look.x) > 0.01:
		_held += delta
		var share := lerpf(START_SHARE, 1.0, clampf(_held / RAMP, 0.0, 1.0))
		angle = wrapf(angle + signf(look.x) * TURN_RATE * sensitivity * share * delta, -PI, PI)
	else:
		_held = 0.0
		if follow and move.length() > 0.1:
			angle = rotate_toward(angle, move.angle(), FOLLOW_RATE * delta)
	if absf(look.y) > 0.01:
		reach = clampf(reach + signf(look.y) * REACH_RATE * sensitivity * delta, REACH_MIN, REACH_MAX)
	return offset()


func offset() -> Vector2:
	return Vector2.from_angle(angle) * reach
