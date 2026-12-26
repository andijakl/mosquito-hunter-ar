extends Control

@onready var ui_margin: MarginContainer = $UI/Margin
@onready var card: PanelContainer = $UI/Margin/Scroll/CenterBox/Card
@onready var header_margin: MarginContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin
@onready var heading_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin/HeadingLabel
@onready var body_margin: MarginContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin
@onready var body_vbox: VBoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox
@onready var lang_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LanguageRow/HBox/Label
@onready var de_button: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LanguageRow/HBox/DeButton
@onready var en_button: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LanguageRow/HBox/EnButton
@onready var ar_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ArRow/HBox/Label
@onready var ar_toggle: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ArRow/HBox/ToggleButton
@onready var sfx_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/SfxRow/HBox/Label
@onready var sfx_toggle: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/SfxRow/HBox/ToggleButton
@onready var music_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/MusicRow/HBox/Label
@onready var music_toggle: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/MusicRow/HBox/ToggleButton
@onready var back_button: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ButtonRow/BackButton


func _ready() -> void:
	PillowfortGamepad.clear_controls()
	ui_margin.theme = GameState.get_comic_theme()
	_apply_responsive_layout()
	_refresh_ui()

	de_button.pressed.connect(_on_de_pressed)
	en_button.pressed.connect(_on_en_pressed)
	ar_toggle.pressed.connect(_on_ar_toggled)
	sfx_toggle.pressed.connect(_on_sfx_toggled)
	music_toggle.pressed.connect(_on_music_toggled)
	back_button.pressed.connect(_on_back_pressed)

	GameState.settings_changed.connect(_refresh_ui)
	get_viewport().size_changed.connect(_on_viewport_resized)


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

	if is_portrait:
		ui_margin.add_theme_constant_override("margin_left", 24)
		ui_margin.add_theme_constant_override("margin_right", 24)
		ui_margin.add_theme_constant_override("margin_top", 24)
		ui_margin.add_theme_constant_override("margin_bottom", 24)

		card.custom_minimum_size = Vector2(clampf(vp.x - 48.0, 620.0, 1232.0), 0)
		header_margin.add_theme_constant_override("margin_left", 52)
		header_margin.add_theme_constant_override("margin_right", 52)
		header_margin.add_theme_constant_override("margin_top", 20)
		header_margin.add_theme_constant_override("margin_bottom", 30)

		body_margin.add_theme_constant_override("margin_left", 30)
		body_margin.add_theme_constant_override("margin_right", 30)
		body_margin.add_theme_constant_override("margin_top", 26)
		body_margin.add_theme_constant_override("margin_bottom", 30)
		body_vbox.add_theme_constant_override("separation", 24)

		heading_label.add_theme_font_override("font", display_font)
		heading_label.add_theme_font_size_override("font_size", 88)
		heading_label.add_theme_constant_override("outline_size", 12)

		for lbl in [lang_label, ar_label, sfx_label, music_label]:
			lbl.add_theme_font_override("font", display_font)
			lbl.add_theme_font_size_override("font_size", 46)
			lbl.add_theme_constant_override("outline_size", 5)

		for b in [de_button, en_button, ar_toggle, sfx_toggle, music_toggle]:
			b.add_theme_font_size_override("font_size", 46)

		de_button.custom_minimum_size = Vector2(250, 114)
		en_button.custom_minimum_size = Vector2(250, 114)
		ar_toggle.custom_minimum_size = Vector2(260, 114)
		sfx_toggle.custom_minimum_size = Vector2(260, 114)
		music_toggle.custom_minimum_size = Vector2(260, 114)

		back_button.add_theme_font_size_override("font_size", 54)
		back_button.custom_minimum_size = Vector2(520, 132)
	elif is_touch_land:
		ui_margin.add_theme_constant_override("margin_left", 20)
		ui_margin.add_theme_constant_override("margin_right", 20)
		ui_margin.add_theme_constant_override("margin_top", 16)
		ui_margin.add_theme_constant_override("margin_bottom", 16)

		card.custom_minimum_size = Vector2(clampf(vp.x - 48.0, 700.0, 960.0), 0)
		header_margin.add_theme_constant_override("margin_left", 48)
		header_margin.add_theme_constant_override("margin_right", 48)
		header_margin.add_theme_constant_override("margin_top", 12)
		header_margin.add_theme_constant_override("margin_bottom", 20)

		body_margin.add_theme_constant_override("margin_left", 24)
		body_margin.add_theme_constant_override("margin_right", 24)
		body_margin.add_theme_constant_override("margin_top", 16)
		body_margin.add_theme_constant_override("margin_bottom", 20)
		body_vbox.add_theme_constant_override("separation", 12)

		heading_label.add_theme_font_override("font", display_font)
		heading_label.add_theme_font_size_override("font_size", 58)
		heading_label.add_theme_constant_override("outline_size", 9)

		for lbl in [lang_label, ar_label, sfx_label, music_label]:
			lbl.add_theme_font_override("font", display_font)
			lbl.add_theme_font_size_override("font_size", 32)
			lbl.add_theme_constant_override("outline_size", 3)

		for b in [de_button, en_button, ar_toggle, sfx_toggle, music_toggle]:
			b.add_theme_font_size_override("font_size", 30)

		de_button.custom_minimum_size = Vector2(160, 66)
		en_button.custom_minimum_size = Vector2(160, 66)
		ar_toggle.custom_minimum_size = Vector2(184, 66)
		sfx_toggle.custom_minimum_size = Vector2(184, 66)
		music_toggle.custom_minimum_size = Vector2(184, 66)

		back_button.add_theme_font_size_override("font_size", 34)
		back_button.custom_minimum_size = Vector2(280, 74)
	else:
		ui_margin.add_theme_constant_override("margin_left", 20)
		ui_margin.add_theme_constant_override("margin_right", 20)
		ui_margin.add_theme_constant_override("margin_top", 18)
		ui_margin.add_theme_constant_override("margin_bottom", 18)

		card.custom_minimum_size = Vector2(clampf(vp.x - 64.0, 620.0, 720.0), 0)
		header_margin.add_theme_constant_override("margin_left", 48)
		header_margin.add_theme_constant_override("margin_right", 48)
		header_margin.add_theme_constant_override("margin_top", 12)
		header_margin.add_theme_constant_override("margin_bottom", 20)

		body_margin.add_theme_constant_override("margin_left", 22)
		body_margin.add_theme_constant_override("margin_right", 22)
		body_margin.add_theme_constant_override("margin_top", 16)
		body_margin.add_theme_constant_override("margin_bottom", 20)
		body_vbox.add_theme_constant_override("separation", 12)

		heading_label.add_theme_font_override("font", display_font)
		heading_label.add_theme_font_size_override("font_size", 52)
		heading_label.add_theme_constant_override("outline_size", 9)

		for lbl in [lang_label, ar_label, sfx_label, music_label]:
			lbl.add_theme_font_override("font", display_font)
			lbl.add_theme_font_size_override("font_size", 26)
			lbl.add_theme_constant_override("outline_size", 3)

		for b in [de_button, en_button, ar_toggle, sfx_toggle, music_toggle]:
			b.add_theme_font_size_override("font_size", 24)

		de_button.custom_minimum_size = Vector2(138, 50)
		en_button.custom_minimum_size = Vector2(138, 50)
		ar_toggle.custom_minimum_size = Vector2(166, 50)
		sfx_toggle.custom_minimum_size = Vector2(166, 50)
		music_toggle.custom_minimum_size = Vector2(166, 50)

		back_button.add_theme_font_size_override("font_size", 28)
		back_button.custom_minimum_size = Vector2(240, 58)


