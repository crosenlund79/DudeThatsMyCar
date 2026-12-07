class_name RoomLife
extends Node2D
## Streets Alive: the ordinary rooms (the M016 templates) inhabited while Danny is
## in one - drinkers at a club's bar and tables, players round a billiard table,
## customers on a lunchroom's stools and at a shop counter, lodgers in a parlour,
## hands at a workshop's benches and carrying crates. Made under the room's view
## when he walks in (people already there, as many as the hour brings), coming and
## going while he stays, freed when he leaves; nothing of it is saved. A radio
## standing in the room (or on a lunchroom's back bar, a lodging's desk, a
## workshop's bench) plays the station's programme while it is on the air, its
## words over the set; Danny's own radio is off until he turns it on with E.
## A shot in the room sends everybody out of the door. In Danny's own flat late
## at night a rat now and then, gone into the skirting when he comes near.

## Off in scene tests unless they are about it (tests/support/city_test.gd).
static var enabled := true

## By template: the zone whose hours it keeps, the most people, what they say.
const KINDS := {
	"nightclub": {"zone": "nightlife", "most": 6, "radio": false,
		"lines": ["Another round, Mac.", "Who's the fella at the door?", "This gin's bathtub, I swear.",
			"Play something we can dance to!", "Put it on my tab.", "Here's mud in your eye."]},
	"pool_hall": {"zone": "nightlife", "most": 4, "radio": false,
		"lines": ["Eight ball, corner pocket.", "You scratched.", "Rack 'em.", "Dollar says you miss.", "Chalk, somebody?"]},
	"diner": {"zone": "commercial", "most": 4, "radio": true,
		"lines": ["Coffee, and keep it coming.", "This pie's stale.", "Ham on rye, hold the mustard.", "Check, please.",
			"Two eggs, over easy."]},
	"corner_shop": {"zone": "commercial", "most": 2, "radio": false,
		"lines": ["A pound of coffee and a tin of milk.", "Put it on the book till Friday?", "That's highway robbery.",
			"Any of the Sunday paper left?"]},
	"hotel_lobby": {"zone": "nightlife", "most": 3, "radio": false,
		"lines": ["Any mail for four-twelve?", "Call me a cab, would you?", "I'll take my key.", "Is the dining room still open?"]},
	"rooming_house": {"zone": "residential", "most": 3, "radio": true,
		"lines": ["Any mail for me?", "Radiator's banging again.", "Rent's in the envelope.", "Who's been using my towel?",
			"Lights out at eleven, she says."]},
	"workshop": {"zone": "industrial", "most": 3, "radio": true,
		"lines": ["Hand me the three-quarter.", "Mind your fingers.", "That crate goes to Hartmann's.", "Foreman's coming.",
			"Lift with your legs."]},
	"storage": {"zone": "industrial", "most": 2, "radio": false,
		"lines": ["Where's this one go?", "Count 'em again.", "Mind the hand truck.", "Twelve. I make it twelve."]},
}
## Furniture people sit on (their spot is the seat), stand at (in front of it) or stand round.
const SEATS := ["interiors/stool", "interiors/chair"]
const AT := {"interiors/bar_counter": 26.0, "interiors/shop_counter": 26.0, "interiors/clerk_counter": 26.0,
	"interiors/workbench": 24.0, "interiors/crate_stack": 24.0, "interiors/desk": 28.0}
const ROUND := {"interiors/table_club": 26.0, "interiors/billiard_table": 62.0}
## Never a place this near the street door (it stays free), a person or another place.
const DOOR_FREE := 52.0
const APART := 22.0
## Coming and going, s.
const CHURN := Vector2(14.0, 32.0)
const STAY := Vector2(35.0, 95.0)
## The radio: dB at the set, how far it carries, how often a caption.
const RADIO_DB := -13.0
const RADIO_REACH := 340.0
const CAPTION_EVERY := Vector2(14.0, 26.0)
## Rooms with radio furniture that play on their own (not Danny's, not a hand-made landmark's).
## Danny's flat late at night: the chance of a rat on a visit.
const RAT_CHANCE := 0.35
const RADIO_PROGRAMME_DB := {"music": 0.0, "news": -2.0, "commercial": -2.0, "sports": -2.0, "serial": -2.0,
	"weather": -2.0, "signoff": -3.0}

