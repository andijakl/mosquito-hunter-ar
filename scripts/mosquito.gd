extends Node2D
class_name MosquitoEntity

signal fell_off_screen(mosquito: MosquitoEntity)
signal egg_laying_started(mosquito: MosquitoEntity)
signal egg_cluster_laid(mosquito: MosquitoEntity, yaw: float, pitch: float, depth: float, edge_side: float)

enum State { FLYING, APPROACHING_EDGE, LAYING_EGGS, FALLING }
enum MosquitoType { STANDARD, SPEEDSTER, ARMORED, GOLDEN }
enum HitResult { IGNORED, ARMOR_CRACKED, DEFEATED }

const TINT_SHADER: Shader = preload("res://scripts/mosquito_tint.gdshader")
const TEX_HELMET: Texture2D = preload("res://assets/sprites/armor_helmet.png")
const TEX_CROWN: Texture2D = preload("res://assets/sprites/golden_crown.png")
const TEX_GOGGLES: Texture2D = preload("res://assets/sprites/speed_goggles.png")

@export var mosquito_type: MosquitoType = MosquitoType.STANDARD
@export var base_yaw_speed: float = 0.55
@export var base_pitch_speed: float = 0.28
@export var hit_radius_px: float = 68.0
@export var fall_gravity: float = 1650.0
@export var egg_laying_bonus_points: int = 150
@export var egg_laying_duration: float = 3.6

var state: State = State.FLYING

# Per-type stats (configured via apply_type)
var max_hp: int = 1
var current_hp: int = 1
var points_value: int = 100
var size_mult: float = 1.0
var yaw_speed_mult: float = 1.0
var pitch_speed_mult: float = 1.0
var difficulty_speed_mult: float = 1.0
var difficulty_scale_mult: float = 1.0
var difficulty_evade_cd_mult: float = 1.0
var difficulty_evade_radius_mult: float = 1.0
var difficulty_evade_strength_mult: float = 1.0
var difficulty_hit_radius_mult: float = 1.0
var speedster_evade_enabled: bool = true
var paranoia_strength_mult: float = 1.0
var tutorial_speed_scale: float = 1.0
var indicator_color: Color = Color(1.0, 0.85, 0.12, 0.94)
var popup_color: Color = Color(1.0, 0.92, 0.2, 1.0)
var display_name: String = "Standard-Mücke"

# 360-degree spherical room coordinates
var world_yaw: float = 0.0    # radians [-PI, PI]
var world_pitch: float = 0.0  # radians [-0.42, 0.42]
var world_depth: float = 1.0  # 0.72 (far) .. 1.28 (near)

var _yaw_vel: float = 0.4
var _pitch_vel: float = 0.1
var _depth_vel: float = 0.0
var _wander_timer: float = 0.0
var _bob_phase: float = 0.0
var _bob_freq: float = 5.5
var _evade_cooldown: float = 0.0
var _evade_burst_timer: float = 0.0
var _dash_squash: float = 0.0
var _hit_flash: float = 0.0
var _stagger_timer: float = 0.0
var _stagger_duration: float = 0.28
var _stagger_dir: float = 1.0
var _shimmer_time: float = 0.0
var _accessory_offset: Vector2 = Vector2.ZERO
var _accessory_base_scale: Vector2 = Vector2.ONE
var _type_anim_speed: float = 1.0

# Vertical-edge landing & egg-laying state
var _edge_target_yaw: float = 0.0
var _edge_target_pitch: float = 0.0
var _edge_target_depth: float = 1.0
var _edge_side: float = 1.0
var _approach_timeout: float = 0.0
var _lay_timer: float = 0.0
var _lay_phase: float = 0.0
var _egg_cooldown: float = 0.0

var _fall_vel: Vector2 = Vector2.ZERO
var _fall_spin: float = 0.0
var _death_pop_timer: float = 0.0
var _death_pop_duration: float = 0.26
var _death_base_scale: float = 1.0

var is_on_screen: bool = false
var screen_dir_hint: float = 0.0 # -1 = left offscreen, +1 = right offscreen, 0 = visible
var screen_rel_yaw: float = 0.0
var current_screen_radius: float = 68.0

var _anim_meta: Dictionary = {}
var _shared_frames: SpriteFrames
var _shader_mat: ShaderMaterial

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var accessory_sprite: Sprite2D = $AccessorySprite
@onready var sparkle_particles: CPUParticles2D = $SparkleParticles
@onready var hp_indicator: Node2D = $HpIndicator
@onready var laying_indicator: Node2D = $LayingIndicator


func _ready() -> void:
	_bob_phase = randf() * TAU
	_bob_freq = randf_range(4.8, 6.8)
	_shimmer_time = randf() * 10.0

	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = TINT_SHADER
	sprite.material = _shader_mat

	if hp_indicator != null:
		hp_indicator.draw.connect(_draw_hp_indicator)
	if laying_indicator != null:
		laying_indicator.draw.connect(_draw_laying_indicator)

	_build_sprite_frames()
	apply_type(mosquito_type)
	_play_anim("fly")
	randomize_in_room(true)


func apply_difficulty_config(cfg: Dictionary) -> void:
	difficulty_speed_mult = float(cfg.get("speed_mult", 1.0))
	difficulty_scale_mult = float(cfg.get("mosquito_scale_mult", 1.0))
	difficulty_evade_cd_mult = float(cfg.get("evade_cooldown_mult", 1.0))
	difficulty_evade_radius_mult = float(cfg.get("evade_radius_mult", 1.0))
	difficulty_evade_strength_mult = float(cfg.get("evade_strength_mult", 1.0))
	difficulty_hit_radius_mult = float(cfg.get("hit_radius_mult", 1.0))
	speedster_evade_enabled = bool(cfg.get("speedster_evade_enabled", true))
	paranoia_strength_mult = float(cfg.get("paranoia_strength", 1.0))


