class_name RoomPaths
extends RefCounted
## M016: whether someone can walk inside a room from one point to another,
## round its solid furniture and inside its walls (pure; a breadth-first walk
## on a 6 px grid, like a person looking where to step). Used to check every
## generated room: each place to stand reachable from its street door.

const STEP := 6.0


static func path(plan: InteriorPlan, from: Vector2, to: Vector2, reach: float = 20.0, radius: float = 11.0) -> Array:
	var walls := plan.wall_boxes()
	var solids: Array = []
	for f in plan.furniture:
		if f.has("box"):
			solids.append(f)
	var free := func(q: Vector2) -> bool:
		if not plan.room.has_point(q):
			return false
		for b in walls:
			if (b as Rect2).grow(radius).has_point(q):
				return false
		for f in solids:
			var local: Vector2 = (q - (f.pos as Vector2)).rotated(-float(f.get("rot", 0.0)))
			if Rect2(-(f.box as Vector2) * 0.5, f.box).grow(radius).has_point(local):
				return false
		return true
	var start := Vector2i(roundi(from.x / STEP), roundi(from.y / STEP))
	var parent := {start: start}
	var queue := [start]
	var goal := Vector2i(-999999, -999999)
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1),
		Vector2i(1, -1), Vector2i(-1, -1)]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if (Vector2(c) * STEP).distance_to(to) <= reach:
			goal = c
			break
		for n in dirs:
			var nc: Vector2i = c + n
			if not parent.has(nc) and free.call(Vector2(nc) * STEP):
				parent[nc] = c
				queue.append(nc)
	if goal.x == -999999:
		return []
	var cells := [goal]
	while cells[0] != start:
		cells.push_front(parent[cells[0]])
	return cells.map(func(c: Vector2i) -> Vector2: return Vector2(c) * STEP)


static func reachable(plan: InteriorPlan, from: Vector2, to: Vector2, reach: float = 20.0) -> bool:
	return not path(plan, from, to, reach).is_empty()


## What is wrong with a room, as words (empty when nothing): a spot that cannot
## be reached from inside its street door, a person standing in furniture.
static func problems(plan: InteriorPlan) -> Array[String]:
	var out: Array[String] = []
	var start := plan.inside_door(0, 14.0)
	for s in plan.spots:
		if not plan.room.has_point(s.pos):
			out.append("%s outside the room" % s.id)
		elif not reachable(plan, start, s.pos, float(s.radius) - 6.0):
			out.append("%s unreachable" % s.id)
	for person in plan.people:
		for f in plan.furniture:
			if not f.has("box"):
				continue
			var local: Vector2 = ((person.pos as Vector2) - (f.pos as Vector2)).rotated(-float(f.get("rot", 0.0)))
			if Rect2(-(f.box as Vector2) * 0.5, f.box).has_point(local):
				out.append("%s inside %s" % [person.id, f.kind])
	return out
