class_name Walker
extends CharacterBody2D
## A person on foot (the player, the police officer): WalkerModel movement,
## collides with the world and with cars, faces the aim point, plays the walk
## cycle from a character sheet (frame 0 idle, frames 1-4 walking). Armed
## people switch to their armed sheet and show the pistol while it is drawn.

const RADIUS := 9.0
## World px walked per animation frame (frames 1-4: a step every two frames).
## M006: was 9 px, which at the walking pace of 108 px/s gave about six steps
## a second - feet running while he walks. 24 px gives about 2.25 steps a
## second at that pace, a walking cadence, and stays proportional to speed
## (the officer's run steps faster).
const STRIDE := 24.0

## A bullet struck this person (position, direction of travel).
signal shot_at(at: Vector2, direction: Vector2)
## M006: the round left a wound (region, BodyCondition.Level) - and a fatal one.
signal hurt(region: String, level: int)
signal struck_down
## M015: a car knocked them down (and how hard it was going, px/s).
signal run_down(impact: float)

var model := WalkerModel.new()
## Command for this tick (set by the player controller or tests).
var move := Vector2.ZERO
var aim_point := Vector2.ZERO
var active := true
## False when something else poses the sprite (the Bird performing).
var animate := true
var sprite: Sprite2D
## The sprite's scale for its display size.
var base_scale := Vector2.ONE
## The handgun (null: unarmed), its rules and how it looks.
var gun: Gun = null
var pistol: Sprite2D
var _sheet: Texture2D
var _armed_sheet: Texture2D
var _walked := 0.0
## M006: where this person is hurt, who shot them last, and whether a fatal
## wound lays them down (false for Danny: the game decides what happens to him).
var condition := BodyCondition.new()
var last_shooter: Node = null
var falls := true
var down := false
var rng := RandomNumberGenerator.new()
var _stain: Sprite2D
var _layer := 0
## M015: what hurt them last ("gun" or "car"), and how long they still lie in
## the road after a car knocked them off their feet (s).
var last_cause := "gun"
var knocked := 0.0
## Character art: the painted look this person was made with, who they are (a named person's id,
## or ""), the baked appearance drawn in its place (Appearances) and its look (null: the painted
## sprite, as for the Bird). See PilotLook.
var look := ""
var person := ""
var appearance := ""
var pilot: PilotLook = null
var resolver: AssetResolver
## Sitting (on a bench, at a table): the baked figure's seated pose. Set by whoever seats them.
var seated := false


## options: "glow" (bool, a faint light round the person, default true),
## "armed_sheet" (logical name of the sheet drawn while the gun is out),
## "gun" (GunRules).
static func create(resolver: AssetResolver, logical: String = "characters/gangster", options: Dictionary = {}) -> Walker:
	var w := Walker.new()
	w.name = "Walker"
	w.look = logical
	w.resolver = resolver
	w.collision_layer = Layers.PEOPLE
	w.collision_mask = Layers.WORLD | Layers.CARS
	w.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	w.z_index = Layers.Z_ACTOR + 1
	w.add_to_group(&"m019_noir_keep")  # M019: people keep some of their colour in the dark
	w.set_meta(&"noir_size", Vector2(30, 30))
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	w.add_child(shape)
	var shadow := Sprite2D.new()
	shadow.texture = SoftShadow.texture()
	# M010: a little longer than wide, cast the way every shadow falls (Shadows.DIR)
	shadow.scale = Vector2(42, 28) / Vector2(shadow.texture.get_size())
	shadow.rotation = Shadows.DIR.angle()
	shadow.position = Shadows.DIR * 6.0
	shadow.modulate = Color(1, 1, 1, 0.85)
	w.add_child(shadow)
	w.sprite = Sprite2D.new()
	w.sprite.name = "Sprite"
	var tex := resolver.get_texture(logical)
	var frames: int = AssetCatalog.SPECS[logical].frames
	w.sprite.texture = tex
	w.sprite.hframes = frames
	w.sprite.scale = AssetCatalog.scale_for(tex, AssetCatalog.display_size(logical) * Vector2(frames, 1))
	w.base_scale = w.sprite.scale
	w.add_child(w.sprite)
	w._sheet = tex
	if options.has("armed_sheet"):
		w._armed_sheet = resolver.get_texture(options.armed_sheet)
	if options.has("gun"):
		w.gun = Gun.new(options.gun)
		w.pistol = Sprite2D.new()
		w.pistol.name = "Pistol"
		w.pistol.texture = resolver.get_texture("weapons/pistol")
		w.pistol.scale = AssetCatalog.scale_for(w.pistol.texture, AssetCatalog.display_size("weapons/pistol"))
		w.pistol.visible = false
		w.add_child(w.pistol)
	if options.get("glow", true):
		# a faint glow round the player so he reads in the dark
		var glow := PointLight2D.new()
		glow.texture = LightTextures.radial()
		glow.texture_scale = 180.0 / 256.0
		glow.color = Color(0.95, 0.88, 0.75)
		glow.energy = 0.55
		glow.range_item_cull_mask = Layers.LIGHT_STREET
		w.add_child(glow)
		DayLight.register_light(glow, glow.energy)  # M018: not by day
	return w


