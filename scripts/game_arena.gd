extends Node2D

const ROUND_DURATION := 60.0
const POINTS_HIT := 100
const POINTS_MISS := 5
const FOV_X_RAD := deg_to_rad(76.0)
const FOV_Y_RAD := deg_to_rad(48.0)
const MAX_PITCH := 0.44
const KEY_AIM_SPEED_X := 1.85
const KEY_AIM_SPEED_Y := 1.15
const TAP_MAX_DIST := 14.0
const TAP_MAX_TIME := 0.30

const MOSQUITO_SCENE: PackedScene = preload("res://scenes/mosquito.tscn")
const EGG_CLUSTER_SCENE: PackedScene = preload("res://scenes/egg_cluster.tscn")
const COMIC_BURST_SCENE: PackedScene = preload("res://scenes/comic_burst.tscn")
const FLOATING_TEXT_SCENE: PackedScene = preload("res://scenes/floating_text.tscn")
const TEX_HELMET: Texture2D = preload("res://assets/sprites/armor_helmet.png")
const MAX_EGG_CLUSTERS := 3
const MAX_SWARM_MOSQUITOS := 12
const BASE_HUNT_MOSQUITOS := 5

@onready var room_backdrop: Node2D = $BackdropLayer/RoomBackdrop
@onready var panorama_a: Sprite2D = $BackdropLayer/RoomBackdrop/PanoramaA
@onready var panorama_b: Sprite2D = $BackdropLayer/RoomBackdrop/PanoramaB
@onready var camera_feed_rect: TextureRect = $BackdropLayer/CameraFeedRect
@onready var ar_scan_overlay: ArScanOverlay = $BackdropLayer/ArScanOverlay
@onready var camera_controller: CameraFeedController = $CameraFeedController
@onready var mosquito_layer: Node2D = $MosquitoLayer
@onready var effects_layer: Node2D = $EffectsLayer
@onready var hud_layer: CanvasLayer = $HUDLayer
@onready var screen_flash: ColorRect = $FlashLayer/ScreenFlash
@onready var crosshair: CrosshairReticle = $HUDLayer/Crosshair
@onready var cannon: CannonSprite = $HUDLayer/Cannon
@onready var hud_root: Control = $HUDLayer/HudRoot
@onready var hud_margin: MarginContainer = $HUDLayer/HudRoot/Margin
@onready var top_hud_vbox: VBoxContainer = $HUDLayer/HudRoot/Margin/TopHudVBox
@onready var top_row_1: HBoxContainer = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1
@onready var top_row_2: HBoxContainer = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow2
@onready var top_row_3: HBoxContainer = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow3
@onready var timer_pill: PanelContainer = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/TimerPill
@onready var timer_hbox: HBoxContainer = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/TimerPill/HBox
@onready var timer_icon: TextureRect = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/TimerPill/HBox/TimerIcon
@onready var timer_label: Label = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/TimerPill/HBox/TimerLabel
@onready var score_pill: PanelContainer = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/ScorePill
@onready var score_label: Label = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/ScorePill/ScoreLabel
@onready var paranoia_pill: PanelContainer = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/ParanoiaPill
@onready var paranoia_hbox: HBoxContainer = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/ParanoiaPill/HBox
@onready var paranoia_label: Label = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/ParanoiaPill/HBox/ParanoiaLabel
@onready var paranoia_bar: ProgressBar = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/ParanoiaPill/HBox/ParanoiaBar
@onready var hits_pill: PanelContainer = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/HitsPill
@onready var hits_hbox: HBoxContainer = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/HitsPill/HBox
@onready var mosquito_icon: TextureRect = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/HitsPill/HBox/MosquitoIcon
@onready var hits_label: Label = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/HitsPill/HBox/HitsLabel
@onready var camera_btn: Button = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/CameraButton
@onready var mute_btn: Button = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/MuteButton
@onready var menu_btn: Button = $HUDLayer/HudRoot/Margin/TopHudVBox/TopRow1/MenuButton
@onready var ar_scan_badge: PanelContainer = $HUDLayer/HudRoot/Margin/BottomLeftStack/ArScanBadge
@onready var ar_scan_label: Label = $HUDLayer/HudRoot/Margin/BottomLeftStack/ArScanBadge/ScanLabel
@onready var bottom_left_badge: PanelContainer = $HUDLayer/HudRoot/Margin/BottomLeftStack/BottomLeftBadge
@onready var mode_badge_label: Label = $HUDLayer/HudRoot/Margin/BottomLeftStack/BottomLeftBadge/ModeLabel
@onready var hint_anchor: MarginContainer = $HUDLayer/HudRoot/Margin/HintAnchor
@onready var hint_banner: PanelContainer = $HUDLayer/HudRoot/Margin/HintAnchor/HintBanner
@onready var hint_label: Label = $HUDLayer/HudRoot/Margin/HintAnchor/HintBanner/HintLabel
@onready var darkness_anchor: MarginContainer = $HUDLayer/HudRoot/Margin/DarknessAnchor
@onready var darkness_banner: PanelContainer = $HUDLayer/HudRoot/Margin/DarknessAnchor/DarknessBanner
@onready var darkness_icon_label: Label = $HUDLayer/HudRoot/Margin/DarknessAnchor/DarknessBanner/HBox/IconBadge/IconLabel
@onready var darkness_label: Label = $HUDLayer/HudRoot/Margin/DarknessAnchor/DarknessBanner/HBox/DarknessLabel
@onready var tutorial_anchor: MarginContainer = $HUDLayer/HudRoot/Margin/TutorialAnchor
@onready var tutorial_banner: PanelContainer = $HUDLayer/HudRoot/Margin/TutorialAnchor/TutorialBanner
@onready var tut_step_title: Label = $HUDLayer/HudRoot/Margin/TutorialAnchor/TutorialBanner/VBox/StepTitle
@onready var tut_step_body: Label = $HUDLayer/HudRoot/Margin/TutorialAnchor/TutorialBanner/VBox/StepBody
@onready var radar_left: PanelContainer = $HUDLayer/HudRoot/Margin/RadarLeft
@onready var radar_right: PanelContainer = $HUDLayer/HudRoot/Margin/RadarRight
@onready var radar_left_label: Label = $HUDLayer/HudRoot/Margin/RadarLeft/Label
@onready var radar_right_label: Label = $HUDLayer/HudRoot/Margin/RadarRight/Label
@onready var tutorial_popup_root: Control = $TutorialOverlayLayer/PopupRoot
@onready var tut_popup_card: PanelContainer = $TutorialOverlayLayer/PopupRoot/Margin/CenterBox/Card
@onready var tut_popup_title: Label = $TutorialOverlayLayer/PopupRoot/Margin/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin/TitleLabel
@onready var tut_popup_body: Label = $TutorialOverlayLayer/PopupRoot/Margin/CenterBox/Card/RootVBox/BodyMargin/VBox/BodyLabel
@onready var tut_popup_btn_grid: GridContainer = $TutorialOverlayLayer/PopupRoot/Margin/CenterBox/Card/RootVBox/BodyMargin/VBox/ButtonGrid
@onready var tut_start_hunt_btn: Button = $TutorialOverlayLayer/PopupRoot/Margin/CenterBox/Card/RootVBox/BodyMargin/VBox/ButtonGrid/StartHuntButton
@onready var tut_main_menu_btn: Button = $TutorialOverlayLayer/PopupRoot/Margin/CenterBox/Card/RootVBox/BodyMargin/VBox/ButtonGrid/MainMenuButton
@onready var pause_btn: Button = $HUDLayer/HudRoot/Margin/PauseButton
@onready var pause_overlay_root: Control = $PauseOverlayLayer/PauseRoot
@onready var pause_card: PanelContainer = $PauseOverlayLayer/PauseRoot/Margin/CenterBox/Card
@onready var pause_title_label: Label = $PauseOverlayLayer/PauseRoot/Margin/CenterBox/Card/RootVBox/HeaderBanner/HeaderMargin/TitleLabel
@onready var pause_resume_btn: Button = $PauseOverlayLayer/PauseRoot/Margin/CenterBox/Card/RootVBox/BodyMargin/VBox/ResumeButton
@onready var pause_quit_btn: Button = $PauseOverlayLayer/PauseRoot/Margin/CenterBox/Card/RootVBox/BodyMargin/VBox/QuitButton

@export var paranoia_per_shot: float = 0.10
@export var paranoia_per_hit: float = 0.03
@export var paranoia_decay_rate: float = 0.22
@export var paranoia_decay_grace: float = 0.18

const TUT_NONE := 0
const TUT_AIM := 1
const TUT_SHOOT := 2
const TUT_SPECIAL := 3
const TUT_COMPLETE := 4

var _pill_style: StyleBoxFlat
var _badge_style: StyleBoxFlat
var _ar_scan_badge_style: StyleBoxFlat
var _hint_style: StyleBoxFlat
var _darkness_style: StyleBoxFlat
var _tut_banner_style: StyleBoxFlat
var _radar_left_style: StyleBoxFlat
var _radar_right_style: StyleBoxFlat
var _paranoia_bg_style: StyleBoxFlat
var _paranoia_fill_style: StyleBoxFlat

var cam_yaw: float = 0.0
var cam_pitch: float = 0.0

var time_left: float = ROUND_DURATION
var elapsed_time: float = 0.0
var _last_tenth_sec: int = -1
var _is_tutorial: bool = false
var _tutorial_step: int = TUT_NONE
var _tut_aim_hold: float = 0.0
var _tut_step_delay: float = 0.0
var _tut_pending_step: int = TUT_NONE
var _is_time_attack: bool = false
var _paranoia_enabled: bool = false
var _target_mosquitos: int = GameState.TIME_ATTACK_TARGET
var _remaining_mosquitos: int = 0
var paranoia: float = 0.0
var _paranoia_decay_delay: float = 0.0
var _paranoia_display: float = 0.0
var _paranoia_warn_cooldown: float = 0.0
var _proximity_buzz_cooldown: float = 2.0
var _prev_paranoia_high: bool = false
var score: int = 0
var hits: int = 0
var shots_fired: int = 0
var _round_finished: bool = false
var _is_paused: bool = false
var _last_whole_sec: int = 60
var _hint_timer: float = 5.0
var _diff_config: Dictionary = {}
var _miss_penalty: int = POINTS_MISS

var _mosquitos: Array[MosquitoEntity] = []
var _egg_clusters: Array[EggClusterEntity] = []
var _egg_assign_timer: float = 3.2
var _active_touches: Dictionary = {}
var _aim_touch_index: int = -1
var _press_pos: Vector2 = Vector2.ZERO
var _press_time: float = 0.0
var _press_moved: float = 0.0
var _aim_finger_used_multitouch: bool = false
var _last_touch_time: float = -10.0
var _last_mouse_pos: Vector2 = Vector2.ZERO
var _has_mouse_pos: bool = false
var _shoot_cooldown: float = 0.0

# Visual-only screen shake, impact flash, and hit-stop state (never modifies AR/aiming coordinates)
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _shake_duration: float = 0.0
var _shake_freq: float = 48.0
var _shake_phase: float = 0.0
var _shake_kick: Vector2 = Vector2.ZERO
var _shake_offset: Vector2 = Vector2.ZERO
var _hit_stop_timer: float = 0.0
var _flash_timer: float = 0.0
var _flash_duration: float = 0.0
var _flash_color: Color = Color(1.0, 1.0, 1.0, 0.0)


