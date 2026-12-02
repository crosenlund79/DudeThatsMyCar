extends Node2D
## PROTOTYPE sandbox for the layered 1932 sedan (isolated: nothing in the
## game uses it). Open with
##     godot --path . res://src/prototype/layered_sedan/sedan_sandbox.tscn
##
## SHOWROOM: today's game sedan beside the layered sedan at the gameplay
## scale (86 x 34, about the current car's size) and at a larger scale
## (108 x 43, x1.25), parked on a Chicago street under the game's own
## CityCamera. Hit either layered car from any side; damage builds up per
## zone through four stages - intact, damaged, wrecked, totalled.
## DRIVE: the layered sedan on the game's real Car / CarModel (sedan.tres)
## and camera. Crashes damage the side that struck, by the collision's own
## normal and closing speed. A totalled car's engine dies: it coasts on the
## same driving model, unpowered, drag building, its steering fading with
## its speed, until it stands - and stays - still. R repairs it.
## A screenshot run: ... -- --shots=<folder>

const LayeredSedan := preload("res://src/prototype/layered_sedan/layered_sedan.gd")
const SEDAN_TYPE := preload("res://src/driving/vehicles/sedan.tres")
const CAR_SCENE := preload("res://src/driving/car.tscn")

const GAMEPLAY_LENGTH := 86.0
const LARGE_LENGTH := 108.0
const ZOOMS := [1.0, 0.9, 1.12, 2.2]
const ZOOM_NAMES := ["1.0 (cruising)", "0.9 (game camera at full speed)", "1.12 (game camera at low speed)", "2.2 (close inspection)"]
const ROW_Y := [-125.0, 0.0, 130.0]
const SHOW_X := 0.0
## A key-press blow: about one damage level in the struck zone.
const KEY_HIT := 0.32
## Crash damage (prototype only): impacts below MIN_IMPACT px/s are bumps; a
## full-speed head-on (~330 px/s) does about two levels in one go.
const MIN_IMPACT := 45.0
const DAMAGE_PER_SPEED := 0.0021
const MAX_BLOW := 0.7
## The dead car's extra drag (1/s): it starts light and builds while it rolls
## (on top of the driving model's own rolling resistance, coast_deceleration).
const DEAD_DRAG_START := 0.15
const DEAD_DRAG_GROWTH := 0.55
const DEAD_DRAG_MAX := 2.5
## Below this speed (px/s) the dead car has stopped; it is then parked for good.
const STOPPED := 3.0

var resolver := AssetResolver.new()
var camera: CityCamera
var focus := Node2D.new()
var world := Node2D.new()
var debris_layer := Node2D.new()
var night: CanvasModulate
var hud: Label
var title: Label
var old_sedan: Node2D
var proto_small: Node2D
var proto_large: Node2D
var drive_car: Car
var drive_look: Node2D
var labels: Array[Label] = []

var driving := false
var drive_large := false
var turntable := false
var zoom_index := 0
var _spin := 0.0
## The screenshot run drives the car and camera itself.
var scripted := false
## Vehicle failure: the engine is dead; "disabled" once it has rolled to a stop.
var engine_dead := false
var disabled := false
var dead_time := 0.0
var last_hit := ""


func _ready() -> void:
	add_child(world)
	_build_street()
	world.add_child(debris_layer)
	old_sedan = _current_sedan()
	world.add_child(old_sedan)
	proto_small = _proto(GAMEPLAY_LENGTH)
	proto_large = _proto(LARGE_LENGTH)
	_place_showroom()
	_label("TODAY'S GAME SEDAN (80 x 36)", Vector2(SHOW_X, ROW_Y[0] - 30))
	_label("LAYERED - GAMEPLAY SCALE (86 x 34)", Vector2(SHOW_X, ROW_Y[1] - 30))
	_label("LAYERED - LARGER SCALE (108 x 43)", Vector2(SHOW_X, ROW_Y[2] - 34))
	_build_drive_car()
	world.add_child(focus)
	camera = CityCamera.new()
	camera.zoom_override = ZOOMS[zoom_index]
	world.add_child(camera)
	camera.make_current()
	camera.snap_to(focus)
	night = CanvasModulate.new()
	night.color = Color.WHITE
	add_child(night)
	_build_hud()
	var shots := _arg("--shots=")
	if shots != "":
		_screenshot_run(shots)


