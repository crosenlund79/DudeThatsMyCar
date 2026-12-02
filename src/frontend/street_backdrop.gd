class_name StreetBackdrop
extends Control
## M020: the main menu's picture - a Chicago street at night, 1932, painted from the game's own
## facades (the tenement, the Copper Owl, the Belvedere, the greystone, the brick shops) seen
## from across the road: their windows lit warm against the dark, a row of street lamps with
## their glow on the wet asphalt, the skyline beyond, rain and a little fog drifting, a faint
## film grain over it all. Cheap: a few dozen sprites and a rain of lines; nothing of the city
## is built or simulated.

const FACADES := ["tenement", "club", "deco", "greystone", "brick_brown", "brick_red", "tenement", "market"]
const NIGHT := Color(0.26, 0.25, 0.34)
const WARM := Color(1.0, 0.72, 0.38)

var resolver: AssetResolver
var _wash: TextureRect
var _rng := RandomNumberGenerator.new()
var _skyline: Array = []  # [Rect2 (fraction of the screen), lit windows: [Vector2]]
var _drops: Array = []  # [Vector2 (fraction), speed, length]
var _lit: Array[TextureRect] = []
var _lamps: Array[TextureRect] = []
var _fog: TextureRect
var _t := 0.0
var _street: Control
var _grain: ColorRect
var _front: Control  # the lamps, the wet road and the rain, over the facades

const GRAIN_SHADER := """
shader_type canvas_item;
uniform float time = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float n = hash(floor(FRAGCOORD.xy * 0.5) + floor(time * 24.0) * 7.0) - 0.5;
	float vig = smoothstep(0.95, 0.35, distance(uv, vec2(0.5, 0.55)));
	COLOR = vec4(vec3(0.5 + n * 0.5), 0.025);
	COLOR = mix(vec4(0.0, 0.0, 0.0, 0.62), COLOR, vig);
}
"""


func setup(p_resolver: AssetResolver) -> void:
	resolver = p_resolver
	name = "StreetBackdrop"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 1932
	for i in 26:  # the skyline beyond the street
		var w := _rng.randf_range(0.035, 0.08)
		var h := _rng.randf_range(0.14, 0.4)
		var x := _rng.randf_range(-0.05, 1.0)
		var wins := []
		for j in _rng.randi_range(2, 9):
			wins.append(Vector2(_rng.randf_range(0.15, 0.85), _rng.randf_range(0.08, 0.9)))
		_skyline.append([Rect2(x, 0.62 - h, w, h), wins])
	for i in 220:
		_drops.append([Vector2(_rng.randf(), _rng.randf()), _rng.randf_range(0.9, 1.5), _rng.randf_range(0.018, 0.04)])
	_street = Control.new()
	_street.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_street)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for f in FACADES + FACADES:  # M020R: twice over, so a 32:9 screen has no gaps at its ends
		var base := TextureRect.new()
		base.texture = resolver.get_texture("facades/" + f)
		base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		base.stretch_mode = TextureRect.STRETCH_SCALE
		base.modulate = NIGHT
		base.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_street.add_child(base)
		var lit := TextureRect.new()
		lit.texture = resolver.get_texture("facades/" + f + "_lit")
		lit.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lit.stretch_mode = TextureRect.STRETCH_SCALE
		lit.material = add
		lit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_street.add_child(lit)
		_lit.append(lit)
	_front = Control.new()
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_front.draw.connect(_draw_front)
	add_child(_front)
	var glow := resolver.get_texture("fx/glow")
	for i in 5:
		var g := TextureRect.new()
		g.texture = glow
		g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g.stretch_mode = TextureRect.STRETCH_SCALE
		g.material = add
		g.modulate = Color(WARM, 0.75)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(g)
		_lamps.append(g)
	_fog = TextureRect.new()
	_fog.texture = resolver.get_texture("fx/fog")
	_fog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fog.stretch_mode = TextureRect.STRETCH_TILE
	_fog.modulate = Color(0.55, 0.55, 0.65, 0.16)
	_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fog)
	_grain = ColorRect.new()
	_grain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = GRAIN_SHADER
	sm.shader = sh
	_grain.material = sm
	add_child(_grain)
	var wash := TextureRect.new()  # dark down the left, behind the menu's words
	var grad := Gradient.new()
	grad.set_color(0, Color(0.0, 0.0, 0.0, 0.88))
	grad.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	grad.add_point(0.5, Color(0.0, 0.0, 0.0, 0.72))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_to = Vector2(1, 0)
	gt.width = 256
	gt.height = 4
	wash.texture = gt
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wash = wash
	add_child(wash)
	resized.connect(_layout)
	_layout()


