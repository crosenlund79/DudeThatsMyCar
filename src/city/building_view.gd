class_name BuildingView
extends Node2D
## Draws one building for the true top-down camera (see Perspective): the
## walls facing the camera, one band per storey (ground storey and upper
## storeys from the facade image), their window light, then the roof with its
## parapet, rooftop furniture and signs. Four draw layers keep the order right
## across buildings: every wall < window light < every roof (lower roofs first).
## Presentation only; the building's solid footprint lives in City.

const PARAPET := 9.0
## Shadow cast by the parapet onto the roof (px).
const ROOF_SHADOW := 16.0
const WHITE := Color.WHITE

var rect: Rect2
var storeys := 1
var height := 0.0
## {a, b, n (outward normal), tex, lit (or null), u0}
var faces: Array = []
var roof_tex: Texture2D
var parapet_tex: Texture2D
var fire_escape_tex: Texture2D
## {tex, lit, pos, size, rot, lift}
var roof_items: Array = []
## Doors you can walk through (M004), drawn as lit openings in the wall:
## {a, b (ends on the wall line), n (the wall's outward normal)}.
var doorways: Array = []
const DOOR_HEIGHT := 31.0
## Slight per-building colour of the roofing.
var roof_tint := Color.WHITE
var eye := Vector2.ZERO
var eye_height := 1500.0
var _layers: Array[DrawLayer] = []
var _shown := -1  # whether the layers were last shown (-1: not yet set)
## The eye the layers were last drawn for (playtest pass: a still camera redraws nothing).
var _drawn_eye := Vector3.INF
var _wall_light: DrawLayer


func setup(p_rect: Rect2, p_storeys: int, p_faces: Array, p_roof: Texture2D, p_parapet: Texture2D, items: Array) -> void:
	rect = p_rect
	storeys = p_storeys
	height = storeys * DistrictLayout.STOREY
	faces = p_faces
	roof_tex = p_roof
	parapet_tex = p_parapet
	roof_items = items
	var has_lit := faces.any(func(f: Dictionary) -> bool: return f.lit != null) \
		or roof_items.any(func(i: Dictionary) -> bool: return i.lit != null)
	_layers.append(DrawLayer.new(_draw_walls, Layers.Z_WALL))
	if has_lit:
		_wall_light = DrawLayer.new(_draw_wall_light, Layers.Z_WALL_GLOW, true)
		_layers.append(_wall_light)
		_shown = -1
		DayLight.register_windows(_wall_light, _window_moment())  # M018: lit at its own moment of dusk
	var roof := DrawLayer.new(_draw_roof, Layers.Z_ROOF + storeys, false, Layers.LIGHT_ROOF)
	roof.self_modulate = Color(0.95, 0.95, 1.0)
	_layers.append(roof)
	if has_lit:
		var roof_light := DrawLayer.new(_draw_roof_light, Layers.Z_ROOF + storeys, true)
		_layers.append(roof_light)
		DayLight.register_windows(roof_light, _window_moment())
	for l in _layers:
		add_child(l)


## An open door at ground level between a and b in the wall facing n.
## M016: `lit` false - a shut street door (a private house, a business closed
## for the night): a plain wooden door in the wall, no light from inside.
func add_doorway(a: Vector2, b: Vector2, n: Vector2, lit: bool = true) -> void:
	doorways.append({"a": a, "b": b, "n": n, "lit": lit})
	if _wall_light == null:
		_wall_light = DrawLayer.new(_draw_wall_light, Layers.Z_WALL_GLOW, true)
		DayLight.register_windows(_wall_light, _window_moment())
		_layers.append(_wall_light)
		_shown = -1
		_drawn_eye = Vector3.INF
		add_child(_wall_light)
	else:
		_drawn_eye = Vector3.INF  # the new doorway is drawn at the next view


## Footprint grown by how far the roof can lean out (for culling).
func reach() -> Rect2:
	return rect.grow(height * 0.6)