func _refresh_ui() -> void:
	heading_label.text = GameState.tr_text("settings_title")
	lang_label.text = GameState.tr_text("setting_language")
	ar_label.text = GameState.tr_text("setting_ar_mode")
	sfx_label.text = GameState.tr_text("setting_sfx")
	music_label.text = GameState.tr_text("setting_music")
	de_button.text = GameState.tr_text("lang_de")
	en_button.text = GameState.tr_text("lang_en")
	back_button.text = GameState.tr_text("back")

	# Language buttons active highlight
	var de_active := GameState.language == "de"
	_style_toggle(de_button, de_active)
	_style_toggle(en_button, not de_active)

	# AR, SFX, Music toggles
	ar_toggle.text = GameState.tr_text("on") if GameState.prefer_ar_camera else GameState.tr_text("off")
	_style_toggle(ar_toggle, GameState.prefer_ar_camera)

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


func _on_de_pressed() -> void:
	GameState.set_language("de")
	AudioManager.play_sfx("tick", -4.0, 0.05)


func _on_en_pressed() -> void:
	GameState.set_language("en")
	AudioManager.play_sfx("tick", -4.0, 0.05)


func _on_ar_toggled() -> void:
	GameState.set_prefer_ar_camera(not GameState.prefer_ar_camera)
	AudioManager.play_sfx("tick", -4.0, 0.05)


func _on_sfx_toggled() -> void:
	GameState.set_sfx_enabled(not GameState.sfx_enabled)
	if GameState.sfx_enabled:
		AudioManager.play_sfx("hit_standard", -3.0, 0.05)


func _on_music_toggled() -> void:
	GameState.set_music_enabled(not GameState.music_enabled)
	AudioManager.play_sfx("tick", -4.0, 0.05)


func _on_back_pressed() -> void:
	AudioManager.play_sfx("tick", -4.0, 0.05)
	var target := GameState.settings_return_scene
	if target.is_empty() or not ResourceLoader.exists(target):
		target = "res://scenes/title_screen.tscn"
	get_tree().change_scene_to_file(target)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
