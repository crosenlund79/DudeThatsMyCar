extends Node2D
## PROTOTYPE - layered 2D car (one 1932 sedan) with directional damage.
## Presentation only: it never touches driving, collisions or the game's
## damage rules (the sandbox decides what a crash means for the car).
##
## The car is a stack of separately painted parts (assets/graphics/prototype/
## layered_sedan/, manifest layers.json, painted by tools/template_art/
## paint_layered_sedan.py). Damage is kept per zone - front, rear, left,
## right - and accumulates; each part follows its zone's level (0..3), corner
## parts (wings, wheels) feel both of theirs. The car's stage - intact,
## damaged, wrecked, totalled - follows the worst zone or the total.
## Parts that come off are handed to the world as debris, thrown from where
## they sat, carrying the car's own momentum.
## Each image goes through AssetResolver, so a user's PNG in
## custom/graphics/prototype/layered_sedan/<name>.png replaces it.

signal totalled

const DIR := "prototype/layered_sedan/"
const MANIFEST := "res://assets/graphics/prototype/layered_sedan/layers.json"
const Debris := preload("res://src/prototype/layered_sedan/sedan_debris.gd")

const INTACT := 0
const DAMAGED := 1
const WRECKED := 2
const TOTALLED := 3
const ZONES: Array[String] = ["front", "rear", "left", "right"]
const STAGE_NAMES: Array[String] = ["INTACT", "DAMAGED", "WRECKED", "TOTALLED"]
## Total damage over all zones that totals the car even with no zone crushed.
const TOTAL_LIMIT := 2.4

## Car length on screen (world px). The current game sedan is 80 x 36.
@export var display_length := 86.0
## Where detached pieces live (they stay on the road when the car drives on).
var debris_parent: Node2D
## Steering angle of the front wheels (radians), set by whoever drives the car.
var wheel_angle := 0.0
## Headlamps lit (night).
var lamps_on := false
## The car's velocity (world px/s): thrown pieces keep some of it.
var car_velocity := Vector2.ZERO
## M018: the paint (PAINTS index; 0 the painted maroon). Set before the car enters the tree.
var paint := 0

## M018: other paints from the same art - a hue turn, saturation and value
## scale on the painted panels only (chrome, glass, lamps and tyres keep theirs).
const PAINTS: Array[Vector3] = [
	Vector3(0.0, 1.0, 1.0),     # maroon, as painted
	Vector3(0.0, 0.12, 0.42),   # black
	Vector3(0.36, 0.7, 0.62),   # bottle green
	Vector3(0.6, 0.75, 0.7),    # navy
	Vector3(0.09, 0.45, 0.95),  # cream-tan
]
const PAINTED := ["side_l", "side_r", "door_l", "door_r", "hood_l", "hood_r", "trunk", "cabin",
	"fender_rear_l", "fender_rear_r", "fender_front_l", "fender_front_r"]
const PAINT_SHADER := """shader_type canvas_item;
uniform vec3 shift = vec3(0.0, 1.0, 1.0);
vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1.0e-10)), d / (q.x + 1.0e-10), q.x);
}
vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * clamp(p - 1.0, 0.0, 1.0);
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec3 h = rgb2hsv(t.rgb);
	float painted = smoothstep(0.18, 0.4, h.y);  // only the coloured paint; greys and chrome keep theirs
	vec3 turned = hsv2rgb(vec3(fract(h.x + shift.x), h.y * shift.y, h.z * shift.z));
	COLOR = vec4(mix(t.rgb, turned, painted), t.a) * COLOR;
}
"""
static var _paint_shader: Shader

var stage := INTACT
var damage := {"front": 0.0, "rear": 0.0, "left": 0.0, "right": 0.0}
var levels := {"front": 0, "rear": 0, "left": 0, "right": 0}

var _resolver: AssetResolver
var _manifest: Dictionary
var _canvas := Vector2(216, 86)
var _centre := Vector2(108, 43)
var _layers: Array = []          # [{def, sprite}]
var _debris: Array = []
var _thrown := {}                # part name -> its debris
var _fx := {}                    # zone -> {smoke, fire, glow}
var _steam: CPUParticles2D
var _lamp_glows: Array[Sprite2D] = []
var _shadow: Sprite2D
var _flash := 0.0
var _time := 0.0
var _glow_tex: Texture2D
var _add: CanvasItemMaterial