func _ready() -> void:
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false
	_is_paused = false
	PillowfortGamepad.clear_controls()
	_configure_web_multitouch_canvas()
	var comic_theme := GameState.get_comic_theme()
	hud_root.theme = comic_theme
	tutorial_popup_root.theme = comic_theme
	pause_overlay_root.theme = comic_theme
	pause_overlay_root.visible = false
	_is_tutorial = GameState.is_tutorial_mode
	_is_time_attack = false if _is_tutorial else GameState.is_time_attack()
	_diff_config = GameState.get_difficulty_config(GameState.DIFF_EASY if _is_tutorial else GameState.difficulty)
	_miss_penalty = 0 if _is_tutorial else int(_diff_config.get("miss_penalty", POINTS_MISS))
	_paranoia_enabled = false if _is_tutorial else bool(_diff_config.get("paranoia_enabled", false))
	paranoia_per_shot = float(_diff_config.get("paranoia_per_shot", 0.10))
	paranoia_per_hit = float(_diff_config.get("paranoia_per_hit", paranoia_per_shot * 0.3))
	paranoia_decay_rate = float(_diff_config.get("paranoia_decay_rate", 0.22))
	paranoia_decay_grace = float(_diff_config.get("paranoia_decay_grace", 0.18))
	if crosshair != null:
		crosshair.set_reticle_scale(float(_diff_config.get("crosshair_scale", 1.0)))

	if _is_tutorial:
		AudioManager.set_bgm_for_difficulty(GameState.DIFF_EASY)
	else:
		AudioManager.advance_bgm_track(GameState.difficulty)

	_setup_hud_styles()
	_apply_hud_styling(true)

	# Hide debug/depth/camera status clutter in normal gameplay unless Depth Display is enabled in Settings
	var show_debug_hud := GameState.show_depth_overlay
	bottom_left_badge.visible = show_debug_hud
	ar_scan_badge.visible = false
	ar_scan_overlay.visible = false
	camera_btn.visible = show_debug_hud

	# Collect mosquitos placed in MosquitoLayer (5 active mosquitos in the 360° room)
	for child in mosquito_layer.get_children():
		if child is MosquitoEntity:
			var m := child as MosquitoEntity
			if _is_tutorial:
				m.queue_free()
			else:
				m.apply_difficulty_config(_diff_config)
				_mosquitos.append(m)
				m.fell_off_screen.connect(_on_mosquito_fell_off)
				m.egg_laying_started.connect(_on_mosquito_egg_laying_started)
				m.egg_cluster_laid.connect(_on_mosquito_egg_cluster_laid)

	if _is_tutorial:
		timer_pill.visible = false
		score_pill.visible = false
		paranoia_pill.visible = false
		hits_pill.visible = false
		menu_btn.visible = true
		hint_banner.visible = false
		_hint_timer = 0.0
		tutorial_anchor.visible = true
		tutorial_popup_root.visible = false
		_enter_tutorial_step(TUT_AIM)
	elif _is_time_attack:
		score_pill.visible = false
		paranoia_pill.visible = _paranoia_enabled
		paranoia = 0.0
		_paranoia_decay_delay = 0.0
		_paranoia_display = 0.0
		_update_paranoia_ui()
		elapsed_time = 0.0
		_last_tenth_sec = -1
		_target_mosquitos = GameState.TIME_ATTACK_TARGET
		# Spawn additional mosquitos so exactly 15 fly around with no respawns
		while _mosquitos.size() < _target_mosquitos:
			var extra := MOSQUITO_SCENE.instantiate() as MosquitoEntity
			mosquito_layer.add_child(extra)
			extra.apply_difficulty_config(_diff_config)
			extra.fell_off_screen.connect(_on_mosquito_fell_off)
			extra.egg_laying_started.connect(_on_mosquito_egg_laying_started)
			extra.egg_cluster_laid.connect(_on_mosquito_egg_cluster_laid)
			_mosquitos.append(extra)
		_remaining_mosquitos = _mosquitos.size()
		var ta_types := _get_time_attack_mosquito_types()
		var front_placements: Array = [
			[-0.26, -0.07, 1.05],
			[0.03, 0.09, 0.96],
			[0.29, -0.04, 1.08],
		]
		var remaining_count := maxi(1, _mosquitos.size() - front_placements.size())
		for i in range(_mosquitos.size()):
			_mosquitos[i].mosquito_type = ta_types[i % ta_types.size()]
			if i < front_placements.size():
				var fp: Array = front_placements[i]
				_mosquitos[i].place_in_front(cam_yaw, float(fp[0]), float(fp[1]), float(fp[2]))
			else:
				var idx := i - front_placements.size()
				var yaw_off := -PI + (float(idx) + 0.5) / float(remaining_count) * TAU + randf_range(-0.14, 0.14)
				var pitch_val := randf_range(-0.26, 0.26)
				var depth_val := randf_range(0.82, 1.18)
				_mosquitos[i].place_in_front(cam_yaw, yaw_off, pitch_val, depth_val)
	else:
		score_pill.visible = true
		paranoia_pill.visible = _paranoia_enabled
		paranoia = 0.0
		_paranoia_decay_delay = 0.0
		_paranoia_display = 0.0
		_update_paranoia_ui()
		# Place a difficulty-appropriate mix of mosquito types around the 360° room, with 2 right in front!
		var initial_types := _get_initial_mosquito_types()
		var placements: Array = [
			[-0.22, -0.06, 1.06],
			[0.26, 0.06, 0.98],
			[1.15, -0.14, 1.0],
			[-1.45, 0.12, 0.9],
			[2.45, 0.02, 1.08],
		]
		for i in range(mini(_mosquitos.size(), placements.size())):
			_mosquitos[i].mosquito_type = initial_types[i]
			var p: Array = placements[i]
			_mosquitos[i].place_in_front(cam_yaw, float(p[0]), float(p[1]), float(p[2]))

	camera_controller.fov_x_rad = FOV_X_RAD
	camera_controller.fov_y_rad = FOV_Y_RAD
	camera_controller.camera_status_changed.connect(_on_camera_status_changed)
	camera_controller.camera_frame_updated.connect(_on_camera_frame_updated)
	camera_controller.camera_error.connect(_on_camera_error)
	camera_controller.motion_delta.connect(_on_camera_motion_delta)
	camera_controller.camera_darkness_changed.connect(_on_camera_darkness_changed)

	camera_btn.pressed.connect(_on_camera_btn_pressed)
	mute_btn.pressed.connect(_on_mute_btn_pressed)
	menu_btn.pressed.connect(_on_menu_btn_pressed)
	pause_btn.pressed.connect(_on_pause_btn_pressed)
	pause_resume_btn.pressed.connect(_on_pause_resume_pressed)
	pause_quit_btn.pressed.connect(_on_pause_quit_pressed)
	tut_start_hunt_btn.pressed.connect(_on_tut_start_hunt_pressed)
	tut_main_menu_btn.pressed.connect(_on_menu_btn_pressed)
	_update_mute_btn()
	_refresh_pause_text()
	pause_btn.visible = true
	menu_btn.text = GameState.tr_text("tut_menu_btn")
	GameState.apply_colored_button_style(
		menu_btn,
		Color(0.12, 0.43, 0.53, 1.0),
		Color(0.18, 0.53, 0.64, 1.0),
		Color(0.08, 0.31, 0.40, 1.0),
		Color(1.0, 0.97, 0.88, 1.0)
	)
	GameState.apply_colored_button_style(
		tut_main_menu_btn,
		Color(0.12, 0.43, 0.53, 1.0),
		Color(0.18, 0.53, 0.64, 1.0),
		Color(0.08, 0.31, 0.40, 1.0),
		Color(1.0, 0.97, 0.88, 1.0)
	)
	GameState.apply_colored_button_style(
		pause_quit_btn,
		Color(0.76, 0.18, 0.20, 1.0),
		Color(0.88, 0.25, 0.26, 1.0),
		Color(0.58, 0.12, 0.14, 1.0),
		Color(1.0, 0.97, 0.90, 1.0)
	)

	if GameState.prefer_ar_camera:
		camera_controller.request_camera()
	else:
		_on_camera_status_changed(false, "ZIMMER-MODUS")

	get_viewport().size_changed.connect(_on_viewport_resized)
	_update_hud()
	_layout_center_and_cannon()
	_update_panorama()


func _exit_tree() -> void:
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false


func _get_time_attack_mosquito_types() -> Array[MosquitoEntity.MosquitoType]:
	var types: Array[MosquitoEntity.MosquitoType] = [
		MosquitoEntity.MosquitoType.STANDARD,
		MosquitoEntity.MosquitoType.SPEEDSTER,
		MosquitoEntity.MosquitoType.STANDARD,
		MosquitoEntity.MosquitoType.ARMORED,
		MosquitoEntity.MosquitoType.STANDARD,
		MosquitoEntity.MosquitoType.SPEEDSTER,
		MosquitoEntity.MosquitoType.GOLDEN,
		MosquitoEntity.MosquitoType.STANDARD,
		MosquitoEntity.MosquitoType.ARMORED,
		MosquitoEntity.MosquitoType.SPEEDSTER,
		MosquitoEntity.MosquitoType.STANDARD,
		MosquitoEntity.MosquitoType.SPEEDSTER,
		MosquitoEntity.MosquitoType.ARMORED,
		MosquitoEntity.MosquitoType.STANDARD,
		MosquitoEntity.MosquitoType.GOLDEN,
	]
	return types


func _get_initial_mosquito_types() -> Array[MosquitoEntity.MosquitoType]:
	match GameState.difficulty:
		GameState.DIFF_EASY:
			return [
				MosquitoEntity.MosquitoType.STANDARD,
				MosquitoEntity.MosquitoType.STANDARD,
				MosquitoEntity.MosquitoType.SPEEDSTER,
				MosquitoEntity.MosquitoType.ARMORED,
				MosquitoEntity.MosquitoType.GOLDEN,
			]
		GameState.DIFF_HARD:
			return [
				MosquitoEntity.MosquitoType.SPEEDSTER,
				MosquitoEntity.MosquitoType.ARMORED,
				MosquitoEntity.MosquitoType.SPEEDSTER,
				MosquitoEntity.MosquitoType.ARMORED,
				MosquitoEntity.MosquitoType.GOLDEN,
			]
		_:
			return [
				MosquitoEntity.MosquitoType.STANDARD,
				MosquitoEntity.MosquitoType.ARMORED,
				MosquitoEntity.MosquitoType.SPEEDSTER,
				MosquitoEntity.MosquitoType.STANDARD,
				MosquitoEntity.MosquitoType.GOLDEN,
			]


func _setup_hud_styles() -> void:
	var base_pill := timer_pill.get_theme_stylebox("panel")
	if base_pill is StyleBoxFlat:
		_pill_style = base_pill.duplicate() as StyleBoxFlat
		for p in [timer_pill, score_pill, paranoia_pill, hits_pill]:
			p.add_theme_stylebox_override("panel", _pill_style)

	var base_badge := bottom_left_badge.get_theme_stylebox("panel")
	if base_badge is StyleBoxFlat:
		_badge_style = base_badge.duplicate() as StyleBoxFlat
		bottom_left_badge.add_theme_stylebox_override("panel", _badge_style)
		_ar_scan_badge_style = base_badge.duplicate() as StyleBoxFlat
		_ar_scan_badge_style.border_color = Color(0.28, 0.90, 1.0, 0.96)
		ar_scan_badge.add_theme_stylebox_override("panel", _ar_scan_badge_style)

	var base_hint := hint_banner.get_theme_stylebox("panel")
	if base_hint is StyleBoxFlat:
		_hint_style = base_hint.duplicate() as StyleBoxFlat
		hint_banner.add_theme_stylebox_override("panel", _hint_style)

	var base_dark := darkness_banner.get_theme_stylebox("panel")
	if base_dark is StyleBoxFlat:
		_darkness_style = base_dark.duplicate() as StyleBoxFlat
		darkness_banner.add_theme_stylebox_override("panel", _darkness_style)

	var base_tut := tutorial_banner.get_theme_stylebox("panel")
	if base_tut is StyleBoxFlat:
		_tut_banner_style = base_tut.duplicate() as StyleBoxFlat
		tutorial_banner.add_theme_stylebox_override("panel", _tut_banner_style)

	var base_left := radar_left.get_theme_stylebox("panel")
	if base_left is StyleBoxFlat:
		_radar_left_style = base_left.duplicate() as StyleBoxFlat
		radar_left.add_theme_stylebox_override("panel", _radar_left_style)
	var base_right := radar_right.get_theme_stylebox("panel")
	if base_right is StyleBoxFlat:
		_radar_right_style = base_right.duplicate() as StyleBoxFlat
		radar_right.add_theme_stylebox_override("panel", _radar_right_style)

	if paranoia_bar != null:
		var base_bg := paranoia_bar.get_theme_stylebox("background")
		if base_bg is StyleBoxFlat:
			_paranoia_bg_style = base_bg.duplicate() as StyleBoxFlat
			paranoia_bar.add_theme_stylebox_override("background", _paranoia_bg_style)
		var base_fill := paranoia_bar.get_theme_stylebox("fill")
		if base_fill is StyleBoxFlat:
			_paranoia_fill_style = base_fill.duplicate() as StyleBoxFlat
			paranoia_bar.add_theme_stylebox_override("fill", _paranoia_fill_style)


func _on_viewport_resized() -> void:
	if not is_inside_tree():
		return
	_apply_hud_styling(false)
	_layout_center_and_cannon()
	_update_panorama()


func _place_hud_items(target_row: HBoxContainer, nodes: Array[Control]) -> void:
	for idx in range(nodes.size()):
		var node := nodes[idx]
		if node.get_parent() != target_row:
			node.reparent(target_row, false)
		target_row.move_child(node, idx)


func _set_style_metrics(sb: StyleBoxFlat, pad_x: float, pad_y: float, border_w: int, radius: int) -> void:
	if sb == null:
		return
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)


