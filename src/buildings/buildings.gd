class_name Buildings
extends JobDirector
## M016: the city's ordinary buildings in the game. Every building with a
## street door (BuildingDirectory) is a lightweight record until Danny comes
## near: its door is drawn on its facade and its brass plate lies on the
## pavement as soon as its district is built (lit and warm where it opens,
## shut where it does not, by the hour); within PREFETCH of the door its
## room's graphics start loading on worker threads (AssetResolver.prefetch -
## no scene work off the main thread); within PREPARE its room is made
## (Interiors.add_room: walls, furniture, light, people) so the door opens at
## once when he gets there. Rooms he has walked away from stay a while
## (CACHE_SECONDS) and then go (beyond UNLOAD, or more than MAX_ROOMS made);
## the room he stands in never goes. What happened in each room - visits, the
## lights, what he read, whom he met - is kept per building (BuildingStates)
## and saved, so a room made again is as he left it. A shop that shuts for
## the night shuts its door; a restricted place lets him in and its people
## say so. Measured: how long each room took to make, the worst, how many.

const PREFETCH := 650.0
const PREPARE := 300.0
const UNLOAD := 760.0
const CACHE_SECONDS := 20.0
const MAX_ROOMS := 8
const EVERY := 0.12
## The doors' plates follow the hours this often (game seconds).
const PLATES_EVERY := 2.0
## How dim a room is with its lights off.
const LIGHTS_OFF := 0.22

var game: Game
var directory: BuildingDirectory
## record id -> {plan: InteriorPlan, view: InteriorView, district, last: seconds}
var rooms := {}
var stats := {"made": 0, "unmade": 0, "usec_total": 0, "usec_worst": 0, "prefetched": 0, "hits": 0}
var _plans := {}
var _prefetched := {}
var _left := 0.0
var _plates_left := 0.0
var _now := 0.0


func _init(p_game: Game) -> void:
	game = p_game


func id() -> String:
	return "buildings"


## The records (data, every district) and, for the ward built at start-up, its doors and plates.
func setup() -> void:
	directory = BuildingDirectory.new(game.world.layouts.values() if game.world != null else [game.layout])
	if game.talk != null:
		game.talk.buildings = directory
	game.interiors.changed.connect(_room_changed)
	var ward: DistrictLayout = game.layout
	_district_built(ward.id, ward, game.world.loaded[ward.id].node if game.world != null and game.world.loaded.has(ward.id) else game.city)
	_map_doors(game.clock.minute)  # the maps know the open doors from the start


func district_ready(district: String, layout: DistrictLayout, node: Node2D) -> void:
	_district_built(district, layout, node)


func _district_built(district: String, l: DistrictLayout, node: Node) -> void:
	var city: City = game.world.city_of(district) if game.world != null else game.city
	if city == null:
		return
	var recs: Array = directory.by_district.get(district, [])
	for r in recs:
		var host: BuildingView = city.buildings[city.building_index(int(r.index))]
		var side: Vector2 = r.side
		var centre: Vector2 = (r.door as Vector2) + side * InteriorPlan.WALL * 0.5
		var along := side.orthogonal() * float(r.door_width) * 0.5
		host.add_doorway(centre - along, centre + along, side, r.access != "locked")
	if game.plates != null:
		game.plates.add_buildings(district, recs, l, node, game.clock.minute)


func district_unloading(district: String) -> void:
	for rid in rooms.keys():
		if rooms[rid].district == district:
			game.interiors.remove_room((rooms[rid].plan as InteriorPlan).id)
			rooms.erase(rid)
			stats.unmade += 1


## Every few frames while the night runs: graphics fetched ahead, rooms made
## near their doors, rooms far behind let go.
func clock(minute: float, delta: float) -> void:
	_now += delta
	if game.interiors.current != _life_for:  # (a game begun or loaded in a room: no change was heard)
		_room_life(game.interiors.current)
	_left -= delta
	_plates_left -= delta
	if _plates_left <= 0.0:
		_plates_left = PLATES_EVERY
		if game.plates != null:
			game.plates.refresh_buildings(directory, minute)
		_map_doors(minute)
		_shutters(minute)
	if _left > 0.0:
		return
	_left = EVERY
	update(_focus(), minute)


## M016: the doors that open now, for the minimap and the city map ([{pos, open}]: open to anyone, or staff only).
func door_marks(minute: float) -> Array:
	var out := []
	for r in directory.records:
		if r.access != "locked" and BuildingCatalog.opens(r, minute):
			out.append({"pos": r.entrance, "open": r.access == "open"})
	return out


