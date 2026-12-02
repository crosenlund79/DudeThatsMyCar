class_name ConfirmBox
extends Control
## M020: a question that needs a deliberate answer - overwrite a slot, delete one, leave a game,
## keep a new display mode - over whatever asked it. Two buttons (the safe one has the keyboard
## first), Esc answers no; with `seconds` it counts down and answers no by itself (the display
## change that cannot be confirmed is undone). Every click and key stops here.

signal answered(yes: bool)

var _text: Label
var _yes: Button
var _no: Button
var _left := 0.0
var _message := ""


static func ask(parent: Node, message: String, yes_text: String, no_text: String, seconds := 0.0) -> ConfirmBox:
	var box := ConfirmBox.new()
	parent.add_child(box)
	box._build(message, yes_text, no_text, seconds)
	return box


func _build(message: String, yes_text: String, no_text: String, seconds: float) -> void:
	name = "ConfirmBox"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(MenuStyle.shade(0.55))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var p := MenuStyle.panel(Vector2(520, 0))
	center.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	p.add_child(col)
	_message = message
	_text = MenuStyle.label(message, 19, MenuStyle.CREAM)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(480, 0)
	col.add_child(_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	_no = MenuStyle.small_button(no_text)
	_yes = MenuStyle.small_button(yes_text)
	row.add_child(_no)
	row.add_child(_yes)
	_no.pressed.connect(_answer.bind(false))
	_yes.pressed.connect(_answer.bind(true))
	_left = seconds
	_update_text()
	_no.grab_focus.call_deferred()


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_update_text()
	if _left <= 0.0:
		_answer(false)


func _update_text() -> void:
	_text.text = _message + ("\n\nGoing back in %d s." % ceili(_left) if _left > 0.0 else "")


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey or event is InputEventAction:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed(CityInput.MENU):
			_answer(false)
		get_viewport().set_input_as_handled()


func _answer(yes: bool) -> void:
	if is_queued_for_deletion():
		return
	_left = 0.0
	answered.emit(yes)
	queue_free()