func _paranoia_color(level: float) -> Color:
	var t := clampf(level, 0.0, 1.0)
	var col_green := Color(0.18, 0.86, 0.34, 1.0)
	var col_yellow := Color(1.0, 0.84, 0.12, 1.0)
	var col_orange := Color(1.0, 0.44, 0.08, 1.0)
	var col_red := Color(0.95, 0.14, 0.14, 1.0)
	if t < 0.45:
		return col_green.lerp(col_yellow, t / 0.45)
	if t < 0.78:
		return col_yellow.lerp(col_orange, (t - 0.45) / 0.33)
	return col_orange.lerp(col_red, (t - 0.78) / 0.22)


func _update_paranoia_ui() -> void:
	if not _paranoia_enabled or paranoia_bar == null:
		return
	var level := clampf(_paranoia_display, 0.0, 1.0)
	paranoia_bar.value = level * 100.0
	var bar_col := _paranoia_color(level)
	if _paranoia_fill_style != null:
		if level <= 0.005:
			_paranoia_fill_style.bg_color = Color(bar_col.r, bar_col.g, bar_col.b, 0.0)
			_paranoia_fill_style.border_color = Color(0.06, 0.06, 0.08, 0.0)
		else:
			_paranoia_fill_style.bg_color = bar_col
			_paranoia_fill_style.border_color = Color(0.06, 0.06, 0.08, 1.0)
	if paranoia_label != null:
		if level > 0.72:
			var warn_t := clampf((level - 0.72) / 0.28, 0.0, 1.0)
			paranoia_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.12, 1.0).lerp(Color(0.86, 0.10, 0.10, 1.0), warn_t))
		else:
			paranoia_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.12, 1.0))


func _apply_hud_styling(update_hint_text: bool = false) -> void:
	var vp := get_viewport_rect().size
	var mode := GameState.get_ui_layout_mode(vp)
	var is_portrait := (mode == GameState.UI_MODE_PORTRAIT)
	var is_touch_land := (mode == GameState.UI_MODE_TOUCH_LANDSCAPE)
	var touch := GameState.is_touch_device() or is_portrait

	var display_font := GameState.get_display_font()
	var body_font := GameState.get_body_font()

	for lbl in [timer_label, score_label, hits_label, paranoia_label, mode_badge_label, ar_scan_label, tut_step_title, tut_popup_title, pause_title_label]:
		lbl.add_theme_font_override("font", display_font)
	hint_label.add_theme_font_override("font", body_font)
	_layout_darkness_banner()
	tut_step_body.add_theme_font_override("font", body_font)
	tut_popup_body.add_theme_font_override("font", body_font)
	paranoia_label.text = GameState.tr_text("paranoia_label")

	if is_portrait:
		hud_margin.add_theme_constant_override("margin_left", 24)
		hud_margin.add_theme_constant_override("margin_right", 24)
		hud_margin.add_theme_constant_override("margin_top", 24)
		hud_margin.add_theme_constant_override("margin_bottom", 24)

		top_hud_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_hud_vbox.add_theme_constant_override("separation", 14)

		top_row_1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row_1.alignment = BoxContainer.ALIGNMENT_END
		top_row_1.add_theme_constant_override("separation", 14)
		_place_hud_items(top_row_1, [timer_pill, score_pill, hits_pill])

		top_row_2.visible = true
		top_row_2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row_2.alignment = BoxContainer.ALIGNMENT_END
		top_row_2.add_theme_constant_override("separation", 14)
		_place_hud_items(top_row_2, [camera_btn, mute_btn, menu_btn])

		top_row_3.visible = _paranoia_enabled
		top_row_3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row_3.alignment = BoxContainer.ALIGNMENT_END
		top_row_3.add_theme_constant_override("separation", 14)
		_place_hud_items(top_row_3, [paranoia_pill])

		_set_style_metrics(_pill_style, 26.0, 16.0, 5, 24)
		timer_hbox.add_theme_constant_override("separation", 14)
		hits_hbox.add_theme_constant_override("separation", 14)
		timer_icon.custom_minimum_size = Vector2(64, 64)
		mosquito_icon.custom_minimum_size = Vector2(64, 64)

		for lbl in [timer_label, score_label, hits_label]:
			lbl.add_theme_font_size_override("font_size", 60)

		paranoia_hbox.add_theme_constant_override("separation", 18)
		paranoia_label.add_theme_font_size_override("font_size", 54)
		paranoia_bar.custom_minimum_size = Vector2(420, 48)
		if _paranoia_bg_style != null:
			_paranoia_bg_style.set_border_width_all(4)
			_paranoia_bg_style.set_corner_radius_all(14)
		if _paranoia_fill_style != null:
			_paranoia_fill_style.set_border_width_all(3)
			_paranoia_fill_style.set_corner_radius_all(12)

		camera_btn.add_theme_font_size_override("font_size", 50)
		mute_btn.add_theme_font_size_override("font_size", 50)
		menu_btn.add_theme_font_size_override("font_size", 50)
		pause_btn.add_theme_font_size_override("font_size", 50)
		camera_btn.custom_minimum_size = Vector2(310, 132)
		mute_btn.custom_minimum_size = Vector2(260, 132)
		menu_btn.custom_minimum_size = Vector2(240, 132)
		pause_btn.custom_minimum_size = Vector2(210, 132)

		_set_style_metrics(_badge_style, 26.0, 16.0, 4, 20)
		mode_badge_label.add_theme_font_size_override("font_size", 46)
		_set_style_metrics(_ar_scan_badge_style, 24.0, 14.0, 4, 18)
		ar_scan_label.add_theme_font_size_override("font_size", 40)

		_set_style_metrics(_hint_style, 28.0, 18.0, 4, 20)
		hint_label.add_theme_font_size_override("font_size", 40)
		hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint_label.custom_minimum_size = Vector2(clampf(vp.x - 104.0, 560.0, 1080.0), 0.0)
		hint_anchor.add_theme_constant_override("margin_top", 424 if _paranoia_enabled else 302)

		_set_style_metrics(_tut_banner_style, 30.0, 20.0, 5, 22)
		tut_step_title.add_theme_font_size_override("font_size", 52)
		tut_step_title.add_theme_constant_override("outline_size", 7)
		tut_step_body.add_theme_font_size_override("font_size", 40)
		tut_step_body.custom_minimum_size = Vector2(clampf(vp.x - 112.0, 560.0, 1080.0), 0.0)
		tutorial_anchor.add_theme_constant_override("margin_top", 180)

		tut_popup_card.custom_minimum_size = Vector2(clampf(vp.x - 64.0, 600.0, 1180.0), 0)
		tut_popup_title.add_theme_font_size_override("font_size", 72)
		tut_popup_title.add_theme_constant_override("outline_size", 10)
		tut_popup_body.add_theme_font_size_override("font_size", 42)
		tut_popup_btn_grid.columns = 1
		tut_start_hunt_btn.add_theme_font_size_override("font_size", 54)
		tut_start_hunt_btn.custom_minimum_size = Vector2(440, 132)
		tut_main_menu_btn.add_theme_font_size_override("font_size", 50)
		tut_main_menu_btn.custom_minimum_size = Vector2(440, 124)

		pause_card.custom_minimum_size = Vector2(clampf(vp.x - 100.0, 620.0, 1080.0), 0)
		pause_title_label.add_theme_font_size_override("font_size", 82)
		pause_title_label.add_theme_constant_override("outline_size", 11)
		pause_resume_btn.add_theme_font_size_override("font_size", 56)
		pause_resume_btn.custom_minimum_size = Vector2(460, 138)
		pause_quit_btn.add_theme_font_size_override("font_size", 50)
		pause_quit_btn.custom_minimum_size = Vector2(460, 128)

		_set_style_metrics(_radar_left_style, 20.0, 14.0, 5, 24)
		_set_style_metrics(_radar_right_style, 20.0, 14.0, 5, 24)
		radar_left_label.add_theme_font_size_override("font_size", 52)
		radar_right_label.add_theme_font_size_override("font_size", 52)
	elif is_touch_land:
		hud_margin.add_theme_constant_override("margin_left", 20)
		hud_margin.add_theme_constant_override("margin_right", 20)
		hud_margin.add_theme_constant_override("margin_top", 16)
		hud_margin.add_theme_constant_override("margin_bottom", 16)

		top_hud_vbox.size_flags_horizontal = Control.SIZE_SHRINK_END
		top_hud_vbox.add_theme_constant_override("separation", 10)

		top_row_1.size_flags_horizontal = Control.SIZE_SHRINK_END
		top_row_1.alignment = BoxContainer.ALIGNMENT_END
		top_row_1.add_theme_constant_override("separation", 12)
		_place_hud_items(top_row_1, [timer_pill, score_pill, paranoia_pill, hits_pill, camera_btn, mute_btn, menu_btn])
		top_row_2.visible = false
		top_row_3.visible = false

		_set_style_metrics(_pill_style, 18.0, 9.0, 3, 16)
		timer_hbox.add_theme_constant_override("separation", 10)
		hits_hbox.add_theme_constant_override("separation", 10)
		timer_icon.custom_minimum_size = Vector2(36, 36)
		mosquito_icon.custom_minimum_size = Vector2(36, 36)

		for lbl in [timer_label, score_label, hits_label]:
			lbl.add_theme_font_size_override("font_size", 32)

		paranoia_hbox.add_theme_constant_override("separation", 10)
		paranoia_label.add_theme_font_size_override("font_size", 28)
		paranoia_bar.custom_minimum_size = Vector2(170, 28)
		if _paranoia_bg_style != null:
			_paranoia_bg_style.set_border_width_all(3)
			_paranoia_bg_style.set_corner_radius_all(8)
		if _paranoia_fill_style != null:
			_paranoia_fill_style.set_border_width_all(2)
			_paranoia_fill_style.set_corner_radius_all(6)

		camera_btn.add_theme_font_size_override("font_size", 26)
		mute_btn.add_theme_font_size_override("font_size", 26)
		menu_btn.add_theme_font_size_override("font_size", 26)
		pause_btn.add_theme_font_size_override("font_size", 26)
		camera_btn.custom_minimum_size = Vector2(150, 76)
		mute_btn.custom_minimum_size = Vector2(134, 76)
		menu_btn.custom_minimum_size = Vector2(134, 76)
		pause_btn.custom_minimum_size = Vector2(126, 76)

		_set_style_metrics(_badge_style, 16.0, 8.0, 3, 12)
		mode_badge_label.add_theme_font_size_override("font_size", 24)
		_set_style_metrics(_ar_scan_badge_style, 15.0, 7.0, 3, 12)
		ar_scan_label.add_theme_font_size_override("font_size", 22)

		_set_style_metrics(_hint_style, 20.0, 10.0, 3, 14)
		hint_label.add_theme_font_size_override("font_size", 22)
		hint_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		hint_label.custom_minimum_size = Vector2.ZERO
		hint_anchor.add_theme_constant_override("margin_top", 104)

		_set_style_metrics(_tut_banner_style, 22.0, 12.0, 4, 16)
		tut_step_title.add_theme_font_size_override("font_size", 28)
		tut_step_title.add_theme_constant_override("outline_size", 4)
		tut_step_body.add_theme_font_size_override("font_size", 21)
		tut_step_body.custom_minimum_size = Vector2(clampf(vp.x - 160.0, 480.0, 760.0), 0.0)
		tutorial_anchor.add_theme_constant_override("margin_top", 98)

		tut_popup_card.custom_minimum_size = Vector2(clampf(vp.x - 80.0, 620.0, 820.0), 0)
		tut_popup_title.add_theme_font_size_override("font_size", 50)
		tut_popup_title.add_theme_constant_override("outline_size", 8)
		tut_popup_body.add_theme_font_size_override("font_size", 24)
		tut_popup_btn_grid.columns = 2
		tut_start_hunt_btn.add_theme_font_size_override("font_size", 32)
		tut_start_hunt_btn.custom_minimum_size = Vector2(260, 72)
		tut_main_menu_btn.add_theme_font_size_override("font_size", 30)
		tut_main_menu_btn.custom_minimum_size = Vector2(260, 72)

		pause_card.custom_minimum_size = Vector2(clampf(vp.x - 160.0, 480.0, 620.0), 0)
		pause_title_label.add_theme_font_size_override("font_size", 54)
		pause_title_label.add_theme_constant_override("outline_size", 9)
		pause_resume_btn.add_theme_font_size_override("font_size", 34)
		pause_resume_btn.custom_minimum_size = Vector2(360, 78)
		pause_quit_btn.add_theme_font_size_override("font_size", 30)
		pause_quit_btn.custom_minimum_size = Vector2(360, 72)

		_set_style_metrics(_radar_left_style, 14.0, 8.0, 3, 18)
		_set_style_metrics(_radar_right_style, 14.0, 8.0, 3, 18)
		radar_left_label.add_theme_font_size_override("font_size", 32)
		radar_right_label.add_theme_font_size_override("font_size", 32)
	else:
		hud_margin.add_theme_constant_override("margin_left", 20)
		hud_margin.add_theme_constant_override("margin_right", 20)
		hud_margin.add_theme_constant_override("margin_top", 18)
		hud_margin.add_theme_constant_override("margin_bottom", 18)

		top_hud_vbox.size_flags_horizontal = Control.SIZE_SHRINK_END
		top_hud_vbox.add_theme_constant_override("separation", 10)

		top_row_1.size_flags_horizontal = Control.SIZE_SHRINK_END
		top_row_1.alignment = BoxContainer.ALIGNMENT_END
		top_row_1.add_theme_constant_override("separation", 10)
		_place_hud_items(top_row_1, [timer_pill, score_pill, paranoia_pill, hits_pill, camera_btn, mute_btn, menu_btn])
		top_row_2.visible = false
		top_row_3.visible = false

		_set_style_metrics(_pill_style, 14.0, 6.0, 3, 14)
		timer_hbox.add_theme_constant_override("separation", 8)
		hits_hbox.add_theme_constant_override("separation", 8)
		timer_icon.custom_minimum_size = Vector2(28, 28)
		mosquito_icon.custom_minimum_size = Vector2(28, 28)

		for lbl in [timer_label, score_label, hits_label]:
			lbl.add_theme_font_size_override("font_size", 24)

		paranoia_hbox.add_theme_constant_override("separation", 8)
		paranoia_label.add_theme_font_size_override("font_size", 22)
		paranoia_bar.custom_minimum_size = Vector2(124, 22)
		if _paranoia_bg_style != null:
			_paranoia_bg_style.set_border_width_all(3)
			_paranoia_bg_style.set_corner_radius_all(8)
		if _paranoia_fill_style != null:
			_paranoia_fill_style.set_border_width_all(2)
			_paranoia_fill_style.set_corner_radius_all(6)

		camera_btn.add_theme_font_size_override("font_size", 19)
		mute_btn.add_theme_font_size_override("font_size", 19)
		menu_btn.add_theme_font_size_override("font_size", 19)
		pause_btn.add_theme_font_size_override("font_size", 19)
		camera_btn.custom_minimum_size = Vector2(104, 44)
		mute_btn.custom_minimum_size = Vector2(96, 44)
		menu_btn.custom_minimum_size = Vector2(96, 44)
		pause_btn.custom_minimum_size = Vector2(104, 44)

		_set_style_metrics(_badge_style, 12.0, 6.0, 2, 10)
		mode_badge_label.add_theme_font_size_override("font_size", 18)
		_set_style_metrics(_ar_scan_badge_style, 12.0, 5.0, 2, 10)
		ar_scan_label.add_theme_font_size_override("font_size", 16)

		_set_style_metrics(_hint_style, 18.0, 8.0, 3, 12)
		hint_label.add_theme_font_size_override("font_size", 17)
		hint_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		hint_label.custom_minimum_size = Vector2.ZERO
		hint_anchor.add_theme_constant_override("margin_top", 66)

		_set_style_metrics(_tut_banner_style, 20.0, 10.0, 4, 14)
		tut_step_title.add_theme_font_size_override("font_size", 25)
		tut_step_title.add_theme_constant_override("outline_size", 4)
		tut_step_body.add_theme_font_size_override("font_size", 18)
		tut_step_body.custom_minimum_size = Vector2(clampf(vp.x - 240.0, 460.0, 680.0), 0.0)
		tutorial_anchor.add_theme_constant_override("margin_top", 66)

		tut_popup_card.custom_minimum_size = Vector2(clampf(vp.x - 100.0, 560.0, 680.0), 0)
		tut_popup_title.add_theme_font_size_override("font_size", 44)
		tut_popup_title.add_theme_constant_override("outline_size", 8)
		tut_popup_body.add_theme_font_size_override("font_size", 20)
		tut_popup_btn_grid.columns = 2
		tut_start_hunt_btn.add_theme_font_size_override("font_size", 26)
		tut_start_hunt_btn.custom_minimum_size = Vector2(240, 56)
		tut_main_menu_btn.add_theme_font_size_override("font_size", 24)
		tut_main_menu_btn.custom_minimum_size = Vector2(240, 56)

		pause_card.custom_minimum_size = Vector2(460, 0)
		pause_title_label.add_theme_font_size_override("font_size", 48)
		pause_title_label.add_theme_constant_override("outline_size", 8)
		pause_resume_btn.add_theme_font_size_override("font_size", 28)
		pause_resume_btn.custom_minimum_size = Vector2(340, 62)
		pause_quit_btn.add_theme_font_size_override("font_size", 24)
		pause_quit_btn.custom_minimum_size = Vector2(340, 56)

		_set_style_metrics(_radar_left_style, 10.0, 6.0, 3, 16)
		_set_style_metrics(_radar_right_style, 10.0, 6.0, 3, 16)
		radar_left_label.add_theme_font_size_override("font_size", 24)
		radar_right_label.add_theme_font_size_override("font_size", 24)

	if update_hint_text:
		hint_label.text = GameState.tr_text("hint_touch") if touch else GameState.tr_text("hint_desktop")
	if _is_tutorial:
		_refresh_tutorial_text()


