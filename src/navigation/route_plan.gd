class_name RoutePlan
extends RefCounted
## M016: the pure parts of the route guidance (RouteGuide). Which districts a
## route passes through (the ways out of each - DistrictLayout.exits - as the
## roads between them), which way out of a district to take, and where the
## dots of a route fall: a broken line of small dots along the route's
## polyline, so many pixels apart, moving gently along it (`offset`), no
## further out than `reach`. The routes themselves come from the districts'
## own walking grids (CityNavigator) - nothing here knows about buildings.


## The districts from `from_id` to `to_id`, both included ([] when there is no way, [from_id] when the same).
static func district_path(layouts: Dictionary, from_id: String, to_id: String) -> Array:
	if not layouts.has(from_id) or not layouts.has(to_id):
		return []
	if from_id == to_id:
		return [from_id]
	var came := {from_id: ""}
	var queue := [from_id]
	while not queue.is_empty():
		var here: String = queue.pop_front()
		for e in (layouts[here] as DistrictLayout).exits:
			var next := String(e.to)
			if came.has(next) or not layouts.has(next):
				continue
			came[next] = here
			if next == to_id:
				var path := [to_id]
				while String(path[0]) != from_id:
					path.push_front(came[path[0]])
				return path
			queue.append(next)
	return []


## The way out of `l` into district `to_id` that makes the shortest trip from `from` to `target` (Rect2(): none).
static func best_exit(l: DistrictLayout, to_id: String, from: Vector2, target: Vector2) -> Rect2:
	var best := Rect2()
	var cost := INF
	for e in l.exits:
		if String(e.to) != to_id:
			continue
		var c: Vector2 = (e.rect as Rect2).get_center()
		var d := from.distance_to(c) + c.distance_to(target)
		if d < cost:
			cost = d
			best = e.rect
	return best


## The length of a polyline.
static func length(points: PackedVector2Array) -> float:
	var out := 0.0
	for i in range(1, points.size()):
		out += points[i - 1].distance_to(points[i])
	return out


## How far p is from a polyline (INF for an empty one).
static func distance_to(p: Vector2, points: PackedVector2Array) -> float:
	if points.size() == 1:
		return p.distance_to(points[0])
	var best := INF
	for i in range(1, points.size()):
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, points[i - 1], points[i])))
	return best


## The rest of a route from someone at p on it: from the point on it nearest
## p onwards (the corners already passed dropped), starting at p itself.
static func rest_from(p: Vector2, points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([p])
	if points.is_empty():
		return out
	var seg := 0
	var best := p.distance_to(points[0])
	for i in range(1, points.size()):
		var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, points[i - 1], points[i]))
		if d < best:
			best = d
			seg = i
	for i in range(maxi(seg, 0), points.size()):
		if i == 0 and p.distance_to(points[0]) < 2.0:
			continue
		out.append(points[i])
	return out


## The dots along a polyline: every `spacing` px from its start, shifted on by
## `offset` (0..spacing, so they seem to move along it), up to `reach` px.
## Each {pos, along}: along is how far down the route the dot lies.
static func dots(points: PackedVector2Array, spacing: float, offset: float, reach: float) -> Array:
	var out := []
	if points.size() < 2 or spacing <= 0.0:
		return out
	var next := fposmod(offset, spacing)
	var walked := 0.0
	for i in range(1, points.size()):
		var a := points[i - 1]
		var b := points[i]
		var seg := a.distance_to(b)
		while next <= walked + seg and next <= reach:
			out.append({"pos": a.lerp(b, (next - walked) / maxf(seg, 0.001)), "along": next})
			next += spacing
		walked += seg
		if next > reach:
			break
	return out
