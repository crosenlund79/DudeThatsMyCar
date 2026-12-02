class_name CarWreckage
extends Node
## Consolidation (audio + layered car): the approved layered sedan prototype
## (src/prototype/layered_sedan/) on a real game car - Danny's own sedan.
## It takes the place of the car's flat sprite, shadow and tyres. Real crashes
## (Car.wall_hit, Car.car_hit) damage the zone they strike, with the sandbox's
## numbers; a totalled car's engine dies (Car.engine_dead) and it coasts to a
## halt under the sandbox's failure drag, then stays disabled until repaired.
## Damage lasts for the session; it is not saved.

## The engine died (the car was totalled).
signal failed

const LayeredSedan := preload("res://src/prototype/layered_sedan/layered_sedan.gd")

## The sandbox's numbers (sedan_sandbox.gd).
const LENGTH := 86.0
const MIN_IMPACT := 45.0
const DAMAGE_PER_SPEED := 0.0021
const MAX_BLOW := 0.7
const DEAD_DRAG_START := 0.15
const DEAD_DRAG_GROWTH := 0.55
const DEAD_DRAG_MAX := 2.5
const STOPPED := 3.0

var car: Car
## The layered sedan drawn in place of the car's sprite.
var look: Node2D
## Seconds since the engine died.
var dead_time := 0.0
## The dead car has rolled to a stop.
var disabled := false


func setup(p_car: Car, debris_parent: Node2D) -> void:
	car = p_car
	name = "Wreckage"
	look = LayeredSedan.new()
	look.name = "Layered"
	look.display_length = LENGTH
	look.debris_parent = debris_parent
	car.add_child(look)
	car.move_child(look, car.sprite.get_index())
	car.sprite.visible = false
	car.shadow.visible = false  # the layered car paints its own
	var wheels := car.get_node_or_null("Wheels") as CanvasItem
	if wheels != null:
		wheels.visible = false  # and its own tyres
	car.add_child(self)
	car.wall_hit.connect(func(normal: Vector2, impact: float) -> void: blow(look.zone_towards(-normal), impact))
	car.car_hit.connect(func(other: Car, closing: float) -> void:
		blow(look.zone_towards(other.global_position - car.global_position), closing))
	look.totalled.connect(_check_failure)


## A crash at `impact` px/s closing speed into `zone`.
func blow(zone: String, impact: float) -> void:
	if impact < MIN_IMPACT:
		return
	look.car_velocity = car.model.velocity
	look.hit(zone, minf((impact - MIN_IMPACT) * DAMAGE_PER_SPEED + 0.08, MAX_BLOW))
	_check_failure()


## Back to new; the engine runs again.
func repair() -> void:
	look.repair()
	car.engine_dead = false
	car.failure_steer = 1.0
	dead_time = 0.0
	disabled = false


func stage_name() -> String:
	return LayeredSedan.STAGE_NAMES[look.stage]


func _check_failure() -> void:
	if look.stage == LayeredSedan.TOTALLED and not car.engine_dead:
		car.engine_dead = true
		dead_time = 0.0
		disabled = false
		failed.emit()


func _physics_process(delta: float) -> void:
	if not car.engine_dead or car.model == null:
		return
	# Vehicle failure: no power (Car ignores throttle, brake and handbrake);
	# the car keeps its momentum on the driving model, drag builds as it rolls
	# and the wheel matters less as it slows.
	dead_time += delta
	var model := car.model
	var speed := model.velocity.length()
	car.failure_steer = clampf(speed / 160.0, 0.0, 1.0)
	if disabled:
		return
	model.velocity *= exp(-minf(DEAD_DRAG_START + DEAD_DRAG_GROWTH * dead_time, DEAD_DRAG_MAX) * delta)
	if speed < STOPPED and dead_time > 0.3:
		model.velocity = Vector2.ZERO
		model.yaw_rate = 0.0
		disabled = true


func _process(_delta: float) -> void:
	if car.model != null:
		look.wheel_angle = deg_to_rad(car.model.wheel_angle())
		look.car_velocity = car.model.velocity