## A label that wraps its text needs a minimum width, otherwise it shrinks to one letter per line.
func _layout_darkness_banner() -> void:
	var vp := get_viewport_rect().size
	var mode := GameState.get_ui_layout_mode(vp)
	var font_size := 18
	var text_width := 620.0
	var top := 66
	if mode == GameState.UI_MODE_PORTRAIT:
		font_size = 40
		text_width = clampf(vp.x - 240.0, 480.0, 960.0)
		top = 424 if _paranoia_enabled else 302
		_set_style_metrics(_darkness_style, 28.0, 18.0, 4, 20)
	elif mode == GameState.UI_MODE_TOUCH_LANDSCAPE:
		font_size = 24
		text_width = clampf(vp.x - 320.0, 420.0, 820.0)
		top = 104
		_set_style_metrics(_darkness_style, 20.0, 10.0, 3, 14)
	else:
		_set_style_metrics(_darkness_style, 18.0, 8.0, 3, 12)
	if _is_tutorial:
		# Below the box with the instructions
		top = tutorial_anchor.get_theme_constant("margin_top") + int(tutorial_banner.size.y) + 14
	darkness_label.add_theme_font_override("font", GameState.get_body_font())
	darkness_label.add_theme_font_size_override("font_size", font_size)
	darkness_icon_label.add_theme_font_size_override("font_size", font_size + 4)
	darkness_label.custom_minimum_size = Vector2(text_width, 0.0)
	darkness_anchor.add_theme_constant_override("margin_top", top)


func _process(delta: float) -> void:
	if _round_finished or _is_paused:
		return

	_shoot_cooldown = maxf(0.0, _shoot_cooldown - delta)
	_paranoia_warn_cooldown = maxf(0.0, _paranoia_warn_cooldown - delta)
	_proximity_buzz_cooldown = maxf(0.0, _proximity_buzz_cooldown - delta)

	# Keyboard / Gamepad smooth aiming
	var aim_x := Input.get_axis("aim_left", "aim_right")
	var aim_y := Input.get_axis("aim_up", "aim_down")
	if absf(aim_x) > 0.01 or absf(aim_y) > 0.01:
		var dyaw := aim_x * KEY_AIM_SPEED_X * delta
		var dpitch := aim_y * KEY_AIM_SPEED_Y * delta
		_apply_camera_delta(dyaw, dpitch)

	# Timer: no timer pressure in Tutorial, count up in Time Attack, count down from 60s otherwise
	if _is_tutorial:
		if _tut_pending_step != TUT_NONE:
			_tut_step_delay = maxf(0.0, _tut_step_delay - delta)
			if _tut_step_delay <= 0.0:
				var next_step := _tut_pending_step
				_tut_pending_step = TUT_NONE
				_enter_tutorial_step(next_step)
	elif _is_time_attack:
		elapsed_time += delta
		var tenth_sec := int(floor(elapsed_time * 10.0))
		if tenth_sec != _last_tenth_sec:
			_last_tenth_sec = tenth_sec
			_update_hud()
	else:
		time_left = maxf(0.0, time_left - delta)
		var whole_sec := int(ceil(time_left))
		if whole_sec != _last_whole_sec:
			_last_whole_sec = whole_sec
			if whole_sec > 0 and whole_sec <= 10:
				AudioManager.play_sfx("tick", -4.0, 0.02)
			_update_hud()

		if time_left <= 0.0:
			_finish_round()
			return

	# Paranoia decays smoothly over time after a brief post-shot grace window (Medium, Hard, Time Attack)
	if _paranoia_enabled:
		if _paranoia_decay_delay > 0.0:
			_paranoia_decay_delay = maxf(0.0, _paranoia_decay_delay - delta)
		elif paranoia > 0.0:
			paranoia = maxf(0.0, paranoia - paranoia_decay_rate * delta)
		_paranoia_display = lerpf(_paranoia_display, paranoia, clampf(delta * 14.0, 0.0, 1.0))
		if absf(_paranoia_display - paranoia) < 0.002:
			_paranoia_display = paranoia
		if paranoia < 0.55:
			_prev_paranoia_high = false
		_update_paranoia_ui()

	# Fade out initial controls hint
	if _hint_timer > 0.0:
		_hint_timer -= delta
		if _hint_timer < 1.0:
			hint_banner.modulate.a = clampf(_hint_timer, 0.0, 1.0)
		if _hint_timer <= 0.0:
			hint_banner.visible = false

	_update_screen_feedback(delta)

	var world_delta := delta
	if _hit_stop_timer > 0.0:
		_hit_stop_timer = maxf(0.0, _hit_stop_timer - delta)
		world_delta = delta * 0.08

	_layout_center_and_cannon()
	_update_panorama()
	_update_ar_egg_laying(world_delta)
	_update_mosquitos(world_delta)
	_update_ar_scan_visuals(delta)


func _trigger_screen_shake(intensity: float, duration: float, kick: Vector2 = Vector2.ZERO, freq: float = 48.0) -> void:
	if intensity >= _shake_intensity or _shake_timer <= 0.0:
		_shake_intensity = intensity
		_shake_duration = maxf(0.02, duration)
		_shake_timer = _shake_duration
		_shake_freq = freq
	else:
		_shake_intensity = maxf(_shake_intensity, intensity)
		_shake_timer = maxf(_shake_timer, duration * 0.6)
	_shake_kick += kick


func _trigger_screen_flash(col: Color, duration: float) -> void:
	_flash_color = col
	_flash_duration = maxf(0.02, duration)
	_flash_timer = _flash_duration
	if screen_flash != null:
		screen_flash.visible = true
		screen_flash.color = col


func _update_screen_feedback(delta: float) -> void:
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var norm := clampf(_shake_timer / maxf(0.01, _shake_duration), 0.0, 1.0)
		var falloff := norm * norm
		_shake_phase += delta * _shake_freq
		var amp := _shake_intensity * falloff
		var osc := Vector2(
			sin(_shake_phase * 1.13 + 0.4) * amp + randf_range(-0.35, 0.35) * amp,
			cos(_shake_phase * 1.47 + 1.1) * amp + randf_range(-0.35, 0.35) * amp
		)
		_shake_kick = _shake_kick.lerp(Vector2.ZERO, clampf(delta * 26.0, 0.0, 1.0))
		_shake_offset = osc + _shake_kick
	else:
		_shake_intensity = 0.0
		_shake_kick = _shake_kick.lerp(Vector2.ZERO, clampf(delta * 26.0, 0.0, 1.0))
		if _shake_kick.length_squared() < 0.04:
			_shake_kick = Vector2.ZERO
			_shake_offset = Vector2.ZERO
		else:
			_shake_offset = _shake_kick

	# Apply visual-only offsets so AR camera motion, HUD bounds, and aiming coordinates stay untouched
	if mosquito_layer != null:
		mosquito_layer.position = _shake_offset
	if effects_layer != null:
		effects_layer.position = _shake_offset
	if room_backdrop != null:
		room_backdrop.position = _shake_offset * 0.62

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if screen_flash != null:
			var ft := clampf(_flash_timer / maxf(0.01, _flash_duration), 0.0, 1.0)
			screen_flash.visible = true
			screen_flash.color = Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_color.a * ft * ft)
	elif screen_flash != null and screen_flash.visible:
		screen_flash.color.a = 0.0
		screen_flash.visible = false


func _layout_center_and_cannon() -> void:
	var vp := get_viewport_rect().size
	crosshair.position = vp * 0.5 + _shake_offset * 0.30
	cannon.position = Vector2(vp.x * 0.5, vp.y - 78.0) + _shake_offset * 0.45


func _apply_camera_delta(dyaw: float, dpitch: float) -> void:
	cam_yaw = wrapf(cam_yaw + dyaw, -PI, PI)
	cam_pitch = clampf(cam_pitch + dpitch, -MAX_PITCH, MAX_PITCH)
	if cannon != null:
		cannon.apply_aim_sway(dyaw)