func set_view(p_eye: Vector2, p_eye_height: float, view: Rect2) -> void:
	var visible_now := view.intersects(reach())
	if int(visible_now) != _shown:  # (Good Night: only when it changes)
		_shown = int(visible_now)
		for l in _layers:
			l.visible = visible_now
	if not visible_now:
		return
	var seen := Vector3(p_eye.x, p_eye.y, p_eye_height)
	if seen.distance_squared_to(_drawn_eye) < 0.0025:  # under 0.05 px: the same picture
		return
	_drawn_eye = seen
	eye = p_eye
	eye_height = p_eye_height
	for l in _layers:
		l.queue_redraw()


func project(p: Vector2, h: float) -> Vector2:
	return Perspective.project(p, h, eye, eye_height)


func _corners() -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])


## Faces turned towards the camera.
func visible_faces() -> Array:
	return faces.filter(func(f: Dictionary) -> bool: return f.n.dot(eye - (f.a + f.b) * 0.5) > 0.0)


func _draw_walls(ci: CanvasItem) -> void:
	_walls(ci, false)


func _draw_wall_light(ci: CanvasItem) -> void:
	_walls(ci, true)


func _walls(ci: CanvasItem, light: bool) -> void:
	var st := DistrictLayout.STOREY
	for f in visible_faces():
		var tex: Texture2D = f.lit if light else f.tex
		if tex == null:
			continue
		var u0: float = f.u0
		var u1: float = u0 + (f.a as Vector2).distance_to(f.b) / AssetCatalog.FACADE_REPEAT
		# a little directional shading (walls facing up / sideways are in shade)
		var tone := 1.0
		if not light:
			tone = 0.78 if f.n.y < -0.5 else (0.88 if absf(f.n.x) > 0.5 else 1.0)
		for k in storeys:
			var h0 := k * st
			var h1 := h0 + st
			var v_bottom := 1.0 if k == 0 else 0.5
			var pts := PackedVector2Array([project(f.a, h0), project(f.b, h0), project(f.b, h1), project(f.a, h1)])
			if absf(_area(pts)) < 1.0:
				continue  # a wall seen edge-on: nothing to draw (and it cannot be triangulated)
			var uvs := PackedVector2Array([Vector2(u0, v_bottom), Vector2(u1, v_bottom), Vector2(u1, v_bottom - 0.5), Vector2(u0, v_bottom - 0.5)])
			var cols: PackedColorArray
			if light:
				cols = PackedColorArray([WHITE])
			else:
				# darker towards the street (grime, shadow), lighter towards the cornice
				var b0 := tone * lerpf(0.62, 1.0, minf(1.0, h0 / (st * 1.5)))
				var b1 := tone * lerpf(0.62, 1.0, minf(1.0, h1 / (st * 1.5)))
				cols = PackedColorArray([Color(b0, b0, b0), Color(b0, b0, b0), Color(b1, b1, b1), Color(b1, b1, b1)])
			ci.draw_polygon(pts, cols, uvs, tex)
		for d in doorways:
			if d.n == f.n:
				_doorway(ci, d, light)


## An open door in the ground storey: dark in the wall pass, a warm glow from
## inside in the light pass, so the real entrance shows on the facade.
func _doorway(ci: CanvasItem, d: Dictionary, light: bool) -> void:
	var a: Vector2 = d.a
	var b: Vector2 = d.b
	var pts := PackedVector2Array([project(a, 0.0), project(b, 0.0), project(b, DOOR_HEIGHT), project(a, DOOR_HEIGHT)])
	if absf(_area(pts)) < 6.0:
		return  # the wall is seen edge-on: nothing to show (and nothing to triangulate)
	var lit: bool = d.get("lit", true)
	if light and not lit:
		return
	if light:
		var warm := Color(1.0, 0.72, 0.4, 0.75)
		var dim := Color(1.0, 0.6, 0.3, 0.25)
		ci.draw_polygon(pts, PackedColorArray([warm, warm, dim, dim]))
		return
	var frame := PackedVector2Array([project(a - (b - a).normalized() * 3.0, 0.0), project(b + (b - a).normalized() * 3.0, 0.0),
		project(b + (b - a).normalized() * 3.0, DOOR_HEIGHT + 3.0), project(a - (b - a).normalized() * 3.0, DOOR_HEIGHT + 3.0)])
	ci.draw_polygon(frame, PackedColorArray([Color(0.3, 0.2, 0.13)]))
	if not lit:  # a shut door: boards, and its knob
		ci.draw_polygon(pts, PackedColorArray([Color(0.34, 0.22, 0.13)]))
		var knob := project(a.lerp(b, 0.78), DOOR_HEIGHT * 0.45)
		ci.draw_circle(knob, 1.4, Color(0.75, 0.6, 0.3))
		return
	ci.draw_polygon(pts, PackedColorArray([Color(0.16, 0.1, 0.06)]))


