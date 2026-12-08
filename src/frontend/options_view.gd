class_name OptionsView
extends Control
## M020: the Options, the same from the main menu and from the pause menu - Display & Graphics,
## Audio, Controls and Gameplay. Changes wait until Apply (the sound levels are heard at once
## while choosing and go back on Cancel); Reset to Defaults sets every page's defaults (Apply
## keeps them). A new display mode, window size or monitor must be kept within 15 seconds or
## the previous one comes back by itself. Nothing here is part of a save.

signal closed
## After Apply: the host pushes the settings to what is running (the game's noir, shake, HUD).
signal applied

const TABS := [["display", "Display & Graphics"], ["audio", "Audio"], ["controls", "Controls"], ["gameplay", "Gameplay"]]
const AUDIO_ROWS := [["Master", "Master"], ["Music", "Music"], ["Voice", "Voices and dialogue"], ["Ambience", "City ambience"],
	["Effects", "Sound effects"], ["Engine", "Engines"]]
const NOIR_STEPS := [0.0, 0.25, 0.5, 0.75, 1.0]
const CONFIRM_SECONDS := 15.0
## The game preferences on these pages (the noir level apart).
const PREF_KEYS := ["work_markers", "route_guidance", "roulette_pace", "keyboard_only", "keyboard_look"]

var audio: AudioSettings
var prefs: Preferences
var display: DisplaySettings

var tab := "display"
## What the page shows and Apply will keep: "display/<key>", "audio/<bus>", "prefs/<key>".
var work := {}
var _saved := {}  # (what is in force: Cancel goes back to it)
var _content: VBoxContainer
var _tabs := {}
var _status: Label
var _apply: Button
var _cancel: Button
var _busy := false


static func open(parent: Node, p_audio: AudioSettings, p_prefs: Preferences, p_display: DisplaySettings) -> OptionsView:
	var v := OptionsView.new()
	v.audio = p_audio
	v.prefs = p_prefs
	v.display = p_display
	parent.add_child(v)
	v._build()
	return v


static func noir_level(p: Preferences) -> float:
	return float(p.get_pref("noir_intensity")) if bool(p.get_pref("noir")) else 0.0


func _current() -> Dictionary:
	var out := {}
	for k in DisplaySettings.KEYS:
		out["display/" + k] = display.values[k]
	for bus in AudioSettings.BUSES:
		out["audio/" + bus] = float(audio.volume[bus])
	out["prefs/noir_level"] = noir_level(prefs)
	for k in PREF_KEYS:
		out["prefs/" + k] = prefs.get_pref(k)
	return out


func _defaults() -> Dictionary:
	var out := {}
	for k in DisplaySettings.KEYS:
		out["display/" + k] = DisplaySettings.DEFAULTS[k]
	for bus in AudioSettings.BUSES:
		out["audio/" + bus] = float(AudioSettings.DEFAULT_VOLUME[bus])
	out["prefs/noir_level"] = float(Preferences.DEFAULTS.noir_intensity) if bool(Preferences.DEFAULTS.noir) else 0.0
	for k in PREF_KEYS:
		out["prefs/" + k] = Preferences.DEFAULTS[k]
	return out


