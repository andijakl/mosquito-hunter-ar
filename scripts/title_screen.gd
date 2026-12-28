extends Control

@onready var panorama_a: Sprite2D = $Backdrop/PanoramaA
@onready var panorama_b: Sprite2D = $Backdrop/PanoramaB
@onready var demo_mosquito_1: MosquitoEntity = $DemoLayer/DemoMosquito1
@onready var demo_mosquito_2: MosquitoEntity = $DemoLayer/DemoMosquito2
@onready var ui_margin: MarginContainer = $UI/Margin
@onready var top_bar: HBoxContainer = $UI/Margin/TopBar
@onready var settings_top_btn: Button = $UI/Margin/TopBar/SettingsTopButton
@onready var card: PanelContainer = $UI/Margin/Scroll/CenterBox/Card
@onready var header_margin: MarginContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin
@onready var header_row: HBoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin/HeaderRow
@onready var logo_icon: TextureRect = $UI/Margin/Scroll/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin/HeaderRow/LogoIcon
@onready var title_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin/HeaderRow/TitleLabel
@onready var body_margin: MarginContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin
@onready var body_vbox: VBoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox
@onready var subtitle_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/SubtitleLabel
@onready var diff_section: VBoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/DiffSection
@onready var diff_grid: GridContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/DiffSection/DiffGrid
@onready var easy_btn: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/DiffSection/DiffGrid/EasyButton
@onready var normal_btn: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/DiffSection/DiffGrid/NormalButton
@onready var hard_btn: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/DiffSection/DiffGrid/HardButton
@onready var time_attack_btn: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/DiffSection/DiffGrid/TimeAttackButton
@onready var diff_desc_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/DiffSection/DiffDescLabel
@onready var leaderboard_title: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LeaderboardBadge/LeaderboardTitle
@onready var sort_row: HBoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LeaderboardPanel/LeaderboardVBox/SortRow
@onready var sort_primary_btn: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LeaderboardPanel/LeaderboardVBox/SortRow/SortPrimaryButton
@onready var sort_hits_btn: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LeaderboardPanel/LeaderboardVBox/SortRow/SortHitsButton
@onready var sort_acc_btn: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LeaderboardPanel/LeaderboardVBox/SortRow/SortAccButton
@onready var leaderboard_list: VBoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LeaderboardPanel/LeaderboardVBox/LeaderboardList
@onready var action_vbox: VBoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ActionVBox
@onready var start_button: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ActionVBox/StartButton
@onready var secondary_grid: GridContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ActionVBox/SecondaryGrid
@onready var tutorial_button: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ActionVBox/SecondaryGrid/TutorialButton
@onready var guide_button: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ActionVBox/SecondaryGrid/GuideButton
@onready var settings_button: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ActionVBox/SecondaryGrid/SettingsButton

var _pan_yaw: float = 0.0
var _last_ui_mode: int = -1
var _sort_mode: String = GameState.SORT_PRIMARY


