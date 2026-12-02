class_name Fleet
extends RefCounted
## M014 (from main): every parked car in the city and what is known about it -
## its layout entry and lasting name (M013: "<district>/<n>"), whose it is and
## which Danny has taken tonight (M006 CarThefts), whether it is put away with
## an unloaded district (M008), what is in its boot (M009) - and the cars in the
## save (M013). The cars are children of the game's root, as they always were;
## the fleet keeps the lists and the rules. M015: the cars stay where they
## were left through the night and the day - nothing parks them again - and a
## car Danny took stays taken (one theft per car, ever).

## M015: Danny took a car not his (`index` in `cars`; `witnessed`: a copper saw it).
signal car_taken(index: int, witnessed: bool)
## M015: one of the cars struck a person while driven (RunOvers sees to it).
signal person_struck(car: Car, person: Walker, impact: float)

const CAR_SCENE := preload("res://src/driving/car.tscn")
const VEHICLES := {
	"sedan": preload("res://src/driving/vehicles/sedan.tres"),
	"coupe": preload("res://src/driving/vehicles/coupe.tres"),
	"police": preload("res://src/driving/vehicles/police.tres"),
	"dump_truck": preload("res://src/driving/vehicles/dump_truck.tres"),  # M009
	"school_bus": preload("res://src/driving/vehicles/school_bus.tres"),
	"lefty": preload("res://src/driving/vehicles/lefty.tres"),  # M015: Lefty Moran's own speedster
	"taxi": preload("res://src/driving/vehicles/taxi.tres"),  # M015: a city cab
	"bakery_van": preload("res://src/driving/vehicles/bakery_van.tres"),  # M015: a panel van (Kowalski's, or plain)
}
## M009: a car within this much of Novak's door counts as "out front" for Dutch's crate.
const CRATE_DROP_REACH := 280.0

var game: Game
## Every parked car (the ward's first, then each district's as it is first
## built: the list only ever grows; a car in a freed district is put away, not
## freed, so nothing is ever duplicated). Shared with the player and the street life.
var cars: Array[Car] = []
## M008: the layout entry of every car in `cars`.
var specs: Array = []
## M013: each car's lasting name, "<district>/<n>" (the district whose layout
## parks it and its place in that list) - the same in every session, whichever
## district happened to be built first. Parallel to `cars`.
var ids: Array[String] = []
## M006: whose car is whose and which Danny has taken tonight.
var thefts: CarThefts
## Cars stolen tonight, and how many of those the police saw (for tests and notices).
var theft_incidents := 0
var thefts_witnessed := 0
## M013: a car being put back as it was saved (no door slam, no theft).
var restoring := false
## The districts whose parked cars have been made.
var _made := {}
## M018: the districts that already have their one other layered sedan.
var _layered_in := {}
## M018: the layered cars' damage from the save (lasting name -> zone damage), laid on as each car is made.
var _wrecks_saved := {}
## M020R: the cars taken out of the street's traffic (lasting name -> {type, paint, owner}):
## kept like any parked car from then on, and in the save, so they are never made twice.
var adopted := {}
## M020R: the next car Danny gets into was pulled from under its driver (the victim shouts).
var carjacked := false
## M020R: how far a shout for the police carries at night, and a squad car's absence.
const VICTIM_HEARD := 700.0
const SQUAD_MISSED := 1300.0


func _init(p_game: Game) -> void:
	game = p_game


## The owners' book, and the first district's parked cars (the ward's, at
## start-up) - made like any other district's.
func park(layout: DistrictLayout) -> void:
	thefts = CarThefts.new()
	district_cars(layout)


## A district's parked cars join `cars` the first time it is built (later
## they are only put away and brought back).
func district_cars(l: DistrictLayout) -> void:
	if _made.has(l.id):
		return
	_made[l.id] = true
	for j in l.cars.size():
		make_car(l.cars[j], "%s/%d" % [l.id, j])