func _build() -> void:
	name = "OptionsView"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_saved = _current()
	work = _saved.duplicate()
	add_child(MenuStyle.shade(0.5))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var p := MenuStyle.panel(Vector2(820, 0))
	center.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	p.add_child(col)
	col.add_child(MenuStyle.label("OPTIONS", 28, MenuStyle.GILT, true))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	col.add_child(tabs)
	for t in TABS:
		var b := MenuStyle.button(String(t[1]), 19, HORIZONTAL_ALIGNMENT_CENTER)
		b.toggle_mode = true
		b.pressed.connect(show_tab.bind(String(t[0])))
		tabs.add_child(b)
		_tabs[t[0]] = b
	col.add_child(MenuStyle.rule())
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(780, _content_height())
	col.add_child(scroll)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 8)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_content)
	col.add_child(MenuStyle.rule())
	_status = MenuStyle.label("", 15, MenuStyle.GILT_DIM)
	col.add_child(_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var reset := MenuStyle.small_button("Reset to Defaults")
	reset.pressed.connect(reset_defaults)
	row.add_child(reset)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	_cancel = MenuStyle.small_button("Close")
	_cancel.pressed.connect(cancel)
	row.add_child(_cancel)
	_apply = MenuStyle.small_button("Apply")
	_apply.pressed.connect(apply)
	row.add_child(_apply)
	show_tab(tab)
	_tabs[tab].grab_focus.call_deferred()


func _content_height() -> float:
	var s := get_canvas_transform().get_scale().y
	var avail := get_viewport_rect().size.y / maxf(s, 0.01)
	return clampf(avail - 250.0, 160.0, 430.0)


func show_tab(id: String) -> void:
	tab = id
	for k in _tabs:
		(_tabs[k] as Button).button_pressed = k == id
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	match id:
		"display":
			_display_page()
		"audio":
			_audio_page()
		"controls":
			_controls_page()
		"gameplay":
			_gameplay_page()
	_dirty_changed()


func _pending() -> bool:
	for k in work:
		if not _same(work[k], _saved.get(k)):
			return true
	return false


static func _same(a: Variant, b: Variant) -> bool:
	if typeof(a) in [TYPE_FLOAT, TYPE_INT] and typeof(b) in [TYPE_FLOAT, TYPE_INT]:
		return absf(float(a) - float(b)) < 0.0001
	return a == b


func _dirty_changed() -> void:
	if _apply == null:
		return
	var dirty := _pending()
	_apply.disabled = not dirty
	_cancel.text = "Cancel" if dirty else "Close"


func _put(key: String, value: Variant) -> void:
	work[key] = value
	if key.begins_with("audio/"):  # heard at once (Cancel puts the old level back)
		audio.set_volume(key.substr(6), float(value))
	_dirty_changed()


# ---------------------------------------------------------------- the pages

func _row(text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var l := MenuStyle.label(text, 18, MenuStyle.CREAM)
	l.custom_minimum_size = Vector2(300, 0)
	row.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MenuStyle.style_control(control)
	row.add_child(control)
	_content.add_child(row)


func _choice(key: String, labels: Array, values: Array) -> OptionButton:
	var o := OptionButton.new()
	for i in labels.size():
		o.add_item(String(labels[i]), i)
	var at := 0
	for i in values.size():
		if _same(values[i], work[key]):
			at = i
	o.select(at)
	o.item_selected.connect(func(i: int) -> void:
		_put(key, values[i])
		if key in ["display/mode", "prefs/keyboard_only"]:
			show_tab(tab))  # (the window size can only be chosen for a window)
	return o


func _display_page() -> void:
	var modes: Array = DisplaySettings.MODES
	_row("Display mode", _choice("display/mode", modes.map(func(m: String) -> String: return DisplaySettings.MODE_NAMES[m]), modes))
	var screens := DisplayServer.get_screen_count()
	var mon := int(work["display/monitor"])
	if mon < 0 or mon >= screens:
		mon = DisplayServer.window_get_current_screen() if DisplayServer.get_name() != "headless" else 0
	var sizes := DisplaySettings.sizes_for(mon)
	var want := Vector2i(int(work["display/width"]), int(work["display/height"]))
	if not sizes.has(want):
		sizes.append(want)
	var size_box := OptionButton.new()
	for i in sizes.size():
		var r: Vector2i = sizes[i]
		size_box.add_item("%d x %d" % [r.x, r.y], i)
		if r == want:
			size_box.select(i)
	size_box.item_selected.connect(func(i: int) -> void:
		_put("display/width", sizes[i].x)
		_put("display/height", sizes[i].y))
	var windowed := String(work["display/mode"]) == "windowed"
	size_box.disabled = not windowed
	_row("Window size" if windowed else "Window size (windowed mode only)", size_box)
	if screens > 1:
		var labels := []
		var values := []
		for i in screens:
			var r := DisplayServer.screen_get_size(i)
			labels.append("Monitor %d  (%d x %d)" % [i + 1, r.x, r.y])
			values.append(i)
		work["display/monitor"] = mon
		_row("Monitor", _choice("display/monitor", labels, values))
	_row("VSync", _choice("display/vsync", ["On", "Off"], [true, false]))
	_row("Frame rate limit", _choice("display/fps", ["30", "60", "120", "144", "Unlimited"], DisplaySettings.FPS_LIMITS))
	_row("Interface scale", _choice("display/ui_scale", ["75 %", "100 %", "125 %", "150 %"], DisplaySettings.UI_SCALES))
	var bright := HSlider.new()
	bright.min_value = 0.6
	bright.max_value = 1.4
	bright.step = 0.05
	bright.value = float(work["display/brightness"])
	bright.custom_minimum_size = Vector2(240, 24)
	bright.value_changed.connect(func(v: float) -> void: _put("display/brightness", v))
	_row("Brightness", bright)
	_row("Noir", _choice("prefs/noir_level", ["Off", "25 %", "50 %", "75 %", "100 %"], NOIR_STEPS))
	_row("Screen shake", _choice("display/shake", ["Off", "Half", "Full"], DisplaySettings.SHAKES))
	var note := MenuStyle.label("Fullscreen modes use the monitor's own resolution. A wider screen (21:9, 32:9) shows more of the city to each side - nothing is stretched.",
		14, MenuStyle.GILT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(760, 0)
	_content.add_child(note)


func _audio_page() -> void:
	for r in AUDIO_ROWS:
		var bus: String = r[0]
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = float(work["audio/" + bus])
		s.custom_minimum_size = Vector2(240, 24)
		var pct := MenuStyle.label("%d %%" % roundi(s.value * 100.0), 17, MenuStyle.GILT_DIM)
		pct.custom_minimum_size = Vector2(60, 0)
		s.value_changed.connect(func(v: float) -> void:
			pct.text = "%d %%" % roundi(v * 100.0)
			_put("audio/" + bus, v))
		var box := HBoxContainer.new()
		MenuStyle.style_control(s)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(s)
		box.add_child(pct)
		_row(String(r[1]), box)


func _controls_page() -> void:
	_row("Keyboard-only test mode", _choice("prefs/keyboard_only", ["Off", "On"], [false, true]))
	var speeds: Array = CityInput.LOOK_SPEEDS
	_row("Keyboard look sensitivity", _choice("prefs/keyboard_look", speeds.map(func(v: float) -> String: return "%d %%" % roundi(v * 100.0)),
		speeds))
	var note := MenuStyle.label("A testing aid for remote desktops that cannot hold the mouse: the arrows aim, F shoots, Q is the right button, Tab / Shift+Tab and Enter work the menus. Takes effect on Apply.",
		14, MenuStyle.GILT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(760, 0)
	_content.add_child(note)
	_content.add_child(MenuStyle.rule())
	for group in GameMenu.controls_table(bool(work["prefs/keyboard_only"])):
		_content.add_child(MenuStyle.label(String(group[0]), 16, MenuStyle.GILT, true))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 18)
		for k in group[1]:
			var key := MenuStyle.label(String(k[0]), 16, MenuStyle.CREAM, true)
			key.custom_minimum_size = Vector2(220, 0)
			grid.add_child(key)
			var a := MenuStyle.label(String(k[1]), 16, MenuStyle.CREAM)
			a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			a.custom_minimum_size = Vector2(520, 0)
			grid.add_child(a)
		_content.add_child(grid)
	_content.add_child(MenuStyle.label("The number keys answer in a talk and choose chips at the wheel; on foot they choose the gun.",
		14, MenuStyle.GILT_DIM))


func _gameplay_page() -> void:
	_row("Work marked in the street", _choice("prefs/work_markers", ["On", "Off"], [true, false]))
	_row("Route guidance", _choice("prefs/route_guidance", ["The way, dotted", "The mark only", "Off"], RouteGuide.MODES))
	var paces: Array = RouletteRules.PACE_ORDER
	_row("Betting time at the wheel", _choice("prefs/roulette_pace", paces.map(func(p: String) -> String: return p.capitalize()), paces))


# ---------------------------------------------------------------- apply, cancel, defaults

func reset_defaults() -> void:
	var d := _defaults()
	for k in d:
		_put(k, d[k])
	show_tab(tab)
	_status.text = "Defaults set - Apply to keep them."


## What needs the 15-second question when it changes.
func _risky(before: Dictionary) -> bool:
	for k in ["display/mode", "display/width", "display/height", "display/monitor"]:
		if not _same(before.get(k), work.get(k)):
			return String(work["display/mode"]) == "windowed" or k in ["display/mode", "display/monitor"]
	return false


func apply() -> void:
	if _busy or not _pending():
		return
	var before := _saved.duplicate()
	var risky := _risky(before)
	_commit(work)
	if not risky:
		_status.text = "Applied."
		return
	_busy = true
	var box := ConfirmBox.ask(self, "Keep this display setting?", "Keep it", "Go back", CONFIRM_SECONDS)
	box.answered.connect(func(yes: bool) -> void:
		_busy = false
		if yes:
			_status.text = "Applied."
		else:
			var back := work.duplicate()
			for k in DisplaySettings.KEYS:
				back["display/" + k] = before["display/" + k]
			work = back
			_commit(back)
			_status.text = "The previous display setting is back."
		show_tab(tab))


func _commit(w: Dictionary) -> void:
	for k in DisplaySettings.KEYS:
		display.values[k] = w["display/" + k]
	display.sanitize()
	display.apply(get_tree())
	display.save_settings()
	for bus in AudioSettings.BUSES:
		audio.volume[bus] = float(w["audio/" + bus])
	audio.apply()
	if audio.path != "":
		audio.save_settings()
	var level := float(w["prefs/noir_level"])
	prefs.set_pref("noir", level > 0.001)
	if level > 0.001:
		prefs.set_pref("noir_intensity", level)
	for k in PREF_KEYS:
		prefs.set_pref(k, w["prefs/" + k])
	CityInput.use_prefs(prefs)  # the keyboard-only test mode switched at once
	_saved = _current()
	work = _saved.duplicate()
	_dirty_changed()
	applied.emit()


func cancel() -> void:
	if _busy:
		return
	for bus in AudioSettings.BUSES:  # the levels heard while choosing go back
		audio.set_volume(bus, float(_saved["audio/" + bus]))
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey or event is InputEventAction:
		if (event.is_action_pressed("ui_cancel") or event.is_action_pressed(CityInput.MENU)) and not _busy:
			cancel()
		get_viewport().set_input_as_handled()
