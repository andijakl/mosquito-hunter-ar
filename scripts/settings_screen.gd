extends Control

@onready var ui_margin: MarginContainer = $UI/Margin
@onready var card: PanelContainer = $UI/Margin/Scroll/CenterBox/Card
@onready var header_margin: MarginContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin
@onready var heading_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin/HeadingLabel
@onready var body_margin: MarginContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin
@onready var body_vbox: VBoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox
@onready var name_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/PlayerNameRow/HBox/Label
@onready var name_button: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/PlayerNameRow/HBox/NameButton
@onready var lang_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LanguageRow/HBox/Label
@onready var de_button: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LanguageRow/HBox/DeButton
@onready var en_button: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LanguageRow/HBox/EnButton
@onready var ar_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ArRow/HBox/Label
@onready var ar_toggle: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ArRow/HBox/ToggleButton
@onready var depth_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/DepthRow/HBox/Label
@onready var depth_toggle: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/DepthRow/HBox/ToggleButton
@onready var sfx_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/SfxRow/HBox/Label
@onready var sfx_toggle: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/SfxRow/HBox/ToggleButton
@onready var music_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/MusicRow/HBox/Label
@onready var music_toggle: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/MusicRow/HBox/ToggleButton
@onready var button_grid: GridContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ButtonGrid
@onready var licenses_button: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ButtonGrid/LicensesButton
@onready var back_button: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ButtonGrid/BackButton
@onready var virtual_keyboard: VirtualKeyboardOverlay = $VirtualKeyboard


func _ready() -> void:
	PillowfortGamepad.clear_controls()
	ui_margin.theme = GameState.get_comic_theme()
	_style_name_button()
	_apply_responsive_layout()
	_refresh_ui()

	name_button.pressed.connect(_on_name_button_pressed)
	virtual_keyboard.confirmed.connect(_on_keyboard_confirmed)
	de_button.pressed.connect(_on_de_pressed)
	en_button.pressed.connect(_on_en_pressed)
	ar_toggle.pressed.connect(_on_ar_toggled)
	depth_toggle.pressed.connect(_on_depth_toggled)
	sfx_toggle.pressed.connect(_on_sfx_toggled)
	music_toggle.pressed.connect(_on_music_toggled)
	licenses_button.pressed.connect(_on_licenses_pressed)
	back_button.pressed.connect(_on_back_pressed)

	GameState.settings_changed.connect(_refresh_ui)
	get_viewport().size_changed.connect(_on_viewport_resized)


func _style_name_button() -> void:
	var normal_sb := StyleBoxFlat.new()
	normal_sb.bg_color = Color(0.06, 0.10, 0.14, 0.98)
	normal_sb.border_color = Color(0.24, 0.78, 0.88, 0.88)
	normal_sb.set_border_width_all(3)
	normal_sb.set_corner_radius_all(10)
	normal_sb.shadow_color = Color(0.02, 0.03, 0.05, 0.90)
	normal_sb.shadow_size = 0
	normal_sb.shadow_offset = Vector2(2, 3)
	normal_sb.content_margin_left = 14
	normal_sb.content_margin_right = 14
	normal_sb.content_margin_top = 8
	normal_sb.content_margin_bottom = 8

	var hover_sb := normal_sb.duplicate() as StyleBoxFlat
	hover_sb.bg_color = Color(0.09, 0.15, 0.21, 0.99)
	hover_sb.border_color = Color(1.0, 0.85, 0.16, 1.0)

	var pressed_sb := hover_sb.duplicate() as StyleBoxFlat
	pressed_sb.shadow_offset = Vector2(1, 1)
	pressed_sb.content_margin_top = 10
	pressed_sb.content_margin_bottom = 6

	name_button.add_theme_stylebox_override("normal", normal_sb)
	name_button.add_theme_stylebox_override("hover", hover_sb)
	name_button.add_theme_stylebox_override("focus", hover_sb)
	name_button.add_theme_stylebox_override("pressed", pressed_sb)
	name_button.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 0.95))
	name_button.add_theme_constant_override("outline_size", 2)


