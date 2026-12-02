class_name Travel
extends JobDirector
## M016: the cab stands in the game. At a stand's TAXI sign (one in every
## district - the ward's on Marlowe Avenue by Wharf Street) E hails the cab waiting at
## the kerb; the city map opens on "where to?" with the places Danny has
## found (TravelNetwork: the stands he has seen, the places with a badge he
## has been near, his flat always, and the job he follows), each with the
## fare and how long it takes. He chooses one; the fare is paid, a moment of
## black, the night moves on by the ride's minutes (NightCycle.pass_minutes:
## the businesses, the incidents, the weather and the jobs with it), the
## district there is built if it is not, and he is set down on the pavement
## outside - never inside anything. His own car stays exactly where he left
## it. The cabbie will not take a man with a gun in his hand or the law on
## his heels, or one who cannot pay; nor will he run past something Danny
## would not want to miss (NightCycle's moments).
##
## Other ways about the city (the El) would be other TravelNetwork methods
## with their own stops; `hail` and `ride` do not change. What he has found
## is saved with the game (the "travel" section).

const EVERY := 1.0
## Found by coming this near (px).
const FIND := 420.0

var game: Game
var network: TravelNetwork
## Place ids Danny has found (TravelNetwork.places).
var found := {}
## The stand he hailed the cab at while the map asks where to ({} none).
var hailed := {}
var stats := {"rides": 0, "minutes": 0.0, "fares": 0}
var _left := 0.0


func _init(p_game: Game) -> void:
	game = p_game


func id() -> String:
	return "travel"


func setup() -> void:
	network = TravelNetwork.new(game.world.layouts.values() if game.world != null else [game.layout])
	_found_home()


func _found_home() -> void:
	for pid in network.places:
		if network.places[pid].kind == "home":
			found[pid] = true


## Once a second while the night runs: the places Danny comes near are found.
func clock(_minute: float, delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = EVERY
	discover(game.player.body().global_position if game.player != null else Vector2.INF)


func discover(p: Vector2) -> void:
	if p == Vector2.INF or network == null:
		return
	for pid in network.near(p, FIND):
		found[pid] = true


## The cab stand's sign within reach of p (on foot): a spot to hail the cab ({} none).
func spot_at(p: Vector2) -> Dictionary:
	if network == null:
		return {}
	var s := network.stand_near(p)
	if s.is_empty():
		return {}
	return {"id": "taxi", "stand": s, "prompt": "Take a cab", "pos": s.pos}


## Why the cabbie will not take him now ("" if he will).
func refusal() -> String:
	var walker := game.walker
	if walker != null and walker.gun != null and walker.gun.is_drawn():
		return "The cabbie takes one look at the gun and locks his door. Put it away first."
	if game.police != null and game.police.officers().any(func(o: PoliceOfficer) -> bool: return o.brain.is_hunting()):
		return "\"Not with a copper on your heels, pal.\" The cabbie looks the other way."
	if game.rackets.money < int(TravelNetwork.METHODS.cab.flag):
		return "You haven't the price of a cab."
	return ""


## E at a stand: the cab, if the cabbie will - the city map asks where to.
func hail(s: Dictionary) -> void:
	discover(s.stand.pos)
	var no := refusal()
	if no != "":
		game.hud.show_notice(no)
		return
	var options := destinations(s.stand.pos)
	if options.is_empty():
		game.hud.show_notice("\"Where to?\" You don't know the city well enough yet to say.")
		return
	hailed = s.stand
	game.modals.show_map(true)
	game.hud.city_map.offer(options)


## Where he could be taken from `from`: the places he has found, and the job he follows.
func destinations(from: Vector2) -> Array:
	var out := network.destinations(from, found)
	var t: Dictionary = game.casework.target() if game.casework != null else {}
	if not t.is_empty() and (t.pos as Vector2).distance_to(from) >= TravelNetwork.TOO_NEAR:
		var l: DistrictLayout = game.world.layout_at(t.pos)
		if l != null and TravelNetwork.safe(l, t.pos):
			var trip := TravelNetwork.trip(from, t.pos)
			out.push_front({"id": "job", "label": "The job you follow: %s" % t.label, "district": l.id, "pos": t.pos,
				"arrive": t.pos, "kind": "job", "minutes": trip.minutes, "fare": trip.fare})
	return out


## The map was shut without a choice.
func cancelled() -> void:
	hailed = {}


## The ride to the place with this id (from the stand hailed). Returns true when taken.
func ride(dest_id: String) -> bool:
	if hailed.is_empty():
		return false
	var from: Vector2 = hailed.pos
	var dest := {}
	for d in destinations(from):
		if d.id == dest_id:
			dest = d
	hailed = {}
	if dest.is_empty():
		return false
	var night := game.night
	if night.next_moment() - game.clock.minute < float(dest.minutes) + 1.0:
		game.hud.show_notice("Better not - not now. Something's about to happen you'd want to see.")
		return false
	if game.rackets.money < int(dest.fare):
		game.hud.show_notice("The fare's %s. You haven't got it." % Rackets.dollars(int(dest.fare)))
		return false
	game.rackets.money -= int(dest.fare)
	game.hud.black_card("THE CAB\n%s\n\n%d minutes, %s." % [String(dest.label), roundi(float(dest.minutes)), Rackets.dollars(int(dest.fare))], 2.2)
	night.pass_minutes(float(dest.minutes))
	var district := String(dest.district)
	if game.world != null and not game.world.is_ready(district):
		game.world.load_now(district)
	var walker := game.walker
	var arrive: Vector2 = dest.arrive
	walker.place(arrive, (arrive - (dest.pos as Vector2)).angle() + PI if (arrive - (dest.pos as Vector2)).length() > 1.0 else walker.model.facing)
	game.interiors.update_player(arrive)
	game.camera.snap_to(walker)
	game.soundscape.play("places/door", -14.0)  # the cab's door
	if game.zone_audio != null:
		game.zone_audio.cue("cab_away", arrive)  # M016.9: the cab pulling away (if somebody has recorded it)
	game.hud.show_notice("The cab sets you down: %s. %s." % [String(dest.label), Rackets.dollars(int(dest.fare))])
	stats.rides += 1
	stats.minutes += float(dest.minutes)
	stats.fares += int(dest.fare)
	discover(arrive)
	return true


func to_save() -> Dictionary:
	var ids := found.keys()
	ids.sort()
	return {"found": ids}


func load_saved(d: Dictionary) -> void:
	if network == null:
		return
	var ids: Variant = d.get("found", [])
	if ids is Array:
		for pid in ids:
			if pid is String and network.places.has(pid):
				found[pid] = true
	_found_home()


func release() -> void:
	hailed = {}
