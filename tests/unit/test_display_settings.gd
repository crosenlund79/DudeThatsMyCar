extends GutTest
## M020: the display settings are kept in the settings file (apart from saves); anything
## unreadable or out of range comes back as the default.

const PATH := "user://m020_display_test.cfg"


func after_each() -> void:
	DirAccess.remove_absolute(PATH)


func test_kept_and_read_back_beside_the_sound_levels() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "Music", 0.3)  # another section: left alone
	cfg.save(PATH)
	var d := DisplaySettings.new(PATH)
	d.values.mode = "windowed"
	d.values.width = 1600
	d.values.height = 900
	d.values.fps = 60
	d.values.ui_scale = 1.25
	d.values.brightness = 1.2
	d.values.shake = 0.5
	d.values.vsync = false
	assert_eq(d.save_settings(), OK)
	var e := DisplaySettings.new(PATH)
	e.load_settings()
	for k in ["mode", "width", "height", "fps", "ui_scale", "brightness", "shake", "vsync"]:
		assert_eq(e.values[k], d.values[k], k)
	cfg.load(PATH)
	assert_eq(cfg.get_value("audio", "Music"), 0.3, "the sound levels kept")


func test_nonsense_falls_back_to_the_defaults() -> void:
	var cfg := ConfigFile.new()
	for kv in [["mode", "sideways"], ["fps", 77], ["ui_scale", 3.0], ["brightness", 9.0], ["shake", "lots"],
			["width", 12], ["vsync", "maybe"], ["monitor", 99]]:
		cfg.set_value(DisplaySettings.SECTION, kv[0], kv[1])
	cfg.save(PATH)
	var d := DisplaySettings.new(PATH)
	d.load_settings()
	assert_eq(d.values.mode, DisplaySettings.DEFAULTS.mode)
	assert_eq(d.values.fps, DisplaySettings.DEFAULTS.fps)
	assert_eq(d.values.ui_scale, DisplaySettings.DEFAULTS.ui_scale)
	assert_lte(d.values.brightness, 1.4, "clamped")
	assert_eq(d.values.shake, DisplaySettings.DEFAULTS.shake)
	assert_gte(d.values.width, 640)
	assert_eq(d.values.vsync, DisplaySettings.DEFAULTS.vsync)
	assert_eq(d.values.monitor, -1, "a monitor that is not there: the current one")
	# no file at all: the defaults
	var none := DisplaySettings.new("user://no_such_settings.cfg")
	none.load_settings()
	assert_eq(none.values, DisplaySettings.DEFAULTS)
