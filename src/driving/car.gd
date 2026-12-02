class_name Car
extends CharacterBody2D
## Scene wrapper for CarModel: applies the driver's command each physics tick,
## moves the body with continuous collision and feeds wall contacts back into
## the model. Car-to-car contacts are resolved symmetrically through CarModel.
## Without a driver the car is parked: it only moves when shoved, and stops.

signal wall_hit(normal: Vector2, impact_speed: float)
signal car_hit(other: Car, impact_speed: float)
## M018: another car drove into this one (it emitted car_hit); this one may be standing still.
signal rammed(by: Car, impact_speed: float)
## M018: a bullet struck the car at `at`, travelling along `direction`.
signal shot(at: Vector2, direction: Vector2)
## M015: the car, driven, struck a person this hard (closing speed, px/s).
signal struck_person(person: Walker, impact_speed: float)

const MAX_SLIDES := 4
## Simulation step used for all driving maths, independent of engine timing.
## Matches the project's 60 physics ticks per second.
const FIXED_STEP := 1.0 / 60.0
## M015: a car that strikes people (one Danny can drive, while driven) knocks
## somebody down when it meets them at this speed or more; slower, they stand
## in its way as before. It keeps this much of its speed through them, and
## passes them (no contact) for PASS_TIME s.
const STRIKE_SPEED := 70.0
const STRIKE_KEEP := 0.86
const PASS_TIME := 0.7

var model: CarModel
var vehicle: VehicleType
## Logical image name of this car's paint scheme.
var paint := ""
## Driver command, set by whoever drives (the player controller, tests).
var steer := 0.0
var throttle := false
var brake := false
var handbrake := false
## Someone is at the wheel. Otherwise the car is parked.
var driven := false
## Consolidation (layered sedan): the engine is dead (CarWreckage) - throttle,
## brake and handbrake do nothing; the wheel counts for `failure_steer` of its turn.
var engine_dead := false
var failure_steer := 1.0
var active := true
## M015: whether it knocks people down (the cars Danny can drive; the
## traffic keeps clear of people and stops short of them).
var strikes_people := false
## People it has just struck and is passing (Walker -> seconds left).
var _passing := {}
## Smoothness fix: where the car stood at the end of the previous physics tick.
var _prev_position := Vector2.ZERO

@onready var sprite: Sprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow


## Smoothness fix: the car moves in 60 Hz physics ticks, but is drawn between
## them (physics interpolation, for the cars only), so it glides on screens of
## any refresh rate. Presentation only: physics, collisions and handling read
## global_position as always.
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_prev_position = global_position


## Where the car is drawn this frame: between the last two physics ticks, as
## the engine interpolates it (the camera follows this, not the tick position).
func visual_position() -> Vector2:
	if not is_physics_interpolated_and_enabled():
		return global_position
	return _prev_position.lerp(global_position, Engine.get_physics_interpolation_fraction())


func setup(p_vehicle: VehicleType, texture: Texture2D, paint_name: String = "") -> void:
	vehicle = p_vehicle
	paint = paint_name
	model = CarModel.new(vehicle.params)
	model.position = global_position
	model.heading = global_rotation
	if texture != null:
		sprite.texture = texture
		sprite.scale = AssetCatalog.scale_for(texture, vehicle.size)
	var shadow_tex := SoftShadow.texture()
	shadow.texture = shadow_tex
	shadow.scale = (vehicle.size + Vector2(14, 12)) / Vector2(shadow_tex.get_size())
	aim_shadow()
	add_to_group(&"m019_noir_keep")  # M019: a car keeps some of its paint in the dark
	set_meta(&"noir_size", vehicle.size)
	if vehicle.collision_chamfer >= 0.0:
		# M009: a long boxy body (lorry, bus) - a box with its corners cut, along +X
		var h := vehicle.collision * 0.5
		var c := minf(vehicle.collision_chamfer, minf(h.x, h.y) * 0.9)
		var box := ConvexPolygonShape2D.new()
		box.points = PackedVector2Array([Vector2(h.x, -h.y + c), Vector2(h.x, h.y - c), Vector2(h.x - c, h.y), Vector2(-h.x + c, h.y),
			Vector2(-h.x, h.y - c), Vector2(-h.x, -h.y + c), Vector2(-h.x + c, -h.y), Vector2(h.x - c, -h.y)])
		$Shape.rotation = 0.0
		$Shape.shape = box
	else:
		var capsule := CapsuleShape2D.new()
		capsule.radius = vehicle.collision.y * 0.5
		capsule.height = vehicle.collision.x
		$Shape.shape = capsule


