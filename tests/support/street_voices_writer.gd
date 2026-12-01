extends SceneTree
## Writes docs/STREET_VOICES.md - every line of the street's short exchanges
## (ExchangeBook), with its stable id, who says it, the delivery note and where
## a recording of it would go:
##   godot --headless --path . -s tests/support/street_voices_writer.gd
## tests/unit/test_street_voices_doc.gd checks the file stays in step.

const OUT := "res://docs/STREET_VOICES.md"
const KIND_TEXT := {
	"about": "two passers-by about Danny as he goes by",
	"greet": "somebody says good evening to Danny, and he answers",
	"pair": "two strangers about the night",
	"work": "two working men about the job",
	"shop": "a remark by an open door",
	"cop": "the beat cop to Danny, and his answer",
}


func _initialize() -> void:
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(render())
	f.close()
	print("wrote ", OUT)
	quit()


static func render() -> String:
	var out: Array[String] = []
	out.append("# The street's voices - recording opportunities")
	out.append("")
	out.append("Generated from `src/social/exchange_book.gd` by `tests/support/street_voices_writer.gd`; do not edit by hand.")
	out.append("")
	out.append("The street's short exchanges (M016) are shown as words over the speakers' heads. Each line has a stable")
	out.append("id and a place for a recording: put a file at `custom/audio/<voice>.ogg` (or `.wav`, `.mp3`) next to")
	out.append("the game, or in the project, and that line plays it from where the speaker stands (the Voice level),")
	out.append("from the next start; the words still show. None ship - a missing file changes nothing. Speakers: `a`")
	out.append("and `b` are the people of the exchange (any passer-by, regular, worker or copper it fits), `danny` is")
	out.append("Danny Mercer. Keep a line short and dry; the delivery note is guidance for the performance, never")
	out.append("shown in the game.")
	out.append("")
	var lines := ExchangeBook.all_lines()
	out.append("%d exchanges, %d lines." % [ExchangeBook.EXCHANGES.size(), lines.size()])
	out.append("")
	var kind := ""
	var all: Array = ExchangeBook.EXCHANGES
	for k in all.size():
		var e: Dictionary = all[k]
		if e.kind != kind:
			kind = e.kind
			out.append("## %s - %s" % [kind, KIND_TEXT.get(kind, "")])
			out.append("")
			out.append("| Line | Speaker | Words | Delivery | Recording |")
			out.append("| --- | --- | --- | --- | --- |")
		var cond: Array[String] = []
		cond.append(String(e.group))
		if e.has("moods"):
			cond.append("mood " + "/".join(e.moods))
		if e.has("districts"):
			cond.append("in " + "/".join(e.districts))
		if e.has("from"):
			cond.append("from %s" % _clock(float(e.from)))
		if e.has("until"):
			cond.append("until %s" % _clock(float(e.until)))
		if e.get("rain", false):
			cond.append("in the rain")
		for i in (e.lines as Array).size():
			var l: Array = e.lines[i]
			var first := "**%s/%d** (%s)" % [e.id, i + 1, ", ".join(cond)] if i == 0 else "%s/%d" % [e.id, i + 1]
			out.append("| %s | %s | %s | %s | `%s` |" % [first, l[0], String(l[1]).replace("|", "/"), l[2], ExchangeBook.voice_of(e.id, i)])
		if k == all.size() - 1 or all[k + 1].kind != kind:
			out.append("")
	return "\n".join(out)


static func _clock(minute: float) -> String:
	var m := int(minute) % (24 * 60)
	var h := m / 60
	return "%d:%02d %s" % [12 if h % 12 == 0 else h % 12, m % 60, "am" if h < 12 else "pm"]
