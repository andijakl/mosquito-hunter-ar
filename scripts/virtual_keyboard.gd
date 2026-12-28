extends CanvasLayer
class_name VirtualKeyboardOverlay

signal confirmed(new_text: String)
signal cancelled

const MAX_LENGTH := 16

@onready var dim_rect: ColorRect = $Root/Dim
@onready var margin: MarginContainer = $Root/Margin
@onready var card: PanelContainer = $Root/Margin/CenterBox/Card
@onready var header_margin: MarginContainer = $Root/Margin/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin
@onready var title_label: Label = $Root/Margin/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin/TitleLabel
@onready var body_margin: MarginContainer = $Root/Margin/CenterBox/Card/RootVBox/BodyMargin
@onready var body_vbox: VBoxContainer = $Root/Margin/CenterBox/Card/RootVBox/BodyMargin/VBox
@onready var preview_panel: PanelContainer = $Root/Margin/CenterBox/Card/RootVBox/BodyMargin/VBox/PreviewPanel
@onready var preview_label: Label = $Root/Margin/CenterBox/Card/RootVBox/BodyMargin/VBox/PreviewPanel/PreviewHBox/PreviewLabel
@onready var count_label: Label = $Root/Margin/CenterBox/Card/RootVBox/BodyMargin/VBox/PreviewPanel/PreviewHBox/CountLabel
@onready var rows_vbox: VBoxContainer = $Root/Margin/CenterBox/Card/RootVBox/BodyMargin/VBox/RowsVBox

var _current_text: String = ""
var _cursor_timer: float = 0.0
var _cursor_visible: bool = true
var _is_open: bool = false

var _letter_buttons: Array[Button] = []
var _accent_buttons: Array[Button] = []
var _backspace_btn: Button
var _clear_btn: Button
var _space_btn: Button
var _cancel_btn: Button
var _done_btn: Button
var _row_containers: Array[HBoxContainer] = []
var _z_or_y_top_btn: Button
var _y_or_z_bot_btn: Button


func _ready() -> void:
	visible = false
	$Root.theme = GameState.get_comic_theme()
	_style_preview_panel()
	_build_keyboard_rows()
	_apply_responsive_layout()
	_refresh_labels()
	get_viewport().size_changed.connect(_on_viewport_resized)
	GameState.settings_changed.connect(_refresh_labels)


func _process(delta: float) -> void:
	if not _is_open:
		return
	_cursor_timer += delta
	if _cursor_timer >= 0.52:
		_cursor_timer = 0.0
		_cursor_visible = not _cursor_visible
		_update_preview_display()


func open(initial_text: String) -> void:
	_current_text = initial_text.strip_edges()
	if _current_text.length() > MAX_LENGTH:
		_current_text = _current_text.substr(0, MAX_LENGTH)
	_cursor_timer = 0.0
	_cursor_visible = true
	_is_open = true
	_refresh_labels()
	_apply_responsive_layout()
	_update_preview_display()
	visible = true


func close() -> void:
	_is_open = false
	visible = false


func is_open() -> bool:
	return _is_open


func _style_preview_panel() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.09, 0.13, 0.99)
	sb.border_color = Color(1.0, 0.85, 0.16, 1.0)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0.02, 0.03, 0.05, 0.90)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(3, 4)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	preview_panel.add_theme_stylebox_override("panel", sb)


