class_name StreetLife
extends Node2D
## The few people and cars out in the Riverside Ward at night: passers-by on
## the sidewalks and a handful of cars going round the blocks on the
## right-hand lanes. Fewer of them as the night gets late (NightClock
## activity); they come and go only out of sight. Gunfire sends people
## running; sleeping puts everyone back where the evening began.
## M015: and the street's regulars (DistrictLayout.locals), each out for their
## own hours of the night: couples walking together, men hurrying home from a
## shift, a drunk weaving along late, people standing about in doorways and
## under the lamps, small knots of talkers outside the places that keep late
## hours, a copper on point duty, delivery men carrying crates from a van to a
## door (DistrictLayout.deliveries: the van parked at the kerb for its hours).
## Now and then one of them says something - a few words over their head,
## only near the camera.

## Seconds between checks of how many should be out.
const RECOUNT := 2.0
## Never appear or vanish this close to the edge of the view (px).
const VIEW_MARGIN := 140.0

var layout: DistrictLayout
var clock: NightClock
var pedestrians: Array[Pedestrian] = []
## M015: the street's regulars, out by their own hours; the delivery vans.
var locals: Array[Pedestrian] = []
var service: Array[Car] = []
var _service_hours: Array[Vector2] = []
## M015: (who: Node2D, text: String) -> void: says a few words over someone's head.
var say: Callable
## M017: somebody has just jumped out of a car's way (Pedestrian); a carrier has set a crate down at a door (where).
var dodged: Callable
var delivered: Callable
var _chat := 6.0
var _rng := RandomNumberGenerator.new()
var traffic: Array[Car] = []
var drivers: Array[TrafficDriver] = []
## Everything else that moves or stands in the street: parked cars and the
## player's walker and the officer (for threats and obstacles).
var parked: Array[Car] = []
var others: Array[Walker] = []
## Where the camera looks (set by the game every frame).
var view := Rect2()
## M015: () -> {pos, level}: the gun Danny has out where people can see it (Armoury.shown).
var gun_shown: Callable
## False: nobody out at all (clear()).
var enabled := true
var _traffic_start: Array[Transform2D] = []
var _traffic_on: Array[bool] = []
## M018: a vehicle's hours ((-1, -1): any hour).
var _traffic_hours: Array[Vector2] = []
## M018: every vehicle's spec (the layout's, then the day's own).
var _traffic_specs: Array = []
var _recount := 0.0
## M020R: who is at the wheel of each car of the traffic (parallel to `traffic`), and each
## car's lasting place in the district's list ("t<n>"; a delivery van "s<n>") - the key a car
## keeps when it is taken out of the traffic (Fleet.adopt) and is never made again.
var motorists: Array[Motorist] = []
var _slot: Array[String] = []
var _service_slot: Array[String] = []
## M020R: a car whose driver has been frightened: Car -> {mode: "flee" | "stop" | "skid", t, swerve}.
var _override := {}
## M020R: drivers out of their cars on foot (running off, or left lying where they fell).
var on_foot: Array[Pedestrian] = []
var _resolver: AssetResolver
var _resets := 0
var _ob_pos := PackedVector2Array()  # the obstacles' places, beside `_obstacles()`'s list
## Streets Alive: the district's ordinary crowd round the camera (made by the game: Districts.give_crowd).
var crowd: Crowd
## Streets Alive: the district's small scenes, critters and pickpocket (made with the crowd).
var scenes: StreetScenes
## Streets Alive: the extra traffic written by CrowdPlan (off for the golden master's recordings).
static var more_traffic := true