func _map_doors(minute: float) -> void:
	var hud := game.hud
	if hud == null:
		return
	var d := door_marks(minute)
	if hud.minimap != null:
		hud.minimap.doors = d
	if hud.city_map != null:
		hud.city_map.doors = d


func _focus() -> Vector2:
	var player := game.player
	if player != null and not player.on_foot():
		return player.body().global_position
	return game.walker.global_position if game.walker != null else Vector2.INF


## The streaming itself, from where Danny is (tests call it directly).
func update(p: Vector2, minute: float) -> void:
	if p == Vector2.INF or game.world == null:
		return
	for district in game.world.ready_ids():
		for r in directory.by_district.get(district, []):
			var d := (r.entrance as Vector2).distance_to(p)
			if d < PREFETCH and not _prefetched.has(r.id) and String(r.template) != "":
				_prefetched[r.id] = true
				stats.prefetched += game.resolver.prefetch(_graphics_of(r))
			if rooms.has(r.id):
				if d < UNLOAD:
					rooms[r.id].last = _now
			elif d < PREPARE and BuildingCatalog.opens(r, minute):
				make(r)
	var current: InteriorPlan = game.interiors.current
	for rid in rooms.keys():
		var e: Dictionary = rooms[rid]
		var inside: bool = current != null and current == e.plan
		var shut := not BuildingCatalog.opens(directory.record(rid), minute)
		if not inside and (_now - float(e.last) > CACHE_SECONDS or shut):
			unmake(rid)
	while rooms.size() > MAX_ROOMS:
		var oldest := ""
		var t := INF
		for rid in rooms:
			if float(rooms[rid].last) < t and not (current != null and current == rooms[rid].plan):
				t = rooms[rid].last
				oldest = rid
		if oldest == "" or not unmake(oldest):
			break


## Makes a building's room now (its district must be built). Returns its view (null if none).
func make(r: Dictionary) -> InteriorView:
	if rooms.has(r.id):
		stats.hits += 1
		return rooms[r.id].view
	var district: String = r.district
	if game.world == null or not game.world.is_ready(district):
		return null
	var t0 := Time.get_ticks_usec()
	var plan := plan_of(r)
	if plan == null:
		return null
	var city := game.world.city_of(district)
	var view := game.interiors.add_room(plan, city, game.world.loaded[district].node)
	if view == null:
		return null
	city.set_footprint_solid(int(r.index), false)  # its room's walls (with the door) stand instead
	rooms[r.id] = {"plan": plan, "view": view, "district": district, "last": _now}
	_apply_state(r, view)
	var us := Time.get_ticks_usec() - t0
	stats.made += 1
	stats.usec_total += us
	stats.usec_worst = maxi(stats.usec_worst, us)
	return view


func unmake(rid: String) -> bool:
	if not rooms.has(rid):
		return false
	if not game.interiors.remove_room((rooms[rid].plan as InteriorPlan).id):
		return false
	var r := directory.record(rid)
	var city := game.world.city_of(String(r.district)) if game.world != null else null
	if city != null:
		city.set_footprint_solid(int(r.index), true)
	rooms.erase(rid)
	stats.unmade += 1
	return true


## The plan of a building's room, made once and kept (pure data, small).
func plan_of(r: Dictionary) -> InteriorPlan:
	if not _plans.has(r.id):
		_plans[r.id] = InteriorTemplates.plan_for(r)
	return _plans[r.id]


func _graphics_of(r: Dictionary) -> Array:
	var plan := plan_of(r)
	if plan == null:
		return []
	var out := [plan.floor]
	for f in plan.furniture:
		if not out.has(f.kind):
			out.append(f.kind)
	for person in plan.people:
		if not out.has(person.look):
			out.append(person.look)
	return out


## The room containing p made at once (a saved game resumed in it, a taxi, the developer tools).
func prepare_at(p: Vector2) -> InteriorView:
	for r in directory.records:
		if (r.room as Rect2).has_point(p) and String(r.template) != "":
			return make(r)
	return null


## The lights and the switch's words as the building's state says.
func _apply_state(r: Dictionary, view: InteriorView) -> void:
	var on := directory.states.lights_on(r.id)
	view.dim(1.0 if on else LIGHTS_OFF)
	for s in view.plan.spots:
		if String(s.id).begins_with("lights/"):
			s.prompt = "Switch the lights off" if on else "Switch the lights on"


