class_name SaveSlotView
extends Control
## M020: the five save slots, for New Game (choose a slot to start in), Load Game (a slot's save
## or its autosave) and Save Game (from the pause menu) - each slot with its night, weekday,
## hour, where Danny was and when it was written. Overwriting and deleting ask first. The host
## does the starting, loading and saving when `picked` comes; it may answer with `say`.

## A slot chosen: `path` is the file to load ("" for New Game and Save Game).
signal picked(slot: int, path: String)
signal closed

var slots: SaveSlots
var mode := "load"  # "new", "load" or "save"
## Save Game: this playthrough and the slot it lives in (no question when saving over itself).
var playthrough := ""
var current_slot := 0

var _list: VBoxContainer
var _status: Label
var _scroll: ScrollContainer
var _busy := false

const TITLES := {"new": "New Game - choose a slot", "load": "Load Game", "save": "Save Game"}


static func open(parent: Node, p_slots: SaveSlots, p_mode: String, p_playthrough := "", p_slot := 0) -> SaveSlotView:
	var v := SaveSlotView.new()
	v.slots = p_slots
	v.mode = p_mode
	v.playthrough = p_playthrough
	v.current_slot = p_slot
	parent.add_child(v)
	v._build()
	return v


func _build() -> void:
	name = "SaveSlotView"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(MenuStyle.shade(0.5))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var p := MenuStyle.panel(Vector2(780, 0))
	center.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	p.add_child(col)
	col.add_child(MenuStyle.label(String(TITLES.get(mode, "Saves")).to_upper(), 28, MenuStyle.GILT, true))
	col.add_child(MenuStyle.rule())
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_status = MenuStyle.label("", 16, MenuStyle.GILT_DIM)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(740, 0)
	col.add_child(_status)
	col.add_child(MenuStyle.rule())
	var back := MenuStyle.small_button("Back")
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.pressed.connect(_close)
	col.add_child(back)
	refresh()
	MenuStyle.focus_first.call_deferred(_list)


func _fit() -> void:
	var s := get_canvas_transform().get_scale().y
	var avail := get_viewport_rect().size.y / maxf(s, 0.01)
	_scroll.custom_minimum_size = Vector2(740, clampf(_list.get_combined_minimum_size().y, 60.0, maxf(160.0, avail - 230.0)))


func say(text: String) -> void:
	_status.text = text


## The rows again from the files.
func refresh() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for s in range(1, SaveSlots.COUNT + 1):
		var info := slots.info(s)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_list.add_child(row)
		var m: Dictionary = info.manual
		var a: Dictionary = info.auto
		var main_text := "Slot %d   -   " % s
		if not info.occupied:
			main_text += "empty"
		elif not m.is_empty():
			main_text += describe(m)
		else:
			main_text += "autosave: " + describe(a)
		var b := MenuStyle.button(main_text, 19)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		row.add_child(b)
		match mode:
			"new", "save":
				b.pressed.connect(_choose.bind(s, ""))
			"load":
				var path := slots.manual_path(s) if not m.is_empty() else slots.auto_path(s)
				var meta := m if not m.is_empty() else a
				b.disabled = not info.occupied or meta.get("broken", false)
				b.pressed.connect(_choose.bind(s, path))
		if info.occupied:
			var del := MenuStyle.small_button("Delete")
			del.pressed.connect(_delete.bind(s))
			row.add_child(del)
		if mode == "load" and not m.is_empty() and not a.is_empty():
			var auto_b := MenuStyle.button("          autosave   -   " + describe(a), 16)
			auto_b.disabled = a.get("broken", false)
			auto_b.clip_text = true
			auto_b.pressed.connect(_choose.bind(s, slots.auto_path(s)))
			_list.add_child(auto_b)
	_fit.call_deferred()


## "Night 3, Tuesday, 11:40 PM - Canal Market   (saved 2 Dec, 21:14)"
static func describe(meta: Dictionary) -> String:
	if meta.is_empty():
		return "empty"
	if meta.get("broken", false):
		return "a save that cannot be read"
	var t := ""
	if String(meta.get("name", "")) != "":
		t += String(meta.name) + ": "
	t += "Night %d" % int(meta.get("night", 1))
	if String(meta.get("weekday", "")) != "":
		t += ", " + String(meta.weekday).capitalize()
	if float(meta.get("minute", -1.0)) >= 0.0:
		t += ", " + NightClock.text_of(float(meta.minute))
	if String(meta.get("place", "")) != "":
		t += "  -  " + String(meta.place)
	var at := float(meta.get("saved_at", 0.0))
	if at > 0.0:
		var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
		var d := Time.get_datetime_dict_from_unix_time(int(at) + bias)
		const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
		t += "     (saved %d %s %d, %02d:%02d)" % [d.day, MONTHS[clampi(int(d.month) - 1, 0, 11)], d.year, d.hour, d.minute]
	return t


func _choose(s: int, path: String) -> void:
	if _busy:
		return
	var occupied := slots.occupied(s)
	var question := ""
	match mode:
		"new":
			if occupied:
				question = "Slot %d already holds a game. Start a new game there? The game in it will be lost." % s
		"save":
			var m := slots.meta_of(slots.manual_path(s))
			var same := s == current_slot and (m.is_empty() or String(m.get("playthrough", "")) == playthrough)
			if occupied and not same:
				question = "Slot %d already holds a game. Save over it? The game in it will be lost." % s
	if question == "":
		picked.emit(s, path)
		return
	_busy = true
	var box := ConfirmBox.ask(self, question, "Overwrite", "Cancel")
	box.answered.connect(func(yes: bool) -> void:
		_busy = false
		if yes:
			picked.emit(s, path)
		else:
			MenuStyle.focus_first(_list))


func _delete(s: int) -> void:
	if _busy:
		return
	_busy = true
	var box := ConfirmBox.ask(self, "Delete the game in Slot %d, with its autosave? This cannot be undone." % s, "Delete", "Keep it")
	box.answered.connect(func(yes: bool) -> void:
		_busy = false
		if yes:
			slots.delete(s)
			say("Slot %d is empty now." % s)
			refresh()
		MenuStyle.focus_first.call_deferred(_list))


func _close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey or event is InputEventAction:
		if (event.is_action_pressed("ui_cancel") or event.is_action_pressed(CityInput.MENU)) and not _busy:
			_close()
		get_viewport().set_input_as_handled()