func setup(p_layout: DistrictLayout, resolver: AssetResolver, p_clock: NightClock, car_scene: PackedScene,
		vehicles: Dictionary, p_parked: Array[Car], p_others: Array[Walker]) -> void:
	layout = p_layout
	clock = p_clock
	_resolver = resolver
	parked = p_parked
	others = p_others
	name = "StreetLife"
	var i := 0
	for spec in layout.walkers:
		var p := Pedestrian.new()
		add_child(p)
		var route: PackedVector2Array = layout.walk_routes[spec.route]
		p.setup(resolver, spec.look, route, point_along(route, spec.at), 101 + i)
		pedestrians.append(p)
		i += 1
	_make_locals(resolver, vehicles, car_scene)
	var glow := resolver.get_texture("fx/glow")
	var wheel := resolver.get_texture(CarWheels.LOGICAL)
	var slot := 0
	var temper := RandomNumberGenerator.new()
	temper.seed = hash(layout.id) + 2020
	var extra: Array = CrowdPlan.extra_traffic(layout) if more_traffic else []
	for spec in layout.traffic + DayStreet.traffic(layout) + extra:  # M018: and the day's own vehicles; Streets Alive: and more
		_slot.append("t%d" % slot)
		slot += 1
		motorists.append(Motorist.make(temper.randf(), temper.randf()))  # M020R: the same driver each time
		var loop: PackedVector2Array = layout.drive_loops[spec.loop]
		var seg: int = spec.segment
		var a := loop[seg]
		var b := loop[(seg + 1) % loop.size()]
		var at := Transform2D((b - a).angle(), a.lerp(b, spec.at))
		var vehicle: VehicleType = vehicles[spec.type]
		var c: Car = car_scene.instantiate()
		c.name = "Traffic%d" % traffic.size()
		c.z_index = Layers.Z_ACTOR
		add_child(c)
		var paint: String = vehicle.paints[int(spec.paint) % vehicle.paints.size()]
		c.setup(vehicle, resolver.get_texture(paint), paint)
		c.place(at)
		var lights := VehicleLights.new()
		lights.setup(c, glow)
		lights.set_on(true)
		CarWheels.new().setup(c, wheel)
		c.driven = true
		traffic.append(c)
		drivers.append(TrafficDriver.new(loop, seg))
		_traffic_start.append(at)
		_traffic_on.append(true)
		_traffic_hours.append(Vector2(float(spec.hours[0]), float(spec.hours[1])) if spec.has("hours") else Vector2(-1, -1))
		_traffic_specs.append(spec)
		if not _runs_now(traffic.size() - 1):
			_set_traffic(traffic.size() - 1, false)  # M018: a vehicle of the day starts off outside its hours


## M015: the street's regulars and the delivery vans with their carriers.
func _make_locals(resolver: AssetResolver, vehicles: Dictionary, car_scene: PackedScene) -> void:
	_rng.seed = hash(layout.id) + 1932
	var k := 0
	for spec in layout.locals + DayStreet.locals(layout):  # M018: the day's regulars after the night's
		var p := Pedestrian.new()
		add_child(p)
		var route: PackedVector2Array
		var at: Vector2
		if spec.has("route"):
			route = layout.walk_routes[spec.route]
			at = point_along(route, float(spec.get("at", 0.5)))
		else:
			at = spec.pos
			route = PackedVector2Array([at])
		p.setup(resolver, spec.look, route, at, 501 + k)
		p.name = "Local%d" % k
		p.configure(spec, resolver)
		locals.append(p)
		k += 1
	for k2 in layout.locals.size():
		var spec2: Dictionary = layout.locals[k2]
		if spec2.has("with"):
			locals[k2].companion = locals[int(spec2.with)]
	for dv in layout.deliveries + DayStreet.deliveries(layout):  # M018: and each door's morning van
		var vehicle: VehicleType = vehicles[dv.vehicle]
		var c: Car = car_scene.instantiate()
		c.name = "Delivery%d" % service.size()
		c.z_index = Layers.Z_ACTOR
		add_child(c)
		var paint: String = vehicle.paints[int(dv.get("paint", 0)) % vehicle.paints.size()]
		c.setup(vehicle, resolver.get_texture(paint), paint)
		c.place(Transform2D(float(dv.rot), dv.pos))
		service.append(c)
		_service_slot.append("s%d" % (service.size() - 1))
		var hrs := Vector2(float(dv.hours[0]), float(dv.hours[1]))
		_service_hours.append(hrs)
		var back: Vector2 = (dv.pos as Vector2) - Vector2.from_angle(float(dv.rot)) * (vehicle.size.x * 0.5 + 12.0)
		var route2 := PackedVector2Array([back, dv.door])
		var looks: Array = dv.get("looks", ["characters/worker"])
		for j in looks.size():
			var p2 := Pedestrian.new()
			add_child(p2)
			p2.setup(resolver, looks[j], route2, back.lerp(dv.door, 0.35 + 0.4 * j), 601 + service.size() * 10 + j)
			p2.name = "Carrier%d_%d" % [service.size(), j]
			p2.configure({"kind": "carry", "hours": dv.hours, "lines": dv.get("lines", [])}, resolver)
			p2.brain.dir = 1 if j == 0 else -1
			p2.brain.index = 1 if j == 0 else 0
			p2.brain.carrying = j == 0
			locals.append(p2)
	recount_locals(true)  # each out (or not) as their hours say, from the start