var plan: InteriorPlan
var rec := {}
var game: Game
var kind := ""
var places: Array = []  # {pos, facing, seated, at (furniture kind), taken: Walker or null}
var people: Array = []  # {w: Walker, place: int, path: Array, state: "in"|"stay"|"shift"|"out"|"flee", until: float}
var radio: AudioStreamPlayer2D
var radio_node: Node2D
var radio_on := false
var radio_own := false  # Danny's own set: E turns it on and off
var caption := ""
var stats := {"came": 0, "left": 0, "fled": 0, "captions": 0, "rats": 0}
var rng := RandomNumberGenerator.new()
var _t := 0.0
var _next_churn := 0.0
var _next_line := 0.0
var _next_caption := 0.0
var _slot := -1
var _rat: Sprite2D
var _rat_hole := Vector2.ZERO
var _rat_until := 0.0
var _rat_at := INF
var _leaving := false


## Whether a room is worth a RoomLife: a lively template, a radio, or Danny's flat.
static func wanted(p: InteriorPlan, r: Dictionary) -> bool:
	if p == null:
		return false
	if p.is_home:
		return true
	if not r.is_empty():
		var t := String(r.template)  # (a staff-only room has its staff: the workplaces are all staff only)
		return KINDS.has(t) and (String(r.access) != "restricted" or t in ["workshop", "storage"])
	return false


func setup(p_plan: InteriorPlan, p_rec: Dictionary, p_game: Game) -> void:
	plan = p_plan
	rec = p_rec
	game = p_game
	name = "RoomLife"
	kind = String(rec.get("template", "")) if not plan.is_home else "home"
	rng.seed = hash(plan.id) + game.rackets.night * 7919 + int(game.clock.minute)
	if KINDS.has(kind):
		_find_places()
		var n := mini(_wanted_now(), places.size())
		for i in n:
			_come(_free_place(), true)
	_next_churn = rng.randf_range(CHURN.x, CHURN.y) * 0.5
	_next_line = rng.randf_range(4.0, 9.0)
	_setup_radio()
	var h := CrowdPlan.hour_of(game.clock.minute)
	if plan.is_home and (h >= 23 or h < 5) and rng.randf() < RAT_CHANCE:
		_rat_at = rng.randf_range(3.0, 10.0)
	if game.player != null and not game.player.fired.is_connected(_on_fired):
		game.player.fired.connect(_on_fired)


## How many the hour brings (the zone's busy-ness, 10 = full).
func _wanted_now() -> int:
	if not KINDS.has(kind):
		return 0
	var k: Dictionary = KINDS[kind]
	var b := CrowdPlan.busy({String(k.zone): 1.0}, game.clock.minute, false)
	return clampi(roundi(float(k.most) * clampf(b / 10.0, 0.0, 1.0)), 0, int(k.most))


# ------------------------------------------------------------------ places

func _find_places() -> void:
	var door := plan.door_centre(0)
	var start := plan.inside_door(0, 14.0)
	var cands: Array = []
	for f in plan.furniture:
		var fk := String(f.kind)
		var at: Vector2 = f.pos
		if fk in SEATS:
			cands.append({"pos": at, "facing": _face_from(at), "seated": true, "at": fk})
		elif AT.has(fk):
			var n := _front(f)
			var along := n.orthogonal()
			var half := 0.0
			if f.has("box"):
				half = (f.box as Vector2).x * 0.5 - 12.0
			for off in ([-half * 0.6, half * 0.6] if half > 20.0 else [0.0]):
				var p: Vector2 = at + n * float(AT[fk]) + along * float(off)
				cands.append({"pos": p, "facing": (at - p).angle(), "seated": false, "at": fk})
		elif ROUND.has(fk):
			var r := float(ROUND[fk])
			for a in [0.0, PI]:
				var dir := Vector2.from_angle(float(a) + float(f.get("rot", 0.0)))
				var p2: Vector2 = at + dir * r
				cands.append({"pos": p2, "facing": (at - p2).angle(), "seated": false, "at": fk})
	for c in cands:
		var p: Vector2 = c.pos
		if not plan.room.grow(-InteriorPlan.WALL - 6.0).has_point(p) or p.distance_to(door) < DOOR_FREE:
			continue
		if _near_person(p) or _near_spot(p) or places.any(func(o: Dictionary) -> bool: return (o.pos as Vector2).distance_to(p) < APART):
			continue
		if not c.seated and _in_solid(p):
			continue
		if RoomPaths.path(plan, start, p, 14.0, 9.0).is_empty():
			continue
		c["taken"] = null
		places.append(c)


