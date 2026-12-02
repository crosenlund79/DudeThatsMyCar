class_name DayLight
extends RefCounted
## M018: how much daylight there is, for everything that shines at night. One
## value for the whole game (the sky is the same over every district), pushed
## by main when it changes. A light, a glow or a lit window registers itself
## when it is made and is set at once; when the daylight moves, every
## registered one follows (a group walk, a few times a game minute at most).
##   lights  (PointLight2D: street and alley lamps, prop lights, his glow, the
##            coppers' torches) - their energy, off in full day;
##   glows   (additive sprites: lamp halos, shop-window pools, lit signs) - alpha;
##   windows (a building's lit windows) - each building at its own moment, so
##            the windows come on one by one at dusk and go out one by one at dawn.

const LIGHTS := &"m018_night_lights"
const GLOWS := &"m018_night_glows"
const WINDOWS := &"m018_night_windows"
const SHADOWS := &"m018_shadows"

## 0 night .. 1 full day.
static var daylight := 0.0
## 0..1 the low sun's warmth (dawn, late afternoon, dusk).
static var warmth := 0.0
## 0..1 how overcast (rain, fog).
static var cloud := 0.0


## Street lamps and the like: full at night, out once the day is up
## (on as the light fails at dusk).
static func lamp_factor() -> float:
	return 1.0 - smoothstep(0.3, 0.65, daylight)


## A building's windows (`t` 0..1 its own moment).
static func window_factor(t: float) -> float:
	var at := lerpf(0.2, 0.85, t)
	return 1.0 - smoothstep(at - 0.12, at + 0.12, daylight)


static func register_light(l: Light2D, base_energy: float) -> void:
	l.set_meta(&"base_energy", base_energy)
	l.add_to_group(LIGHTS)
	_light(l)


static func register_glow(c: CanvasItem) -> void:
	c.add_to_group(GLOWS)
	c.self_modulate.a = lamp_factor()


static func register_windows(c: CanvasItem, t: float) -> void:
	c.set_meta(&"window_t", t)
	c.add_to_group(WINDOWS)
	c.self_modulate.a = window_factor(t)


static func _light(l: Light2D) -> void:
	var f := lamp_factor()
	l.energy = float(l.get_meta(&"base_energy", 1.0)) * f
	l.enabled = f > 0.01


## The buildings' shadows: as they are at night and in sun, softer under an overcast day sky.
static func shadow_alpha() -> float:
	return 1.0 - 0.45 * cloud * daylight


static func register_shadows(c: CanvasItem) -> void:
	c.add_to_group(SHADOWS)
	c.self_modulate.a = shadow_alpha()


## Every registered light, glow and window to the daylight now.
static func apply(tree: SceneTree) -> void:
	for n in tree.get_nodes_in_group(SHADOWS):
		(n as CanvasItem).self_modulate.a = shadow_alpha()
	var f := lamp_factor()
	for n in tree.get_nodes_in_group(LIGHTS):
		_light(n as Light2D)
	for n in tree.get_nodes_in_group(GLOWS):
		(n as CanvasItem).self_modulate.a = f
	for n in tree.get_nodes_in_group(WINDOWS):
		(n as CanvasItem).self_modulate.a = window_factor(float(n.get_meta(&"window_t", 0.5)))


## The colour over everything that is not a light (CanvasModulate): the
## night's blue (`night`), a warm dusk and dawn, a clear or overcast day.
static func tint(night: Color) -> Color:
	var day := Color(1.1, 1.07, 1.01).lerp(Color(0.84, 0.86, 0.9), cloud)
	var d := smoothstep(0.0, 1.0, daylight)
	var c := night.lerp(day, d)
	var w := warmth * (1.0 - cloud * 0.6)
	# the low sun: amber in the day, a rose-violet glow as the night comes on
	var warm := Color(1.0, 0.8, 0.58) if daylight > 0.35 else Color(0.95, 0.66, 0.62)
	return c.lerp(c * warm * 1.08, w * 0.7)