func apply_type(new_type: MosquitoType) -> void:
	mosquito_type = new_type
	_evade_cooldown = 0.0
	_evade_burst_timer = 0.0
	_dash_squash = 0.0
	_hit_flash = 0.0
	_stagger_timer = 0.0
	_death_pop_timer = 0.0

	var tint_mode := 0
	var anim_speed := 1.0

	match mosquito_type:
		MosquitoType.STANDARD:
			display_name = GameState.tr_text("mosquito_standard")
			max_hp = 1
			points_value = 100
			size_mult = 1.0
			yaw_speed_mult = 1.0
			pitch_speed_mult = 1.0
			_bob_freq = randf_range(4.8, 6.4)
			indicator_color = Color(1.0, 0.85, 0.12, 0.94)
			popup_color = Color(1.0, 0.92, 0.2, 1.0)
			tint_mode = 0
			anim_speed = 1.0
			_set_accessory(null, Vector2.ZERO, 1.0)

		MosquitoType.SPEEDSTER:
			display_name = GameState.tr_text("mosquito_speedster")
			max_hp = 1
			points_value = 200
			size_mult = 0.94
			yaw_speed_mult = 1.32
			pitch_speed_mult = 1.22
			_bob_freq = randf_range(6.0, 7.6)
			indicator_color = Color(0.24, 0.95, 0.45, 0.94)
			popup_color = Color(0.35, 1.0, 0.56, 1.0)
			tint_mode = 1
			anim_speed = 1.75
			_set_accessory(TEX_GOGGLES, Vector2(20.0, -24.0), 0.19)

		MosquitoType.ARMORED:
			display_name = GameState.tr_text("mosquito_armored")
			max_hp = 2
			points_value = 300
			size_mult = 1.24
			yaw_speed_mult = 0.64
			pitch_speed_mult = 0.60
			_bob_freq = randf_range(3.2, 4.2)
			indicator_color = Color(0.84, 0.20, 0.44, 0.95)
			popup_color = Color(1.0, 0.42, 0.58, 1.0)
			tint_mode = 2
			anim_speed = 0.78
			_set_accessory(TEX_HELMET, Vector2(14.0, -24.0), 0.24)

		MosquitoType.GOLDEN:
			display_name = GameState.tr_text("mosquito_golden")
			max_hp = 1
			points_value = 500
			size_mult = 0.92
			yaw_speed_mult = 1.42
			pitch_speed_mult = 1.85
			_bob_freq = randf_range(6.8, 8.6)
			indicator_color = Color(1.0, 0.74, 0.05, 0.98)
			popup_color = Color(1.0, 0.88, 0.14, 1.0)
			tint_mode = 3
			anim_speed = 1.55
			_set_accessory(TEX_CROWN, Vector2(14.0, -44.0), 0.19)

	current_hp = max_hp
	_type_anim_speed = anim_speed

	if _shader_mat != null:
		_shader_mat.set_shader_parameter("tint_mode", tint_mode)
		_shader_mat.set_shader_parameter("hit_flash", 0.0)

	if sprite != null:
		sprite.speed_scale = _type_anim_speed

	if sparkle_particles != null:
		sparkle_particles.emitting = (mosquito_type == MosquitoType.GOLDEN and state != State.FALLING)

	if hp_indicator != null:
		hp_indicator.visible = (max_hp > 1 and state != State.FALLING)
		hp_indicator.queue_redraw()

	if laying_indicator != null:
		laying_indicator.visible = (state == State.LAYING_EGGS)


func is_shootable() -> bool:
	return state != State.FALLING


func is_laying_eggs() -> bool:
	return state == State.LAYING_EGGS


func is_nesting_active() -> bool:
	return state == State.APPROACHING_EDGE or state == State.LAYING_EGGS


func get_edge_target_info() -> Dictionary:
	return {
		"active": is_nesting_active(),
		"laying": state == State.LAYING_EGGS,
		"yaw": _edge_target_yaw,
		"pitch": _edge_target_pitch,
		"depth": _edge_target_depth,
		"edge_side": _edge_side,
		"progress": clampf(_lay_timer / maxf(0.1, egg_laying_duration), 0.0, 1.0) if state == State.LAYING_EGGS else 0.0,
	}


func can_start_egg_laying() -> bool:
	return (
		state == State.FLYING
		and _egg_cooldown <= 0.0
		and mosquito_type != MosquitoType.GOLDEN
	)


func start_approach_edge(target_yaw: float, target_pitch: float, target_depth: float, edge_side: float = 1.0) -> bool:
	if not can_start_egg_laying():
		return false
	state = State.APPROACHING_EDGE
	_edge_target_yaw = wrapf(target_yaw, -PI, PI)
	_edge_target_pitch = clampf(target_pitch, -0.34, 0.34)
	_edge_target_depth = clampf(target_depth, 0.74, 1.24)
	_edge_side = 1.0 if edge_side >= 0.0 else -1.0
	_approach_timeout = 4.5
	_lay_timer = 0.0
	_lay_phase = 0.0
	if laying_indicator != null:
		laying_indicator.visible = true
		laying_indicator.queue_redraw()
	return true