## The side of a counter, bench or desk that faces into the room (towards the door's side).
func _front(f: Dictionary) -> Vector2:
	var n := Vector2.DOWN.rotated(float(f.get("rot", 0.0)))
	var to_door := plan.inside_door(0, 30.0) - (f.pos as Vector2)
	return n if n.dot(to_door) >= 0.0 else -n


## A seat faces the nearest table, counter or desk; else into the room.
func _face_from(p: Vector2) -> float:
	var best := INF
	var at := plan.room.get_center()
	for f in plan.furniture:
		var fk := String(f.kind)
		if AT.has(fk) or ROUND.has(fk) or fk in ["interiors/flat_table", "interiors/booth"]:
			var d := p.distance_to(f.pos)
			if d < best and d < 60.0:
				best = d
				at = f.pos
	return (at - p).angle()


func _near_person(p: Vector2) -> bool:
	for person in plan.people:
		if (person.pos as Vector2).distance_to(p) < APART:
			return true
	return false


func _near_spot(p: Vector2) -> bool:
	for s in plan.spots:
		if String(s.id).begins_with("lights/") and (s.pos as Vector2).distance_to(p) < 20.0:
			return true
	return false


func _in_solid(p: Vector2) -> bool:
	for f in plan.furniture:
		if not f.has("box"):
			continue
		var local: Vector2 = (p - (f.pos as Vector2)).rotated(-float(f.get("rot", 0.0)))
		if Rect2(-(f.box as Vector2) * 0.5, f.box).grow(8.0).has_point(local):
			return true
	return false


func _free_place() -> int:
	var free: Array = []
	for i in places.size():
		if places[i].taken == null:
			free.append(i)
	return -1 if free.is_empty() else int(free[rng.randi() % free.size()])


# ------------------------------------------------------------------ people

func _come(i: int, already := false) -> void:
	if i < 0:
		return
	var k: Dictionary = KINDS[kind]
	var zone := String(k.zone)
	var look := CrowdPlan.look_for(rng, zone, false, game.clock.minute)
	if kind in ["workshop", "storage"]:
		look = "characters/worker"
	var w := Walker.create(game.resolver, look, {"glow": false})
	w.rng.seed = rng.randi()
	w.name = "Regular%d" % stats.came
	w.collision_mask = 0  # (they walk the room's own paths; nothing to push against)
	add_child(w)
	var pl: Dictionary = places[i]
	pl.taken = w
	var p := {"w": w, "place": i, "path": [], "state": "stay", "until": _t + rng.randf_range(STAY.x, STAY.y)}
	if already:
		_settle(p)
	else:
		var start := plan.inside_door(0, 14.0)
		w.place(start, (start - plan.door_centre(0)).angle())
		p.path = RoomPaths.path(plan, start, pl.pos, 6.0, 9.0)
		p.state = "in"
	people.append(p)
	stats.came += 1


func _settle(p: Dictionary) -> void:
	var w: Walker = p.w
	var pl: Dictionary = places[p.place]
	w.seated = bool(pl.seated)
	w.place(pl.pos, float(pl.facing))
	w.move = Vector2.ZERO
	w.aim_point = (pl.pos as Vector2) + Vector2.from_angle(float(pl.facing)) * 50.0
	p.state = "stay"


func _go(p: Dictionary, state: String) -> void:
	var w: Walker = p.w
	if w.down:
		return
	w.seated = false
	if p.place >= 0:
		places[p.place].taken = null
	p.place = -1
	p.state = state
	p.path = RoomPaths.path(plan, w.global_position, plan.inside_door(0, 10.0), 8.0, 9.0)
	if p.path.is_empty():
		p.path = [plan.inside_door(0, 10.0)]
	w.model.running = state == "flee"


func _shift(p: Dictionary) -> void:
	var i := _free_place()
	if i < 0:
		return
	var w: Walker = p.w
	w.seated = false
	places[p.place].taken = null
	places[i].taken = w
	p.place = i
	p.path = RoomPaths.path(plan, w.global_position, places[i].pos, 6.0, 9.0)
	p.state = "shift" if not p.path.is_empty() else "stay"
	if p.path.is_empty():
		_settle(p)
	p.until = _t + rng.randf_range(STAY.x, STAY.y)


func _walk(p: Dictionary, dt: float) -> bool:
	var w: Walker = p.w
	var path: Array = p.path
	while not path.is_empty() and w.global_position.distance_to(path[0]) < 5.0:
		path.pop_front()
	if path.is_empty():
		w.move = Vector2.ZERO
		return true
	var dir: Vector2 = ((path[0] as Vector2) - w.global_position).normalized()
	w.move = dir
	w.aim_point = w.global_position + dir * 50.0
	return false


