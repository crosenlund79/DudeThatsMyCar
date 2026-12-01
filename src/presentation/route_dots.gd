class_name RouteDots
extends Node2D
## M016: the route to the job Danny follows, on the ground (RouteGuide sets
## the points): small, light, slightly warm dots a little way apart, drifting
## slowly along the way he should go, brightest close to him and fading out
## a few blocks on, so the street stays the street. Drawn under the cars and
## the people, over the paving; unshaded so the night does not swallow them.
## Presentation only.

const SPACING := 26.0
const RADIUS := 2.4
## How far on the dots are drawn, and from where they start to fade.
const REACH := 1500.0
const FADE_FROM := 500.0
const SPEED := 22.0
const COLOUR := Color(1.0, 0.93, 0.76)

## The route from where Danny is to the door (world).
var points := PackedVector2Array()
var _time := 0.0


func _init() -> void:
	name = "RouteDots"
	z_index = Layers.Z_SHADOW + 2
	z_as_relative = false
	material = PlaceMarkers.unshaded()
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()


## The dots as drawn now ([{pos, along}]; tests read it).
func current() -> Array:
	return RoutePlan.dots(points, SPACING, fposmod(_time * SPEED, SPACING) + SPACING * 0.5, REACH)


func _draw() -> void:
	if points.size() < 2:
		return
	var total := RoutePlan.length(points)
	for d in current():
		var along := float(d.along)
		var a := 1.0 - smoothstep(FADE_FROM, REACH, along)
		a *= smoothstep(0.0, 40.0, along)  # not under his feet
		a *= 1.0 - smoothstep(total - 30.0, total, along) * 0.5  # softer at the door
		if a <= 0.02:
			continue
		draw_circle(d.pos, RADIUS + 1.2, Color(0.05, 0.04, 0.03, 0.35 * a))
		draw_circle(d.pos, RADIUS, Color(COLOUR, 0.62 * a))