func abort_edge_landing() -> void:
	if state == State.APPROACHING_EDGE or state == State.LAYING_EGGS:
		state = State.FLYING
		modulate = Color.WHITE
		if sprite != null:
			sprite.speed_scale = _type_anim_speed
		if laying_indicator != null:
			laying_indicator.visible = false
		_pick_new_wander_velocity()


func _set_accessory(tex: Texture2D, local_offset: Vector2, acc_scale: float) -> void:
	if accessory_sprite == null:
		return
	_accessory_offset = local_offset
	_accessory_base_scale = Vector2.ONE * acc_scale
	if tex != null:
		accessory_sprite.texture = tex
		accessory_sprite.visible = true
		accessory_sprite.scale = _accessory_base_scale
		accessory_sprite.position = _accessory_offset
		accessory_sprite.rotation = 0.0
		accessory_sprite.modulate = Color.WHITE
	else:
		accessory_sprite.texture = null
		accessory_sprite.visible = false


func _draw_hp_indicator() -> void:
	if max_hp <= 1 or state == State.FALLING:
		return
	var pip_radius := 7.0
	var spacing := 20.0
	var total_w := float(max_hp - 1) * spacing
	var start_x := -total_w * 0.5
	for i in range(max_hp):
		var cx := start_x + float(i) * spacing
		var pos := Vector2(cx, 0.0)
		# Bold comic black outline
		hp_indicator.draw_circle(pos, pip_radius + 2.5, Color(0.06, 0.06, 0.08, 0.95))
		if i < current_hp:
			var fill := Color(0.74, 0.62, 0.96, 1.0) if current_hp == max_hp else Color(1.0, 0.36, 0.22, 1.0)
			hp_indicator.draw_circle(pos, pip_radius, fill)
			hp_indicator.draw_circle(pos + Vector2(-2.0, -2.0), 2.3, Color(1.0, 1.0, 1.0, 0.75))
		else:
			hp_indicator.draw_circle(pos, pip_radius, Color(0.22, 0.2, 0.25, 0.85))


func _draw_laying_indicator() -> void:
	if laying_indicator == null:
		return
	if state == State.APPROACHING_EDGE:
		# Clear comic "!" alert + subtle glowing aura while flying to a vertical edge to nest
		var pulse := 0.5 + 0.5 * sin(_lay_phase * 8.0)
		var ink := Color(0.05, 0.06, 0.08, 0.94)
		var aura_col := Color(0.60, 1.0, 0.26, 0.16 + pulse * 0.14)
		laying_indicator.draw_circle(Vector2.ZERO, 44.0 + pulse * 8.0, aura_col)
		laying_indicator.draw_arc(Vector2.ZERO, 46.0 + pulse * 6.0, 0.0, TAU, 24, Color(0.68, 1.0, 0.28, 0.55), 3.0, true)
		var badge_pos := Vector2(0.0, -56.0 - pulse * 5.0)
		var badge_r := 12.5 + pulse * 2.0
		laying_indicator.draw_circle(badge_pos, badge_r + 3.0, ink)
		laying_indicator.draw_circle(badge_pos, badge_r, Color(0.64, 1.0, 0.24, 1.0).lerp(Color(1.0, 0.90, 0.20, 1.0), pulse * 0.6))
		laying_indicator.draw_line(badge_pos + Vector2(0.0, -6.5), badge_pos + Vector2(0.0, 1.8), ink, 3.8, true)
		laying_indicator.draw_circle(badge_pos + Vector2(0.0, 6.0), 2.1, ink)
		return

	if state != State.LAYING_EGGS:
		return
	var progress := clampf(_lay_timer / maxf(0.1, egg_laying_duration), 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(_lay_phase * 10.0)
	var radius := 58.0 + pulse * 4.5
	var ink := Color(0.05, 0.06, 0.08, 0.94)
	var ring_col := Color(0.62, 1.0, 0.24, 0.98).lerp(Color(1.0, 0.54, 0.14, 1.0), progress)

	# Glowing warning aura + expanding shockwave ring so egg-laying mosquitos stand out clearly
	laying_indicator.draw_circle(Vector2.ZERO, radius + 12.0 + pulse * 8.0, Color(ring_col.r, ring_col.g, ring_col.b, 0.16 + progress * 0.14))
	var wave_t := fposmod(_lay_phase * (1.2 + progress * 1.1), 1.0)
	var wave_r := radius + 4.0 + wave_t * 36.0
	var wave_a := (1.0 - wave_t) * (0.55 + progress * 0.35)
	laying_indicator.draw_arc(Vector2.ZERO, wave_r, 0.0, TAU, 32, Color(ring_col.r, ring_col.g, ring_col.b, wave_a), 4.0, true)

	# Bold comic progress ring
	laying_indicator.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, ink, 12.5, true)
	laying_indicator.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(0.14, 0.18, 0.16, 0.72), 6.5, true)
	if progress > 0.01:
		laying_indicator.draw_arc(
			Vector2.ZERO,
			radius,
			-PI * 0.5,
			-PI * 0.5 + TAU * progress,
			maxi(8, int(32.0 * progress)),
			ring_col,
			6.8,
			true
		)

	# Pulsing comic "!" warning badge at top of ring
	var badge_pos := Vector2(0.0, -radius - 16.0 - pulse * 3.5)
	var badge_r := 13.5 + pulse * 3.0
	laying_indicator.draw_circle(badge_pos, badge_r + 3.0, ink)
	laying_indicator.draw_circle(badge_pos, badge_r, ring_col.lerp(Color(1.0, 0.96, 0.34, 1.0), pulse * 0.45))
	laying_indicator.draw_line(badge_pos + Vector2(0.0, -7.0), badge_pos + Vector2(0.0, 2.0), ink, 4.0, true)
	laying_indicator.draw_circle(badge_pos + Vector2(0.0, 6.4), 2.2, ink)

	# Glowing comic egg dots forming near the tail while laying
	var egg_count := clampi(int(floor(progress * 4.0)) + 1, 1, 4)
	var tail_dir := 1.0 if sprite != null and sprite.flip_h else -1.0
	for i in range(egg_count):
		var egg_pos := Vector2(tail_dir * (26.0 + float(i % 2) * 9.0), 22.0 + float(i) * 6.5)
		laying_indicator.draw_circle(egg_pos, 7.0, ink)
		laying_indicator.draw_circle(egg_pos, 4.8, Color(0.68, 1.0, 0.28, 1.0).lerp(Color(1.0, 0.92, 0.24, 1.0), pulse * 0.35))
		laying_indicator.draw_circle(egg_pos + Vector2(-1.4, -1.4), 1.6, Color(1.0, 1.0, 1.0, 0.85))