func _build_keyboard_rows() -> void:
	for child in rows_vbox.get_children():
		child.queue_free()
	_letter_buttons.clear()
	_accent_buttons.clear()
	_row_containers.clear()

	# Row 1: Numbers 1-0
	var row1 := _create_row()
	var row1_chars: Array[String] = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
	for ch in row1_chars:
		var btn := _create_key_button(ch, false)
		btn.pressed.connect(_on_char_pressed.bind(ch))
		row1.add_child(btn)
		_letter_buttons.append(btn)

	# Row 2: Q W E R T Z/Y U I O P Ü
	var row2 := _create_row()
	var row2_chars: Array[String] = ["Q", "W", "E", "R", "T", "Z", "U", "I", "O", "P", "Ü"]
	for ch in row2_chars:
		var is_umlaut: bool = (ch == "Ü")
		var btn := _create_key_button(ch, is_umlaut)
		if ch == "Z":
			_z_or_y_top_btn = btn
			btn.pressed.connect(_on_z_or_y_top_pressed)
		else:
			btn.pressed.connect(_on_char_pressed.bind(ch))
		row2.add_child(btn)
		if is_umlaut:
			_accent_buttons.append(btn)
		else:
			_letter_buttons.append(btn)

	# Row 3: A S D F G H J K L Ö Ä
	var row3 := _create_row()
	var row3_chars: Array[String] = ["A", "S", "D", "F", "G", "H", "J", "K", "L", "Ö", "Ä"]
	for ch in row3_chars:
		var is_umlaut: bool = (ch == "Ö" or ch == "Ä")
		var btn := _create_key_button(ch, is_umlaut)
		btn.pressed.connect(_on_char_pressed.bind(ch))
		row3.add_child(btn)
		if is_umlaut:
			_accent_buttons.append(btn)
		else:
			_letter_buttons.append(btn)

	# Row 4: Y/Z X C V B N M - [Backspace]
	var row4 := _create_row()
	var row4_chars: Array[String] = ["Y", "X", "C", "V", "B", "N", "M", "-"]
	for ch in row4_chars:
		var is_sym: bool = (ch == "-")
		var btn := _create_key_button(ch, is_sym)
		if ch == "Y":
			_y_or_z_bot_btn = btn
			btn.pressed.connect(_on_y_or_z_bot_pressed)
		else:
			btn.pressed.connect(_on_char_pressed.bind(ch))
		row4.add_child(btn)
		if is_sym:
			_accent_buttons.append(btn)
		else:
			_letter_buttons.append(btn)

	_backspace_btn = Button.new()
	_backspace_btn.text = "⌫"
	_backspace_btn.focus_mode = Control.FOCUS_NONE
	_backspace_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_backspace_btn.size_flags_stretch_ratio = 2.0
	_backspace_btn.pressed.connect(_on_backspace_pressed)
	_apply_key_style(
		_backspace_btn,
		Color(0.92, 0.44, 0.12, 1.0),
		Color(1.0, 0.54, 0.20, 1.0),
		Color(0.76, 0.34, 0.08, 1.0),
		Color(1.0, 0.98, 0.94, 1.0)
	)
	row4.add_child(_backspace_btn)

	# Row 5: Action buttons (Clear, Space, Cancel, Done)
	var row5 := _create_row()

	_clear_btn = Button.new()
	_clear_btn.focus_mode = Control.FOCUS_NONE
	_clear_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clear_btn.size_flags_stretch_ratio = 1.25
	_clear_btn.pressed.connect(_on_clear_pressed)
	_apply_key_style(
		_clear_btn,
		Color(0.76, 0.22, 0.18, 1.0),
		Color(0.88, 0.30, 0.24, 1.0),
		Color(0.60, 0.15, 0.12, 1.0),
		Color(1.0, 0.97, 0.94, 1.0)
	)
	row5.add_child(_clear_btn)

	_space_btn = Button.new()
	_space_btn.focus_mode = Control.FOCUS_NONE
	_space_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_space_btn.size_flags_stretch_ratio = 2.1
	_space_btn.pressed.connect(_on_char_pressed.bind(" "))
	_apply_key_style(
		_space_btn,
		Color(0.12, 0.43, 0.53, 1.0),
		Color(0.18, 0.54, 0.65, 1.0),
		Color(0.08, 0.32, 0.40, 1.0),
		Color(1.0, 0.97, 0.88, 1.0)
	)
	row5.add_child(_space_btn)

	_cancel_btn = Button.new()
	_cancel_btn.focus_mode = Control.FOCUS_NONE
	_cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel_btn.size_flags_stretch_ratio = 1.35
	_cancel_btn.pressed.connect(_on_cancel_pressed)
	_apply_key_style(
		_cancel_btn,
		Color(0.20, 0.28, 0.36, 1.0),
		Color(0.28, 0.38, 0.48, 1.0),
		Color(0.14, 0.20, 0.27, 1.0),
		Color(0.90, 0.94, 0.98, 1.0)
	)
	row5.add_child(_cancel_btn)

	_done_btn = Button.new()
	_done_btn.focus_mode = Control.FOCUS_NONE
	_done_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_done_btn.size_flags_stretch_ratio = 1.65
	_done_btn.pressed.connect(_on_done_pressed)
	_apply_key_style(
		_done_btn,
		Color(1.0, 0.82, 0.14, 1.0),
		Color(1.0, 0.90, 0.32, 1.0),
		Color(0.90, 0.64, 0.08, 1.0),
		Color(0.05, 0.06, 0.08, 1.0)
	)
	row5.add_child(_done_btn)