func _on_fired(_muzzle: Vector2, _dir: Vector2) -> void:
	if _leaving:
		return
	for p in people:
		if p.state != "flee" and not (p.w as Walker).down:
			_go(p, "flee")
			stats.fled += 1
	_next_churn = _t + 60.0  # nobody comes in for a while
	if radio_on and not radio_own:
		_radio(false)  # somebody turns it off


func _physics_process(dt: float) -> void:
	_t += dt
	var danny := game.walker.global_position if game.walker != null else Vector2.INF
	for p in people.duplicate():
		var w: Walker = p.w
		if not is_instance_valid(w):
			people.erase(p)
			continue
		if w.down:
			continue
		match String(p.state):
			"in", "shift":
				if _walk(p, dt):
					_settle(p)
			"out", "flee":
				if _walk(p, dt):
					people.erase(p)
					stats.left += 1
					w.queue_free()
			"stay":
				if _t >= float(p.until):
					if kind in ["workshop", "storage", "nightclub", "pool_hall"] and rng.randf() < 0.45:
						_shift(p)
					else:
						_go(p, "out")
	if _leaving or not KINDS.has(kind):
		_tick_home(dt, danny)
		_tick_radio(dt)
		return
	if _t >= _next_churn:
		_next_churn = _t + rng.randf_range(CHURN.x, CHURN.y)
		var staying := people.filter(func(p: Dictionary) -> bool: return p.state in ["stay", "in", "shift"]).size()
		var want := _wanted_now()
		var door_clear := danny == Vector2.INF or danny.distance_to(plan.inside_door(0, 14.0)) > 40.0
		if staying < want and door_clear:
			_come(_free_place())
		elif staying > want:
			for p in people:
				if p.state == "stay":
					_go(p, "out")
					break
	if _t >= _next_line:
		_next_line = _t + rng.randf_range(7.0, 15.0)
		var still := people.filter(func(p: Dictionary) -> bool: return p.state == "stay")
		if not still.is_empty() and game.street_lines != null:
			var lines: Array = KINDS[kind].lines
			game.street_lines.say(still[rng.randi() % still.size()].w, String(lines[rng.randi() % lines.size()]))
	_tick_radio(dt)


# ------------------------------------------------------------------ the radio

func _setup_radio() -> void:
	var at := Vector2.INF
	for f in plan.furniture:
		if String(f.kind) == "interiors/radio":
			at = f.pos
	var on_furniture := at != Vector2.INF
	if not on_furniture and KINDS.has(kind) and bool(KINDS[kind].radio):
		for f in plan.furniture:  # a set on the back bar, the desk or a bench
			if String(f.kind) in ["interiors/back_bar", "interiors/bar_counter", "interiors/desk", "interiors/workbench"]:
				at = (f.pos as Vector2) + Vector2(((f.get("box", Vector2(40, 20)) as Vector2).x * 0.5 - 10.0), 0.0).rotated(float(f.get("rot", 0.0)))
				break
	if at == Vector2.INF:
		return
	radio_node = Node2D.new()
	radio_node.name = "Radio"
	radio_node.position = at
	add_child(radio_node)
	if not on_furniture:
		var s := Sprite2D.new()
		s.texture = game.resolver.get_texture("interiors/radio")
		s.scale = AssetCatalog.scale_for(s.texture, AssetCatalog.display_size("interiors/radio") * 0.8)
		s.z_index = Layers.Z_PROP + 3
		radio_node.add_child(s)
	radio = AudioStreamPlayer2D.new()
	radio.name = "Set"
	radio.bus = "Music"
	radio.max_distance = RADIO_REACH
	radio.attenuation = 1.8
	radio.finished.connect(_next_record)
	radio_node.add_child(radio)
	radio_own = plan.is_home
	if not radio_own:
		_radio(RadioPlan.on_air(game.clock.minute) and (not KINDS.has(kind) or not people.is_empty() or kind == "rooming_house"))


func _radio(on: bool) -> void:
	radio_on = on and radio != null
	_slot = -1
	if radio == null:
		return
	if radio_on:
		_next_record()
		_next_caption = _t + 1.0
	else:
		radio.stop()


