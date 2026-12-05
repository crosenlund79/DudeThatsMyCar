class_name PilotLook
extends RefCounted
## Character pilot (a visual experiment, not part of the game proper): people baked from
## low-poly 3D models into 2D sheets (tools/character_baker/), drawn by the game's Walker in
## place of its painted top-down sprites.
##
## Two kinds of sheet per person ("mercer", "man", "cop", "woman"):
## - tilted: rendered TILT degrees off straight down, from the bottom of the screen, so hats,
##   shoulders, coats and legs read; 16 directions (rows) and 18 poses (columns: 0 idle,
##   1-8 the walk, 9 the gun held out, 10-17 the gun held out while walking). The sprite is
##   never turned: the row is picked from the facing. Only the people lean back; the game's
##   camera is unchanged.
## - flat: rendered straight down facing east, one row, turned by the game like the old sprites.
##
## The settings below are the pilot's (developer tools, "Character pilot"), never saved.
## Collision, movement and everything else about a person stay exactly as they were.

const WHO: Array[String] = ["mercer", "man", "cop", "woman"]
const DIRS := 16
const COLS := 18
const CELL := 128.0
## The tilted sheets have the feet 0.35 m below a 2.5 m cell's centre (tools/character_baker/bake.gd).
const FEET_DROP := CELL * 0.35 / 2.5
## At 100 % a cell is drawn this many world px across: the new people as broad across the
## shoulders as the old sprites (25 world px with the arms).
const BASE_WORLD := 91.0
## World px walked per full walk cycle (two steps): the old sprites' cadence (Walker.STRIDE).
const CYCLE := 96.0
const SIZES: Array[float] = [1.0, 1.15, 1.3]
## The women's looks (as VoiceCast.WOMEN_LOOKS; not referenced, to keep Walker's dependencies short).
const WOMEN_LOOKS := ["characters/lady", "characters/patron_woman", "characters/singer"]

## The pilot's switches (developer tools).
static var size := 1.0
static var tilted := true
## Tilted sheets baked 20 degrees off straight down instead of 30 (the scale-and-coherence check:
## less of a person's height shows, the width and everything else the same).
static var low_tilt := false
## The scale check's stand-in for a world enlarged by this factor: the camera zooms in by it
## (DevTools.pilot_world) and the people are drawn smaller by it - on screen exactly a bigger
## world with people unchanged. Visual only: collision, coordinates and speeds are untouched.
static var world := 1.0
## Danny drawn in the pilot look.
static var on_danny := false
## Everybody else in the street drawn in the pilot look too (stand-ins by kind).
static var on_everyone := false

static var _sheets := {}

var who := "mercer"
var flat := false
## A fixed size for this figure (the line-up); 0 = follow PilotLook.size.
var fixed_size := 0.0
## Drawn from the 20-degree sheet (PilotLook.low_tilt when made).
var low := false
var _walker_restore := {}


static func sheet(p_who: String, p_flat: bool, p_low := false) -> Texture2D:
	var key := p_who + ("_flat" if p_flat else ("_t20" if p_low else ""))
	if not _sheets.has(key):
		_sheets[key] = load("res://assets/graphics/pilot/template_pilot_%s.png" % key)
	return _sheets[key]


## Which pilot person stands in for a game look ("" = none: the look is kept).
static func stand_in(look: String) -> String:
	match look:
		"characters/gangster":
			return "mercer"
		"characters/police":
			return "cop"
		"characters/singer":
			return ""  # the Bird's act poses her old sprite frame by frame
	return "woman" if look in WOMEN_LOOKS else "man"


func _init(p_who := "mercer", p_flat := false, p_fixed_size := 0.0) -> void:
	who = p_who
	flat = p_flat
	fixed_size = p_fixed_size
	low = PilotLook.low_tilt


func scale_now() -> float:
	return (fixed_size if fixed_size > 0.0 else PilotLook.size) / PilotLook.world


## How much of the noir's colour mask a figure of this look needs (NoirView), and where its
## middle is: a standing, tilted figure reaches well above its feet.
func noir_keep(n: Node) -> void:
	var k := scale_now()
	n.set_meta(&"noir_size", Vector2(34, 34) * k if flat else Vector2(36, 62) * k)
	n.set_meta(&"noir_offset", Vector2.ZERO if flat else Vector2(0, -24) * k)


## Sets up `s` (a Sprite2D) to draw this look.
func setup_sprite(s: Sprite2D) -> void:
	s.texture = sheet(who, flat, low)
	s.hframes = COLS
	s.vframes = 1 if flat else DIRS
	s.scale = Vector2.ONE * BASE_WORLD / CELL * scale_now()
	s.offset = Vector2.ZERO if flat else Vector2(0, -FEET_DROP)
	s.rotation = 0.0