func _build_sprite_frames() -> void:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var loaded_fly := _load_anim_folder(sf, "fly", "res://assets/mosquito_fly", true, 16.0)
	var loaded_hit := _load_anim_folder(sf, "hit", "res://assets/mosquito_hit", false, 14.0)

	if not loaded_fly:
		sf.add_animation("fly")
		sf.set_animation_loop("fly", true)
		sf.set_animation_speed("fly", 8.0)
		var fallback: Texture2D = load("res://assets/sprites/mosquito_idle.png")
		if fallback != null:
			sf.add_frame("fly", fallback)
			_anim_meta["fly"] = {
				"pivot_px": fallback.get_size() * 0.5,
			}

	if not loaded_hit:
		sf.add_animation("hit")
		sf.set_animation_loop("hit", false)
		sf.set_animation_speed("hit", 10.0)
		var fallback_hit: Texture2D = load("res://assets/sprites/mosquito_idle.png")
		if fallback_hit != null:
			sf.add_frame("hit", fallback_hit)
			_anim_meta["hit"] = {
				"pivot_px": fallback_hit.get_size() * 0.5,
			}

	_shared_frames = sf
	sprite.sprite_frames = sf
	sprite.centered = false


func _load_anim_folder(
	sf: SpriteFrames,
	anim_name: String,
	folder: String,
	loop_flag: bool,
	default_fps: float
) -> bool:
	var json_path := folder + "/animation.json"
	if not FileAccess.file_exists(json_path):
		return false

	var raw_text := FileAccess.get_file_as_string(json_path)
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return false
	var meta: Dictionary = parsed

	var fps := default_fps
	var frame_count := 0
	var anims_arr: Variant = meta.get("anims", [])
	if anims_arr is Array and not anims_arr.is_empty() and anims_arr[0] is Dictionary:
		var a0: Dictionary = anims_arr[0]
		if a0.has("frameRate"):
			fps = float(a0["frameRate"])
		var frames_list: Variant = a0.get("frames", [])
		if frames_list is Array:
			frame_count = frames_list.size()

	if frame_count <= 0:
		for i in range(120):
			var p := "%s/frame_%03d.png" % [folder, i]
			if ResourceLoader.exists(p):
				frame_count = i + 1
			else:
				break
	if frame_count <= 0:
		return false

	sf.add_animation(anim_name)
	sf.set_animation_loop(anim_name, loop_flag)
	sf.set_animation_speed(anim_name, maxf(6.0, fps))

	var tex_size := Vector2(128, 128)
	for i in range(frame_count):
		var frame_path := "%s/frame_%03d.png" % [folder, i]
		if ResourceLoader.exists(frame_path):
			var tex: Resource = load(frame_path)
			if tex is Texture2D:
				sf.add_frame(anim_name, tex)
				tex_size = tex.get_size()

	var origin := Vector2(0.5, 0.5)
	var orig_arr: Variant = meta.get("origin", null)
	if orig_arr is Array and orig_arr.size() >= 2:
		origin = Vector2(float(orig_arr[0]), float(orig_arr[1]))
	var tsize_arr: Variant = meta.get("textureSize", null)
	if tsize_arr is Array and tsize_arr.size() >= 2:
		tex_size = Vector2(float(tsize_arr[0]), float(tsize_arr[1]))

	var pivot_px := Vector2(origin.x * tex_size.x, origin.y * tex_size.y)
	var cbox: Variant = meta.get("contentBox", null)
	if cbox is Array and cbox.size() >= 4:
		pivot_px = Vector2(
			(float(cbox[0]) + float(cbox[2])) * 0.5,
			(float(cbox[1]) + float(cbox[3])) * 0.5
		)

	_anim_meta[anim_name] = {
		"pivot_px": pivot_px,
	}
	return sf.get_frame_count(anim_name) > 0


func _play_anim(anim_name: String) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(anim_name):
		return
	var meta: Dictionary = _anim_meta.get(anim_name, {"pivot_px": Vector2(64.0, 64.0)})
	var pivot_px: Vector2 = meta["pivot_px"]
	sprite.centered = false
	sprite.offset = -pivot_px
	sprite.play(anim_name)


