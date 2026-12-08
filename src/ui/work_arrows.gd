class_name WorkArrows
extends Control
## M015: for work Danny knows he has to do, somewhere out of view: a small
## brass chevron at the edge of the screen pointing the way, with a word of
## what is there - no more than a few at once, the nearest, and only within a
## couple of districts' reach. Suspected work gets none (its mark waits to be
## come upon). Presentation only; WorkMarkers draws the marks in the street.
## M016: the job Danny follows always has its arrow, at any distance and
## before the others, edged in red pencil.

## Arrows only for marks this near (world px), at most MAX of them.
const RANGE := 3200.0
const MAX := 3
## How far in from the screen's edge (px), and the size of a chevron.
const INSET := 30.0
const CHEVRON := 9.0
const BRASS := Color(0.93, 0.74, 0.42)
const INK := Color(0.08, 0.06, 0.04)
const PENCIL := Color(0.72, 0.2, 0.16)

## [{pos, label, sure}] (world), set by the game.
var marks: Array = []
var shown := true
## Where Danny is (world), and the district he is in (Good Night: an arrow to work in another
## district says which).
var focus := Vector2.ZERO
var here := ""
## What is on screen now: [{at (screen), dir, label}] (tests read it).
var arrows: Array = []
var _font: Font
var _time := 0.0


func setup(font: Font) -> void:
	name = "WorkArrows"
	_font = font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_time += delta
	arrows = []
	if shown:
		arrows = place(marks, focus, get_viewport().get_canvas_transform(), get_viewport_rect().size, here)
	queue_redraw()


## The arrows for `marks` seen through `view` (world to screen) on a screen of `screen_size`.
## `p_here`: the district Danny is in; a mark in another names its district ("away").
static func place(p_marks: Array, p_focus: Vector2, view: Transform2D, screen_size: Vector2, p_here := "") -> Array:
	var near := []
	for m in p_marks:
		var tracked := bool(m.get("tracked", false))
		if not bool(m.sure) and not tracked:
			continue
		var d := p_focus.distance_to(m.pos)
		if d > RANGE and not tracked:
			continue
		var s: Vector2 = view * (m.pos as Vector2)
		if Rect2(Vector2.ZERO, screen_size).grow(-INSET * 0.5).has_point(s):
			continue  # in view: its mark in the street says it
		var away := ""
		if p_here != "" and String(m.get("district", "")) not in ["", p_here]:
			away = String(m.get("district_name", ""))
		near.append({"d": -1.0 if tracked else d, "screen": s, "label": m.label, "tracked": tracked, "away": away})
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.d) < float(b.d))
	var out := []
	var centre := screen_size * 0.5
	for n in near.slice(0, MAX):
		var dir := ((n.screen as Vector2) - centre).normalized()
		var half := centre - Vector2(INSET, INSET)
		var t := minf(absf(half.x / dir.x) if dir.x != 0.0 else INF, absf(half.y / dir.y) if dir.y != 0.0 else INF)
		out.append({"at": centre + dir * t, "dir": dir, "label": n.label, "tracked": n.tracked, "away": n.away})
	return out


func _draw() -> void:
	for a in arrows:
		var at: Vector2 = a.at
		var dir: Vector2 = a.dir
		var tracked := bool(a.get("tracked", false))
		# Good Night: the job he follows a size larger and breathing a little, the others still
		var k := 1.35 + 0.12 * sin(_time * 3.2) if tracked else 1.0
		var side := dir.orthogonal() * CHEVRON * 0.75 * k
		var tip := at + dir * CHEVRON * k
		var pts := PackedVector2Array([tip, at - dir * CHEVRON * 0.4 * k + side, at, at - dir * CHEVRON * 0.4 * k - side])
		draw_colored_polygon(pts, Color(BRASS, 0.95 if tracked else 0.75))
		pts.append(tip)
		draw_polyline(pts, PENCIL if tracked else Color(INK, 0.8), 2.0 if tracked else 1.2)
		if _font == null:
			continue
		var lines := [String(a.label)]
		if String(a.get("away", "")) != "":
			lines.append("in " + String(a.away))
		var size := 13 if tracked else 12
		var w := 0.0
		for i in lines.size():
			w = maxf(w, _font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size if i == 0 else 11).x)
		var h := 15.0 * lines.size()
		# the words on the screen's side of the chevron, kept on the screen
		var box := Rect2(at - dir * (26.0 + h * 0.5 * absf(dir.y)) - Vector2(w * 0.5, h * 0.5), Vector2(w, h))
		var screen := get_viewport_rect().size
		box.position.x = clampf(box.position.x, 6.0, maxf(6.0, screen.x - w - 6.0))
		box.position.y = clampf(box.position.y, 6.0, maxf(6.0, screen.y - h - 6.0))
		draw_rect(box.grow_individual(5, 2, 5, 3), Color(INK, 0.55 if tracked else 0.4))
		if tracked:
			draw_rect(box.grow_individual(5, 2, 5, 3), Color(PENCIL, 0.8), false, 1.0)
		for i in lines.size():
			var fs := size if i == 0 else 11
			var lw := _font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var p := Vector2(box.position.x + (w - lw) * 0.5, box.position.y + 12.0 + 15.0 * i)
			draw_string(_font, p + Vector2(1, 1), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK, 0.8))
			draw_string(_font, p, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(BRASS, 0.95 if tracked else 0.8) if i == 0 else Color(0.85, 0.8, 0.7, 0.85))
