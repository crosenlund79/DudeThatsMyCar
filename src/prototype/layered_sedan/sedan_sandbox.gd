extends Node2D
## PROTOTYPE sandbox for the layered 1932 sedan (isolated: nothing in the
## game uses it). Open with
##     godot --path . res://src/prototype/layered_sedan/sedan_sandbox.tscn
##
## SHOWROOM: today's game sedan beside the layered sedan at the gameplay
## scale (86 x 34, about the current car's size) and at a larger scale
## (108 x 43, x1.25), parked on a Chicago street under the game's own
## CityCamera. DRIVE: drive the layered sedan with the game's real Car /
## CarModel handling and camera; hitting things knocks it about.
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
## Condition lost per px/s of impact speed when driving into things (prototype only).
const DAMAGE_PER_IMPACT := 0.22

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
var condition := 100.0
var _spin := 0.0
## The screenshot run drives the car and camera itself.
var scripted := false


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
	# a wide street with sidewalks top and bottom, a cross street, some street furniture to hit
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
		_prop(props[i % props.size()], at, r.randf_range(0, TAU))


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


func _refresh_hud() -> void:
	var state_name: String = ["INTACT", "DAMAGED", "WRECKED"][proto_small.state if not driving else drive_look.state]
	title.text = "PROTOTYPE - layered 1932 sedan   [%s]" % state_name
	var lines := []
	if driving:
		lines.append("DRIVE   arrows / WASD drive, Space handbrake   (the game's own handling and camera)")
		lines.append("scale: %s   condition %d%%  (crash into things)" % ["LARGER 108 x 43" if drive_large else "GAMEPLAY 86 x 34", int(condition)])
		lines.append("G gameplay / larger scale    H hit    R repair    N night    Tab showroom")
	else:
		lines.append("SHOWROOM   1 intact  2 damaged  3 wrecked   H hit (next stage)   R repair")
		lines.append("T turntable    Z zoom: %s    N night    Tab drive it" % ZOOM_NAMES[zoom_index])
	hud.text = "\n".join(lines)


# ------------------------------------------------------------------ play
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.keycode
	match k:
		KEY_1, KEY_2, KEY_3:
			_set_all(k - KEY_1)
		KEY_H:
			_set_all(mini(_look().state + 1, 2))
		KEY_R:
			_set_all(0)
			condition = 100.0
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


func _set_all(s: int, animate := true) -> void:
	if driving:
		drive_look.set_state(s, animate)
		condition = minf(condition, [100.0, 55.0, 20.0][s])
	else:
		proto_small.set_state(s, animate)
		proto_large.set_state(s, animate)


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


func _on_impact(_normal: Vector2, impact: float) -> void:
	if impact < 40.0:
		return
	condition = maxf(0.0, condition - impact * DAMAGE_PER_IMPACT)
	var s := 0 if condition > 60.0 else (1 if condition > 25.0 else 2)
	if s > drive_look.state:
		drive_look.set_state(s, true)


func _physics_process(_delta: float) -> void:
	if not driving or scripted:
		return
	var left := Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
	var right := Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
	drive_car.steer = (1.0 if right else 0.0) - (1.0 if left else 0.0)
	drive_car.throttle = Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
	drive_car.brake = Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	drive_car.handbrake = Input.is_key_pressed(KEY_SPACE)


func _process(delta: float) -> void:
	if driving:
		drive_look.wheel_angle = deg_to_rad(drive_car.model.wheel_angle()) if drive_car.model != null else 0.0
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


func _screenshot_run(dir: String) -> void:
	scripted = true
	DirAccess.make_dir_recursive_absolute(dir)
	await _wait(0.3)
	var names := ["intact", "damaged", "wrecked"]
	for s in 3:
		_set_all(s, true)
		await _wait(2.6 if s == 2 else 1.2)
		zoom_index = 0
		_frame(1.0, Vector2(SHOW_X, 10))
		await _wait(0.15)
		await _shot(dir, "%d_%s_gameplay_zoom" % [s + 1, names[s]])
		zoom_index = 3
		_frame(2.2, Vector2(SHOW_X + 20, 70))
		await _wait(0.15)
		await _shot(dir, "%d_%s_closeup" % [s + 1, names[s]])
		if s == 0:
			_frame(2.2, Vector2(SHOW_X, -62))
			await _wait(0.15)
			await _shot(dir, "0_today_vs_layered_closeup")
	# the scale comparison at the game camera's own driving zooms
	for z in [0.9, 1.12]:
		_frame(z, Vector2(SHOW_X, 10))
		await _wait(0.15)
		await _shot(dir, "scale_compare_wrecked_zoom_%s" % str(z).replace(".", "_"))
	_set_all(0, false)
	for z in [0.9, 1.12]:
		_frame(z, Vector2(SHOW_X, 10))
		await _wait(0.15)
		await _shot(dir, "scale_compare_intact_zoom_%s" % str(z).replace(".", "_"))
	# the moment of the crash: pieces in the air
	_set_all(1, false)
	_frame(2.2, Vector2(SHOW_X + 30, 70))
	await _wait(0.3)
	_set_all(2, true)
	await _wait(0.22)
	await _shot(dir, "4_wreck_moment_closeup")
	await _wait(2.5)
	# night
	_set_all(0, false)
	_set_all(1, true)
	_set_night(true)
	_frame(2.2, Vector2(SHOW_X + 30, 70))
	await _wait(1.0)
	await _shot(dir, "5_night_damaged")
	_set_night(false)
	# driving: the game's camera following the layered car through a turn, then a crash
	_set_all(0, false)
	_set_driving(true)
	drive_car.place(Transform2D(0.0, Vector2(-700, 300)))
	drive_car.throttle = true
	for i in 90:
		drive_car.steer = -0.6 if i > 40 else 0.0
		drive_car.throttle = true
		await get_tree().physics_frame
	await _shot(dir, "6_driving_intact")
	drive_look.set_state(2, true)
	await _wait(0.35)
	await _shot(dir, "7_driving_wreck_moment")
	await _wait(2.0)
	await _shot(dir, "8_driving_wrecked_after")
	get_tree().quit()
