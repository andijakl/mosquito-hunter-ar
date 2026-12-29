extends Control

const GODOT_MIT_LICENSE := """Copyright (c) 2014-present Godot Engine contributors.
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE."""

@onready var ui_margin: MarginContainer = $UI/Margin
@onready var card: PanelContainer = $UI/Margin/Card
@onready var header_margin: MarginContainer = $UI/Margin/Card/RootVBox/HeaderBanner/HeaderMargin
@onready var heading_label: Label = $UI/Margin/Card/RootVBox/HeaderBanner/HeaderMargin/HeadingLabel
@onready var body_scroll: ScrollContainer = $UI/Margin/Card/RootVBox/BodyScroll
@onready var body_margin: MarginContainer = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin
@onready var body_vbox: VBoxContainer = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox

@onready var credits_badge_lbl: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/CreditsBadge/Label
@onready var credits_subtitle: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/CreditsCard/VBox/Subtitle
@onready var credits_body: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/CreditsCard/VBox/Body

@onready var engine_badge_lbl: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/EngineBadge/Label
@onready var engine_title: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/EngineCard/VBox/Title
@onready var engine_intro: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/EngineCard/VBox/Intro
@onready var engine_license: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/EngineCard/VBox/LicenseBox/LicenseText

@onready var fonts_badge_lbl: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/FontsBadge/Label
@onready var fonts_title: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/FontsCard/VBox/FontsTitle
@onready var fonts_body: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/FontsCard/VBox/FontsBody
@onready var third_party_title: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/FontsCard/VBox/ThirdPartyTitle
@onready var third_party_body: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/FontsCard/VBox/ThirdPartyBody

@onready var footer_margin: MarginContainer = $UI/Margin/Card/RootVBox/FooterBanner/FooterMargin
@onready var back_button: Button = $UI/Margin/Card/RootVBox/FooterBanner/FooterMargin/ButtonRow/BackButton

# Explicit touch-drag & kinetic inertia scrolling state
var _touch_scroll_id: int = -1
var _touch_last_y: float = 0.0
var _touch_last_time: float = 0.0
var _touch_velocity: float = 0.0
var _scroll_float: float = 0.0


func _ready() -> void:
	PillowfortGamepad.clear_controls()
	_configure_web_touch_canvas()
	ui_margin.theme = GameState.get_comic_theme()
	_ensure_scroll_mouse_filters(body_margin)
	body_scroll.clip_contents = true
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_apply_responsive_layout()
	_refresh_ui()

	back_button.pressed.connect(_on_back_pressed)
	GameState.settings_changed.connect(_refresh_ui)
	get_viewport().size_changed.connect(_on_viewport_resized)


func _configure_web_touch_canvas() -> void:
	if not OS.has_feature("web"):
		return
	var doc: JavaScriptObject = JavaScriptBridge.get_interface("document")
	if doc == null:
		return
	var canvas: Variant = doc.querySelector("canvas")
	if canvas is JavaScriptObject:
		var style_obj: Variant = (canvas as JavaScriptObject).style
		if style_obj is JavaScriptObject:
			(style_obj as JavaScriptObject).touchAction = "none"


func _ensure_scroll_mouse_filters(node: Node) -> void:
	if node is Control:
		var ctrl := node as Control
		if ctrl is Label or ctrl is TextureRect or ctrl is RichTextLabel:
			ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		elif not (ctrl is BaseButton):
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		_ensure_scroll_mouse_filters(child)


func _get_max_scroll_y() -> float:
	if body_scroll == null:
		return 0.0
	var vbar := body_scroll.get_v_scroll_bar()
	if vbar != null:
		return maxf(0.0, vbar.max_value - vbar.page)
	return maxf(0.0, body_margin.size.y - body_scroll.size.y)


func _apply_scroll_delta(delta_y: float) -> void:
	if body_scroll == null:
		return
	var max_y := _get_max_scroll_y()
	if max_y <= 0.0:
		_scroll_float = 0.0
		body_scroll.scroll_vertical = 0
		return
	if absf(_scroll_float - float(body_scroll.scroll_vertical)) > 2.0:
		_scroll_float = float(body_scroll.scroll_vertical)
	_scroll_float = clampf(_scroll_float + delta_y, 0.0, max_y)
	body_scroll.scroll_vertical = int(round(_scroll_float))


func _process(delta: float) -> void:
	if _touch_scroll_id == -1 and absf(_touch_velocity) > 8.0:
		_apply_scroll_delta(_touch_velocity * delta)
		_touch_velocity *= exp(-7.5 * delta)
		var max_y := _get_max_scroll_y()
		if _scroll_float <= 0.0 or _scroll_float >= max_y:
			_touch_velocity = 0.0
	elif _touch_scroll_id == -1:
		_touch_velocity = 0.0