func randomize_in_room(allow_in_front: bool = false, avoid_yaw: float = 0.0) -> void:
	state = State.FLYING
	rotation = 0.0
	modulate = Color.WHITE
	apply_type(mosquito_type)
	if allow_in_front:
		world_yaw = randf_range(-PI, PI)
	else:
		var offset := randf_range(0.65, PI) * (1.0 if randf() > 0.5 else -1.0)
		world_yaw = wrapf(avoid_yaw + offset, -PI, PI)
	world_pitch = randf_range(-0.28, 0.28)
	world_depth = randf_range(0.76, 1.24)
	_pick_new_wander_velocity()
	_play_anim("fly")


func place_in_front(cam_yaw: float, yaw_offset: float, pitch_val: float, depth_val: float = 1.0) -> void:
	state = State.FLYING
	rotation = 0.0
	modulate = Color.WHITE
	apply_type(mosquito_type)
	world_yaw = wrapf(cam_yaw + yaw_offset, -PI, PI)
	world_pitch = clampf(pitch_val, -0.32, 0.32)
	world_depth = clampf(depth_val, 0.75, 1.25)
	_pick_new_wander_velocity()
	_play_anim("fly")


func _pick_new_wander_velocity() -> void:
	var spd_scale := difficulty_speed_mult * tutorial_speed_scale
	var yaw_spd := base_yaw_speed * yaw_speed_mult * spd_scale
	var pitch_spd := base_pitch_speed * pitch_speed_mult * spd_scale

	if mosquito_type == MosquitoType.GOLDEN:
		# Sharp erratic zig-zag turns
		var dir := -signf(_yaw_vel) if absf(_yaw_vel) > 0.05 and randf() < 0.65 else (1.0 if randf() > 0.5 else -1.0)
		_yaw_vel = dir * randf_range(yaw_spd * 0.85, yaw_spd * 1.45)
		var pdir := -signf(_pitch_vel) if absf(_pitch_vel) > 0.05 else (1.0 if randf() > 0.5 else -1.0)
		_pitch_vel = pdir * randf_range(pitch_spd * 0.75, pitch_spd * 1.35)
		_depth_vel = randf_range(-0.22, 0.22) * tutorial_speed_scale
		_wander_timer = randf_range(0.32, 0.72)
	elif mosquito_type == MosquitoType.SPEEDSTER:
		var dir := 1.0 if randf() > 0.5 else -1.0
		_yaw_vel = dir * randf_range(yaw_spd * 0.7, yaw_spd * 1.35)
		_pitch_vel = randf_range(-pitch_spd, pitch_spd)
		_depth_vel = randf_range(-0.18, 0.18) * tutorial_speed_scale
		_wander_timer = randf_range(0.75, 1.55)
	else:
		var dir := 1.0 if randf() > 0.5 else -1.0
		_yaw_vel = dir * randf_range(yaw_spd * 0.55, yaw_spd * 1.35)
		_pitch_vel = randf_range(-pitch_spd, pitch_spd)
		_depth_vel = randf_range(-0.14, 0.14) * tutorial_speed_scale
		_wander_timer = randf_range(1.2, 2.8)