## Everyone on foot in the street: the passers-by and the regulars.
func everyone() -> Array[Pedestrian]:
	var out: Array[Pedestrian] = pedestrians.duplicate()
	out.append_array(locals)
	out.append_array(on_foot)  # M020R
	if crowd != null:
		out.append_array(crowd.people)  # Streets Alive
	if scenes != null:
		out.append_array(scenes.people)
	return out


## The point a share t (0..1) of the way along a polyline.
static func point_along(route: PackedVector2Array, t: float) -> Vector2:
	var total := 0.0
	for k in range(route.size() - 1):
		total += route[k].distance_to(route[k + 1])
	var left := total * clampf(t, 0.0, 1.0)
	for k in range(route.size() - 1):
		var d := route[k].distance_to(route[k + 1])
		if left <= d:
			return route[k].lerp(route[k + 1], left / maxf(d, 0.001))
		left -= d
	return route[route.size() - 1]


## How many passers-by and cars should be out at this hour.
func wanted_pedestrians() -> int:
	return clampi(roundi(pedestrians.size() * clock.activity()), mini(1, pedestrians.size()), pedestrians.size())


func wanted_traffic() -> int:
	var n := 0
	for i in traffic.size():
		if _runs_now(i):
			n += 1
	return clampi(roundi(n * clock.activity()), mini(1, n), n)


## M018: a vehicle is on the road at this hour (the day's own only in theirs).
func _runs_now(i: int) -> bool:
	var h := _traffic_hours[i] if i < _traffic_hours.size() else Vector2(-1, -1)
	return h.x < 0.0 or (clock.minute >= h.x and clock.minute < h.y)


func active_pedestrians() -> int:
	return pedestrians.filter(func(p: Pedestrian) -> bool: return p.active).size()


func active_traffic() -> int:
	return _traffic_on.count(true)


func hear_gunshot(at: Vector2) -> void:
	for p in everyone():
		p.hear_gunshot(at)
	if scenes != null:
		scenes.hear_gunshot(at)


## M015: a car knocked somebody down at `at`: the people near enough to see
## it scatter (the one knocked down runs once they are up again).
func scare(at: Vector2, radius: float) -> void:
	for p in everyone():
		if p.active and not p.body.down:
			p.brain.scare(p.body.global_position, at, radius, 3.0 + p.body.knocked)


## Empties the streets: everyone indoors, every car off the road.
func clear() -> void:
	enabled = false
	if crowd != null:
		crowd.release_all()
	if scenes != null:
		scenes.release_all()
	for p in everyone():
		p.set_active(false)
	for i in traffic.size():
		_set_traffic(i, false)
	for i in service.size():
		_set_service(i, false)


## Everyone back where the evening began.
func reset() -> void:
	if not enabled:
		return
	for p in on_foot:  # M020R: the drivers who got out have gone home
		p.queue_free()
	on_foot.clear()
	if crowd != null:
		crowd.release_all()  # Streets Alive: (filled again at the next look)
	if scenes != null:
		scenes.release_all()
	_override.clear()
	var temper := RandomNumberGenerator.new()
	_resets += 1
	temper.seed = hash(layout.id) + 2020 + _resets * 7
	for i in motorists.size():
		motorists[i] = Motorist.make(temper.randf(), temper.randf())
	for p in everyone():
		p.reset()
	recount_locals(true)
	for i in traffic.size():
		traffic[i].place(_traffic_start[i])
		traffic[i].driven = true
		drivers[i] = TrafficDriver.new(drivers[i].route, _start_segment(i))
		_set_traffic(i, _runs_now(i))  # M018: the day's own vehicles only in their hours