func _input(event: InputEvent) -> void:
	if body_scroll == null or not body_scroll.is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		var scroll_rect := body_scroll.get_global_rect()
		if te.pressed:
			if _touch_scroll_id == -1 and scroll_rect.has_point(te.position):
				_touch_scroll_id = te.index
				_touch_last_y = te.position.y
				_touch_last_time = Time.get_ticks_msec() * 0.001
				_touch_velocity = 0.0
				_scroll_float = float(body_scroll.scroll_vertical)
		elif te.index == _touch_scroll_id:
			_touch_scroll_id = -1
			get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		var scroll_rect := body_scroll.get_global_rect()
		if _touch_scroll_id == -1 and scroll_rect.has_point(de.position):
			_touch_scroll_id = de.index
			_touch_last_y = de.position.y
			_touch_last_time = Time.get_ticks_msec() * 0.001
			_scroll_float = float(body_scroll.scroll_vertical)
		if de.index == _touch_scroll_id:
			var now := Time.get_ticks_msec() * 0.001
			var dt := maxf(0.008, now - _touch_last_time)
			var dy := clampf(de.position.y - _touch_last_y, -280.0, 280.0)
			_touch_last_y = de.position.y
			_touch_last_time = now
			_apply_scroll_delta(-dy)
			_touch_velocity = lerpf(_touch_velocity, -dy / dt, 0.45)
			get_viewport().set_input_as_handled()
		return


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

	var badge_labels: Array[Label] = [credits_badge_lbl, engine_badge_lbl, fonts_badge_lbl]
	var sub_titles: Array[Label] = [credits_subtitle, engine_title, fonts_title, third_party_title]
	var body_labels: Array[Label] = [credits_body, engine_intro, fonts_body, third_party_body]

	heading_label.add_theme_font_override("font", display_font)
	for lbl in badge_labels:
		lbl.add_theme_font_override("font", display_font)
	for lbl in sub_titles:
		lbl.add_theme_font_override("font", display_font)
	for lbl in body_labels:
		lbl.add_theme_font_override("font", body_font)
	engine_license.add_theme_font_override("font", body_font)

	if is_portrait:
		ui_margin.add_theme_constant_override("margin_left", 24)
		ui_margin.add_theme_constant_override("margin_right", 24)
		ui_margin.add_theme_constant_override("margin_top", 24)
		ui_margin.add_theme_constant_override("margin_bottom", 24)

		card.custom_minimum_size = Vector2(clampf(vp.x - 48.0, 620.0, 1232.0), 0)
		header_margin.add_theme_constant_override("margin_left", 40)
		header_margin.add_theme_constant_override("margin_right", 40)
		header_margin.add_theme_constant_override("margin_top", 18)
		header_margin.add_theme_constant_override("margin_bottom", 22)

		body_margin.add_theme_constant_override("margin_left", 28)
		body_margin.add_theme_constant_override("margin_right", 28)
		body_margin.add_theme_constant_override("margin_top", 22)
		body_margin.add_theme_constant_override("margin_bottom", 56)
		body_vbox.add_theme_constant_override("separation", 20)

		footer_margin.add_theme_constant_override("margin_left", 28)
		footer_margin.add_theme_constant_override("margin_right", 28)
		footer_margin.add_theme_constant_override("margin_top", 18)
		footer_margin.add_theme_constant_override("margin_bottom", 22)

		heading_label.add_theme_font_size_override("font_size", 74)
		heading_label.add_theme_constant_override("outline_size", 11)

		for lbl in badge_labels:
			lbl.add_theme_font_size_override("font_size", 44)
			lbl.add_theme_constant_override("outline_size", 6)
		for lbl in sub_titles:
			lbl.add_theme_font_size_override("font_size", 40)
			lbl.add_theme_constant_override("outline_size", 4)
		for lbl in body_labels:
			lbl.add_theme_font_size_override("font_size", 34)
		engine_license.add_theme_font_size_override("font_size", 30)

		back_button.add_theme_font_size_override("font_size", 50)
		back_button.custom_minimum_size = Vector2(460, 120)
	elif is_touch_land:
		ui_margin.add_theme_constant_override("margin_left", 20)
		ui_margin.add_theme_constant_override("margin_right", 20)
		ui_margin.add_theme_constant_override("margin_top", 14)
		ui_margin.add_theme_constant_override("margin_bottom", 14)

		card.custom_minimum_size = Vector2(clampf(vp.x - 48.0, 740.0, 1020.0), 0)
		header_margin.add_theme_constant_override("margin_left", 48)
		header_margin.add_theme_constant_override("margin_right", 48)
		header_margin.add_theme_constant_override("margin_top", 10)
		header_margin.add_theme_constant_override("margin_bottom", 14)

		body_margin.add_theme_constant_override("margin_left", 22)
		body_margin.add_theme_constant_override("margin_right", 22)
		body_margin.add_theme_constant_override("margin_top", 14)
		body_margin.add_theme_constant_override("margin_bottom", 42)
		body_vbox.add_theme_constant_override("separation", 12)

		footer_margin.add_theme_constant_override("margin_left", 22)
		footer_margin.add_theme_constant_override("margin_right", 22)
		footer_margin.add_theme_constant_override("margin_top", 10)
		footer_margin.add_theme_constant_override("margin_bottom", 12)

		heading_label.add_theme_font_size_override("font_size", 52)
		heading_label.add_theme_constant_override("outline_size", 9)

		for lbl in badge_labels:
			lbl.add_theme_font_size_override("font_size", 28)
			lbl.add_theme_constant_override("outline_size", 4)
		for lbl in sub_titles:
			lbl.add_theme_font_size_override("font_size", 24)
			lbl.add_theme_constant_override("outline_size", 3)
		for lbl in body_labels:
			lbl.add_theme_font_size_override("font_size", 19)
		engine_license.add_theme_font_size_override("font_size", 17)

		back_button.add_theme_font_size_override("font_size", 32)
		back_button.custom_minimum_size = Vector2(280, 72)
	else:
		ui_margin.add_theme_constant_override("margin_left", 20)
		ui_margin.add_theme_constant_override("margin_right", 20)
		ui_margin.add_theme_constant_override("margin_top", 14)
		ui_margin.add_theme_constant_override("margin_bottom", 14)

		card.custom_minimum_size = Vector2(clampf(vp.x - 64.0, 680.0, 860.0), 0)
		header_margin.add_theme_constant_override("margin_left", 48)
		header_margin.add_theme_constant_override("margin_right", 48)
		header_margin.add_theme_constant_override("margin_top", 10)
		header_margin.add_theme_constant_override("margin_bottom", 14)

		body_margin.add_theme_constant_override("margin_left", 22)
		body_margin.add_theme_constant_override("margin_right", 22)
		body_margin.add_theme_constant_override("margin_top", 12)
		body_margin.add_theme_constant_override("margin_bottom", 36)
		body_vbox.add_theme_constant_override("separation", 12)

		footer_margin.add_theme_constant_override("margin_left", 22)
		footer_margin.add_theme_constant_override("margin_right", 22)
		footer_margin.add_theme_constant_override("margin_top", 10)
		footer_margin.add_theme_constant_override("margin_bottom", 12)

		heading_label.add_theme_font_size_override("font_size", 46)
		heading_label.add_theme_constant_override("outline_size", 9)

		for lbl in badge_labels:
			lbl.add_theme_font_size_override("font_size", 23)
			lbl.add_theme_constant_override("outline_size", 4)
		for lbl in sub_titles:
			lbl.add_theme_font_size_override("font_size", 20)
			lbl.add_theme_constant_override("outline_size", 3)
		for lbl in body_labels:
			lbl.add_theme_font_size_override("font_size", 15)
		engine_license.add_theme_font_size_override("font_size", 14)

		back_button.add_theme_font_size_override("font_size", 26)
		back_button.custom_minimum_size = Vector2(260, 52)


