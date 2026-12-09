extends SceneTree
## Chicago's people, baked from low-poly 3D figures into the game's 2D sheets.
##
##   xvfb-run -a godot --path tools/character_baker --rendering-driver opengl3 -s bake.gd -- <raw_dir> [--only=mercer,cop]
##
## Every person is put together from one kit of parts (Rig): a build, a head and hair, a hat,
## a garment (overcoat, suit, jacket, waistcoat, apron, uniform, dress ...), shirt and tie,
## trousers or stockings, shoes, and small things that tell who they are (a belt, buttons,
## pockets, a scarf, a star, a nightstick, a handbag ...). APPEARANCES lists them; the game maps
## its people onto them (src/pilot/appearances.gd).
##
## Each is posed on joints and rendered with an orthographic camera TILT degrees off straight
## down, from the bottom of the screen - only the people lean back, the game's camera is
## unchanged - from DIRS directions. For each appearance, raw cells of RAW px:
##   raw_<id>.png        16 rows (directions) x 10 columns: 0 standing, 1-8 the walk, 9 seated
##   raw_<id>_aim.png    (armed only) 16 x 9: 0 the pistol held out, 1-8 the same walking
##   raw_<id>_tommy.png  (Mercer) 16 x 9: the Thompson at the hip, standing and walking
##   raw_<id>_down.png   one cell, straight down: lying on the ground (the game turns it)
## paint.py turns them into the game's sheets (painted finish, a soft outline, cropped cells).
##
## Nothing here is used by the game at run time.

const RAW := 256           # rendered cell (px), downsampled 2x by paint.py
const DIRS := 16
const TILT := 10.0         # degrees from straight down (20, then 15, before the final angle)
const HALF_SPAN := 1.25    # metres from the cell's centre to its edge
const WALK := 8
## The feet sit FEET_DROP metres below the cell's centre (room above for the head and a raised arm).
const FEET_DROP := 0.35