## Streets Alive: the room Danny is in, inhabited (RoomLife), or null.
var life: RoomLife
var _life_for: InteriorPlan


func _room_changed(plan: InteriorPlan) -> void:
	_room_life(plan)
	if plan == null or not plan.id.begins_with("bld/"):
		return
	var rid := BuildingDirectory.building_of(plan.id)
	var r := directory.record(rid)
	if r.is_empty():
		return
	directory.states.visit(rid, game.rackets.night)
	if r.access == "restricted":  # the people who keep it let him know
		var v := game.interiors.view_of(plan.id)
		if v != null and not v.people.is_empty() and game.street_lines != null:
			var who: Walker = v.people.values()[0]
			game.street_lines.say(who, ["Staff only, mister.", "Hey - you can't be in here.", "Help you? This ain't a public place."][int(r.seed) % 3])


## Streets Alive: people, a radio, a rat in the room Danny walked into; the last room's go as he leaves.
func _room_life(plan: InteriorPlan) -> void:
	_life_for = plan
	if life != null and is_instance_valid(life):
		if plan != null and life.plan == plan and not life._leaving:
			return
		if plan == null:
			life.leave()
		else:
			life.queue_free()  # (straight into another room: no overlap)
	life = null
	if plan == null or not RoomLife.enabled:
		return
	var r := {}
	if plan.id.begins_with("bld/"):
		r = directory.record(BuildingDirectory.building_of(plan.id))
	if not RoomLife.wanted(plan, r):
		return
	var v := game.interiors.view_of(plan.id)
	if v == null:
		return
	life = RoomLife.new()
	v.add_child(life)
	life.setup(plan, r, game)


## The street door of a building that does not open now, within reach of p: a spot to try it.
func door_spot(p: Vector2) -> Dictionary:
	var district := game.world.district_at(p) if game.world != null else ""
	var r := directory.door_near(p, 26.0, district)
	if r.is_empty() or rooms.has(r.id):
		return {}
	if BuildingCatalog.opens(r, game.clock.minute):
		make(r)  # (not made yet: it is now, and its door opens on the next look)
		return {}
	return {"id": "locked", "prompt": "Try the door", "text": BuildingCatalog.closed_words(r, game.clock.minute), "talk": "", "pos": r.entrance}


func handles_spot(spot_id: String) -> bool:
	return spot_id.begins_with("lights/")


## E at the light switch: the lights off or on, kept for this building only.
func use_spot(s: Dictionary) -> void:
	var rid := BuildingDirectory.building_of(String(s.id))
	if not rooms.has(rid):
		return
	directory.states.toggle_lights(rid)
	_apply_state(directory.record(rid), rooms[rid].view)
	if game.zone_audio == null or not game.zone_audio.cue("light_switch", game.walker.global_position):
		game.soundscape.play("places/door", -18.0)  # (the latch's click, until a switch is recorded)


func to_save() -> Dictionary:
	return directory.states.to_dict() if directory != null else {}


func load_saved(d: Dictionary) -> void:
	if directory != null:
		directory.states.from_dict(d)
	for rid in rooms:
		_apply_state(directory.record(rid), rooms[rid].view)


func release() -> void:
	rooms.clear()
	_plans.clear()


## M017: a shop near Danny closing for the night is heard pulling its shutter down (its door, the
## moment its hours end; not across a jump of the clock - a cab ride, sleep, a sit on a bench).
const SHUTTER_SHOPS := ["corner_shop", "diner", "pool_hall"]
const SHUTTER_REACH := 900.0
var _shutter_minute := -1.0
var shutters := 0


func _shutters(minute: float) -> void:
	var was := _shutter_minute
	_shutter_minute = minute
	if was < 0.0 or minute <= was or minute - was > 10.0 or game.zone_audio == null or game.player == null or game.world == null:
		return
	var me := game.player.body().global_position
	for d in game.world.ready_ids():
		for r in directory.by_district.get(d, []):
			if String(r.template) not in SHUTTER_SHOPS or (r.entrance as Vector2).distance_to(me) > SHUTTER_REACH:
				continue
			var open_was := BuildingCatalog.opens(r, was)
			if open_was != BuildingCatalog.opens(r, minute):  # M018: up in the morning as well as down at night
				if game.zone_audio.play_event("zone/commercial_shutter", r.entrance):
					shutters += 1
