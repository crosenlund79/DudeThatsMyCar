class_name Blood
extends Node2D
## M019: blood. Where a bullet strikes someone, a spatter thrown the way the
## round travelled; where a car runs somebody down, a smear; under a body that
## goes down, a pool that spreads for a while; a blot on the clothes of the
## wounded. Drawn on the ground (over the pavement and the rooms' floors,
## under people), in the noir's blood mask (NoirView.NOIR_BLOOD) so it stays
## red in any light. It stays through the next day and is cleaned up when the
## next night begins while he sleeps (clear()); the oldest go first beyond MAX.
## The painted marks are made here from a seed (soft, hand-painted edges, a
## darker rim, a few droplets), a handful of each kind, once.

const MAX := 60
const RED := Color(0.48, 0.02, 0.02)
## Set by main: the one in the game (walkers reach it for their pools and blots).
static var instance: Blood = null

static var _splats: Array[Texture2D] = []
static var _pools: Array[Texture2D] = []
var _marks: Array[Sprite2D] = []
var _rng := RandomNumberGenerator.new()


func setup(parent: Node) -> void:
	name = "Blood"
	z_as_relative = false
	z_index = Layers.Z_DECAL + 3
	parent.add_child(self)
	instance = self
	_rng.seed = 1932019


## A bullet struck someone at `at` going `direction`: a spatter beyond them.
func shot(at: Vector2, direction: Vector2) -> void:
	var d := direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	_mark(_splat(), at + d * _rng.randf_range(10.0, 22.0), d.angle(), Vector2(46, 30) * _rng.randf_range(0.8, 1.25), 0.95)
	if _rng.randf() < 0.6:
		_mark(_splat(), at + d * _rng.randf_range(26.0, 44.0) + d.orthogonal() * _rng.randf_range(-8.0, 8.0),
			d.angle() + _rng.randf_range(-0.5, 0.5), Vector2(18, 12) * _rng.randf_range(0.8, 1.3), 0.85)


## A car ran somebody down at `at`, going `along`: a smear along the road.
func run_down(at: Vector2, along: Vector2) -> void:
	var d := along.normalized() if along != Vector2.ZERO else Vector2.RIGHT
	_mark(_splat(), at + d * 8.0, d.angle(), Vector2(60, 22), 0.85)


## Someone went down at `at`: a pool under them that spreads over a few seconds.
func pool(at: Vector2, facing: float) -> Sprite2D:
	var s := _mark(_pool(), at + Vector2.from_angle(facing) * 8.0, facing + PI * 0.5, Vector2(24, 17), 0.92)
	var t := s.create_tween()
	t.tween_property(s, "scale", s.scale * 2.0, 8.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return s


## The next night began while he slept: the street was hosed down.
func clear() -> void:
	for m in _marks:
		if is_instance_valid(m):
			m.queue_free()
	_marks.clear()


func count() -> int:
	return _marks.size()


func _mark(tex: Texture2D, at: Vector2, rot: float, size: Vector2, alpha: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.global_position = at
	s.rotation = rot
	s.scale = size / Vector2(tex.get_size())
	s.modulate = Color(1, 1, 1, alpha)
	s.add_to_group(NoirView.NOIR_BLOOD)
	add_child(s)
	_marks.append(s)
	while _marks.size() > MAX:
		var old: Sprite2D = _marks.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	return s


func _splat() -> Texture2D:
	if _splats.is_empty():
		for k in 5:
			_splats.append(ImageTexture.create_from_image(splat_image(128, 1932 + k, false)))
	return _splats[_rng.randi() % _splats.size()]


func _pool() -> Texture2D:
	if _pools.is_empty():
		for k in 3:
			_pools.append(ImageTexture.create_from_image(splat_image(128, 7700 + k, true)))
	return _pools[_rng.randi() % _pools.size()]


## A blood mark (pure): a soft-edged body of overlapping blobs (one round pool,
## or a spatter thrown towards +x with droplets), darker at the rim, glossy in
## the middle - painted, not stamped.
static func splat_image(n: int, seed: int, is_pool: bool) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var blobs: Array = []
	if is_pool:
		for k in 7:
			blobs.append([Vector2(rng.randf_range(-0.18, 0.18), rng.randf_range(-0.14, 0.14)), rng.randf_range(0.2, 0.32)])
	else:
		blobs.append([Vector2(-0.12, 0.0), 0.2])
		for k in 9:
			var t := rng.randf_range(0.0, 1.0)
			blobs.append([Vector2(-0.1 + t * 0.55, rng.randf_range(-0.2, 0.2) * t), lerpf(0.13, 0.03, t)])
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for j in n:
		for i in n:
			var p := Vector2((i + 0.5) / n - 0.5, (j + 0.5) / n - 0.5)
			var f := 0.0
			for b in blobs:
				var r: float = b[1]
				f += exp(-(p - (b[0] as Vector2)).length_squared() / (r * r))
			var inside := smoothstep(0.3, 0.42, f)
			if inside <= 0.0:
				continue
			var rim := 1.0 - smoothstep(0.42, 0.85, f)
			var c := RED.darkened(0.35 * rim).lerp(Color(0.62, 0.06, 0.05), 0.2 * smoothstep(1.2, 2.2, f))
			img.set_pixel(i, j, Color(c.r, c.g, c.b, inside * 0.95))
	return img


func _exit_tree() -> void:
	if instance == self:
		instance = null