func _create_row() -> HBoxContainer:
	var hbox := HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 6)
	rows_vbox.add_child(hbox)
	_row_containers.append(hbox)
	return hbox


func _create_key_button(label_text: String, is_accent: bool) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.focus_mode = Control.FOCUS_NONE
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if is_accent:
		_apply_key_style(
			btn,
			Color(0.11, 0.35, 0.45, 1.0),
			Color(0.18, 0.48, 0.60, 1.0),
			Color(0.08, 0.25, 0.33, 1.0),
			Color(1.0, 0.96, 0.82, 1.0)
		)
	else:
		_apply_key_style(
			btn,
			Color(0.16, 0.24, 0.33, 1.0),
			Color(0.24, 0.35, 0.46, 1.0),
			Color(1.0, 0.82, 0.14, 1.0),
			Color(0.96, 0.98, 1.0, 1.0)
		)
	return btn


func _make_key_stylebox(bg: Color, shadow_y: float, pressed: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.04, 0.05, 0.07, 1.0)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.02, 0.03, 0.05, 0.92)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(2.0 if not pressed else 1.0, shadow_y)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 8 if pressed else 6
	sb.content_margin_bottom = 4 if pressed else 6
	return sb


func _apply_key_style(btn: Button, normal_bg: Color, hover_bg: Color, pressed_bg: Color, font_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_key_stylebox(normal_bg, 4.0, false))
	btn.add_theme_stylebox_override("hover", _make_key_stylebox(hover_bg, 4.5, false))
	btn.add_theme_stylebox_override("focus", _make_key_stylebox(hover_bg, 4.5, false))
	btn.add_theme_stylebox_override("pressed", _make_key_stylebox(pressed_bg, 1.5, true))
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col)
	btn.add_theme_color_override("font_pressed_color", Color(0.05, 0.06, 0.08, 1.0) if pressed_bg.get_luminance() > 0.5 else font_col)
	var is_light := font_col.get_luminance() > 0.5
	btn.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 0.96) if is_light else Color(1.0, 0.98, 0.88, 0.55))
	btn.add_theme_constant_override("outline_size", 3 if is_light else 2)