func _arg(prefix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return ""


# ------------------------------------------------------------------ scene
func _tile(name: String, rect: Rect2, world_size: float, z := -10) -> void:
	var t := resolver.get_texture(name)
	var s := Sprite2D.new()
	s.texture = t
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	var k := world_size / float(t.get_width())
	s.scale = Vector2(k, k)
	s.region_rect = Rect2(Vector2.ZERO, rect.size / k)
	s.position = rect.position
	s.z_index = z
	world.add_child(s)


func _build_street() -> void:
	# a wide street with sidewalks round it, street furniture and parked cars to hit
	_tile("city/asphalt", Rect2(-1400, -700, 2800, 1400), 256.0, -12)
	for y in [-700.0, 520.0]:
		_tile("city/sidewalk", Rect2(-1400, y, 2800, 180), 192.0, -11)
		_wall(Rect2(-1400, y, 2800, 180))
	for x in [-1400.0, 1220.0]:
		_tile("city/sidewalk", Rect2(x, -520, 180, 1040), 192.0, -11)
		_wall(Rect2(x, -520, 180, 1040))
	_tile("city/curb", Rect2(-1220, -526, 2440, 8), 128.0 * 8.0 / 24.0, -10)
	_tile("city/curb", Rect2(-1220, 518, 2440, 8), 128.0 * 8.0 / 24.0, -10)
	var r := RandomNumberGenerator.new()
	r.seed = 1932
	var props := ["props/barrel", "props/crates", "props/hydrant", "props/barricade", "props/trash_can", "props/crate"]
	for i in 26:
		var at := Vector2(r.randf_range(-1150, 1150), r.randf_range(-480, 480))
		if absf(at.x - SHOW_X) < 260 and absf(at.y) < 200:
			continue
		if at.x < -250 and at.y > 150:
			continue  # keep the drive start clear
		_prop(props[i % props.size()], at, r.randf_range(0, TAU))
	# parked cars (today's sedans, solid) along the kerbs: something to ram
	for at in [Vector2(-900, 470), Vector2(-700, 470), Vector2(300, 470), Vector2(560, -470), Vector2(820, -470), Vector2(-420, -470)]:
		_parked(at)


func _wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.position = rect.get_center()
	body.add_child(shape)
	world.add_child(body)


func _prop(name: String, at: Vector2, rot: float) -> void:
	var t := resolver.get_texture(name)
	if t == null:
		return
	var size := Vector2(28, 28)
	if AssetCatalog.SPECS.has(name) and AssetCatalog.SPECS[name].has("display_size"):
		size = AssetCatalog.SPECS[name].display_size
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.position = at
	body.rotation = rot
	var s := Sprite2D.new()
	s.texture = t
	s.scale = AssetCatalog.scale_for(t, size)
	body.add_child(s)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size * 0.85
	shape.shape = box
	body.add_child(shape)
	world.add_child(body)


func _parked(at: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.position = at
	body.add_child(_current_sedan())
	var shape := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = SEDAN_TYPE.collision.y * 0.5
	cap.height = SEDAN_TYPE.collision.x
	shape.shape = cap
	shape.rotation = PI / 2
	body.add_child(shape)
	world.add_child(body)


func _current_sedan() -> Node2D:
	## Today's game sedan as the game draws it: body image, two steerable front tyres, soft shadow.
	var n := Node2D.new()
	var sh := Sprite2D.new()
	sh.texture = SoftShadow.texture()
	sh.scale = (SEDAN_TYPE.size + Vector2(14, 12)) / Vector2(sh.texture.get_size())
	sh.position = Vector2(2, 3)
	sh.modulate = Color(1, 1, 1, 0.75)
	n.add_child(sh)
	var wheel := resolver.get_texture("cars/wheel")
	for side in [-1.0, 1.0]:
		var w := Sprite2D.new()
		w.texture = wheel
		w.scale = AssetCatalog.scale_for(wheel, AssetCatalog.SPECS["cars/wheel"].display_size)
		w.position = Vector2(SEDAN_TYPE.front_axle_x, side * SEDAN_TYPE.wheel_half_track)
		n.add_child(w)
	var body := Sprite2D.new()
	body.texture = resolver.get_texture("cars/sedan_b")
	body.scale = AssetCatalog.scale_for(body.texture, SEDAN_TYPE.size)
	n.add_child(body)
	return n


func _proto(length: float) -> Node2D:
	var c: Node2D = LayeredSedan.new()
	c.display_length = length
	c.debris_parent = debris_layer
	world.add_child(c)
	return c


func _place_showroom() -> void:
	old_sedan.position = Vector2(SHOW_X, ROW_Y[0])
	proto_small.position = Vector2(SHOW_X, ROW_Y[1])
	proto_large.position = Vector2(SHOW_X, ROW_Y[2])
	for n in [old_sedan, proto_small, proto_large]:
		n.rotation = 0.0


func _label(text: String, at: Vector2) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", Color(0.95, 0.9, 0.75))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(260, 14)
	l.position = at - Vector2(130, 7)
	l.z_index = 5
	world.add_child(l)
	labels.append(l)


func _build_drive_car() -> void:
	drive_car = CAR_SCENE.instantiate()
	world.add_child(drive_car)
	drive_car.global_position = Vector2(-500, 260)
	drive_car.setup(SEDAN_TYPE, null)
	drive_car.place(Transform2D(0.0, Vector2(-500, 260)))
	drive_car.shadow.visible = false  # the layered car paints its own
	drive_car.driven = true
	drive_car.wall_hit.connect(_on_impact)
	drive_look = LayeredSedan.new()
	drive_look.display_length = GAMEPLAY_LENGTH
	drive_look.debris_parent = debris_layer
	drive_car.add_child(drive_look)
	drive_look.totalled.connect(_on_totalled)
	drive_car.visible = false
	drive_car.active = false


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	title = Label.new()
	title.position = Vector2(16, 10)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.98, 0.9, 0.68))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	title.add_theme_constant_override("outline_size", 6)
	layer.add_child(title)
	hud = Label.new()
	hud.position = Vector2(16, 42)
	hud.add_theme_font_size_override("font_size", 14)
	hud.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.add_theme_constant_override("outline_size", 5)
	layer.add_child(hud)


