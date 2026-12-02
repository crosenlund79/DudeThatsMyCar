class_name AudioDebugView
extends CanvasLayer
## Soundscape Preparation: the developer tools' sound readout on the screen -
## the layers, what each is playing and how loud, the levels and the zones
## (AudioDebug writes the text). A plain panel at the left edge, over the
## street, under the menu; for testing, not part of the game.

const WIDTH := 540.0

var label: Label
var _panel: PanelContainer


func _ready() -> void:
	name = "AudioDebugView"
	layer = 40
	_panel = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.04, 0.03, 0.78)
	box.border_color = Color("d8a860", 0.6)
	box.set_border_width_all(1)
	box.set_content_margin_all(8)
	_panel.add_theme_stylebox_override("panel", box)
	_panel.position = Vector2(10, 92)
	_panel.custom_minimum_size = Vector2(WIDTH, 0)
	add_child(_panel)
	label = Label.new()
	var mono := SystemFont.new()  # (the columns line up)
	mono.font_names = PackedStringArray(["DejaVu Sans Mono", "Consolas", "Menlo", "Liberation Mono", "Courier New", "monospace"])
	label.add_theme_font_override("font", mono)
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color("f1e4c6"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(WIDTH - 16.0, 0)
	_panel.add_child(label)


func show_text(text: String) -> void:
	if label != null:
		label.text = text
		_panel.size = Vector2(WIDTH, 0)  # (shrinks to the text again)
