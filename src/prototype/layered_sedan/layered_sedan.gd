extends Node2D
## PROTOTYPE - layered 2D car (one 1932 sedan). Presentation only: it never
## touches driving, collisions or the damage rules.
##
## The car is a stack of separately painted parts (assets/graphics/prototype/
## layered_sedan/, manifest layers.json, painted by tools/template_art/
## paint_layered_sedan.py). Every part has an image per look - intact,
## damaged, wrecked - and some parts come off on the way to "wrecked": they
## are handed to the world as loose debris and fly, bounce and settle.
## Each image goes through AssetResolver, so a user's PNG in
## custom/graphics/prototype/layered_sedan/<name>.png replaces it.

const DIR := "prototype/layered_sedan/"
const MANIFEST := "res://assets/graphics/prototype/layered_sedan/layers.json"
const Debris := preload("res://src/prototype/layered_sedan/sedan_debris.gd")

const INTACT := 0
const DAMAGED := 1
const WRECKED := 2

## Car length on screen (world px). The current game sedan is 80 x 36.
@export var display_length := 86.0
## Where detached pieces live (they stay on the road when the car drives on).
var debris_parent: Node2D
## Steering angle of the front wheels (radians), set by whoever drives the car.
var wheel_angle := 0.0
## Headlamps lit (night).
var lamps_on := false

var state := INTACT
var _resolver: AssetResolver
var _manifest: Dictionary
var _canvas := Vector2(216, 86)
var _centre := Vector2(108, 43)
var _layers: Array = []          # [{def, sprite}]
var _debris: Array = []
var _thrown := {}                # part name -> its debris
var _smoke: Array[CPUParticles2D] = []
var _steam: CPUParticles2D
var _fire: CPUParticles2D
var _fire_glow: Sprite2D
var _lamp_glows: Array[Sprite2D] = []
var _shadow: Sprite2D
var _flash := 0.0
var _time := 0.0


func _ready() -> void:
	_resolver = AssetResolver.new()
	_manifest = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	_canvas = Vector2(_manifest.canvas[0], _manifest.canvas[1])
	_centre = Vector2(_manifest.centre[0], _manifest.centre[1])
	for def in _manifest.layers:
		var s := Sprite2D.new()
		s.name = def.name
		if def.get("wheel", false):
			s.position = Vector2(def.at[0], def.at[1]) - _centre
		if def.get("shadow", false):
			_shadow = s
			s.modulate = Color(1, 1, 1, 0.8)
		add_child(s)
		_layers.append({"def": def, "sprite": s})
	_build_fx()
	set_length(display_length)
	set_state(INTACT, false)


## Car length on screen; everything (parts, fx) scales with it.
func set_length(length: float) -> void:
	display_length = length
	scale = Vector2.ONE * (length / _canvas.x)


func world_scale() -> float:
	return display_length / _canvas.x


func _tex(image: String) -> Texture2D:
	return _resolver.get_texture(DIR + image)


## Shows the car's look for a state. Going up with animate = true throws the
## parts that come off; going down (repair) clears the debris.
func set_state(new_state: int, animate := true) -> void:
	new_state = clampi(new_state, INTACT, WRECKED)
	var old := state
	if new_state < old:
		clear_debris()
	for entry in _layers:
		var def: Dictionary = entry.def
		var s: Sprite2D = entry.sprite
		var image = def.states[new_state]
		s.visible = image != null
		if image != null:
			s.texture = _tex(image)
		var detach = def.get("detach")
		if detach != null and new_state >= int(detach.at) and not _thrown.has(def.name):
			_throw(def, animate)
	state = new_state
	_update_fx()
	if animate and new_state > old:
		_flash = 1.0
		_burst(new_state)


func clear_debris() -> void:
	for d in _debris:
		if is_instance_valid(d):
			d.queue_free()
	_debris.clear()
	_thrown.clear()


func _throw(def: Dictionary, animate: bool) -> void:
	var detach: Dictionary = def.detach
	var parent := debris_parent if debris_parent != null else get_parent() as Node2D
	if parent == null:
		return
	var anchor: Vector2
	if detach.has("anchor"):
		anchor = Vector2(detach.anchor[0], detach.anchor[1]) - _centre
	else:
		anchor = Vector2(def.at[0], def.at[1]) - _centre
	var d := Debris.new()
	var rolling: Texture2D = _tex(detach.rolling) if detach.has("rolling") else null
	d.setup(_tex(detach.debris), rolling, world_scale(), _tex("shadow"))
	parent.add_child(d)
	d.global_position = to_global(anchor)
	d.global_rotation = global_rotation + deg_to_rad(float(detach.get("turn", 0.0)))
	var throw := Vector2(detach.throw[0], detach.throw[1]).normalized().rotated(global_rotation)
	var k := display_length / 86.0
	if animate:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		d.launch(throw * rng.randf_range(80.0, 130.0) * k, rng.randf_range(-6.0, 6.0), rng.randf_range(80.0, 130.0) * k)
	else:
		# placed where it would have come to rest
		d.global_position += throw * 30.0 * k
		d.global_rotation += randf_range(-0.6, 0.6)
		d.settle()
	_debris.append(d)
	_thrown[def.name] = d