func _on_viewport_resized() -> void:
	if not is_inside_tree():
		return
	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var mode := GameState.get_ui_layout_mode(vp)
	var is_portrait := (mode == GameState.UI_MODE_PORTRAIT)
	var is_touch_land := (mode == GameState.UI_MODE_TOUCH_LANDSCAPE)
	var display_font := GameState.get_display_font()
	var body_font := GameState.get_body_font()

	title_label.add_theme_font_override("font", display_font)
	preview_label.add_theme_font_override("font", body_font)
	count_label.add_theme_font_override("font", display_font)

	var key_h := 50.0
	var key_font_sz := 24
	var action_font_sz := 22
	var row_sep := 8
	var key_sep := 6

	if is_portrait:
		margin.add_theme_constant_override("margin_left", 16)
		margin.add_theme_constant_override("margin_right", 16)
		margin.add_theme_constant_override("margin_top", 24)
		margin.add_theme_constant_override("margin_bottom", 24)
		card.custom_minimum_size = Vector2(clampf(vp.x - 32.0, 660.0, 1248.0), 0)
		header_margin.add_theme_constant_override("margin_left", 36)
		header_margin.add_theme_constant_override("margin_right", 36)
		header_margin.add_theme_constant_override("margin_top", 14)
		header_margin.add_theme_constant_override("margin_bottom", 20)
		body_margin.add_theme_constant_override("margin_left", 18)
		body_margin.add_theme_constant_override("margin_right", 18)
		body_margin.add_theme_constant_override("margin_top", 16)
		body_margin.add_theme_constant_override("margin_bottom", 20)
		body_vbox.add_theme_constant_override("separation", 18)

		title_label.add_theme_font_size_override("font_size", 68)
		title_label.add_theme_constant_override("outline_size", 10)
		preview_label.add_theme_font_size_override("font_size", 50)
		preview_panel.custom_minimum_size = Vector2(0, 104)
		count_label.add_theme_font_size_override("font_size", 36)

		key_h = 114.0
		key_font_sz = 44
		action_font_sz = 38
		row_sep = 12
		key_sep = 8
	elif is_touch_land:
		margin.add_theme_constant_override("margin_left", 20)
		margin.add_theme_constant_override("margin_right", 20)
		margin.add_theme_constant_override("margin_top", 12)
		margin.add_theme_constant_override("margin_bottom", 12)
		card.custom_minimum_size = Vector2(clampf(vp.x - 48.0, 740.0, 1020.0), 0)
		header_margin.add_theme_constant_override("margin_left", 36)
		header_margin.add_theme_constant_override("margin_right", 36)
		header_margin.add_theme_constant_override("margin_top", 8)
		header_margin.add_theme_constant_override("margin_bottom", 12)
		body_margin.add_theme_constant_override("margin_left", 18)
		body_margin.add_theme_constant_override("margin_right", 18)
		body_margin.add_theme_constant_override("margin_top", 10)
		body_margin.add_theme_constant_override("margin_bottom", 14)
		body_vbox.add_theme_constant_override("separation", 10)

		title_label.add_theme_font_size_override("font_size", 42)
		title_label.add_theme_constant_override("outline_size", 7)
		preview_label.add_theme_font_size_override("font_size", 30)
		preview_panel.custom_minimum_size = Vector2(0, 60)
		count_label.add_theme_font_size_override("font_size", 24)

		key_h = 56.0
		key_font_sz = 26
		action_font_sz = 24
		row_sep = 8
		key_sep = 6
	else:
		margin.add_theme_constant_override("margin_left", 24)
		margin.add_theme_constant_override("margin_right", 24)
		margin.add_theme_constant_override("margin_top", 16)
		margin.add_theme_constant_override("margin_bottom", 16)
		card.custom_minimum_size = Vector2(clampf(vp.x - 80.0, 720.0, 880.0), 0)
		header_margin.add_theme_constant_override("margin_left", 36)
		header_margin.add_theme_constant_override("margin_right", 36)
		header_margin.add_theme_constant_override("margin_top", 8)
		header_margin.add_theme_constant_override("margin_bottom", 12)
		body_margin.add_theme_constant_override("margin_left", 20)
		body_margin.add_theme_constant_override("margin_right", 20)
		body_margin.add_theme_constant_override("margin_top", 12)
		body_margin.add_theme_constant_override("margin_bottom", 16)
		body_vbox.add_theme_constant_override("separation", 12)

		title_label.add_theme_font_size_override("font_size", 42)
		title_label.add_theme_constant_override("outline_size", 7)
		preview_label.add_theme_font_size_override("font_size", 28)
		preview_panel.custom_minimum_size = Vector2(0, 56)
		count_label.add_theme_font_size_override("font_size", 22)

		key_h = 52.0
		key_font_sz = 24
		action_font_sz = 22
		row_sep = 8
		key_sep = 6

	rows_vbox.add_theme_constant_override("separation", row_sep)
	for rc in _row_containers:
		rc.add_theme_constant_override("separation", key_sep)

	for btn in _letter_buttons:
		btn.add_theme_font_override("font", display_font)
		btn.add_theme_font_size_override("font_size", key_font_sz)
		btn.custom_minimum_size = Vector2(0, key_h)
	for btn in _accent_buttons:
		btn.add_theme_font_override("font", display_font)
		btn.add_theme_font_size_override("font_size", key_font_sz)
		btn.custom_minimum_size = Vector2(0, key_h)

	if _backspace_btn != null:
		_backspace_btn.add_theme_font_override("font", body_font)
		_backspace_btn.add_theme_font_size_override("font_size", key_font_sz + 4)
		_backspace_btn.custom_minimum_size = Vector2(0, key_h)

	var action_h := key_h * (1.06 if is_portrait else 1.04)
	for ab in [_clear_btn, _space_btn, _cancel_btn, _done_btn]:
		if ab != null:
			ab.add_theme_font_override("font", display_font)
			ab.add_theme_font_size_override("font_size", action_font_sz)
			ab.custom_minimum_size = Vector2(0, action_h)