func _ready() -> void:
	_resolver = AssetResolver.new()
	_manifest = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	_canvas = Vector2(_manifest.canvas[0], _manifest.canvas[1])
	_centre = Vector2(_manifest.centre[0], _manifest.centre[1])
	for def in _manifest.layers:
		var s := Sprite2D.new()
		s.name = def.name
		if def.has("at"):
			s.position = Vector2(def.at[0], def.at[1]) - _centre
		if def.get("shadow", false):
			_shadow = s
			s.modulate = Color(1, 1, 1, 0.8)
		elif paint > 0 and PAINTED.has(String(def.name)):
			if _paint_shader == null:
				_paint_shader = Shader.new()
				_paint_shader.code = PAINT_SHADER
			var m := ShaderMaterial.new()
			m.shader = _paint_shader
			m.set_shader_parameter("shift", PAINTS[clampi(paint, 0, PAINTS.size() - 1)])
			s.material = m
		add_child(s)
		_layers.append({"def": def, "sprite": s})
	_build_fx()
	set_length(display_length)
	_refresh(false)


## Car length on screen; everything (parts, fx) scales with it.
func set_length(length: float) -> void:
	display_length = length
	scale = Vector2.ONE * (length / _canvas.x)


func world_scale() -> float:
	return display_length / _canvas.x


func _tex(image: String) -> Texture2D:
	return _resolver.get_texture(DIR + image)


# ------------------------------------------------------------------ damage
## Which zone a direction points at, in the car's own frame (+x ahead, -y left).
static func zone_of(local_dir: Vector2) -> String:
	if absf(local_dir.x) >= absf(local_dir.y):
		return "front" if local_dir.x > 0.0 else "rear"
	return "left" if local_dir.y < 0.0 else "right"


## The zone a world-space direction from the car's centre points at.
func zone_towards(world_dir: Vector2) -> String:
	return zone_of(world_dir.rotated(-global_rotation))


## A blow to one zone; amount is zone damage (0.3 is about one level).
func hit(zone: String, amount: float, animate := true) -> void:
	if amount <= 0.0 or not damage.has(zone):
		return
	var before := stage
	damage[zone] = minf(float(damage[zone]) + amount, 1.2)
	_refresh(animate)
	if animate:
		_burst(zone, before < TOTALLED and stage == TOTALLED)


## One of the stage presets (0 intact .. 3 totalled), all zones at once.
func set_stage(s: int, animate := true) -> void:
	var preset: Dictionary = _manifest.presets[clampi(s, 0, 3)]
	var lower := false
	for z in ZONES:
		lower = lower or float(damage[z]) > float(preset[z])
	if lower:
		# going back down: start from new, then lay the preset on without the show
		repair()
		animate = false
	var before := stage
	for z in ZONES:
		damage[z] = float(preset[z])
	_refresh(animate)
	if animate and stage > before:
		_burst("front", before < TOTALLED and stage == TOTALLED)


## Back to new: every panel restored, the loose pieces swept away.
func repair() -> void:
	for z in ZONES:
		damage[z] = 0.0
	clear_debris()
	_refresh(false)


## M018: damage as saved (zone -> amount), laid on without the show; the parts
## gone lie where they would have come to rest.
func set_damage(saved: Dictionary) -> void:
	for z in ZONES:
		damage[z] = clampf(float(saved.get(z, 0.0)), 0.0, 1.2)
	_refresh(false)


## M018: any damage at all.
func damaged() -> bool:
	for z in ZONES:
		if float(damage[z]) > 0.0:
			return true
	return false


## M018: a headlamp ("l" / "r") still lit, or a tail lamp (on the rear wings) still there.
func headlamp_working(side: String) -> bool:
	return _lamp_working("headlamp_" + side)


func tail_lamps_working() -> bool:
	return int(levels.rear) < 2


func clear_debris() -> void:
	for d in _debris:
		if is_instance_valid(d):
			d.queue_free()
	_debris.clear()
	_thrown.clear()


func _level_of(amount: float) -> int:
	var n := 0
	for t in _manifest.level_at:
		if amount >= float(t):
			n += 1
	return n


func _compute() -> void:
	var worst := 0
	var total := 0.0
	for z in ZONES:
		levels[z] = _level_of(float(damage[z]))
		worst = maxi(worst, int(levels[z]))
		total += float(damage[z])
	stage = TOTALLED if worst >= 3 or total >= TOTAL_LIMIT else mini(worst, WRECKED)