func _start_segment(i: int) -> int:
	return int(_traffic_specs[i].segment)


func _set_traffic(i: int, on: bool) -> void:
	_traffic_on[i] = on
	var c := traffic[i]
	c.active = on
	c.visible = on
	c.collision_layer = Layers.CARS if on else 0
	c.collision_mask = 7 if on else 0
	if not on:
		c.model.velocity = Vector2.ZERO


func _set_service(i: int, on: bool) -> void:
	var c := service[i]
	c.visible = on
	c.collision_layer = Layers.CARS if on else 0
	c.collision_mask = 7 if on else 0


## M015: the regulars out for their hours and the vans at the kerb for theirs
## (coming and going only where nobody sees it, unless `now`).
func recount_locals(now := false) -> void:
	if not enabled:
		return
	var minute := clock.minute
	for p in locals:
		var want := p.out_at(minute)
		if want != p.active and (now or _out_of_sight(p.body.global_position)):
			p.set_active(want)
	for i in service.size():
		var want2 := minute >= _service_hours[i].x and minute < _service_hours[i].y
		if want2 != service[i].visible and (now or _out_of_sight(service[i].global_position)):
			_set_service(i, want2)


func _out_of_sight(p: Vector2) -> bool:
	return not view.grow(VIEW_MARGIN).has_point(p)


## Sends people home (or out) as the hour changes, only where nobody sees it.
func recount() -> void:
	if not enabled:
		return
	var want_p := wanted_pedestrians()
	var have_p := active_pedestrians()
	for p in pedestrians:
		var pos := p.body.global_position
		if have_p > want_p and p.active and _out_of_sight(pos):
			p.set_active(false)
			have_p -= 1
		elif have_p < want_p and not p.active and _out_of_sight(pos):
			p.set_active(true)
			have_p += 1
	var want_t := wanted_traffic()
	for i in traffic.size():  # M018: first the day's own off outside their hours (where nobody sees)
		if _traffic_on[i] and not _runs_now(i) and _out_of_sight(traffic[i].global_position):
			_set_traffic(i, false)
	var have_t := active_traffic()
	for i in traffic.size():
		var pos2 := traffic[i].global_position
		if have_t > want_t and _traffic_on[i] and _out_of_sight(pos2):
			_set_traffic(i, false)
			have_t -= 1
		elif have_t < want_t and not _traffic_on[i] and _runs_now(i) and _out_of_sight(pos2):
			_set_traffic(i, true)
			have_t += 1
	recount_locals()
	if crowd != null:
		crowd.update(view, clock.minute, others[0].global_position if not others.is_empty() and others[0] != null else view.get_center())
	if scenes != null:
		scenes.update(view, clock.minute)
	for p in on_foot.duplicate():  # M020R: a driver who ran off is gone once out of sight
		if not p.has_meta("held") and not p.body.down and _out_of_sight(p.body.global_position) \
				and p.brain.state != PedestrianBrain.State.FLEE:
			on_foot.erase(p)
			p.queue_free()