## The frame (and the sprite's rotation) for a person facing `facing`, `walked` px into their
## walk (< 0: standing), the gun out or not.
func frame_for(facing: float, walked: float, aiming: bool, running := false) -> int:
	var col := 9 if aiming else 0
	if walked >= 0.0:
		var cycle := CYCLE * (1.45 if running else 1.0)
		col += 1 + int(walked / cycle * 8.0) % 8
	if flat:
		return col
	var d := posmod(int(roundf(facing / (TAU / DIRS))), DIRS)
	return d * COLS + col


## Applies a frame to `s`, turning it when the sheet is flat.
func show(s: Sprite2D, facing: float, walked: float, aiming: bool, running := false) -> void:
	s.frame = frame_for(facing, walked, aiming, running)
	s.rotation = facing if flat else 0.0


# ------------------------------------------------------------------ on a Walker

## Puts `w` in this look (its old sheet remembered for take_off).
func dress(w: Walker) -> void:
	if w.pilot != null:
		w.pilot.take_off(w)
	_walker_restore = {"texture": w.sprite.texture, "hframes": w.sprite.hframes, "vframes": w.sprite.vframes,
		"scale": w.base_scale}
	w.pilot = self
	setup_sprite(w.sprite)
	_walker_restore["noir_size"] = w.get_meta(&"noir_size", Vector2(30, 30))
	noir_keep(w)
	w.base_scale = w.sprite.scale
	_shadow_scaled(w, scale_now())
	if w.pistol != null:
		w.pistol.visible = false  # the gun is in the baked figure's hand
	w.sprite.position = Vector2.ZERO
	w.sprite.modulate = Color.WHITE if not w.down else w.sprite.modulate
	show(w.sprite, w.model.facing, -1.0, w.gun != null and w.gun.is_drawn())
	if w.down:
		lying(w)


func take_off(w: Walker) -> void:
	if w.pilot != self:
		return
	w.pilot = null
	w.set_meta(&"noir_size", _walker_restore.noir_size)
	w.set_meta(&"noir_offset", Vector2.ZERO)
	w.sprite.texture = _walker_restore.texture
	w.sprite.hframes = _walker_restore.hframes
	w.sprite.vframes = _walker_restore.vframes
	w.base_scale = _walker_restore.scale
	w.sprite.scale = w.base_scale
	w.sprite.offset = Vector2.ZERO
	w.sprite.frame = 0
	w.sprite.rotation = w.model.facing
	_shadow_scaled(w, 1.0)


## The soft shadow at the feet (Walker.create: 42 x 28, 6 px down the light) sized with the figure.
static func _shadow_scaled(w: Walker, k: float) -> void:
	for c in w.get_children():
		if c is Sprite2D and c != w.sprite and (c as Sprite2D).texture == SoftShadow.texture():
			var sh := c as Sprite2D
			sh.scale = Vector2(42, 28) / Vector2(sh.texture.get_size()) * k
			sh.position = Shadows.DIR * 6.0 * k


## Lying in the road: the flat figure, on its side (Walker.lie_down / _sprawl).
func lying(w: Walker) -> void:
	w.sprite.texture = sheet(who, true)
	w.sprite.vframes = 1
	w.sprite.offset = Vector2.ZERO
	w.sprite.frame = 0


## Up again: back to this look's own sheet.
func standing(w: Walker) -> void:
	setup_sprite(w.sprite)
	w.base_scale = w.sprite.scale


# ------------------------------------------------------------------ the whole street

## Re-dresses every Walker under `root` by the switches (Danny by on_danny, the rest by on_everyone).
static func refresh(root: Node, danny: Walker) -> void:
	for n in _walkers(root):
		var w: Walker = n
		var want := on_danny if w == danny else on_everyone
		var who_for := stand_in(w.look)
		if not want or who_for == "" or not w.animate:
			if w.pilot != null:
				w.pilot.take_off(w)
			continue
		PilotLook.new(who_for, not tilted).dress(w)


## A Walker just made: dressed if everyone is in the pilot look (Walker.create).
static func on_created(w: Walker) -> void:
	if on_everyone and w.look != "characters/gangster":
		var who_for := stand_in(w.look)
		if who_for != "":
			PilotLook.new(who_for, not tilted).dress(w)


static func _walkers(root: Node) -> Array:
	var out := []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Walker:
			out.append(n)
		stack.append_array(n.get_children())
	return out
