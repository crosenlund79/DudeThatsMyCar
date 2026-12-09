class_name PilotLook
extends RefCounted
## Character art: people baked from low-poly 3D models into 2D sheets (tools/character_baker/,
## assets/graphics/people/), drawn by the game's Walker in place of its painted top-down sprites.
## Adopted from the character pilot as how people look (user, 2026-12-07): 90 % size, the world and
## the camera unchanged; baked 10 degrees off straight down, the final angle (user, 2026-12-09;
## 15 after the perspective correction earlier that day, 20 before).
##
## Each appearance (Appearances) has up to four sheets, all replaceable through custom/:
## - people/<id>: 16 directions (rows, east first, clockwise) by 10 poses (0 idle, 1-8 the
##   walk, 9 seated). The sprite is never turned: the row is picked from the facing.
## - people/<id>_aim, _tommy: the .45 held out / the Thompson at the hip; 9 poses (0 standing,
##   1-8 walking).
## - people/<id>_down: lying on the back seen from straight above, head up; turned by the game.
##
## The switches below are the developer tools' (comparison with the painted people), never saved.
## Collision, movement and everything else about a person stay exactly as they were.

const DIRS := 16
## A cell 128 texels wide (at the template's resolution, before the crop) is drawn this many world
## px across at 100 %: the people as broad across the shoulders as the painted sprites.
const BASE_WORLD := 91.0
const CELL := 128.0
## World px walked per full walk cycle (two steps): the painted sprites' cadence (Walker.STRIDE).
const CYCLE := 96.0
const SEATED := 9
## The developer tools' sizes.
const SIZES: Array[float] = [0.9, 1.0, 1.15]
## Per sheet: [cell width in template texels, the feet's offset from the cell's middle (texels, y),
## columns]. The baker's crops (tools/character_baker/paint.py, CROP) put the feet there.
const SHEETS := {
	"": [80.0, -6.92, 10],
	"aim": [96.0, -17.92, 9],
	"tommy": [96.0, -17.92, 9],
	"down": [128.0, 0.0, 1],
}

## The default (user-approved): 90 %.
static var size := 0.9
## The camera tilt the people's sheets were baked at, degrees off straight down (the game's own
## camera is never tilted): ANGLE is the game's; the developer tools can draw the appearances that
## have comparison sheets (COMPARED: people/<id>[_kind]_t<angle>, templates only) at the others.
const ANGLE := 10
const ANGLES: Array[int] = [10, 15, 20]
const COMPARED: Array[String] = ["mercer", "cop", "worker_a", "lady_a"]
static var angle := ANGLE
## Danny drawn in the baked look (developer tools: compare with the painted sprite).
static var on_danny := true
## Everybody else drawn in the baked look.
static var on_everyone := true

var id := "mercer"
## A fixed size for this figure (the line-up); 0 = follow PilotLook.size.
var fixed_size := 0.0
## A fixed angle for this figure (the angle line-up); -1 = follow PilotLook.angle.
var at_angle := -1
var resolver: AssetResolver
## The sheet on the sprite now ("", "aim", "tommy", "down").
var kind := "-"
var _walker_restore := {}
## Depth (FigureDepth): what stands in front of the figure now, its copies, where that was worked
## out, whether the figure is lifted over a building's front.
var _found: Array = []
var _copies: Array = []
var _covering := false
var _at := Vector2.INF
var _checked := 0
var _lifted := false


func _init(p_id := "mercer", p_resolver: AssetResolver = null, p_fixed_size := 0.0) -> void:
	id = p_id
	resolver = p_resolver if p_resolver != null else AssetResolver.new()
	fixed_size = p_fixed_size


func sheet(p_kind: String) -> Texture2D:
	return resolver.get_texture(sheet_name(id, p_kind, at_angle))


## The sheet's logical name at the angle chosen now: the comparison sheet where there is one
## (lying down is always seen from straight above).
static func sheet_name(p_id: String, p_kind: String, at := -1) -> String:
	var name := "people/" + p_id + ("" if p_kind == "" else "_" + p_kind)
	var a := angle if at < 0 else at
	if a != ANGLE and p_kind != "down" and has_angle(name, a):
		return name + "_t%d" % a
	return name