## A parked car from a layout entry (M008: any district's), added to `cars`,
## its owner to `thefts` (once that exists). `id`: its lasting name (M013).
func make_car(spec: Dictionary, id: String = "") -> Car:
	var vehicle: VehicleType = VEHICLES[spec.type]
	var c: Car = CAR_SCENE.instantiate()
	c.position = spec.pos
	c.rotation = spec.rot
	c.z_index = Layers.Z_ACTOR
	game.root.add_child(c)
	var paint: String = vehicle.paints[int(spec.paint) % vehicle.paints.size()]
	c.setup(vehicle, game.resolver.get_texture(paint), paint)
	c.strikes_people = true  # M015: a car Danny drives knocks people down
	c.struck_person.connect(func(person: Walker, impact: float) -> void: person_struck.emit(c, person, impact))
	var lights := VehicleLights.new()
	lights.setup(c, game.resolver.get_texture("fx/glow"))
	CarWheels.new().setup(c, game.resolver.get_texture(CarWheels.LOGICAL))
	var layered := layered_paint(spec, id)
	if layered >= 0:
		# consolidation: Danny's own sedan is the layered, destructible 1932 sedan;
		# M018: so is the first other sedan of each district, in another paint
		var wreck := CarWreckage.new()
		wreck.setup(c, game.root, layered)
		wreck.failed.connect(func() -> void:
			if game.player != null and game.player.car == c:
				game.hud.show_notice("Totalled. The engine's dead."))
		if _wrecks_saved.has(id):
			wreck.restore(_wrecks_saved[id])
	if game.root.process_mode == Node.PROCESS_MODE_ALWAYS:
		c.process_mode = Node.PROCESS_MODE_PAUSABLE
	cars.append(c)
	specs.append(spec)
	ids.append(id)
	if thefts != null:
		thefts.add(String(spec.get("owner", "")))
	return c


## M018: the paint of a layered car (CarWreckage.LayeredSedan.PAINTS), or -1 for a flat one:
## Danny's own sedan in its maroon, and the first other sedan each district parks.
func layered_paint(spec: Dictionary, id: String) -> int:
	if String(spec.get("type", "")) != "sedan" or spec.get("adopted", false):  # M020R: a car from the traffic stays as it was
		return -1
	if String(spec.get("owner", "")) == CarThefts.DANNY:
		return 0
	var district := id.get_slice("/", 0) if id != "" else ""
	if district == "" or _layered_in.has(district):
		return -1
	_layered_in[district] = true
	return 1 + _layered_in.size() % (CarWreckage.LayeredSedan.PAINTS.size() - 1)


## M018: every layered car's damage, by lasting name.
func wrecks() -> Dictionary:
	var out := {}
	for i in cars.size():
		var w := cars[i].get_node_or_null("Wreckage") as CarWreckage
		if w != null and ids[i] != "":
			var d := w.to_save()
			if not d.is_empty():
				out[ids[i]] = d
	return out


## M018: the saved damage, whatever night the save is from (a wreck stays a wreck):
## laid on the cars made already, and on the others when they are made.
func restore_wrecks(saved: Dictionary) -> void:
	_wrecks_saved = saved.get("wrecks", {}) if saved.get("wrecks", {}) is Dictionary else {}
	for id in _wrecks_saved:
		var i := ids.find(String(id))
		if i >= 0:
			var w := cars[i].get_node_or_null("Wreckage") as CarWreckage
			if w != null and _wrecks_saved[id] is Dictionary:
				w.restore(_wrecks_saved[id])


## M020R: car `c` of the street's traffic (or a delivery van) of district `district`, its
## lasting key `key` ("t<n>"/"s<n>"), becomes a car like any other parked car: out of the
## street's node (so it is not freed with the district), its engine hum left with the
## traffic, its lamps off, owned by `owner` - stealable, saved, never made twice.
func adopt(c: Car, district: String, key: String, owner_name := "citizen") -> void:
	var id := "%s/%s" % [district, key]
	if c.get_parent() != game.root:
		c.reparent(game.root)
	var hum := c.get_node_or_null("EngineSound")
	if hum != null:
		hum.queue_free()
	c.name = "Taken_" + id.replace("/", "_")
	c.driven = false
	c.active = true
	c.clear_command()
	c.strikes_people = true
	c.struck_person.connect(func(person: Walker, impact: float) -> void: person_struck.emit(c, person, impact))
	var lights := c.get_node_or_null("Lights") as VehicleLights
	if lights == null:  # a delivery van stood at the kerb with no lamps lit: it has some now
		lights = VehicleLights.new()
		lights.setup(c, game.resolver.get_texture("fx/glow"))
	lights.set_on(false)
	if c.get_node_or_null("Wheels") == null:  # (the vans' front tyres were painted as scenery)
		CarWheels.new().setup(c, game.resolver.get_texture(CarWheels.LOGICAL))
	if game.root.process_mode == Node.PROCESS_MODE_ALWAYS:
		c.process_mode = Node.PROCESS_MODE_PAUSABLE
	var paint := c.vehicle.paints.find(c.paint)
	var spec := {"type": c.vehicle.id, "paint": maxi(paint, 0), "pos": c.global_position, "rot": c.global_rotation,
		"owner": owner_name, "adopted": true}
	adopted[id] = {"type": spec.type, "paint": spec.paint, "owner": owner_name}
	cars.append(c)
	specs.append(spec)
	ids.append(id)
	thefts.add(owner_name)


