class_name BuildingDirectory
extends RefCounted
## M016: every district's building records (BuildingCatalog), made once at
## start-up from the layouts like the rest of a district's data, and what has
## happened in them (BuildingStates). Lookups by building id, by the ids of
## the things in its room ("occ/...", "read/...", "lights/...", "bld/..."),
## and by district. Pure: nothing here is a scene.

var records: Array = []
var by_id := {}
var by_district := {}
var states := BuildingStates.new()


func _init(layouts: Array = []) -> void:
	for l in layouts:
		add_district(l)


func add_district(l: DistrictLayout) -> void:
	var list := BuildingCatalog.for_district(l)
	by_district[l.id] = list
	for r in list:
		records.append(r)
		by_id[r.id] = r


func record(id: String) -> Dictionary:
	return by_id.get(id, {})


## The building id inside a thing's id: "occ/market/12/0" -> "market/12",
## "bld/market/12" -> "market/12", "read/market/12" -> "market/12".
static func building_of(thing: String) -> String:
	var parts := thing.split("/")
	if parts.size() < 3 or not parts[0] in ["occ", "read", "lights", "bld"]:
		return ""
	return "%s/%s" % [parts[1], parts[2]]


static func occupant_of(thing: String) -> int:
	var parts := thing.split("/")
	return int(parts[3]) if parts.size() >= 4 and parts[0] == "occ" else -1


func record_of(thing: String) -> Dictionary:
	return record(building_of(thing))


## The record whose street door is within `reach` of p (in `district`, or any), or {}.
func door_near(p: Vector2, reach: float, district: String = "") -> Dictionary:
	var lists: Array = [by_district.get(district, [])] if district != "" else by_district.values()
	var best := {}
	var best_d := reach
	for list in lists:
		for r in list:
			var dist := (r.entrance as Vector2).distance_to(p)
			if dist <= best_d:
				best = r
				best_d = dist
	return best


## How many doors of each kind of access a district has (for the report and the tests).
func counts(district: String) -> Dictionary:
	var out := {"doors": 0, "open": 0, "restricted": 0, "locked": 0}
	for r in by_district.get(district, []):
		out.doors += 1
		out[r.access] += 1
	return out