func _ready() -> void:
	PilotLook.on_ready(self)  # the 3D-baked look, once its person and seed are known


## Back in the painted sprite (the developer tools' comparison).
func restyle() -> void:
	if down:
		sprite.rotation = model.facing + PI * 0.5
		sprite.scale = base_scale * Vector2(1.4, 0.78)
		return
	sprite.rotation = model.facing
	_pose()


## Where the bullet leaves the gun, in the world.
func muzzle_position() -> Vector2:
	return global_position + gun.rules.muzzle_offset.rotated(model.facing)


func hit_by_bullet(at: Vector2, direction: Vector2, shooter: Node = null) -> void:
	if not down:
		last_shooter = shooter  # M008: known to whoever hears about the shot below
		last_cause = "gun"
	shot_at.emit(at, direction)
	if down:
		return
	var right := Vector2.from_angle(model.facing + PI * 0.5)
	var region := BodyCondition.region_for((at - global_position).dot(right), rng.randf())
	condition.shoot(region, rng.randf())
	_flash()
	_blot()  # M019: the wound shows on the clothes
	hurt.emit(region, condition.level(region))
	if condition.is_fatal():
		down = true
		struck_down.emit()
		if falls:
			lie_down()


## M015: a car going `car_velocity` struck them at `impact` px/s (closing
## speed) from `car_at`; `driver` is whoever was at the wheel (as a shooter is
## for a round). Hurt by how hard (BodyCondition.car_injuries), thrown clear
## of its path - aside and a little along it, stopped by any wall - and off
## their feet: for a moment after a clip, longer after a hard knock, for good
## after a fatal one.
func hit_by_car(car_velocity: Vector2, impact: float, car_at: Vector2, driver: Node = null) -> void:
	if down:
		return
	last_shooter = driver
	last_cause = "car"
	var across := car_velocity.orthogonal().normalized()
	var side := 1.0 if across.dot(global_position - car_at) >= 0.0 else -1.0
	var right := Vector2.from_angle(model.facing + PI * 0.5).dot(car_at - global_position) > 0.0
	var worst := ""
	for region in BodyCondition.car_injuries(impact, right).keys():
		condition.hurt(region, BodyCondition.car_injuries(impact, right)[region])
		if worst == "" or condition.level(region) > condition.level(worst):
			worst = region
	model.velocity = Vector2.ZERO
	move = Vector2.ZERO
	move_and_collide(across * side * (22.0 + impact * 0.08) + car_velocity.normalized() * minf(impact * 0.14, 46.0))
	model.facing = (-car_velocity).angle()  # thrown, facing where it came from
	_flash()
	if Blood.instance != null and impact >= 150.0:
		Blood.instance.run_down(global_position, car_velocity)  # M019
	hurt.emit(worst, condition.level(worst))
	run_down.emit(impact)
	if condition.is_fatal():
		down = true
		struck_down.emit()
		if falls:
			lie_down()
		return
	knocked = 1.3 if impact < 150.0 else 3.2
	_sprawl()
	if pilot != null:
		pilot.lying(self)


## M015: lying in the road after a knock (they get up again).
func _sprawl() -> void:
	sprite.frame = 0
	sprite.rotation = model.facing + PI * 0.5
	sprite.scale = base_scale * Vector2(1.4, 0.78)
	sprite.position = Vector2.from_angle(model.facing) * -5.0
	if pistol != null:
		pistol.visible = false


func _get_up() -> void:
	knocked = 0.0
	sprite.scale = base_scale
	sprite.position = Vector2.ZERO
	sprite.rotation = model.facing
	if pilot != null:
		pilot.standing(self)


## A brief red flush where the round went in (no gore).
func _flash() -> void:
	if sprite == null:
		return
	sprite.modulate = Color(1.7, 0.55, 0.5)
	var t := create_tween()
	t.tween_property(sprite, "modulate", Color(0.6, 0.56, 0.54) if down else Color.WHITE, 0.3)


