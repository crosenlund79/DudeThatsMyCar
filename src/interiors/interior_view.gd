class_name InteriorView
extends Node2D
## Draws one InteriorPlan as a cut-away: while the player is inside, the host
## building (walls, roof, rooftop signs) fades out and the room shows from
## above: the floor, the closed rest of the house in shadow, walls with a soft
## shadow at their foot, furniture, swinging doors, the people who work there
## and warm lamps (lit only while you are inside). Outside, the building looks
## as it always did and the room is hidden. Presentation only.

## Seconds for the roof to fade out (and back in).
const FADE_TIME := 0.3
## Doors swing open when someone is this close (px).
const DOOR_REACH := 40.0
const CUT_COLOR := Color(0.085, 0.07, 0.065)
const WALL_COLOR := Color(0.17, 0.13, 0.11)
const WALL_EDGE := Color(0.42, 0.33, 0.26)

var plan: InteriorPlan
var host: BuildingView
## 0 = outside (building drawn), 1 = inside (cut-away shown).
var alpha := 0.0
var inside := false
var lights: Array[PointLight2D] = []
var people := {}  # id -> Walker
## M006: someone in the room was struck down (id). A named person (one of the
## ward's own: Augie, Rourke, the Bird, the shopkeepers) is not killed: they
## go down badly hurt, are carried off to the Doc's a few seconds later and
## are out for the rest of the night (`out`). Anybody else stays where they fell.
signal person_down(id: String, named: bool)
const CARRIED_OFF_AFTER := 4.0
var out := {}
## Whoever may push the doors open (the player's body, set by the game).
var visitors: Array[Node2D] = []
## M012: the other rooms in the same building (the depot's office and shed):
## the building's roof stays off while any of them is open.
var siblings: Array = []
var _doors: Array = []  # {node: Sprite2D, hinge_open: float, at: Vector2}
var _energy: Array[float] = []


## Furniture a person standing on is sitting on (the character art's seated pose).
const SEATS: Array[String] = ["chair", "armchair", "barber_chair", "bench", "booth", "couch", "pew", "stool"]

func setup(p_plan: InteriorPlan, p_host: BuildingView, resolver: AssetResolver) -> void:
	plan = p_plan
	host = p_host
	name = "Interior_" + plan.id
	var floor_tex := resolver.get_texture(plan.floor)
	var base := DrawLayer.new(_draw_base, Layers.Z_DECAL)
	add_child(base)
	_floor(floor_tex)
	add_child(DrawLayer.new(_draw_wall_shadows, Layers.Z_DECAL + 2, false, 0))
	for f in plan.furniture:
		var s := _sprite(resolver, f.kind, f.pos, f.get("rot", 0.0), Layers.Z_PROP + int(f.get("z", 0)))
		s.name = String(f.kind).get_file()
		FigureDepth.add_object(s, f.kind)  # in front of the people behind it
	add_child(DrawLayer.new(_draw_walls, Layers.Z_PROP + 4))
	var door_tex := resolver.get_texture("interiors/door")
	for i in plan.doors.size():
		_add_door(door_tex, plan.door_centre(i), plan.doors[i].side, plan.doors[i].width)
	for p in plan.partitions:
		if not is_nan(float(p.get("door_at", NAN))):
			var a: Vector2 = p.a
			var b: Vector2 = p.b
			var horizontal := absf(a.y - b.y) < 0.01
			var at: float = p.door_at
			var centre := Vector2(at, a.y) if horizontal else Vector2(a.x, at)
			_add_door(door_tex, centre, Vector2.DOWN if horizontal else Vector2.RIGHT, p.get("door_width", 28.0))
		if not is_nan(float(p.get("shut_at", NAN))):  # M020R: a door in the wall that stays shut (a locked room)
			var a2: Vector2 = p.a
			var b2: Vector2 = p.b
			var hz := absf(a2.y - b2.y) < 0.01
			var c2 := Vector2(float(p.shut_at), a2.y) if hz else Vector2(a2.x, float(p.shut_at))
			_add_door(door_tex, c2, Vector2.DOWN if hz else Vector2.RIGHT, p.get("door_width", 26.0), false)
	for l in plan.lamps:
		var light := PointLight2D.new()
		light.texture = LightTextures.radial()
		light.texture_scale = float(l.radius) * 2.0 / 256.0
		light.color = l.color
		light.energy = 0.0
		light.position = l.pos
		light.range_item_cull_mask = Layers.LIGHT_STREET
		add_child(light)
		light.add_to_group(&"m019_noir_lights")  # M019: a room's lamps bring its colour back
		lights.append(light)
		_energy.append(float(l.energy))
		var halo := _sprite(resolver, "fx/glow", l.pos, 0.0, Layers.Z_RAISED_GLOW)
		halo.material = DrawLayer.glow_material()
		halo.scale = AssetCatalog.scale_for(halo.texture, Vector2(70, 70))
		halo.modulate = Color(l.color, 0.35)
	for p in plan.people:
		var w := Walker.create(resolver, p.look, {"glow": false})
		w.name = String(p.id).capitalize().replace(" ", "")
		w.person = String(p.id)  # the character art: a named person's own appearance
		w.rng.seed = hash(plan.id + String(p.id))
		for f in plan.furniture:  # someone standing on a chair's spot is sitting on it
			if String(f.kind).get_file() in SEATS and (f.pos as Vector2).distance_to(p.pos) < 10.0:
				w.seated = true
		add_child(w)
		w.place(p.pos, p.facing)
		w.aim_point = p.pos + Vector2.from_angle(p.facing) * 50.0
		var named := String(p.get("name", "")) != ""
		w.struck_down.connect(_on_struck_down.bind(String(p.id), named))
		people[p.id] = w
	visible = false
	_apply()