## M020R: the keys taken out of district `district`'s traffic ("t<n>"/"s<n>" -> true).
func retired_for(district: String) -> Dictionary:
	var out := {}
	for id in adopted:
		if String(id).get_slice("/", 0) == district:
			out[String(id).get_slice("/", 1)] = true
	return out


## A car in a district that is not loaded is put away (hidden, out of the
## physics, not moving) - and brought back as it was.
func put_away(c: Car, away: bool) -> void:
	if away == c.has_meta("away"):
		return
	if away:
		c.set_meta("away", [c.collision_layer, c.collision_mask])
		c.collision_layer = 0
		c.collision_mask = 0
		c.visible = false
		c.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		var layers: Array = c.get_meta("away")
		c.collision_layer = layers[0]
		c.collision_mask = layers[1]
		c.visible = true
		c.process_mode = Node.PROCESS_MODE_PAUSABLE
		c.remove_meta("away")


## A district is built: its cars come back out.
func district_ready(l: DistrictLayout) -> void:
	for c in cars:
		if c.has_meta("away") and l.bounds.has_point(c.global_position):
			put_away(c, false)


## A district is about to be freed: the cars standing in it are put away (not
## the one Danny drives).
func district_unloading(bounds: Rect2) -> void:
	for c in cars:
		if c != game.player.car and bounds.has_point(c.global_position):
			put_away(c, true)


## Danny's own car (null if there is none).
func my_car() -> Car:
	for i in cars.size():
		if thefts.is_dannys(i):
			return cars[i]
	return null


## Danny got in: a taken car is a theft (once a car a night), seen or not.
func entered(c: Car) -> void:
	if not restoring:
		game.soundscape.play("vehicles/door", -3.0)
	var i := cars.find(c)
	if thefts.get_in(i):
		theft_incidents += 1
		var seen := game.police.officers().any(func(o: PoliceOfficer) -> bool:
			return o.witness_theft(c.global_position) and not game.police.looks_away(o))  # M019: a squared copper saw nothing
		if not seen:
			seen = _citizens_saw(c)  # M018: by day the street is full of eyes
		var squad := c.vehicle.id == "police"
		if not seen and (carjacked or squad):  # M020R: the victim shouts for a copper; a squad car is missed at once
			seen = _shout_for_police(c.global_position, SQUAD_MISSED if squad else VICTIM_HEARD)
		if seen:
			thefts_witnessed += 1
			game.hud.show_notice("A police car! Every copper in the district will be after it." if squad
				else "The beat cop saw you take it!")
		elif carjacked:
			game.hud.show_notice("No copper in earshot. The owner will be telling it all over town.")
		else:
			game.hud.show_notice("Not your car. Nobody saw you take it.")
		car_taken.emit(i, seen)
		if squad and seen and game.underworld_life != null:
			game.underworld_life.heat(1.5)  # M020R: stealing from the police is worse than stealing from anyone
	carjacked = false
	game.camera.target = c
	(c.get_node("Lights") as VehicleLights).set_on(true)
	game.vehicle_audio.attach(c)


## M018: a theft in daylight with somebody on the pavement close by: they
## shout, and the nearest copper within earshot comes after the car.
const SHOUT_NEAR := 280.0
const SHOUT_HEARD := 1300.0