## Whether the sheet `name` was also baked at `a` degrees for the comparison.
static func has_angle(name: String, a: int) -> bool:
	return a == ANGLE or ResourceLoader.exists(AssetResolver.fallback_path(name + "_t%d" % a))


func scale_now() -> float:
	return fixed_size if fixed_size > 0.0 else PilotLook.size


## How much of the noir's colour mask a figure needs (NoirView), and where its middle is: a
## standing figure reaches a little above its feet.
func noir_keep(n: Node) -> void:
	var k := scale_now()
	n.set_meta(&"noir_size", Vector2(36, 50) * k)
	n.set_meta(&"noir_offset", Vector2(0, -16) * k)


## Sets up `s` (a Sprite2D) to draw this look's sheet `p_kind`.
func setup_sprite(s: Sprite2D, p_kind := "") -> void:
	kind = p_kind
	var tex := sheet(p_kind)
	var spec: Array = SHEETS[p_kind]
	s.texture = tex
	s.hframes = spec[2]
	s.vframes = 1 if p_kind == "down" else DIRS
	# template texels per texel of this texture: an override of any resolution is drawn the same size
	var texel: float = spec[0] / (tex.get_width() / float(spec[2]))
	s.scale = Vector2.ONE * BASE_WORLD / CELL * scale_now() * texel
	s.offset = Vector2(0, spec[1]) / texel
	s.rotation = 0.0
	s.frame = 0


## Which sheet a person holding a gun out (`aiming`) - an automatic or not - is drawn from.
func sheet_for(aiming: bool, automatic: bool) -> String:
	if not aiming:
		return ""
	if automatic and Appearances.has_sheet(id, "tommy"):
		return "tommy"
	return "aim" if Appearances.has_sheet(id, "aim") else ""


## The frame for a person facing `facing`, `walked` px into their walk (< 0: standing), on sheet `p_kind`.
func frame_for(facing: float, walked: float, p_kind: String, running := false, seated := false) -> int:
	var cols: int = SHEETS[p_kind][2]
	var col := 0
	if walked >= 0.0:
		var cycle := CYCLE * (1.45 if running else 1.0)
		col = 1 + int(walked / cycle * 8.0) % 8
	elif seated and p_kind == "":
		col = SEATED
	var d := posmod(int(roundf(facing / (TAU / DIRS))), DIRS)
	return d * cols + col


## Shows the pose on `s`, changing sheet when the gun comes out or goes away.
func show(s: Sprite2D, facing: float, walked: float, aiming: bool, running := false, automatic := false,
		seated := false) -> void:
	var want := sheet_for(aiming, automatic)
	if want != kind:
		setup_sprite(s, want)
	s.frame = frame_for(facing, walked, want, running, seated)
	s.rotation = 0.0


## Poses a Walker as it stands now, `walked` px into its walk (< 0: standing).
func pose(w: Walker, walked: float) -> void:
	var drawn := w.gun != null and w.gun.is_drawn()
	show(w.sprite, w.model.facing, walked, drawn, w.model.running, drawn and w.gun.rules.automatic, w.seated)
	w.base_scale = w.sprite.scale
	depth(w)


## Keeps the figure's depth right where it stands (FigureDepth): worked out again when it has
## moved, and now and then (the view moves, furniture comes and goes).
func depth(w: Walker) -> void:
	if not w.is_inside_tree() or w.down or w.knocked > 0.0:
		_uncover(w)
		return
	var feet := w.global_position
	if FigureDepth.view.has_area() and not FigureDepth.view.grow(FigureDepth.OFF_VIEW).has_point(feet):
		_uncover(w)  # (Good Night: off the screen, nothing to sort; worked out afresh when it comes into view)
		return
	var frame := Engine.get_physics_frames()
	if feet.distance_squared_to(_at) > 0.25 or frame - _checked > 12:
		_at = feet
		_checked = frame
		_found = FigureDepth.in_front(feet, scale_now(), w.seated)
		var cam := w.get_viewport().get_camera_2d() if w.get_viewport() != null else null
		var lift := cam != null and FigureDepth.before_a_front(feet, scale_now(), cam.get_screen_center_position().y)
		if lift != _lifted:
			_lifted = lift
			w.z_index = Layers.Z_ROOF + 1 if lift else int(_walker_restore.get("z", w.z_index))
	if not _found.is_empty() or _covering:
		FigureDepth.cover(w, _found, _copies, scale_now())
		_covering = not _found.is_empty()


