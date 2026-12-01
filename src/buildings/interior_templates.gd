class_name InteriorTemplates
extends RefCounted
## M016: the reusable rooms of ordinary buildings (pure). Twelve layouts -
## a tenement's stair hall, a flat, a corner shop, a lunchroom, a hotel lobby,
## a rooming house's parlor, an office, a warehouse floor, a workshop, a
## billiard parlor, a night club and a chapel - each written once in its own
## frame (the street door in the bottom wall, the far wall at the top), fitted
## to the building's room and turned to face its street. What varies by the
## building (its seed): the floor, the light's colour, which pieces stand
## where, the decorations, the shelves' stock, who is in it. A layout shared
## by two buildings shares nothing else: each plan is its own, under the
## building's own id, and what happens in it is kept per building
## (BuildingStates).
##
## Ids in a plan: the plan "bld/<district>/<index>"; its people and their
## talk spots "occ/<district>/<index>/<n>"; something to read
## "read/<district>/<index>"; the light switch "lights/<district>/<index>".

const WALL := InteriorPlan.WALL
## Kept free in front of the street door (canonical frame: px from the door wall, half-width).
const DOOR_CLEAR := Vector2(26.0, 44.0)
const WARM := [Color(1.0, 0.82, 0.55), Color(1.0, 0.78, 0.5), Color(1.0, 0.86, 0.62), Color(0.98, 0.8, 0.6),
	Color(1.0, 0.74, 0.46)]
const DECOR := ["interiors/portrait", "interiors/wall_prints", "interiors/photo_wall", "interiors/tall_clock"]


## The room of a building record (BuildingCatalog), or null when it has no template.
static func plan_for(rec: Dictionary) -> InteriorPlan:
	if String(rec.template) == "":
		return null
	var c := _Canvas.new(rec)
	match String(rec.template):
		"stair_hall":
			_stair_hall(c)
		"flat":
			_flat(c)
		"corner_shop":
			_corner_shop(c)
		"diner":
			_diner(c)
		"hotel_lobby":
			_hotel_lobby(c)
		"rooming_house":
			_rooming_house(c)
		"office":
			_office(c)
		"storage":
			_storage(c)
		"workshop":
			_workshop(c)
		"pool_hall":
			_pool_hall(c)
		"nightclub":
			_nightclub(c)
		"chapel":
			_chapel(c)
	return c.plan()


# ------------------------------------------------------------------ the layouts (W along the door's wall, H deep)

static func _stair_hall(c: _Canvas) -> void:
	c.floor(["interiors/floor_tile", "interiors/floor_boards", "interiors/floor_concrete"])
	var top := WALL
	c.put("interiors/staircase", c.W - WALL - 30.0, top + 34.0, 0.0, Vector2(56, 64))
	var narrow := c.W < 150.0
	if narrow:  # a narrow hall: the mailboxes on the side wall, opposite the stairs
		c.put("interiors/mailboxes", WALL + 9.0, c.H * 0.42, -PI / 2, Vector2(64, 18))
	else:
		c.put("interiors/mailboxes", WALL + 36.0, top + 9.0, 0.0, Vector2(64, 18))
		c.put("interiors/radiator", WALL + 7.0, c.H * 0.55, -PI / 2, Vector2(44, 13))
	if c.pick(2) == 0:
		c.put("interiors/coat_rack", c.W * 0.5, top + 12.0, 0.0, Vector2.ZERO)
	c.lamp(c.W * 0.5, c.H * 0.45, 0.75, 150.0)
	if narrow:
		c.read(WALL + 30.0, c.H * 0.42, "Read the names on the mailboxes")
	else:
		c.read(WALL + 36.0, top + 40.0, "Read the names on the mailboxes")
	c.keeper(c.W - WALL - 30.0, top + 82.0, PI / 2, 0.5)
	c.switch()