func _zones_text(c: Node2D) -> String:
	var bars := ["-", "#", "##", "###"]
	return "front %s   rear %s   left %s   right %s" % [bars[c.levels.front], bars[c.levels.rear], bars[c.levels.left], bars[c.levels.right]]


func _refresh_hud() -> void:
	var look := _look()
	title.text = "PROTOTYPE - layered 1932 sedan   [%s]" % LayeredSedan.STAGE_NAMES[look.stage]
	var lines := []
	lines.append("damage   " + _zones_text(look) + ("   (last blow: %s)" % last_hit if last_hit != "" else ""))
	if driving:
		var speed := drive_car.model.velocity.length() if drive_car.model != null else 0.0
		var status := "engine running"
		if disabled:
			status = "ENGINE DEAD - DISABLED (R to repair)"
		elif engine_dead:
			status = "ENGINE DEAD - coasting %d px/s" % int(speed)
		lines.append("DRIVE   arrows / WASD, Space handbrake   %s" % status)
		lines.append("scale: %s    crash into walls, crates and parked cars" % ("LARGER 108 x 43" if drive_large else "GAMEPLAY 86 x 34"))
		lines.append("I / K / J / L hit front / rear / left / right    1-4 stage    R repair    G scale    N night    Tab showroom")
	else:
		lines.append("SHOWROOM   1 intact  2 damaged  3 wrecked  4 totalled    R repair")
		lines.append("I / K / J / L hit front / rear / left / right    H random hit")
		lines.append("T turntable    Z zoom: %s    N night    Tab drive it" % ZOOM_NAMES[zoom_index])
	hud.text = "\n".join(lines)


# ------------------------------------------------------------------ play
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.keycode
	match k:
		KEY_1, KEY_2, KEY_3, KEY_4:
			_set_all(k - KEY_1)
		KEY_I:
			_hit_all("front", KEY_HIT)
		KEY_K:
			_hit_all("rear", KEY_HIT)
		KEY_J:
			_hit_all("left", KEY_HIT)
		KEY_L:
			_hit_all("right", KEY_HIT)
		KEY_H:
			_hit_all(LayeredSedan.ZONES[randi() % 4], KEY_HIT)
		KEY_R:
			_repair()
		KEY_T:
			turntable = not turntable
			if not turntable:
				_spin = 0.0
				_place_showroom()
		KEY_Z:
			zoom_index = (zoom_index + 1) % ZOOMS.size()
		KEY_N:
			_set_night(night.color == Color.WHITE)
		KEY_G:
			drive_large = not drive_large
			drive_look.set_length(LARGE_LENGTH if drive_large else GAMEPLAY_LENGTH)
		KEY_TAB:
			_set_driving(not driving)
		KEY_ESCAPE:
			get_tree().quit()