## M020R: the menu's frame on a wide screen: at most 21:9, centred.
static func frame_of(s: Vector2) -> Rect2:
	var w := minf(s.x, s.y * 21.0 / 9.0)
	return Rect2(Vector2((s.x - w) * 0.5, 0.0), Vector2(w, s.y))


func _layout() -> void:
	var s := size
	if s.x <= 0.0:
		return
	var fr := frame_of(s)
	_wash.position = Vector2.ZERO
	_wash.size = Vector2(fr.position.x + fr.size.x * 0.6, s.y)  # dark down the left, as far as the menu's words
	var h := s.y * 0.5  # the facades' height on screen (they stand on the far kerb)
	var w := h * 256.0 / 192.0
	var top := s.y * 0.72 - h
	var n := _lit.size()
	var start := (s.x - w * n) * 0.5
	var kids := _street.get_children()
	for i in n:
		for k in [0, 1]:
			var c := kids[i * 2 + k] as Control
			c.position = Vector2(start + i * w, top)
			c.size = Vector2(w + 1.0, h)
	for i in _lamps.size():
		var g := _lamps[i]
		var gs := s.y * 0.34
		g.size = Vector2(gs, gs)
		g.position = Vector2(s.x * (0.1 + i * 0.2) - gs * 0.5, s.y * 0.56 - gs * 0.5)
	_fog.size = Vector2(s.x + 512.0, s.y * 0.5)
	_fog.position.y = s.y * 0.45
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	for i in _lit.size():  # a window or two flickers now and then
		_lit[i].modulate = Color(1, 1, 1, 0.82 + 0.1 * sin(_t * (0.7 + i * 0.13) + i) + (0.08 if fmod(_t * 3.1 + i * 1.7, 9.0) < 0.12 else 0.0))
	for g in _lamps:
		g.modulate.a = 0.7 + 0.04 * sin(_t * 9.0 + g.position.x)
	_fog.position.x = -fmod(_t * 12.0, 512.0)
	for d in _drops:
		var p: Vector2 = d[0]
		p.y += delta * float(d[1]) * 1.1
		p.x -= delta * 0.12
		if p.y > 1.05:
			p = Vector2(_rng.randf_range(0.0, 1.1), -0.05)
		d[0] = p
	(_grain.material as ShaderMaterial).set_shader_parameter("time", _t)
	_front.queue_redraw()


func _draw() -> void:
	var s := size
	# the sky: deep blue above, the city's sodium haze low down
	var sky := PackedColorArray([Color(0.02, 0.025, 0.05), Color(0.02, 0.025, 0.05), Color(0.16, 0.1, 0.08), Color(0.16, 0.1, 0.08)])
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, s.y * 0.62), Vector2(0, s.y * 0.62)]), sky)
	for b in _skyline:
		var r: Rect2 = b[0]
		var rr := Rect2(r.position * s, Vector2(r.size.x * s.y * 16.0 / 9.0, r.size.y * s.y))  # (M020R: never stretched wide)
		draw_rect(rr, Color(0.035, 0.035, 0.05))
		for wpos in b[1]:
			draw_rect(Rect2(rr.position + (wpos as Vector2) * rr.size, Vector2(2.5, 3.5)), Color(WARM, 0.55))
	# the street: the far kerb, the wet asphalt (the lamps in it: _draw_front)
	draw_rect(Rect2(0, s.y * 0.72, s.x, s.y * 0.04), Color(0.1, 0.095, 0.1))
	draw_rect(Rect2(0, s.y * 0.76, s.x, s.y * 0.24), Color(0.045, 0.045, 0.055))



func _draw_front() -> void:
	var s := size
	var c := _front
	for i in 5:
		var x := s.x * (0.1 + i * 0.2)
		# the post and its lantern
		c.draw_rect(Rect2(x - 3.0, s.y * 0.56, 6.0, s.y * 0.2), Color(0.05, 0.05, 0.06))
		c.draw_rect(Rect2(x - 9.0, s.y * 0.545, 18.0, 16.0), Color(1.0, 0.82, 0.5))
		c.draw_rect(Rect2(x - 11.0, s.y * 0.54, 22.0, 4.0), Color(0.06, 0.06, 0.07))
		# its reflection, stretched down the wet road
		for k in 10:
			var y := s.y * (0.78 + k * 0.022)
			c.draw_rect(Rect2(x - 7.0 + sin(_t * 2.0 + k) * 2.0, y, 14.0, 5.0), Color(WARM, 0.16 * (1.0 - k / 10.0)))
	# rain
	for d in _drops:
		var p: Vector2 = (d[0] as Vector2) * s
		var l := float(d[2]) * s.y
		c.draw_line(p, p + Vector2(-0.12, 1.0).normalized() * l, Color(0.7, 0.75, 0.85, 0.22), 1.0)