func _physics_process(dt: float) -> void:
	_recount -= dt
	if _recount <= 0.0:
		_recount = RECOUNT
		recount()
	var movers := []
	for c in parked + traffic + service:
		if c.visible:
			movers.append({"pos": c.global_position, "vel": c.model.velocity if c.model != null else Vector2.ZERO})
	var danny: Dictionary = gun_shown.call() if gun_shown.is_valid() else {}
	for p in pedestrians:
		_tick(p, dt, movers, danny)
	for p in locals:
		_tick(p, dt, movers, danny)
	for p in on_foot:
		if not p.has_meta("held"):
			_tick(p, dt, movers, danny)
	if crowd != null:
		for p in crowd.people:
			_tick(p, dt, movers, danny)
		crowd.tick()
	if scenes != null:
		scenes.tick(dt, movers, danny)
	_chatter(dt)
	var obstacles := _obstacles()
	for i in traffic.size():
		if not _traffic_on[i]:
			continue
		var c := traffic[i]
		if _override.has(c):
			_panicked(i, c, dt)
			continue
		var pos := c.global_position
		var speed := c.model.forward_speed()
		# Only what the driver could see ahead (`TrafficDriver.clear_speed` looks no further
		# than `look`, and no wider than an obstacle's radius and the clearance): the same
		# answer, without testing every obstacle in the district for every car.
		var reach := 40.0 + speed * speed / (2.0 * TrafficDriver.PLAN_BRAKE) + 50.0 + 80.0
		var reach2 := reach * reach
		var mine := []
		for k in _ob_pos.size():
			if _ob_pos[k].distance_squared_to(pos) <= reach2 and obstacles[k].owner != c:
				mine.append(obstacles[k])
		var cmd := drivers[i].decide(pos, c.model.heading, speed, mine, _crossing_busy(c))
		c.steer = cmd.steer
		c.throttle = cmd.throttle
		c.brake = cmd.brake


# ------------------------------------------------------------------ M020R: drivers under fire

## A frightened driver: "flee" (foot down along the road, a swerve first, for `secs`, then
## driving as before), "stop" (brakes on and sits there) or "skid" (hit: the wheel goes for
## `secs`, then brakes and stops). `swerve`: which way the wheel jerks (-1..1).
func panic(c: Car, mode: String, secs: float, swerve := 0.0) -> void:
	_override[c] = {"mode": mode, "t": secs, "total": secs, "swerve": swerve}


func panicking(c: Car) -> String:
	return String(_override.get(c, {}).get("mode", ""))


func calm(c: Car) -> void:
	_override.erase(c)


func _panicked(i: int, c: Car, dt: float) -> void:
	var ov: Dictionary = _override[c]
	ov.t = float(ov.t) - dt
	match String(ov.mode):
		"flee":
			var cmd := drivers[i].decide(c.global_position, c.model.heading, c.model.forward_speed(), [], false)
			var jerk := float(ov.swerve) if float(ov.total) - float(ov.t) < 0.5 else 0.0
			c.steer = clampf(cmd.steer + jerk, -1.0, 1.0)
			c.throttle = true
			c.brake = false
			if float(ov.t) <= 0.0:
				_override.erase(c)  # breathing again: back to the road's pace
		"skid":
			c.steer = float(ov.swerve)
			c.throttle = false
			c.brake = float(ov.t) < 0.5
			if float(ov.t) <= 0.0:
				_override[c] = {"mode": "stop", "t": INF, "total": INF, "swerve": 0.0}
		_:
			c.steer = 0.0
			c.throttle = false
			c.brake = true


## The driver of car `c` (null for a car not in the traffic).
func motorist_of(c: Car) -> Motorist:
	var i := traffic.find(c)
	return motorists[i] if i >= 0 else null


## Whether `c` is one of this street's cars (the traffic or a delivery van).
func owns(c: Car) -> bool:
	return traffic.has(c) or service.has(c)


## M020R: car `c` leaves the street's keeping (taken: the Fleet keeps it from now on, as
## any parked car). Returns its lasting key ("t<n>" or "s<n>"; "" when it is not ours).
## The caller moves the node out of the street (it would go with the district otherwise).
func release(c: Car) -> String:
	_override.erase(c)
	var i := traffic.find(c)
	if i >= 0:
		var key := _slot[i]
		for a in [traffic, drivers, _traffic_start, _traffic_on, _traffic_hours, _traffic_specs, motorists, _slot]:
			a.remove_at(i)
		return key
	var j := service.find(c)
	if j >= 0:
		var key2 := _service_slot[j]
		service.remove_at(j)
		_service_hours.remove_at(j)
		_service_slot.remove_at(j)
		return key2
	return ""


## M020R: the cars taken out of this district's traffic in an earlier session are not made
## twice: `keys` ("t<n>"/"s<n>" -> anything) are taken away again.
func drop_slots(keys: Dictionary) -> void:
	for k in keys:
		var i := _slot.find(String(k))
		var c: Car = traffic[i] if i >= 0 else null
		if c == null:
			var j := _service_slot.find(String(k))
			c = service[j] if j >= 0 else null
		if c != null:
			release(c)
			c.queue_free()