static func _flat(c: _Canvas) -> void:
	c.floor(["interiors/floor_boards", "interiors/floor_carpet"])
	var top := WALL
	c.put("interiors/bed", WALL + 22.0, top + 36.0, 0.0, Vector2(34, 62))
	c.put("interiors/wardrobe", c.W * 0.45, top + 13.0, 0.0, Vector2(46, 24))
	c.put("interiors/stove", c.W - WALL - 18.0, top + 16.0, 0.0, Vector2(26, 24))
	c.put("interiors/rug", c.W * 0.46, c.H * 0.6, 0.0, Vector2.ZERO)
	var tx := c.W - WALL - 40.0
	var ty := minf(c.H * 0.55, c.H - 60.0)
	c.put("interiors/flat_table", tx, ty, 0.0, Vector2(36, 36))
	c.put("interiors/chair", tx - 26.0, ty, -PI / 2, Vector2.ZERO)
	c.put("interiors/radio", c.W * 0.45 + 34.0, top + 8.0, 0.0, Vector2.ZERO)
	c.decor(c.W * 0.25, top + 4.0)
	c.lamp(tx, ty, 0.7, 120.0)
	c.read(tx, ty + 32.0, "Look at the letter on the table")
	c.keeper(tx - 26.0, ty - 22.0, PI / 2, 1.0)
	c.switch()


static func _corner_shop(c: _Canvas) -> void:
	c.floor(["interiors/floor_tile", "interiors/floor_boards"])
	var top := WALL
	var kind: String = c.rec.kind
	var shelf := "interiors/shelf_grocery"
	if kind in ["tailor", "laundry", "shoe repair", "dry goods"]:
		shelf = "interiors/shelf_hardware"
	elif kind in ["cigar store", "drugstore"]:
		shelf = "interiors/records_shelf"
	c.put(shelf, c.W * 0.5, top + 10.0, 0.0, Vector2(118, 20) if shelf != "interiors/records_shelf" else Vector2(66, 16))
	if c.W >= 260.0:
		c.put(shelf, c.W * 0.5 - 124.0, top + 10.0, 0.0, Vector2(118, 20) if shelf != "interiors/records_shelf" else Vector2(66, 16))
	var cy := top + 52.0
	c.put("interiors/shop_counter", c.W * 0.5, cy, 0.0, Vector2(96, 22))
	c.keeper(c.W * 0.5, top + 32.0, PI / 2, 1.0, 0.0, cy + 30.0)
	if kind in ["delicatessen", "bakery", "candy store"]:
		c.put("interiors/produce", WALL + 34.0, c.H * 0.6, -PI / 2, Vector2(25, 60))
	elif kind in ["laundry", "tailor"]:
		c.put("interiors/sacks", WALL + 18.0, c.H * 0.62, 0.0, Vector2(26, 26))
	else:
		c.put("interiors/stool", c.W * 0.5 - 70.0, cy + 26.0, 0.0, Vector2.ZERO)
	c.lamp(c.W * 0.5, cy, 0.85, 150.0)
	c.read(c.W - WALL - 30.0, c.H * 0.55, "Read the price card")
	c.customer(WALL + 40.0, c.H * 0.5, 0.0)
	c.switch()


static func _diner(c: _Canvas) -> void:
	c.floor(["interiors/floor_tile", "interiors/floor_boards"])
	var top := WALL
	c.put("interiors/back_bar", c.W * 0.5, top + 9.0, 0.0, Vector2(180, 18) if c.W >= 220.0 else Vector2(120, 18))
	var cy := top + 46.0
	c.put("interiors/bar_counter", c.W * 0.5, cy, 0.0, Vector2(180, 22) if c.W >= 220.0 else Vector2(120, 22))
	for k in 4:
		c.put("interiors/stool", c.W * 0.5 - 60.0 + k * 40.0, cy + 22.0, 0.0, Vector2.ZERO)
	c.keeper(c.W * 0.5, top + 28.0, PI / 2, 1.0, 0.0, cy + 40.0)
	if c.H >= 160.0:
		c.put("interiors/booth", WALL + 30.0, c.H - 62.0, -PI / 2, Vector2(56, 34))
	c.put("interiors/chalkboard", c.W - WALL - 40.0, top + 4.0, 0.0, Vector2.ZERO)
	c.lamp(c.W * 0.5, cy + 10.0, 0.9, 170.0)
	c.read(c.W - WALL - 40.0, cy + 34.0, "Read the menu board")
	c.customer(c.W * 0.5 - 20.0, cy + 22.0, -PI / 2)
	c.switch()


