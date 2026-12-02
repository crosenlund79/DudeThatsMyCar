extends Node2D
## PROTOTYPE - a piece knocked off the layered sedan (door, hood panel,
## bumper, headlamp, wheel). Deliberately simple, visual-only motion: thrown
## up and out, it falls (a fake height lifts and enlarges it over its
## shadow), bounces, slides and spins to a stop on the road. A wheel rolls
## away upright, then topples flat. No physics body: it can never push a car
## or change a simulation.

const GRAVITY := 900.0
const BOUNCE := 0.35
const GROUND_FRICTION := 5.5
const ROLL_FRICTION := 1.8

var velocity := Vector2.ZERO
var spin := 0.0
var height := 0.0
var vz := 0.0
var resting := false

var _sprite: Sprite2D
var _lift: Node2D
var _shadow: Sprite2D
var _flat: Texture2D
var _rolling: Texture2D
var _scale := 0.4
var _is_rolling := false


## flat: the piece lying on the road; rolling: an upright look while it rolls
## (wheels), or null. scale: car display px per template px.
func setup(flat: Texture2D, rolling: Texture2D, piece_scale: float, shadow_tex: Texture2D) -> void:
	_flat = flat
	_rolling = rolling
	_scale = piece_scale
	_shadow = Sprite2D.new()
	_shadow.texture = shadow_tex
	_shadow.modulate = Color(1, 1, 1, 0.55)
	add_child(_shadow)
	_lift = Node2D.new()
	add_child(_lift)
	_sprite = Sprite2D.new()
	_lift.add_child(_sprite)
	_show(_flat)


func _show(texture: Texture2D) -> void:
	_sprite.texture = texture
	_sprite.scale = Vector2.ONE * _scale
	var size := texture.get_size() * _scale
	_shadow.scale = (size + Vector2(4, 4)) / Vector2(216, 86) * 1.15


func launch(v: Vector2, p_spin: float, up: float) -> void:
	velocity = v
	spin = p_spin
	vz = up
	height = 4.0
	resting = false
	if _rolling != null:
		_is_rolling = true
		spin = 0.0
		_show(_rolling)
		rotation = v.angle()


## Puts it straight on the road, at rest (a car shown already wrecked).
func settle() -> void:
	height = 0.0
	vz = 0.0
	velocity = Vector2.ZERO
	spin = 0.0
	resting = true
	_is_rolling = false
	_show(_flat)
	_place()


func _process(delta: float) -> void:
	if resting or delta <= 0.0:
		return
	delta = minf(delta, 1.0 / 30.0)
	# up and down
	vz -= GRAVITY * delta
	height += vz * delta
	if height <= 0.0:
		height = 0.0
		if absf(vz) > 60.0:
			vz = -vz * BOUNCE
			velocity *= 0.8
			spin *= 0.7
		else:
			vz = 0.0
	# along the road
	var on_ground := height <= 0.5
	if on_ground:
		var friction := ROLL_FRICTION if _is_rolling else GROUND_FRICTION
		velocity = velocity.move_toward(Vector2.ZERO, velocity.length() * friction * delta + 6.0 * delta)
		spin = move_toward(spin, 0.0, absf(spin) * GROUND_FRICTION * delta + 0.5 * delta)
	position += velocity * delta
	if _is_rolling:
		if velocity.length() > 5.0:
			rotation = lerp_angle(rotation, velocity.angle(), 1.0 - exp(-delta * 6.0))
			velocity = velocity.rotated(sin(position.x * 0.03) * 0.25 * delta)  # a wobbling wheel wanders
		else:
			_topple()
	else:
		rotation += spin * delta
	_place()
	if on_ground and not _is_rolling and velocity.length() < 3.0 and absf(spin) < 0.05 and vz == 0.0:
		resting = true


func _topple() -> void:
	_is_rolling = false
	_show(_flat)
	var tw := create_tween()
	_sprite.scale = Vector2(_scale * 0.35, _scale)
	tw.tween_property(_sprite, "scale", Vector2.ONE * _scale, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	spin = 0.0
	velocity = Vector2.ZERO


func _place() -> void:
	# lifted pieces look a little larger, their shadow falls further away
	var lift := 1.0 + height * 0.006
	_lift.position = Vector2(0, -height * 0.35).rotated(-rotation)
	_lift.scale = Vector2.ONE * lift
	_shadow.position = Vector2(2.0 + height * 0.25, 3.0 + height * 0.35).rotated(-rotation)
	_shadow.modulate.a = 0.55 / (1.0 + height * 0.02)
