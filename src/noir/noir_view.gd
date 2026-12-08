class_name NoirView
extends Node
## M019: selective-colour noir. One full-screen pass over the world (on its own
## canvas layer, under the rain, the vignette and the HUD) grades what was
## drawn - lit by the game's own lights - towards a cold near-monochrome at
## night and much less by day (DayLight). Where colour comes back is drawn in
## a small mask viewport that follows the camera:
##   - every artificial light the game already has (DayLight's lamps, his glow,
##     the coppers' torches, every car's headlight beam - group NOIR_LIGHTS - and
##     the additive glows: shop-window pools, club doors, lit signs) is drawn
##     there with its own texture, scale, rotation, colour and energy: colour
##     returns where, and as strongly as, the lighting falls;
##   - people and cars (group NOIR_KEEP) keep a measured share of their colour;
##   - blood (group NOIR_BLOOD) keeps all of it, always.
## `enabled` / `intensity` are the developer tools' comparison controls
## (Preferences "noir", "noir_intensity").

const LAYER := 1
const MASK_SCALE := 0.25
const NOIR_LIGHTS := &"m019_noir_lights"
const NOIR_KEEP := &"m019_noir_keep"
const NOIR_BLOOD := &"m019_noir_blood"
## Additive sprites that are light (fire, a muzzle flash) without being a lamp of the night.
const NOIR_GLOWS := &"m019_noir_glows"
## Colour left away from the light: at night, and in full day.
const NIGHT_SAT := 0.1
const DAY_SAT := 0.9
## The share of colour people and cars keep in the dark.
const KEEP := 0.38
## How strongly a light's energy brings colour back (per unit of energy).
const LIGHT_RESTORE := 0.85
const GLOW_RESTORE := 0.9
## How often the list of lights, glows, people and blood is gathered again (s).
const GATHER_EVERY := 0.5
## (Good Night) Only the sources this near the view when gathered are looked at each frame (world px
## beyond the view's own margin): more than anything can travel, or the camera move, between two
## gatherings. A camera that jumps further than JUMP gathers again at once.
const NEAR := 900.0
const JUMP := 300.0

var camera: Camera2D
var enabled := true
var intensity := 1.0
var material: ShaderMaterial
var layer: CanvasLayer
var rect: ColorRect
var mask: SubViewport
var _mask_camera: Camera2D
var _mirrors := {}  # source instance id -> Sprite2D in the mask
var _sources: Array = []
var _near: Array = []
var _gather_left := 0.0
var _gathered_at := Vector2.INF
var _mirror_root: Node2D
var _blob: Texture2D


func setup(p_camera: Camera2D, parent: Node) -> void:
	camera = p_camera
	name = "Noir"
	parent.add_child(self)
	mask = SubViewport.new()
	mask.name = "NoirMask"
	mask.transparent_bg = false
	mask.disable_3d = true
	mask.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	mask.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(mask)
	var back := CanvasLayer.new()
	back.layer = -1
	mask.add_child(back)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(black)
	_mask_camera = Camera2D.new()
	_mask_camera.ignore_rotation = true
	_mask_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # (M020: follows the main camera itself)
	mask.add_child(_mask_camera)
	_mask_camera.make_current()
	_mirror_root = Node2D.new()
	mask.add_child(_mirror_root)
	_blob = LightTextures.radial()
	layer = CanvasLayer.new()
	layer.layer = LAYER
	add_child(layer)
	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	material.shader = load("res://src/noir/noir.gdshader")
	material.set_shader_parameter("mask_tex", mask.get_texture())
	rect.material = material
	layer.add_child(rect)


## The colour left away from the light now (by the hour).
static func base_saturation() -> float:
	return lerpf(NIGHT_SAT, DAY_SAT, smoothstep(0.0, 1.0, DayLight.daylight))


func _process(delta: float) -> void:
	var on := enabled and intensity > 0.001 and camera != null and camera.is_inside_tree()
	layer.visible = on
	mask.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		return
	material.set_shader_parameter("base_sat", base_saturation())
	material.set_shader_parameter("intensity", intensity)
	material.set_shader_parameter("emissive", 1.0 - smoothstep(0.0, 0.6, DayLight.daylight))
	var screen := get_viewport().get_visible_rect().size
	var size := Vector2i(maxi(1, int(screen.x * MASK_SCALE)), maxi(1, int(screen.y * MASK_SCALE)))
	if mask.size != size:
		mask.size = size
	_mask_camera.global_position = camera.get_screen_center_position()
	_mask_camera.zoom = camera.zoom * MASK_SCALE
	var centre := camera.get_screen_center_position()
	var view := Rect2(centre - screen / camera.zoom * 0.5, screen / camera.zoom).grow(260.0)
	_gather_left -= delta
	if _gather_left <= 0.0 or centre.distance_to(_gathered_at) > JUMP:
		_gather_left = GATHER_EVERY
		_gathered_at = centre
		_gather()
		_pick_near(view)
	for s in _near:
		_mirror(s, view)