func _on_viewport_resized() -> void:
	if not is_inside_tree():
		return
	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	var vp := get_viewport_rect().size
	var mode := GameState.get_ui_layout_mode(vp)
	var is_portrait := (mode == GameState.UI_MODE_PORTRAIT)
	var is_touch_land := (mode == GameState.UI_MODE_TOUCH_LANDSCAPE)
	var display_font := GameState.get_display_font()
	var body_font := GameState.get_body_font()

	var all_labels := [name_label, lang_label, ar_label, depth_label, sfx_label, music_label]
	var all_toggles := [de_button, en_button, ar_toggle, depth_toggle, sfx_toggle, music_toggle]

	if is_portrait:
		ui_margin.add_theme_constant_override("margin_left", 24)
		ui_margin.add_theme_constant_override("margin_right", 24)
		ui_margin.add_theme_constant_override("margin_top", 24)
		ui_margin.add_theme_constant_override("margin_bottom", 24)

		card.custom_minimum_size = Vector2(clampf(vp.x - 48.0, 620.0, 1232.0), 0)
		header_margin.add_theme_constant_override("margin_left", 52)
		header_margin.add_theme_constant_override("margin_right", 52)
		header_margin.add_theme_constant_override("margin_top", 18)
		header_margin.add_theme_constant_override("margin_bottom", 26)

		body_margin.add_theme_constant_override("margin_left", 28)
		body_margin.add_theme_constant_override("margin_right", 28)
		body_margin.add_theme_constant_override("margin_top", 22)
		body_margin.add_theme_constant_override("margin_bottom", 26)
		body_vbox.add_theme_constant_override("separation", 18)

		heading_label.add_theme_font_override("font", display_font)
		heading_label.add_theme_font_size_override("font_size", 82)
		heading_label.add_theme_constant_override("outline_size", 12)

		for lbl in all_labels:
			lbl.add_theme_font_override("font", display_font)
			lbl.add_theme_font_size_override("font_size", 42)
			lbl.add_theme_constant_override("outline_size", 5)

		name_button.add_theme_font_override("font", body_font)
		name_button.add_theme_font_size_override("font_size", 38)
		name_button.custom_minimum_size = Vector2(400, 102)

		for b in all_toggles:
			b.add_theme_font_size_override("font_size", 42)

		de_button.custom_minimum_size = Vector2(236, 102)
		en_button.custom_minimum_size = Vector2(236, 102)
		ar_toggle.custom_minimum_size = Vector2(250, 102)
		depth_toggle.custom_minimum_size = Vector2(250, 102)
		sfx_toggle.custom_minimum_size = Vector2(250, 102)
		music_toggle.custom_minimum_size = Vector2(250, 102)

		button_grid.columns = 1
		button_grid.add_theme_constant_override("h_separation", 18)
		button_grid.add_theme_constant_override("v_separation", 16)
		licenses_button.add_theme_font_size_override("font_size", 46)
		licenses_button.custom_minimum_size = Vector2(360, 112)
		back_button.add_theme_font_size_override("font_size", 52)
		back_button.custom_minimum_size = Vector2(360, 124)
	elif is_touch_land:
		ui_margin.add_theme_constant_override("margin_left", 20)
		ui_margin.add_theme_constant_override("margin_right", 20)
		ui_margin.add_theme_constant_override("margin_top", 14)
		ui_margin.add_theme_constant_override("margin_bottom", 14)

		card.custom_minimum_size = Vector2(clampf(vp.x - 48.0, 700.0, 960.0), 0)
		header_margin.add_theme_constant_override("margin_left", 48)
		header_margin.add_theme_constant_override("margin_right", 48)
		header_margin.add_theme_constant_override("margin_top", 10)
		header_margin.add_theme_constant_override("margin_bottom", 16)

		body_margin.add_theme_constant_override("margin_left", 24)
		body_margin.add_theme_constant_override("margin_right", 24)
		body_margin.add_theme_constant_override("margin_top", 12)
		body_margin.add_theme_constant_override("margin_bottom", 16)
		body_vbox.add_theme_constant_override("separation", 10)

		heading_label.add_theme_font_override("font", display_font)
		heading_label.add_theme_font_size_override("font_size", 52)
		heading_label.add_theme_constant_override("outline_size", 9)

		for lbl in all_labels:
			lbl.add_theme_font_override("font", display_font)
			lbl.add_theme_font_size_override("font_size", 28)
			lbl.add_theme_constant_override("outline_size", 3)

		name_button.add_theme_font_override("font", body_font)
		name_button.add_theme_font_size_override("font_size", 26)
		name_button.custom_minimum_size = Vector2(280, 58)

		for b in all_toggles:
			b.add_theme_font_size_override("font_size", 28)

		de_button.custom_minimum_size = Vector2(154, 58)
		en_button.custom_minimum_size = Vector2(154, 58)
		ar_toggle.custom_minimum_size = Vector2(178, 58)
		depth_toggle.custom_minimum_size = Vector2(178, 58)
		sfx_toggle.custom_minimum_size = Vector2(178, 58)
		music_toggle.custom_minimum_size = Vector2(178, 58)

		button_grid.columns = 2
		button_grid.add_theme_constant_override("h_separation", 16)
		licenses_button.add_theme_font_size_override("font_size", 30)
		licenses_button.custom_minimum_size = Vector2(260, 66)
		back_button.add_theme_font_size_override("font_size", 32)
		back_button.custom_minimum_size = Vector2(240, 66)
	else:
		ui_margin.add_theme_constant_override("margin_left", 20)
		ui_margin.add_theme_constant_override("margin_right", 20)
		ui_margin.add_theme_constant_override("margin_top", 14)
		ui_margin.add_theme_constant_override("margin_bottom", 14)

		card.custom_minimum_size = Vector2(clampf(vp.x - 64.0, 620.0, 720.0), 0)
		header_margin.add_theme_constant_override("margin_left", 48)
		header_margin.add_theme_constant_override("margin_right", 48)
		header_margin.add_theme_constant_override("margin_top", 8)
		header_margin.add_theme_constant_override("margin_bottom", 14)

		body_margin.add_theme_constant_override("margin_left", 22)
		body_margin.add_theme_constant_override("margin_right", 22)
		body_margin.add_theme_constant_override("margin_top", 10)
		body_margin.add_theme_constant_override("margin_bottom", 14)
		body_vbox.add_theme_constant_override("separation", 8)

		heading_label.add_theme_font_override("font", display_font)
		heading_label.add_theme_font_size_override("font_size", 46)
		heading_label.add_theme_constant_override("outline_size", 8)

		for lbl in all_labels:
			lbl.add_theme_font_override("font", display_font)
			lbl.add_theme_font_size_override("font_size", 23)
			lbl.add_theme_constant_override("outline_size", 3)

		name_button.add_theme_font_override("font", body_font)
		name_button.add_theme_font_size_override("font_size", 20)
		name_button.custom_minimum_size = Vector2(260, 44)

		for b in all_toggles:
			b.add_theme_font_size_override("font_size", 22)

		de_button.custom_minimum_size = Vector2(132, 44)
		en_button.custom_minimum_size = Vector2(132, 44)
		ar_toggle.custom_minimum_size = Vector2(158, 44)
		depth_toggle.custom_minimum_size = Vector2(158, 44)
		sfx_toggle.custom_minimum_size = Vector2(158, 44)
		music_toggle.custom_minimum_size = Vector2(158, 44)

		button_grid.columns = 2
		button_grid.add_theme_constant_override("h_separation", 14)
		licenses_button.add_theme_font_size_override("font_size", 24)
		licenses_button.custom_minimum_size = Vector2(240, 50)
		back_button.add_theme_font_size_override("font_size", 26)
		back_button.custom_minimum_size = Vector2(220, 50)