## The next recording under what is on: the programme's own if supplied, else the "radio playing" recordings.
func _next_record() -> void:
	if not radio_on or radio == null:
		return
	var kind_now := RadioPlan.programme(game.clock.minute)
	if kind_now == "":
		radio.stop()
		return
	var files := game.resolver.variant_files("radio/" + kind_now)
	if files.is_empty():
		files = game.resolver.variant_files("zone/residential_radio")
	if files.is_empty():
		radio.stream = null  # nothing recorded: the words only
		return
	var s := game.resolver.find_audio(String(files[rng.randi() % files.size()].name))
	if s == null:
		return
	radio.stream = s
	radio.volume_db = RADIO_DB + float(RADIO_PROGRAMME_DB.get(kind_now, 0.0)) + _duck()
	radio.play()


func _duck() -> float:
	var db := 0.0
	if game.soundscape != null:
		db += game.soundscape.back_db("music")
	if game.audio_layers != null:
		db += AudioLayers.gain(game.audio_layers, "music")
	return db


func _tick_radio(_dt: float) -> void:
	if radio == null:
		return
	if radio_on and not RadioPlan.on_air(game.clock.minute):
		if not radio_own:
			_radio(false)
	if not radio_on:
		return
	var kind_now := RadioPlan.programme(game.clock.minute)
	if radio.playing:
		radio.volume_db = RADIO_DB + float(RADIO_PROGRAMME_DB.get(kind_now, 0.0)) + _duck() - (12.0 if _leaving else 0.0)
	var slot := RadioPlan.slot(game.clock.minute)
	if (slot != _slot or _t >= _next_caption) and not _leaving:
		_slot = slot
		_next_caption = _t + rng.randf_range(CAPTION_EVERY.x, CAPTION_EVERY.y)
		var w := RadioPlan.weather_word(game.weather.state_name()) if game.weather != null else "clear"
		caption = RadioPlan.line(kind_now, slot / 7 + rng.randi() % 3, w) if kind_now != "" else "(static)"
		if game.street_lines != null and caption != "":
			game.street_lines.say(radio_node, "♪ " + caption if kind_now == "music" else caption)
			stats.captions += 1


## E near a radio Danny may touch (his own): on or off.
func radio_spot(at: Vector2) -> Dictionary:
	if radio == null or not radio_own or radio_node.global_position.distance_to(at) > 30.0:
		return {}
	return {"id": "radio", "pos": radio_node.global_position,
		"prompt": "Turn the radio off" if radio_on else ("Turn on the radio" if RadioPlan.on_air(game.clock.minute) else "Turn on the radio (nothing on this late)")}


func toggle_radio() -> void:
	_radio(not radio_on)
	if game.soundscape != null:
		game.soundscape.play("places/door", -20.0)  # (the switch's click)


# ------------------------------------------------------------------ Danny's flat: the odd rat

func _tick_home(dt: float, danny: Vector2) -> void:
	if not plan.is_home:
		return
	if _rat == null and _t >= _rat_at and stats.rats == 0:
		_make_rat()
	if _rat == null:
		return
	if danny != Vector2.INF and danny.distance_to(_rat.global_position) < 90.0 or _t > _rat_until:
		var to := _rat_hole - _rat.global_position
		if to.length() < 4.0:
			_rat.queue_free()
			_rat = null
			return
		_rat.global_position += to.normalized() * minf(150.0 * dt, to.length())
		_rat.rotation = to.angle()
		_rat.frame = int(_t * 14.0) % 2
	else:
		_rat.frame = 0


func _make_rat() -> void:
	var r := plan.room.grow(-InteriorPlan.WALL - 4.0)
	_rat_hole = Vector2(r.end.x, r.position.y + r.size.y * 0.55)
	for f in plan.furniture:
		if String(f.kind) == "interiors/stove":
			_rat_hole = (f.pos as Vector2) + Vector2(0, 16)
	_rat = Sprite2D.new()
	_rat.name = "Rat"
	_rat.texture = game.resolver.get_texture("critters/rat")
	_rat.hframes = 2
	_rat.scale = AssetCatalog.scale_for(_rat.texture, AssetCatalog.display_size("critters/rat") * Vector2(2, 1))
	_rat.z_index = Layers.Z_PROP + 1
	_rat.global_position = _rat_hole + Vector2(-60.0, rng.randf_range(-20.0, 20.0))
	_rat.rotation = rng.randf() * TAU
	add_child(_rat)
	_rat_until = _t + rng.randf_range(12.0, 22.0)
	stats.rats += 1
	if game.soundscape != null:
		game.soundscape.play_at("street/squeak", _rat.global_position, -14.0)


# ------------------------------------------------------------------ leaving

## Danny walked out: the people stay with the room's fading view, the radio fades, then all of it goes.
func leave() -> void:
	if _leaving:
		return
	_leaving = true
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_callback(queue_free)