func update_mosquito(
	delta: float,
	cam_yaw: float,
	cam_pitch: float,
	viewport_size: Vector2,
	fov_x: float,
	fov_y: float,
	paranoia_level: float = 0.0
) -> void:
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 5.2)
		if _shader_mat != null:
			_shader_mat.set_shader_parameter("hit_flash", _hit_flash)

	if mosquito_type == MosquitoType.GOLDEN and _shader_mat != null:
		_shimmer_time += delta
		_shader_mat.set_shader_parameter("shimmer_time", _shimmer_time)

	if state == State.FALLING:
		_fall_vel.y += fall_gravity * delta
		position += _fall_vel * delta
		rotation += _fall_spin * delta
		if _death_pop_timer > 0.0:
			_death_pop_timer = maxf(0.0, _death_pop_timer - delta)
			var p := 1.0 - clampf(_death_pop_timer / maxf(0.01, _death_pop_duration), 0.0, 1.0)
			var sx := 1.0
			var sy := 1.0
			match mosquito_type:
				MosquitoType.STANDARD:
					# Snappy squash-and-pop
					if p < 0.35:
						var t := p / 0.35
						sx = lerpf(1.48, 0.84, t)
						sy = lerpf(0.54, 1.24, t)
					else:
						var t := (p - 0.35) / 0.65
						sx = lerpf(0.84, 1.0, t)
						sy = lerpf(1.24, 1.0, t)
				MosquitoType.SPEEDSTER:
					# Zippy stretched corkscrew spin-out
					var stretch := sin(p * PI) * 0.42
					sx = 1.0 + stretch
					sy = maxf(0.62, 1.0 - stretch * 0.65)
				MosquitoType.ARMORED:
					# Heavy squash-down and chunky rebound
					if p < 0.40:
						var t := p / 0.40
						sx = lerpf(1.58, 0.88, t)
						sy = lerpf(0.50, 1.18, t)
					else:
						var t := (p - 0.40) / 0.60
						sx = lerpf(0.88, 1.0, t)
						sy = lerpf(1.18, 1.0, t)
				MosquitoType.GOLDEN:
					# Celebratory pop pulse
					var pop := 1.0 + sin(p * PI) * 0.58 + sin(p * PI * 3.0) * 0.12
					sx = pop
					sy = pop
			scale = Vector2(_death_base_scale * sx, _death_base_scale * sy)
		is_on_screen = false
		screen_dir_hint = 0.0
		if sparkle_particles != null:
			sparkle_particles.emitting = false
		if position.y > viewport_size.y + 180.0:
			fell_off_screen.emit(self)
		return

	# Cooldown before this mosquito can perch again
	_egg_cooldown = maxf(0.0, _egg_cooldown - delta)
	_bob_phase += delta * _bob_freq
	_evade_cooldown = maxf(0.0, _evade_cooldown - delta)
	_evade_burst_timer = maxf(0.0, _evade_burst_timer - delta)
	_dash_squash = maxf(0.0, _dash_squash - delta * 3.8)
	if _stagger_timer > 0.0:
		_stagger_timer = maxf(0.0, _stagger_timer - delta)

	var lay_pulse := 0.0
	if state == State.APPROACHING_EDGE:
		_approach_timeout -= delta
		_lay_phase += delta
		var dyaw := wrapf(_edge_target_yaw - world_yaw, -PI, PI)
		var dpitch := _edge_target_pitch - world_pitch
		var ddepth := _edge_target_depth - world_depth
		var approach_spd := maxf(0.85, base_yaw_speed * yaw_speed_mult * difficulty_speed_mult * 1.45)
		var step_yaw := clampf(dyaw * 4.5, -approach_spd, approach_spd)
		var step_pitch := clampf(dpitch * 4.5, -0.75, 0.75)
		_yaw_vel = step_yaw
		_pitch_vel = step_pitch
		world_yaw = wrapf(world_yaw + step_yaw * delta, -PI, PI)
		world_pitch = clampf(world_pitch + step_pitch * delta, -0.36, 0.36)
		world_depth = clampf(world_depth + clampf(ddepth * 3.0, -0.45, 0.45) * delta, 0.72, 1.28)
		if laying_indicator != null:
			laying_indicator.visible = true
			laying_indicator.queue_redraw()

		if absf(dyaw) < 0.035 and absf(dpitch) < 0.035:
			world_yaw = _edge_target_yaw
			world_pitch = _edge_target_pitch
			world_depth = _edge_target_depth
			state = State.LAYING_EGGS
			_lay_timer = 0.0
			_lay_phase = 0.0
			_yaw_vel = 0.0
			_pitch_vel = 0.0
			if sprite != null:
				sprite.speed_scale = 0.24
			if laying_indicator != null:
				laying_indicator.visible = true
				laying_indicator.queue_redraw()
			egg_laying_started.emit(self)
		elif _approach_timeout <= 0.0:
			abort_edge_landing()
	elif state == State.LAYING_EGGS:
		_lay_timer += delta
		_lay_phase += delta
		lay_pulse = 0.5 + 0.5 * sin(_lay_phase * 11.0)
		var lay_prog := clampf(_lay_timer / maxf(0.1, egg_laying_duration), 0.0, 1.0)
		var glow_col := Color(0.85, 1.0, 0.68, 1.0).lerp(Color(1.0, 0.78, 0.48, 1.0), lay_prog)
		modulate = Color.WHITE.lerp(glow_col, 0.35 + lay_pulse * 0.45)
		world_yaw = _edge_target_yaw
		world_pitch = _edge_target_pitch
		world_depth = _edge_target_depth
		if laying_indicator != null:
			laying_indicator.visible = true
			laying_indicator.queue_redraw()
		if _lay_timer >= egg_laying_duration:
			var laid_yaw := world_yaw
			var laid_pitch := world_pitch
			var laid_depth := world_depth
			var laid_side := _edge_side
			state = State.FLYING
			modulate = Color.WHITE
			_egg_cooldown = 12.0
			if sprite != null:
				sprite.speed_scale = _type_anim_speed
			if laying_indicator != null:
				laying_indicator.visible = false
			_yaw_vel = laid_side * base_yaw_speed * yaw_speed_mult * 1.1
			_pitch_vel = -0.22
			_wander_timer = 1.4
			egg_cluster_laid.emit(self, laid_yaw, laid_pitch, laid_depth, laid_side)
	else:
		# Flying AI in 360-degree spherical room
		_wander_timer -= delta
		if _wander_timer <= 0.0 and _evade_burst_timer <= 0.0:
			_pick_new_wander_velocity()

		# Paranoia-driven crosshair avoidance (active when paranoia_level > 0, scaled by difficulty paranoia_strength_mult).
		# Never active in Easy (paranoia_level == 0) and kept fair & catchable across Medium, Hard, and Time Attack.
		var clamped_paranoia := clampf(paranoia_level, 0.0, 1.0) * clampf(paranoia_strength_mult, 0.0, 1.5)
		if clamped_paranoia > 0.001 and _evade_burst_timer <= 0.0:
			var pre_rel_yaw := wrapf(world_yaw - cam_yaw, -PI, PI)
			var pre_rel_pitch := world_pitch - cam_pitch
			var pre_nx := pre_rel_yaw / maxf(0.001, fov_x * 0.5)
			var pre_ny := pre_rel_pitch / maxf(0.001, fov_y * 0.5)
			var fov_dist := Vector2(pre_nx, pre_ny).length()
			if fov_dist < 1.05:
				var prox := clampf(1.0 - (fov_dist / 1.05), 0.0, 1.0)
				var flee_strength := clamped_paranoia * (0.20 + 0.80 * prox)
				var away := Vector2(pre_nx, pre_ny)
				if away.length() < 0.08:
					var vel_hint := Vector2(_yaw_vel, _pitch_vel)
					away = vel_hint.normalized() if vel_hint.length() > 0.05 else Vector2(1.0, 0.25).normalized()
				else:
					away = away.normalized()
				# If near vertical pitch ceiling/floor and fleeing further into the wall, redirect horizontally
				if absf(world_pitch) > 0.30 and away.y * world_pitch > 0.0:
					away.x = signf(away.x) if absf(away.x) > 0.1 else (1.0 if _yaw_vel >= 0.0 else -1.0)
					away.y *= 0.2
					away = away.normalized()
				_yaw_vel += away.x * 1.45 * flee_strength * difficulty_speed_mult * delta
				_pitch_vel += away.y * 0.90 * flee_strength * difficulty_speed_mult * delta

		# Smoothly damp burst or paranoia-boosted velocity back toward normal cruise speed
		if _evade_burst_timer <= 0.0:
			var spd_scale := difficulty_speed_mult * tutorial_speed_scale
			var max_cruise_yaw := base_yaw_speed * yaw_speed_mult * spd_scale * (1.20 + 0.45 * clamped_paranoia)
			var max_cruise_pitch := base_pitch_speed * pitch_speed_mult * spd_scale * (1.20 + 0.45 * clamped_paranoia)
			if absf(_yaw_vel) > max_cruise_yaw:
				_yaw_vel = move_toward(_yaw_vel, signf(_yaw_vel) * max_cruise_yaw, delta * 3.5)
			if absf(_pitch_vel) > max_cruise_pitch:
				_pitch_vel = move_toward(_pitch_vel, signf(_pitch_vel) * max_cruise_pitch, delta * 2.5)

		world_yaw = wrapf(world_yaw + _yaw_vel * delta, -PI, PI)
		var bob_amp := (0.22 if mosquito_type == MosquitoType.GOLDEN else (0.11 if mosquito_type == MosquitoType.ARMORED else 0.16)) * clampf(tutorial_speed_scale, 0.25, 1.0)
		world_pitch += (_pitch_vel + sin(_bob_phase) * bob_amp) * delta
		if world_pitch > 0.36:
			world_pitch = 0.36
			_pitch_vel = -absf(_pitch_vel)
		elif world_pitch < -0.36:
			world_pitch = -0.36
			_pitch_vel = absf(_pitch_vel)

		world_depth += _depth_vel * delta
		if world_depth > 1.28:
			world_depth = 1.28
			_depth_vel = -absf(_depth_vel)
		elif world_depth < 0.72:
			world_depth = 0.72
			_depth_vel = absf(_depth_vel)

	# Flip sprite & accessory based on horizontal flight direction (or perched edge side)
	var facing_left := (_edge_side < 0.0) if state == State.LAYING_EGGS else (_yaw_vel < 0.0)
	sprite.flip_h = facing_left
	if accessory_sprite != null and accessory_sprite.visible:
		accessory_sprite.flip_h = facing_left
		accessory_sprite.position = Vector2(
			-_accessory_offset.x if facing_left else _accessory_offset.x,
			_accessory_offset.y
		)
	var stagger_t := clampf(_stagger_timer / maxf(0.01, _stagger_duration), 0.0, 1.0)
	var stagger_wobble := sin(stagger_t * 28.0) * 0.26 * stagger_t if stagger_t > 0.0 else 0.0
	if state == State.LAYING_EGGS:
		# Perched upright along the vertical edge with rhythmic laying twitch
		rotation = _edge_side * 0.42 + sin(_lay_phase * 10.0) * 0.08 + stagger_wobble
	else:
		rotation = sin(_bob_phase * 0.8) * 0.07 + stagger_wobble + _stagger_dir * 0.18 * stagger_t

	# Project spherical coordinates relative to player's camera view
	var rel_yaw := wrapf(world_yaw - cam_yaw, -PI, PI)
	var rel_pitch := world_pitch - cam_pitch
	screen_rel_yaw = rel_yaw

	var half_fov_x := fov_x * 0.5
	var half_fov_y := fov_y * 0.5

	if absf(rel_yaw) <= half_fov_x * 1.18 and absf(rel_pitch) <= half_fov_y * 1.35:
		visible = true
		var nx := rel_yaw / half_fov_x
		var ny := rel_pitch / half_fov_y
		var screen_x := viewport_size.x * (0.5 + nx * 0.5)
		var screen_y := viewport_size.y * (0.5 + ny * 0.5)
		var stagger_offset := Vector2(sin(stagger_t * 42.0) * 14.0 * stagger_t, -12.0 * sin(stagger_t * PI)) if stagger_t > 0.0 else Vector2.ZERO
		position = Vector2(screen_x, screen_y) + stagger_offset

		var final_scale := world_depth * size_mult * difficulty_scale_mult
		var stretch_x := 1.0 + _dash_squash * 0.24 + sin(stagger_t * PI) * 0.24
		var stretch_y := 1.0 - _dash_squash * 0.14 - sin(stagger_t * PI) * 0.18
		if state == State.LAYING_EGGS:
			stretch_x += lay_pulse * 0.14
			stretch_y -= lay_pulse * 0.10
		scale = Vector2(final_scale * stretch_x, final_scale * stretch_y)
		current_screen_radius = hit_radius_px * final_scale * difficulty_hit_radius_mult
		is_on_screen = (
			screen_x >= -40.0
			and screen_x <= viewport_size.x + 40.0
			and screen_y >= -40.0
			and screen_y <= viewport_size.y + 40.0
		)
		screen_dir_hint = 0.0

		if sparkle_particles != null:
			sparkle_particles.emitting = (mosquito_type == MosquitoType.GOLDEN and is_on_screen)

		# Only Flitzer-Muecke (SPEEDSTER) evades the crosshair while flying when enabled for this difficulty
		if speedster_evade_enabled and state == State.FLYING and mosquito_type == MosquitoType.SPEEDSTER and is_on_screen and _evade_cooldown <= 0.0 and tutorial_speed_scale >= 0.45:
			var center := viewport_size * 0.5
			var to_bug := position - center
			if to_bug.length() < 150.0 * difficulty_evade_radius_mult:
				_trigger_evade_dart(to_bug)
	else:
		visible = false
		is_on_screen = false
		screen_dir_hint = 1.0 if rel_yaw > 0.0 else -1.0
		if sparkle_particles != null:
			sparkle_particles.emitting = false