func _update_panorama() -> void:
	if camera_controller.is_camera_active and camera_controller.has_live_frame and camera_feed_rect.texture != null:
		panorama_a.visible = false
		panorama_b.visible = false
		camera_feed_rect.visible = true
		return

	panorama_a.visible = true
	panorama_b.visible = true
	camera_feed_rect.visible = false

	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0 or panorama_a.texture == null:
		return

	var tex := panorama_a.texture
	var tex_w := maxf(1.0, float(tex.get_width()))
	var tex_h := maxf(1.0, float(tex.get_height()))
	var pan_h := vp.y * 1.45
	var pan_w := maxf(vp.x * 2.2, pan_h * (tex_w / tex_h))
	var scale_vec := Vector2(pan_w / tex_w, pan_h / tex_h)

	var u := fposmod(cam_yaw / TAU, 1.0)
	var offset_x := -u * pan_w
	var pitch_norm := cam_pitch / MAX_PITCH
	var max_shift_y := (pan_h - vp.y) * 0.48
	var offset_y := -(pan_h - vp.y) * 0.5 - pitch_norm * max_shift_y

	panorama_a.position = Vector2(offset_x, offset_y)
	panorama_a.scale = scale_vec
	panorama_b.position = Vector2(offset_x + pan_w, offset_y)
	panorama_b.scale = scale_vec


func _camera_uv_to_screen_pos(uv: Vector2, vp: Vector2) -> Vector2:
	var tex := camera_feed_rect.texture
	if tex == null:
		return Vector2(uv.x * vp.x, uv.y * vp.y)
	var tex_size := tex.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return Vector2(uv.x * vp.x, uv.y * vp.y)
	# Match TextureRect STRETCH_KEEP_ASPECT_COVERED mapping
	var scale_f := maxf(vp.x / tex_size.x, vp.y / tex_size.y)
	var drawn_size := tex_size * scale_f
	var offset := (vp - drawn_size) * 0.5
	return offset + Vector2(uv.x * drawn_size.x, uv.y * drawn_size.y)


func _get_camera_draw_rect(vp: Vector2) -> Rect2:
	var tex := camera_feed_rect.texture
	if tex == null:
		return Rect2(Vector2.ZERO, vp)
	var tex_size := tex.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return Rect2(Vector2.ZERO, vp)
	var scale_f := maxf(vp.x / tex_size.x, vp.y / tex_size.y)
	var drawn_size := tex_size * scale_f
	var offset := (vp - drawn_size) * 0.5
	return Rect2(offset, drawn_size)


func _update_ar_scan_visuals(delta: float) -> void:
	var show_depth := GameState.show_depth_overlay
	var ar_live := (
		not _is_tutorial
		and not _round_finished
		and camera_controller.is_camera_active
		and camera_controller.has_live_frame
	)
	var show_depth_live := show_depth and ar_live
	if bottom_left_badge != null:
		bottom_left_badge.visible = show_depth
	if camera_btn != null:
		camera_btn.visible = show_depth
	if ar_scan_overlay != null:
		ar_scan_overlay.visible = show_depth_live
	if ar_scan_badge != null:
		ar_scan_badge.visible = show_depth_live
	if not show_depth_live:
		return

	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return

	var scan_status: Dictionary = camera_controller.get_depth_scan_status()
	var has_depth := bool(scan_status.get("has_depth", false))
	var cam_rect := _get_camera_draw_rect(vp)

	if ar_scan_overlay != null:
		ar_scan_overlay.update_depth_overlay(
			delta,
			vp,
			cam_rect,
			camera_controller.get_depth_map(),
			camera_controller.get_depth_confidence(),
			camera_controller.get_depth_grid_size(),
			has_depth
		)

	# Update compact bottom-left depth status badge only when Depth Display is enabled
	var kf_count := int(scan_status.get("keyframe_count", 0))
	var max_kf := int(scan_status.get("max_keyframes", 6))
	var edge_cnt := int(scan_status.get("edge_count", 0))
	if ar_scan_label != null:
		if has_depth:
			ar_scan_label.text = GameState.tr_text("ar_scan_locked") % edge_cnt
			ar_scan_label.add_theme_color_override("font_color", Color(0.36, 1.0, 0.58, 1.0))
			if _ar_scan_badge_style != null:
				_ar_scan_badge_style.border_color = Color(0.32, 0.98, 0.56, 0.96)
		elif edge_cnt > 0 and kf_count >= 1:
			ar_scan_label.text = GameState.tr_text("ar_scan_edges_only") % edge_cnt
			ar_scan_label.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0, 1.0))
			if _ar_scan_badge_style != null:
				_ar_scan_badge_style.border_color = Color(0.30, 0.88, 1.0, 0.96)
		elif kf_count > 0:
			ar_scan_label.text = GameState.tr_text("ar_scan_capturing") % [kf_count, max_kf]
			ar_scan_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30, 1.0))
			if _ar_scan_badge_style != null:
				_ar_scan_badge_style.border_color = Color(1.0, 0.86, 0.24, 0.96)
		else:
			ar_scan_label.text = GameState.tr_text("ar_scan_pan")
			ar_scan_label.add_theme_color_override("font_color", Color(0.55, 0.95, 1.0, 1.0))
			if _ar_scan_badge_style != null:
				_ar_scan_badge_style.border_color = Color(0.30, 0.88, 1.0, 0.96)


func _update_ar_egg_laying(delta: float) -> void:
	if _is_tutorial or _round_finished:
		return
	if not (camera_controller.is_camera_active and camera_controller.has_live_frame):
		return

	_egg_assign_timer -= delta
	if _egg_assign_timer > 0.0:
		return
	_egg_assign_timer = randf_range(3.8, 6.0)

	# Keep active egg clusters and simultaneous egg-layers bounded
	var active_eggs := 0
	for c in _egg_clusters:
		if is_instance_valid(c) and c.is_alive:
			active_eggs += 1
	if active_eggs >= MAX_EGG_CLUSTERS:
		return

	var active_layers := 0
	for m in _mosquitos:
		if is_instance_valid(m) and (m.state == MosquitoEntity.State.APPROACHING_EDGE or m.state == MosquitoEntity.State.LAYING_EGGS):
			active_layers += 1
	if active_layers >= 1:
		return

	var spots: Array[Dictionary] = camera_controller.get_vertical_edge_landing_spots()
	if spots.is_empty():
		return

	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return

	# Try top detected vertical-edge spots (prefer spots inside the comfortable visible frame)
	var chosen_yaw := 0.0
	var chosen_pitch := 0.0
	var chosen_depth := 1.0
	var chosen_side := 1.0
	var found_spot := false
	for i in range(mini(spots.size(), 4)):
		var spot: Dictionary = spots[i]
		var uv: Vector2 = spot.get("screen_uv", Vector2(0.5, 0.5))
		var sp := _camera_uv_to_screen_pos(uv, vp)
		if sp.x < vp.x * 0.14 or sp.x > vp.x * 0.86 or sp.y < vp.y * 0.18 or sp.y > vp.y * 0.82:
			continue
		var nx := (sp.x / vp.x - 0.5) * 2.0
		var ny := (sp.y / vp.y - 0.5) * 2.0
		var cand_yaw := wrapf(cam_yaw + nx * FOV_X_RAD * 0.5, -PI, PI)
		var cand_pitch := clampf(cam_pitch + ny * FOV_Y_RAD * 0.5, -0.34, 0.34)
		var cand_depth := clampf(float(spot.get("scale", 1.0)), 0.76, 1.24)
		var cand_side := float(spot.get("edge_side", 1.0))

		var occupied := false
		for c in _egg_clusters:
			if is_instance_valid(c) and c.is_alive:
				var dy := absf(wrapf(c.world_yaw - cand_yaw, -PI, PI))
				var dp := absf(c.world_pitch - cand_pitch)
				if dy < 0.20 and dp < 0.18:
					occupied = true
					break
		if not occupied:
			chosen_yaw = cand_yaw
			chosen_pitch = cand_pitch
			chosen_depth = cand_depth
			chosen_side = cand_side
			found_spot = true
			break

	if not found_spot:
		return

	# Pick the closest eligible flying mosquito to fly to the vertical edge
	var best_bug: MosquitoEntity = null
	var best_ang := 1e9
	for m in _mosquitos:
		if not is_instance_valid(m) or not m.can_start_egg_laying():
			continue
		var ang_dist := absf(wrapf(m.world_yaw - chosen_yaw, -PI, PI)) + absf(m.world_pitch - chosen_pitch)
		if ang_dist < best_ang:
			best_ang = ang_dist
			best_bug = m

	if best_bug != null and best_bug.start_approach_edge(chosen_yaw, chosen_pitch, chosen_depth, chosen_side):
		AudioManager.play_sfx("egg_lay_start", -3.0, 0.08)


func _on_mosquito_egg_laying_started(_mosquito: MosquitoEntity) -> void:
	if _round_finished or _is_tutorial:
		return
	AudioManager.play_sfx("egg_lay_start", -1.5, 0.06)


func _on_mosquito_egg_cluster_laid(
	_mosquito: MosquitoEntity,
	yaw: float,
	pitch: float,
	depth: float,
	edge_side: float
) -> void:
	if _round_finished or _is_tutorial:
		return
	AudioManager.play_sfx("egg_laid", -1.0, 0.08)
	var cluster := EGG_CLUSTER_SCENE.instantiate() as EggClusterEntity
	mosquito_layer.add_child(cluster)
	var hatch_sec := 7.0
	var spawn_cnt := 2
	match GameState.difficulty:
		GameState.DIFF_EASY:
			hatch_sec = 8.5
			spawn_cnt = 2
		GameState.DIFF_HARD:
			hatch_sec = 5.5
			spawn_cnt = 3
		_:
			hatch_sec = 7.0
			spawn_cnt = 2
	cluster.setup(yaw, pitch, depth, edge_side, hatch_sec, spawn_cnt)
	cluster.hatched.connect(_on_egg_cluster_hatched)
	_egg_clusters.append(cluster)


func _on_egg_cluster_hatched(cluster: EggClusterEntity) -> void:
	if not is_instance_valid(cluster):
		return
	var c_yaw := cluster.world_yaw
	var c_pitch := cluster.world_pitch
	var c_depth := cluster.world_depth
	var c_pos := cluster.position
	var was_on_screen := cluster.is_on_screen
	var desired_spawn := cluster.spawn_count
	_egg_clusters.erase(cluster)
	cluster.queue_free()

	if _round_finished or _is_tutorial:
		return

	var allowed_spawn := desired_spawn
	if not _is_time_attack:
		allowed_spawn = mini(desired_spawn, maxi(0, MAX_SWARM_MOSQUITOS - _mosquitos.size()))

	var spawned := 0
	for i in range(allowed_spawn):
		var baby := MOSQUITO_SCENE.instantiate() as MosquitoEntity
		mosquito_layer.add_child(baby)
		baby.apply_difficulty_config(_diff_config)
		baby.mosquito_type = _pick_next_mosquito_type(baby)
		var yaw_jitter := randf_range(-0.14, 0.14)
		var pitch_jitter := randf_range(-0.10, 0.10)
		baby.place_in_front(c_yaw, yaw_jitter, clampf(c_pitch + pitch_jitter, -0.32, 0.32), c_depth)
		baby.fell_off_screen.connect(_on_mosquito_fell_off)
		baby.egg_laying_started.connect(_on_mosquito_egg_laying_started)
		baby.egg_cluster_laid.connect(_on_mosquito_egg_cluster_laid)
		_mosquitos.append(baby)
		spawned += 1

	if spawned > 0 and _is_time_attack:
		_remaining_mosquitos += spawned
		_target_mosquitos += spawned
		_update_hud()

	AudioManager.play_sfx("egg_hatch", -0.5, 0.08)
	if was_on_screen:
		_spawn_hit_particles(c_pos, ComicParticleBurst.BurstKind.EGG_HATCH, maxf(0.85, c_depth))
		_spawn_comic_burst(c_pos, "egg_hatch", "", 1.05, Color(1.0, 0.78, 0.56, 1.0), Color(0.95, 0.24, 0.12, 1.0))
		if spawned > 0:
			_spawn_floating_text(
				c_pos + Vector2(0.0, -54.0),
				GameState.tr_text("callout_eggs_hatched") % spawned,
				Color(1.0, 0.44, 0.20, 1.0),
				1.12
			)