func _citizens_saw(c: Car) -> bool:
	if DayLight.daylight < 0.4 or game.districts == null:
		return false
	var at := c.global_position
	var who: Pedestrian = null
	for s in game.districts.streets():
		for p in s.everyone():
			if p.active and p.visible and not p.body.down and p.body.global_position.distance_to(at) < SHOUT_NEAR:
				who = p
				break
		if who != null:
			break
	if who == null:
		return false
	var r := VoiceCast.reaction("theft", VoiceCast.gender_of_look(who.look), randf())
	if game.street_lines != null:
		game.street_lines.say(who.body, String(r[0]))
	if game.town_voices != null:
		game.town_voices.speak(who.body, VoiceCast.town_name(r[0]), TownVoices.URGENT)
	for o in game.police.officers():
		if not o.is_down() and o.body.global_position.distance_to(at) < SHOUT_HEARD and not game.police.looks_away(o):
			o.brain.witness_theft(at)
	return true


## M020R: a shout (or the squad car's absence) reaches the coppers on their feet within
## `reach` of `at` (a squared one hears nothing). Returns whether any did.
func _shout_for_police(at: Vector2, reach: float) -> bool:
	var heard := false
	for o in game.police.officers():
		if not o.is_down() and o.body.global_position.distance_to(at) < reach and not game.police.looks_away(o):
			o.brain.witness_theft(at)
			heard = true
	return heard


func exited(c: Car) -> void:
	game.soundscape.play("vehicles/door", -3.0)
	game.camera.target = game.walker
	(c.get_node("Lights") as VehicleLights).set_on(false)
	game.vehicle_audio.attach(null)


## What E would do at car `c` (the prompt).
func prompt_for(c: Car) -> String:
	var i := cars.find(c)
	return "E   Get in your %s" % c.vehicle.params.display_name if thefts.is_dannys(i) \
		else "E   Take the %s (%s)" % [c.vehicle.params.display_name, "taken" if thefts.is_stolen(i) else "not yours"]


## A new night: nothing in a boot (M009: whatever was in one was fetched in
## the night). M015: the cars are where they were left, and a car Danny took
## stays taken (M006-M014 parked every car again and cleared the thefts).
func new_night() -> void:
	for c in cars:
		set_cargo(c, false)


## (after the night's other resets, as M013 had it) M015: every car stays where
## it stands - only at rest, and put away where its district is not built.
func back_to_places() -> void:
	for c in cars:
		c.driven = false
		c.place(Transform2D(c.global_rotation, c.global_position))  # at rest where it stands
		put_away(c, not game.world.is_ready(game.world.district_at(c.global_position)))


# ------------------------------------------------------------------ cargo (M009)

## A car's boot with Dutch's crate in it (a crate strapped on the luggage rack, seen from above).
func set_cargo(c: Car, on: bool) -> void:
	var s := c.get_node_or_null("Cargo") as Sprite2D
	if not on:
		if c.has_meta("cargo"):
			c.remove_meta("cargo")
		if s != null:
			s.queue_free()
		return
	c.set_meta("cargo", "crate")
	if s == null:
		s = Sprite2D.new()
		s.name = "Cargo"
		s.texture = game.resolver.get_texture("props/crate")
		s.scale = AssetCatalog.scale_for(s.texture, Vector2(17, 17))
		s.position = Vector2(-c.vehicle.size.x * 0.5 - 4.0, 0.0)
		c.add_child(s)


## A car with Dutch's crate in it, parked near `at` (null if none).
func crate_car_at(at: Vector2) -> Car:
	for c in cars:
		if c.has_meta("cargo") and not c.has_meta("away") and c.global_position.distance_to(at) < CRATE_DROP_REACH:
			return c
	return null