func _uncover(w: Walker) -> void:
	_found = []
	_at = Vector2.INF
	if _covering:
		FigureDepth.cover(w, [], _copies, scale_now())
		_covering = false
	if _lifted:
		_lifted = false
		w.z_index = int(_walker_restore.get("z", w.z_index))


# ------------------------------------------------------------------ on a Walker

## Puts `w` in this look (its painted sheet remembered for take_off).
func dress(w: Walker) -> void:
	if w.pilot != null:
		w.pilot.take_off(w)
	_walker_restore = {"texture": w.sprite.texture, "hframes": w.sprite.hframes, "vframes": w.sprite.vframes,
		"scale": w.base_scale, "noir_size": w.get_meta(&"noir_size", Vector2(30, 30)), "z": w.z_index}
	w.pilot = self
	kind = "-"
	noir_keep(w)
	_shadow_scaled(w, scale_now())
	if w.pistol != null:
		w.pistol.visible = false  # the gun is in the baked figure's hand
	w.sprite.position = Vector2.ZERO
	if w.down or w.knocked > 0.0:
		lying(w)
	else:
		pose(w, -1.0)


func take_off(w: Walker) -> void:
	if w.pilot != self:
		return
	_uncover(w)
	for c in _copies:
		(c as Node).queue_free()
	_copies = []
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
	w.restyle()


## The soft shadow at the feet (Walker.create: 42 x 28, 6 px down the light) sized with the figure.
static func _shadow_scaled(w: Walker, k: float) -> void:
	for c in w.get_children():
		if c is Sprite2D and c != w.sprite and (c as Sprite2D).texture == SoftShadow.texture():
			var sh := c as Sprite2D
			sh.scale = Vector2(42, 28) / Vector2(sh.texture.get_size()) * k
			sh.position = Shadows.DIR * 6.0 * k


## Lying in the road (Walker.lie_down / hit_by_car): the figure on its back, its head away from
## where it faced.
func lying(w: Walker) -> void:
	_uncover(w)
	var at := w.sprite.position
	setup_sprite(w.sprite, "down")
	w.sprite.rotation = w.model.facing - PI * 0.5
	w.sprite.position = at
	w.base_scale = w.sprite.scale


## Up again: back to this look's own sheet.
func standing(w: Walker) -> void:
	w.sprite.position = Vector2.ZERO
	kind = "-"
	pose(w, -1.0)


# ------------------------------------------------------------------ the whole street

## Whether `w` is drawn in the baked look by the switches, and in which appearance ("" = painted).
static func wanted(w: Walker) -> String:
	var want := on_danny if w.look == "characters/gangster" else on_everyone
	if not want or not w.animate:
		return ""
	if w.appearance == "":
		w.appearance = Appearances.pick(w.look, w.person, w.rng.seed ^ hash(str(w.get_path())))
	return w.appearance


## A Walker entering the scene: dressed by the switches (Walker._ready).
static func on_ready(w: Walker) -> void:
	if w.pilot != null:
		return
	var who := wanted(w)
	if who != "":
		PilotLook.new(who, w.resolver).dress(w)


## Re-dresses every Walker under `root` by the switches (developer tools).
static func refresh(root: Node) -> void:
	for n in _walkers(root):
		var w: Walker = n
		var who := wanted(w)
		if who == "":
			if w.pilot != null:
				w.pilot.take_off(w)
			continue
		PilotLook.new(who, w.resolver).dress(w)


static func _walkers(root: Node) -> Array:
	var out := []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Walker:
			out.append(n)
		stack.append_array(n.get_children())
	return out