func _refresh_ui() -> void:
	heading_label.text = GameState.tr_text("settings_title")
	name_label.text = GameState.tr_text("setting_player_name")
	var has_custom_name := not GameState.player_name.strip_edges().is_empty()
	if has_custom_name:
		name_button.text = GameState.player_name
		var active_col := Color(0.98, 0.99, 1.0, 1.0)
		name_button.add_theme_color_override("font_color", active_col)
		name_button.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.56, 1.0))
		name_button.add_theme_color_override("font_pressed_color", Color(1.0, 0.88, 0.24, 1.0))
	else:
		name_button.text = GameState.tr_text("player_name_placeholder")
		var muted_col := Color(0.58, 0.68, 0.76, 0.90)
		name_button.add_theme_color_override("font_color", muted_col)
		name_button.add_theme_color_override("font_hover_color", Color(0.86, 0.92, 0.98, 1.0))
		name_button.add_theme_color_override("font_pressed_color", Color(1.0, 0.88, 0.24, 1.0))
	lang_label.text = GameState.tr_text("setting_language")
	ar_label.text = GameState.tr_text("setting_ar_mode")
	depth_label.text = GameState.tr_text("setting_depth_display")
	sfx_label.text = GameState.tr_text("setting_sfx")
	music_label.text = GameState.tr_text("setting_music")
	de_button.text = GameState.tr_text("lang_de")
	en_button.text = GameState.tr_text("lang_en")
	licenses_button.text = GameState.tr_text("licenses_credits")
	back_button.text = GameState.tr_text("back")

	GameState.apply_colored_button_style(
		licenses_button,
		Color(0.20, 0.74, 0.88, 1.0),
		Color(0.32, 0.84, 0.96, 1.0),
		Color(0.14, 0.58, 0.72, 1.0),
		Color(0.05, 0.06, 0.08, 1.0)
	)

	# Language buttons active highlight
	var de_active := GameState.language == "de"
	_style_toggle(de_button, de_active)
	_style_toggle(en_button, not de_active)

	# AR, Depth Display, SFX, Music toggles
	ar_toggle.text = GameState.tr_text("on") if GameState.prefer_ar_camera else GameState.tr_text("off")
	_style_toggle(ar_toggle, GameState.prefer_ar_camera)

	depth_toggle.text = GameState.tr_text("on") if GameState.show_depth_overlay else GameState.tr_text("off")
	_style_toggle(depth_toggle, GameState.show_depth_overlay)

	sfx_toggle.text = GameState.tr_text("on") if GameState.sfx_enabled else GameState.tr_text("off")
	_style_toggle(sfx_toggle, GameState.sfx_enabled)

	music_toggle.text = GameState.tr_text("on") if GameState.music_enabled else GameState.tr_text("off")
	_style_toggle(music_toggle, GameState.music_enabled)