## The image a part shows now, or null when it is gone (mirrors part_image in
## paint_layered_sedan.py).
func part_image(def: Dictionary) -> Variant:
	if def.has("wheel"):
		var a := int(levels[def.wheel[0]])
		var b := int(levels[def.wheel[1]])
		return null if maxi(a, b) == 3 and mini(a, b) >= 2 else "wheel"
	var zone: String = def.zone
	var level := 0
	match zone:
		"none":
			level = 0
		"overall":
			level = stage
		"cabin":
			var worst := 0
			for z in ZONES:
				worst = maxi(worst, int(levels[z]))
			level = 2 if stage == TOTALLED else (1 if worst >= 2 else 0)
		_:
			level = int(levels[zone])
			if def.has("side"):
				level = maxi(level, int(levels[def.side]) - 1)
			if def.get("glass", false) and maxi(int(levels.left), int(levels.right)) >= 2:
				level = maxi(level, 1)
	var images: Array = def.images
	return images[mini(level, images.size() - 1)]


func _refresh(animate: bool) -> void:
	var before := stage
	_compute()
	for entry in _layers:
		var def: Dictionary = entry.def
		var s: Sprite2D = entry.sprite
		var image = part_image(def)
		s.visible = image != null
		if image != null:
			s.texture = _tex(image)
		elif def.has("detach") and not _thrown.has(def.name):
			_throw(def, animate)
	_update_fx()
	if animate and stage > before:
		_flash = 1.0
		if stage == TOTALLED:
			totalled.emit()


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
		var force := rng.randf_range(80.0, 130.0) * (1.35 if stage == TOTALLED else 1.0)
		d.launch(throw * force * k + car_velocity * 0.7, rng.randf_range(-6.0, 6.0), rng.randf_range(80.0, 130.0) * k)
	else:
		# placed where it would have come to rest
		d.global_position += throw * 30.0 * k
		d.global_rotation += randf_range(-0.6, 0.6)
		d.settle()
	_debris.append(d)
	_thrown[def.name] = d


# ------------------------------------------------------------------ frame
func _process(delta: float) -> void:
	_time += delta
	for entry in _layers:
		if entry.def.get("steer", false):
			entry.sprite.rotation = wheel_angle
	if _shadow != null:
		# the shadow falls the same way whichever way the car points (a high street lamp / moon)
		_shadow.global_position = global_position + Vector2(2.5, 3.5) * (display_length / 86.0)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 4.0)
	var f := 1.0 + _flash * 1.4
	for entry in _layers:
		if not entry.def.get("shadow", false):
			entry.sprite.self_modulate = Color(f, f, f)
	for z in ZONES:
		var g: Sprite2D = _fx[z].glow
		if g.visible:
			var flick := 0.75 + 0.25 * sin(_time * 23.0 + z.length()) * sin(_time * 7.3 + 1.0 + z.length())
			var big := float(g.get_meta("big", 1.0))
			g.modulate = Color(1.0, 0.55, 0.2, 0.3 * flick)
			g.scale = Vector2.ONE * (1.0 + 0.15 * flick) * big
	for i in _lamp_glows.size():
		_lamp_glows[i].visible = lamps_on and _lamp_working("headlamp_l" if i == 0 else "headlamp_r")


func _lamp_working(layer_name: String) -> bool:
	for entry in _layers:
		if entry.def.name == layer_name:
			var img = part_image(entry.def)
			return img != null and not String(img).ends_with("_2")
	return false


# ------------------------------------------------------------------ smoke, fire, steam
func _build_fx() -> void:
	var steam_tex := _resolver.get_texture("fx/steam")
	_glow_tex = _resolver.get_texture("fx/glow")
	_add = CanvasItemMaterial.new()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for z in ZONES:
		var spot: Dictionary = _manifest.zones[z]
		var smoke := _particles(steam_tex, 7, 1.6)
		smoke.position = _pt(spot.smoke)
		smoke.direction = Vector2(-1, -0.5)
		smoke.spread = 30.0
		smoke.scale_amount_curve = _grow()
		var fire := _particles(_glow_tex, 24, 0.55)
		fire.position = _pt(spot.fire)
		fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		fire.color_ramp = _ramp(Color(1.0, 0.85, 0.4, 0.95), Color(0.9, 0.2, 0.05, 0.0))
		fire.direction = Vector2(-1, -0.2)
		fire.spread = 25.0
		fire.material = _add
		var glow := Sprite2D.new()
		glow.texture = _glow_tex
		glow.material = _add
		glow.position = fire.position
		glow.visible = false
		glow.add_to_group(&"m019_noir_glows")  # M019: firelight brings the colour back around it
		add_child(glow)
		_fx[z] = {"smoke": smoke, "fire": fire, "glow": glow}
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
	for side in [-1.0, 1.0]:
		var g := Sprite2D.new()
		g.texture = _glow_tex
		g.material = _add
		g.position = Vector2(262, 43 + side * 24.0) - _centre
		g.scale = Vector2(2.6, 1.1)
		g.modulate = Color(1.0, 0.93, 0.72, 0.45)
		g.visible = false
		add_child(g)
		_lamp_glows.append(g)