func _ready() -> void:
	PillowfortGamepad.clear_controls()
	GameState.is_tutorial_mode = false
	ui_margin.theme = GameState.get_comic_theme()
	_apply_responsive_layout()
	_refresh_ui()

	AudioManager.set_bgm_for_difficulty(GameState.difficulty)

	if demo_mosquito_1 != null:
		demo_mosquito_1.place_in_front(0.0, -0.32, -0.1, 1.05)
	if demo_mosquito_2 != null:
		demo_mosquito_2.place_in_front(0.0, 0.35, 0.06, 0.92)

	start_button.pressed.connect(_on_start_pressed)
	tutorial_button.pressed.connect(_on_tutorial_pressed)
	guide_button.pressed.connect(_on_guide_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	settings_top_btn.pressed.connect(_on_settings_pressed)
	top_bar.move_to_front() # Otherwise, the scroll area covers the button and catches all taps
	easy_btn.pressed.connect(_on_diff_selected.bind(GameState.DIFF_EASY))
	normal_btn.pressed.connect(_on_diff_selected.bind(GameState.DIFF_NORMAL))
	hard_btn.pressed.connect(_on_diff_selected.bind(GameState.DIFF_HARD))
	time_attack_btn.pressed.connect(_on_diff_selected.bind(GameState.DIFF_TIME_ATTACK))
	sort_primary_btn.pressed.connect(_on_sort_selected.bind(GameState.SORT_PRIMARY))
	sort_hits_btn.pressed.connect(_on_sort_selected.bind(GameState.SORT_HITS))
	sort_acc_btn.pressed.connect(_on_sort_selected.bind(GameState.SORT_ACCURACY))

	GameState.high_scores_loaded.connect(_refresh_ui)
	GameState.settings_changed.connect(_refresh_ui)
	get_viewport().size_changed.connect(_on_viewport_resized)


func _on_viewport_resized() -> void:
	if not is_inside_tree():
		return
	_apply_responsive_layout()
	_populate_leaderboard()


func _apply_responsive_layout() -> void:
	var vp := get_viewport_rect().size
	var mode := GameState.get_ui_layout_mode(vp)
	_last_ui_mode = mode
	var is_portrait := (mode == GameState.UI_MODE_PORTRAIT)
	var is_touch_land := (mode == GameState.UI_MODE_TOUCH_LANDSCAPE)

	var display_font := GameState.get_display_font()
	var body_font := GameState.get_body_font()

	if is_portrait:
		ui_margin.add_theme_constant_override("margin_left", 24)
		ui_margin.add_theme_constant_override("margin_right", 24)
		ui_margin.add_theme_constant_override("margin_top", 24)
		ui_margin.add_theme_constant_override("margin_bottom", 24)

		var target_w := clampf(vp.x - 48.0, 620.0, 1232.0)
		card.custom_minimum_size = Vector2(target_w, 0)
		top_bar.visible = false

		header_margin.add_theme_constant_override("margin_left", 52)
		header_margin.add_theme_constant_override("margin_right", 52)
		header_margin.add_theme_constant_override("margin_top", 18)
		header_margin.add_theme_constant_override("margin_bottom", 28)
		header_row.add_theme_constant_override("separation", 22)
		logo_icon.custom_minimum_size = Vector2(88, 88)

		body_margin.add_theme_constant_override("margin_left", 30)
		body_margin.add_theme_constant_override("margin_right", 30)
		body_margin.add_theme_constant_override("margin_top", 22)
		body_margin.add_theme_constant_override("margin_bottom", 28)
		body_vbox.add_theme_constant_override("separation", 20)
		diff_section.add_theme_constant_override("separation", 14)

		diff_grid.columns = 2
		diff_grid.add_theme_constant_override("h_separation", 16)
		diff_grid.add_theme_constant_override("v_separation", 16)

		action_vbox.add_theme_constant_override("separation", 18)
		secondary_grid.columns = 1
		secondary_grid.add_theme_constant_override("v_separation", 16)

		leaderboard_list.add_theme_constant_override("separation", 10)

		title_label.add_theme_font_override("font", display_font)
		title_label.add_theme_font_size_override("font_size", 86)
		title_label.add_theme_constant_override("outline_size", 12)

		subtitle_label.add_theme_font_override("font", body_font)
		subtitle_label.add_theme_font_size_override("font_size", 44)
		subtitle_label.add_theme_constant_override("outline_size", 4)

		diff_desc_label.add_theme_font_override("font", body_font)
		diff_desc_label.add_theme_font_size_override("font_size", 40)
		diff_desc_label.add_theme_constant_override("outline_size", 4)

		leaderboard_title.add_theme_font_override("font", display_font)
		leaderboard_title.add_theme_font_size_override("font_size", 48)
		leaderboard_title.add_theme_constant_override("outline_size", 6)

		for db in [easy_btn, normal_btn, hard_btn, time_attack_btn]:
			db.add_theme_font_size_override("font_size", 48)
			db.custom_minimum_size = Vector2(240, 122)

		start_button.add_theme_font_size_override("font_size", 58)
		start_button.custom_minimum_size = Vector2(360, 136)
		for sb in [tutorial_button, guide_button, settings_button]:
			sb.add_theme_font_size_override("font_size", 46)
			sb.custom_minimum_size = Vector2(360, 114)
		sort_row.add_theme_constant_override("separation", 12)
		for sbtn in [sort_primary_btn, sort_hits_btn, sort_acc_btn]:
			sbtn.add_theme_font_size_override("font_size", 32)
		sort_primary_btn.custom_minimum_size = Vector2(180, 66)
		sort_hits_btn.custom_minimum_size = Vector2(140, 66)
		sort_acc_btn.custom_minimum_size = Vector2(140, 66)
	elif is_touch_land:
		ui_margin.add_theme_constant_override("margin_left", 20)
		ui_margin.add_theme_constant_override("margin_right", 20)
		ui_margin.add_theme_constant_override("margin_top", 12)
		ui_margin.add_theme_constant_override("margin_bottom", 12)

		var target_w := clampf(vp.x - 44.0, 740.0, 1020.0)
		card.custom_minimum_size = Vector2(target_w, 0)
		top_bar.visible = (vp.x >= target_w + 380.0)

		header_margin.add_theme_constant_override("margin_left", 48)
		header_margin.add_theme_constant_override("margin_right", 48)
		header_margin.add_theme_constant_override("margin_top", 8)
		header_margin.add_theme_constant_override("margin_bottom", 16)
		header_row.add_theme_constant_override("separation", 16)
		logo_icon.custom_minimum_size = Vector2(62, 62)

		body_margin.add_theme_constant_override("margin_left", 22)
		body_margin.add_theme_constant_override("margin_right", 22)
		body_margin.add_theme_constant_override("margin_top", 10)
		body_margin.add_theme_constant_override("margin_bottom", 12)
		body_vbox.add_theme_constant_override("separation", 8)
		diff_section.add_theme_constant_override("separation", 6)

		diff_grid.columns = 4
		diff_grid.add_theme_constant_override("h_separation", 10)
		diff_grid.add_theme_constant_override("v_separation", 8)

		action_vbox.add_theme_constant_override("separation", 10)
		secondary_grid.columns = 3
		secondary_grid.add_theme_constant_override("h_separation", 12)

		leaderboard_list.add_theme_constant_override("separation", 5)

		title_label.add_theme_font_override("font", display_font)
		title_label.add_theme_font_size_override("font_size", 58)
		title_label.add_theme_constant_override("outline_size", 9)

		subtitle_label.add_theme_font_override("font", body_font)
		subtitle_label.add_theme_font_size_override("font_size", 22)
		subtitle_label.add_theme_constant_override("outline_size", 2)

		diff_desc_label.add_theme_font_override("font", body_font)
		diff_desc_label.add_theme_font_size_override("font_size", 20)
		diff_desc_label.add_theme_constant_override("outline_size", 2)

		leaderboard_title.add_theme_font_override("font", display_font)
		leaderboard_title.add_theme_font_size_override("font_size", 27)
		leaderboard_title.add_theme_constant_override("outline_size", 4)

		for db in [easy_btn, normal_btn, hard_btn, time_attack_btn]:
			db.add_theme_font_size_override("font_size", 26)
			db.custom_minimum_size = Vector2(150, 58)
		time_attack_btn.custom_minimum_size = Vector2(170, 58)

		start_button.add_theme_font_size_override("font_size", 34)
		start_button.custom_minimum_size = Vector2(280, 64)
		for sb in [tutorial_button, guide_button, settings_button]:
			sb.add_theme_font_size_override("font_size", 26)
			sb.custom_minimum_size = Vector2(180, 58)
		settings_top_btn.add_theme_font_size_override("font_size", 24)
		settings_top_btn.custom_minimum_size = Vector2(180, 56)
		sort_row.add_theme_constant_override("separation", 8)
		for sbtn in [sort_primary_btn, sort_hits_btn, sort_acc_btn]:
			sbtn.add_theme_font_size_override("font_size", 20)
		sort_primary_btn.custom_minimum_size = Vector2(114, 42)
		sort_hits_btn.custom_minimum_size = Vector2(88, 42)
		sort_acc_btn.custom_minimum_size = Vector2(88, 42)
	else:
		ui_margin.add_theme_constant_override("margin_left", 20)
		ui_margin.add_theme_constant_override("margin_right", 20)
		ui_margin.add_theme_constant_override("margin_top", 10)
		ui_margin.add_theme_constant_override("margin_bottom", 10)

		var target_w := clampf(vp.x - 64.0, 660.0, 760.0)
		card.custom_minimum_size = Vector2(target_w, 0)
		top_bar.visible = (vp.x >= target_w + 360.0)

		header_margin.add_theme_constant_override("margin_left", 48)
		header_margin.add_theme_constant_override("margin_right", 48)
		header_margin.add_theme_constant_override("margin_top", 2)
		header_margin.add_theme_constant_override("margin_bottom", 8)
		header_row.add_theme_constant_override("separation", 14)
		logo_icon.custom_minimum_size = Vector2(44, 44)

		body_margin.add_theme_constant_override("margin_left", 22)
		body_margin.add_theme_constant_override("margin_right", 22)
		body_margin.add_theme_constant_override("margin_top", 4)
		body_margin.add_theme_constant_override("margin_bottom", 6)
		body_vbox.add_theme_constant_override("separation", 3)
		diff_section.add_theme_constant_override("separation", 2)

		diff_grid.columns = 4
		diff_grid.add_theme_constant_override("h_separation", 10)
		diff_grid.add_theme_constant_override("v_separation", 4)

		action_vbox.add_theme_constant_override("separation", 5)
		secondary_grid.columns = 3
		secondary_grid.add_theme_constant_override("h_separation", 12)

		leaderboard_list.add_theme_constant_override("separation", 2)

		title_label.add_theme_font_override("font", display_font)
		title_label.add_theme_font_size_override("font_size", 42)
		title_label.add_theme_constant_override("outline_size", 7)

		subtitle_label.add_theme_font_override("font", body_font)
		subtitle_label.add_theme_font_size_override("font_size", 14)
		subtitle_label.add_theme_constant_override("outline_size", 2)

		diff_desc_label.add_theme_font_override("font", body_font)
		diff_desc_label.add_theme_font_size_override("font_size", 13)
		diff_desc_label.add_theme_constant_override("outline_size", 2)

		leaderboard_title.add_theme_font_override("font", display_font)
		leaderboard_title.add_theme_font_size_override("font_size", 18)
		leaderboard_title.add_theme_constant_override("outline_size", 4)

		for db in [easy_btn, normal_btn, hard_btn, time_attack_btn]:
			db.add_theme_font_size_override("font_size", 19)
			db.custom_minimum_size = Vector2(138, 34)
		time_attack_btn.custom_minimum_size = Vector2(158, 34)

		start_button.add_theme_font_size_override("font_size", 23)
		start_button.custom_minimum_size = Vector2(260, 40)
		for sb in [tutorial_button, guide_button, settings_button]:
			sb.add_theme_font_size_override("font_size", 19)
			sb.custom_minimum_size = Vector2(180, 36)
		settings_top_btn.add_theme_font_size_override("font_size", 21)
		settings_top_btn.custom_minimum_size = Vector2(160, 44)
		sort_row.add_theme_constant_override("separation", 8)
		for sbtn in [sort_primary_btn, sort_hits_btn, sort_acc_btn]:
			sbtn.add_theme_font_size_override("font_size", 15)
		sort_primary_btn.custom_minimum_size = Vector2(96, 26)
		sort_hits_btn.custom_minimum_size = Vector2(74, 26)
		sort_acc_btn.custom_minimum_size = Vector2(74, 26)


func _refresh_ui() -> void:
	var touch := GameState.is_touch_device()
	title_label.text = GameState.tr_text("game_title")
	if GameState.is_time_attack():
		subtitle_label.text = GameState.tr_text("subtitle_touch_time_attack" if touch else "subtitle_desktop_time_attack")
	else:
		subtitle_label.text = GameState.tr_text("subtitle_touch" if touch else "subtitle_desktop")
	start_button.text = GameState.tr_text("start_hunt")
	tutorial_button.text = GameState.tr_text("tutorial")
	guide_button.text = GameState.tr_text("guide")
	settings_button.text = GameState.tr_text("settings")
	settings_top_btn.text = GameState.tr_text("settings")

	easy_btn.text = GameState.tr_text("diff_easy")
	normal_btn.text = GameState.tr_text("diff_normal")
	hard_btn.text = GameState.tr_text("diff_hard")
	time_attack_btn.text = GameState.tr_text("diff_time_attack")
	diff_desc_label.text = GameState.tr_text("diff_desc_" + GameState.difficulty)

	_style_difficulty_buttons()
	_populate_leaderboard()

	# Emerald green styling for interactive Tutorial button
	GameState.apply_colored_button_style(
		tutorial_button,
		Color(0.20, 0.78, 0.38, 1.0),
		Color(0.30, 0.88, 0.48, 1.0),
		Color(0.14, 0.62, 0.28, 1.0),
		Color(0.05, 0.07, 0.08, 1.0)
	)
	# Warm comic orange styling for Anleitung / How to Play button
	GameState.apply_colored_button_style(
		guide_button,
		Color(0.96, 0.52, 0.14, 1.0),
		Color(1.0, 0.64, 0.24, 1.0),
		Color(0.80, 0.38, 0.08, 1.0),
		Color(1.0, 0.98, 0.92, 1.0)
	)
	# Tactical teal styling for secondary settings buttons
	GameState.apply_colored_button_style(
		settings_button,
		Color(0.12, 0.43, 0.53, 1.0),
		Color(0.18, 0.53, 0.64, 1.0),
		Color(0.08, 0.31, 0.40, 1.0),
		Color(1.0, 0.97, 0.88, 1.0)
	)
	GameState.apply_colored_button_style(
		settings_top_btn,
		Color(0.12, 0.43, 0.53, 1.0),
		Color(0.18, 0.53, 0.64, 1.0),
		Color(0.08, 0.31, 0.40, 1.0),
		Color(1.0, 0.97, 0.88, 1.0)
	)


func _style_difficulty_buttons() -> void:
	var d := GameState.difficulty
	var inactive_bg := Color(0.15, 0.22, 0.29, 1.0)
	var inactive_hover := Color(0.21, 0.30, 0.39, 1.0)
	var inactive_press := Color(0.11, 0.16, 0.22, 1.0)
	var inactive_fg := Color(0.72, 0.80, 0.86, 1.0)

	if d == GameState.DIFF_EASY:
		GameState.apply_colored_button_style(easy_btn, Color(0.22, 0.84, 0.40, 1.0), Color(0.32, 0.92, 0.50, 1.0), Color(0.16, 0.68, 0.32, 1.0))
	else:
		GameState.apply_colored_button_style(easy_btn, inactive_bg, inactive_hover, inactive_press, inactive_fg)

	if d == GameState.DIFF_NORMAL:
		GameState.apply_colored_button_style(normal_btn, Color(1.0, 0.82, 0.14, 1.0), Color(1.0, 0.90, 0.32, 1.0), Color(0.90, 0.64, 0.08, 1.0))
	else:
		GameState.apply_colored_button_style(normal_btn, inactive_bg, inactive_hover, inactive_press, inactive_fg)

	if d == GameState.DIFF_HARD:
		GameState.apply_colored_button_style(hard_btn, Color(0.95, 0.26, 0.20, 1.0), Color(1.0, 0.38, 0.30, 1.0), Color(0.78, 0.16, 0.12, 1.0), Color(1.0, 0.97, 0.92, 1.0))
	else:
		GameState.apply_colored_button_style(hard_btn, inactive_bg, inactive_hover, inactive_press, inactive_fg)

	if d == GameState.DIFF_TIME_ATTACK:
		GameState.apply_colored_button_style(time_attack_btn, Color(0.16, 0.58, 0.96, 1.0), Color(0.26, 0.68, 1.0, 1.0), Color(0.10, 0.44, 0.80, 1.0), Color(1.0, 0.98, 0.92, 1.0))
	else:
		GameState.apply_colored_button_style(time_attack_btn, inactive_bg, inactive_hover, inactive_press, inactive_fg)


func _style_sort_buttons(is_ta: bool) -> void:
	var primary_lbl := GameState.tr_text("sort_time" if is_ta else "sort_score")
	var hits_lbl := GameState.tr_text("sort_hits")
	var acc_lbl := GameState.tr_text("sort_accuracy")
	var arrow_p := " ▲" if is_ta else " ▼"
	sort_primary_btn.text = primary_lbl + (arrow_p if _sort_mode == GameState.SORT_PRIMARY else "")
	sort_hits_btn.text = hits_lbl + (" ▼" if _sort_mode == GameState.SORT_HITS else "")
	sort_acc_btn.text = acc_lbl + (" ▼" if _sort_mode == GameState.SORT_ACCURACY else "")

	var inactive_bg := Color(0.13, 0.19, 0.25, 1.0)
	var inactive_hover := Color(0.19, 0.27, 0.35, 1.0)
	var inactive_press := Color(0.09, 0.14, 0.19, 1.0)
	var inactive_fg := Color(0.74, 0.82, 0.88, 1.0)

	if _sort_mode == GameState.SORT_PRIMARY:
		GameState.apply_colored_button_style(sort_primary_btn, Color(1.0, 0.82, 0.14, 1.0), Color(1.0, 0.90, 0.32, 1.0), Color(0.88, 0.64, 0.08, 1.0))
	else:
		GameState.apply_colored_button_style(sort_primary_btn, inactive_bg, inactive_hover, inactive_press, inactive_fg)

	if _sort_mode == GameState.SORT_HITS:
		GameState.apply_colored_button_style(sort_hits_btn, Color(0.22, 0.84, 0.40, 1.0), Color(0.32, 0.92, 0.50, 1.0), Color(0.16, 0.68, 0.32, 1.0))
	else:
		GameState.apply_colored_button_style(sort_hits_btn, inactive_bg, inactive_hover, inactive_press, inactive_fg)

	if _sort_mode == GameState.SORT_ACCURACY:
		GameState.apply_colored_button_style(sort_acc_btn, Color(0.18, 0.74, 0.96, 1.0), Color(0.30, 0.84, 1.0, 1.0), Color(0.12, 0.56, 0.78, 1.0))
	else:
		GameState.apply_colored_button_style(sort_acc_btn, inactive_bg, inactive_hover, inactive_press, inactive_fg)

	for sbtn: Button in [sort_primary_btn, sort_hits_btn, sort_acc_btn]:
		for st_name: String in ["normal", "hover", "focus", "pressed"]:
			var sb: StyleBox = sbtn.get_theme_stylebox(st_name)
			if sb is StyleBoxFlat:
				var flat := sb as StyleBoxFlat
				flat.set_border_width_all(2)
				flat.set_corner_radius_all(8)
				flat.shadow_offset = Vector2(2, 2)
				flat.content_margin_left = 10
				flat.content_margin_right = 10
				flat.content_margin_top = 4
				flat.content_margin_bottom = 4


func _populate_leaderboard() -> void:
	leaderboard_title.text = GameState.tr_text("leaderboard_for") % GameState.get_difficulty_name()

	for child in leaderboard_list.get_children():
		child.queue_free()

	var pts_unit := GameState.tr_text("points_short")
	var is_ta := GameState.is_time_attack(GameState.difficulty)
	_style_sort_buttons(is_ta)
	var scores: Array = GameState.get_sorted_high_scores(GameState.difficulty, _sort_mode)
	var ui_mode := _last_ui_mode if _last_ui_mode >= 0 else GameState.get_ui_layout_mode(get_viewport_rect().size)

	for i in range(scores.size()):
		var entry: Dictionary = scores[i]
		var p_name := str(entry.get("name", GameState.tr_text("player_default")))
		var val_text: String
		if is_ta:
			val_text = GameState.format_time_seconds(float(entry.get("time", 0.0)))
		else:
			val_text = "%d %s" % [int(entry.get("score", 0)), pts_unit]
		var hits_text := "%d" % int(entry.get("hits", 0))
		var acc_text := "%d%%" % int(entry.get("accuracy", 0))
		var row := GameState.make_leaderboard_row(i, p_name, val_text, false, true, ui_mode, hits_text, acc_text, _sort_mode)
		leaderboard_list.add_child(row)


func _on_sort_selected(mode: String) -> void:
	if _sort_mode == mode:
		return
	_sort_mode = mode
	AudioManager.play_sfx("tick", -4.0, 0.05)
	_populate_leaderboard()


func _process(delta: float) -> void:
	_pan_yaw = wrapf(_pan_yaw + delta * 0.14, -PI, PI)
	_update_panorama()

	var vp_size := get_viewport_rect().size
	if demo_mosquito_1 != null:
		demo_mosquito_1.update_mosquito(delta, _pan_yaw, 0.0, vp_size, deg_to_rad(78.0), deg_to_rad(50.0))
	if demo_mosquito_2 != null:
		demo_mosquito_2.update_mosquito(delta, _pan_yaw, 0.0, vp_size, deg_to_rad(78.0), deg_to_rad(50.0))


func _update_panorama() -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var tex := panorama_a.texture
	if tex == null:
		return
	var tex_w := maxf(1.0, float(tex.get_width()))
	var tex_h := maxf(1.0, float(tex.get_height()))
	var pan_h := vp.y * 1.15
	var pan_w := maxf(vp.x * 1.35, pan_h * (tex_w / tex_h))
	var scale_vec := Vector2(pan_w / tex_w, pan_h / tex_h)

	var u := fposmod(_pan_yaw / TAU, 1.0)
	var offset_x := -u * pan_w
	var offset_y := -(pan_h - vp.y) * 0.5

	panorama_a.position = Vector2(offset_x, offset_y)
	panorama_a.scale = scale_vec
	panorama_b.position = Vector2(offset_x + pan_w, offset_y)
	panorama_b.scale = scale_vec


func _on_diff_selected(diff: String) -> void:
	GameState.set_difficulty(diff)
	AudioManager.play_sfx("tick", -4.0, 0.05)


func _on_start_pressed() -> void:
	AudioManager.play_sfx("shoot", -3.0, 0.05)
	GameState.is_tutorial_mode = false
	get_tree().change_scene_to_file("res://scenes/game_arena.tscn")


func _on_tutorial_pressed() -> void:
	AudioManager.play_sfx("shoot", -3.0, 0.05)
	GameState.is_tutorial_mode = true
	get_tree().change_scene_to_file("res://scenes/game_arena.tscn")


func _on_guide_pressed() -> void:
	AudioManager.play_sfx("tick", -4.0, 0.05)
	GameState.guide_return_scene = "res://scenes/title_screen.tscn"
	get_tree().change_scene_to_file("res://scenes/guide_screen.tscn")


func _on_settings_pressed() -> void:
	AudioManager.play_sfx("tick", -4.0, 0.05)
	GameState.settings_return_scene = "res://scenes/title_screen.tscn"
	get_tree().change_scene_to_file("res://scenes/settings_screen.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("shoot"):
		get_viewport().set_input_as_handled()
		_on_start_pressed()