func _update_mosquitos(delta: float) -> void:
	var vp := get_viewport_rect().size
	var center := vp * 0.5
	var locked := false
	var best_left: MosquitoEntity = null
	var best_right: MosquitoEntity = null

	var active_paranoia := paranoia if _paranoia_enabled else 0.0
	var closest_bug: MosquitoEntity = null
	var closest_bug_dist := 1e9
	for m in _mosquitos:
		if not is_instance_valid(m):
			continue
		m.update_mosquito(delta, cam_yaw, cam_pitch, vp, FOV_X_RAD, FOV_Y_RAD, active_paranoia)
		if m.is_shootable():
			if m.is_on_screen:
				var dist := m.position.distance_to(center)
				if dist < closest_bug_dist:
					closest_bug_dist = dist
					closest_bug = m
				if dist <= (crosshair.outer_radius + m.current_screen_radius * 0.65):
					locked = true
			else:
				if m.screen_dir_hint < 0.0:
					best_left = _choose_radar_target(best_left, m)
				elif m.screen_dir_hint > 0.0:
					best_right = _choose_radar_target(best_right, m)

	if not _is_tutorial and _proximity_buzz_cooldown <= 0.0 and closest_bug != null:
		var prox_radius := crosshair.outer_radius + closest_bug.current_screen_radius * 1.45
		if closest_bug_dist <= prox_radius:
			if AudioManager.play_sfx_throttled("buzz_proximity", 1.8, -11.5, 0.08, closest_bug.get_buzz_pitch(), "mosquito_buzz"):
				_proximity_buzz_cooldown = randf_range(4.2, 7.0)

	# Update hatching egg clusters (iterate over a copy since hatching modifies _egg_clusters)
	var egg_left_urgent := false
	var egg_right_urgent := false
	var clusters_copy: Array[EggClusterEntity] = _egg_clusters.duplicate()
	for c in clusters_copy:
		if not is_instance_valid(c) or not c.is_alive:
			continue
		c.update_cluster(delta, cam_yaw, cam_pitch, vp, FOV_X_RAD, FOV_Y_RAD)
		if not is_instance_valid(c) or not c.is_alive:
			continue
		if c.is_on_screen:
			var dist := c.position.distance_to(center)
			if dist <= (crosshair.outer_radius + c.current_screen_radius * 0.72):
				locked = true
		else:
			if c.screen_dir_hint < 0.0:
				egg_left_urgent = true
			elif c.screen_dir_hint > 0.0:
				egg_right_urgent = true

	crosshair.set_locked_on(locked)
	_apply_radar_indicator(radar_left, _radar_left_style, radar_left_label, best_left, true, egg_left_urgent)
	_apply_radar_indicator(radar_right, _radar_right_style, radar_right_label, best_right, false, egg_right_urgent)

	if _is_tutorial and _tutorial_step == TUT_AIM and _tut_pending_step == TUT_NONE:
		if locked:
			_tut_aim_hold += delta
			if _tut_aim_hold >= 0.25:
				AudioManager.play_sfx("tick", -2.0, 0.04)
				_spawn_floating_text(center + Vector2(0.0, -56.0), GameState.tr_text("tut_locked_callout"), Color(0.32, 1.0, 0.56, 1.0), 1.15)
				_enter_tutorial_step(TUT_SHOOT)
		else:
			_tut_aim_hold = maxf(0.0, _tut_aim_hold - delta * 0.6)


func _choose_radar_target(current: MosquitoEntity, candidate: MosquitoEntity) -> MosquitoEntity:
	if current == null:
		return candidate
	# Highlight rare Gold-Koenigin and actively egg-laying mosquitos first
	var cur_gold := current.mosquito_type == MosquitoEntity.MosquitoType.GOLDEN
	var cand_gold := candidate.mosquito_type == MosquitoEntity.MosquitoType.GOLDEN
	if cand_gold and not cur_gold:
		return candidate
	if cur_gold and not cand_gold:
		return current
	var cur_nest := current.is_nesting_active()
	var cand_nest := candidate.is_nesting_active()
	if cand_nest and not cur_nest:
		return candidate
	if cur_nest and not cand_nest:
		return current
	if absf(candidate.screen_rel_yaw) < absf(current.screen_rel_yaw):
		return candidate
	return current


func _apply_radar_indicator(
	panel: PanelContainer,
	style: StyleBoxFlat,
	lbl: Label,
	target: MosquitoEntity,
	is_left: bool,
	has_urgent_egg: bool = false
) -> void:
	if target == null and not has_urgent_egg:
		panel.visible = false
		return
	panel.visible = true
	var arrow := "◀" if is_left else "▶"
	if target == null and has_urgent_egg:
		if style != null:
			style.bg_color = Color(0.58, 0.96, 0.24, 0.96)
		lbl.text = "◀ !" if is_left else "! ▶"
		lbl.add_theme_color_override("font_color", Color(0.06, 0.06, 0.08, 1.0))
		return
	if style != null:
		if has_urgent_egg or target.is_nesting_active():
			style.bg_color = Color(0.64, 0.98, 0.26, 0.96)
		else:
			style.bg_color = target.indicator_color
	if target.mosquito_type == MosquitoEntity.MosquitoType.GOLDEN:
		lbl.text = "◀ ★" if is_left else "★ ▶"
	elif has_urgent_egg or target.is_nesting_active():
		lbl.text = "◀ !" if is_left else "! ▶"
	else:
		lbl.text = arrow
	if target.mosquito_type == MosquitoEntity.MosquitoType.ARMORED and not target.is_nesting_active() and not has_urgent_egg:
		lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.98, 1.0))
	else:
		lbl.add_theme_color_override("font_color", Color(0.06, 0.06, 0.08, 1.0))


func _configure_web_multitouch_canvas() -> void:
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
	var body: Variant = doc.body
	if body is JavaScriptObject:
		var body_style: Variant = (body as JavaScriptObject).style
		if body_style is JavaScriptObject:
			(body_style as JavaScriptObject).touchAction = "none"
			(body_style as JavaScriptObject).overscrollBehavior = "none"


func _is_touch_suppressing_mouse() -> bool:
	if _aim_touch_index != -1 or not _active_touches.is_empty():
		return true
	return (Time.get_ticks_msec() * 0.001 - _last_touch_time) < 0.45


func _is_point_over_hud_button(pos: Vector2) -> bool:
	for btn in [pause_btn, camera_btn, mute_btn, menu_btn]:
		if btn != null and btn.is_visible_in_tree():
			if btn.get_global_rect().grow(6.0).has_point(pos):
				return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _round_finished or _is_paused:
		return

	if event.is_action_pressed("ui_cancel"):
		_open_pause_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("shoot"):
		_fire_cannon()
		get_viewport().set_input_as_handled()
		return

	# Consume 2-finger browser/trackpad pan & pinch gestures so they never shift the view
	if event is InputEventPanGesture or event is InputEventMagnifyGesture:
		get_viewport().set_input_as_handled()
		return

	# Touch controls:
	# - Active AR camera mode: any finger press fires immediately.
	# - Non-AR (Room) mode:
	#   * First active finger (_aim_touch_index) exclusively drags to aim without firing on touchdown.
	#   * Any additional finger press (index != _aim_touch_index) fires immediately without moving the camera.
	#   * Releasing _aim_touch_index after a short tap (moved <= TAP_MAX_DIST, no 2nd-finger shot) also fires.
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		var now := Time.get_ticks_msec() * 0.001
		_last_touch_time = now
		if te.pressed:
			if _is_point_over_hud_button(te.position):
				return
			_active_touches[te.index] = te.position
		else:
			if not _active_touches.has(te.index):
				return
			_active_touches.erase(te.index)

		if camera_controller.is_camera_active:
			if te.pressed:
				_fire_cannon()
			elif te.index == _aim_touch_index:
				_aim_touch_index = -1
				_aim_finger_used_multitouch = false
			get_viewport().set_input_as_handled()
			return

		if te.pressed:
			if _aim_touch_index == -1:
				_aim_touch_index = te.index
				_press_pos = te.position
				_press_time = now
				_press_moved = 0.0
				_aim_finger_used_multitouch = false
			elif te.index != _aim_touch_index:
				# Second (or additional) finger tap: fire immediately without moving the camera!
				_aim_finger_used_multitouch = true
				_fire_cannon()
		elif te.index == _aim_touch_index:
			var elapsed := now - _press_time
			var dist_from_start := te.position.distance_to(_press_pos)
			var used_multitouch := _aim_finger_used_multitouch
			_aim_touch_index = -1
			_aim_finger_used_multitouch = false
			if not used_multitouch and _press_moved <= TAP_MAX_DIST and dist_from_start <= TAP_MAX_DIST and elapsed <= TAP_MAX_TIME:
				_fire_cannon()
			# If another finger is still held on screen, promote it smoothly to aim finger
			if not _active_touches.is_empty():
				var remaining_keys: Array = _active_touches.keys()
				var next_idx: int = int(remaining_keys[0])
				_aim_touch_index = next_idx
				_press_pos = _active_touches[next_idx]
				_press_time = now
				_press_moved = TAP_MAX_DIST + 1.0
				_aim_finger_used_multitouch = true
		get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if not _active_touches.has(de.index) and _is_point_over_hud_button(de.position):
			return
		_last_touch_time = Time.get_ticks_msec() * 0.001
		_active_touches[de.index] = de.position
		if not camera_controller.is_camera_active:
			if _aim_touch_index == -1:
				_aim_touch_index = de.index
				_press_pos = de.position
				_press_time = _last_touch_time
				_press_moved = TAP_MAX_DIST + 1.0
				_aim_finger_used_multitouch = true
			if de.index == _aim_touch_index:
				var rel := de.relative.limit_length(420.0)
				_press_moved += rel.length()
				# Dragging finger right rotates camera left (natural world-pan feel)
				var sens := 0.0042
				_apply_camera_delta(-rel.x * sens, -rel.y * sens * 0.72)
		get_viewport().set_input_as_handled()
		return

	# Desktop mouse: ignore touch-emulated mouse events so touch never triggers mouse-click firing or fights drag
	if event is InputEventMouse:
		if event.device == InputEvent.DEVICE_ID_EMULATION or not _active_touches.is_empty() or _is_touch_suppressing_mouse():
			return

	if event is InputEventMouseMotion:
		var me := event as InputEventMouseMotion
		if _has_mouse_pos:
			var rel := me.position - _last_mouse_pos
			if rel.length() < 260.0:
				var sens := 0.0034
				_apply_camera_delta(rel.x * sens, rel.y * sens * 0.65)
		_last_mouse_pos = me.position
		_has_mouse_pos = true
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _is_point_over_hud_button(mb.position):
				return
			_fire_cannon()
			get_viewport().set_input_as_handled()


