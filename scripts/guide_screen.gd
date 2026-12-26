extends Control

@onready var ui_margin: MarginContainer = $UI/Margin
@onready var card: PanelContainer = $UI/Margin/Card
@onready var header_margin: MarginContainer = $UI/Margin/Card/RootVBox/HeaderBanner/HeaderMargin
@onready var heading_label: Label = $UI/Margin/Card/RootVBox/HeaderBanner/HeaderMargin/HeadingLabel
@onready var body_scroll: ScrollContainer = $UI/Margin/Card/RootVBox/BodyScroll
@onready var body_margin: MarginContainer = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin
@onready var body_vbox: VBoxContainer = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox

@onready var controls_badge_lbl: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/ControlsBadge/Label
@onready var ar_title: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/ControlsCard/VBox/ArTitle
@onready var ar_body: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/ControlsCard/VBox/ArBody
@onready var room_title: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/ControlsCard/VBox/RoomTitle
@onready var room_body: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/ControlsCard/VBox/RoomBody

@onready var mosquitos_badge_lbl: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosBadge/Label
@onready var mosquitos_grid: GridContainer = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid

@onready var std_icon: TextureRect = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/StdCard/HBox/Icon
@onready var std_name: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/StdCard/HBox/TextVBox/TopRow/Name
@onready var std_pts: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/StdCard/HBox/TextVBox/TopRow/Points
@onready var std_desc: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/StdCard/HBox/TextVBox/Desc

@onready var spd_icon: TextureRect = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/SpdCard/HBox/Icon
@onready var spd_name: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/SpdCard/HBox/TextVBox/TopRow/Name
@onready var spd_pts: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/SpdCard/HBox/TextVBox/TopRow/Points
@onready var spd_desc: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/SpdCard/HBox/TextVBox/Desc

@onready var arm_icon: TextureRect = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/ArmCard/HBox/Icon
@onready var arm_name: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/ArmCard/HBox/TextVBox/TopRow/Name
@onready var arm_pts: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/ArmCard/HBox/TextVBox/TopRow/Points
@onready var arm_desc: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/ArmCard/HBox/TextVBox/Desc

@onready var gld_icon: TextureRect = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/GldCard/HBox/Icon
@onready var gld_name: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/GldCard/HBox/TextVBox/TopRow/Name
@onready var gld_pts: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/GldCard/HBox/TextVBox/TopRow/Points
@onready var gld_desc: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/MosquitosGrid/GldCard/HBox/TextVBox/Desc

@onready var modes_badge_lbl: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/ModesBadge/Label
@onready var timed_title: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/ModesCard/VBox/TimedTitle
@onready var timed_body: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/ModesCard/VBox/TimedBody
@onready var ta_title: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/ModesCard/VBox/TaTitle
@onready var ta_body: Label = $UI/Margin/Card/RootVBox/BodyScroll/BodyMargin/VBox/ModesCard/VBox/TaBody