func _look() -> Node2D:
	return drive_look if driving else proto_small


func _cars() -> Array:
	return [drive_look] if driving else [proto_small, proto_large]


func _set_all(s: int, animate := true) -> void:
	if s == 0:
		_repair()
		return
	for c in _cars():
		c.set_stage(s, animate)
	last_hit = ""
	_check_failure()


func _hit_all(zone: String, amount: float) -> void:
	last_hit = zone
	for c in _cars():
		c.car_velocity = drive_car.model.velocity if driving and drive_car.model != null else Vector2.ZERO
		c.hit(zone, amount)
	_check_failure()


func _repair() -> void:
	for c in _cars():
		c.repair()
	last_hit = ""
	if driving:
		engine_dead = false
		disabled = false
		dead_time = 0.0
		drive_car.driven = true


func _set_night(on: bool) -> void:
	night.color = Color(0.46, 0.5, 0.66) if on else Color.WHITE
	for c in [proto_small, proto_large, drive_look]:
		c.lamps_on = on


func _set_driving(on: bool) -> void:
	driving = on
	drive_car.visible = on
	drive_car.active = on
	camera.zoom_override = 0.0 if on else ZOOMS[zoom_index]
	if on:
		camera.snap_to(drive_car)
	else:
		camera.snap_to(focus)


## A real crash: the struck zone comes from the collision normal in the car's
## own frame, the blow from the closing speed.
func _on_impact(normal: Vector2, impact: float) -> void:
	if impact < MIN_IMPACT:
		return
	var zone: String = drive_look.zone_towards(-normal)
	last_hit = zone
	drive_look.car_velocity = drive_car.model.velocity
	drive_look.hit(zone, minf((impact - MIN_IMPACT) * DAMAGE_PER_SPEED + 0.08, MAX_BLOW))
	_check_failure()


func _on_totalled() -> void:
	_check_failure()


func _check_failure() -> void:
	if driving and drive_look.stage == LayeredSedan.TOTALLED and not engine_dead:
		engine_dead = true
		dead_time = 0.0


func _physics_process(delta: float) -> void:
	if not driving or drive_car.model == null:
		return
	var model := drive_car.model
	if engine_dead:
		# Vehicle failure. No power: no throttle, no reverse. The car keeps
		# the driving model (coasting, grip, walls) and its momentum; drag
		# builds as it rolls, and the wheel matters less as it slows.
		dead_time += delta
		drive_car.throttle = false
		drive_car.brake = false
		drive_car.handbrake = false
		var speed := model.velocity.length()
		if not disabled:
			var drag := minf(DEAD_DRAG_START + DEAD_DRAG_GROWTH * dead_time, DEAD_DRAG_MAX)
			model.velocity *= exp(-drag * delta)
			var steer_in := 0.0 if scripted else _steer_keys()
			drive_car.steer = steer_in * clampf(speed / 160.0, 0.0, 1.0)
			if speed < STOPPED and dead_time > 0.3:
				# at a crawl the last few px/s are rolling resistance's: it has stopped
				model.velocity = Vector2.ZERO
				model.yaw_rate = 0.0
				drive_car.steer = 0.0
				drive_car.driven = false  # parked for good (pushed, it scrubs to a stop)
				disabled = true
		return
	if scripted:
		return
	drive_car.steer = _steer_keys()
	drive_car.throttle = Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
	drive_car.brake = Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	drive_car.handbrake = Input.is_key_pressed(KEY_SPACE)


func _steer_keys() -> float:
	var left := Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
	var right := Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
	return (1.0 if right else 0.0) - (1.0 if left else 0.0)


func _process(delta: float) -> void:
	if driving:
		drive_look.wheel_angle = deg_to_rad(drive_car.model.wheel_angle()) if drive_car.model != null else 0.0
		drive_look.car_velocity = drive_car.model.velocity if drive_car.model != null else Vector2.ZERO
	else:
		if not scripted:
			camera.zoom_override = ZOOMS[zoom_index]
		if turntable:
			_spin += delta * 0.6
			for n in [old_sedan, proto_small, proto_large]:
				n.rotation = _spin
			proto_small.wheel_angle = sin(_spin * 2.0) * 0.45
			proto_large.wheel_angle = proto_small.wheel_angle
	camera.update_camera(delta)
	_refresh_hud()