func _on_struck_down(id: String, named: bool) -> void:
	if named:
		out[id] = true
		var w: Walker = people[id]
		get_tree().create_timer(CARRIED_OFF_AFTER, false).timeout.connect(func() -> void:
			if out.has(id) and is_instance_valid(w):
				w.visible = false)
	person_down.emit(id, named)


## Whether someone is there to talk to (not down, not carried off, M012: not away).
func person_ok(id: String) -> bool:
	var w: Walker = people.get(id)
	return w != null and not w.down and not out.has(id) and not away.has(id)


## M012: the house lights (1 = as set; lower after the last song, back up for a new night).
var light_scale := 1.0


func dim(scale: float) -> void:
	light_scale = scale
	_apply()


## M013: the lamps a little alive (each its own multiplier, about 1) while
## the room is open; the house lights and the fade as ever.
func flicker(mults: Array) -> void:
	for i in mini(lights.size(), mults.size()):
		lights[i].energy = _energy[i] * alpha * light_scale * float(mults[i])


## M012: someone not in tonight at this hour (gone home, out for coffee):
## hidden and not to be talked to; back in their place when they return.
var away := {}


func set_away(id: String, on: bool) -> void:
	var w: Walker = people.get(id)
	if w == null or away.has(id) == on:
		return
	if on:
		away[id] = true
		w.visible = false
		w.set_physics_process(false)
		# M013: not there means not in the way either (M012 left the body solid where it stood)
		w.set_meta("away_layers", [w.collision_layer, w.collision_mask])
		w.collision_layer = 0
		w.collision_mask = 0
	else:
		away.erase(id)
		if w.has_meta("away_layers"):
			var l: Array = w.get_meta("away_layers")
			w.collision_layer = int(l[0])
			w.collision_mask = int(l[1])
			w.remove_meta("away_layers")
		if not out.has(id) and not w.down:
			w.visible = true
			w.set_physics_process(true)
			for p in plan.people:
				if p.id == id:
					w.place(p.pos, p.facing)


## A new night: everybody back in their place, unhurt - except the named
## people still `still_out` (id list), who stay away.
func reset_people(still_out: Array = []) -> void:
	out.clear()
	for p in plan.people:
		var w: Walker = people.get(p.id)
		if w == null:
			continue
		w.revive()
		w.visible = true
		w.place(p.pos, p.facing)
		w.aim_point = (p.pos as Vector2) + Vector2.from_angle(p.facing) * 50.0
		if p.id in still_out:
			out[p.id] = true
			w.visible = false
			w.lie_down()


## Turns a person to face a point (talking to the player).
func face(person_id: String, at: Vector2) -> void:
	var w: Walker = people.get(person_id)
	if w != null:
		w.aim_point = at


## Turns everyone back to their own place.
func face_home() -> void:
	for p in plan.people:
		var w: Walker = people.get(p.id)
		if w != null:
			w.aim_point = (p.pos as Vector2) + Vector2.from_angle(p.facing) * 50.0


func set_inside(on: bool, instant: bool = false) -> void:
	inside = on
	if instant:
		alpha = 1.0 if on else 0.0
		_apply()


func _process(delta: float) -> void:
	var target := 1.0 if inside and not off_floor else 0.0
	if alpha != target:
		alpha = move_toward(alpha, target, delta / FADE_TIME)
		_apply()
	if visible:
		_swing_doors(delta)


## M020R: a storey Danny is not on (the Bohemia's ground floor while he is
## upstairs, and the other way round): not drawn, its people not in the way.
var off_floor := false


func set_off_floor(on: bool) -> void:
	if off_floor == on:
		return
	off_floor = on
	for w in people.values():
		for c in (w as Node).get_children():
			if c is CollisionShape2D:
				(c as CollisionShape2D).set_deferred("disabled", on)
	if on:
		alpha = 0.0
	_apply()