@onready var footer_margin: MarginContainer = $UI/Margin/Card/RootVBox/FooterBanner/FooterMargin
@onready var button_grid: GridContainer = $UI/Margin/Card/RootVBox/FooterBanner/FooterMargin/ButtonGrid
@onready var tutorial_button: Button = $UI/Margin/Card/RootVBox/FooterBanner/FooterMargin/ButtonGrid/TutorialButton
@onready var back_button: Button = $UI/Margin/Card/RootVBox/FooterBanner/FooterMargin/ButtonGrid/BackButton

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

	tutorial_button.pressed.connect(_on_tutorial_pressed)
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
	# Sync float tracker if user scrolled via wheel or scrollbar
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

	var badge_labels: Array[Label] = [controls_badge_lbl, mosquitos_badge_lbl, modes_badge_lbl]
	var sub_titles: Array[Label] = [ar_title, room_title, timed_title, ta_title, std_name, spd_name, arm_name, gld_name]
	var pts_labels: Array[Label] = [std_pts, spd_pts, arm_pts, gld_pts]
	var body_labels: Array[Label] = [ar_body, room_body, timed_body, ta_body, std_desc, spd_desc, arm_desc, gld_desc]
	var bug_icons: Array[TextureRect] = [std_icon, spd_icon, arm_icon, gld_icon]

	for lbl in badge_labels:
		lbl.add_theme_font_override("font", display_font)
	for lbl in sub_titles:
		lbl.add_theme_font_override("font", display_font)
	for lbl in pts_labels:
		lbl.add_theme_font_override("font", display_font)
	for lbl in body_labels:
		lbl.add_theme_font_override("font", body_font)

	heading_label.add_theme_font_override("font", display_font)

	if is_portrait:
		ui_margin.add_theme_constant_override("margin_left", 24)
		ui_margin.add_theme_constant_override("margin_right", 24)
		ui_margin.add_theme_constant_override("margin_top", 24)
		ui_margin.add_theme_constant_override("margin_bottom", 24)

		card.custom_minimum_size = Vector2(clampf(vp.x - 48.0, 620.0, 1232.0), 0)
		header_margin.add_theme_constant_override("margin_left", 52)
		header_margin.add_theme_constant_override("margin_right", 52)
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

		mosquitos_grid.columns = 1
		mosquitos_grid.add_theme_constant_override("v_separation", 16)
		button_grid.columns = 2 if vp.x >= 820.0 else 1
		button_grid.add_theme_constant_override("h_separation", 18)
		button_grid.add_theme_constant_override("v_separation", 16)

		heading_label.add_theme_font_size_override("font_size", 82)
		heading_label.add_theme_constant_override("outline_size", 12)

		for lbl in badge_labels:
			lbl.add_theme_font_size_override("font_size", 46)
			lbl.add_theme_constant_override("outline_size", 6)
		for lbl in sub_titles:
			lbl.add_theme_font_size_override("font_size", 42)
			lbl.add_theme_constant_override("outline_size", 4)
		for lbl in pts_labels:
			lbl.add_theme_font_size_override("font_size", 40)
			lbl.add_theme_constant_override("outline_size", 4)
		for lbl in body_labels:
			lbl.add_theme_font_size_override("font_size", 36)
		for ic in bug_icons:
			ic.custom_minimum_size = Vector2(92, 92)

		tutorial_button.add_theme_font_size_override("font_size", 48)
		tutorial_button.custom_minimum_size = Vector2(280, 118)
		back_button.add_theme_font_size_override("font_size", 48)
		back_button.custom_minimum_size = Vector2(240, 118)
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

		mosquitos_grid.columns = 2
		mosquitos_grid.add_theme_constant_override("h_separation", 12)
		mosquitos_grid.add_theme_constant_override("v_separation", 12)
		button_grid.columns = 2
		button_grid.add_theme_constant_override("h_separation", 16)

		heading_label.add_theme_font_size_override("font_size", 54)
		heading_label.add_theme_constant_override("outline_size", 9)

		for lbl in badge_labels:
			lbl.add_theme_font_size_override("font_size", 28)
			lbl.add_theme_constant_override("outline_size", 4)
		for lbl in sub_titles:
			lbl.add_theme_font_size_override("font_size", 24)
			lbl.add_theme_constant_override("outline_size", 3)
		for lbl in pts_labels:
			lbl.add_theme_font_size_override("font_size", 22)
			lbl.add_theme_constant_override("outline_size", 3)
		for lbl in body_labels:
			lbl.add_theme_font_size_override("font_size", 19)
		for ic in bug_icons:
			ic.custom_minimum_size = Vector2(58, 58)

		tutorial_button.add_theme_font_size_override("font_size", 32)
		tutorial_button.custom_minimum_size = Vector2(260, 72)
		back_button.add_theme_font_size_override("font_size", 32)
		back_button.custom_minimum_size = Vector2(260, 72)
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
		body_vbox.add_theme_constant_override("separation", 10)

		footer_margin.add_theme_constant_override("margin_left", 22)
		footer_margin.add_theme_constant_override("margin_right", 22)
		footer_margin.add_theme_constant_override("margin_top", 10)
		footer_margin.add_theme_constant_override("margin_bottom", 12)

		mosquitos_grid.columns = 2
		mosquitos_grid.add_theme_constant_override("h_separation", 12)
		mosquitos_grid.add_theme_constant_override("v_separation", 10)
		button_grid.columns = 2
		button_grid.add_theme_constant_override("h_separation", 16)

		heading_label.add_theme_font_size_override("font_size", 46)
		heading_label.add_theme_constant_override("outline_size", 9)

		for lbl in badge_labels:
			lbl.add_theme_font_size_override("font_size", 23)
			lbl.add_theme_constant_override("outline_size", 4)
		for lbl in sub_titles:
			lbl.add_theme_font_size_override("font_size", 20)
			lbl.add_theme_constant_override("outline_size", 3)
		for lbl in pts_labels:
			lbl.add_theme_font_size_override("font_size", 19)
			lbl.add_theme_constant_override("outline_size", 3)
		for lbl in body_labels:
			lbl.add_theme_font_size_override("font_size", 15)
		for ic in bug_icons:
			ic.custom_minimum_size = Vector2(52, 52)

		tutorial_button.add_theme_font_size_override("font_size", 26)
		tutorial_button.custom_minimum_size = Vector2(240, 54)
		back_button.add_theme_font_size_override("font_size", 26)
		back_button.custom_minimum_size = Vector2(240, 54)