## Colours as hex; patterns: "" plain, "tweed", "pinstripe", "chalk", "check", "knit", "herringbone".
const APPEARANCES := {
	# --- Danny "Dimes" Mercer: a wide brown fedora with a black band snapped down at the front,
	# a long belted slate-blue overcoat, double-breasted, the collar up, a cream scarf, a lean build
	"mercer": {"build": [1.03, 0.98], "skin": "d9a88a", "hair": ["2e1f14", "short"],
		"hat": ["fedora", "5c3f29", "17110c", 1.12],
		"top": {"kind": "overcoat", "color": "3f4d66", "length": 0.62, "belt": true, "double": true, "collar_up": true, "pattern": "herringbone"},
		"shirt": "ebe6d6", "tie": ["tie", "9e1f19"], "legs": "28282f", "shoes": ["oxford", "1a120c"],
		"extras": [["scarf", "d8cfb4"]], "armed": true, "tommy": true},
	# --- a Chicago patrolman: the peaked cap and badge, a long double-breasted navy greatcoat,
	# brass buttons, the star, a Sam Browne belt with the holster, the nightstick
	"cop": {"build": [1.05, 1.06], "skin": "e0ad8c", "hair": ["3f2e1f", "short"], "moustache": "3f2e1f",
		"hat": ["police", "1a213f"],
		"top": {"kind": "greatcoat", "color": "1f2a52", "length": 0.6, "double": true, "brass": true},
		"shirt": "8a93a8", "legs": "171d38", "shoes": ["boot", "0f0d0c"],
		"extras": [["star"], ["sam_browne"], ["nightstick"], ["holster"]], "armed": true},
	# --- Lefty Moran: lanky; a chalk-striped brown double-breasted suit, no overcoat, a pearl
	# fedora with a black band, a mustard tie, two-tone shoes
	"lefty": {"build": [1.06, 0.9], "skin": "d6a080", "hair": ["15100c", "slick"],
		"hat": ["fedora", "cfc6b1", "1a1410", 1.0],
		"top": {"kind": "suit", "color": "4a3527", "length": 0.24, "double": true, "pattern": "chalk", "square": "e8e2d0"},
		"shirt": "e8dcc0", "tie": ["tie", "c89b28"], "legs": "4a3527", "legs_pattern": "chalk", "shoes": ["spectator", "2a1a10"],
		"armed": true},
	# --- hoods: a stocky man in a black overcoat, a white silk scarf and a black fedora ...
	"hood_a": {"build": [1.0, 1.14], "skin": "cf9b7e", "hair": ["1a1612", "short"],
		"hat": ["fedora", "1c1b1d", "0b0b0c", 1.0],
		"top": {"kind": "overcoat", "color": "2c2b31", "length": 0.58, "double": false, "pattern": "herringbone"},
		"shirt": "e6e2d8", "tie": ["tie", "2a2a33"], "legs": "1f1f24", "shoes": ["oxford", "0c0b0b"],
		"extras": [["scarf", "efece4"]], "armed": true},
	# ... and a slick one in a charcoal pinstripe suit, a grey fedora, a red tie
	"hood_b": {"build": [1.0, 0.98], "skin": "e0b090", "hair": ["3a2618", "slick"],
		"hat": ["fedora", "6b6c70", "1c1c20", 0.98],
		"top": {"kind": "suit", "color": "37383f", "length": 0.24, "double": false, "pattern": "pinstripe", "square": "b2231c"},
		"shirt": "dcdde4", "tie": ["tie", "a3241d"], "legs": "37383f", "legs_pattern": "pinstripe", "shoes": ["oxford", "0d0c0c"],
		"armed": true},
	# --- working men: a flat cap, a short tweed jacket, a muffler ...
	"worker_a": {"build": [0.98, 1.02], "skin": "d4a184", "hair": ["4d3320", "short"],
		"hat": ["flat_cap", "4f4b42"],
		"top": {"kind": "jacket", "color": "6b5138", "length": 0.18, "pattern": "tweed"},
		"shirt": "c9c0a6", "legs": "5e5e62", "shoes": ["boot", "33221a"], "extras": [["scarf", "8a3426"]]},
	# ... a docker in a navy watch cap and a pea coat ...
	"worker_b": {"build": [1.0, 1.16], "skin": "c58d6e", "hair": ["2a2018", "short"],
		"hat": ["watch_cap", "2d3346"],
		"top": {"kind": "peacoat", "color": "2e374e", "length": 0.2, "double": true},
		"shirt": "8b7f6c", "legs": "2a2c33", "shoes": ["boot", "1f1712"]},
	# ... an older man, stout, a newsboy cap and a corduroy jacket over a waistcoat
	"worker_c": {"build": [0.96, 1.2], "skin": "d8a68c", "hair": ["8a8680", "short"], "moustache": "7d7770",
		"hat": ["newsboy", "5a5040"],
		"top": {"kind": "jacket", "color": "7a5a33", "length": 0.2, "pattern": "knit", "waistcoat": "3c3229"},
		"shirt": "d7cfb8", "legs": "4b463e", "shoes": ["boot", "2b1d14"]},
	# --- men about town: a grey suit and a grey fedora ...
	"gent_a": {"build": [1.02, 0.96], "skin": "e2b394", "hair": ["5a3b22", "slick"],
		"hat": ["fedora", "74787d", "222226", 0.95],
		"top": {"kind": "suit", "color": "6c7078", "length": 0.24, "square": "f0ece0"},
		"shirt": "eae8e0", "tie": ["tie", "2f4a7a"], "legs": "6c7078", "shoes": ["oxford", "17110d"]},
	# ... a stout older man in a camel overcoat and a brown homburg, a moustache ...
	"gent_b": {"build": [0.98, 1.2], "skin": "e6b39a", "hair": ["a09a92", "short"], "moustache": "8f877f",
		"hat": ["homburg", "4a3424", "1a120d"],
		"top": {"kind": "overcoat", "color": "a8875c", "length": 0.6, "double": false, "fur_collar": "4d3726"},
		"shirt": "ece6d6", "tie": ["tie", "5a2a3a"], "legs": "3c3a3a", "shoes": ["oxford", "2b1a10"]},
	# ... a navy double-breasted suit and a black bowler
	"gent_c": {"build": [1.0, 1.04], "skin": "dcaa8c", "hair": ["241a12", "short"],
		"hat": ["bowler", "17161a"],
		"top": {"kind": "suit", "color": "2d3758", "length": 0.25, "double": true, "square": "eae4d2"},
		"shirt": "e3e3ea", "tie": ["bow", "7a1d1d"], "legs": "2d3758", "shoes": ["oxford", "0f0c0b"]},
	# --- clerks: shirtsleeves, a waistcoat, sleeve garters, a bow tie, hair parted and oiled ...
	"clerk_a": {"build": [1.0, 0.94], "skin": "e6b89c", "hair": ["3b2a1c", "slick"],
		"top": {"kind": "waistcoat", "color": "4f4a42", "garters": true},
		"shirt": "ece8da", "tie": ["bow", "263a5e"], "legs": "45433f", "shoes": ["oxford", "1b130e"]},
	# ... and an older man in a grey cardigan and a tie
	"clerk_b": {"build": [0.97, 1.08], "skin": "e0b09a", "hair": ["9a948c", "bald"], "moustache": "7f7870",
		"top": {"kind": "cardigan", "color": "6f6a60", "pattern": "knit"},
		"shirt": "e4dfd0", "tie": ["tie", "5c3b22"], "legs": "403d3a", "shoes": ["oxford", "22160f"]},
	# --- women of the night town: a wine-red coat dress to the calf, a fur stole, a small hat
	# with a feather ...
	"lady_a": {"woman": true, "build": [1.0, 1.0], "skin": "eab9a0", "hair": ["73311a", "bob"],
		"hat": ["small_hat", "1a1416", "d6ab4c"],
		"top": {"kind": "coatdress", "color": "7e1f26", "length": 0.6, "belt": true},
		"legs": "b18c78", "shoes": ["heel", "2a0f0f"], "gloves": "1f1919",
		"extras": [["stole", "e2d8c4"], ["handbag", "1f1919"]]},
	# ... a bottle-green cloth coat with a fur collar and cuffs, a cloche ...
	"lady_b": {"woman": true, "build": [1.01, 0.94], "skin": "f0c7ae", "hair": ["b88a4e", "waves"],
		"hat": ["cloche", "2f3a2c", "8a6c3a"],
		"top": {"kind": "coatdress", "color": "2f4a36", "length": 0.62, "fur_collar": "5a4532", "fur_cuffs": true},
		"legs": "c49e88", "shoes": ["heel", "1b1512"], "gloves": "5a4532", "extras": [["handbag", "3a2a1c"]]},
	# ... an older woman, plump, in a navy coat and a beret
	"lady_c": {"woman": true, "build": [0.97, 1.16], "skin": "e8b9a2", "hair": ["8d8781", "bun"],
		"hat": ["beret", "6a2433"],
		"top": {"kind": "coatdress", "color": "283042", "length": 0.64, "double": true},
		"legs": "9c8070", "shoes": ["heel", "171313"], "gloves": "2a2a2e", "extras": [["handbag", "2a1c14"]]},
	# --- women in evening dress: a long silver-grey gown, finger waves, long gloves, a wrap ...
	"evening_a": {"woman": true, "build": [1.02, 0.92], "skin": "f2cdb8", "hair": ["1d1614", "waves"],
		"top": {"kind": "gown", "color": "a6a7b2", "length": 0.9, "bare_arms": true},
		"legs": "a6a7b2", "shoes": ["heel", "a6a7b2"], "gloves": "e8e4dc",
		"extras": [["wrap", "2a2433"], ["pearls"]]},
	# ... an emerald dress to the calf with a short black bolero and a headband
	"evening_b": {"woman": true, "build": [0.99, 0.98], "skin": "e2b096", "hair": ["3d2216", "bob"],
		"hat": ["headband", "1a1a1a", "d8c07a"],
		"top": {"kind": "gown", "color": "1f6b55", "length": 0.66, "bolero": "18171a"},
		"legs": "b58f7b", "shoes": ["heel", "1a1a1a"], "gloves": "18171a", "extras": [["pearls"]]},
	# --- people of the ward's places
	# Augie and every bartender: a white shirt, a black waistcoat, a bow tie, a long white apron
	"bartender": {"build": [1.0, 1.08], "skin": "dcaa8c", "hair": ["1f1712", "slick"], "moustache": "1f1712",
		"top": {"kind": "waistcoat", "color": "1c1b1f", "garters": true, "apron": "eeeae0"},
		"shirt": "f1ede2", "tie": ["bow", "15141a"], "legs": "1c1b1f", "shoes": ["oxford", "0d0b0b"]},
	# Rourke: heavy, a three-piece charcoal suit, a watch chain, a dark homburg, a red pocket square
	"boss": {"build": [1.02, 1.3], "skin": "e2a88c", "hair": ["7a7470", "short"],
		"hat": ["homburg", "1d1c20", "0d0d0f"],
		"top": {"kind": "suit", "color": "3d3e46", "length": 0.27, "double": false, "pattern": "chalk", "square": "a3201a", "waistcoat": "3d3e46", "watch_chain": true},
		"shirt": "ece8dc", "tie": ["tie", "5a1a1a"], "legs": "3d3e46", "legs_pattern": "chalk", "shoes": ["oxford", "0d0b0b"]},
	# the barber, the vet, an ambulance man: a white coat buttoned at the side
	"whitecoat": {"build": [1.0, 1.02], "skin": "e4b296", "hair": ["5c4430", "short"], "moustache": "5c4430",
		"top": {"kind": "whitecoat", "color": "e6e3da", "length": 0.42},
		"shirt": "e6e3da", "tie": ["tie", "2f3b52"], "legs": "3d3b3a", "shoes": ["oxford", "1d1410"]},
	# Novak and the lunch counters: a brown canvas apron over a cardigan, a cap
	"grocer": {"build": [0.98, 1.14], "skin": "d9a487", "hair": ["5a4636", "short"], "moustache": "4a3828",
		"hat": ["flat_cap", "4a4036"],
		"top": {"kind": "cardigan", "color": "5c5446", "pattern": "knit", "apron": "8c6a44"},
		"shirt": "d6ceb8", "legs": "4a4540", "shoes": ["boot", "2a1c13"]},
	# Leo at the wheel: a green eyeshade, a maroon waistcoat, sleeve garters, a bow tie
	"croupier": {"build": [1.0, 0.96], "skin": "e2b292", "hair": ["2a1e15", "slick"],
		"hat": ["eyeshade", "2f6b4a"],
		"top": {"kind": "waistcoat", "color": "5e1d24", "garters": true},
		"shirt": "efeadd", "tie": ["bow", "141318"], "legs": "1e1d22", "shoes": ["oxford", "0d0b0b"]},
	# the aldermen: a black overcoat with a velvet collar, a homburg, a carnation
	"politician": {"build": [1.0, 1.12], "skin": "e6b49c", "hair": ["b4aea6", "short"],
		"hat": ["homburg", "141416", "0a0a0b"],
		"top": {"kind": "overcoat", "color": "28282f", "length": 0.6, "double": false, "fur_collar": "0f0f12", "carnation": "c8202a"},
		"shirt": "efece4", "tie": ["tie", "3a2c5a"], "legs": "26262b", "legs_pattern": "pinstripe", "shoes": ["oxford", "0c0b0b"]},
	# firemen: the leather helmet with its long back brim, a black rubber coat, boots
	"fireman": {"build": [1.03, 1.1], "skin": "d8a284", "hair": ["3a2a1c", "short"],
		"hat": ["fire_helmet", "1b1a1a", "c9a24a"],
		"top": {"kind": "rubbercoat", "color": "2e2c29", "length": 0.55, "clasps": true},
		"shirt": "3a3a3a", "legs": "2e2c29", "shoes": ["boot", "0e0d0d"]},
	# --- Streets Alive: children ("child": small, the head larger for the body) - a newsboy in a
	# too-big cap and a patched jacket, the canvas bag of papers ...
	"boy_a": {"child": true, "build": [0.66, 0.95], "skin": "e0ae8e", "hair": ["5a3a20", "short"],
		"hat": ["newsboy", "6a6150"],
		"top": {"kind": "jacket", "color": "5d5a52", "length": 0.16, "pattern": "tweed"},
		"shirt": "cfc6ae", "legs": "4a4640", "shoes": ["boot", "2a1c14"], "extras": [["scarf", "7a3a2a"]]},
	# ... a boy in a flat cap, a thick jumper, short trousers ...
	"boy_b": {"child": true, "build": [0.62, 1.0], "skin": "c99474", "hair": ["1e1610", "short"],
		"hat": ["flat_cap", "3c3a36"],
		"top": {"kind": "cardigan", "color": "6a4232", "pattern": "knit"},
		"shirt": "d8cfb4", "legs": "3a3a40", "shoes": ["boot", "1f1712"]},
	# ... a girl in a plaid coat to the knee and a knitted tam
	"girl_a": {"child": true, "woman": true, "build": [0.63, 0.92], "skin": "eebda4", "hair": ["7a4a24", "bob"],
		"hat": ["beret", "2f4a6a"],
		"top": {"kind": "coatdress", "color": "8a3a2c", "length": 0.5, "double": true},
		"legs": "d2b8a6", "shoes": ["oxford", "2a1a12"]},
}

var vp: SubViewport
var cam: Camera3D
var stage: Node3D
var out_dir := ""
var only: PackedStringArray = []
## The camera's tilt for this run (--tilt=N; TILT by default): the comparison bakes.
var tilt := TILT


func _initialize() -> void:
	out_dir = "user://bake"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		elif a.begins_with("--tilt="):
			tilt = float(a.trim_prefix("--tilt="))
		else:
			out_dir = a
	_run.call_deferred()


func _run() -> void:
	_build_stage()
	for id in APPEARANCES:
		if not only.is_empty() and not only.has(id):
			continue
		var rig := Rig.new(id, APPEARANCES[id])
		stage.add_child(rig.root)
		await _bake(rig, id, APPEARANCES[id])
		rig.root.queue_free()
		await process_frame
	quit()