func _pt(p: Array) -> Vector2:
	return Vector2(p[0], p[1]) - _centre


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


## Smoke where a zone is wrecked; a small engine fire once the front is
## wrecked; a totalled car burns hard wherever it is wrecked, the engine
## always, under heavier, darker smoke. The fire stays a core of flame with
## the smoke blown off behind it, so the wreck itself stays readable.
func _update_fx() -> void:
	var dead := stage == TOTALLED
	for z in ZONES:
		var fx: Dictionary = _fx[z]
		var smoke: CPUParticles2D = fx.smoke
		var fire: CPUParticles2D = fx.fire
		var glow: Sprite2D = fx.glow
		var wrecked := int(levels[z]) >= 2
		smoke.emitting = wrecked or (dead and z == "front")
		# lighter than the wet asphalt, or it vanishes against it
		smoke.amount = 14 if dead else 8
		smoke.lifetime = 2.4 if dead else 1.6
		smoke.color_ramp = _ramp(Color(0.42, 0.4, 0.39, 0.8), Color(0.55, 0.54, 0.54, 0.0)) if dead \
			else _ramp(Color(0.55, 0.54, 0.53, 0.55), Color(0.62, 0.62, 0.62, 0.0))
		smoke.initial_velocity_min = 30.0
		smoke.initial_velocity_max = 90.0 if dead else 80.0
		smoke.scale_amount_min = 0.7 if dead else 0.5
		smoke.scale_amount_max = 1.9 if dead else 1.3
		# a totalled car burns at the engine and wherever it is crushed (level 3);
		# a wrecked front has the small engine fire
		var crushed := int(levels[z]) >= 3
		var big_fire := dead and (crushed or z == "front")
		var burning := big_fire or (z == "front" and wrecked)
		fire.emitting = burning
		glow.visible = burning
		var big := 1.45 if big_fire else 1.0
		glow.set_meta("big", big)
		fire.amount = 34 if big_fire else 24
		fire.lifetime = 0.7 if big_fire else 0.55
		fire.emission_rect_extents = Vector2(14, 6) * (1.4 if big_fire else 1.0)
		fire.initial_velocity_min = 20.0
		fire.initial_velocity_max = 70.0 if big_fire else 55.0
		fire.scale_amount_min = 0.06
		fire.scale_amount_max = 0.19 if big_fire else 0.16
	_steam.emitting = stage == DAMAGED and int(levels.front) >= 1


## A burst of glass and chrome from where the blow landed.
func _burst(zone: String, heavy: bool) -> void:
	var p := CPUParticles2D.new()
	p.texture = _tex("shard")
	p.amount = 30 if heavy else 14
	p.lifetime = 0.8 if heavy else 0.7
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	p.gravity = Vector2.ZERO
	p.spread = 180.0
	p.initial_velocity_min = 140.0
	p.initial_velocity_max = 480.0 if heavy else 420.0
	p.damping_min = 300.0
	p.damping_max = 500.0
	p.angular_velocity_min = -720.0
	p.angular_velocity_max = 720.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3 if heavy else 1.2
	p.color_ramp = _ramp(Color(0.85, 0.93, 1.0, 1), Color(0.8, 0.85, 0.9, 0))
	p.hue_variation_min = -0.05
	p.hue_variation_max = 0.05
	p.position = _pt(_manifest.zones[zone].hit)
	p.z_index = 2
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	if heavy:
		# the moment it goes: a flash of flame from the engine
		var f := Sprite2D.new()
		f.texture = _glow_tex
		f.material = _add
		f.position = _pt(_manifest.zones.front.fire)
		f.modulate = Color(1.0, 0.7, 0.3, 0.9)
		f.z_index = 2
		add_child(f)
		f.scale = Vector2.ONE * 1.0
		var tw := f.create_tween()
		tw.tween_property(f, "scale", Vector2.ONE * 4.0, 0.35).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(f, "modulate:a", 0.0, 0.5)
		tw.tween_callback(f.queue_free)