func _refresh_ui() -> void:
	heading_label.text = GameState.tr_text("guide_title")

	controls_badge_lbl.text = GameState.tr_text("guide_sec_controls")
	ar_title.text = GameState.tr_text("guide_ctrl_ar_title")
	ar_body.text = GameState.tr_text("guide_ctrl_ar_body")
	room_title.text = GameState.tr_text("guide_ctrl_room_title")
	room_body.text = GameState.tr_text("guide_ctrl_room_body")

	mosquitos_badge_lbl.text = GameState.tr_text("guide_sec_mosquitos")
	std_name.text = GameState.tr_text("mosquito_standard")
	std_pts.text = GameState.tr_text("guide_bug_std_pts")
	std_desc.text = GameState.tr_text("guide_bug_std_desc")

	spd_name.text = GameState.tr_text("mosquito_speedster")
	spd_pts.text = GameState.tr_text("guide_bug_spd_pts")
	spd_desc.text = GameState.tr_text("guide_bug_spd_desc")

	arm_name.text = GameState.tr_text("mosquito_armored")
	arm_pts.text = GameState.tr_text("guide_bug_arm_pts")
	arm_desc.text = GameState.tr_text("guide_bug_arm_desc")

	gld_name.text = GameState.tr_text("mosquito_golden")
	gld_pts.text = GameState.tr_text("guide_bug_gld_pts")
	gld_desc.text = GameState.tr_text("guide_bug_gld_desc")

	modes_badge_lbl.text = GameState.tr_text("guide_sec_modes")
	timed_title.text = GameState.tr_text("guide_mode_timed_title")
	timed_body.text = GameState.tr_text("guide_mode_timed_body")
	ta_title.text = GameState.tr_text("guide_mode_ta_title")
	ta_body.text = GameState.tr_text("guide_mode_ta_body")

	tutorial_button.text = GameState.tr_text("start_tutorial")
	back_button.text = GameState.tr_text("back")

	GameState.apply_colored_button_style(
		tutorial_button,
		Color(0.22, 0.84, 0.40, 1.0),
		Color(0.32, 0.92, 0.50, 1.0),
		Color(0.16, 0.68, 0.32, 1.0),
		Color(0.05, 0.07, 0.08, 1.0)
	)


func _on_tutorial_pressed() -> void:
	AudioManager.play_sfx("shoot", -3.0, 0.05)
	GameState.is_tutorial_mode = true
	get_tree().change_scene_to_file("res://scenes/game_arena.tscn")


func _on_back_pressed() -> void:
	AudioManager.play_sfx("tick", -4.0, 0.05)
	var target := GameState.guide_return_scene
	if target.is_empty() or not ResourceLoader.exists(target):
		target = "res://scenes/title_screen.tscn"
	get_tree().change_scene_to_file(target)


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
