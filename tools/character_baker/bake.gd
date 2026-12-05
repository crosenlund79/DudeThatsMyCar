extends SceneTree
## Character pilot: bakes low-poly 3D people of 1932 into 2D sprite sheets for the game.
##
##   xvfb-run -a godot --path tools/character_baker --rendering-driver opengl3 -s bake.gd -- <out_dir> [--tilt=30]
##
## Each person is built from simple shapes (hat, coat, limbs on joints), posed frame by frame
## (idle, an eight-frame walk, the gun held out, the gun held out while walking) and rendered
## with an orthographic camera tilted TILT degrees from straight down - the characters only, the
## game's camera is unchanged - from DIRS directions. A second, flat sheet is rendered straight
## down facing right (the game turns it, as it turns the current sprites), for comparison.
## The raw renders (RAW px a cell) go to <out_dir>/raw_<who>.png and raw_<who>_flat.png;
## paint.py turns them into the game's sheets (outline, painterly finish, CELL px a cell).
##
## Nothing here is used by the game at run time.

const RAW := 256           # rendered cell (px), downsampled 2x by paint.py
const DIRS := 16
const TILT := 30.0         # degrees from straight down
const HALF_SPAN := 1.25    # metres from the cell's centre (the feet) to its edge
const COLS := 18           # 0 idle, 1-8 walk, 9 aim, 10-17 aim while walking
## The tilted sheets put the feet FEET_DROP metres below the cell's centre (room above for a
## raised arm): in the game the sprite is lifted by FEET_DROP / (2 * HALF_SPAN) of a cell.
const FEET_DROP := 0.35

var vp: SubViewport
var cam: Camera3D
var stage: Node3D
var out_dir := ""
## The tilt this bake uses (--tilt=N; the scale-and-coherence check baked 20 as well).
var tilt := TILT


func _initialize() -> void:
	out_dir = "user://bake"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tilt="):
			tilt = a.trim_prefix("--tilt=").to_float()
		else:
			out_dir = a
	_run.call_deferred()


func _run() -> void:
	_build_stage()
	for who in ["mercer", "man", "cop", "woman"]:
		var rig := Rig.new(who)
		stage.add_child(rig.root)
		await _bake(rig, who)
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
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	# the key light comes the way the game's shadows say (from the upper left of the screen)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.35
	key.light_color = Color(1.0, 0.95, 0.86)
	stage.add_child(key)
	key.look_at_from_position(Vector3(-0.55, 1.35, -0.835) * 4.0, Vector3.ZERO, Vector3.UP)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.28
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


## Points the camera: `degrees` from straight down, from the south (the bottom of the screen).
func _aim_camera(degrees: float) -> void:
	var t := deg_to_rad(degrees)
	# the screen's up, in the world; the camera looks at a point that far above the feet
	var up := Vector3(0.0, sin(t), -cos(t))
	var target := up * (FEET_DROP if degrees > 0.0 else 0.0)
	var from := target + Vector3(0.0, cos(t), sin(t)) * 10.0
	cam.look_at_from_position(from, target, Vector3(0, 0, -1) if degrees < 89.0 else Vector3.UP)