func _build_stage() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(RAW, RAW)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	stage = Node3D.new()
	vp.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.64, 0.72)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	# the key light comes the way the game's shadows say (from the upper left of the screen)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.4
	key.light_color = Color(1.0, 0.95, 0.86)
	stage.add_child(key)
	key.look_at_from_position(Vector3(-0.55, 1.35, -0.835) * 4.0, Vector3.ZERO, Vector3.UP)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.3
	fill.light_color = Color(0.7, 0.78, 1.0)
	stage.add_child(fill)
	fill.look_at_from_position(Vector3(0.8, 0.6, 0.9) * 4.0, Vector3.ZERO, Vector3.UP)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = HALF_SPAN * 2.0
	cam.near = 0.05
	cam.far = 30.0
	stage.add_child(cam)
	cam.current = true


## Points the camera `degrees` off straight down, from the south (the bottom of the screen);
## the feet FEET_DROP below the cell's centre (0 degrees: centred).
func _aim_camera(degrees: float) -> void:
	var t := deg_to_rad(degrees)
	var up := Vector3(0.0, sin(t), -cos(t))
	var target := up * (FEET_DROP if degrees > 0.0 else 0.0)
	var from := target + Vector3(0.0, cos(t), sin(t)) * 10.0
	cam.look_at_from_position(from, target, Vector3(0, 0, -1) if degrees < 89.0 else Vector3.UP)


func _bake(rig: Rig, id: String, spec: Dictionary) -> void:
	_aim_camera(tilt)
	await _sheet(rig, id, "", 10)
	if spec.get("armed", false):
		await _sheet(rig, id, "aim", 9)
	if spec.get("tommy", false):
		await _sheet(rig, id, "tommy", 9)
	# lying on the ground, seen straight down
	_aim_camera(0.0)
	rig.pose("down", 0)
	rig.face(-PI * 0.5)
	var img := await _grab()
	img.save_png(out_dir.path_join("raw_%s_down.png" % id))
	rig.stand_up()
	print("baked ", id)


func _sheet(rig: Rig, id: String, kind: String, cols: int) -> void:
	var sheet := Image.create(RAW * cols, RAW * DIRS, false, Image.FORMAT_RGBA8)
	for d in DIRS:
		var facing := TAU * d / DIRS  # the game's angle: 0 east, clockwise on screen
		for c in cols:
			rig.pose(kind, c)
			rig.face(facing)
			sheet.blit_rect(await _grab(), Rect2i(0, 0, RAW, RAW), Vector2i(c * RAW, d * RAW))
	sheet.save_png(out_dir.path_join("raw_%s%s.png" % [id, "_" + kind if kind != "" else ""]))


func _grab() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


# ======================================================================== the people

