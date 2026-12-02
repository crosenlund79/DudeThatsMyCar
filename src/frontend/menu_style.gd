class_name MenuStyle
extends RefCounted
## M020: one look for every menu outside the street - the main menu, the save slots, the
## options and every confirmation, in the front end and over the game: gilt Caladea lettering
## on dark lacquer with a thin brass rule, as the game menu's leather case and the club's signs.
## Static helpers only; the controls they make take the mouse and the keyboard (focus) alike.

const GILT := Color("d8a860")
const GILT_DIM := Color("d8a860", 0.6)
const CREAM := Color("f1e4c6")
const INK := Color("120d0a", 0.9)
const RED := Color("b0432a")
const SERIF := "res://assets/fonts/Caladea-Regular.ttf"
const SERIF_BOLD := "res://assets/fonts/Caladea-Bold.ttf"

static var _fonts := {}


static func font(bold := false) -> Font:
	var path := SERIF_BOLD if bold else SERIF
	if not _fonts.has(path):
		_fonts[path] = load(path)
	return _fonts[path]


static func label(text: String, px: int = 18, color: Color = CREAM, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(bold))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _box(bg: Color, border: Color, width: int, pad := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = pad + 4
	sb.content_margin_right = pad + 4
	sb.content_margin_top = pad * 0.5
	sb.content_margin_bottom = pad * 0.5
	return sb


## A menu entry: gilt lettering, a brass line round it when it has the keyboard or the mouse.
static func button(text: String, px: int = 24, align := HORIZONTAL_ALIGNMENT_LEFT) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = align
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", font(true))
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_color_override("font_color", GILT_DIM)
	b.add_theme_color_override("font_hover_color", CREAM)
	b.add_theme_color_override("font_focus_color", CREAM)
	b.add_theme_color_override("font_pressed_color", GILT)
	b.add_theme_color_override("font_hover_pressed_color", CREAM)
	b.add_theme_color_override("font_disabled_color", Color(GILT, 0.25))
	b.add_theme_stylebox_override("normal", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
	b.add_theme_stylebox_override("hover", _box(Color(0.85, 0.66, 0.38, 0.08), Color(GILT, 0.35), 1))
	b.add_theme_stylebox_override("focus", _box(Color(0.85, 0.66, 0.38, 0.1), Color(GILT, 0.7), 1))
	b.add_theme_stylebox_override("pressed", _box(Color(0.85, 0.66, 0.38, 0.16), GILT, 1))
	b.add_theme_stylebox_override("disabled", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


## A small button for a row (Delete, Apply...).
static func small_button(text: String) -> Button:
	return button(text, 17, HORIZONTAL_ALIGNMENT_CENTER)


## A dark lacquered panel with a brass rule.
static func panel(min_size := Vector2.ZERO) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _box(Color(0.045, 0.035, 0.03, 0.94), Color(GILT, 0.55), 1, 22)
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 18
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = min_size
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


## A thin brass rule across a panel.
static func rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(GILT, 0.4)
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A full-screen shade under a panel: takes every click so nothing reaches the game beneath.
static func shade(alpha := 0.6) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.01, 0.008, 0.006, alpha)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r


## Styles an OptionButton / slider / check like the rest.
static func style_control(c: Control) -> void:
	c.add_theme_font_override("font", font(false))
	c.add_theme_font_size_override("font_size", 17)
	c.add_theme_color_override("font_color", CREAM)
	c.add_theme_color_override("font_hover_color", CREAM)
	c.add_theme_color_override("font_focus_color", CREAM)
	if c is Button:
		c.add_theme_stylebox_override("normal", _box(Color(1, 1, 1, 0.04), Color(GILT, 0.3), 1, 6))
		c.add_theme_stylebox_override("hover", _box(Color(1, 1, 1, 0.08), Color(GILT, 0.55), 1, 6))
		c.add_theme_stylebox_override("focus", _box(Color(1, 1, 1, 0.08), GILT, 1, 6))
		c.add_theme_stylebox_override("pressed", _box(Color(1, 1, 1, 0.1), GILT, 1, 6))
		c.add_theme_stylebox_override("disabled", _box(Color(1, 1, 1, 0.02), Color(GILT, 0.15), 1, 6))
		c.add_theme_color_override("font_disabled_color", Color(CREAM, 0.35))
	if c is HSlider:
		var track := StyleBoxFlat.new()
		track.bg_color = Color(GILT, 0.25)
		track.content_margin_top = 2
		track.content_margin_bottom = 2
		c.add_theme_stylebox_override("slider", track)
		var fill := track.duplicate()
		fill.bg_color = Color(GILT, 0.8)
		c.add_theme_stylebox_override("grabber_area", fill)
		c.add_theme_stylebox_override("grabber_area_highlight", fill)
	if c is OptionButton:
		var pm := (c as OptionButton).get_popup()
		pm.add_theme_font_override("font", font(false))
		pm.add_theme_font_size_override("font_size", 17)
		pm.add_theme_stylebox_override("panel", _box(Color(0.05, 0.04, 0.035, 0.98), Color(GILT, 0.5), 1, 6))
		pm.add_theme_color_override("font_color", CREAM)
		pm.add_theme_color_override("font_hover_color", GILT)


## The first enabled button under `node` takes the keyboard.
static func focus_first(node: Node) -> void:
	for c in node.find_children("*", "BaseButton", true, false):
		var b := c as BaseButton
		if b.is_visible_in_tree() and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus()
			return
