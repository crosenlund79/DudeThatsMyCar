class_name DisplaySettings
extends RefCounted
## M020: the machine's display preferences - window mode, window size, monitor, VSync, frame
## cap, interface scale, brightness and screen shake - kept in the settings file (section
## "display", beside the sound levels and the game preferences), never in a save. `apply()`
## pushes them to the window; anything unreadable or out of range falls back to the default.
## The game logic runs on the fixed 60 Hz physics tick, so the frame cap changes no behaviour.

const SECTION := "display"
const MODES := ["windowed", "borderless", "fullscreen"]
const MODE_NAMES := {"windowed": "Windowed", "borderless": "Borderless fullscreen", "fullscreen": "Fullscreen"}
const FPS_LIMITS := [30, 60, 120, 144, 0]  # 0: unlimited
const UI_SCALES := [0.75, 1.0, 1.25, 1.5]
const SHAKES := [0.0, 0.5, 1.0]
## Sizes offered for the window (those that fit the monitor), besides the monitor's own.
const SIZES := [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1366, 768), Vector2i(1440, 900), Vector2i(1600, 900),
	Vector2i(1680, 1050), Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1080), Vector2i(2560, 1440),
	Vector2i(3440, 1440), Vector2i(3840, 1080), Vector2i(3840, 2160), Vector2i(5120, 1440)]  # (M020R: 32:9 too)
const DEFAULTS := {"mode": "borderless", "width": 1280, "height": 720, "monitor": -1, "vsync": true, "fps": 0,
	"ui_scale": 1.0, "brightness": 1.0, "shake": 1.0}
const KEYS := ["mode", "width", "height", "monitor", "vsync", "fps", "ui_scale", "brightness", "shake"]

var path := ""
var values := {}


func _init(p_path := "") -> void:
	path = p_path
	values = DEFAULTS.duplicate()


func load_settings() -> void:
	values = DEFAULTS.duplicate()
	if path == "":
		return
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for key in KEYS:
		values[key] = cfg.get_value(SECTION, key, DEFAULTS[key])
	sanitize()


## Anything of the wrong kind or out of range back to its default.
func sanitize() -> void:
	for key in KEYS:
		var d: Variant = DEFAULTS[key]
		var v: Variant = values.get(key, d)
		if typeof(d) == TYPE_FLOAT and typeof(v) == TYPE_INT:
			v = float(v)
		if typeof(d) == TYPE_INT and typeof(v) == TYPE_FLOAT:
			v = int(v)
		if typeof(v) != typeof(d):
			v = d
		values[key] = v
	if not String(values.mode) in MODES:
		values.mode = DEFAULTS.mode
	if not int(values.fps) in FPS_LIMITS:
		values.fps = DEFAULTS.fps
	if not _has_close(UI_SCALES, float(values.ui_scale)):
		values.ui_scale = DEFAULTS.ui_scale
	values.brightness = clampf(float(values.brightness), 0.6, 1.4)
	values.shake = clampf(float(values.shake), 0.0, 1.0)
	values.width = clampi(int(values.width), 640, 7680)
	values.height = clampi(int(values.height), 360, 4320)
	if int(values.monitor) >= DisplayServer.get_screen_count():
		values.monitor = -1


static func _has_close(list: Array, v: float) -> bool:
	for x in list:
		if absf(float(x) - v) < 0.01:
			return true
	return false


func save_settings() -> Error:
	if path == "":
		return OK
	var cfg := ConfigFile.new()
	cfg.load(path)  # keep the other sections
	for key in KEYS:
		cfg.set_value(SECTION, key, values[key])
	return cfg.save(path)


func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


func size() -> Vector2i:
	return Vector2i(int(values.width), int(values.height))


## The monitor the window should be on (the one it is on when none was chosen).
func monitor() -> int:
	var m := int(values.monitor)
	return m if m >= 0 and m < DisplayServer.get_screen_count() else DisplayServer.window_get_current_screen()


## The window sizes that fit monitor `m` (and its own size), smallest first.
static func sizes_for(m: int) -> Array[Vector2i]:
	var screen := DisplayServer.screen_get_size(m)
	var out: Array[Vector2i] = []
	for s in SIZES:
		if s.x <= screen.x and s.y <= screen.y:
			out.append(s)
	if screen.x > 0 and not out.has(screen):
		out.append(screen)
	if out.is_empty():
		out.append(Vector2i(1280, 720))
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x * a.y < b.x * b.y)
	return out


## Everything pushed to the window and the engine. Headless (tests): only what does not need one.
func apply(tree: SceneTree = null) -> void:
	Engine.max_fps = int(values.fps)
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(values.vsync) else DisplayServer.VSYNC_DISABLED)
	var m := monitor()
	var mode := String(values.mode)
	if mode == "windowed":
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, false)
		var usable := DisplayServer.screen_get_usable_rect(m)
		var want := size()
		want = Vector2i(mini(want.x, usable.size.x), mini(want.y, usable.size.y))
		DisplayServer.window_set_current_screen(m)
		DisplayServer.window_set_size(want)
		# centred on that monitor: never left off screen
		DisplayServer.window_set_position(usable.position + (usable.size - want) / 2)
	else:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)  # (to move it to another monitor)
		DisplayServer.window_set_current_screen(m)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if mode == "fullscreen"
			else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if tree != null:
		tree.root.min_size = Vector2i(960, 540)


## The window's size and monitor as they are now (a resized window is remembered).
func remember_window() -> void:
	if DisplayServer.get_name() == "headless" or String(values.mode) != "windowed":
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var s := DisplayServer.window_get_size()
	if s.x >= 640 and s.y >= 360:
		values.width = s.x
		values.height = s.y