class Rig:
	## A person on joints. Local space: forward -Z, up +Y, right +X; metres; feet at y 0.
	var root := Node3D.new()
	var hips := Node3D.new()      # bobs and sways
	var chest := Node3D.new()     # twists
	var head := Node3D.new()
	var skirt: Node3D             # a coat's or a dress's skirt (follows the hips)
	var arm := {}                 # side -> [shoulder, elbow, wrist]
	var leg := {}                 # side -> [hip, knee, ankle]
	var pistol_node: Node3D
	var tommy_node: Node3D
	var id := ""
	var spec: Dictionary
	var woman := false
	var hip_y := 0.95
	var mats := {}

	func _init(p_id: String, p_spec: Dictionary) -> void:
		id = p_id
		spec = p_spec
		woman = spec.get("woman", false)
		root.add_child(hips)
		var build: Array = spec.get("build", [1.0, 1.0])
		root.scale = Vector3(build[0], build[0], build[0])
		_build(float(build[1]))
		if spec.get("child", false):  # Streets Alive: a child's head is large for the body
			head.scale = Vector3.ONE * 1.3

	# ------------------------------------------------------------ materials and shapes

	static func hex(h: String) -> Color:
		return Color.html("#" + h)

	func mat(c: Variant, rough := 0.85, metal := 0.0, pattern := "") -> StandardMaterial3D:
		var col: Color = hex(c) if c is String else c
		var key := "%s/%.2f/%.2f/%s" % [col.to_html(), rough, metal, pattern]
		if mats.has(key):
			return mats[key]
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		m.metallic = metal
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		if pattern != "":
			m.albedo_color = Color.WHITE
			m.albedo_texture = Weave.texture(pattern, col)
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * Weave.SCALE.get(pattern, 6.0)
		mats[key] = m
		return m

	static func shade(c: String, k: float) -> String:
		var col := hex(c)
		return (col.darkened(-k) if k < 0.0 else col.darkened(k)).to_html(false) if k != 0.0 else c

	static func add(parent: Node3D, mesh: Mesh, m: Material, at := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.position = at
		mi.rotation_degrees = rot
		mi.scale = sc
		parent.add_child(mi)
		return mi

	static func cyl(top: float, bottom: float, h: float, segs := 22) -> CylinderMesh:
		var c := CylinderMesh.new()
		c.top_radius = top
		c.bottom_radius = bottom
		c.height = h
		c.radial_segments = segs
		c.rings = 2
		return c

	static func cap(r: float, h: float) -> CapsuleMesh:
		var c := CapsuleMesh.new()
		c.radius = r
		c.height = maxf(h, r * 2.0)
		c.radial_segments = 16
		c.rings = 6
		return c

	static func ball(r: float, h := -1.0, hemi := false) -> SphereMesh:
		var s := SphereMesh.new()
		s.radius = r
		s.height = r * 2.0 if h < 0.0 else h
		s.radial_segments = 20
		s.rings = 12
		s.is_hemisphere = hemi
		return s

	static func box(x: float, y: float, z: float) -> BoxMesh:
		var b := BoxMesh.new()
		b.size = Vector3(x, y, z)
		return b

	static func ring(inner: float, outer: float) -> TorusMesh:
		var t := TorusMesh.new()
		t.inner_radius = inner
		t.outer_radius = outer
		t.rings = 24
		t.ring_segments = 10
		return t

	static func joint(parent: Node3D, at: Vector3) -> Node3D:
		var j := Node3D.new()
		j.position = at
		parent.add_child(j)
		return j

	## A limb of two segments hanging from `at` (down -Y): [upper joint, lower joint, end joint].
	func limb(parent: Node3D, at: Vector3, l1: float, r1: float, m1: Material, l2: float, r2: float, m2: Material) -> Array:
		var a := joint(parent, at)
		add(a, cap(r1, l1 + r1), m1, Vector3(0, -l1 * 0.5, 0))
		var b := joint(a, Vector3(0, -l1, 0))
		add(b, cap(r2, l2 + r2), m2, Vector3(0, -l2 * 0.5, 0))
		var c := joint(b, Vector3(0, -l2, 0))
		return [a, b, c]

	# ------------------------------------------------------------ putting a person together

	func _build(girth: float) -> void:
		var top: Dictionary = spec.get("top", {})
		var kind: String = top.get("kind", "suit")
		var coat_c: String = top.get("color", "444444")
		var pattern: String = top.get("pattern", "")
		var coat := mat(coat_c, 0.88, 0.0, pattern)
		var coat_dark := mat(shade(coat_c, 0.3), 0.9)
		var coat_light := mat(shade(coat_c, -0.12), 0.85, 0.0, pattern)
		var shirt_c: String = spec.get("shirt", "e8e4d8")
		var shirt := mat(shirt_c, 0.8)
		var skin := mat(spec.get("skin", "d9a88a"), 0.7)
		var legs_c: String = spec.get("legs", "333333")
		var legs := mat(legs_c, 0.88, 0.0, spec.get("legs_pattern", ""))
		var shoes: Array = spec.get("shoes", ["oxford", "1a1410"])
		var shoe := mat(shoes[1], 0.35 if shoes[0] != "boot" else 0.55)
		var gloves: String = spec.get("gloves", "")
		var hand := mat(gloves, 0.55) if gloves != "" else skin
		var bare_arms: bool = top.get("bare_arms", false)
		var shirtsleeves := kind in ["waistcoat"]
		var sleeve := skin if bare_arms else (shirt if shirtsleeves else coat)
		var sh_w := (0.37 if woman else 0.47) * lerpf(1.0, girth, 0.5)
		var sh_y := 1.37 if woman else 1.45
		hip_y = 0.93 if woman else 0.95
		var thigh_r := (0.058 if woman else 0.069) * lerpf(1.0, girth, 0.6)
		var shin_r := (0.045 if woman else 0.057) * lerpf(1.0, girth, 0.4)
		var arm_r := (0.046 if woman else 0.056) * lerpf(1.0, girth, 0.5)
		var thigh_m := legs
		var shin_m := legs
		if woman:
			thigh_m = mat(legs_c, 0.6)
			shin_m = thigh_m
		hips.position.y = hip_y
		hips.add_child(chest)
		# legs, trouser turn-ups, creases and shoes
		for side in [-1, 1]:
			var l := limb(hips, Vector3(0.09 * side * lerpf(1.0, girth, 0.5), 0.0, 0.0), hip_y * 0.5, thigh_r, thigh_m,
				hip_y * 0.47, shin_r, shin_m)
			leg[side] = l
			if not woman:
				add(l[1], cyl(shin_r * 1.18, shin_r * 1.25, 0.045), mat(shade(legs_c, 0.12), 0.9), Vector3(0, -hip_y * 0.47 + 0.035, 0))
				add(l[0], box(0.008, hip_y * 0.42, 0.008), mat(shade(legs_c, -0.18), 0.9), Vector3(0, -hip_y * 0.25, -thigh_r * 0.97))
				add(l[1], box(0.008, hip_y * 0.38, 0.008), mat(shade(legs_c, -0.18), 0.9), Vector3(0, -hip_y * 0.23, -shin_r * 0.97))
			_shoe(l[2], shoes[0], shoe, shoes[1])
		# the trunk: a tapered oval, broader in the shoulders
		var depth := 0.6 * lerpf(1.0, girth, 0.8)
		var t_top := sh_w * 0.43
		var t_bottom := (0.13 if woman else 0.165) * girth
		var trunk_m := mat(coat_c, 0.5) if kind == "gown" else (shirt if shirtsleeves else coat)
		add(chest, cyl(t_top, t_bottom, 0.5), trunk_m, Vector3(0, 0.26, 0), Vector3.ZERO, Vector3(1, 1, depth))
		if girth > 1.12 and not woman:
			add(chest, ball(t_bottom * 1.08, t_bottom * 1.6), coat, Vector3(0, 0.12, -0.03), Vector3.ZERO, Vector3(1, 1, depth * 1.1))  # a belly
		add(chest, cap(0.075 if not woman else 0.058, sh_w + 0.05), skin if bare_arms else (shirt if shirtsleeves else coat), Vector3(0, sh_y - hip_y - 0.05, 0),
			Vector3(0, 0, 90), Vector3(1, 1, 0.86))  # the shoulders
		var front := -t_top * depth * 0.98   # z of the chest's front surface near the top
		var mid_front := -(t_top + t_bottom) * 0.5 * depth
		# arms: the sleeve, a shirt cuff, the hand
		for side in [-1, 1]:
			var a := limb(chest, Vector3((sh_w * 0.5 - 0.02) * side, sh_y - hip_y - 0.04, 0.0), 0.29, arm_r, sleeve, 0.26, arm_r * 0.88, sleeve)
			arm[side] = a
			if not bare_arms and not woman:
				add(a[1], cyl(arm_r * 0.92, arm_r * 0.98, 0.03), mat(shade(coat_c, 0.25) if not shirtsleeves else shirt_c, 0.9), Vector3(0, -0.235, 0))
				add(a[2], cyl(arm_r * 0.72, arm_r * 0.78, 0.035), shirt, Vector3(0, 0.0, 0))  # the shirt cuff
			elif top.get("fur_cuffs", false):
				add(a[2], cyl(arm_r * 1.05, arm_r * 1.1, 0.05), mat(top.get("fur_collar", "5a4532"), 1.0), Vector3(0, 0.02, 0))
			if top.get("garters", false):
				add(a[0], cyl(arm_r * 1.04, arm_r * 1.04, 0.022), mat("1a1a1a", 0.6), Vector3(0, -0.13, 0))
			# the hand: a palm and a thumb, a touch bigger than life to read at this size
			var h := joint(a[2], Vector3(0, -0.02, 0))
			add(h, ball(0.047, 0.11), hand, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3(0.85, 1, 1.1))
			add(h, ball(0.018, 0.05), hand, Vector3(-0.035 * side, -0.03, -0.03))
		head.position = Vector3(0, sh_y - hip_y + 0.17, 0.0)
		chest.add_child(head)
		_garment(kind, top, coat_c, coat, coat_dark, coat_light, shirt, girth, t_top, t_bottom, depth, front, mid_front, sh_w, sh_y)
		_head(skin)
		var hat: Array = spec.get("hat", [])
		if not hat.is_empty():
			_hat(hat)
		for e in spec.get("extras", []):
			_extra(e, t_top, depth, front, sh_w)
		if spec.get("armed", false):
			_pistol()
		if spec.get("tommy", false):
			_thompson()

	func _shoe(ankle: Node3D, kind: String, m: Material, c: String) -> void:
		var s := joint(ankle, Vector3(0, -0.035, 0))
		var sole := mat(shade(c, 0.45), 0.6)
		match kind:
			"heel":
				add(s, ball(0.04, 0.05), m, Vector3(0, 0.01, -0.07), Vector3.ZERO, Vector3(0.9, 1, 2.0))
				add(s, box(0.022, 0.06, 0.022), sole, Vector3(0, -0.01, 0.03))
			"boot":
				add(s, cyl(0.058, 0.06, 0.11), m, Vector3(0, 0.03, 0))
				add(s, ball(0.06, 0.07), m, Vector3(0, -0.005, -0.08), Vector3.ZERO, Vector3(0.95, 1, 1.75))
				add(s, box(0.11, 0.022, 0.27), sole, Vector3(0, -0.035, -0.04))
			"spectator":
				add(s, ball(0.055, 0.065), mat("ece6d6", 0.4), Vector3(0, 0.0, -0.06), Vector3.ZERO, Vector3(0.95, 1, 2.1))
				add(s, ball(0.04, 0.05), m, Vector3(0, 0.01, -0.15), Vector3.ZERO, Vector3(1.1, 1, 1.2))  # the toe cap
				add(s, ball(0.045, 0.05), m, Vector3(0, 0.005, 0.03))  # the heel counter
				add(s, box(0.1, 0.018, 0.25), sole, Vector3(0, -0.03, -0.05))
			_:
				add(s, ball(0.054, 0.062), m, Vector3(0, 0.0, -0.065), Vector3.ZERO, Vector3(0.95, 1, 2.1))
				add(s, box(0.1, 0.018, 0.25), sole, Vector3(0, -0.03, -0.05))

	## The garment over the trunk: its skirt, collar, lapels, buttons, pockets, belt and seams.
	func _garment(kind: String, top: Dictionary, coat_c: String, coat: Material, coat_dark: Material, coat_light: Material,
			shirt: Material, girth: float, t_top: float, t_bottom: float, depth: float, front: float, mid_front: float,
			sh_w: float, sh_y: float) -> void:
		var length: float = top.get("length", 0.0)
		var double: bool = top.get("double", false)
		var neck_y := sh_y - hip_y - 0.02
		var tie: Array = spec.get("tie", [])
		var tie_m := mat(tie[1], 0.55) if not tie.is_empty() else null
		var seam := mat(shade(coat_c, 0.42), 0.9)
		match kind:
			"overcoat", "greatcoat", "rubbercoat", "whitecoat", "coatdress":
				# the skirt to the knee or the calf, an opening down the front, a darker hem
				var r_top := t_bottom * 1.06
				var r_bottom := t_bottom * (1.42 if kind != "whitecoat" else 1.25) + length * 0.06
				skirt = joint(hips, Vector3(0, -0.02, 0))
				add(skirt, cyl(r_top, r_bottom, length), coat, Vector3(0, -length * 0.5, 0), Vector3.ZERO, Vector3(1, 1, depth * 1.18))
				add(skirt, cyl(r_bottom * 1.01, r_bottom * 1.012, 0.025), coat_dark, Vector3(0, -length + 0.012, 0), Vector3.ZERO, Vector3(1, 1, depth * 1.18))
				var open_x := 0.05 if double else 0.0
				add(skirt, box(0.01, length * 0.95, 0.012), seam, Vector3(open_x, -length * 0.5, -(r_top + r_bottom) * 0.5 * depth * 1.18 - 0.002), Vector3(-6, 0, 0))
				add(skirt, box(0.008, length * 0.5, 0.01), seam, Vector3(0, -length * 0.7, (r_top + r_bottom) * 0.5 * depth * 1.18), Vector3(6, 0, 0))  # the back vent
				# pocket flaps at the hips
				for s in [-1, 1]:
					add(skirt, box(0.1, 0.016, 0.03), coat_dark, Vector3(0.12 * s, -0.12, -r_top * depth * 1.2 - 0.005), Vector3(-8, 0, 0))
				# the opening up the chest, buttons
				add(chest, box(0.01, 0.42, 0.012), seam, Vector3(open_x, 0.22, mid_front - 0.004), Vector3(-6, 0, 0))
				var brass: bool = top.get("brass", false)
				var btn := mat("d9b04a", 0.3, 0.75) if brass else mat(shade(coat_c, 0.5), 0.4)
				var rows := 4 if kind != "coatdress" else 3
				for i in rows:
					for s in ([-1, 1] if double else [1]):
						var bx: float = (0.07 * s if double else 0.022)
						add(chest, ball(0.016 if brass else 0.014), btn, Vector3(bx, 0.07 + i * 0.1, mid_front - 0.008 - i * 0.004))
				if brass and skirt != null:
					for i in 2:
						for s in [-1, 1]:
							add(skirt, ball(0.016), btn, Vector3(0.07 * s, -0.06 - i * 0.1, -r_top * depth * 1.2 - 0.004))
				if top.get("clasps", false):
					for i in 4:
						add(chest, box(0.06, 0.016, 0.014), mat("b8a060", 0.35, 0.7), Vector3(0.0, 0.06 + i * 0.1, mid_front - 0.01))
				# collar: turned up round the neck, or lapels open on a shirt and tie
				if top.get("collar_up", false) or kind in ["greatcoat", "rubbercoat"]:
					add(chest, cyl(0.078, 0.108, 0.1), coat_light, Vector3(0, neck_y + 0.03, 0.012))
					add(chest, ring(0.07, 0.112), coat_dark, Vector3(0, neck_y + 0.075, 0.01), Vector3(4, 0, 0), Vector3(1, 0.55, 1))
				elif kind == "whitecoat":
					add(chest, cyl(0.062, 0.075, 0.05), shirt, Vector3(0, neck_y + 0.03, 0.01))
					_tie(tie, tie_m, neck_y, front)
					_lapels(coat_light, neck_y, front, 0.16, 0.05)
				elif kind == "coatdress":
					if not top.has("fur_collar"):
						_lapels(coat_light, neck_y, front, 0.14, 0.045)
				else:
					add(chest, box(0.09, 0.11, 0.02), shirt, Vector3(0, neck_y - 0.06, front + 0.004), Vector3(-14, 0, 0))
					_tie(tie, tie_m, neck_y, front)
					_lapels(coat_light, neck_y, front, 0.2, 0.06)
				if top.has("fur_collar"):
					add(chest, ring(0.075, 0.15), mat(top.fur_collar, 1.0), Vector3(0, neck_y + 0.02, 0.0), Vector3(-8, 0, 0), Vector3(1.0, 0.85, 0.82))
				if top.get("belt", false):
					add(chest, cyl(t_bottom * 1.08, t_bottom * 1.08, 0.05), coat_dark, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 1, depth * 1.06))
					add(chest, box(0.05, 0.045, 0.014), mat("b59a5a", 0.35, 0.6), Vector3(0.0, 0.03, -t_bottom * depth * 1.08 - 0.006))
				if top.has("carnation"):
					add(chest, ball(0.022), mat(top.carnation, 0.8), Vector3(-0.1, neck_y - 0.07, front + 0.01))
				# side seams and shoulder seams
				for s in [-1, 1]:
					add(chest, box(0.008, 0.44, 0.008), seam, Vector3(t_top * 0.98 * s, 0.25, 0.0))
					add(chest, box(0.1, 0.008, 0.008), seam, Vector3(sh_w * 0.32 * s, neck_y - 0.01, 0.0), Vector3(0, 0, -12 * s))
			"suit", "jacket", "peacoat":
				# a jacket to the hip: its skirt, lapels on a shirt and tie, buttons, pockets
				var short := kind != "suit"
				var r_top := t_bottom * 1.04
				var r_bottom := t_bottom * 1.14
				var jl := length if length > 0.0 else 0.22
				skirt = joint(hips, Vector3(0, -0.02, 0))
				add(skirt, cyl(r_top, r_bottom, jl), coat, Vector3(0, -jl * 0.5 + 0.02, 0), Vector3.ZERO, Vector3(1, 1, depth * 1.12))
				add(skirt, cyl(r_bottom * 1.01, r_bottom * 1.01, 0.018), coat_dark, Vector3(0, -jl + 0.03, 0), Vector3.ZERO, Vector3(1, 1, depth * 1.12))
				if top.has("waistcoat"):
					add(chest, box(0.16, 0.22, 0.02), mat(top.waistcoat, 0.85), Vector3(0, 0.2, mid_front + 0.006), Vector3(-6, 0, 0))
				if kind == "peacoat":
					add(chest, cyl(0.08, 0.12, 0.08), coat_light, Vector3(0, neck_y + 0.03, 0.01))  # a big collar
					add(chest, ring(0.08, 0.13), coat_dark, Vector3(0, neck_y + 0.06, 0.01), Vector3(6, 0, 0), Vector3(1, 0.5, 1))
				else:
					add(chest, box(0.09, 0.13, 0.02), shirt, Vector3(0, neck_y - 0.07, front + 0.004), Vector3(-14, 0, 0))
					_tie(tie, tie_m, neck_y, front)
					_lapels(coat_light, neck_y, front, 0.24 if not short else 0.18, 0.065)
				add(chest, box(0.01, 0.3, 0.012), seam, Vector3(0.0 if not double else 0.05, 0.12, mid_front - 0.004), Vector3(-6, 0, 0))
				for i in (2 if not short else 3):
					for s in ([-1, 1] if double else [1]):
						add(chest, ball(0.013), mat(shade(coat_c, 0.5), 0.4), Vector3((0.065 * s if double else 0.02), 0.05 + i * 0.08, mid_front - 0.008))
				for s in [-1, 1]:
					add(skirt, box(0.09, 0.014, 0.025), coat_dark, Vector3(0.11 * s, -0.06, -r_top * depth * 1.13 - 0.004), Vector3(-6, 0, 0))
					add(chest, box(0.008, 0.44, 0.008), seam, Vector3(t_top * 0.98 * s, 0.25, 0.0))
				if top.has("square"):
					add(chest, box(0.04, 0.022, 0.012), mat(top.square, 0.6), Vector3(-0.11, neck_y - 0.14, front + 0.006), Vector3(-10, 0, 0))
				if top.get("watch_chain", false):
					add(chest, box(0.11, 0.006, 0.006), mat("d4b35a", 0.3, 0.8), Vector3(0.05, 0.1, mid_front - 0.012), Vector3(0, 0, 12))
			"waistcoat":
				# shirtsleeves under a waistcoat with its points and buttons
				add(chest, cyl(t_top * 1.02, t_bottom * 1.04, 0.36), coat, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3(1, 1, depth * 1.04))
				add(chest, box(0.09, 0.14, 0.02), shirt, Vector3(0, neck_y - 0.07, front + 0.003), Vector3(-14, 0, 0))
				_tie(tie, tie_m, neck_y, front)
				for i in 4:
					add(chest, ball(0.011), mat("c9b06a", 0.35, 0.6), Vector3(0.0, 0.05 + i * 0.065, mid_front - 0.01))
				for s in [-1, 1]:
					add(chest, box(0.06, 0.012, 0.02), coat_dark, Vector3(0.08 * s, 0.14, mid_front - 0.006), Vector3(-6, 0, 0))  # welt pockets
					add(chest, box(0.008, 0.36, 0.008), seam, Vector3(t_top * 0.99 * s, 0.22, 0.0))
				if top.get("watch_chain", false):
					add(chest, box(0.11, 0.006, 0.006), mat("d4b35a", 0.3, 0.8), Vector3(0.05, 0.1, mid_front - 0.014), Vector3(0, 0, 12))
				# the belt and the trousers' seat showing below
				add(chest, cyl(t_bottom * 1.02, t_bottom * 1.02, 0.04), mat("1b1714", 0.5), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1, 1, depth))
			"cardigan":
				add(chest, box(0.09, 0.13, 0.02), shirt, Vector3(0, neck_y - 0.07, front + 0.003), Vector3(-14, 0, 0))
				_tie(tie, tie_m, neck_y, front)
				add(chest, box(0.01, 0.38, 0.012), seam, Vector3(0.0, 0.18, mid_front - 0.004), Vector3(-6, 0, 0))
				for i in 4:
					add(chest, ball(0.012), mat(shade(coat_c, 0.5), 0.5), Vector3(0.02, 0.03 + i * 0.075, mid_front - 0.008))
				skirt = joint(hips, Vector3(0, -0.02, 0))
				add(skirt, cyl(t_bottom * 1.04, t_bottom * 1.1, 0.12), coat, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3(1, 1, depth * 1.08))
				add(skirt, cyl(t_bottom * 1.11, t_bottom * 1.11, 0.03), coat_dark, Vector3(0, -0.09, 0), Vector3.ZERO, Vector3(1, 1, depth * 1.08))  # the ribbed hem
			"gown":
				# a fitted bodice and a skirt flaring to the calf or the floor
				var flare := 0.2 + length * 0.12
				skirt = joint(hips, Vector3(0, -0.01, 0))
				var gown_m := mat(coat_c, 0.45)
				add(skirt, cyl(t_bottom * 1.02, flare, length), gown_m, Vector3(0, -length * 0.5, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
				add(skirt, cyl(flare * 1.01, flare * 1.01, 0.02), mat(shade(coat_c, 0.25), 0.5), Vector3(0, -length + 0.01, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
				add(chest, cyl(t_bottom * 1.06, t_bottom * 1.06, 0.035), mat(shade(coat_c, 0.3), 0.5), Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 1, depth))
				add(chest, box(0.008, length * 0.0 + 0.3, 0.008), mat(shade(coat_c, -0.2), 0.4), Vector3(0.0, 0.2, mid_front - 0.003))
				if top.has("bolero"):
					var b := mat(top.bolero, 0.85)
					add(chest, cyl(t_top * 1.05, t_top * 0.95, 0.2), b, Vector3(0, 0.36, 0.0), Vector3.ZERO, Vector3(1, 1, depth * 1.06))
					for side in [-1, 1]:
						add(arm[side][0], cap(0.05, 0.3), b, Vector3(0, -0.13, 0))
						add(arm[side][1], cap(0.045, 0.27), b, Vector3(0, -0.12, 0))
		if top.has("apron"):
			# a long apron from the chest to the knees, its strap round the neck and its ties
			var ap := mat(top.apron, 0.9)
			add(chest, box(0.26, 0.3, 0.012), ap, Vector3(0, 0.15, mid_front - 0.014), Vector3(-5, 0, 0))
			var ap_skirt := joint(hips, Vector3(0, 0, 0))
			if skirt == null:
				skirt = ap_skirt
			add(ap_skirt, box(0.34, 0.5, 0.012), ap, Vector3(0, -0.24, -t_bottom * depth - 0.02), Vector3(-5, 0, 0))
			add(chest, cyl(t_bottom * 1.05, t_bottom * 1.05, 0.025), ap, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 1, depth * 1.02))
			add(chest, box(0.018, 0.14, 0.012), ap, Vector3(0.07, neck_y - 0.06, front + 0.01), Vector3(-15, 0, -20))
			add(chest, box(0.018, 0.14, 0.012), ap, Vector3(-0.07, neck_y - 0.06, front + 0.01), Vector3(-15, 0, 20))
		if kind != "gown" and kind not in ["overcoat", "greatcoat", "rubbercoat", "whitecoat", "coatdress"] and not top.has("apron") and skirt == null:
			skirt = joint(hips, Vector3.ZERO)
		if skirt == null:
			skirt = joint(hips, Vector3.ZERO)

	func _lapels(m: Material, neck_y: float, front: float, l: float, w: float) -> void:
		for s in [-1, 1]:
			add(chest, box(w, l, 0.014), m, Vector3(0.05 * s, neck_y - l * 0.5 - 0.01, front + 0.002), Vector3(-14, 0, 22 * s))

	func _tie(tie: Array, m: Material, neck_y: float, front: float) -> void:
		if tie.is_empty():
			return
		if tie[0] == "bow":
			for s in [-1, 1]:
				add(chest, box(0.045, 0.03, 0.02), m, Vector3(0.022 * s, neck_y - 0.03, front + 0.012), Vector3(-14, 0, 15 * s))
			add(chest, ball(0.012), m, Vector3(0, neck_y - 0.03, front + 0.016))
		else:
			add(chest, box(0.022, 0.018, 0.02), m, Vector3(0, neck_y - 0.025, front + 0.012), Vector3(-14, 0, 0))  # the knot
			add(chest, box(0.032, 0.13, 0.014), m, Vector3(0, neck_y - 0.1, front + 0.009), Vector3(-14, 0, 0))

	## The head: skull, jaw, nose, ears, hair, a moustache, the neck.
	func _head(skin: Material) -> void:
		var hair: Array = spec.get("hair", ["2e1f14", "short"])
		var hm := mat(hair[0], 0.65)
		add(head, ball(0.1, 0.235), skin, Vector3(0, 0.005, 0.0), Vector3.ZERO, Vector3(0.95, 1, 1.04))
		add(head, ball(0.072, 0.1), skin, Vector3(0, -0.06, -0.035), Vector3.ZERO, Vector3(1.0, 1, 1.0))  # the jaw
		add(head, ball(0.02, 0.045), skin, Vector3(0, -0.015, -0.1), Vector3.ZERO, Vector3(1, 1, 1.2))
		for s in [-1, 1]:
			add(head, ball(0.024, 0.05), skin, Vector3(0.096 * s, -0.005, 0.01), Vector3.ZERO, Vector3(0.6, 1, 1))
		add(chest, cyl(0.048, 0.055, 0.12), skin, Vector3(0, head.position.y - 0.13, 0))
		match hair[1]:
			"short":
				add(head, ball(0.104, 0.19), hm, Vector3(0, 0.035, 0.012), Vector3.ZERO, Vector3(0.97, 1, 1.04))
			"slick":
				add(head, ball(0.103, 0.17), hm, Vector3(0, 0.045, 0.01), Vector3.ZERO, Vector3(0.96, 1, 1.06))
				add(head, box(0.006, 0.01, 0.17), mat(shade(hair[0], -0.4), 0.3), Vector3(-0.035, 0.115, 0.0), Vector3(0, 0, -15))  # the parting
			"bald":
				add(head, ring(0.06, 0.104), hm, Vector3(0, 0.0, 0.025), Vector3(-15, 0, 0), Vector3(1, 0.7, 1))
			"bob":
				add(head, ball(0.118, 0.21), hm, Vector3(0, 0.005, 0.025), Vector3.ZERO, Vector3(1.08, 1, 1.0))
				add(head, ball(0.06, 0.04), hm, Vector3(0.03, 0.1, -0.07))  # a fringe
			"waves":
				add(head, ball(0.112, 0.2), hm, Vector3(0, 0.02, 0.02), Vector3.ZERO, Vector3(1.04, 1, 1.02))
				for i in 3:
					add(head, ring(0.07 + i * 0.006, 0.09 + i * 0.006), mat(shade(hair[0], -0.15), 0.4), Vector3(0, 0.085 - i * 0.04, 0.02), Vector3(10, 0, 0), Vector3(1.05, 0.5, 1))
			"bun":
				add(head, ball(0.108, 0.19), hm, Vector3(0, 0.03, 0.02))
				add(head, ball(0.05), hm, Vector3(0, 0.03, 0.1))
		if spec.has("moustache"):
			add(head, box(0.055, 0.014, 0.014), mat(spec.moustache, 0.7), Vector3(0, -0.045, -0.098))
		if woman:
			add(head, box(0.03, 0.008, 0.008), mat("9b2b2b", 0.4), Vector3(0, -0.07, -0.085))  # lipstick

	func _hat(hat: Array) -> void:
		var m := mat(hat[1], 0.85)
		var dark := mat(hat[2] if hat.size() > 2 and hat[2] is String else shade(hat[1], 0.45), 0.7)
		match hat[0]:
			"fedora":
				var k: float = hat[3] if hat.size() > 3 else 1.0
				var h := joint(head, Vector3(0, 0.072, 0.0))
				h.rotation_degrees.x = -5.0
				# the brim, snapped down at the front and up at the back (two halves)
				var br := joint(h, Vector3.ZERO)
				add(br, cyl(0.185 * k, 0.19 * k, 0.012, 32), m, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.1))
				add(br, cyl(0.19 * k, 0.192 * k, 0.008, 32), dark, Vector3(0, -0.004, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.1))  # the bound edge
				add(h, cyl(0.082, 0.1, 0.105), m, Vector3(0, 0.055, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.15))
				add(h, cyl(0.102, 0.102, 0.032), dark, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.15))  # the band
				add(h, box(0.02, 0.03, 0.012), dark, Vector3(0.09, 0.02, 0.03))  # the bow on the band
				# the crown's centre dent and the two pinches at the front
				add(h, ball(0.06, 0.03), mat(shade(hat[1], 0.25), 0.9), Vector3(0, 0.106, 0.005), Vector3.ZERO, Vector3(0.8, 1, 1.6))
				for s in [-1, 1]:
					add(h, ball(0.022, 0.03), mat(shade(hat[1], 0.3), 0.9), Vector3(0.05 * s, 0.085, -0.075))
			"homburg":
				var h := joint(head, Vector3(0, 0.072, 0))
				add(h, cyl(0.17, 0.17, 0.012, 32), m, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1.12))
				add(h, ring(0.155, 0.185), m, Vector3(0, 0.012, 0), Vector3.ZERO, Vector3(1, 0.5, 1.12))  # the curled edge
				add(h, cyl(0.085, 0.098, 0.11), m, Vector3(0, 0.058, 0), Vector3.ZERO, Vector3(1, 1, 1.15))
				add(h, cyl(0.1, 0.1, 0.034), dark, Vector3(0, 0.022, 0), Vector3.ZERO, Vector3(1, 1, 1.15))
				add(h, box(0.012, 0.025, 0.15), mat(shade(hat[1], 0.3), 0.9), Vector3(0, 0.112, 0))  # the gutter crease
			"bowler":
				var h := joint(head, Vector3(0, 0.07, 0))
				add(h, cyl(0.15, 0.15, 0.012, 32), m, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1.12))
				add(h, ring(0.14, 0.165), m, Vector3(0, 0.01, 0), Vector3.ZERO, Vector3(1, 0.5, 1.12))
				add(h, ball(0.1, 0.13, true), m, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1, 1, 1.12))
				add(h, cyl(0.101, 0.101, 0.024), mat(shade(hat[1], -0.2), 0.5), Vector3(0, 0.012, 0), Vector3.ZERO, Vector3(1, 1, 1.12))
			"flat_cap", "newsboy":
				var h := joint(head, Vector3(0, 0.068, -0.012))
				var puff := 1.15 if hat[0] == "newsboy" else 1.0
				add(h, ball(0.122 * puff, 0.1 * puff), m, Vector3(0, 0.0, -0.012), Vector3(-8, 0, 0), Vector3(1.0, 1.0, 1.12))
				add(h, cyl(0.09, 0.09, 0.014), m, Vector3(0, -0.016, -0.12), Vector3(-12, 0, 0), Vector3(1.3, 1, 0.82))  # the peak
				add(h, box(0.008, 0.01, 0.14), mat(shade(hat[1], 0.35), 0.9), Vector3(0, 0.045 * puff, -0.02))  # the seam
				if hat[0] == "newsboy":
					add(h, ball(0.016), mat(shade(hat[1], 0.3), 0.8), Vector3(0, 0.058, -0.01))
			"watch_cap":
				var h := joint(head, Vector3(0, 0.045, 0.0))
				add(h, ball(0.112, 0.15, true), m, Vector3(0, 0.0, 0.0), Vector3.ZERO, Vector3(1, 1.1, 1.05))
				add(h, cyl(0.114, 0.114, 0.05), mat(shade(hat[1], 0.15), 0.95, 0.0, "knit"), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1, 1, 1.05))
			"police":
				var h := joint(head, Vector3(0, 0.074, 0))
				add(h, cyl(0.13, 0.1, 0.09), m, Vector3(0, 0.048, 0), Vector3(-5, 0, 0), Vector3(1, 1, 1.08))
				add(h, cyl(0.131, 0.131, 0.012), mat(shade(hat[1], 0.35), 0.6), Vector3(0, 0.092, 0), Vector3(-5, 0, 0), Vector3(1, 1, 1.08))
				add(h, cyl(0.102, 0.102, 0.032), mat("0c0c10", 0.4), Vector3(0, 0.012, 0))  # the band
				add(h, cyl(0.1, 0.1, 0.012, 26), mat("08080a", 0.2), Vector3(0, -0.006, -0.08), Vector3(14, 0, 0), Vector3(1.05, 1, 0.68))  # the visor
				add(h, box(0.05, 0.05, 0.012), mat("e0c060", 0.25, 0.8), Vector3(0, 0.055, -0.118), Vector3(-5, 0, 0))  # the badge
				add(h, box(0.1, 0.008, 0.01), mat("d9b04a", 0.3, 0.75), Vector3(0, 0.014, -0.103))  # the chin cord
			"cloche":
				var h := joint(head, Vector3(0, 0.03, 0.0))
				add(h, ball(0.122, 0.2), m, Vector3(0, 0.02, 0.0), Vector3.ZERO, Vector3(1, 1, 1.02))
				add(h, cyl(0.135, 0.15, 0.03, 28), m, Vector3(0, -0.05, -0.01), Vector3(-6, 0, 0))
				add(h, cyl(0.124, 0.124, 0.024), dark, Vector3(0, -0.015, 0))
				add(h, ball(0.022), dark, Vector3(0.1, -0.01, -0.03))
			"small_hat":
				var h := joint(head, Vector3(0.03, 0.085, -0.01))
				h.rotation_degrees = Vector3(-6, 0, -16)
				add(h, cyl(0.15, 0.15, 0.012, 26), m, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.9))
				add(h, ball(0.085, 0.09, true), m, Vector3(0, 0.004, 0.0))
				add(h, ring(0.075, 0.09), mat(shade(hat[1], -0.3), 0.5), Vector3(0, 0.01, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
				add(h, box(0.018, 0.012, 0.22), mat(hat[2], 0.8), Vector3(0.09, 0.05, 0.03), Vector3(25, 20, 0))  # the feather
			"beret":
				var h := joint(head, Vector3(0.015, 0.08, 0.0))
				h.rotation_degrees = Vector3(0, 0, -10)
				add(h, ball(0.135, 0.07), m, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1.05))
				add(h, ball(0.012), m, Vector3(0, 0.035, 0))
			"headband":
				add(head, ring(0.098, 0.115), m, Vector3(0, 0.04, 0.0), Vector3(-12, 0, 0), Vector3(1, 0.4, 1.05))
				add(head, ball(0.025), mat(hat[2], 0.3, 0.6), Vector3(0.075, 0.05, -0.07))
			"eyeshade":
				add(head, ring(0.098, 0.112), mat("1a1a1a", 0.5), Vector3(0, 0.04, 0.0), Vector3(-10, 0, 0), Vector3(1, 0.4, 1.05))
				add(head, cyl(0.1, 0.1, 0.008, 24), mat(hat[1], 0.4), Vector3(0, 0.038, -0.11), Vector3(18, 0, 0), Vector3(1.0, 1, 0.75))
			"fire_helmet":
				var h := joint(head, Vector3(0, 0.07, 0.0))
				add(h, ball(0.12, 0.16, true), m, Vector3.ZERO, Vector3(-6, 0, 0), Vector3(1, 1, 1.15))
				add(h, cyl(0.17, 0.17, 0.014, 30), m, Vector3(0, -0.005, 0.07), Vector3(-10, 0, 0), Vector3(1.0, 1, 1.5))  # the long back brim
				add(h, box(0.012, 0.04, 0.24), mat(shade(hat[1], -0.25), 0.4), Vector3(0, 0.085, 0.0))  # the comb
				add(h, box(0.075, 0.08, 0.012), mat(hat[2], 0.35, 0.7), Vector3(0, 0.05, -0.135), Vector3(-25, 0, 0))  # the front shield

	func _extra(e: Array, t_top: float, depth: float, front: float, sh_w: float) -> void:
		var neck_y := head.position.y - 0.19
		match e[0]:
			"scarf":
				add(chest, ring(0.06, 0.11), mat(e[1], 0.95, 0.0, "knit"), Vector3(0, neck_y + 0.03, 0.0), Vector3(-6, 0, 0), Vector3(1, 0.8, 0.95))
				add(chest, box(0.06, 0.22, 0.018), mat(e[1], 0.95, 0.0, "knit"), Vector3(0.06, neck_y - 0.1, front - 0.012), Vector3(-10, 0, 8))  # an end hanging down
			"stole":
				add(chest, ring(0.09, 0.2), mat(e[1], 1.0), Vector3(0, neck_y + 0.0, 0.0), Vector3(-6, 0, 0), Vector3(1.05, 0.9, 0.72))
			"wrap":
				add(chest, ring(0.1, 0.19), mat(e[1], 0.9), Vector3(0, neck_y - 0.06, 0.02), Vector3(-12, 0, 0), Vector3(1.08, 0.8, 0.7))
			"handbag":
				add(arm[-1][1], box(0.05, 0.11, 0.16), mat(e[1], 0.45), Vector3(-0.045, -0.2, 0.0))
				add(arm[-1][1], ring(0.035, 0.045), mat("c9a85a", 0.35, 0.6), Vector3(-0.045, -0.14, 0.0), Vector3(0, 0, 90))
			"pearls":
				add(chest, ring(0.065, 0.075), mat("f2efe6", 0.25), Vector3(0, neck_y - 0.02, -0.01), Vector3(-25, 0, 0), Vector3(1, 1, 1))
			"star":
				add(chest, box(0.055, 0.06, 0.014), mat("ead27a", 0.25, 0.85), Vector3(-0.11, neck_y - 0.1, front + 0.006), Vector3(-12, 0, 45))
			"sam_browne":
				var leather := mat("4a2a14", 0.45)
				add(chest, box(0.04, 0.62, 0.016), leather, Vector3(0.0, 0.26, -t_top * depth - 0.006), Vector3(-8, 0, 36))
				add(chest, box(0.04, 0.62, 0.016), leather, Vector3(0.0, 0.26, t_top * depth + 0.01), Vector3(8, 0, 36))
				add(chest, cyl(0.2, 0.2, 0.06), leather, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 1, depth * 1.12))
				add(chest, box(0.05, 0.05, 0.014), mat("d9b04a", 0.3, 0.75), Vector3(0, 0.03, -0.2 * depth * 1.12 - 0.008))
			"holster":
				var j := joint(hips, Vector3(0.2, 0.02, 0.04))
				add(j, box(0.05, 0.17, 0.09), mat("4a2a14", 0.45), Vector3(0, -0.06, 0), Vector3(0, 0, 8))
				add(j, box(0.03, 0.05, 0.06), mat("1a1a1c", 0.35, 0.5), Vector3(0, 0.03, 0))  # the butt of the revolver
			"nightstick":
				var j := joint(hips, Vector3(-0.21, 0.0, 0.02))
				add(j, cyl(0.018, 0.018, 0.5), mat("3a2412", 0.35), Vector3(0, -0.2, 0), Vector3(8, 0, -6))
				add(j, ring(0.012, 0.022), mat("1a1a1a", 0.5), Vector3(0, 0.0, 0))

	func _pistol() -> void:
		var metal := mat("212226", 0.35, 0.6)
		pistol_node = joint(arm[1][2], Vector3(0, -0.07, 0))
		add(pistol_node, box(0.034, 0.11, 0.045), mat("3a2418", 0.5), Vector3(0, -0.01, 0.0))   # the grip in the fist
		add(pistol_node, box(0.032, 0.21, 0.05), metal, Vector3(0, -0.1, -0.02))               # slide and barrel along the arm
		add(pistol_node, ball(0.008), mat("d8d0b8", 0.4), Vector3(0, -0.205, -0.03))           # the muzzle catching the light
		pistol_node.visible = false

	## The Thompson: walnut stock and grip, the receiver, the finned barrel, the drum.
	func _thompson() -> void:
		var metal := mat("1d1e22", 0.35, 0.65)
		var wood := mat("6a3d1f", 0.5)
		tommy_node = joint(chest, Vector3(0.06, 0.12, -0.1))
		add(tommy_node, box(0.05, 0.06, 0.3), metal, Vector3(0, 0, -0.1))                    # the receiver
		add(tommy_node, cyl(0.02, 0.02, 0.3), metal, Vector3(0, 0.0, -0.38), Vector3(90, 0, 0))  # the barrel
		add(tommy_node, cyl(0.028, 0.028, 0.14), mat("2a2b30", 0.5, 0.5), Vector3(0, 0.0, -0.32), Vector3(90, 0, 0))  # the fins
		add(tommy_node, cyl(0.085, 0.085, 0.05), metal, Vector3(0, -0.06, -0.06), Vector3(0, 0, 90))  # the drum
		add(tommy_node, box(0.04, 0.09, 0.05), wood, Vector3(0, -0.06, -0.24))                # the fore-grip
		add(tommy_node, box(0.045, 0.07, 0.22), wood, Vector3(0, -0.02, 0.14))               # the stock
		tommy_node.visible = false

	# ------------------------------------------------------------ posing

	## Faces the game's angle `facing` (0 east, clockwise on screen): forward (-Z) to (cos, 0, sin).
	func face(facing: float) -> void:
		root.rotation.y = -(facing + PI * 0.5)

	func stand_up() -> void:
		root.rotation = Vector3.ZERO
		root.position = Vector3.ZERO

	## A sheet's column: kind "" (0 standing, 1-8 walking, 9 seated), "aim" / "tommy" (0 standing,
	## 1-8 walking with the gun), "down" (lying on the ground).
	func pose(kind: String, c: int) -> void:
		stand_up()
		var walking := c >= 1 and c <= WALK
		var ph := TAU * float(c - 1) / WALK if walking else 0.0
		var skirted := woman
		for side in [-1, 1]:
			var p := ph + (0.0 if side == 1 else PI)
			var swing := sin(p) * (23.0 if walking else 0.0) * (0.75 if skirted else 1.0)
			var lift := maxf(0.0, -cos(p)) if walking else 0.0  # the knee bends as the leg swings through
			leg[side][0].rotation_degrees = Vector3(swing, 0, (4.0 if not skirted else 1.0) * side if not walking else 0.0)
			leg[side][1].rotation_degrees = Vector3(-(8.0 + lift * 34.0) if walking else -3.0, 0, 0)
			leg[side][2].rotation_degrees = Vector3((swing * -0.4) if walking else 0.0, 0, 0)
		hips.position = Vector3(0, hip_y - (absf(sin(ph)) * 0.025 if walking else 0.0), 0)
		hips.rotation_degrees = Vector3.ZERO
		chest.rotation_degrees = Vector3(4.0, sin(ph) * (7.0 if walking else 0.0), 0)
		if skirt != null:
			skirt.scale = Vector3.ONE
			skirt.rotation_degrees = Vector3(0, sin(ph) * (-5.0 if walking else 0.0), sin(ph) * (2.0 if walking and skirted else 0.0))
		head.rotation_degrees = Vector3(0, -chest.rotation_degrees.y * 0.6, 0)
		for side in [-1, 1]:
			var p := ph + (PI if side == 1 else 0.0)
			var swing := sin(p) * (22.0 if walking else 0.0)
			arm[side][0].rotation_degrees = Vector3(swing, 0, (4.0 if walking else 6.0) * side)
			arm[side][1].rotation_degrees = Vector3(18.0 + maxf(0.0, swing) * 0.7, 0, 0)
		if spec.get("extras", []).any(func(e: Array) -> bool: return e[0] == "handbag"):
			arm[-1][0].rotation_degrees = Vector3(-4, 0, -10)    # the bag held in the crook of the arm
			arm[-1][1].rotation_degrees = Vector3(55, 0, 0)
		if pistol_node != null:
			pistol_node.visible = kind == "aim"
		if tommy_node != null:
			tommy_node.visible = kind == "tommy"
		match kind:
			"":
				if c == 9:
					_sit()
			"aim":
				# the right arm straight out at the target, the body turned in behind it
				chest.rotation_degrees.y = -14.0 + chest.rotation_degrees.y * 0.3
				head.rotation_degrees.y = 12.0
				# yawed back against the chest's turn: the arm runs along the facing (the shot's line)
				arm[1][0].rotation_degrees = Vector3(88, -chest.rotation_degrees.y, 0)
				arm[1][1].rotation_degrees = Vector3(4, 0, 0)
				arm[-1][0].rotation_degrees = Vector3(-6 + sin(ph) * (8.0 if walking else 0.0), 0, -8)
				arm[-1][1].rotation_degrees = Vector3(30, 0, 0)
			"tommy":
				# held at the hip, both hands on it, the muzzle along the facing
				chest.rotation_degrees.y = sin(ph) * 2.0
				head.rotation_degrees.y = 0.0
				arm[1][0].rotation_degrees = Vector3(28, 0, 4)
				arm[1][1].rotation_degrees = Vector3(62, 0, 0)
				arm[-1][0].rotation_degrees = Vector3(55, 0, -12)
				arm[-1][1].rotation_degrees = Vector3(38, 25, 0)
			"down":
				_lie()

	## Seated on a chair: the hips at the chair (the cell's centre), the thighs forward, the shins down.
	func _sit() -> void:
		hips.position = Vector3(0, 0.47, 0.0)
		chest.rotation_degrees = Vector3(-3.0, 0, 0)
		head.rotation_degrees = Vector3(4.0, 0, 0)
		for side in [-1, 1]:
			leg[side][0].rotation_degrees = Vector3(86, 0, 5.0 * side)
			leg[side][1].rotation_degrees = Vector3(-88, 0, 0)
			leg[side][2].rotation_degrees = Vector3(0, 0, 0)
			arm[side][0].rotation_degrees = Vector3(26, 0, 8.0 * side)
			arm[side][1].rotation_degrees = Vector3(48, 0, 0)
		if skirt != null:
			# the coat's or the dress's skirt over the lap; a long one folds over the knees
			var long := float(spec.get("top", {}).get("length", 0.0)) > 0.5
			skirt.rotation_degrees = Vector3(74, 0, 0)
			skirt.scale = Vector3(1, (0.72 if woman else 0.55) if long else 0.9, 1)

	## Lying on the back, a little twisted, an arm flung out.
	func _lie() -> void:
		root.rotation_degrees = Vector3(-90, 0, 0)
		root.position = Vector3(0, 0.14, 0.88)
		for side in [-1, 1]:
			leg[side][0].rotation_degrees = Vector3(4, 0, 8.0 * side)
			leg[side][1].rotation_degrees = Vector3(-10.0 if side == 1 else -35.0, 0, 0)
			arm[side][0].rotation_degrees = Vector3(10, 0, (70.0 if side == 1 else 25.0) * side)
			arm[side][1].rotation_degrees = Vector3(30, 0, 0)
		head.rotation_degrees = Vector3(0, 25, 0)
		chest.rotation_degrees = Vector3(0, 0, 4)


