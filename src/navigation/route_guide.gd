class_name RouteGuide
extends RefCounted
## M016: the route guidance to the job Danny follows (Casework.target): a
## broken line of small, light dots on the ground along a way he can really
## go - on foot, the district's own walking grid (CityNavigator, the one the
## beat cops use); at the wheel, a grid with a car's width of room, made the
## first time it is wanted on a worker thread (pure data; the walking one
## serves meanwhile) - through the streets, pavements and alleys, never
## through a building, to the door the job points to. Across districts the
## route runs to the way out towards the target's district (DistrictLayout
## exits) and on through each neighbour already built (one is built as he
## nears its border). It is worked out again only when something changed -
## the target, the district, on foot or driving, a neighbour built, or he has
## left the line (and now and then all the same); otherwise the part behind
## him is dropped as he goes. It goes when he gets there, steps inside, the
## job is settled or no longer followed.
##
## The player's choice (a preference, set in the Journal with G): "route" -
## the dots and the followed job's mark; "marker" - the mark only; "off" - no
## guidance (the Journal and the maps keep the job). Measured: routes worked
## out, the time they took.

const PREF := "route_guidance"
const MODES := ["route", "marker", "off"]
const MODE_NAMES := {"route": "the dotted route", "marker": "the destination's mark only", "off": "off"}
## How often the guide looks (s), how far off the line counts as off it, how
## near the door counts as there, and how often a route is worked out again anyway.
const EVERY := 0.25
const OFF_ROUTE := 70.0
const ARRIVED := 46.0
const REFRESH := 30.0
## The room a car needs either side of its centre line.
const CAR_CLEARANCE := 22.0

var game: Game
var dots: RouteDots
## The route as last worked out (world points, from where he was then to the door).
var route := PackedVector2Array()
var stats := {"routes": 0, "usec_total": 0, "usec_worst": 0, "car_grids": 0}
var _left := 0.0
var _since := 0.0
var _key := ""
var _car_navs := {}
var _building := {}


func _init(p_game: Game) -> void:
	game = p_game


func attach(p_dots: RouteDots) -> void:
	dots = p_dots


func mode() -> String:
	var m := String(game.prefs.get_pref(PREF)) if game.prefs != null else "route"
	return m if m in MODES else "route"


## The next of the three choices (the Journal's G), kept as a preference.
func cycle_mode() -> String:
	var m: String = MODES[(MODES.find(mode()) + 1) % MODES.size()]
	game.prefs.set_pref(PREF, m)
	_key = ""
	update(EVERY)
	if game.casework != null:
		game.casework.refresh()  # (the followed job's mark drawn apart or not)
	return m


func _focus() -> Vector2:
	return game.player.body().global_position if game.player != null else Vector2.INF


## Every frame while the game runs (looks every EVERY seconds).
func update(delta: float) -> void:
	_left -= delta
	_since += delta
	_collect_car_grids()
	if _left > 0.0:
		return
	_left = EVERY
	var t: Dictionary = game.casework.target() if game.casework != null else {}
	var focus := _focus()
	var show := mode() == "route" and not t.is_empty() and focus != Vector2.INF and game.interiors.current == null \
		and not game.films.playing()
	if show and focus.distance_to(t.pos) < ARRIVED:
		show = false  # there
		if not route.is_empty() and game.zone_audio != null:
			game.zone_audio.cue("arrived", focus)
	if not show:
		_clear()
		return
	var driving: bool = game.player != null and not game.player.on_foot()
	var here := game.world.district_at(focus)
	var key := "%s|%s|%s|%s|%s" % [t.case_id, (t.pos as Vector2).round(), here, driving, game.world.ready_ids()]
	if key != _key or _since > REFRESH or RoutePlan.distance_to(focus, route) > OFF_ROUTE:
		_key = key
		_since = 0.0
		var t0 := Time.get_ticks_usec()
		route = compute(focus, t.pos, driving)
		var us := Time.get_ticks_usec() - t0
		stats.routes += 1
		stats.usec_total += us
		stats.usec_worst = maxi(stats.usec_worst, us)
	if dots != null:
		dots.points = RoutePlan.rest_from(focus, route) if not route.is_empty() else PackedVector2Array()
		dots.visible = not route.is_empty()


func _clear() -> void:
	route = PackedVector2Array()
	_key = ""
	if dots != null:
		dots.points = PackedVector2Array()
		dots.visible = false


## A way from `from` to `target` through the districts built now (on foot, or with a car's room),
## starting at `from`. It ends at the border when the next district is not built yet; empty when there is no way.
func compute(from: Vector2, target: Vector2, driving: bool) -> PackedVector2Array:
	var world := game.world
	var here := world.district_at(from)
	var goal := world.district_at(target)
	var path := RoutePlan.district_path(world.layouts, here, goal)
	var out := PackedVector2Array([from])
	var start := from
	for i in path.size():
		var d: String = path[i]
		var nav := navigator(d, driving)
		if nav == null:
			break  # not built yet: the way so far ends at its border
		if i > 0:  # in from the border, onto this district's own ground
			start = nav.clamp_to_area(start)
			out.append(start)
		var last := i == path.size() - 1
		var leg_to := target
		var exit := Rect2()
		if not last:
			exit = RoutePlan.best_exit(world.layouts[d], path[i + 1], start, target)
			if not exit.has_area():
				break
			leg_to = nav.clamp_to_area(exit.get_center())
		var leg := nav.route(start, leg_to)
		if leg.is_empty():
			return out if i > 0 else PackedVector2Array()  # (no way on from here: as far as it goes)
		out.append_array(leg)
		if last:
			break
		out.append(exit.get_center())  # over the border
		start = exit.get_center()
	return out


## The grid to route with in a district: the walking one, or (driving) the car's once it is made.
func navigator(district: String, driving: bool) -> CityNavigator:
	var walking: CityNavigator = game.world.navigator_of(district)
	if not driving or walking == null:
		return walking
	if _car_navs.has(district):
		return _car_navs[district]
	if not _building.has(district):
		var job := [null]
		var l: DistrictLayout = game.world.layouts[district]
		_building[district] = {"job": job, "task": WorkerThreadPool.add_task(func() -> void: job[0] = CityNavigator.new(l, CAR_CLEARANCE))}
	return walking


## The car grids finished on their threads taken in (and those of districts let go dropped).
func _collect_car_grids() -> void:
	for d in _building.keys():
		var b: Dictionary = _building[d]
		if WorkerThreadPool.is_task_completed(b.task):
			WorkerThreadPool.wait_for_task_completion(b.task)
			_building.erase(d)
			if game.world.is_ready(d) and b.job[0] != null:
				_car_navs[d] = b.job[0]
				stats.car_grids += 1
				_key = ""
	for d in _car_navs.keys():
		if not game.world.is_ready(d):
			_car_navs.erase(d)


func release() -> void:
	for d in _building:
		WorkerThreadPool.wait_for_task_completion(_building[d].task)
	_building.clear()
	_car_navs.clear()
	dots = null
