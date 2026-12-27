extends Control

@onready var ui_margin: MarginContainer = $UI/Margin
@onready var card: PanelContainer = $UI/Margin/Scroll/CenterBox/Card
@onready var header_margin: MarginContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin
@onready var heading_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin/HeadingLabel
@onready var body_margin: MarginContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin
@onready var body_vbox: VBoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox
@onready var record_banner: PanelContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/RecordBanner
@onready var record_label: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/RecordBanner/RecordLabel
@onready var stats_grid: HBoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/StatsGrid
@onready var score_title: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/StatsGrid/ScoreBox/VBox/Label
@onready var hits_title: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/StatsGrid/HitsBox/VBox/Label
@onready var acc_title: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/StatsGrid/AccBox/VBox/Label
@onready var score_value: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/StatsGrid/ScoreBox/VBox/ScoreValue
@onready var hits_value: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/StatsGrid/HitsBox/VBox/HitsValue
@onready var acc_value: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/StatsGrid/AccBox/VBox/AccValue
@onready var leaderboard_title: Label = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LeaderboardBadge/LeaderboardTitle
@onready var sort_row: HBoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LeaderboardPanel/LeaderboardVBox/SortRow
@onready var sort_primary_btn: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LeaderboardPanel/LeaderboardVBox/SortRow/SortPrimaryButton
@onready var sort_hits_btn: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LeaderboardPanel/LeaderboardVBox/SortRow/SortHitsButton
@onready var sort_acc_btn: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LeaderboardPanel/LeaderboardVBox/SortRow/SortAccButton
@onready var leaderboard_list: VBoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/LeaderboardPanel/LeaderboardVBox/LeaderboardList
@onready var button_layout: BoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ButtonLayout
@onready var secondary_row: HBoxContainer = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ButtonLayout/SecondaryRow
@onready var replay_btn: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ButtonLayout/ReplayButton
@onready var menu_btn: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ButtonLayout/SecondaryRow/MenuButton
@onready var settings_btn: Button = $UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox/ButtonLayout/SecondaryRow/SettingsButton

var _last_ui_mode: int = -1
var _sort_mode: String = GameState.SORT_PRIMARY