func _refresh_ui() -> void:
	heading_label.text = GameState.tr_text("licenses_title")

	credits_badge_lbl.text = GameState.tr_text("lic_sec_credits")
	credits_subtitle.text = GameState.tr_text("lic_credits_subtitle")
	credits_body.text = GameState.tr_text("lic_credits_body")

	engine_badge_lbl.text = GameState.tr_text("lic_sec_engine")
	engine_title.text = GameState.tr_text("lic_godot_title")
	engine_intro.text = GameState.tr_text("lic_godot_intro")
	engine_license.text = GODOT_MIT_LICENSE

	fonts_badge_lbl.text = GameState.tr_text("lic_sec_fonts")
	fonts_title.text = GameState.tr_text("lic_fonts_title")
	fonts_body.text = GameState.tr_text("lic_fonts_body")
	third_party_title.text = GameState.tr_text("lic_thirdparty_title")
	third_party_body.text = GameState.tr_text("lic_thirdparty_body")

	back_button.text = GameState.tr_text("back")


func _on_back_pressed() -> void:
	AudioManager.play_sfx("tick", -4.0, 0.05)
	get_tree().change_scene_to_file("res://scenes/settings_screen.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
		return
	if event is InputEventKey and event.pressed:
		var ke := event as InputEventKey
		if ke.keycode == KEY_DOWN or ke.keycode == KEY_S:
			_apply_scroll_delta(90.0)
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_UP or ke.keycode == KEY_W:
			_apply_scroll_delta(-90.0)
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_PAGEDOWN:
			_apply_scroll_delta(maxf(200.0, body_scroll.size.y * 0.75))
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_PAGEUP:
			_apply_scroll_delta(-maxf(200.0, body_scroll.size.y * 0.75))
			get_viewport().set_input_as_handled()
