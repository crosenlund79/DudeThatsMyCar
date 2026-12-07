class_name Appearances
extends RefCounted
## Which 3D-baked appearance (assets/graphics/people/, tools/character_baker/) a person is drawn
## in: by who they are where the game knows them (a named person's id), otherwise by the painted
## look they were made with, one of a few variants picked steadily for each person.
## Extend by adding an appearance to the baker and naming it here.

## Every baked appearance, and the sheets it has besides its own (and its "_down").
const ALL := {
	"mercer": ["aim", "tommy"], "cop": ["aim"], "lefty": ["aim"], "hood_a": ["aim"], "hood_b": ["aim"],
	"worker_a": [], "worker_b": [], "worker_c": [],
	"gent_a": [], "gent_b": [], "gent_c": [],
	"clerk_a": [], "clerk_b": [],
	"lady_a": [], "lady_b": [], "lady_c": [],
	"evening_a": [], "evening_b": [],
	"bartender": [], "boss": [], "whitecoat": [], "grocer": [], "croupier": [], "politician": [], "fireman": [],
	"boy_a": [], "boy_b": [], "girl_a": [],  # Streets Alive: children
}

## A painted look -> the appearances that may stand in for it (one picked per person).
const BY_LOOK := {
	"characters/gangster": ["mercer"],
	"characters/gangster_armed": ["mercer"],
	"characters/police": ["cop"],
	"characters/police_armed": ["cop"],
	# armed strangers (the M020R drivers who pull a gun): never Lefty's own suit
	"characters/rival": ["hood_a", "hood_b"],
	"characters/rival_armed": ["hood_a", "hood_b"],
	"characters/worker": ["worker_a", "worker_b", "worker_c"],
	"characters/patron_man": ["gent_a", "gent_b", "gent_c"],
	"characters/clerk": ["clerk_a", "clerk_b"],
	"characters/lady": ["lady_a", "lady_b", "lady_c"],
	"characters/patron_woman": ["evening_a", "evening_b", "lady_b"],
	"characters/singer": ["evening_b", "evening_a"],
	"characters/bartender": ["bartender"],
	"characters/boss": ["boss"],
	"characters/barber": ["whitecoat"],
	"characters/vet": ["whitecoat"],
	"characters/attendant": ["whitecoat"],
	"characters/grocer": ["grocer"],
	"characters/dutch": ["grocer"],
	"characters/croupier": ["croupier"],
	"characters/dealer": ["clerk_b"],
	"characters/feeney": ["gent_c"],
	"characters/dispatcher": ["clerk_a"],
	"characters/foreman": ["worker_c"],
	"characters/alderman": ["politician"],
	"characters/fireman": ["fireman"],
}

## Named people (their ids in the rooms and the game) -> their own appearance;
## "" keeps the painted sprite (the Bird: her act poses the old sheet frame by frame).
const BY_PERSON := {
	"danny": "mercer",
	"lefty": "lefty",
	"bird": "",
	"rourke": "boss",
	"augie": "bartender", "gus": "bartender",
	"eddie": "clerk_b",
	"lindqvist": "clerk_b",
	"chu": "clerk_a", "irv": "clerk_a", "pratt": "clerk_a", "leon": "clerk_a",
	"sal": "whitecoat", "moe": "whitecoat", "pettibone": "whitecoat",
	"novak": "grocer", "hrabal": "grocer",
	"feld": "gent_c",
	"walt": "worker_c", "red": "worker_a",
	"croupier": "croupier",
	"quilty": "politician",
	"kaz": "hood_b",
	"malloy": "gent_b",
	"pete": "gent_a",
	"nell": "lady_a",
	"odette": "evening_a",
	"lottie": "evening_b",
	"clara": "lady_b",
	"dvorak": "lady_c",
	"ruby": "evening_a",
	"mae": "evening_b",
}


## The appearance for a person made with `look` (`person`: a named person's id, or "";
## `key`: any steady number for this person, to pick among the look's variants).
## "" = none: the painted sprite is kept.
static func pick(look: String, person: String, key: int) -> String:
	if BY_PERSON.has(person):
		return BY_PERSON[person]
	var options: Array = BY_LOOK.get(look, [])
	if options.is_empty():
		return ""
	return options[posmod(key, options.size())]


static func has_sheet(id: String, kind: String) -> bool:
	return kind in ALL.get(id, [])