func _bake(rig: Rig, who: String) -> void:
	var sheet := Image.create(RAW * COLS, RAW * DIRS, false, Image.FORMAT_RGBA8)
	_aim_camera(tilt)
	for d in DIRS:
		var facing := TAU * d / DIRS  # the game's angle: 0 east, clockwise on screen
		for c in COLS:
			rig.pose(c)
			rig.face(facing)
			sheet.blit_rect(await _grab(), Rect2i(0, 0, RAW, RAW), Vector2i(c * RAW, d * RAW))
	sheet.save_png(out_dir.path_join("raw_%s.png" % who))
	# straight down, facing east: the game rotates this one
	var flat := Image.create(RAW * COLS, RAW, false, Image.FORMAT_RGBA8)
	_aim_camera(0.0)
	for c in COLS:
		rig.pose(c)
		rig.face(0.0)
		flat.blit_rect(await _grab(), Rect2i(0, 0, RAW, RAW), Vector2i(c * RAW, 0))
	flat.save_png(out_dir.path_join("raw_%s_flat.png" % who))
	print("baked ", who)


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
	var body := Node3D.new()      # bobs and sways
	var chest := Node3D.new()     # twists
	var head := Node3D.new()
	var skirt: Node3D             # the coat's or the dress's skirt (follows the hips)
	var arm := {}                 # side -> [shoulder, elbow]
	var leg := {}                 # side -> [hip, knee, ankle]
	var gun: Node3D
	var who := ""
	var mats := {}

	func _init(p_who: String) -> void:
		who = p_who
		root.add_child(body)
		match who:
			"mercer": _mercer()
			"man": _man()
			"cop": _cop()
			"woman": _woman()

	# ------------------------------------------------------------ materials and shapes

	func mat(name: String, c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
		if mats.has(name):
			return mats[name]
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		m.metallic = metal
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
		mats[name] = m
		return m

	static func add(parent: Node3D, mesh: Mesh, m: Material, at := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.position = at
		mi.rotation_degrees = rot
		mi.scale = sc
		parent.add_child(mi)
		return mi

	static func cyl(top: float, bottom: float, h: float, segs := 20) -> CylinderMesh:
		var c := CylinderMesh.new()
		c.top_radius = top
		c.bottom_radius = bottom
		c.height = h
		c.radial_segments = segs
		c.rings = 1
		return c

	static func cap(r: float, h: float) -> CapsuleMesh:
		var c := CapsuleMesh.new()
		c.radius = r
		c.height = maxf(h, r * 2.0)
		c.radial_segments = 14
		c.rings = 6
		return c

	static func ball(r: float, h := -1.0, hemi := false) -> SphereMesh:
		var s := SphereMesh.new()
		s.radius = r
		s.height = r * 2.0 if h < 0.0 else h
		s.radial_segments = 18
		s.rings = 10
		s.is_hemisphere = hemi
		return s

	static func box(x: float, y: float, z: float) -> BoxMesh:
		var b := BoxMesh.new()
		b.size = Vector3(x, y, z)
		return b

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

	## The common frame: hips at `hip_y`, shoulders `sh_w` apart at `sh_y`.
	func frame(hip_y: float, sh_y: float, sh_w: float, arm_m: Material, hand_m: Material, leg_m: Material, shin_m: Material,
			shoe_m: Material, thigh_r := 0.068, shin_r := 0.056, arm_r := 0.056, shoe := Vector3(0.1, 0.075, 0.25)) -> void:
		body.position.y = hip_y
		body.add_child(chest)
		for side in [-1, 1]:
			var l := limb(body, Vector3(0.09 * side, 0.0, 0.0), hip_y * 0.5, thigh_r, leg_m, hip_y * 0.47, shin_r, shin_m)
			add(l[2], box(shoe.x, shoe.y, shoe.z), shoe_m, Vector3(0, -0.01, -shoe.z * 0.28))
			leg[side] = l
			var a := limb(chest, Vector3((sh_w * 0.5 - 0.02) * side, sh_y - hip_y - 0.03, 0.0), 0.29, arm_r, arm_m, 0.26, arm_r * 0.9, arm_m)
			add(a[2], ball(0.046, 0.1), hand_m, Vector3(0, -0.04, 0))
			arm[side] = a
		head.position = Vector3(0, sh_y - hip_y + 0.17, 0.0)
		chest.add_child(head)

	## A face that reads from above: skin, a little nose, ears, hair under the hat.
	func make_head(skin: Material, hair: Material, hair_back := true) -> void:
		add(head, ball(0.104, 0.24), skin, Vector3(0, 0.0, 0))
		add(head, ball(0.022, 0.04), skin, Vector3(0, -0.01, -0.1))
		for s in [-1, 1]:
			add(head, ball(0.025, 0.05), skin, Vector3(0.1 * s, 0.0, 0.01))
		if hair_back:
			add(head, ball(0.108, 0.22), hair, Vector3(0, 0.025, 0.02))
		add(chest, cyl(0.05, 0.055, 0.12), skin, Vector3(0, head.position.y - 0.13, 0))

	func fedora(m: Material, band: Material, crown := 0.105) -> void:
		var h := joint(head, Vector3(0, 0.07, 0.0))
		h.rotation_degrees.x = -4.0  # the brim snapped down at the front
		add(h, cyl(0.19, 0.19, 0.014, 28), m, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.12))
		add(h, cyl(0.078, 0.098, crown), m, Vector3(0, crown * 0.5, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.15))
		add(h, cyl(0.1, 0.1, 0.03), band, Vector3(0, 0.022, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.15))
		# the pinch and the dent in the crown
		add(h, box(0.05, 0.03, 0.17), band, Vector3(0, crown + 0.002, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 1.0)).visible = false
		add(h, ball(0.07, 0.04), m, Vector3(0, crown - 0.005, 0.0), Vector3.ZERO, Vector3(1.0, 0.6, 1.5))

	func pistol(side := 1) -> void:
		var metal := mat("gunmetal", Color(0.13, 0.13, 0.15), 0.35, 0.6)
		gun = joint(arm[side][2], Vector3(0, -0.07, 0))
		add(gun, box(0.032, 0.11, 0.045), metal, Vector3(0, -0.01, 0.0))      # the grip in the fist
		add(gun, box(0.03, 0.2, 0.05), metal, Vector3(0, -0.1, -0.02))        # slide / barrel along the arm
		gun.rotation_degrees.x = 0.0
		gun.visible = false

	# ------------------------------------------------------------ the four

	## Danny "Dimes" Mercer: a brown fedora, a long slate-blue overcoat, belted, the collar up,
	## a white collar and a red tie showing in front.
	func _mercer() -> void:
		var coat := mat("coat", Color(0.25, 0.3, 0.4))
		var coat_dark := mat("coat_dark", Color(0.17, 0.2, 0.27))
		var trousers := mat("trousers", Color(0.16, 0.16, 0.19))
		var shoe := mat("shoe", Color(0.1, 0.07, 0.05), 0.4)
		var skin := mat("skin", Color(0.86, 0.66, 0.52))
		frame(0.95, 1.45, 0.48, coat, skin, trousers, trousers, shoe)
		_trunk(coat, 0.205, 0.17, 0.62)
		add(chest, cap(0.078, 0.5), coat, Vector3(0, 0.45, 0), Vector3(0, 0, 90), Vector3(1, 1, 0.85))  # shoulders
		add(chest, cyl(0.172, 0.172, 0.055), coat_dark, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 1, 0.66))  # belt
		add(chest, cyl(0.075, 0.105, 0.09), coat_dark, Vector3(0, 0.52, 0.01))  # collar turned up
		add(chest, box(0.07, 0.1, 0.02), mat("shirt", Color(0.92, 0.9, 0.84)), Vector3(0, 0.4, -0.115), Vector3(-12, 0, 0))
		add(chest, box(0.028, 0.1, 0.02), mat("tie", Color(0.62, 0.12, 0.1)), Vector3(0, 0.38, -0.122), Vector3(-12, 0, 0))
		skirt = joint(body, Vector3(0, -0.02, 0))
		add(skirt, cyl(0.185, 0.245, 0.56), coat, Vector3(0, -0.28, 0), Vector3.ZERO, Vector3(1, 1, 0.72))
		add(skirt, box(0.012, 0.5, 0.02), coat_dark, Vector3(0, -0.28, -0.15), Vector3(-6, 0, 0))  # the coat's opening
		make_head(skin, mat("hair", Color(0.18, 0.12, 0.08)))
		fedora(mat("hat", Color(0.36, 0.25, 0.17)), mat("band", Color(0.08, 0.06, 0.05)))
		pistol()

	## A working man of the ward: a flat cap, a short brown tweed jacket, grey trousers, a pale shirt.
	func _man() -> void:
		var jacket := mat("jacket", Color(0.45, 0.34, 0.24))
		var trousers := mat("trousers", Color(0.4, 0.4, 0.42))
		var shoe := mat("shoe", Color(0.22, 0.14, 0.08), 0.5)
		var skin := mat("skin", Color(0.84, 0.64, 0.5))
		frame(0.94, 1.44, 0.46, jacket, skin, trousers, trousers, shoe, 0.07, 0.058)
		_trunk(jacket, 0.2, 0.175, 0.62)
		add(chest, cap(0.074, 0.46), jacket, Vector3(0, 0.44, 0), Vector3(0, 0, 90), Vector3(1, 1, 0.85))
		skirt = joint(body, Vector3(0, -0.02, 0))
		add(skirt, cyl(0.178, 0.19, 0.2), jacket, Vector3(0, -0.08, 0), Vector3.ZERO, Vector3(1, 1, 0.7))
		add(chest, box(0.09, 0.12, 0.02), mat("shirt", Color(0.85, 0.82, 0.72)), Vector3(0, 0.4, -0.112), Vector3(-12, 0, 0))
		add(chest, cyl(0.06, 0.08, 0.06), mat("scarf", Color(0.55, 0.2, 0.15)), Vector3(0, 0.52, 0))  # a muffler
		make_head(skin, mat("hair", Color(0.3, 0.2, 0.12)))
		# the flat cap: a soft crown pulled forward over a short peak
		var cp := joint(head, Vector3(0, 0.07, -0.01))
		var cloth := mat("cap", Color(0.3, 0.3, 0.27))
		add(cp, ball(0.125, 0.1), cloth, Vector3(0, 0.0, -0.01), Vector3(-8, 0, 0), Vector3(1.0, 1.0, 1.12))
		add(cp, cyl(0.09, 0.09, 0.014), cloth, Vector3(0, -0.015, -0.12), Vector3(-10, 0, 0), Vector3(1.3, 1, 0.85))
		add(cp, ball(0.015), cloth, Vector3(0, 0.05, -0.02))

	## A Chicago patrolman: the peaked cap, a long navy greatcoat, two rows of brass buttons,
	## a Sam Browne belt, the star on his chest, the nightstick at his side.
	func _cop() -> void:
		var coat := mat("coat", Color(0.13, 0.17, 0.33))
		var trousers := mat("trousers", Color(0.1, 0.12, 0.22))
		var shoe := mat("shoe", Color(0.06, 0.05, 0.05), 0.3)
		var skin := mat("skin", Color(0.88, 0.68, 0.55))
		var brass := mat("brass", Color(0.9, 0.72, 0.3), 0.3, 0.7)
		var leather := mat("leather", Color(0.32, 0.18, 0.09), 0.5)
		frame(0.95, 1.47, 0.5, coat, skin, trousers, trousers, shoe, 0.07, 0.058, 0.058)
		_trunk(coat, 0.215, 0.18, 0.64)
		add(chest, cap(0.08, 0.52), coat, Vector3(0, 0.47, 0), Vector3(0, 0, 90), Vector3(1, 1, 0.85))
		add(chest, cyl(0.075, 0.1, 0.08), coat, Vector3(0, 0.54, 0.01))  # a high collar
		add(chest, cyl(0.185, 0.185, 0.06), leather, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 1, 0.68))  # the belt
		add(chest, box(0.04, 0.6, 0.02), leather, Vector3(0.0, 0.26, -0.115), Vector3(-8, 0, 38))  # the cross strap
		add(chest, box(0.04, 0.6, 0.02), leather, Vector3(0.0, 0.26, 0.12), Vector3(8, 0, -38))
		for row in 4:
			for s in [-1, 1]:
				add(chest, ball(0.016), brass, Vector3(0.065 * s, 0.1 + row * 0.1, -0.122 + row * 0.004))
		add(chest, box(0.05, 0.055, 0.02), brass, Vector3(-0.11, 0.36, -0.105), Vector3(-10, 0, 0))  # the star
		skirt = joint(body, Vector3(0, -0.02, 0))
		add(skirt, cyl(0.195, 0.255, 0.58), coat, Vector3(0, -0.29, 0), Vector3.ZERO, Vector3(1, 1, 0.72))
		for row in 2:
			for s in [-1, 1]:
				add(skirt, ball(0.016), brass, Vector3(0.065 * s, -0.06 - row * 0.1, -0.145))
		var stick := joint(body, Vector3(0.21, 0.0, 0.02))
		add(stick, cyl(0.018, 0.018, 0.48), mat("stick", Color(0.2, 0.12, 0.06), 0.4), Vector3(0, -0.2, 0), Vector3(8, 0, 6))
		make_head(skin, mat("hair", Color(0.25, 0.18, 0.12)))
		# the peaked cap: a crown flaring to a flat top, the black visor, the badge
		var cp := joint(head, Vector3(0, 0.075, 0))
		var navy := mat("cap", Color(0.1, 0.12, 0.24))
		add(cp, cyl(0.125, 0.1, 0.09), navy, Vector3(0, 0.045, 0), Vector3(-5, 0, 0), Vector3(1, 1, 1.08))
		add(cp, cyl(0.101, 0.101, 0.03), mat("capband", Color(0.05, 0.05, 0.06)), Vector3(0, 0.01, 0))
		add(cp, cyl(0.1, 0.1, 0.012, 24), mat("visor", Color(0.03, 0.03, 0.03), 0.25), Vector3(0, -0.005, -0.08), Vector3(12, 0, 0), Vector3(1.05, 1, 0.65))
		add(cp, box(0.04, 0.04, 0.01), brass, Vector3(0, 0.05, -0.11), Vector3(-5, 0, 0))
		pistol()

	## A woman of the night town: a small hat tilted over a red-brown bob, a fur stole, a fitted
	## wine-red coat dress to the calf, gloves, heels, a handbag on her arm.
	func _woman() -> void:
		var dress := mat("dress", Color(0.5, 0.12, 0.15))
		var dress_dark := mat("dress_dark", Color(0.32, 0.07, 0.09))
		var stockings := mat("stockings", Color(0.7, 0.55, 0.47))
		var shoe := mat("shoe", Color(0.15, 0.05, 0.05), 0.35)
		var skin := mat("skin", Color(0.9, 0.72, 0.6))
		var glove := mat("glove", Color(0.12, 0.1, 0.1), 0.5)
		frame(0.93, 1.38, 0.38, dress, glove, dress, stockings, shoe, 0.058, 0.045, 0.047, Vector3(0.08, 0.08, 0.2))
		_trunk(dress, 0.165, 0.125, 0.66)
		add(chest, cap(0.06, 0.38), dress, Vector3(0, 0.38, 0), Vector3(0, 0, 90), Vector3(1, 1, 0.85))
		add(chest, cyl(0.13, 0.13, 0.045), dress_dark, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 1, 0.68))  # the waist
		# the fur stole round the shoulders
		var fur := mat("fur", Color(0.88, 0.84, 0.76), 1.0)
		var stole := TorusMesh.new()
		stole.inner_radius = 0.09
		stole.outer_radius = 0.2
		stole.rings = 18
		stole.ring_segments = 10
		add(chest, stole, fur, Vector3(0, 0.42, 0.0), Vector3(-6, 0, 0), Vector3(1.05, 0.9, 0.72))
		skirt = joint(body, Vector3(0, -0.01, 0))
		add(skirt, cyl(0.135, 0.27, 0.62), dress, Vector3(0, -0.31, 0), Vector3.ZERO, Vector3(1, 1, 0.78))
		add(skirt, cyl(0.272, 0.272, 0.03), dress_dark, Vector3(0, -0.6, 0), Vector3.ZERO, Vector3(1, 1, 0.78))  # the hem
		make_head(skin, mat("hair", Color(0.45, 0.17, 0.08)), false)
		var hair := mat("hair", Color(0.45, 0.17, 0.08))
		add(head, ball(0.118, 0.2), hair, Vector3(0, 0.0, 0.03), Vector3.ZERO, Vector3(1.08, 1, 1.0))  # the bob
		# the little hat, tilted over one eye, a feather
		var hp := joint(head, Vector3(0.03, 0.085, -0.01))
		hp.rotation_degrees = Vector3(-6, 0, -16)
		var felt := mat("hat", Color(0.1, 0.08, 0.09))
		add(hp, cyl(0.15, 0.15, 0.012, 24), felt, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.9))
		add(hp, ball(0.085, 0.09, true), felt, Vector3(0, 0.004, 0.0))
		add(hp, box(0.016, 0.012, 0.2), mat("feather", Color(0.85, 0.7, 0.3)), Vector3(0.09, 0.05, 0.03), Vector3(25, 20, 0))
		# the handbag on the left arm
		add(arm[-1][1], box(0.05, 0.12, 0.17), mat("bag", Color(0.12, 0.1, 0.1), 0.45), Vector3(-0.04, -0.2, 0.0))
		add(chest, ball(0.02), mat("pearls", Color(0.95, 0.93, 0.88), 0.3), Vector3(0, 0.36, -0.1))

	## The trunk from the hips to the shoulders: a tapered oval.
	func _trunk(m: Material, top: float, bottom: float, depth: float) -> void:
		add(chest, cyl(top, bottom, 0.48), m, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(1, 1, depth))

	# ------------------------------------------------------------ posing

	## Faces the game's angle `facing` (0 east, clockwise on screen): forward (-Z) to (cos, 0, sin).
	func face(facing: float) -> void:
		root.rotation = Vector3(0, -(facing + PI * 0.5), 0)

	## Column `c` of the sheet: 0 idle, 1-8 the walk, 9 aiming, 10-17 aiming while walking.
	func pose(c: int) -> void:
		var walking := (c >= 1 and c <= 8) or c >= 10
		var aiming := c >= 9
		var ph := 0.0
		if walking:
			ph = TAU * float((c - 1) % 9 if c <= 8 else c - 10) / 8.0
		var skirted := who == "woman"
		# legs: the thigh swings, the knee bends as the leg passes under and lifts
		for side in [-1, 1]:
			var p := ph + (0.0 if side == 1 else PI)
			var swing := sin(p) * (23.0 if walking else 0.0) * (0.75 if skirted else 1.0)
			var lift := maxf(0.0, -cos(p)) if walking else 0.0  # knee bends on the swing forward
			leg[side][0].rotation_degrees = Vector3(swing, 0, 0)
			leg[side][1].rotation_degrees = Vector3(-(8.0 + lift * 34.0) if walking else -3.0, 0, 0)
			leg[side][2].rotation_degrees = Vector3((swing * -0.4) if walking else 0.0, 0, 0)
		if not walking:
			leg[1][0].rotation_degrees.z = 4.0 if not skirted else 1.0
			leg[-1][0].rotation_degrees.z = -4.0 if not skirted else -1.0
		else:
			leg[1][0].rotation_degrees.z = 0.0
			leg[-1][0].rotation_degrees.z = 0.0
		# the body: a bob twice a step, a little twist with the stride
		body.position.y = (0.95 if who != "woman" else 0.93) - (absf(sin(ph)) * 0.025 if walking else 0.0)
		chest.rotation_degrees = Vector3(4.0, sin(ph) * (7.0 if walking else 0.0), 0)
		if skirt != null:
			skirt.rotation_degrees = Vector3(0, sin(ph) * (-5.0 if walking else 0.0), sin(ph) * (2.0 if walking and skirted else 0.0))
		head.rotation_degrees = Vector3(0, -chest.rotation_degrees.y * 0.6, 0)
		# arms swing against the legs, elbows a little bent
		for side in [-1, 1]:
			var p := ph + (PI if side == 1 else 0.0)
			var a: Array = arm[side]
			var swing := sin(p) * (22.0 if walking else 0.0)
			a[0].rotation_degrees = Vector3(swing, 0, 6.0 * side if not walking else 4.0 * side)
			a[1].rotation_degrees = Vector3(18.0 + maxf(0.0, swing) * 0.7, 0, 0)
		if who == "woman":
			arm[-1][0].rotation_degrees = Vector3(-4, 0, -10)    # the bag held in the crook of the arm
			arm[-1][1].rotation_degrees = Vector3(55, 0, 0)
		if aiming and gun != null:
			# the right arm straight out at the target, the body turned in behind it
			chest.rotation_degrees.y = -14.0 + chest.rotation_degrees.y * 0.3
			head.rotation_degrees.y = 12.0
			# yawed back against the chest's turn: the arm runs exactly along the facing (the shot's line)
			arm[1][0].rotation_degrees = Vector3(88, -chest.rotation_degrees.y, 0)
			arm[1][1].rotation_degrees = Vector3(4, 0, 0)
			arm[-1][0].rotation_degrees = Vector3(-6 + sin(ph) * (8.0 if walking else 0.0), 0, -8)
			arm[-1][1].rotation_degrees = Vector3(30, 0, 0)
		if gun != null:
			gun.visible = aiming
			gun.rotation_degrees = Vector3(0, 0, 0)
