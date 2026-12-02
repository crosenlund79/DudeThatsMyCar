class_name AudioLayers
extends RefCounted
## Soundscape Preparation: the game's sound as layers, for listening tests
## (the developer tools' Audio Debug). Any layer can be muted, or heard alone
## ("solo") with the others silent, for a while; nothing is saved, and `clear`
## gives the normal mix back. The players of a layer add `db(layer)` to their
## own level - 0 dB normally, silence when the layer is muted or others are
## heard alone - so the game's mix (its glides, ducking, the volume settings)
## carries on underneath and comes back exactly as it was. Two layers are
## whole volume levels (the Effects level, Danny's car on the Engine level):
## AudioDebug mutes those buses, together with the player's own settings.
## Pure.

const SILENT_DB := -80.0
## [id, name, what is in it], in the order the tools list them.
const LAYERS := [
	["music", "Music", "the Copper Owl's song, the record scratch, the Paradise's band"],
	["club_room", "The club's room", "the Copper Owl's crowd, in the club and through its walls"],
	["street_beds", "Street beds", "the street's, the alleys' and the river's beds"],
	["weather", "Weather", "the rain, the downpour, thunder"],
	["zone_beds", "Zone beds", "the zones' beds (M016 hooks: residential, commercial, industrial, waterfront, nightlife, railway)"],
	["room_beds", "Room beds", "an ordinary room's bed (M016 hooks: a business, a home)"],
	["back_rooms", "Back rooms", "the Copper Owl's back rooms' bed and the odd sounds of a room"],
	["zone_oneshots", "Zone one-shots", "the zones' one-shots now and then (M016 hooks: a dog, a shutter, a tug...)"],
	["distant", "Distant one-shots", "a horn streets away, a tug's whistle on the river, a clatter in an alley"],
	["traffic", "Traffic and the El", "the passing cars' engines, the El over Canal Market"],
	["street_voices", "Street voices", "the street's short exchanges, where recorded (M016 hooks)"],
	["voices", "Recorded voices", "the people's recorded lines, the opening, the card players' taunts"],
	["cues", "Event cues", "the cab pulling away, a light switch, the Journal, arrived (M016 hooks; on the Effects level)"],
	["effects", "Effects level", "everything else on the Effects level: doors, deals, guns, fights, the tables, sirens, fire"],
	["engine", "Danny's car", "the Engine level: his car's engine and its load"],
]
## The layers that are a whole bus (their players are not gated one by one).
const BUS_LAYERS := {"effects": "Effects", "engine": "Engine"}
## Player layers whose players sit on a bus layer's bus: soloing one keeps that bus open.
const ON_BUS := {"cues": "effects"}

var muted := {}
var solo := {}


static func ids() -> Array:
	return LAYERS.map(func(l: Array) -> String: return l[0])


static func name_of(id: String) -> String:
	for l in LAYERS:
		if l[0] == id:
			return l[1]
	return id


static func what_of(id: String) -> String:
	for l in LAYERS:
		if l[0] == id:
			return l[2]
	return ""


static func is_layer(id: String) -> bool:
	return ids().has(id)


func is_normal() -> bool:
	return muted.is_empty() and solo.is_empty()


## Whether a layer is heard now (not muted; nothing else heard alone).
func audible(id: String) -> bool:
	if not solo.is_empty() and not solo.has(id):
		return false
	return not muted.has(id)


## What a layer's players add to their level: 0 dB, or silence.
func db(id: String) -> float:
	return 0.0 if audible(id) else SILENT_DB


## The same with no layers given (players made outside the game, in tests): 0 dB.
static func gain(layers: AudioLayers, id: String) -> float:
	return 0.0 if layers == null else layers.db(id)


## Whether a bus layer's bus is to be muted: the layer is not heard, and no
## layer heard alone lives on that bus (an event cue on the Effects level).
func bus_muted(bus_layer: String) -> bool:
	if audible(bus_layer):
		return false
	for l in ON_BUS:
		if ON_BUS[l] == bus_layer and solo.has(l) and not muted.has(l):
			return false
	return true


## Mutes a layer, or lets it be heard again. Returns whether it is muted now.
func toggle_mute(id: String) -> bool:
	if muted.has(id):
		muted.erase(id)
		return false
	muted[id] = true
	return true


## Hears a layer alone, or (when it is the only one heard alone) everything again.
## Returns whether it is heard alone now.
func toggle_solo(id: String) -> bool:
	if solo.has(id) and solo.size() == 1:
		solo.clear()
		return false
	solo = {id: true}
	muted.erase(id)
	return true


## Adds a layer to those heard alone (several at once).
func add_solo(id: String) -> void:
	solo[id] = true
	muted.erase(id)


func clear() -> void:
	muted.clear()
	solo.clear()


## The state in words: "the normal mix", or what is muted and what is heard alone.
func describe() -> String:
	if is_normal():
		return "the normal mix"
	var parts := []
	if not solo.is_empty():
		parts.append("heard alone: " + ", ".join(_names(solo)))
	if not muted.is_empty():
		parts.append("muted: " + ", ".join(_names(muted)))
	return "; ".join(parts)


static func _names(d: Dictionary) -> Array:
	var out := []
	for id in ids():
		if d.has(id):
			out.append(name_of(id))
	return out