func _ready() -> void:
	PillowfortGamepad.clear_controls()
	ui_margin.theme = GameState.get_comic_theme()
	_apply_responsive_layout()
	_populate_results()

	if GameState.last_was_new_record:
		AudioManager.play_sfx("new_record", -1.0, 0.02)

	replay_btn.pressed.connect(_on_replay_pressed)
	menu_btn.pressed.connect(_on_menu_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	sort_primary_btn.pressed.connect(_on_sort_selected.bind(GameState.SORT_PRIMARY))
	sort_hits_btn.pressed.connect(_on_sort_selected.bind(GameState.SORT_HITS))
	sort_acc_btn.pressed.connect(_on_sort_selected.bind(GameState.SORT_ACCURACY))

	GameState.settings_changed.connect(_populate_results)
	get_viewport().size_changed.connect(_on_viewport_resized)


func _on_viewport_resized() -> void:
	if not is_inside_tree():
		return
	_apply_responsive_layout()
	_populate_results()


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

		card.custom_minimum_size = Vector2(clampf(vp.x - 48.0, 620.0, 1232.0), 0)
		header_margin.add_theme_constant_override("margin_left", 52)
		header_margin.add_theme_constant_override("margin_right", 52)
		header_margin.add_theme_constant_override("margin_top", 18)
		header_margin.add_theme_constant_override("margin_bottom", 28)

		body_margin.add_theme_constant_override("margin_left", 30)
		body_margin.add_theme_constant_override("margin_right", 30)
		body_margin.add_theme_constant_override("margin_top", 22)
		body_margin.add_theme_constant_override("margin_bottom", 28)
		body_vbox.add_theme_constant_override("separation", 20)
		stats_grid.add_theme_constant_override("separation", 18)
		leaderboard_list.add_theme_constant_override("separation", 10)

		button_layout.vertical = true
		button_layout.add_theme_constant_override("separation", 16)
		secondary_row.add_theme_constant_override("separation", 16)

		heading_label.add_theme_font_override("font", display_font)
		heading_label.add_theme_font_size_override("font_size", 86)
		heading_label.add_theme_constant_override("outline_size", 12)

		record_label.add_theme_font_override("font", display_font)
		record_label.add_theme_font_size_override("font_size", 48)
		record_label.add_theme_constant_override("outline_size", 7)

		for lbl in [score_title, hits_title, acc_title]:
			lbl.add_theme_font_override("font", body_font)
			lbl.add_theme_font_size_override("font_size", 34)

		for lbl in [score_value, hits_value, acc_value]:
			lbl.add_theme_font_override("font", display_font)
			lbl.add_theme_font_size_override("font_size", 74)
			lbl.add_theme_constant_override("outline_size", 8)

		leaderboard_title.add_theme_font_override("font", display_font)
		leaderboard_title.add_theme_font_size_override("font_size", 48)
		leaderboard_title.add_theme_constant_override("outline_size", 6)

		replay_btn.add_theme_font_size_override("font_size", 54)
		replay_btn.custom_minimum_size = Vector2(360, 132)
		menu_btn.add_theme_font_size_override("font_size", 46)
		menu_btn.custom_minimum_size = Vector2(240, 120)
		settings_btn.add_theme_font_size_override("font_size", 46)
		settings_btn.custom_minimum_size = Vector2(240, 120)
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

		card.custom_minimum_size = Vector2(clampf(vp.x - 48.0, 740.0, 1020.0), 0)
		header_margin.add_theme_constant_override("margin_left", 48)
		header_margin.add_theme_constant_override("margin_right", 48)
		header_margin.add_theme_constant_override("margin_top", 10)
		header_margin.add_theme_constant_override("margin_bottom", 18)

		body_margin.add_theme_constant_override("margin_left", 22)
		body_margin.add_theme_constant_override("margin_right", 22)
		body_margin.add_theme_constant_override("margin_top", 10)
		body_margin.add_theme_constant_override("margin_bottom", 14)
		body_vbox.add_theme_constant_override("separation", 10)
		stats_grid.add_theme_constant_override("separation", 14)
		leaderboard_list.add_theme_constant_override("separation", 5)

		button_layout.vertical = false
		button_layout.add_theme_constant_override("separation", 12)
		secondary_row.add_theme_constant_override("separation", 12)

		heading_label.add_theme_font_override("font", display_font)
		heading_label.add_theme_font_size_override("font_size", 56)
		heading_label.add_theme_constant_override("outline_size", 9)

		record_label.add_theme_font_override("font", display_font)
		record_label.add_theme_font_size_override("font_size", 28)
		record_label.add_theme_constant_override("outline_size", 5)

		for lbl in [score_title, hits_title, acc_title]:
			lbl.add_theme_font_override("font", body_font)
			lbl.add_theme_font_size_override("font_size", 19)

		for lbl in [score_value, hits_value, acc_value]:
			lbl.add_theme_font_override("font", display_font)
			lbl.add_theme_font_size_override("font_size", 42)
			lbl.add_theme_constant_override("outline_size", 5)

		leaderboard_title.add_theme_font_override("font", display_font)
		leaderboard_title.add_theme_font_size_override("font_size", 27)
		leaderboard_title.add_theme_constant_override("outline_size", 4)

		replay_btn.add_theme_font_size_override("font_size", 30)
		replay_btn.custom_minimum_size = Vector2(240, 68)
		menu_btn.add_theme_font_size_override("font_size", 28)
		menu_btn.custom_minimum_size = Vector2(185, 68)
		settings_btn.add_theme_font_size_override("font_size", 28)
		settings_btn.custom_minimum_size = Vector2(195, 68)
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

		card.custom_minimum_size = Vector2(clampf(vp.x - 64.0, 660.0, 760.0), 0)
		header_margin.add_theme_constant_override("margin_left", 48)
		header_margin.add_theme_constant_override("margin_right", 48)
		header_margin.add_theme_constant_override("margin_top", 8)
		header_margin.add_theme_constant_override("margin_bottom", 16)

		body_margin.add_theme_constant_override("margin_left", 22)
		body_margin.add_theme_constant_override("margin_right", 22)
		body_margin.add_theme_constant_override("margin_top", 8)
		body_margin.add_theme_constant_override("margin_bottom", 12)
		body_vbox.add_theme_constant_override("separation", 7)
		stats_grid.add_theme_constant_override("separation", 12)
		leaderboard_list.add_theme_constant_override("separation", 3)

		button_layout.vertical = false
		button_layout.add_theme_constant_override("separation", 12)
		secondary_row.add_theme_constant_override("separation", 12)

		heading_label.add_theme_font_override("font", display_font)
		heading_label.add_theme_font_size_override("font_size", 48)
		heading_label.add_theme_constant_override("outline_size", 9)

		record_label.add_theme_font_override("font", display_font)
		record_label.add_theme_font_size_override("font_size", 24)
		record_label.add_theme_constant_override("outline_size", 5)

		for lbl in [score_title, hits_title, acc_title]:
			lbl.add_theme_font_override("font", body_font)
			lbl.add_theme_font_size_override("font_size", 16)

		for lbl in [score_value, hits_value, acc_value]:
			lbl.add_theme_font_override("font", display_font)
			lbl.add_theme_font_size_override("font_size", 36)
			lbl.add_theme_constant_override("outline_size", 5)

		leaderboard_title.add_theme_font_override("font", display_font)
		leaderboard_title.add_theme_font_size_override("font_size", 22)
		leaderboard_title.add_theme_constant_override("outline_size", 4)

		replay_btn.add_theme_font_size_override("font_size", 25)
		replay_btn.custom_minimum_size = Vector2(225, 50)
		menu_btn.add_theme_font_size_override("font_size", 24)
		menu_btn.custom_minimum_size = Vector2(175, 50)
		settings_btn.add_theme_font_size_override("font_size", 24)
		settings_btn.custom_minimum_size = Vector2(185, 50)
		sort_row.add_theme_constant_override("separation", 8)
		for sbtn in [sort_primary_btn, sort_hits_btn, sort_acc_btn]:
			sbtn.add_theme_font_size_override("font_size", 16)
		sort_primary_btn.custom_minimum_size = Vector2(96, 30)
		sort_hits_btn.custom_minimum_size = Vector2(74, 30)
		sort_acc_btn.custom_minimum_size = Vector2(74, 30)

	# Secondary dark-slate & tactical-teal button styles so ReplayButton pops in hazard gold
	GameState.apply_colored_button_style(
		menu_btn,
		Color(0.20, 0.29, 0.38, 1.0),
		Color(0.27, 0.38, 0.49, 1.0),
		Color(0.14, 0.21, 0.29, 1.0),
		Color(1.0, 0.97, 0.88, 1.0)
	)
	GameState.apply_colored_button_style(
		settings_btn,
		Color(0.12, 0.43, 0.53, 1.0),
		Color(0.18, 0.53, 0.64, 1.0),
		Color(0.08, 0.31, 0.40, 1.0),
		Color(1.0, 0.97, 0.88, 1.0)
	)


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


func _populate_results() -> void:
	var board_diff := GameState.last_difficulty
	var is_ta := GameState.is_time_attack(board_diff)

	heading_label.text = GameState.tr_text("time_attack_done" if is_ta else "time_up")
	record_label.text = GameState.tr_text("new_record")
	score_title.text = GameState.tr_text("stat_time" if is_ta else "stat_score")
	hits_title.text = GameState.tr_text("stat_hits")
	acc_title.text = GameState.tr_text("stat_accuracy")
	replay_btn.text = GameState.tr_text("play_again")
	menu_btn.text = GameState.tr_text("main_menu")
	settings_btn.text = GameState.tr_text("settings")

	if is_ta:
		score_value.text = GameState.format_time_seconds(GameState.last_time_seconds)
		hits_value.text = "%d / %d" % [GameState.last_hits, GameState.TIME_ATTACK_TARGET]
	else:
		score_value.text = "%d" % GameState.last_score
		hits_value.text = "%d" % GameState.last_hits
	acc_value.text = "%d%%" % GameState.get_accuracy_percent()
	record_banner.visible = GameState.last_was_new_record

	leaderboard_title.text = GameState.tr_text("leaderboard_for") % GameState.get_difficulty_name(board_diff)
	_style_sort_buttons(is_ta)

	for child in leaderboard_list.get_children():
		child.queue_free()

	var pts_unit := GameState.tr_text("points_short")
	var scores: Array = GameState.get_sorted_high_scores(board_diff, _sort_mode)
	var ui_mode := _last_ui_mode if _last_ui_mode >= 0 else GameState.get_ui_layout_mode(get_viewport_rect().size)

	for i in range(scores.size()):
		var entry: Dictionary = scores[i]
		var is_latest := bool(entry.get("is_latest", false))
		var p_name := str(entry.get("name", GameState.tr_text("player_default")))
		var val_text: String
		if is_ta:
			val_text = GameState.format_time_seconds(float(entry.get("time", 0.0)))
		else:
			val_text = "%d %s" % [int(entry.get("score", 0)), pts_unit]
		var hits_text := "%d" % int(entry.get("hits", 0))
		var acc_text := "%d%%" % int(entry.get("accuracy", 0))
		var row := GameState.make_leaderboard_row(i, p_name, val_text, is_latest, true, ui_mode, hits_text, acc_text, _sort_mode)
		leaderboard_list.add_child(row)


func _on_sort_selected(mode: String) -> void:
	if _sort_mode == mode:
		return
	_sort_mode = mode
	AudioManager.play_sfx("tick", -4.0, 0.05)
	_populate_results()


func _on_replay_pressed() -> void:
	AudioManager.play_sfx("shoot", -3.0, 0.05)
	get_tree().change_scene_to_file("res://scenes/game_arena.tscn")


func _on_menu_pressed() -> void:
	AudioManager.play_sfx("tick", -4.0, 0.05)
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")


func _on_settings_pressed() -> void:
	AudioManager.play_sfx("tick", -4.0, 0.05)
	GameState.settings_return_scene = "res://scenes/game_over.tscn"
	get_tree().change_scene_to_file("res://scenes/settings_screen.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("shoot"):
		get_viewport().set_input_as_handled()
		_on_replay_pressed()
