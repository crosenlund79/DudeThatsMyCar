class_name PilotLineup
extends Node2D
## Character art: every baked appearance lined up in the street (developer tools), in two rows,
## and at the end of the first a few of the painted sprites they replaced, for comparison. All
## of them do the same thing at once (MODES): turn on the spot, walk, hold the gun out (those
## who carry one), face the camera, or the four in turn. Scenery only: no collision, nothing saved.
## make(resolver, true): the angle line-up instead - the appearances baked at every angle
## (PilotLook.COMPARED x ANGLES) side by side, the game's own angle marked.

## The painted sprites shown for comparison: [sheet, armed sheet or ""].
const OLD := [["characters/gangster", "characters/gangster_armed"], ["characters/police", "characters/police_armed"],
	["characters/worker", ""], ["characters/lady", ""]]
const DX := 34.0
const DY := 78.0
const PER_ROW := 15
const MODES: Array[String] = ["cycle", "turn", "walk", "aim", "front"]
## World px walked a second while walking on the spot (the game's walking pace).
const PACE := 108.0
const PISTOL_RULES := preload("res://src/weapons/default_pistol.tres")

var mode := "cycle"
var t := 0.0
## Held at `t` (screenshots).
var paused := false
var _figures: Array = []  # {sprite, look (PilotLook or null), old: [sheet, armed], pistol, home, holder}


## The line-up's width (world px).
static func width() -> float:
	return (PER_ROW - 1) * DX


static func make(resolver: AssetResolver, angles := false) -> PilotLineup:
	var l := PilotLineup.new()
	l.name = "PilotLineup"
	l.z_index = Layers.Z_ACTOR + 1
	var slots: Array = []
	var per_row := PER_ROW
	if angles:
		per_row = PilotLook.ANGLES.size()
		for id in PilotLook.COMPARED:
			for a in PilotLook.ANGLES:
				slots.append({"id": id, "angle": a})
	else:
		for id in Appearances.ALL.keys():
			slots.append({"id": id})
		for o in OLD:
			slots.append({"old": o})
	for i in slots.size():
		var home := Vector2((i % per_row) * DX * (1.6 if angles else 1.0), (i / per_row) * DY)
		var f := {"home": home, "look": null, "pistol": null, "old": []}
		var holder := Node2D.new()
		holder.position = home
		holder.add_to_group(&"m019_noir_keep")
		holder.set_meta(&"noir_size", Vector2(40, 60))
		l.add_child(holder)
		var shadow := Sprite2D.new()
		shadow.texture = SoftShadow.texture()
		shadow.scale = Vector2(42, 28) / Vector2(shadow.texture.get_size()) * (PilotLook.size if slots[i].has("id") else 1.0)
		shadow.rotation = Shadows.DIR.angle()
		shadow.position = Shadows.DIR * 6.0
		shadow.modulate = Color(1, 1, 1, 0.85)
		holder.add_child(shadow)
		var s := Sprite2D.new()
		holder.add_child(s)
		f.holder = holder
		f.sprite = s
		if slots[i].has("old"):
			var o: Array = slots[i].old
			var sheet := resolver.get_texture(o[0])
			s.texture = sheet
			s.hframes = 5
			s.scale = AssetCatalog.scale_for(sheet, AssetCatalog.display_size(o[0]) * Vector2(5, 1))
			f.old = [sheet, resolver.get_texture(o[1]) if o[1] != "" else null]
			if o[1] != "":
				var p := Sprite2D.new()
				p.texture = resolver.get_texture("weapons/pistol")
				p.scale = AssetCatalog.scale_for(p.texture, AssetCatalog.display_size("weapons/pistol"))
				p.visible = false
				holder.add_child(p)
				f.pistol = p
			l._label("painted", home + Vector2(0, -50), Color(0.85, 0.92, 1.0))
		else:
			var look := PilotLook.new(slots[i].id, resolver)
			look.at_angle = slots[i].get("angle", -1)
			look.setup_sprite(s)
			look.noir_keep(holder)
			f.look = look
			var text: String = slots[i].id
			if look.at_angle >= 0:
				text = "%s %d°%s" % [text, look.at_angle, " *" if look.at_angle == PilotLook.ANGLE else ""]
			l._label(text, home + Vector2(0, -50), Color(1.0, 0.93, 0.75), 52.0 if angles else 40.0)
		l._figures.append(f)
	return l


func _label(text: String, at: Vector2, colour: Color, label_width := 40.0) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 7)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 3)
	label.position = at - Vector2(label_width * 0.5, 0)
	label.size = Vector2(label_width, 12)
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
		(f.holder as Node2D).position = (f.home as Vector2) + (p[3] as Vector2)
		if f.look != null:
			(f.look as PilotLook).show(s, facing, walked, p[2])
		else:
			var aiming: bool = p[2] and f.old[1] != null
			s.texture = f.old[1] if aiming else f.old[0]
			s.rotation = facing
			s.frame = 1 + int(walked / Walker.STRIDE) % 4 if walked >= 0.0 else 0
			if f.pistol != null:
				var pistol: Sprite2D = f.pistol
				pistol.visible = aiming
				var gun_rules: GunRules = PISTOL_RULES
				var size := AssetCatalog.display_size("weapons/pistol")
				pistol.position = (gun_rules.hand_offset + Vector2(size.x * 0.4, 0)).rotated(facing)
				pistol.rotation = facing