# ------------------------------------------------------------------ screenshots
func _shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(name + ".png"))
	print("shot ", name)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frame(zoom: float, at: Vector2) -> void:
	camera.zoom_override = zoom
	focus.position = at
	camera.snap_to(focus)
	camera.zoom = Vector2(zoom, zoom)
	camera._zoom = zoom


func _showroom_hits(zones: Array, dir: String, name: String) -> void:
	_repair()
	await _wait(0.2)
	for z in zones:
		_hit_all(z, KEY_HIT)
		await _wait(0.35)
	await _wait(1.6)
	_frame(2.2, Vector2(SHOW_X + 30, 70))
	await _wait(0.1)
	await _shot(dir, name)


func _screenshot_run(dir: String) -> void:
	scripted = true
	DirAccess.make_dir_recursive_absolute(dir)
	await _wait(0.3)
	# the four stages, close up and at the gameplay zoom
	var names := ["intact", "damaged", "wrecked", "totalled"]
	for s in 4:
		_set_all(s, true)
		await _wait(2.8 if s >= 2 else 1.2)
		_frame(1.0, Vector2(SHOW_X, 10))
		await _wait(0.12)
		await _shot(dir, "%d_%s_gameplay_zoom" % [s + 1, names[s]])
		_frame(2.2, Vector2(SHOW_X + 30, 70))
		await _wait(0.12)
		await _shot(dir, "%d_%s_closeup" % [s + 1, names[s]])
	_frame(1.12, Vector2(SHOW_X, 10))
	await _wait(0.12)
	await _shot(dir, "scale_compare_totalled_zoom_1_12")
	# directional damage: each side on its own, then blows that add up
	await _showroom_hits(["front", "front"], dir, "dir_front_wrecked")
	await _showroom_hits(["front", "front", "front"], dir, "dir_front_totalled")
	await _showroom_hits(["rear", "rear"], dir, "dir_rear_wrecked")
	await _showroom_hits(["rear", "rear", "rear"], dir, "dir_rear_totalled")
	await _showroom_hits(["left", "left"], dir, "dir_left_wrecked")
	await _showroom_hits(["right", "right"], dir, "dir_right_wrecked")
	await _showroom_hits(["front", "left", "rear", "right"], dir, "accumulated_all_sides_damaged")
	await _showroom_hits(["front", "front", "rear", "left", "left"], dir, "accumulated_front_left_rear")
	# the moment it goes: totalled from the front, pieces in the air
	_repair()
	_set_all(2, false)
	_frame(2.2, Vector2(SHOW_X + 30, 70))
	await _wait(0.4)
	_hit_all("front", KEY_HIT)
	await _wait(0.2)
	await _shot(dir, "totalled_moment_closeup")
	await _wait(2.0)
	# night
	_set_all(1, false)
	_set_night(true)
	await _wait(1.0)
	await _shot(dir, "night_damaged")
	_set_night(false)
	_repair()
	# driving: a real crash into the kerb wall nose first, then the totalled car coasting to a stop
	_set_driving(true)
	drive_car.place(Transform2D(PI / 2, Vector2(-300, 300)))
	drive_car.model.velocity = Vector2(0, 320)
	for i in 40:
		await get_tree().physics_frame
	await _wait(0.3)
	await _shot(dir, "drive_1_real_crash_front")
	_repair()
	drive_car.place(Transform2D(0.0, Vector2(-1100, 120)))
	drive_car.model.velocity = Vector2(310, 0)
	for i in 20:
		drive_car.throttle = true
		await get_tree().physics_frame
	# two blows at full speed (the sandbox's hit keys): wrecked, then totalled
	last_hit = "front"
	drive_look.car_velocity = drive_car.model.velocity
	drive_look.hit("front", 0.6)
	for i in 8:
		drive_car.throttle = true
		await get_tree().physics_frame
	drive_look.car_velocity = drive_car.model.velocity
	drive_look.hit("front", 0.4)
	await _wait(0.25)
	await _shot(dir, "drive_2_totalled_at_speed")
	await _wait(1.4)
	await _shot(dir, "drive_3_engine_dead_coasting")
	while not disabled:
		await get_tree().physics_frame
	await _wait(1.5)
	await _shot(dir, "drive_4_rolled_to_a_stop_disabled")
	print("coasted ", "%.1f" % dead_time, " s")
	get_tree().quit()
