class_name Casework
extends RefCounted
## M015: the game side of Danny's case sheets (Casebook): twice a second the
## sheets are drawn up again from what he knows, and the work they point to is
## placed - in the street (WorkMarkers: a quiet badge near it), at the edge of
## the view (WorkArrows: known work out of sight), on the minimap and on the
## city map. A mark inside a room is shown at the person in it while Danny is
## in that room, at the room's street door otherwise. The player can switch
## the street marks and arrows off (the Notebook page; kept with the other
## preferences); the maps keep theirs.
##
## M016: the Journal. Each mark says what kind of work it is ("active" -
## under way; "available" - on offer, or a hunch when not sure), and marks of
## several cases at one place are drawn as one (the most pressing kind, their
## words together), so a door never wears a stack of them. One case can be
## tracked - the job Danny has chosen to follow: its mark is drawn apart and
## seen from further off, its arrow shows at any distance, the city map rings
## it, and the route guidance (M016.6) leads to it (`target`). Tracking ends
## by itself when the case is settled or no longer points anywhere. Saved with
## the game (the "journal" section).

const EVERY := 0.5
const PREF := "work_markers"

var game: Game
var markers: WorkMarkers
## The sheets as last drawn up, and their marks placed: [{pos, label, sure,
## case, case_id, kind, tracked, at, case_ids (every case the mark stands for)}].
var sheets: Array = []
var marks: Array = []
## M016: the id of the case Danny follows ("" none).
var tracked := ""
var _left := 0.0


func _init(p_game: Game) -> void:
	game = p_game


## The street layer (made by the game's composition root).
func attach(p_markers: WorkMarkers) -> void:
	markers = p_markers


func shown() -> bool:
	return bool(game.prefs.get_pref(PREF))


func set_shown(on: bool) -> void:
	game.prefs.set_pref(PREF, on)
	refresh()


## Draws the sheets up again now (the menu does, on opening; the clock twice a second).
func refresh() -> void:
	sheets = Casebook.cases(game.rackets, game.clock.minute)
	if tracked != "" and not can_track(tracked):  # M016: settled, or pointing nowhere now
		var was := _title_of(tracked)
		tracked = ""
		if game.hud != null and was != "":
			game.hud.show_notice("Journal: %s - no longer followed." % was)
	marks = place(Casebook.marks(sheets))
	var on := shown()
	if markers != null:
		markers.marks = marks
		markers.shown = on
	var hud := game.hud
	if hud != null:
		if hud.work_arrows != null:
			hud.work_arrows.marks = marks
			hud.work_arrows.shown = on
		if hud.minimap != null:
			hud.minimap.work = marks
		if hud.city_map != null:
			hud.city_map.work = marks
			hud.city_map.work_cases = sheets.filter(func(c: Dictionary) -> bool: return c.status == Casebook.OPEN).map(
				func(c: Dictionary) -> String: return String(c.title))
			hud.city_map.tracked_title = _title_of(tracked)  # M016


## The marks in the world: each at its inside place while Danny is in that room, else at its street place.
## M016: marks at one place merged into one (the tracked case's first, then active work, then available).
func place(raw: Array) -> Array:
	var out := []
	var room := game.interiors.current.id if game.interiors != null and game.interiors.current != null else ""
	# M016: with the route guidance off the followed job's mark is drawn like any other
	var guided := game.route_guide == null or game.route_guide.mode() != "off"
	for m in raw:
		var id := String(m.at)
		var inside := String(m.inside)
		if inside != "" and room != "" and inside.contains("/spot/%s/" % room):
			id = inside
		if not game.locations.has(id):
			continue
		var pos: Vector2 = game.locations.at(id)
		var mark := {"pos": pos, "label": m.label, "sure": m.sure, "case": m.case, "case_id": String(m.get("case_id", "")),
			"kind": String(m.get("kind", Casebook.ACTIVE)), "tracked": guided and tracked != "" and String(m.get("case_id", "")) == tracked,
			"at": id, "case_ids": [String(m.get("case_id", ""))], "district": CityLocations.district_of(id),
			"district_name": _district_name(CityLocations.district_of(id))}
		var same := -1
		for i in out.size():
			if (out[i].pos as Vector2).distance_to(pos) < 4.0:
				same = i
		if same < 0:
			out.append(mark)
			continue
		var first: Dictionary = out[same]
		if _rank(mark) < _rank(first):
			var keep := first
			first = mark
			mark = keep
			out[same] = first
		if String(mark.label) != String(first.label) and not String(first.label).contains(String(mark.label)):
			first.label = "%s · %s" % [first.label, mark.label]
		first.sure = bool(first.sure) or bool(mark.sure)
		(first.case_ids as Array).append_array(mark.case_ids)
	return out


static func _rank(m: Dictionary) -> int:
	if bool(m.tracked):
		return 0
	if String(m.kind) == Casebook.ACTIVE and bool(m.sure):
		return 1
	return 2 if bool(m.sure) else 3


## M016: whether a case can be followed - known to Danny, not settled, pointing somewhere.
func can_track(case_id: String) -> bool:
	for c in sheets:
		if c.id == case_id:
			return c.section != Casebook.COMPLETED and not (c.marks as Array).is_empty()
	return false


## M016: follow a case (true when it can be), or stop following ("").
func track(case_id: String) -> bool:
	if case_id != "" and not can_track(case_id):
		return false
	tracked = case_id
	refresh()
	return true


func _title_of(case_id: String) -> String:
	for c in sheets:
		if c.id == case_id:
			return String(c.title)
	return ""


## M016: where the tracked case points now - its first sure mark (else its
## first), placed as the marks are: {pos, label, case, case_id, at, kind}; {} when nothing is tracked.
func target() -> Dictionary:
	if tracked == "":
		return {}
	var best := {}
	for m in marks:
		if (m.case_ids as Array).has(tracked):
			if best.is_empty() or (bool(m.sure) and not bool(best.sure)):
				best = m
	return best


func to_save() -> Dictionary:
	return {"tracked": tracked} if tracked != "" else {}


func load_saved(d: Dictionary) -> void:
	tracked = String(d.get("tracked", "")) if d.get("tracked", "") is String else ""
	refresh()


func update(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_left = EVERY
		refresh()
	if markers != null:
		var focus := game.player.body().global_position
		markers.update_marks(delta, game.camera.eye(), game.camera.eye_height(), focus)
	if game.hud != null and game.hud.work_arrows != null:
		game.hud.work_arrows.focus = game.player.body().global_position
		# (Good Night: the arrow says which district a job lies in when it is not this one)
		game.hud.work_arrows.here = game.world.district_at(game.hud.work_arrows.focus) if game.world != null else ""


## The name a district goes by ("" if unknown).
func _district_name(d: String) -> String:
	if game.world == null or not game.world.layouts.has(d):
		return ""
	return String((game.world.layouts[d] as DistrictLayout).name)