func _style_toggle(btn: Button, is_on: bool) -> void:
	if is_on:
		GameState.apply_colored_button_style(
			btn,
			Color(0.22, 0.84, 0.40, 1.0),
			Color(0.32, 0.92, 0.50, 1.0),
			Color(0.16, 0.68, 0.32, 1.0),
			Color(0.05, 0.07, 0.08, 1.0)
		)
	else:
		GameState.apply_colored_button_style(
			btn,
			Color(0.16, 0.23, 0.30, 1.0),
			Color(0.22, 0.31, 0.40, 1.0),
			Color(0.11, 0.16, 0.22, 1.0),
			Color(0.70, 0.78, 0.85, 1.0)
		)


func _on_name_button_pressed() -> void:
	AudioManager.play_sfx("tick", -4.0, 0.05)
	virtual_keyboard.open(GameState.player_name)


func _on_keyboard_confirmed(new_text: String) -> void:
	GameState.set_player_name(new_text)
	_refresh_ui()


func _on_de_pressed() -> void:
	GameState.set_language("de")
	AudioManager.play_sfx("tick", -4.0, 0.05)


func _on_en_pressed() -> void:
	GameState.set_language("en")
	AudioManager.play_sfx("tick", -4.0, 0.05)


func _on_ar_toggled() -> void:
	GameState.set_prefer_ar_camera(not GameState.prefer_ar_camera)
	AudioManager.play_sfx("tick", -4.0, 0.05)


func _on_depth_toggled() -> void:
	GameState.set_show_depth_overlay(not GameState.show_depth_overlay)
	AudioManager.play_sfx("tick", -4.0, 0.05)


func _on_sfx_toggled() -> void:
	GameState.set_sfx_enabled(not GameState.sfx_enabled)
	if GameState.sfx_enabled:
		AudioManager.play_sfx("hit_standard", -3.0, 0.05)


func _on_music_toggled() -> void:
	GameState.set_music_enabled(not GameState.music_enabled)
	AudioManager.play_sfx("tick", -4.0, 0.05)


func _on_licenses_pressed() -> void:
	AudioManager.play_sfx("tick", -4.0, 0.05)
	get_tree().change_scene_to_file("res://scenes/licenses_screen.tscn")


func _on_back_pressed() -> void:
	AudioManager.play_sfx("tick", -4.0, 0.05)
	var target := GameState.settings_return_scene
	if target.is_empty() or not ResourceLoader.exists(target):
		target = "res://scenes/title_screen.tscn"
	get_tree().change_scene_to_file(target)


func _unhandled_input(event: InputEvent) -> void:
	if virtual_keyboard != null and virtual_keyboard.is_open():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