## Places the car at rest at the given transform.
func place(at: Transform2D) -> void:
	global_position = at.origin
	global_rotation = at.get_rotation()
	clear_command()
	_prev_position = global_position
	reset_physics_interpolation()  # a jump, not a glide
	if model != null:
		model.position = global_position
		model.heading = global_rotation
		model.velocity = Vector2.ZERO
		model.yaw_rate = 0.0
	aim_shadow()


## M010: the soft shadow under the car falls the same way as every other
## shadow in the city (Shadows.DIR), whichever way the car faces.
func aim_shadow() -> void:
	if shadow != null:
		shadow.position = (Shadows.DIR * 6.0).rotated(-global_rotation)


func clear_command() -> void:
	steer = 0.0
	throttle = false
	brake = false
	handbrake = false


## A bullet struck the car: a tiny nudge (the sparks and sound are presentation).
func hit_by_bullet(at: Vector2, direction: Vector2, _shooter: Node = null) -> void:
	if model != null:
		model.velocity += direction.normalized() * 4.0
	shot.emit(at, direction)


func speed() -> float:
	return model.velocity.length() if model != null else 0.0


func _physics_process(_delta: float) -> void:
	_prev_position = global_position
	if not _passing.is_empty():
		_pass_people(FIXED_STEP)
	if model == null or not active:
		return
	if driven and engine_dead:
		model.update(FIXED_STEP, steer * failure_steer, false, false, false)
	elif driven:
		model.update(FIXED_STEP, steer, throttle, brake, handbrake)
	else:
		if model.velocity == Vector2.ZERO and model.yaw_rate == 0.0:
			return  # parked and still: nothing to simulate
		model.update_parked(FIXED_STEP)
	global_rotation = model.heading
	var motion := model.velocity * FIXED_STEP
	for i in MAX_SLIDES:
		var collision := move_and_collide(motion)
		if collision == null:
			break
		var normal := collision.get_normal()
		var other := collision.get_collider() as Car
		var person := collision.get_collider() as Walker
		if person != null and strikes_people and driven and -model.velocity.dot(normal) >= STRIKE_SPEED:
			# M015: it knocks them down and goes on through, a little slower
			var impact := -model.velocity.dot(normal)
			_passing[person] = PASS_TIME
			add_collision_exception_with(person)
			person.add_collision_exception_with(self)
			model.velocity *= STRIKE_KEEP
			struck_person.emit(person, impact)
			motion = collision.get_remainder() * STRIKE_KEEP
		elif other != null and other.model != null:
			var closing := -(model.velocity - other.model.velocity).dot(normal)
			CarModel.resolve_car_collision(model, other.model, normal, collision.get_position(), global_position, other.global_position)
			if closing > 0.0:
				car_hit.emit(other, closing)
				other.rammed.emit(self, closing)
			motion = collision.get_remainder().slide(normal)
		else:
			var impact := -model.velocity.dot(normal)
			var keep := model.apply_wall_collision(normal, FIXED_STEP)
			if impact > 0.0:
				wall_hit.emit(normal, impact)
			global_rotation = model.heading
			motion = collision.get_remainder().slide(normal) * keep
		if motion.length_squared() < 0.0001:
			break
	model.position = global_position
	aim_shadow()


## M015: the people it struck lately are solid to it again once it is past them.
func _pass_people(delta: float) -> void:
	for w in _passing.keys():
		if not is_instance_valid(w):
			_passing.erase(w)
			continue
		_passing[w] = float(_passing[w]) - delta
		if float(_passing[w]) <= 0.0:
			_passing.erase(w)
			remove_collision_exception_with(w)
			(w as Walker).remove_collision_exception_with(self)
