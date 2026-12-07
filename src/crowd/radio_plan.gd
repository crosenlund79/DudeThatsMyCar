class_name RadioPlan
extends RefCounted
## Streets Alive: what is on the radio at a minute of the day (pure). One made-up
## station, WCLQ, on the air from six in the morning to one at night, as most
## stations were in 1932; each hour the same shape: the news on the hour, music,
## a sponsor's word, the ball scores in the afternoon or a serial in the evening,
## the weather at a quarter to. The words are written for the captions; a
## recording of a programme, if the user ever supplies one, goes under
## `radio/<kind>` (numbered variations allowed) and nothing else needs changing.
## Until then a radio plays the user's own "radio playing" recordings, when there
## are any, under whatever programme is on.

const STATION := "WCLQ"
## On the air (minutes of the day, 0..1439): six in the morning to one at night.
const ON_AIR := Vector2(360.0, 60.0)
const KINDS := ["news", "music", "commercial", "sports", "serial", "weather", "signoff"]

## Minute within the hour -> programme. Sports in the afternoon, the serial in the evening.
const HOUR := [[0, "news"], [5, "music"], [15, "commercial"], [18, "feature"], [30, "music"], [44, "weather"],
	[47, "commercial"], [49, "music"]]

const NEWS := [
	"WCLQ news. Congress argues the relief bill into another week.",
	"The Reconstruction Finance Corporation lends another hundred millions to the banks.",
	"Another bank on the South Side closes its doors. Depositors are asked to keep calm.",
	"Federal men pour forty barrels of beer into a West Side sewer.",
	"The Democrats will hold their national convention here in Chicago this summer.",
	"Work goes on at the Century of Progress grounds on the lakefront.",
	"City employees will be paid in scrip again this month, the Council says.",
	"A warehouse fire on Goose Island. No one hurt.",
	"Police ask anyone who saw a green sedan on Halsted Street last night to come forward.",
	"The Mayor promises the streetcar fares will not go up. Not this year.",
]
const MUSIC := [
	"...and now, from the Lakeshore Ballroom, the house orchestra with a foxtrot.",
	"A sweet one for the folks at home - the Melody Men.",
	"Dance music until midnight, coming to you from the Hotel Belvedere.",
	"Requested by Mrs. Ida Brandt of Cicero, for her husband Walter.",
	"The organ at the Paramount, playing you into the evening.",
	"A waltz, slow and easy, from the Starlight Room.",
]
const COMMERCIALS := [
	"Ask your grocer for Golden Crust bread - five cents the loaf, and baked this morning.",
	"Halvorsen's Tonic, for that tired feeling. At every good druggist.",
	"Keep your feet dry this winter with Stout-Tred rubbers.",
	"Dr. Pell's tooth powder - the smile that gets the job.",
	"Buy now at Weisskopf's - furniture on easy terms, a dollar down.",
	"Coal for the long winter? Call Kessler Coal, Monroe four-four-one-two.",
]
const SPORTS := [
	"From Wrigley Field: Cubs four, Cardinals two, in the seventh.",
	"White Sox drop another one at Comiskey. Six to one.",
	"Tonight at the Coliseum: eight rounds, middleweights. Ringside seats one dollar.",
	"The Cubs' Charlie Grimm says the club is a pennant club. We'll see.",
	"Hawthorne results: Lucky Penny pays nine to two in the fourth.",
]
const SERIALS := [
	"And now - another thrilling episode of The Harbor Patrol!",
	"Last week we left Inspector Kane trapped in the cold-storage plant...",
	"The Brennan Family - the story of an ordinary Chicago household.",
	"Ladies and gentlemen, Uncle Ned and his Mystery Hour!",
	"The Lone Hawk rides again! Brought to you by Golden Crust bread.",
]
const WEATHER := {
	"clear": ["The weather: fair and cool tonight, winds light off the lake.", "Fair tomorrow, a little warmer."],
	"rain": ["The weather: rain tonight, heavy at times. Watch the viaducts.", "Showers continuing, clearing by noon."],
	"fog": ["The weather: fog along the river and the lakefront. Drive careful.", "Fog tonight, lifting by morning."],
	"rain_fog": ["The weather: rain and fog tonight. Not a night to be out.", "Wet and murky until morning."],
}
const SIGNOFF := ["WCLQ, Chicago, signing off. Good night, and God bless.", "That's all from WCLQ. Good night, Chicago."]


## Whether the station is on the air at `minute` (any minute; days wrap).
static func on_air(minute: float) -> bool:
	var m := fposmod(minute, 1440.0)
	return m >= ON_AIR.x or m < ON_AIR.y


## The programme on at `minute`: "news", "music", "commercial", "sports",
## "serial", "weather", the "signoff" in the last minutes, or "" off the air.
static func programme(minute: float) -> String:
	if not on_air(minute):
		return ""
	var m := fposmod(minute, 1440.0)
	if m >= ON_AIR.y - 3.0 and m < ON_AIR.y:
		return "signoff"
	var within := int(fposmod(m, 60.0))
	var kind := "music"
	for slot in HOUR:
		if within >= int(slot[0]):
			kind = String(slot[1])
	if kind == "feature":
		var h := int(m / 60.0)
		kind = "sports" if h >= 13 and h < 18 else ("serial" if h >= 18 and h < 22 else "music")
	return kind


## A line for the caption: the programme's own words, picked by `key` (a
## different line each slot), the weather's by the weather now (`weather`:
## clear / rain / fog / rain_fog).
static func line(kind: String, key: int, weather := "clear") -> String:
	var list: Array
	match kind:
		"news":
			list = NEWS
		"music":
			list = MUSIC
		"commercial":
			list = COMMERCIALS
		"sports":
			list = SPORTS
		"serial":
			list = SERIALS
		"weather":
			list = WEATHER.get(weather, WEATHER.clear)
		"signoff":
			list = SIGNOFF
		_:
			return ""
	return String(list[posmod(key, list.size())])


## The slot a minute falls in (changes when the programme does): seeds the line.
static func slot(minute: float) -> int:
	var m := fposmod(minute, 1440.0)
	var within := int(fposmod(m, 60.0))
	var start := 0
	for s in HOUR:
		if within >= int(s[0]):
			start = int(s[0])
	return int(m / 60.0) * 60 + start


## The weather word for a Weather's state name.
static func weather_word(state_name: String) -> String:
	var s := state_name.to_lower()
	if "rain" in s and "fog" in s:
		return "rain_fog"
	if "rain" in s or "downpour" in s:
		return "rain"
	if "fog" in s:
		return "fog"
	return "clear"