func get_buzz_pitch() -> float:
	match mosquito_type:
		MosquitoType.SPEEDSTER:
			return 1.18
		MosquitoType.ARMORED:
			return 0.78
		MosquitoType.GOLDEN:
			return 1.26
		_:
			return 1.0


func _trigger_evade_dart(away_vec: Vector2) -> void:
	var away := away_vec
	if away.length() < 12.0:
		var ang := randf() * TAU
		away = Vector2(cos(ang), sin(ang))
	else:
		away = away.normalized()

	var yaw_sign := 1.0 if away.x >= 0.0 else -1.0
	if absf(away.x) < 0.35:
		yaw_sign = 1.0 if randf() > 0.5 else -1.0
	var evade_str := clampf(difficulty_evade_strength_mult, 0.15, 1.25)
	var spd_scale := difficulty_speed_mult * clampf(tutorial_speed_scale, 0.35, 1.0)
	_yaw_vel = yaw_sign * maxf(absf(away.x), 0.55) * base_yaw_speed * (0.75 + 1.45 * evade_str) * spd_scale
	_pitch_vel = clampf(away.y * base_pitch_speed * (0.70 + 1.35 * evade_str) * spd_scale, -0.82, 0.82)
	_evade_burst_timer = 0.14 + 0.14 * evade_str
	_evade_cooldown = 1.65 * difficulty_evade_cd_mult
	_wander_timer = 0.65
	_dash_squash = 0.35 + 0.45 * evade_str
	AudioManager.play_sfx_throttled("evade", 0.35, -5.5, 0.14, get_buzz_pitch(), "mosquito_buzz")