## Struck down: they fall where they stood and lie still - turned on their
## side, darker, a dark patch on the ground beneath (no gore) - no longer in
## the way of bullets, people or cars.
func lie_down() -> void:
	down = true
	active = false
	velocity = Vector2.ZERO
	move = Vector2.ZERO
	if _layer == 0:
		_layer = collision_layer
	collision_layer = 0
	sprite.frame = 0
	sprite.rotation = model.facing + PI * 0.5
	sprite.scale = base_scale * Vector2(1.4, 0.78)
	sprite.position = Vector2.from_angle(model.facing) * -5.0
	sprite.modulate = Color(0.6, 0.56, 0.54)
	if pistol != null:
		pistol.visible = false
	if pilot != null:
		pilot.lying(self)
	if Blood.instance != null:
		# M019: a pool of blood spreading on the ground (it stays when the body is carried off)
		if _pool == null or not is_instance_valid(_pool):
			_pool = Blood.instance.pool(global_position, model.facing)
		return
	if _stain == null:
		_stain = Sprite2D.new()
		_stain.name = "Stain"
		_stain.texture = SoftShadow.texture()
		_stain.modulate = Color(0.16, 0.02, 0.02, 1.0)
		_stain.z_as_relative = false
		_stain.z_index = Layers.Z_REFLECTION + 1  # above the lamps' light pools, under people
		add_child(_stain)
		move_child(_stain, 0)
	_stain.scale = Vector2(74, 50) / Vector2(_stain.texture.get_size())
	_stain.rotation = model.facing + PI * 0.5
	_stain.position = Vector2.from_angle(model.facing) * 9.0 + Vector2(2, 3)
	_stain.visible = true


## M019: the pool under him, and the blot on his clothes.
var _pool: Sprite2D
var _blot_sprite: Sprite2D


func _blot() -> void:
	if Blood.instance == null:
		return
	if _blot_sprite == null:
		_blot_sprite = Sprite2D.new()
		_blot_sprite.name = "Blot"
		_blot_sprite.texture = Blood.instance._splat()
		_blot_sprite.add_to_group(NoirView.NOIR_BLOOD)
		sprite.add_child(_blot_sprite)
		_blot_sprite.position = Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-3.0, 3.0)) / sprite.scale
		_blot_sprite.scale = Vector2(9, 7) / Vector2(_blot_sprite.texture.get_size()) / sprite.scale
	_blot_sprite.visible = true
	_blot_sprite.modulate.a = 0.9


## Up again, unhurt (a new night).
func revive() -> void:
	condition.heal_all()
	knocked = 0.0
	down = false
	active = true
	if _layer != 0:
		collision_layer = _layer
	sprite.scale = base_scale
	sprite.position = Vector2.ZERO
	sprite.modulate = Color.WHITE
	sprite.rotation = model.facing
	if _stain != null:
		_stain.visible = false
	_pool = null
	if _blot_sprite != null:
		_blot_sprite.visible = false
	last_shooter = null
	if pilot != null:
		pilot.standing(self)


## M010: takes another gun in hand (the one he had goes back under the coat):
## its sprite, its muzzle, its rounds.
func equip(p_gun: Gun, look: Texture2D) -> void:
	if gun != null and gun != p_gun:
		gun.holster()
	gun = p_gun
	if pistol != null:
		pistol.texture = look
		pistol.scale = AssetCatalog.scale_for(look, AssetCatalog.display_size(p_gun.rules.look))


## Shows the drawn pistol (or puts it away) to match the gun.
func _pose() -> void:
	var drawn := gun != null and gun.is_drawn()
	if pilot != null:
		if pistol != null:
			pistol.visible = false  # in the baked figure's hand
		return
	if _armed_sheet != null:
		sprite.texture = _armed_sheet if drawn else _sheet
	if pistol != null:
		pistol.visible = drawn
		var size := AssetCatalog.display_size(gun.rules.look)
		pistol.position = (gun.rules.hand_offset + Vector2(size.x * 0.4, 0)).rotated(model.facing)
		pistol.rotation = model.facing


func place(p: Vector2, facing: float) -> void:
	global_position = p
	model.velocity = Vector2.ZERO
	model.facing = facing
	sprite.rotation = facing
	move = Vector2.ZERO
	_walked = 0.0
	sprite.frame = 0
	if sprite.texture != null:
		_pose()
	if pilot != null and not down:
		pilot.pose(self, -1.0)


func _physics_process(delta: float) -> void:
	if not active:
		return
	if knocked > 0.0:
		knocked -= delta
		velocity = Vector2.ZERO
		model.velocity = Vector2.ZERO
		if knocked <= 0.0:
			_get_up()
		return
	model.aim_at(global_position, aim_point)
	velocity = model.update(delta, move * condition.speed_factor())
	var before := global_position
	move_and_slide()
	model.velocity = velocity
	if not animate:
		return
	var moved := global_position.distance_to(before)
	if pilot != null:
		_pose()
		if model.speed() > 8.0:
			_walked += moved
		else:
			_walked = 0.0
		pilot.pose(self, _walked if model.speed() > 8.0 else -1.0)
		return
	sprite.rotation = model.facing
	_pose()
	if model.speed() > 8.0:
		_walked += moved
		# M010: running, the stride is longer (the steps still keep pace with the ground covered)
		var stride := STRIDE * (1.45 if model.running else 1.0)
		sprite.frame = 1 + int(_walked / stride) % (sprite.hframes - 1)
	else:
		_walked = 0.0
		sprite.frame = 0