static func _hotel_lobby(c: _Canvas) -> void:
	c.floor(["interiors/floor_marble", "interiors/floor_tile", "interiors/floor_carpet"])
	var top := WALL
	var w := 150.0 if c.W >= 220.0 else 110.0
	c.put("interiors/records_shelf", c.W * 0.5, top + 8.0, 0.0, Vector2(66, 16))
	c.put("interiors/clerk_counter", c.W * 0.5, top + 44.0, 0.0, Vector2(w, 22))
	c.keeper(c.W * 0.5, top + 24.0, PI / 2, 1.0, 0.0, top + 76.0)
	if c.W >= 240.0:
		c.put("interiors/rug", WALL + 60.0, c.H * 0.65, 0.0, Vector2.ZERO)
		c.put("interiors/armchair", WALL + 40.0, c.H * 0.6, PI / 2, Vector2(20, 20))
		c.put("interiors/armchair", WALL + 82.0, c.H * 0.6, PI / 2, Vector2(20, 20))
		c.put("interiors/palm", c.W - WALL - 22.0, c.H - 40.0, 0.0, Vector2.ZERO)
		c.customer(WALL + 60.0, c.H * 0.6 + 6.0, -PI / 2)
	c.decor(c.W - WALL - 50.0, top + 4.0)
	c.lamp(c.W * 0.5, c.H * 0.5, 1.0, 200.0)
	c.read(c.W * 0.5 - w * 0.5 + 18.0, top + 76.0, "Look over the register")
	c.switch()


static func _rooming_house(c: _Canvas) -> void:
	c.floor(["interiors/floor_carpet", "interiors/floor_boards"])
	var top := WALL
	c.put("interiors/couch", WALL + 50.0, top + 14.0, 0.0, Vector2(52, 18))
	c.put("interiors/armchair", WALL + 22.0, top + 52.0, -PI / 2, Vector2(20, 20))
	c.put("interiors/rug", WALL + 60.0, top + 60.0, 0.0, Vector2.ZERO)
	c.put("interiors/desk", c.W - WALL - 46.0, top + 34.0, 0.0, Vector2(72, 34))
	c.keeper(c.W - WALL - 46.0, top + 14.0, PI / 2, 1.0, 0.0, top + 70.0)
	c.put("interiors/tall_clock", c.W - WALL - 12.0, c.H - 46.0, -PI / 2, Vector2(14, 18))
	if c.pick(2) == 0 and c.W >= 220.0:
		c.put("interiors/piano", c.W * 0.5, top + 20.0, 0.0, Vector2(56, 38))
	c.put("interiors/noticeboard", WALL + 4.0, c.H * 0.62, -PI / 2, Vector2.ZERO)
	c.lamp(c.W * 0.5, c.H * 0.45, 0.75, 160.0)
	c.read(WALL + 30.0, c.H * 0.62, "Read the house rules")
	c.switch()


static func _office(c: _Canvas) -> void:
	c.floor(["interiors/floor_boards", "interiors/floor_concrete"])
	var top := WALL
	c.put("interiors/desk", c.W * 0.5, top + 38.0, 0.0, Vector2(72, 34))
	c.put("interiors/chair", c.W * 0.5, top + 16.0, 0.0, Vector2.ZERO)
	c.keeper(c.W * 0.5, top + 16.0, PI / 2, 0.7, 0.0, top + 74.0)
	c.put("interiors/filing_cabinet", c.W - WALL - 12.0, top + 24.0, PI / 2, Vector2(22, 18))
	c.put("interiors/filing_cabinet", c.W - WALL - 12.0, top + 48.0, PI / 2, Vector2(22, 18))
	c.put("interiors/safe", WALL + 14.0, top + 14.0, 0.0, Vector2(18, 18))
	c.put("interiors/coat_rack", WALL + 12.0, c.H - 40.0, 0.0, Vector2.ZERO)
	c.put("interiors/potbelly", c.W - WALL - 18.0, c.H - 44.0, 0.0, Vector2(20, 20))
	c.lamp(c.W * 0.5, top + 38.0, 0.8, 120.0)
	c.read(c.W * 0.5 - 50.0, top + 60.0, "Look over the papers on the desk")
	c.switch()