func _refresh_labels() -> void:
	if not is_inside_tree():
		return
	title_label.text = GameState.tr_text("kb_title")
	if _clear_btn != null:
		_clear_btn.text = GameState.tr_text("kb_clear")
	if _space_btn != null:
		_space_btn.text = GameState.tr_text("kb_space")
	if _cancel_btn != null:
		_cancel_btn.text = GameState.tr_text("kb_cancel")
	if _done_btn != null:
		_done_btn.text = GameState.tr_text("kb_done")
	# Switch between QWERTZ (German) and QWERTY (English)
	var is_de := (GameState.language == "de")
	if _z_or_y_top_btn != null:
		_z_or_y_top_btn.text = "Z" if is_de else "Y"
	if _y_or_z_bot_btn != null:
		_y_or_z_bot_btn.text = "Y" if is_de else "Z"
	_update_preview_display()


func _update_preview_display() -> void:
	var cursor := "_" if _cursor_visible else " "
	if _current_text.is_empty():
		var placeholder := GameState.tr_text("player_name_placeholder")
		preview_label.text = placeholder + cursor
		preview_label.add_theme_color_override("font_color", Color(0.56, 0.66, 0.74, 0.85))
	else:
		preview_label.text = _current_text + cursor
		preview_label.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0, 1.0))
	count_label.text = "%d / %d" % [_current_text.length(), MAX_LENGTH]
	if _current_text.length() >= MAX_LENGTH:
		count_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.22, 1.0))
	else:
		count_label.add_theme_color_override("font_color", Color(0.62, 0.76, 0.86, 0.95))


func _append_char(ch: String) -> void:
	if _current_text.length() >= MAX_LENGTH:
		AudioManager.play_sfx("miss", -10.0, 0.04)
		return
	if ch == " " and _current_text.is_empty():
		return
	_current_text += ch
	_cursor_timer = 0.0
	_cursor_visible = true
	AudioManager.play_sfx("tick", -6.0, 0.08)
	_update_preview_display()


func _on_char_pressed(ch: String) -> void:
	_append_char(ch)


func _on_z_or_y_top_pressed() -> void:
	_append_char("Z" if GameState.language == "de" else "Y")


func _on_y_or_z_bot_pressed() -> void:
	_append_char("Y" if GameState.language == "de" else "Z")


func _on_backspace_pressed() -> void:
	if _current_text.is_empty():
		return
	_current_text = _current_text.substr(0, _current_text.length() - 1)
	_cursor_timer = 0.0
	_cursor_visible = true
	AudioManager.play_sfx("tick", -7.0, 0.05)
	_update_preview_display()


func _on_clear_pressed() -> void:
	if _current_text.is_empty():
		return
	_current_text = ""
	_cursor_timer = 0.0
	_cursor_visible = true
	AudioManager.play_sfx("tick", -5.0, 0.04)
	_update_preview_display()


func _on_done_pressed() -> void:
	AudioManager.play_sfx("hit_standard", -5.0, 0.04)
	var final_name := _current_text.strip_edges()
	close()
	confirmed.emit(final_name)


func _on_cancel_pressed() -> void:
	AudioManager.play_sfx("tick", -5.0, 0.04)
	close()
	cancelled.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed:
			return
		if ke.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_on_cancel_pressed()
			return
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			_on_done_pressed()
			return
		if ke.keycode == KEY_BACKSPACE:
			get_viewport().set_input_as_handled()
			_on_backspace_pressed()
			return
		if ke.unicode >= 32:
			var ch := String.chr(ke.unicode).to_upper()
			if ch in ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z", "Ä", "Ö", "Ü", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", " ", "-"]:
				get_viewport().set_input_as_handled()
				_append_char(ch)