static func _area(pts: PackedVector2Array) -> float:
	var sum := 0.0
	for i in pts.size():
		sum += pts[i].cross(pts[(i + 1) % pts.size()])
	return sum * 0.5


## Iron fire-escape landings on the walls, one per upper storey: from above
## they stack outwards in perspective. Drawn before the roof, which may hide
## the part right under its edge.
func _draw_fire_escapes(ci: CanvasItem) -> void:
	if fire_escape_tex == null:
		return
	var size := AssetCatalog.display_size("props/fire_escape")
	for f in faces:
		if f.escapes.is_empty():
			continue
		var n: Vector2 = f.n
		var rot := (-n).angle() + PI / 2
		for t in f.escapes:
			var base: Vector2 = (f.a as Vector2).lerp(f.b, t) + n * size.y * 0.5
			for k in range(1, storeys):
				var h := k * DistrictLayout.STOREY + 2.0
				var s := Perspective.scale_at(h, eye_height)
				ci.draw_set_transform(project(base, h), rot, Vector2(s, s))
				ci.draw_texture_rect(fire_escape_tex, Rect2(-size * 0.5, size), false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_roof(ci: CanvasItem) -> void:
	_draw_fire_escapes(ci)
	var c := _corners()
	var top := PackedVector2Array()
	var uvs := PackedVector2Array()
	var tile := 256.0
	for p in c:
		top.append(project(p, height))
		uvs.append(p / tile)
	ci.draw_polygon(top, PackedColorArray([roof_tint]), uvs, roof_tex)
	if parapet_tex != null:
		# the parapet's shadow on the roof, then the parapet itself
		var dark := Color(0.0, 0.0, 0.03, 0.5)
		var clear := Color(0.0, 0.0, 0.03, 0.0)
		var sh := Rect2(rect.position + Vector2(ROOF_SHADOW, ROOF_SHADOW), rect.size - Vector2(ROOF_SHADOW, ROOF_SHADOW) * 2)
		var sc := PackedVector2Array([sh.position, Vector2(sh.end.x, sh.position.y), sh.end, Vector2(sh.position.x, sh.end.y)])
		for i in 4:
			var j := (i + 1) % 4
			ci.draw_polygon(PackedVector2Array([project(c[i], height), project(c[j], height), project(sc[j], height), project(sc[i], height)]),
				PackedColorArray([dark, dark, clear, clear]))
		var inner := Rect2(rect.position + Vector2(PARAPET, PARAPET), rect.size - Vector2(PARAPET, PARAPET) * 2)
		var ic := PackedVector2Array([inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)])
		for i in 4:
			var j := (i + 1) % 4
			var length := (c[i] as Vector2).distance_to(c[j])
			var pts := PackedVector2Array([project(c[i], height), project(c[j], height), project(ic[j], height), project(ic[i], height)])
			var u := length / 64.0
			ci.draw_polygon(pts, PackedColorArray([WHITE]), PackedVector2Array([Vector2(0, 0), Vector2(u, 0), Vector2(u, 1), Vector2(0, 1)]), parapet_tex)
	for item in roof_items:
		_draw_item(ci, item, item.tex)


func _draw_roof_light(ci: CanvasItem) -> void:
	for item in roof_items:
		if item.lit != null:
			_draw_item(ci, item, item.lit)


func _draw_item(ci: CanvasItem, item: Dictionary, tex: Texture2D) -> void:
	var lift: float = height + item.lift
	var s := Perspective.scale_at(lift, eye_height)
	ci.draw_set_transform(project(item.pos, lift), item.rot, Vector2(s, s))
	var size: Vector2 = item.size
	ci.draw_texture_rect(tex, Rect2(-size * 0.5, size), false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## M018: when this building's windows light at dusk (0..1, the same every time).
func _window_moment() -> float:
	return fposmod(sin(rect.position.x * 0.0131 + rect.position.y * 0.0173) * 43758.5453, 1.0)