static func _storage(c: _Canvas) -> void:
	c.floor(["interiors/floor_concrete"])
	var top := WALL
	var n := clampi(int((c.W - 80.0) / 56.0), 2, 7)
	for k in n:
		var x := WALL + 30.0 + k * 56.0
		if absf(x - c.dx) < 50.0:
			continue
		c.put("interiors/crate_stack" if (k + c.seed) % 3 != 0 else "interiors/sacks", x, top + 22.0, 0.0, Vector2(28, 28))
		if c.H >= 170.0 and k % 2 == 0:
			c.put("interiors/crate_stack", x, top + 62.0, 0.0, Vector2(28, 28))
	c.put("interiors/hand_truck", c.W - WALL - 16.0, c.H - 56.0, 0.0, Vector2.ZERO)
	c.put("interiors/potbelly", WALL + 22.0, c.H - 52.0, 0.0, Vector2(20, 20))
	c.put("interiors/chair", WALL + 48.0, c.H - 52.0, -PI / 2, Vector2.ZERO)
	c.keeper(WALL + 48.0, c.H - 76.0, PI / 2, 0.8)
	c.lamp(c.W * 0.5, c.H * 0.5, 0.55, 170.0)
	c.read(c.W - WALL - 40.0, c.H - 80.0, "Read the shipping tags")
	c.switch()


static func _workshop(c: _Canvas) -> void:
	c.floor(["interiors/floor_concrete", "interiors/floor_boards"])
	var top := WALL
	c.put("interiors/workbench", c.W * 0.5, top + 14.0, 0.0, Vector2(92, 26))
	if c.W >= 280.0:
		c.put("interiors/workbench", c.W * 0.5 - 104.0, top + 14.0, 0.0, Vector2(92, 26))
	c.keeper(c.W * 0.5, top + 44.0, -PI / 2, 1.0, 0.0, top + 76.0)
	c.put("interiors/crate_stack", c.W - WALL - 22.0, top + 26.0, 0.0, Vector2(28, 28))
	c.put("interiors/hand_truck", WALL + 14.0, c.H * 0.6, 0.0, Vector2.ZERO)
	c.put("interiors/potbelly", c.W - WALL - 20.0, c.H - 46.0, 0.0, Vector2(20, 20))
	c.put("interiors/chalkboard", WALL + 40.0, top + 4.0, 0.0, Vector2.ZERO)
	c.lamp(c.W * 0.5, top + 40.0, 0.85, 160.0)
	c.read(WALL + 40.0, top + 40.0, "Read the jobs on the chalkboard")
	c.switch()


static func _pool_hall(c: _Canvas) -> void:
	c.floor(["interiors/floor_boards"])
	var top := WALL
	var y := top + 46.0
	c.put("interiors/billiard_table", c.W * 0.5 - (60.0 if c.W >= 300.0 else 0.0), y, 0.0, Vector2(96, 56))
	if c.W >= 300.0:
		c.put("interiors/billiard_table", c.W * 0.5 + 62.0, y, 0.0, Vector2(96, 56))
	c.put("interiors/cue_rack", WALL + 30.0, top + 6.0, 0.0, Vector2.ZERO)
	c.put("interiors/spittoon", WALL + 14.0, c.H - 44.0, 0.0, Vector2.ZERO)
	c.put("interiors/chair", c.W - WALL - 14.0, c.H * 0.6, PI / 2, Vector2.ZERO)
	c.keeper(c.W - WALL - 30.0, c.H * 0.6, PI, 1.0)
	c.customer(c.W * 0.5 - (60.0 if c.W >= 300.0 else 0.0), y + 42.0, -PI / 2)
	c.lamp(c.W * 0.5, y, 1.0, 170.0)
	c.read(WALL + 30.0, top + 30.0, "Read who owes on the slate")
	c.switch()


static func _nightclub(c: _Canvas) -> void:
	c.floor(["interiors/floor_parquet", "interiors/floor_carpet"])
	var top := WALL
	c.put("interiors/back_bar", c.W * 0.5, top + 9.0, 0.0, Vector2(180, 18))
	c.put("interiors/bar_counter", c.W * 0.5, top + 44.0, 0.0, Vector2(180, 22))
	c.keeper(c.W * 0.5, top + 26.0, PI / 2, 1.0, 0.0, top + 72.0)
	for k in 3:
		var x := WALL + 50.0 + k * ((c.W - 100.0) / 2.0)
		if absf(x - c.dx) < 60.0:
			continue
		c.put("interiors/table_club", x, c.H - 70.0, 0.0, Vector2(34, 34))
	c.put("interiors/piano", WALL + 34.0, top + 74.0, -PI / 2, Vector2(38, 56))
	c.customer(c.W - WALL - 60.0, top + 70.0, -PI / 2)
	c.lamp(c.W * 0.5, top + 50.0, 1.0, 200.0, Color(1.0, 0.7, 0.5))
	c.lamp(c.W * 0.5, c.H - 70.0, 0.7, 160.0, Color(0.9, 0.7, 1.0))
	c.read(c.W * 0.5 + 70.0, top + 72.0, "Read the drinks card")
	c.switch()


