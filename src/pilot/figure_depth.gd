class_name FigureDepth
extends RefCounted
## Depth for the 3D-baked people (PilotLook): the people stand up off the ground (baked
## PilotLook.ANGLE degrees off straight down), so they reach over what is just behind them - and some things are in front.
## The world keeps its drawing order; only the figures are corrected:
## - in front: furniture or a street object whose ground lies mostly south of a person's feet
##   hides the part of the figure below the object's own height - a copy of that part of the
##   object, where the figure is, drawn just above the figure;
## - behind: a building whose south front a figure stands in front of (in the upper half of the
##   view, where those fronts face the camera) would draw its walls over the figure's head; the
##   figure is lifted above the walls and roofs there.
## Objects and buildings register themselves when built (InteriorView, City); a grid finds the
## ones near a person. Drawing only: nothing else about anybody changes.

const CELL := 128.0
## World px a person's figure reaches above (and below) the feet at 100 % (10 degrees; 28 at 15, 33 at 20).
const UP := 23.0
const DOWN := 9.0
const HALF_WIDTH := 16.0
## World px of height on the screen per metre: a 1.8 m man stands about 13 px tall at 100 %
## (10 degrees: 14.5 x sin 10 / sin 20; 11 at 15, 14.5 at 20).
const PX_PER_M := 7.4

## Heights (m) of the things that can stand in front of a person; what is not here (rugs,
## floors, wall pictures, stairs, awnings, lamps) never does.
const HEIGHTS := {
	# interiors
	"chair": 0.45, "stool": 0.5, "bench": 0.45, "pew": 0.5, "barber_chair": 0.6, "armchair": 0.55, "couch": 0.55,
	"booth": 0.75, "card_table": 0.75, "flat_table": 0.75, "side_table": 0.7, "table_club": 0.75, "poker_table": 0.78,
	"roulette_table": 0.8, "billiard_table": 0.8, "exam_table": 0.8, "desk": 0.78, "bed": 0.5, "piano": 1.0,
	"altar": 0.95, "stove": 0.85, "produce": 0.7, "sacks": 0.5, "hand_truck": 0.9, "gun_crate": 0.45, "kennel": 0.7,
	"spittoon": 0.25, "potbelly": 0.95, "radio": 0.9, "bar_counter": 1.05, "barber_counter": 0.95,
	"clerk_counter": 1.05, "shop_counter": 0.95, "back_bar": 1.6, "workbench": 0.85, "wardrobe": 1.9,
	"sideboard": 0.95, "cabinet": 1.4, "filing_cabinet": 1.25, "medicine_cabinet": 1.6, "records_shelf": 1.9,
	"shelf_grocery": 1.8, "shelf_hardware": 1.8, "safe": 1.0, "tall_clock": 2.0, "slot_machine_bell": 1.5,
	"slot_machine_owl": 1.5, "slot_machine_star": 1.5, "coat_rack": 1.7, "cue_rack": 1.6, "column": 3.0,
	"flag_stand": 2.0, "crate_stack": 1.3, "freight_crates": 1.3, "palm": 1.5, "mailboxes": 1.4, "radiator": 0.7,
	# the street
	"barrel": 0.9, "barricade": 0.9, "boxcar": 3.5, "call_box": 1.3, "crate": 0.6, "crates": 0.9, "gas_pump": 1.6,
	"hedge": 0.9, "hydrant": 0.7, "mailbox": 1.1, "newsstand": 1.7, "pushcart": 1.0, "stall_a": 1.8, "stall_b": 1.8,
	"trash_can": 0.85, "truck": 2.4, "truck_b": 2.4, "fountain": 0.9, "taxi_sign": 1.8, "barber_pole": 2.0,
	"el_column": 5.0, "packard": 1.5, "car_wreck": 1.3, "food_cart": 1.2,
}

## Off: the figures drawn as the world orders them (the review shots' "before").
static var enabled := true
## (Good Night) What the camera shows now (world), set by the game each frame: a figure further than
## OFF_VIEW outside it needs no depth (nobody sees it); empty = every figure everywhere.
static var view := Rect2()
const OFF_VIEW := 120.0
static var _objects := {}  # Vector2i -> Array of {sprite, rect, cut}
static var _buildings := {}  # Vector2i -> Array of Rect2 (world)


# ------------------------------------------------------------------ registering

## `s` (a sprite of `logical`, e.g. "interiors/desk") may stand in front of people.
static func add_object(s: Sprite2D, logical: String) -> void:
	var h: float = HEIGHTS.get(logical.get_file(), 0.0)
	if h <= 0.0:
		return
	var entry := {"sprite": s, "cut": h * PX_PER_M}
	s.tree_entered.connect(func() -> void: _enter(entry))
	s.tree_exiting.connect(func() -> void: _leave(_objects, entry, entry.get("rect", Rect2())))
	if s.is_inside_tree():
		_enter(entry)


## A building's footprint (`rect` in the coordinates of `owner`'s parent).
static func add_building(owner: Node2D, rect: Rect2) -> void:
	var entry := {"local": rect}
	var enter := func() -> void:
		var parent := owner.get_parent() as Node2D
		entry.rect = (parent.global_transform if parent != null else Transform2D.IDENTITY) * rect
		_put(_buildings, entry.rect, entry)
	owner.tree_entered.connect(enter)
	owner.tree_exiting.connect(func() -> void: _leave(_buildings, entry, entry.get("rect", Rect2())))
	if owner.is_inside_tree():
		enter.call()