## M020R: a driver out of a car, on foot at `at` (a passer-by from then on: they run when
## frightened and walk off along the nearest pavement). `held`: someone else moves them for now.
func add_on_foot(look_name: String, at: Vector2, seed_value: int, held := false) -> Pedestrian:
	var route := PackedVector2Array([at])
	var best := INF
	for r in layout.walk_routes:  # the nearest pavement to walk away along
		var pr: PackedVector2Array = r
		for q in pr:
			if q.distance_to(at) < best:
				best = q.distance_to(at)
				route = pr
	var p := Pedestrian.new()
	add_child(p)
	p.setup(_resolver, look_name, route, at, seed_value)
	p.body.place(at, 0.0)
	if held:
		p.set_meta("held", true)
	on_foot.append(p)
	return p


## Cars as circles along their length (three for a car; M009: more, and a
## little wider, for a lorry or a bus), people as one.
func _obstacles() -> Array:
	var out := []
	_ob_pos.clear()
	for c in parked + traffic + service:
		if not c.visible:
			continue
		var reach := maxf(26.0, c.vehicle.size.x * 0.5 - 14.0)
		var n := ceili(reach / 26.0 - 0.001)
		var f := Vector2.from_angle(c.global_rotation) * (reach / n)
		var radius := maxf(17.0, c.vehicle.size.y * 0.5 - 1.0)
		for k in range(-n, n + 1):
			out.append({"pos": c.global_position + f * k, "radius": radius, "owner": c})
			_ob_pos.append(c.global_position + f * k)
	for w in others:
		if w.visible:
			out.append({"pos": w.global_position, "radius": 12.0, "owner": w})
			_ob_pos.append(w.global_position)
	for p in everyone():
		if p.active:
			out.append({"pos": p.body.global_position, "radius": 12.0, "owner": p.body})
			_ob_pos.append(p.body.global_position)
	return out


## A person's tick, and (M017) the moments heard: a jump out of a car's way, a crate set down.
func _tick(p: Pedestrian, dt: float, movers: Array, danny: Dictionary) -> void:
	var was_dodging := p.brain.state == PedestrianBrain.State.DODGE
	var carried := p.brain.carrying
	p.tick(dt, movers, danny)
	if not was_dodging and p.brain.state == PedestrianBrain.State.DODGE and dodged.is_valid():
		dodged.call(p)
	if carried and not p.brain.carrying and p.active and delivered.is_valid() and p.brain.state != PedestrianBrain.State.FLEE:
		delivered.call(p.body.global_position)


## M015: every few seconds one of the regulars near the camera says something
## - the next in a knot of talkers, a drunk, a copper on point duty.
func _chatter(dt: float) -> void:
	_chat -= dt
	if _chat > 0.0 or not say.is_valid() or not enabled:
		return
	_chat = _rng.randf_range(4.0, 8.0)
	var near := view.grow(60.0)
	var talkers: Array[Pedestrian] = []
	for p in locals:
		if p.active and not p.body.down and not p.lines.is_empty() and near.has_point(p.body.global_position) \
				and p.brain.state != PedestrianBrain.State.FLEE:
			talkers.append(p)
	if crowd != null:
		talkers.append_array(crowd.talkers(near))
	if talkers.is_empty():
		return
	var who: Pedestrian = talkers[_rng.randi() % talkers.size()]
	say.call(who.body, String(who.lines[_rng.randi() % who.lines.size()]))


## True when the crossing just ahead of `c` has another car in it (wait at the line).
func _crossing_busy(c: Car) -> bool:
	var fwd := Vector2.from_angle(c.model.heading)
	var probe := c.global_position + fwd * 70.0
	for j in layout.junctions:
		var box: Rect2 = j
		if box.has_point(c.global_position) or not box.has_point(probe):
			continue  # already in it (carry on), or not about to enter
		for other in parked + traffic:
			if other != c and other.visible and box.grow(6.0).has_point(other.global_position) \
					and other.model.velocity.length() > 8.0:
				return true
	return false
