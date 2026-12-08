class_name CityInput
extends RefCounted
## Keyboard and mouse controls. On foot: WASD walk, the mouse aims, the left
## button shoots, E interacts / gets into a car. Driving:
## W accelerate, S brake / reverse, A / D steer, Space handbrake, E get out.
## Arrow keys mirror WASD. Esc pauses, F1 shows the controls. 1-4 answer
## when you talk to someone. M006: M opens the map of the ward, C how Danny is.
## Actions are created here unless the project already defines them.
## Keyboard-only test mode (a development aid for remote desktops that cannot
## capture the mouse; a setting, off by default): the arrows turn and stretch
## the aim instead of walking, F shoots, Q is the second button (at the wheel:
## take a chip back) and nothing needs the mouse. `use_profile` switches it.

const UP := "move_up"
const DOWN := "move_down"
const LEFT := "move_left"
const RIGHT := "move_right"
const INTERACT := "interact"
const HANDBRAKE := "handbrake"
const FIRE := "fire"
const MENU := "menu"
const HELP := "help"
const QUIT := "quit"
const MAP := "map"
const STATUS := "status"
## M008: on the city map, back to Danny.
const RECENTRE := "map_recentre"
## M010: Left Shift, held with WASD on foot: run.
const SPRINT := "sprint"
## M010: Tab on foot: the other gun (the pistol or Eddie's Thompson, while it is on loan).
const SWITCH := "switch_gun"
## M012: H on foot: draw the gun in hand and keep it out, or put it away.
const HOLSTER := "holster"
const CHOICES := ["choice_1", "choice_2", "choice_3", "choice_4"]
## M020: the number row on foot: 1-9 draw the gun in that slot (again: holster), 0 holsters.
## Keyboard-only test mode: the arrows' look actions, F (the left button) and Q (the right).
const LOOK_LEFT := "look_left"
const LOOK_RIGHT := "look_right"
const LOOK_UP := "look_up"
const LOOK_DOWN := "look_down"
const SECONDARY := "secondary"
const WEAPONS := ["weapon_0", "weapon_1", "weapon_2", "weapon_3", "weapon_4", "weapon_5", "weapon_6", "weapon_7",
	"weapon_8", "weapon_9"]

const KEYS := {
	UP: [KEY_W, KEY_UP], DOWN: [KEY_S, KEY_DOWN], LEFT: [KEY_A, KEY_LEFT], RIGHT: [KEY_D, KEY_RIGHT],
	INTERACT: [KEY_E], HANDBRAKE: [KEY_SPACE], MENU: [KEY_ESCAPE], HELP: [KEY_F1], QUIT: [KEY_Q], MAP: [KEY_M], STATUS: [KEY_C], RECENTRE: [KEY_R], SWITCH: [KEY_TAB], HOLSTER: [KEY_H],
	"choice_1": [KEY_1, KEY_KP_1], "choice_2": [KEY_2, KEY_KP_2], "choice_3": [KEY_3, KEY_KP_3], "choice_4": [KEY_4, KEY_KP_4],
	"weapon_0": [KEY_0], "weapon_1": [KEY_1], "weapon_2": [KEY_2], "weapon_3": [KEY_3], "weapon_4": [KEY_4],
	"weapon_5": [KEY_5], "weapon_6": [KEY_6], "weapon_7": [KEY_7], "weapon_8": [KEY_8], "weapon_9": [KEY_9],
	LOOK_LEFT: [KEY_LEFT], LOOK_RIGHT: [KEY_RIGHT], LOOK_UP: [KEY_UP], LOOK_DOWN: [KEY_DOWN], SECONDARY: [KEY_Q],
}
## Keyboard-only test mode: the arrows that leave the walking keys and the key added to FIRE.
const ARROWS := {UP: KEY_UP, DOWN: KEY_DOWN, LEFT: KEY_LEFT, RIGHT: KEY_RIGHT}
const FIRE_KEY := KEY_F
## The keyboard look's sensitivity steps (a multiple of KeyboardAim's turning speed).
const LOOK_SPEEDS := [0.5, 0.75, 1.0, 1.5, 2.0]

## Keyboard-only test mode on (set from the settings by `use_profile`; never saved in a game).
static var keyboard_only := false
## The keyboard look's sensitivity (1.0 the default).
static var look_speed := 1.0


static func ensure_actions() -> void:
	for action in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in KEYS[action]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(action, e)
	if not InputMap.has_action(SPRINT):
		InputMap.add_action(SPRINT)
		var shift := InputEventKey.new()
		shift.physical_keycode = KEY_SHIFT
		shift.location = KEY_LOCATION_LEFT
		InputMap.action_add_event(SPRINT, shift)
	if not InputMap.has_action(FIRE):
		InputMap.add_action(FIRE)
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event(FIRE, m)
	use_profile(keyboard_only, look_speed)


## Keyboard-only test mode on or off: the arrows taken off (or put back on) the
## walking keys, F added to (or taken off) the fire button. The mouse still works.
static func use_profile(on: bool, speed: float = 1.0) -> void:
	keyboard_only = on
	look_speed = clampf(speed, 0.25, 3.0)
	for action in ARROWS:
		_bind(action, ARROWS[action], not on)
	_bind(FIRE, FIRE_KEY, on)


## The mode from the player's preferences ("keyboard_only", "keyboard_look").
static func use_prefs(prefs: Preferences) -> void:
	ensure_actions()
	use_profile(bool(prefs.get_pref("keyboard_only")), float(prefs.get_pref("keyboard_look")))


static func _bind(action: String, key: int, present: bool) -> void:
	if not InputMap.has_action(action):
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == key:
			if not present:
				InputMap.action_erase_event(action, e)
			return
	if present:
		var k := InputEventKey.new()
		k.physical_keycode = key
		InputMap.action_add_event(action, k)


## Keyboard-only test mode: the arrows' turn (-1 left .. +1 right) and stretch (+1 up: further).
static func look_axes() -> Vector2:
	if not keyboard_only:
		return Vector2.ZERO
	return Vector2(Input.get_axis(LOOK_LEFT, LOOK_RIGHT), Input.get_axis(LOOK_DOWN, LOOK_UP))


## The player's command for this physics tick from the real devices.
## aim: the world point under the mouse.
static func read(aim: Vector2) -> PlayerCommand:
	var c := PlayerCommand.new()
	c.move = Vector2(Input.get_axis(LEFT, RIGHT), Input.get_axis(UP, DOWN))
	c.aim = aim
	c.interact = Input.is_action_just_pressed(INTERACT)
	c.handbrake = Input.is_action_pressed(HANDBRAKE)
	c.sprint = Input.is_action_pressed(SPRINT)
	# M020: Tab and H no longer handle the guns (the number keys do; Tab still turns the Journal's sections)
	c.fire = Input.is_action_pressed(FIRE)
	c.fire_pressed = Input.is_action_just_pressed(FIRE)
	for i in CHOICES.size():
		if Input.is_action_just_pressed(CHOICES[i]):
			c.choice = i + 1
	for i in WEAPONS.size():
		if Input.is_action_just_pressed(WEAPONS[i]):
			c.weapon_slot = i
	return c