## The car nearest `at` within reach a crate could go into (not the squad car, not one put away).
func loadable_car_near(at: Vector2, reach: float) -> Car:
	var best: Car = null
	for c in cars:
		if c.has_meta("away") or c.vehicle.id == "police":
			continue
		if c.global_position.distance_to(at) < reach \
				and (best == null or c.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = c
	return best


## Whether any car carries a crate.
func any_cargo() -> bool:
	return cars.any(func(c: Car) -> bool: return c.has_meta("cargo"))


# ------------------------------------------------------------------ the save (M013)

## M013: whether a car could be put down at `p`: inside a district, on open
## ground (not in a building or the river) with room for its body.
func can_stand(c: Car, p: Vector2) -> bool:
	var d := game.world.district_at(p)
	if d == "":
		return false
	var l: DistrictLayout = game.world.layouts[d]
	return l.is_open_ground(p, minf(c.vehicle.size.y * 0.5, 12.0))


## M013: tonight's cars for the save: those moved from their parking places
## (where and which way), what is in a boot, which Danny took and which one he
## is sitting in - each by its lasting name.
func to_save() -> Dictionary:
	var moved := {}
	var taken := []
	for i in cars.size():
		if ids[i] == "":
			continue  # a car a test made by hand
		var c := cars[i]
		var spec: Dictionary = specs[i]
		var m := {}
		if spec.get("adopted", false) or c.global_position.distance_to(spec.pos) > 0.5 \
				or absf(angle_difference(c.global_rotation, float(spec.rot))) > 0.002:  # M020R: a car from the traffic, always where it stands
			m = {"x": c.global_position.x, "y": c.global_position.y, "rot": c.global_rotation}
		if c.has_meta("cargo"):
			m["cargo"] = String(c.get_meta("cargo"))
		if not m.is_empty():
			moved[ids[i]] = m
		if thefts.is_stolen(i):
			taken.append(ids[i])
	var driving := ""
	var player := game.player
	if player != null and player.car != null and cars.has(player.car):
		driving = ids[cars.find(player.car)]
	var out := {"night": game.rackets.night, "moved": moved, "taken": taken, "driving": driving}
	if not adopted.is_empty():
		out["adopted"] = adopted.duplicate(true)  # M020R: the cars taken out of the traffic
	var w := wrecks()
	if not w.is_empty():
		out["wrecks"] = w  # M018: only when a layered car is damaged (a save without is as before)
	return out


## M013: where the cars stood tonight, as the save has it: a car moved from its
## parking place stands where it was left (in any district - a district not
## built yet keeps it put away until it is), a car Danny took tonight is still
## taken, a crate is still in its boot. Returns the car he was sitting in (or
## null). A saved place a car could not stand on (inside a building or the
## river, or outside the city) leaves it at its own parking place instead.
## `saved`: the save's "cars" ({} when it has none or it is from another night).
func restore(saved: Dictionary, ward_id: String) -> Car:
	var world := game.world
	var moved: Dictionary = saved.get("moved", {})
	var from_traffic: Dictionary = saved.get("adopted", {}) if saved.get("adopted", {}) is Dictionary else {}
	for id in from_traffic:  # M020R: a car taken out of the traffic is a parked car of its own
		var a: Variant = from_traffic[id]
		var m0: Variant = moved.get(id, {})
		if ids.has(String(id)) or not (a is Dictionary) or not VEHICLES.has(String(a.get("type", ""))) \
				or not (m0 is Dictionary) or not (m0 as Dictionary).has("x"):
			continue
		var spec := {"type": String(a.type), "paint": int(a.get("paint", 0)), "owner": String(a.get("owner", "citizen")),
			"pos": Vector2(float(m0.x), float(m0.y)), "rot": float(m0.get("rot", 0.0)), "adopted": true}
		make_car(spec, String(id))
		adopted[String(id)] = {"type": spec.type, "paint": spec.paint, "owner": spec.owner}
	if game.districts != null:
		for s in game.districts.streets():
			s.drop_slots(retired_for(s.layout.id))
	var named := {}
	for id in moved.keys() + (saved.get("taken", []) as Array) + [String(saved.get("driving", ""))]:
		named[String(id).get_slice("/", 0)] = true
	for d in named:  # a neighbouring district's cars are made the first time they are needed
		if d != ward_id and world.layouts.has(d):
			district_cars(world.layouts[d])
	for id in moved:
		var i := ids.find(String(id))
		if i < 0:
			continue
		var m: Dictionary = moved[id]
		if m.has("x"):
			var p := Vector2(float(m.x), float(m.y))
			if can_stand(cars[i], p):
				cars[i].place(Transform2D(float(m.get("rot", 0.0)), p))
		if String(m.get("cargo", "")) != "":
			set_cargo(cars[i], true)
	for id in saved.get("taken", []):
		thefts.mark_taken(ids.find(String(id)))
	for c in cars:
		put_away(c, not world.is_ready(world.district_at(c.global_position)))
	var seat := ids.find(String(saved.get("driving", "")))
	return cars[seat] if seat >= 0 else null