static func _chapel(c: _Canvas) -> void:
	c.floor(["interiors/floor_marble", "interiors/floor_boards"])
	var top := WALL
	c.put("interiors/altar", c.W * 0.5, top + 16.0, 0.0, Vector2(74, 28))
	var rows := clampi(int((c.H - 130.0) / 30.0), 1, 5)
	for k in rows:
		var y := top + 70.0 + k * 30.0
		for side in [-1.0, 1.0]:
			c.put("interiors/pew", c.W * 0.5 + side * (60.0 + 6.0), y, 0.0, Vector2(100, 16))
	c.keeper(c.W * 0.5 + 60.0, top + 26.0, PI / 2, 0.6)
	c.customer(c.W * 0.5 - 66.0, top + 70.0 + 14.0, -PI / 2, c.W * 0.5, top + 70.0 + 14.0)  # spoken to from the aisle
	c.lamp(c.W * 0.5, top + 20.0, 0.9, 150.0, Color(1.0, 0.8, 0.5))
	c.lamp(c.W * 0.5, c.H * 0.6, 0.5, 200.0, Color(0.9, 0.75, 0.55))
	c.read(c.W * 0.5 - 90.0, top + 34.0, "Read the parish notices")


# ------------------------------------------------------------------ the canvas: a room laid out in its own frame

