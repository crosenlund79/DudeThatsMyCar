class_name FrontEnd
extends Node
## M020: what the game opens on - the main menu over a painted night street (Continue, New Game,
## Load Game, Options, Credits, Quit) - and what starts, loads and leaves a playthrough. The
## city is built only when a game starts (`main.tscn`, as before, a child of this node); going
## back to the menu frees it. The machine's settings (sound, display, preferences) are loaded
## and applied here once and kept apart from the saves (SaveSlots). `main.tscn` still runs on
## its own for the tests and the developer tools, with the M019 single save.

const MAIN := preload("res://src/main/main.tscn")
const BRIGHTNESS_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float brightness = 1.0;
void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	COLOR = vec4(c * brightness, 1.0);
}
"""

var settings_path := AudioSettings.DEFAULT_PATH
## Where the slots are kept and where the M019 save is looked for (tests point them elsewhere).
var saves_dir := SaveSlots.DIR
var legacy_path := SaveGame.DEFAULT_PATH
## Tests: called with each game scene before it starts (quiet streets, no opening...).
var configure_game := Callable()
## Tests: the art and sound override folder ("" = the normal custom/ folder).
var override_root := ""
var audio: AudioSettings
var prefs: Preferences
var display: DisplaySettings
var slots: SaveSlots
var resolver: AssetResolver
## The game being played (null on the menu).
var game_scene: Node2D = null

var _backdrop_layer: CanvasLayer
var _menu_layer: CanvasLayer
var _ui: Control
var _menu: Control
var _col: VBoxContainer
var _buttons := {}
var _notice: Label
var _brightness: ColorRect
var _music: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _overlay: Control = null


func _ready() -> void:
	name = "FrontEnd"
	process_mode = Node.PROCESS_MODE_ALWAYS
	CityInput.ensure_actions()
	audio = AudioSettings.new(settings_path)
	audio.load_settings()
	audio.apply()
	prefs = Preferences.new(settings_path)
	prefs.load_prefs()
	CityInput.use_prefs(prefs)  # the keyboard-only test mode, if it is switched on
	display = DisplaySettings.new(settings_path)
	display.load_settings()
	display.apply(get_tree())
	resolver = AssetResolver.new(override_root)
	slots = SaveSlots.new(saves_dir)
	var imported := slots.import_legacy(legacy_path)
	_build()
	get_tree().root.size_changed.connect(_on_resized)
	_show_menu()
	if String(imported.message) != "":
		_say(String(imported.message))


func _build() -> void:
	_backdrop_layer = CanvasLayer.new()
	_backdrop_layer.layer = -10
	add_child(_backdrop_layer)
	var backdrop := StreetBackdrop.new()
	_backdrop_layer.add_child(backdrop)
	backdrop.setup(resolver)
	_menu_layer = CanvasLayer.new()
	_menu_layer.layer = 100  # over the game's HUD (its overlays are on the same layer: Modals)
	add_child(_menu_layer)
	_ui = Control.new()
	_ui.name = "UI"
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_layer.add_child(_ui)
	_menu = Control.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_menu)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	col.position = Vector2(90, 0)
	_col = col
	col.anchor_top = 0.16
	col.anchor_bottom = 0.16
	_menu.add_child(col)
	col.add_child(MenuStyle.label("CHICAGO, 1932", 62, MenuStyle.GILT, true))
	col.add_child(MenuStyle.label("Danny \"Dimes\" Mercer has a living to make.", 20, MenuStyle.GILT_DIM))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 28)
	col.add_child(gap)
	for e in [["continue", "Continue"], ["new", "New Game"], ["load", "Load Game"], ["options", "Options"],
			["credits", "Credits"], ["quit", "Quit"]]:
		var b := MenuStyle.button(String(e[1]), 28)
		b.custom_minimum_size = Vector2(300, 0)
		b.pressed.connect(_on_button.bind(String(e[0])))
		col.add_child(b)
		_buttons[e[0]] = b
	_notice = MenuStyle.label("", 17, MenuStyle.CREAM)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.custom_minimum_size = Vector2(560, 0)
	col.add_child(_notice)
	var ver := MenuStyle.label("M020 playtest build", 13, Color(MenuStyle.GILT, 0.4))
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.position = Vector2(-170, -30)
	_menu.add_child(ver)
	var bl := CanvasLayer.new()  # brightness, over everything
	bl.layer = 127
	add_child(bl)
	_brightness = ColorRect.new()
	_brightness.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_brightness.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = BRIGHTNESS_SHADER
	sm.shader = sh
	_brightness.material = sm
	bl.add_child(_brightness)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.stream = resolver.get_audio("music/copper_owl_jazz", true)
	_music.volume_db = -9.0
	add_child(_music)
	_rain = AudioStreamPlayer.new()
	_rain.bus = "Ambience"
	_rain.stream = resolver.get_audio("ambience/rain", true)
	_rain.volume_db = -12.0
	add_child(_rain)
	apply_settings()


func _on_resized() -> void:
	var s := maxf(float(display.get_value("ui_scale")), 0.5)
	_ui.size = get_viewport().get_visible_rect().size / s
	if _col != null:  # M020R: the menu stays in a 21:9 frame on a wider screen
		_col.position.x = StreetBackdrop.frame_of(_ui.size).position.x + 90.0
	display.remember_window()


## The settings pushed to the menu and to the game being played (after Options' Apply).
func apply_settings() -> void:
	var s := float(display.get_value("ui_scale"))
	_menu_layer.scale = Vector2(s, s)
	_on_resized()
	var b := float(display.get_value("brightness"))
	_brightness.visible = absf(b - 1.0) > 0.01
	(_brightness.material as ShaderMaterial).set_shader_parameter("brightness", b)
	if game_scene != null and is_instance_valid(game_scene):
		(game_scene.get("modals") as Modals).apply_settings()


func _show_menu() -> void:
	_menu.visible = true
	_backdrop_layer.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_buttons["continue"].disabled = slots.continue_path() == ""
	_buttons["load"].disabled = not range(1, SaveSlots.COUNT + 1).any(func(s: int) -> bool: return slots.latest_path(s) != "")
	if not _music.playing and _music.stream != null:
		_music.play()
	if not _rain.playing and _rain.stream != null:
		_rain.play()
	MenuStyle.focus_first.call_deferred(_menu)


func _say(text: String) -> void:
	_notice.text = text


func _on_button(id: String) -> void:
	if _overlay != null:
		return
	match id:
		"continue":
			var path := slots.continue_path()
			if path != "":
				start_game(path, slots.last_played())
		"new":
			_open(SaveSlotView.open(_ui, slots, "new"))
			(_overlay as SaveSlotView).picked.connect(func(s: int, _p: String) -> void:
				slots.delete(s)
				start_game("", s))
		"load":
			_open(SaveSlotView.open(_ui, slots, "load"))
			(_overlay as SaveSlotView).picked.connect(func(s: int, p: String) -> void: start_game(p, s))
		"options":
			_open(OptionsView.open(_ui, audio, prefs, display))
			(_overlay as OptionsView).applied.connect(apply_settings)
		"credits":
			_open(_credits())
		"quit":
			get_tree().quit()


func _open(c: Control) -> void:
	_overlay = c
	_menu.visible = false
	c.tree_exited.connect(func() -> void:
		_overlay = null
		if game_scene == null:
			_show_menu())


func _credits() -> Control:
	var v := Control.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	v.process_mode = Node.PROCESS_MODE_ALWAYS
	_ui.add_child(v)
	v.add_child(MenuStyle.shade(0.45))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(center)
	var p := MenuStyle.panel(Vector2(640, 0))
	center.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	p.add_child(col)
	col.add_child(MenuStyle.label("CREDITS", 28, MenuStyle.GILT, true))
	col.add_child(MenuStyle.rule())
	for line in [["Chicago, 1932", "a game of the Prohibition years"],
			["Engine", "Godot Engine 4.7 (MIT licence)"],
			["Type", "Caladea and Fredoka (SIL Open Font Licence)"],
			["\"Leave the Lights Low\"", "the Copper Owl's song, recorded for the game"],
			["Voices", "the city's people, performed with ElevenLabs voices"],
			["Art and sound", "made for the game; your own in the custom folder take their place"]]:
		col.add_child(MenuStyle.label(String(line[0]), 18, MenuStyle.GILT, true))
		col.add_child(MenuStyle.label(String(line[1]), 17, MenuStyle.CREAM))
	col.add_child(MenuStyle.rule())
	var back := MenuStyle.small_button("Back")
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.pressed.connect(v.queue_free)
	col.add_child(back)
	back.grab_focus.call_deferred()
	_credits_back = back
	return v


var _credits_back: Button = null


func _unhandled_input(event: InputEvent) -> void:
	# Esc on the credits goes back; on the main list it does nothing (no game starts on a stray key)
	if game_scene != null:
		return
	if event.is_action_pressed("ui_cancel") and _overlay != null and is_instance_valid(_credits_back) \
			and _credits_back.is_inside_tree() and _overlay.is_ancestor_of(_credits_back):
		_overlay.queue_free()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- playing

## A game started from `path` ("" a new game) in slot `slot`.
func start_game(path: String, slot: int) -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
		_overlay = null
	_menu.visible = false
	_backdrop_layer.visible = false
	_music.stop()
	_rain.stop()
	_say("")
	slots.set_last_played(slot)
	var g: Node2D = MAIN.instantiate()
	g.set("slots", slots)
	g.set("slot", slot)
	g.set("save_path", slots.auto_path(slot))
	g.set("load_path", path)
	g.set("settings_path", settings_path)
	g.set("front_end", self)
	if override_root != "":
		g.set("override_root", override_root)
	if configure_game.is_valid():
		configure_game.call(g)
	game_scene = g
	add_child(g)
	move_child(g, 0)  # (under the menu's layers)


## Back to the main menu: the game is autosaved first, then let go.
func return_to_menu() -> void:
	if game_scene == null:
		return
	var ok: bool = game_scene.call("save_game")
	_end_game()
	_show_menu()
	if not ok:
		_say("The game could not be saved on the way out - your last save is still there.")


## Another save loaded from the game: this game autosaved, let go, and the other one started.
func load_from_game(path: String, slot: int) -> void:
	if game_scene != null:
		game_scene.call("save_game")
	_end_game()
	start_game.call_deferred(path, slot)


func _end_game() -> void:
	var g := game_scene
	game_scene = null
	get_tree().paused = false
	if g != null and is_instance_valid(g):
		remove_child(g)
		g.queue_free()
	audio.apply()  # (the game shared these settings: whatever its Options changed is in them)
	apply_settings()