## (Good Night) The sources near the view now; every other one's mirror put out.
func _pick_near(view: Rect2) -> void:
	var area := view.grow(NEAR)
	_near.clear()
	for s in _sources:
		var n: Variant = s.node
		var at: Vector2 = (n as Node2D).global_position if n is Node2D else Vector2.ZERO
		if area.has_point(at):
			_near.append(s)
			continue
		var m: Sprite2D = _mirrors.get((n as Object).get_instance_id())
		if m != null and m.visible:
			m.visible = false


## Every source of colour in the loaded city, and a mirror for each (gone ones dropped).
func _gather() -> void:
	var tree := get_tree()
	_sources.clear()
	for g in [DayLight.LIGHTS, NOIR_LIGHTS, DayLight.GLOWS, NOIR_GLOWS, NOIR_KEEP, NOIR_BLOOD]:
		for n in tree.get_nodes_in_group(g):
			if n is CanvasItem and (n as Node).is_inside_tree():
				_sources.append({"node": n, "kind": g})
	var alive := {}
	for s in _sources:
		alive[(s.node as Object).get_instance_id()] = true
	for id in _mirrors.keys():
		if not alive.has(id):
			(_mirrors[id] as Node).queue_free()
			_mirrors.erase(id)


func _mirror(s: Dictionary, view: Rect2) -> void:
	var src: Variant = s.node
	if not is_instance_valid(src):
		return  # freed since the last gathering (its mirror goes at the next)
	var n: CanvasItem = src
	var id := n.get_instance_id()
	var m: Sprite2D = _mirrors.get(id)
	var at: Vector2 = (n as Node2D).global_position if n is Node2D else Vector2.ZERO
	if not view.has_point(at):  # (Good Night: out of view - hidden at once, nothing else looked at)
		if m != null and m.visible:
			m.visible = false
		return
	if m == null:
		m = Sprite2D.new()
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.material = add
		_mirror_root.add_child(m)
		_mirrors[id] = m
	var shown := n.is_visible_in_tree()
	var kind: StringName = s.kind
	if kind == DayLight.LIGHTS or kind == NOIR_LIGHTS:
		var l := n as Light2D
		shown = shown and l.enabled and l.energy > 0.01
		if shown:
			var pl := l as PointLight2D
			m.texture = pl.texture if pl != null else _blob
			m.offset = pl.offset if pl != null else Vector2.ZERO
			m.global_transform = l.global_transform
			m.scale = l.global_transform.get_scale() * (pl.texture_scale if pl != null else 1.0)
			m.modulate = Color(clampf(l.energy * LIGHT_RESTORE, 0.0, 1.5), 0.0, 0.0, 1.0)
	elif kind == DayLight.GLOWS or kind == NOIR_GLOWS:
		var sp := n as Sprite2D
		shown = shown and sp != null and sp.texture != null
		if shown:
			var a := sp.modulate.a * sp.self_modulate.a
			shown = a > 0.02
			m.texture = sp.texture
			m.centered = sp.centered
			m.offset = sp.offset
			m.global_transform = sp.global_transform
			m.modulate = Color(a * GLOW_RESTORE, 0.0, 0.0, 1.0)
	elif kind == NOIR_KEEP:
		if shown:
			var size: Vector2 = n.get_meta(&"noir_size", Vector2(40, 40))
			m.texture = _blob
			m.offset = Vector2.ZERO
			m.global_transform = Transform2D(0.0, at + n.get_meta(&"noir_offset", Vector2.ZERO))  # pilot: a standing figure's middle
			m.scale = size * 1.4 / Vector2(_blob.get_size())
			m.modulate = Color(0.0, 0.0, KEEP, 1.0)
	elif kind == NOIR_BLOOD:
		var b := n as Sprite2D
		shown = shown and b != null and b.texture != null
		if shown:
			m.texture = b.texture
			m.centered = b.centered
			m.offset = b.offset
			m.global_transform = b.global_transform
			m.modulate = Color(0.0, b.modulate.a * 1.2, 0.0, 1.0)
	if m.visible != shown:
		m.visible = shown
