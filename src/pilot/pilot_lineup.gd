class_name PilotLineup
extends Node2D
## Character pilot: the cast lined up in the street for comparison - in one row along the
## pavement, a group for each person (Mercer, a working man, a patrolman, a woman), in each
## group the five looks: the painted sprites the game has now, the baked 3D figure straight
## down (turned like the old ones), and the tilted baked figure at 100 %, 115 % and 130 %. All of them do the same thing at once (MODES): turn on
## the spot, walk, hold the gun out, face the camera, or the four in turn. Scenery only: no
## collision, nothing saved.

const PEOPLE: Array[String] = ["mercer", "man", "cop", "woman"]
const OLD := {"mercer": ["characters/gangster", "characters/gangster_armed"], "man": ["characters/worker", ""],
	"cop": ["characters/police", "characters/police_armed"], "woman": ["characters/lady", ""]}
const COLUMNS: Array[String] = ["painted", "3D flat", "3D 100%", "3D 115%", "3D 130%"]
const NAMES: Array[String] = ["Mercer", "working man", "patrolman", "woman"]
## One row along the pavement: a group of the five looks for each person.
const DX := 40.0
const GROUP := 4.0 * DX + 72.0
const MODES: Array[String] = ["cycle", "turn", "walk", "aim", "front"]
## World px walked a second while walking on the spot (the game's walking pace).
const PACE := 108.0
const PISTOL_RULES := preload("res://src/weapons/default_pistol.tres")

var mode := "cycle"
var t := 0.0
## Held at `t` (screenshots).
var paused := false
var _figures: Array = []  # {sprite, look (PilotLook or null), old: [sheet, armed], pistol, who, home}


static func make(resolver: AssetResolver) -> PilotLineup:
	var l := PilotLineup.new()
	l.name = "PilotLineup"
	l.z_index = Layers.Z_ACTOR + 1
	for r in PEOPLE.size():
		var who := PEOPLE[r]
		for c in COLUMNS.size():
			var home := Vector2(r * GROUP + c * DX, 0.0)
			var f := {"who": who, "home": home, "look": null, "pistol": null, "old": []}
			var holder := Node2D.new()
			holder.position = home
			holder.add_to_group(&"m019_noir_keep")
			holder.set_meta(&"noir_size", Vector2(40, 60))
			l.add_child(holder)
			var shadow := Sprite2D.new()
			shadow.texture = SoftShadow.texture()
			shadow.scale = Vector2(42, 28) / Vector2(shadow.texture.get_size()) * (1.0 if c < 3 else PilotLook.SIZES[c - 2])
			shadow.rotation = Shadows.DIR.angle()
			shadow.position = Shadows.DIR * 6.0
			shadow.modulate = Color(1, 1, 1, 0.85)
			holder.add_child(shadow)
			var s := Sprite2D.new()
			holder.add_child(s)
			f.holder = holder
			f.sprite = s
			if c == 0:
				var sheet := resolver.get_texture(OLD[who][0])
				s.texture = sheet
				s.hframes = 5
				s.scale = AssetCatalog.scale_for(sheet, AssetCatalog.display_size(OLD[who][0]) * Vector2(5, 1))
				f.old = [sheet, resolver.get_texture(OLD[who][1]) if OLD[who][1] != "" else null]
				if OLD[who][1] != "":
					var p := Sprite2D.new()
					p.texture = resolver.get_texture("weapons/pistol")
					p.scale = AssetCatalog.scale_for(p.texture, AssetCatalog.display_size("weapons/pistol"))
					p.visible = false
					holder.add_child(p)
					f.pistol = p
			else:
				var look := PilotLook.new(who, c == 1, 1.0 if c <= 2 else PilotLook.SIZES[c - 2])
				look.setup_sprite(s)
				look.noir_keep(holder)
				f.look = look
			l._figures.append(f)
	for r in PEOPLE.size():
		for c in COLUMNS.size():
			l._label(COLUMNS[c], Vector2(r * GROUP + c * DX, -80.0), Color(1.0, 0.93, 0.75))
		l._label(NAMES[r], Vector2(r * GROUP + 2.0 * DX, -94.0), Color(0.85, 0.92, 1.0), 120.0)
	return l


func _label(text: String, at: Vector2, colour: Color, width := 44.0) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 3)
	label.position = at - Vector2(width * 0.5, 0)
	label.size = Vector2(width, 12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.z_index = 50
	add_child(label)


func next_mode() -> String:
	mode = MODES[(MODES.find(mode) + 1) % MODES.size()]
	t = 0.0
	return mode


## What the line-up does at `time` s: [facing, walking, aiming, drift (px from home)].
func program(time: float) -> Array:
	var m := mode
	var local := time
	if m == "cycle":
		var phase := int(time / 6.0) % 4
		m = ["turn", "walk", "aim", "front"][phase]
		local = fmod(time, 6.0)
	match m:
		"turn":
			return [local * TAU / 6.0, false, false, Vector2.ZERO]
		"walk":
			# round a small square, a side every 1.5 s: east, south, west, north
			var side := int(local / 1.5) % 4
			var along := fmod(local, 1.5) / 1.5
			var corners := [Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]
			var at: Vector2 = (corners[side] as Vector2).lerp(corners[(side + 1) % 4], along)
			return [side * PI * 0.5, true, false, at]
		"aim":
			return [0.4 + sin(local * 0.9) * 1.3, false, true, Vector2.ZERO]  # sweeping, mostly across the screen
	return [PI * 0.5, false, false, Vector2.ZERO]  # facing the camera


func _process(delta: float) -> void:
	if not paused:
		t += delta
	var p := program(t)
	var facing: float = p[0]
	var walked := fmod(t * PACE, 960.0) if p[1] else -1.0
	for f in _figures:
		var s: Sprite2D = f.sprite
		var aiming: bool = p[2] and f.who in ["mercer", "cop"]
		(f.holder as Node2D).position = (f.home as Vector2) + (p[3] as Vector2)
		if f.look != null:
			(f.look as PilotLook).show(s, facing, walked, aiming)
		else:
			s.texture = f.old[1] if aiming and f.old[1] != null else f.old[0]
			s.rotation = facing
			s.frame = 1 + int(walked / Walker.STRIDE) % 4 if walked >= 0.0 else 0
			if f.pistol != null:
				var pistol: Sprite2D = f.pistol
				pistol.visible = aiming
				var gun_rules: GunRules = PISTOL_RULES
				var size := AssetCatalog.display_size("weapons/pistol")
				pistol.position = (gun_rules.hand_offset + Vector2(size.x * 0.4, 0)).rotated(facing)
				pistol.rotation = facing