func _fire_cannon() -> void:
	if _round_finished or _is_paused or _shoot_cooldown > 0.0:
		return
	_shoot_cooldown = 0.14
	shots_fired += 1

	AudioManager.play_sfx("shoot", -3.0, 0.1)

	var center := get_viewport_rect().size * 0.5
	var hit_target: MosquitoEntity = null
	var hit_egg: EggClusterEntity = null
	var best_dist := 1e9
	var near_miss_bug: MosquitoEntity = null
	var near_miss_dist := 1e9

	for m in _mosquitos:
		if not is_instance_valid(m) or not m.is_shootable() or not m.is_on_screen:
			continue
		var dist := m.position.distance_to(center)
		if dist < near_miss_dist:
			near_miss_dist = dist
			near_miss_bug = m
		var max_hit_dist := crosshair.outer_radius + m.current_screen_radius * 0.72
		if dist <= max_hit_dist and dist < best_dist:
			best_dist = dist
			hit_target = m
			hit_egg = null

	for c in _egg_clusters:
		if not is_instance_valid(c) or not c.is_alive or not c.is_on_screen:
			continue
		var dist := c.position.distance_to(center)
		var max_hit_dist := crosshair.outer_radius + c.current_screen_radius * 0.78
		if dist <= max_hit_dist and dist < best_dist:
			best_dist = dist
			hit_egg = c
			hit_target = null

	var did_hit := (hit_egg != null or hit_target != null)
	if _paranoia_enabled:
		var p_gain := paranoia_per_hit if did_hit else paranoia_per_shot
		paranoia = clampf(paranoia + p_gain, 0.0, 1.0)
		_paranoia_decay_delay = paranoia_decay_grace * (0.5 if did_hit else 1.0)
		if paranoia >= 0.72 and not _prev_paranoia_high and _paranoia_warn_cooldown <= 0.0:
			_prev_paranoia_high = true
			_paranoia_warn_cooldown = 3.5
			AudioManager.play_sfx("paranoia_warn", -4.0, 0.06)

	if hit_egg != null:
		var egg_pos := hit_egg.position
		var egg_scale := maxf(0.85, hit_egg.world_depth)
		var egg_pts := hit_egg.points_value
		_egg_clusters.erase(hit_egg)
		hit_egg.destroy()

		hits += 1
		if not _is_time_attack:
			score += egg_pts

		cannon.fire_recoil(1.18, Color(0.62, 1.0, 0.34, 1.0))
		crosshair.trigger_shot_kick("hit")
		_trigger_screen_shake(12.0, 0.21, Vector2(0.0, 8.0), 50.0)
		_trigger_screen_flash(Color(0.62, 1.0, 0.34, 0.18), 0.10)
		_hit_stop_timer = 0.034
		AudioManager.play_sfx("egg_pop", -0.3, 0.10)
		_spawn_hit_particles(egg_pos, ComicParticleBurst.BurstKind.EGG_POP, egg_scale)
		_spawn_comic_burst(egg_pos, "egg_pop", "", 1.08, Color(0.76, 1.0, 0.56, 1.0), Color(0.12, 0.68, 0.18, 1.0))
		var egg_popup := GameState.tr_text("callout_egg_pop_ta") if _is_time_attack else (GameState.tr_text("callout_egg_pop") % egg_pts)
		_spawn_floating_text(egg_pos + Vector2(0.0, -52.0), egg_popup, Color(0.68, 1.0, 0.34, 1.0), 1.15)
	elif hit_target != null:
		var hit_pos := hit_target.position
		var hit_scale := maxf(0.75, hit_target.scale.x)
		var was_laying := hit_target.is_laying_eggs()
		var bonus_pts := hit_target.egg_laying_bonus_points if was_laying else 0
		var hit_res := hit_target.take_hit()
		if hit_res == MosquitoEntity.HitResult.ARMOR_CRACKED:
			# Distinct metallic armor-crack feedback: heavy thud shake, silver flash, spark/armor-chip burst
			cannon.fire_recoil(1.25, Color(0.9, 0.95, 1.0, 1.0))
			crosshair.trigger_shot_kick("armor")
			_trigger_screen_shake(14.0, 0.24, Vector2(0.0, 9.5), 34.0)
			_trigger_screen_flash(Color(0.9, 0.95, 1.0, 0.22), 0.12)
			_hit_stop_timer = 0.045

			AudioManager.play_sfx("armor_hit", -0.2, 0.07)
			_spawn_hit_particles(hit_pos, ComicParticleBurst.BurstKind.ARMOR_CRACK, hit_scale)
			_spawn_comic_burst(hit_pos, "armor_crack", "", 0.92, Color(0.84, 0.90, 1.0, 1.0), Color(0.72, 0.42, 1.0, 1.0))
			_spawn_helmet_debris(hit_pos, hit_scale)
			_spawn_floating_text(
				hit_pos + Vector2(0.0, -58.0),
				GameState.tr_text("callout_armor"),
				Color(0.92, 0.76, 1.0, 1.0),
				1.12
			)
		elif hit_res == MosquitoEntity.HitResult.DEFEATED:
			hits += 1
			var total_pts := hit_target.points_value + bonus_pts
			if _is_time_attack:
				_remaining_mosquitos = maxi(0, _remaining_mosquitos - 1)
			else:
				score += total_pts
			var popup_text := ""
			if _is_time_attack:
				popup_text = GameState.tr_text("callout_clear") if _remaining_mosquitos <= 0 else (GameState.tr_text("callout_remaining") % _remaining_mosquitos)
			elif was_laying:
				popup_text = GameState.tr_text("callout_nesting_bonus") % total_pts
			else:
				popup_text = "+%d" % total_pts
			var popup_scale := 1.24 if was_laying else 1.05
			match hit_target.mosquito_type:
				MosquitoEntity.MosquitoType.STANDARD:
					cannon.fire_recoil(1.15, Color(1.0, 0.95, 0.58, 1.0))
					crosshair.trigger_shot_kick("hit")
					_trigger_screen_shake(10.5, 0.19, Vector2(0.0, 7.0), 48.0)
					_trigger_screen_flash(Color(1.0, 0.96, 0.72, 0.15), 0.09)
					_hit_stop_timer = 0.032
					AudioManager.play_sfx("hit_standard", -0.5, 0.09)
					_spawn_hit_particles(hit_pos, ComicParticleBurst.BurstKind.STANDARD_KILL, hit_scale)
					_spawn_comic_burst(hit_pos, "nest_bonus" if was_laying else "standard", "", 1.12 if was_laying else 1.0, Color.WHITE, Color(1.0, 0.16, 0.12, 1.0))
				MosquitoEntity.MosquitoType.SPEEDSTER:
					cannon.fire_recoil(1.22, Color(0.45, 1.0, 0.75, 1.0))
					crosshair.trigger_shot_kick("speedster")
					_trigger_screen_shake(13.5, 0.23, Vector2(0.0, 8.0), 62.0)
					_trigger_screen_flash(Color(0.42, 1.0, 0.78, 0.19), 0.11)
					_hit_stop_timer = 0.038
					AudioManager.play_sfx("hit_speedster", -0.5, 0.10)
					_spawn_hit_particles(hit_pos, ComicParticleBurst.BurstKind.SPEEDSTER_KILL, hit_scale)
					_spawn_comic_burst(hit_pos, "nest_bonus" if was_laying else "speedster", "", 1.18 if was_laying else 1.12, Color(0.76, 1.0, 0.88, 1.0), Color(0.08, 0.72, 0.34, 1.0))
					if not _is_time_attack and not was_laying:
						popup_text = GameState.tr_text("callout_speedster") % total_pts
					popup_scale = maxf(popup_scale, 1.12)
				MosquitoEntity.MosquitoType.ARMORED:
					cannon.fire_recoil(1.36, Color(1.0, 0.72, 0.85, 1.0))
					crosshair.trigger_shot_kick("armored_kill")
					_trigger_screen_shake(17.5, 0.28, Vector2(0.0, 12.0), 40.0)
					_trigger_screen_flash(Color(1.0, 0.65, 0.85, 0.22), 0.13)
					_hit_stop_timer = 0.052
					AudioManager.play_sfx("hit_armored", -0.2, 0.07)
					_spawn_hit_particles(hit_pos, ComicParticleBurst.BurstKind.ARMORED_KILL, hit_scale)
					_spawn_comic_burst(hit_pos, "nest_bonus" if was_laying else "armored_kill", "", 1.24 if was_laying else 1.22, Color(1.0, 0.82, 0.94, 1.0), Color(0.76, 0.12, 0.44, 1.0))
					if not _is_time_attack and not was_laying:
						popup_text = "+%d" % total_pts
					popup_scale = maxf(popup_scale, 1.22)
				MosquitoEntity.MosquitoType.GOLDEN:
					cannon.fire_recoil(1.45, Color(1.0, 0.94, 0.32, 1.0))
					crosshair.trigger_shot_kick("golden")
					_trigger_screen_shake(19.5, 0.34, Vector2(0.0, 13.0), 46.0)
					_trigger_screen_flash(Color(1.0, 0.94, 0.42, 0.26), 0.16)
					_hit_stop_timer = 0.060
					AudioManager.play_sfx("hit_golden", -0.2, 0.04)
					_spawn_hit_particles(hit_pos, ComicParticleBurst.BurstKind.GOLDEN_KILL, hit_scale * 1.1)
					_spawn_comic_burst(hit_pos, "golden", "", 1.34, Color(1.0, 0.95, 0.55, 1.0), Color(0.92, 0.42, 0.02, 1.0))
					if not _is_time_attack:
						popup_text = GameState.tr_text("callout_golden") % total_pts
					popup_scale = 1.35
			if was_laying:
				AudioManager.play_sfx("nesting_bonus", -1.2, 0.05)
				_spawn_hit_particles(hit_pos, ComicParticleBurst.BurstKind.EGG_POP, hit_scale * 0.9)
			_spawn_floating_text(
				hit_pos + Vector2(0.0, -52.0),
				popup_text,
				Color(0.72, 1.0, 0.34, 1.0) if was_laying else hit_target.popup_color,
				popup_scale
			)
			if _is_tutorial:
				_on_tutorial_mosquito_defeated()
			elif _is_time_attack and _remaining_mosquitos <= 0:
				_update_hud()
				_finish_round()
				return
	else:
		# Miss: subtle, lighter recoil so missing feels less rewarding than a hit
		cannon.fire_recoil(0.65, Color(1.0, 0.92, 0.78, 0.75))
		crosshair.trigger_shot_kick("miss")
		_trigger_screen_shake(3.2, 0.08, Vector2(0.0, 3.2), 54.0)
		AudioManager.play_sfx("miss", -2.5, 0.08)
		if near_miss_bug != null:
			var near_radius := crosshair.outer_radius + near_miss_bug.current_screen_radius * 2.35
			if near_miss_dist <= near_radius:
				AudioManager.play_sfx_throttled("buzz_taunt", 0.95, -8.5, 0.10, near_miss_bug.get_buzz_pitch(), "mosquito_buzz")
			elif _paranoia_enabled and paranoia >= 0.42:
				AudioManager.play_sfx_throttled("buzz_flee", 1.65, -9.5, 0.10, near_miss_bug.get_buzz_pitch(), "mosquito_buzz")
		if not _is_time_attack and not _is_tutorial:
			score = maxi(0, score - _miss_penalty)
			_spawn_floating_text(center + Vector2(0.0, -48.0), "-%d" % _miss_penalty, Color(1.0, 0.32, 0.25, 1.0), 0.95)

	_update_hud()


func _spawn_comic_burst(
	pos: Vector2,
	kind: String = "standard",
	subtext: String = "",
	scale_mult: float = 1.0,
	burst_tint: Color = Color.WHITE,
	word_color: Color = Color(1.0, 0.14, 0.12, 1.0)
) -> void:
	var burst := COMIC_BURST_SCENE.instantiate() as ComicBurstEffect
	burst.position = pos
	effects_layer.add_child(burst)
	burst.setup(kind, subtext, scale_mult, burst_tint, word_color)


func _spawn_hit_particles(pos: Vector2, kind: ComicParticleBurst.BurstKind, scale_mult: float = 1.0) -> void:
	var fx := ComicParticleBurst.new()
	fx.position = pos
	effects_layer.add_child(fx)
	fx.setup(kind, scale_mult)


func _spawn_helmet_debris(pos: Vector2, bug_scale: float) -> void:
	var debris := Sprite2D.new()
	debris.texture = TEX_HELMET
	debris.position = pos + Vector2(0.0, -24.0 * bug_scale)
	debris.scale = Vector2.ONE * (0.24 * bug_scale)
	effects_layer.add_child(debris)
	var drift_x := randf_range(-130.0, 130.0)
	if absf(drift_x) < 40.0:
		drift_x = 65.0 if randf() > 0.5 else -65.0
	var tw := debris.create_tween()
	tw.set_parallel(true)
	tw.tween_property(debris, "position:x", debris.position.x + drift_x, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(debris, "position:y", debris.position.y - 75.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(debris, "position:y", debris.position.y + 180.0, 0.36).set_delay(0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(debris, "rotation", randf_range(5.5, 9.5) * signf(drift_x), 0.58)
	tw.tween_property(debris, "modulate:a", 0.0, 0.25).set_delay(0.33)
	tw.set_parallel(false)
	tw.tween_callback(debris.queue_free)


func _spawn_floating_text(pos: Vector2, text_str: String, color: Color, scale_mult: float = 1.0) -> void:
	var popup := FLOATING_TEXT_SCENE.instantiate() as FloatingTextPopup
	popup.position = pos
	effects_layer.add_child(popup)
	popup.setup(text_str, color, scale_mult)


func _pick_next_mosquito_type(exclude: MosquitoEntity) -> MosquitoEntity.MosquitoType:
	var has_golden := false
	for m in _mosquitos:
		if is_instance_valid(m) and m != exclude and m.mosquito_type == MosquitoEntity.MosquitoType.GOLDEN:
			has_golden = true
			break

	var golden_c := float(_diff_config.get("golden_chance", 0.13))
	var armored_c := float(_diff_config.get("armored_chance", 0.24))
	var speedster_c := float(_diff_config.get("speedster_chance", 0.27))

	var r := randf()
	if not has_golden and r < golden_c:
		return MosquitoEntity.MosquitoType.GOLDEN
	if r < golden_c + armored_c:
		return MosquitoEntity.MosquitoType.ARMORED
	if r < golden_c + armored_c + speedster_c:
		return MosquitoEntity.MosquitoType.SPEEDSTER
	return MosquitoEntity.MosquitoType.STANDARD


func _on_mosquito_fell_off(mosquito: MosquitoEntity) -> void:
	if not is_instance_valid(mosquito):
		return
	if _is_time_attack or _is_tutorial or _mosquitos.size() > BASE_HUNT_MOSQUITOS:
		_mosquitos.erase(mosquito)
		mosquito.queue_free()
		return
	mosquito.mosquito_type = _pick_next_mosquito_type(mosquito)
	mosquito.randomize_in_room(false, cam_yaw)


func _update_hud() -> void:
	if _is_tutorial:
		return
	if _is_time_attack:
		timer_label.text = GameState.format_time_seconds(elapsed_time)
		timer_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.12, 1.0))
		hits_label.text = GameState.tr_text("remaining_hud") % [_remaining_mosquitos, _target_mosquitos]
		return

	var total_sec := int(ceil(time_left))
	var mins := total_sec / 60
	var secs := total_sec % 60
	timer_label.text = "%02d:%02d" % [mins, secs]
	if total_sec <= 10:
		timer_label.add_theme_color_override("font_color", Color(0.92, 0.12, 0.1, 1.0))
	else:
		timer_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.12, 1.0))

	score_label.text = GameState.tr_text("points_hud") % score
	hits_label.text = "%d" % hits


