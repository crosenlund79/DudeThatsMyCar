class_name BuildingStates
extends RefCounted
## M016: what has happened in each of the city's ordinary rooms (pure, saved
## as the "buildings" section): whether Danny has been in, on which night
## first and how often, the lights switched off, the thing to read read, which
## of its people he has met. Kept by building id, so two buildings built from
## the same template never share any of it. A building he never entered has
## no entry at all.

## id -> {first: night, visits: int, lights_off: bool, read: bool, met: [n]}
var data := {}


func _entry(id: String) -> Dictionary:
	if not data.has(id):
		data[id] = {"first": 0, "visits": 0, "lights_off": false, "read": false, "met": []}
	return data[id]


## Danny steps in (counted once per stepping in). True the first time ever.
func visit(id: String, night: int) -> bool:
	var e := _entry(id)
	var first := int(e.visits) == 0
	if first:
		e.first = night
	e.visits = int(e.visits) + 1
	return first


func visited(id: String) -> bool:
	return data.has(id) and int(data[id].visits) > 0


func visits(id: String) -> int:
	return int(data[id].visits) if data.has(id) else 0


func lights_on(id: String) -> bool:
	return not (data.has(id) and bool(data[id].lights_off))


## Flips the lights; returns whether they are on now.
func toggle_lights(id: String) -> bool:
	var e := _entry(id)
	e.lights_off = not bool(e.lights_off)
	return not bool(e.lights_off)


func mark_read(id: String) -> void:
	_entry(id).read = true


func was_read(id: String) -> bool:
	return data.has(id) and bool(data[id].read)


## Danny meets person n of the building; true the first time.
func meet(id: String, n: int) -> bool:
	var e := _entry(id)
	if (e.met as Array).has(n):
		return false
	(e.met as Array).append(n)
	return true


func has_met(id: String, n: int) -> bool:
	return data.has(id) and (data[id].met as Array).has(n)


func to_dict() -> Dictionary:
	return data.duplicate(true)


## Restores a saved section; anything malformed is dropped, not trusted.
func from_dict(d: Dictionary) -> void:
	data = {}
	for id in d:
		var e: Variant = d[id]
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var met: Array = []
		for n in (e.get("met", []) as Array if typeof(e.get("met", [])) == TYPE_ARRAY else []):
			if not met.has(int(n)):
				met.append(int(n))
		data[String(id)] = {"first": maxi(0, int(e.get("first", 0))), "visits": maxi(0, int(e.get("visits", 0))),
			"lights_off": bool(e.get("lights_off", false)), "read": bool(e.get("read", false)), "met": met}