## Small fabric textures mapped over the figures (triplanar): tweed, stripes, a check, a knit.
class Weave:
	const SCALE := {"tweed": 9.0, "pinstripe": 5.0, "chalk": 4.0, "check": 5.0, "knit": 10.0, "herringbone": 8.0}
	static var _cache := {}

	static func texture(pattern: String, c: Color) -> ImageTexture:
		var key := pattern + c.to_html()
		if _cache.has(key):
			return _cache[key]
		var n := 32
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(pattern)
		for y in n:
			for x in n:
				var k := 1.0
				match pattern:
					"tweed":
						k = 1.0 + rng.randf_range(-0.16, 0.16) + (0.08 if (x + y * 3) % 7 == 0 else 0.0)
					"pinstripe":
						k = 1.32 if x % 8 == 0 else 1.0
					"chalk":
						k = 1.22 if x % 11 < 2 else 1.0
					"check":
						k = 1.0 + (0.12 if x % 8 < 2 else 0.0) + (0.12 if y % 8 < 2 else 0.0)
					"knit":
						k = 1.0 + (0.1 if (x % 4 < 2) == (y % 3 == 0) else -0.04)
					"herringbone":
						k = 1.0 + (0.08 if ((x + (y if (x / 4) % 2 == 0 else -y)) % 6) < 3 else -0.05)
				img.set_pixel(x, y, Color(c.r * k, c.g * k, c.b * k, 1.0).clamp())
		var t := ImageTexture.create_from_image(img)
		_cache[key] = t
		return t