func _apply() -> void:
	if off_floor:
		alpha = 0.0
	visible = alpha > 0.0
	for w in people.values():
		(w as Walker).active = visible  # nobody to see them move while you are outside
	modulate = Color(1, 1, 1, alpha)
	if host != null:
		var open := alpha
		for sv in siblings:  # M012: another room in the same building may have it open
			if is_instance_valid(sv):
				open = maxf(open, (sv as InteriorView).alpha)
		host.modulate = Color(1, 1, 1, 1.0 - open)
		host.visible = open < 1.0
	for i in lights.size():
		lights[i].energy = _energy[i] * alpha * light_scale
		lights[i].enabled = alpha > 0.0


func _add_door(tex: Texture2D, centre: Vector2, side: Vector2, width: float, swings := true) -> void:
	# the leaf hangs on the hinge at one end of the gap and swings inwards
	var along := side.orthogonal()
	var hinge := centre - along * width * 0.5
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	var size := Vector2(width, 5.0)
	s.scale = size / Vector2(tex.get_size())
	s.offset = Vector2(0, -tex.get_height() * 0.5)
	s.position = hinge
	s.rotation = along.angle()
	s.z_index = Layers.Z_PROP + 5
	s.light_mask = Layers.LIGHT_STREET
	add_child(s)
	if not swings:
		return
	# open, the leaf stands into the room
	var open := (-side).angle()
	_doors.append({"node": s, "closed": along.angle(), "open": open, "at": centre, "t": 0.0})


func _swing_doors(delta: float) -> void:
	for d in _doors:
		var near := false
		for v in visitors:
			if is_instance_valid(v) and v.visible and v.global_position.distance_to(d.at) <= DOOR_REACH:
				near = true
		for w in people.values():
			if (w as Walker).global_position.distance_to(d.at) <= DOOR_REACH * 0.6:
				near = true
		d.t = move_toward(d.t, 1.0 if near else 0.0, delta * 4.0)
		var e: float = d.t * d.t * (3.0 - 2.0 * d.t)
		(d.node as Sprite2D).rotation = lerp_angle(d.closed, d.open, e)


func _sprite(resolver: AssetResolver, logical: String, pos: Vector2, rot: float, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = resolver.get_texture(logical)
	s.scale = AssetCatalog.scale_for(s.texture, AssetCatalog.display_size(logical))
	s.position = pos
	s.rotation = rot
	s.z_index = z
	s.light_mask = Layers.LIGHT_STREET
	add_child(s)
	return s


## The floor, cut into squares so no piece takes more than a handful of lights.
func _floor(t: Texture2D) -> void:
	var inner := plan.room.grow(-InteriorPlan.WALL * 0.5)
	var uv_scale := AssetCatalog.uv_per_world_pixel(t, AssetCatalog.SPECS[plan.floor].tile_world_size)
	var chunk := 192.0
	var x := inner.position.x
	while x < inner.end.x - 0.01:
		var y := inner.position.y
		while y < inner.end.y - 0.01:
			var part := Rect2(x, y, minf(chunk, inner.end.x - x), minf(chunk, inner.end.y - y))
			var poly := Polygon2D.new()
			poly.polygon = City.rect_points(part)
			poly.texture = t
			poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			var uvs := PackedVector2Array()
			for v in poly.polygon:
				uvs.append(v * uv_scale)
			poly.uv = uvs
			poly.z_index = Layers.Z_DECAL + 1
			poly.light_mask = Layers.LIGHT_STREET
			add_child(poly)
			y += chunk
		x += chunk


## The closed rest of the house keeps its roof (drawn flat; you stand right
## under it), with a dark edge where the cut runs.
func _draw_base(ci: CanvasItem) -> void:
	var r := plan.building_rect
	if host == null or host.roof_tex == null:
		ci.draw_rect(r, CUT_COLOR)
		return
	r = host.rect  # M012: the whole building (a room may have only part of it: the depot's two)
	var pts := City.rect_points(r)
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(p / 256.0)
	var tint := host.roof_tint * Color(0.62, 0.62, 0.7)
	ci.draw_polygon(pts, PackedColorArray([tint]), uvs, host.roof_tex)
	ci.draw_rect(r.grow(-2.0), CUT_COLOR, false, 4.0)


## A soft shadow along the foot of every wall, so the walls read as standing up.
func _draw_wall_shadows(ci: CanvasItem) -> void:
	var dark := Color(0.0, 0.0, 0.0, 0.55)
	var clear := Color(0.0, 0.0, 0.0, 0.0)
	var w := 16.0
	for box in plan.wall_boxes():
		var c := City.rect_points(box)
		var o := City.rect_points(box.grow(w))
		for i in 4:
			var j := (i + 1) % 4
			ci.draw_polygon(PackedVector2Array([c[i], c[j], o[j], o[i]]), PackedColorArray([dark, dark, clear, clear]))


## Walls from above: dark tops with a lit edge.
func _draw_walls(ci: CanvasItem) -> void:
	for box in plan.wall_boxes():
		ci.draw_rect(box, WALL_COLOR)
		ci.draw_rect(box.grow(-1.0), WALL_EDGE, false, 1.0)