func _process(delta: float) -> void:
	_time += delta
	for entry in _layers:
		if entry.def.get("steer", false):
			entry.sprite.rotation = wheel_angle
	if _shadow != null:
		# the shadow falls the same way whichever way the car points (a high street lamp / moon)
		_shadow.global_position = global_position + Vector2(2.5, 3.5) * (display_length / 86.0)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 5.0)
	var f := 1.0 + _flash * 1.4
	for entry in _layers:
		if not entry.def.get("shadow", false):
			entry.sprite.self_modulate = Color(f, f, f)
	if _fire_glow != null and _fire_glow.visible:
		var flick := 0.75 + 0.25 * sin(_time * 23.0) * sin(_time * 7.3 + 1.0)
		_fire_glow.modulate = Color(1.0, 0.55, 0.2, 0.4 * flick)
		_fire_glow.scale = Vector2.ONE * (1.2 + 0.15 * flick)
	for i in _lamp_glows.size():
		var lamp_layer := "headlamp_l" if i == 0 else "headlamp_r"
		_lamp_glows[i].visible = lamps_on and _lamp_working(lamp_layer)


func _lamp_working(layer_name: String) -> bool:
	for entry in _layers:
		if entry.def.name == layer_name:
			var img = entry.def.states[state]
			return img != null and not String(img).ends_with("_2")
	return false


func _build_fx() -> void:
	var steam_tex := _resolver.get_texture("fx/steam")
	var glow := _resolver.get_texture("fx/glow")
	var fx: Dictionary = _manifest.fx
	for at in fx.smoke:
		var p := _particles(steam_tex, 7, 1.6)
		p.position = Vector2(at[0], at[1]) - _centre
		p.color_ramp = _ramp(Color(0.36, 0.34, 0.33, 0.6), Color(0.5, 0.49, 0.49, 0.0))
		p.initial_velocity_min = 30.0
		p.initial_velocity_max = 80.0
		p.direction = Vector2(-1, -0.5)
		p.spread = 30.0
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.3
		p.scale_amount_curve = _grow()
		_smoke.append(p)
	_steam = _particles(steam_tex, 6, 0.9)
	_steam.position = Vector2(196, 43) - _centre
	_steam.color_ramp = _ramp(Color(0.9, 0.91, 0.93, 0.5), Color(0.95, 0.95, 0.97, 0.0))
	_steam.direction = Vector2(-0.4, -1)
	_steam.spread = 40.0
	_steam.initial_velocity_min = 15.0
	_steam.initial_velocity_max = 40.0
	_steam.scale_amount_min = 0.35
	_steam.scale_amount_max = 0.8
	_steam.scale_amount_curve = _grow()
	_fire = _particles(glow, 26, 0.55)
	_fire.position = Vector2(fx.fire[0], fx.fire[1]) - _centre
	_fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fire.emission_rect_extents = Vector2(14, 6)
	_fire.color_ramp = _ramp(Color(1.0, 0.85, 0.4, 0.95), Color(0.9, 0.2, 0.05, 0.0))
	_fire.direction = Vector2(-1, -0.2)
	_fire.spread = 25.0
	_fire.initial_velocity_min = 20.0
	_fire.initial_velocity_max = 55.0
	_fire.scale_amount_min = 0.06
	_fire.scale_amount_max = 0.16
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fire.material = add
	_fire_glow = Sprite2D.new()
	_fire_glow.texture = glow
	_fire_glow.material = add
	_fire_glow.position = _fire.position
	add_child(_fire_glow)
	for side in [-1.0, 1.0]:
		var g := Sprite2D.new()
		g.texture = glow
		g.material = add
		g.position = Vector2(262, 43 + side * 24.0) - _centre
		g.scale = Vector2(2.6, 1.1)
		g.modulate = Color(1.0, 0.93, 0.72, 0.45)
		g.visible = false
		add_child(g)
		_lamp_glows.append(g)


func _particles(texture: Texture2D, amount: int, lifetime: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = texture
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.gravity = Vector2.ZERO
	p.emitting = false
	p.z_index = 1
	add_child(p)
	return p


func _ramp(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	return g


func _grow() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 0.4))
	c.add_point(Vector2(1, 1.0))
	return c


func _update_fx() -> void:
	for p in _smoke:
		p.emitting = state == WRECKED
	_steam.emitting = state == DAMAGED
	_fire.emitting = state == WRECKED
	_fire_glow.visible = state == WRECKED


## A one-off burst of glass and chrome bits when the car takes a big hit.
func _burst(new_state: int) -> void:
	var p := CPUParticles2D.new()
	p.texture = _tex("shard")
	p.amount = 10 if new_state == DAMAGED else 22
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	p.gravity = Vector2.ZERO
	p.spread = 180.0
	p.initial_velocity_min = 140.0
	p.initial_velocity_max = 420.0
	p.damping_min = 300.0
	p.damping_max = 500.0
	p.angular_velocity_min = -720.0
	p.angular_velocity_max = 720.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.color_ramp = _ramp(Color(0.85, 0.93, 1.0, 1), Color(0.8, 0.85, 0.9, 0))
	p.hue_variation_min = -0.05
	p.hue_variation_max = 0.05
	p.position = Vector2(_manifest.fx.sparks_at[0], _manifest.fx.sparks_at[1]) - _centre
	p.z_index = 2
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