class _Canvas:
	extends RefCounted
	var rec: Dictionary
	var W := 0.0
	var H := 0.0
	## The street door's centre along the bottom wall.
	var dx := 0.0
	var seed := 0
	var u := Vector2.RIGHT
	var v := Vector2.DOWN
	var origin := Vector2.ZERO
	var _furniture: Array = []
	var _lamps: Array = []
	var _people: Array = []
	var _spots: Array = []
	var _floor := "interiors/floor_boards"
	var _occ := 0
	var _boxes: Array[Rect2] = []

	func _init(p_rec: Dictionary) -> void:
		rec = p_rec
		seed = int(rec.seed)
		v = rec.side
		u = Vector2(v.y, -v.x)
		var room: Rect2 = rec.room
		W = room.size.x if v.y != 0.0 else room.size.y
		H = room.size.y if v.y != 0.0 else room.size.x
		origin = room.get_center() - u * W * 0.5 - v * H * 0.5
		dx = ((rec.door as Vector2) - origin).dot(u)

	## A number from 0 to n-1, the same for this building every time.
	func pick(n: int) -> int:
		seed = (seed * 1103515245 + 12345) & 0x7fffffff
		return (seed >> 8) % maxi(n, 1)

	func world(cx: float, cy: float) -> Vector2:
		return origin + u * cx + v * cy

	func world_rot(r: float) -> float:
		return r + v.angle() - PI / 2.0

	func floor(options: Array) -> void:
		_floor = options[pick(options.size())]

	## Whether a piece `size` (canonical, unrotated by `rot`) at (cx, cy) stays inside the walls, off the
	## door's way and off what is already solid.
	func fits(cx: float, cy: float, size: Vector2, rot: float) -> bool:
		var s := size if absf(sin(rot)) < 0.5 else Vector2(size.y, size.x)
		var r := Rect2(Vector2(cx, cy) - s * 0.5, s)
		if r.position.x < WALL + 1.0 or r.position.y < WALL + 1.0 or r.end.x > W - WALL - 1.0 or r.end.y > H - WALL - 1.0:
			return false
		if r.end.y > H - WALL - InteriorTemplates.DOOR_CLEAR.y and absf(cx - dx) < s.x * 0.5 + InteriorTemplates.DOOR_CLEAR.x:
			return false
		for b in _boxes:
			if b.grow(-1.0).intersects(r):
				return false
		return true

	## A piece of furniture: solid when `box` has a size (in the sprite's own frame), dropped when it does not fit.
	func put(kind: String, cx: float, cy: float, rot: float, box: Vector2) -> bool:
		var size := box if box != Vector2.ZERO else AssetCatalog.display_size(kind) * 0.6
		if not fits(cx, cy, size, rot):
			return false
		var f := {"kind": kind, "pos": world(cx, cy), "rot": world_rot(rot)}
		if box != Vector2.ZERO:
			f["box"] = box
			var s := box if absf(sin(rot)) < 0.5 else Vector2(box.y, box.x)
			_boxes.append(Rect2(Vector2(cx, cy) - s * 0.5, s))
		_furniture.append(f)
		return true

	func decor(cx: float, cy: float) -> void:
		var k: String = InteriorTemplates.DECOR[pick(InteriorTemplates.DECOR.size())]
		put(k, cx, cy + 4.0, 0.0, Vector2.ZERO)

	func lamp(cx: float, cy: float, energy: float, radius: float, color: Color = Color(0, 0, 0, 0)) -> void:
		var col: Color = color if color.a > 0.0 else InteriorTemplates.WARM[pick(InteriorTemplates.WARM.size())]
		_lamps.append({"pos": world(cx, cy), "color": col, "energy": energy, "radius": radius})

	func _free_at(cx: float, cy: float, r: float) -> bool:
		if cx < WALL + r or cy < WALL + r or cx > W - WALL - r or cy > H - WALL - r:
			return false
		for b in _boxes:
			if b.grow(r).has_point(Vector2(cx, cy)):
				return false
		return true

	## The building's keeper (its first occupant) at (cx, cy), facing `facing`
	## (canonical: PI/2 = towards the door); there with chance `chance`; the
	## place to talk to them `spot_y` (canonical) or just in front.
	func keeper(cx: float, cy: float, facing: float, chance: float, _unused: float = 0.0, spot_y: float = -1.0) -> void:
		var occ: Array = rec.occupants
		if occ.is_empty() or float(pick(100)) >= chance * 100.0:
			return
		_person(occ[0], 0, cx, cy, facing, spot_y)

	func customer(cx: float, cy: float, facing: float, spot_x: float = -1.0, spot_y: float = -1.0) -> void:
		var occ: Array = rec.occupants
		if occ.size() < 2:
			return
		_person(occ[1], 1, cx, cy, facing, spot_y, spot_x)

	func _person(o: Dictionary, n: int, cx: float, cy: float, facing: float, spot_y: float, spot_x: float = -1.0) -> void:
		if not _free_at(cx, cy, 6.0):
			return
		var id := "occ/%s/%d" % [rec.id, n]
		_people.append({"id": id, "name": String(o.name), "look": String(o.look), "pos": world(cx, cy),
			"facing": world_rot(facing - PI / 2.0) + PI / 2.0})
		var sy := spot_y if spot_y > 0.0 else cy + 30.0
		var sx := spot_x if spot_x > 0.0 else cx
		if not _free_at(sx, sy, 8.0):
			for alt in [Vector2(cx + 28.0, cy), Vector2(cx - 28.0, cy), Vector2(cx, cy - 28.0)]:
				if _free_at(alt.x, alt.y, 8.0):
					sx = alt.x
					sy = alt.y
					break
		var prompt := "Talk to the %s" % String(o.role)
		_spots.append({"id": id, "pos": world(sx, minf(sy, H - WALL - 12.0)), "radius": 20.0, "prompt": prompt})

	func read(cx: float, cy: float, prompt: String) -> void:
		var x := clampf(cx, WALL + 14.0, W - WALL - 14.0)
		var y := clampf(cy, WALL + 14.0, H - WALL - 14.0)
		_spots.append({"id": "read/" + String(rec.id), "pos": world(x, y), "radius": 18.0, "prompt": prompt})

	## The light switch by the street door, inside.
	func switch() -> void:
		var sx := dx - 34.0 if dx - 34.0 > WALL + 12.0 else dx + 34.0
		_spots.append({"id": "lights/" + String(rec.id), "pos": world(sx, H - WALL - 22.0), "radius": 18.0,
			"prompt": "Switch the lights off"})

	func plan() -> InteriorPlan:
		var p := InteriorPlan.new("bld/" + String(rec.id), String(rec.name) if String(rec.name) != "" else String(rec.label))
		p.building = int(rec.index)
		p.building_rect = rec.rect
		p.room = rec.room
		p.floor = _floor
		p.doors = [{"side": rec.side, "at": rec.door_at, "width": rec.door_width}]
		p.furniture = _furniture
		p.lamps = _lamps
		p.people = _people
		p.spots = _spots
		return p