func take_hit() -> HitResult:
	if state == State.FALLING:
		return HitResult.IGNORED

	current_hp -= 1
	if current_hp > 0:
		# Armor cracked! Knock mosquito off any perch and stagger it
		if state == State.APPROACHING_EDGE or state == State.LAYING_EGGS:
			state = State.FLYING
			modulate = Color.WHITE
			_egg_cooldown = 8.0
			if sprite != null:
				sprite.speed_scale = _type_anim_speed
			if laying_indicator != null:
				laying_indicator.visible = false
		_hit_flash = 1.0
		_stagger_duration = 0.30
		_stagger_timer = _stagger_duration
		_stagger_dir = -1.0 if _yaw_vel >= 0.0 else 1.0
		if _shader_mat != null:
			_shader_mat.set_shader_parameter("hit_flash", 1.0)
		if accessory_sprite != null:
			accessory_sprite.visible = false
		_yaw_vel = (-signf(_yaw_vel) if absf(_yaw_vel) > 0.05 else 1.0) * base_yaw_speed * 1.25
		_pitch_vel = -0.38 if world_pitch > 0.0 else 0.38
		_wander_timer = 0.65
		if hp_indicator != null:
			hp_indicator.queue_redraw()
		return HitResult.ARMOR_CRACKED

	trigger_hit()
	return HitResult.DEFEATED


func trigger_hit() -> void:
	if state == State.FALLING:
		return
	state = State.FALLING
	is_on_screen = false
	screen_dir_hint = 0.0
	_hit_flash = 1.0
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("hit_flash", 1.0)
	if sprite != null:
		sprite.speed_scale = _type_anim_speed
	if laying_indicator != null:
		laying_indicator.visible = false

	_death_base_scale = world_depth * size_mult * difficulty_scale_mult
	var dir := 1.0 if randf() > 0.5 else -1.0
	match mosquito_type:
		MosquitoType.SPEEDSTER:
			_fall_vel = Vector2(dir * randf_range(290.0, 430.0), -375.0)
			_fall_spin = randf_range(16.5, 22.5) * dir
			_death_pop_duration = 0.28
			modulate = Color(0.82, 1.0, 0.92, 1.0)
		MosquitoType.ARMORED:
			_fall_vel = Vector2(randf_range(-175.0, 175.0), -320.0)
			_fall_spin = randf_range(8.0, 12.0) * dir
			_death_pop_duration = 0.32
			modulate = Color(1.0, 0.84, 0.95, 1.0)
		MosquitoType.GOLDEN:
			_fall_vel = Vector2(randf_range(-210.0, 210.0), -435.0)
			_fall_spin = randf_range(11.5, 16.0) * dir
			_death_pop_duration = 0.38
			modulate = Color(1.0, 0.96, 0.62, 1.0)
		_:
			_fall_vel = Vector2(randf_range(-195.0, 195.0), -335.0)
			_fall_spin = randf_range(9.0, 13.5) * dir
			_death_pop_duration = 0.26
			modulate = Color(1.0, 0.94, 0.72, 1.0)
	_death_pop_timer = _death_pop_duration

	_play_anim("hit")
	if sparkle_particles != null:
		sparkle_particles.emitting = false
	if hp_indicator != null:
		hp_indicator.visible = false