static func _enter(entry: Dictionary) -> void:
	var s: Sprite2D = entry.sprite
	entry.rect = s.global_transform * s.get_rect()
	_put(_objects, entry.rect, entry)


static func _put(grid: Dictionary, r: Rect2, entry: Dictionary) -> void:
	for c in _cells(r):
		if not grid.has(c):
			grid[c] = []
		grid[c].append(entry)


static func _leave(grid: Dictionary, entry: Dictionary, r: Rect2) -> void:
	for c in _cells(r):
		if grid.has(c):
			grid[c].erase(entry)
			if grid[c].is_empty():
				grid.erase(c)


static func _cells(r: Rect2) -> Array:
	var out := []
	var a := Vector2i((r.position / CELL).floor())
	var b := Vector2i((r.end / CELL).floor())
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			out.append(Vector2i(x, y))
	return out


static func _near(grid: Dictionary, r: Rect2) -> Array:
	var out := []
	for c in _cells(r):
		for e in grid.get(c, []):
			if not e in out:
				out.append(e)
	return out


# ------------------------------------------------------------------ on a figure

## The ground rect a standing figure covers on the screen (world px).
static func figure_rect(feet: Vector2, k: float) -> Rect2:
	return Rect2(feet + Vector2(-HALF_WIDTH, -UP) * k, Vector2(HALF_WIDTH * 2.0, UP + DOWN) * k)


## The objects in front of a figure standing at `feet`: [{sprite, cut}] (cut: world y above which
## the object no longer hides the figure). Not the seat under someone sitting.
static func in_front(feet: Vector2, k: float, seated: bool) -> Array:
	var fig := figure_rect(feet, k)
	var out := []
	if not enabled:
		return out
	for e in _near(_objects, fig):
		var s: Sprite2D = e.sprite
		var r: Rect2 = e.rect
		if not is_instance_valid(s) or not s.is_visible_in_tree() or not r.intersects(fig):
			continue
		if r.get_center().y <= feet.y:
			continue  # mostly behind the feet (a desk sat at from the near side, a counter leant on)
		if seated and r.get_center().distance_to(feet) < 12.0:
			continue  # the seat under him (and a table's edge he sits at is in front of him anyway)
		var cut: float = feet.y - float(e.cut)
		if cut >= fig.end.y:
			continue
		out.append({"sprite": s, "cut": cut})
	return out


## True when a figure at `feet` stands in front of the south face of a building it overlaps, in
## the upper half of the view (`view_mid_y`: the camera's middle), outdoors.
static func before_a_front(feet: Vector2, k: float, view_mid_y: float) -> bool:
	if not enabled:
		return false
	var fig := figure_rect(feet, k)
	var near := _near(_buildings, fig)
	for e in near:
		if (e.rect as Rect2).has_point(feet):
			return false  # inside (a room): the rooms draw their own way
	for e in near:
		var r: Rect2 = e.rect
		if r.end.y <= feet.y + 1.0 and r.end.y < view_mid_y and r.intersects(fig) \
				and r.end.y > fig.position.y:
			return true
	return false


## Draws the objects in front of `w`'s figure over it: a copy of each, cut to the part in front
## (below its height) where the figure is, drawn just above the figure. Over the object itself the
## copy is the same picture, so only the figure is covered. `found` from in_front; the copies are
## reused.
static func cover(w: Walker, found: Array, copies: Array, k: float) -> void:
	while copies.size() < found.size():
		var c := Sprite2D.new()
		c.name = "InFront"
		w.add_child(c)
		copies.append(c)
	var inv := w.global_transform.affine_inverse()
	var fig := figure_rect(w.global_position, k)
	for i in copies.size():
		var c: Sprite2D = copies[i]
		if i >= found.size():
			c.visible = false
			continue
		var o: Sprite2D = found[i].sprite
		c.texture = o.texture
		c.light_mask = o.light_mask
		c.material = o.material
		c.modulate = o.modulate
		c.transform = inv * o.global_transform
		var cut := float(found[i].cut)
		c.visible = _crop(c, o, Rect2(fig.position.x, cut, fig.size.x, fig.end.y - cut))
		w.move_child(c, -1)  # after the figure
	# the soft shadow at the feet goes under the furniture meanwhile (it would be cut off on it)
	for n in w.get_children():
		if n is Sprite2D and n != w.sprite and (n as Sprite2D).texture == SoftShadow.texture():
			n.z_as_relative = found.is_empty()
			n.z_index = 0 if found.is_empty() else Layers.Z_PROP - 1


## Shows only the part of `o` inside `area` (world px) on its copy `c`: a region of its texture.
## Only for things square to the street (turned by a right angle or not at all); false: nothing.
static func _crop(c: Sprite2D, o: Sprite2D, area: Rect2) -> bool:
	var g := o.global_transform
	var x := g.x.normalized()
	if absf(x.x) < 0.999 and absf(x.y) < 0.999:
		return false
	var r := o.get_rect()  # o's own space is in texture px
	var keep := (g.affine_inverse() * area).intersection(r)
	if keep.size.x <= 0.5 or keep.size.y <= 0.5:
		return false
	c.centered = true
	c.region_enabled = true
	c.region_rect = Rect2(keep.position - r.position, keep.size)
	c.offset = keep.get_center()
	return true