func _show_status_toast(text_str: String, duration: float = 4.5, is_error: bool = false) -> void:
	if _is_tutorial:
		return
	hint_label.text = text_str
	if is_error:
		hint_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.52, 1.0))
	else:
		hint_label.add_theme_color_override("font_color", Color(1.0, 0.98, 0.9, 1.0))
	hint_banner.visible = true
	hint_banner.modulate.a = 1.0
	_hint_timer = duration


func _localize_camera_status(raw_status: String) -> String:
	match raw_status:
		"ZIMMER-MODUS":
			return GameState.tr_text("room_mode")
		"LIVE-KAMERA AKTIV":
			return GameState.tr_text("live_camera_active")
		"KAMERA STARTET...":
			return GameState.tr_text("camera_starting")
		_:
			return raw_status


func _localize_camera_error(raw_msg: String) -> String:
	if GameState.language != "en":
		return raw_msg
	if raw_msg.find("eingebetteter") >= 0:
		return "Camera blocked in embedded view – open the game in its own tab."
	if raw_msg.find("verweigert") >= 0:
		return "Camera permission denied – Room mode active."
	if raw_msg.find("Keine Kamera") >= 0:
		return "No camera found – Room mode active."
	if raw_msg.find("Benutzung") >= 0:
		return "Camera already in use – Room mode active."
	if raw_msg.find("HTTPS") >= 0 or raw_msg.find("sichere") >= 0:
		return "Camera requires a secure connection (HTTPS) – Room mode active."
	if raw_msg.find("Browser") >= 0:
		return "Live camera only available in browser – Room mode active."
	return "Camera unavailable – Room mode active."


func _on_camera_status_changed(active: bool, status_text: String) -> void:
	if active:
		_aim_touch_index = -1
		_active_touches.clear()
		_aim_finger_used_multitouch = false
	var localized_status := _localize_camera_status(status_text)
	var mode_tag := GameState.tr_text("tut_badge") if _is_tutorial else GameState.get_difficulty_name()
	mode_badge_label.text = "%s • %s" % [localized_status, mode_tag]
	if active:
		mode_badge_label.add_theme_color_override("font_color", Color(0.32, 1.0, 0.48, 1.0))
		camera_btn.text = GameState.tr_text("camera_on_btn")
		if GameState.show_depth_overlay:
			if GameState.is_touch_device():
				_show_status_toast(GameState.tr_text("toast_cam_active_touch"), 3.2, false)
			else:
				_show_status_toast(GameState.tr_text("toast_cam_active_desktop"), 3.2, false)
	else:
		mode_badge_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.25, 1.0))
		camera_btn.text = GameState.tr_text("camera_starting_btn") if camera_controller.is_requesting else GameState.tr_text("camera_btn")
		if darkness_anchor != null:
			darkness_anchor.visible = false


func _on_camera_darkness_changed(is_dark: bool, _mean_luma: float) -> void:
	if darkness_anchor == null:
		return
	var should_show := is_dark and camera_controller.is_camera_active and not _round_finished
	darkness_anchor.visible = should_show
	if should_show:
		darkness_label.text = GameState.tr_text("ar_too_dark_notice")
		_layout_darkness_banner()
		if hint_banner != null:
			hint_banner.visible = false
			_hint_timer = 0.0


func _on_camera_error(message: String) -> void:
	_show_status_toast(_localize_camera_error(message), 5.0, true)


func _on_camera_frame_updated(tex: ImageTexture) -> void:
	camera_feed_rect.texture = tex
	if camera_controller.is_camera_active and camera_controller.has_live_frame:
		panorama_a.visible = false
		panorama_b.visible = false
		camera_feed_rect.visible = true


func _on_camera_motion_delta(dyaw: float, dpitch: float) -> void:
	if _round_finished or _is_paused:
		return
	# The feed covers the screen and is cropped if the aspect ratios differ. Compensate for the
	# enlargement, so that mosquitos stay attached to the visible camera image.
	var feed_scale := Vector2.ONE
	var tex := camera_feed_rect.texture
	if tex != null:
		var ratio := get_viewport_rect().size / tex.get_size()
		feed_scale = Vector2.ONE * maxf(ratio.x, ratio.y) / ratio
	_apply_camera_delta(dyaw * feed_scale.x, dpitch * feed_scale.y)


func _on_camera_btn_pressed() -> void:
	if camera_controller.is_camera_active:
		camera_controller.stop_camera()
		GameState.set_prefer_ar_camera(false)
		_show_status_toast(GameState.tr_text("toast_room_mode"), 3.0, false)
	else:
		GameState.set_prefer_ar_camera(true)
		camera_controller.request_camera()


func _on_mute_btn_pressed() -> void:
	AudioManager.toggle_mute()
	_update_mute_btn()


func _update_mute_btn() -> void:
	mute_btn.text = GameState.tr_text("sound_off_btn") if AudioManager.is_all_muted() else GameState.tr_text("sound_on_btn")


func _refresh_pause_text() -> void:
	if pause_btn != null:
		pause_btn.text = GameState.tr_text("pause_btn")
	if pause_title_label != null:
		pause_title_label.text = GameState.tr_text("pause_title")
	if pause_resume_btn != null:
		pause_resume_btn.text = GameState.tr_text("pause_resume")
	if pause_quit_btn != null:
		pause_quit_btn.text = GameState.tr_text("pause_quit")


func _open_pause_menu() -> void:
	if _round_finished or _is_paused:
		return
	_is_paused = true
	_active_touches.clear()
	_aim_touch_index = -1
	_aim_finger_used_multitouch = false
	_has_mouse_pos = false
	_shoot_cooldown = maxf(_shoot_cooldown, 0.20)
	_refresh_pause_text()
	if pause_btn != null:
		pause_btn.visible = false
	if pause_overlay_root != null:
		pause_overlay_root.visible = true
	AudioManager.play_sfx("tick", -4.0, 0.04)
	get_tree().paused = true


func _close_pause_menu() -> void:
	if not _is_paused:
		return
	_is_paused = false
	_active_touches.clear()
	_aim_touch_index = -1
	_aim_finger_used_multitouch = false
	_has_mouse_pos = false
	_shoot_cooldown = 0.22
	if pause_overlay_root != null:
		pause_overlay_root.visible = false
	if pause_btn != null:
		pause_btn.visible = not _round_finished
	get_tree().paused = false


func _on_pause_btn_pressed() -> void:
	_open_pause_menu()


func _on_pause_resume_pressed() -> void:
	AudioManager.play_sfx("tick", -4.0, 0.04)
	_close_pause_menu()


func _on_pause_quit_pressed() -> void:
	AudioManager.play_sfx("tick", -4.0, 0.05)
	_is_paused = false
	_round_finished = true
	if pause_overlay_root != null:
		pause_overlay_root.visible = false
	if pause_btn != null:
		pause_btn.visible = false
	if darkness_anchor != null:
		darkness_anchor.visible = false
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false
	camera_controller.stop_camera()
	GameState.is_tutorial_mode = false
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")


func _finish_round() -> void:
	if _round_finished:
		return
	_round_finished = true
	_is_paused = false
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false
	if pause_overlay_root != null:
		pause_overlay_root.visible = false
	if pause_btn != null:
		pause_btn.visible = false
	if darkness_anchor != null:
		darkness_anchor.visible = false
	camera_controller.stop_camera()
	AudioManager.play_sfx("round_over", -1.5, 0.02)
	if _is_time_attack:
		GameState.record_time_attack_result(elapsed_time, hits, shots_fired)
	else:
		GameState.record_round_result(score, hits, shots_fired)
	get_tree().change_scene_to_file("res://scenes/game_over.tscn")


func _spawn_tutorial_mosquito(
	m_type: MosquitoEntity.MosquitoType,
	yaw_offset: float,
	pitch_val: float,
	depth_val: float,
	speed_scale: float
) -> MosquitoEntity:
	var m := MOSQUITO_SCENE.instantiate() as MosquitoEntity
	mosquito_layer.add_child(m)
	m.apply_difficulty_config(_diff_config)
	m.tutorial_speed_scale = speed_scale
	m.mosquito_type = m_type
	m.place_in_front(cam_yaw, yaw_offset, pitch_val, depth_val)
	m.fell_off_screen.connect(_on_mosquito_fell_off)
	_mosquitos.append(m)
	return m


func _count_flying_mosquitos() -> int:
	var n := 0
	for m in _mosquitos:
		if is_instance_valid(m) and m.is_shootable():
			n += 1
	return n


func _enter_tutorial_step(step: int) -> void:
	_tutorial_step = step
	_tut_aim_hold = 0.0
	_tut_pending_step = TUT_NONE
	_tut_step_delay = 0.0

	match step:
		TUT_AIM:
			_spawn_tutorial_mosquito(MosquitoEntity.MosquitoType.STANDARD, 0.44, -0.05, 1.08, 0.12)
		TUT_SHOOT:
			if _count_flying_mosquitos() <= 0:
				_spawn_tutorial_mosquito(MosquitoEntity.MosquitoType.STANDARD, 0.12, 0.0, 1.08, 0.12)
		TUT_SPECIAL:
			_spawn_tutorial_mosquito(MosquitoEntity.MosquitoType.ARMORED, -0.30, -0.04, 1.06, 0.60)
			var tut_speedster := _spawn_tutorial_mosquito(MosquitoEntity.MosquitoType.SPEEDSTER, 0.32, 0.05, 1.12, 0.52)
			tut_speedster.difficulty_evade_strength_mult *= 0.65
			tut_speedster.difficulty_evade_cd_mult *= 1.5
		TUT_COMPLETE:
			_round_finished = true
			if pause_btn != null:
				pause_btn.visible = false
			if pause_overlay_root != null:
				pause_overlay_root.visible = false
			tutorial_anchor.visible = false
			radar_left.visible = false
			radar_right.visible = false
			AudioManager.play_sfx("round_over", -1.5, 0.02)
			tut_popup_title.text = GameState.tr_text("tut_done_title")
			tut_popup_body.text = GameState.tr_text("tut_done_body")
			tut_start_hunt_btn.text = GameState.tr_text("start_hunt")
			tut_main_menu_btn.text = GameState.tr_text("main_menu")
			tutorial_popup_root.visible = true

	_refresh_tutorial_text()


func _refresh_tutorial_text() -> void:
	if not _is_tutorial:
		return
	var touch := GameState.is_touch_device() or GameState.is_portrait_viewport(get_viewport_rect().size)
	match _tutorial_step:
		TUT_AIM:
			tut_step_title.text = GameState.tr_text("tut_step1_title")
			tut_step_body.text = GameState.tr_text("tut_step1_touch" if touch else "tut_step1_desktop")
		TUT_SHOOT:
			tut_step_title.text = GameState.tr_text("tut_step2_title")
			tut_step_body.text = GameState.tr_text("tut_step2_touch" if touch else "tut_step2_desktop")
		TUT_SPECIAL:
			tut_step_title.text = GameState.tr_text("tut_step3_title")
			tut_step_body.text = GameState.tr_text("tut_step3_body")


func _on_tutorial_mosquito_defeated() -> void:
	if _tut_pending_step != TUT_NONE:
		return
	if _tutorial_step == TUT_AIM or _tutorial_step == TUT_SHOOT:
		if _count_flying_mosquitos() <= 0:
			_tut_pending_step = TUT_SPECIAL
			_tut_step_delay = 0.65
	elif _tutorial_step == TUT_SPECIAL:
		if _count_flying_mosquitos() <= 0:
			_tut_pending_step = TUT_COMPLETE
			_tut_step_delay = 0.75


func _on_tut_start_hunt_pressed() -> void:
	AudioManager.play_sfx("shoot", -3.0, 0.05)
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false
	camera_controller.stop_camera()
	GameState.is_tutorial_mode = false
	get_tree().change_scene_to_file("res://scenes/game_arena.tscn")


func _on_menu_btn_pressed() -> void:
	AudioManager.play_sfx("tick", -4.0, 0.05)
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false
	camera_controller.stop_camera()
	GameState.is_tutorial_mode = false
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
