extends Node2D
class_name EggClusterEntity

signal hatched(cluster: EggClusterEntity)

const TEX_EGG_CLUSTER: Texture2D = preload("res://assets/sprites/egg_cluster.png")

@export var hatch_duration: float = 7.0
@export var points_value: int = 150
@export var spawn_count: int = 2
@export var hit_radius_px: float = 54.0

var world_yaw: float = 0.0
var world_pitch: float = 0.0
var world_depth: float = 1.0
var edge_side: float = 1.0 # -1.0 or +1.0

var hatch_timer: float = 7.0
var is_alive: bool = true
var is_on_screen: bool = false
var screen_dir_hint: float = 0.0
var screen_rel_yaw: float = 0.0
var current_screen_radius: float = 54.0

var _age: float = 0.0
var _wiggle_phase: float = 0.0
var _pop_in_t: float = 0.0

@onready var egg_sprite: Sprite2D = $EggSprite
@onready var progress_ring: Node2D = $ProgressRing


func _ready() -> void:
	_wiggle_phase = randf() * TAU
	if egg_sprite != null and egg_sprite.texture == null:
		egg_sprite.texture = TEX_EGG_CLUSTER
	if progress_ring != null:
		progress_ring.draw.connect(_draw_progress_ring)


func setup(
	p_yaw: float,
	p_pitch: float,
	p_depth: float,
	p_edge_side: float = 1.0,
	p_hatch_duration: float = 7.0,
	p_spawn_count: int = 2
) -> void:
	world_yaw = wrapf(p_yaw, -PI, PI)
	world_pitch = clampf(p_pitch, -0.38, 0.38)
	world_depth = clampf(p_depth, 0.72, 1.28)
	edge_side = 1.0 if p_edge_side >= 0.0 else -1.0
	hatch_duration = maxf(2.0, p_hatch_duration)
	hatch_timer = hatch_duration
	spawn_count = maxi(2, p_spawn_count)
	is_alive = true
	_age = 0.0
	_pop_in_t = 0.0
	if egg_sprite != null:
		egg_sprite.flip_h = (edge_side < 0.0)


func get_hatch_progress() -> float:
	if hatch_duration <= 0.001:
		return 1.0
	return clampf(1.0 - (hatch_timer / hatch_duration), 0.0, 1.0)


func update_cluster(
	delta: float,
	cam_yaw: float,
	cam_pitch: float,
	viewport_size: Vector2,
	fov_x: float,
	fov_y: float
) -> void:
	if not is_alive:
		return

	_age += delta
	_pop_in_t = minf(1.0, _pop_in_t + delta * 4.5)
	hatch_timer = maxf(0.0, hatch_timer - delta)

	var progress := get_hatch_progress()
	var wiggle_freq := lerpf(5.0, 22.0, progress * progress)
	_wiggle_phase += delta * wiggle_freq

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
		position = Vector2(screen_x, screen_y)

		# Elastic pop-in + accelerating heartbeat pulse & wiggle as hatching nears
		var pop_ease := 1.0
		if _pop_in_t < 1.0:
			var t := _pop_in_t
			pop_ease = 1.0 + sin(t * PI) * 0.25 - (1.0 - t) * (1.0 - t) * 0.85

		var pulse_amp := lerpf(0.05, 0.20, progress)
		var pulse := sin(_wiggle_phase) * pulse_amp
		var base_scale := world_depth * 0.78 * pop_ease
		scale = Vector2(base_scale * (1.0 + pulse), base_scale * (1.0 - pulse * 0.7))

		var tilt_amp := lerpf(0.05, 0.22, progress * progress)
		rotation = edge_side * 0.14 + sin(_wiggle_phase * 1.35) * tilt_amp

		# Tint shifts from bright lime-yellow toward hot warning orange-red near hatch
		if egg_sprite != null:
			if progress > 0.65:
				var warn := clampf((progress - 0.65) / 0.35, 0.0, 1.0)
				var flash := 0.5 + 0.5 * sin(_wiggle_phase * 2.0)
				egg_sprite.modulate = Color.WHITE.lerp(Color(1.0, 0.42, 0.26, 1.0), warn * (0.45 + 0.55 * flash))
			else:
				egg_sprite.modulate = Color.WHITE

		current_screen_radius = hit_radius_px * world_depth
		is_on_screen = (
			screen_x >= -40.0
			and screen_x <= viewport_size.x + 40.0
			and screen_y >= -40.0
			and screen_y <= viewport_size.y + 40.0
		)
		screen_dir_hint = 0.0
		if progress_ring != null:
			progress_ring.queue_redraw()
	else:
		visible = false
		is_on_screen = false
		screen_dir_hint = 1.0 if rel_yaw > 0.0 else -1.0

	if hatch_timer <= 0.0:
		is_alive = false
		hatched.emit(self)


func destroy() -> void:
	if not is_alive:
		return
	is_alive = false
	is_on_screen = false
	queue_free()


func _draw_progress_ring() -> void:
	if not is_alive or progress_ring == null:
		return
	var progress := get_hatch_progress()
	var center := Vector2(0.0, 0.0)
	var radius := 62.0
	var ink := Color(0.05, 0.06, 0.08, 0.95)
	var bg_ring := Color(0.12, 0.16, 0.18, 0.76)

	# Color smoothly transitions lime -> yellow -> orange -> danger red
	var fill_col := Color(0.58, 0.96, 0.22, 1.0)
	if progress < 0.5:
		fill_col = fill_col.lerp(Color(1.0, 0.88, 0.16, 1.0), progress * 2.0)
	else:
		fill_col = Color(1.0, 0.88, 0.16, 1.0).lerp(Color(1.0, 0.22, 0.16, 1.0), (progress - 0.5) * 2.0)

	# Soft pulsing warning glow halo behind eggs (intensifies & speeds up near hatch)
	var glow_pulse := 0.5 + 0.5 * sin(_wiggle_phase * 1.4)
	var glow_alpha := lerpf(0.14, 0.34, progress) * (0.7 + 0.3 * glow_pulse)
	progress_ring.draw_circle(center, radius + 12.0 + glow_pulse * 8.0, Color(fill_col.r, fill_col.g, fill_col.b, glow_alpha))

	# Expanding shockwave pulse rings so hatching eggs catch the eye immediately
	var wave_speed := lerpf(0.85, 2.4, progress * progress)
	var wave_t := fposmod(_age * wave_speed, 1.0)
	var wave_r := radius + 6.0 + wave_t * lerpf(24.0, 44.0, progress)
	var wave_a := (1.0 - wave_t) * lerpf(0.35, 0.80, progress)
	progress_ring.draw_arc(center, wave_r, 0.0, TAU, 36, Color(fill_col.r, fill_col.g, fill_col.b, wave_a), lerpf(3.0, 5.5, progress), true)

	# Secondary urgent wave in the final 40%
	if progress > 0.60:
		var wave2_t := fposmod(_age * wave_speed + 0.5, 1.0)
		var wave2_r := radius + 6.0 + wave2_t * 44.0
		var wave2_a := (1.0 - wave2_t) * 0.72
		progress_ring.draw_arc(center, wave2_r, 0.0, TAU, 36, Color(1.0, 0.28, 0.16, wave2_a), 4.5, true)

	# Background comic ring
	progress_ring.draw_arc(center, radius, 0.0, TAU, 36, ink, 14.0, true)
	progress_ring.draw_arc(center, radius, 0.0, TAU, 36, bg_ring, 8.0, true)

	# Active hatching progress arc starting at top (-PI/2)
	if progress > 0.01:
		var start_ang := -PI * 0.5
		var end_ang := start_ang + TAU * progress
		progress_ring.draw_arc(center, radius, start_ang, end_ang, maxi(8, int(36.0 * progress)), fill_col, 8.0, true)

	# Comic vibration / shake arcs on left and right sides as eggs get close to hatching
	if progress > 0.45:
		var shake_t := clampf((progress - 0.45) / 0.55, 0.0, 1.0)
		var arc_off := 12.0 + sin(_wiggle_phase * 2.2) * 3.5
		var arc_col := Color(1.0, 0.94, 0.42, 0.92).lerp(Color(1.0, 0.30, 0.18, 0.98), shake_t)
		for side: float in [-1.0, 1.0]:
			var base_ang: float = 0.0 if side > 0.0 else PI
			var r1 := radius + arc_off
			progress_ring.draw_arc(center, r1, base_ang - 0.42, base_ang + 0.42, 10, ink, 6.5, true)
			progress_ring.draw_arc(center, r1, base_ang - 0.42, base_ang + 0.42, 10, arc_col, 3.2, true)
			if shake_t > 0.45:
				var r2 := radius + arc_off + 11.0
				progress_ring.draw_arc(center, r2, base_ang - 0.30, base_ang + 0.30, 8, ink, 5.5, true)
				progress_ring.draw_arc(center, r2, base_ang - 0.30, base_ang + 0.30, 8, arc_col, 2.6, true)

	# Pulsing warning badge at top when halfway or closer to hatching
	if progress > 0.50:
		var warn_t := clampf((progress - 0.50) / 0.50, 0.0, 1.0)
		var pulse := 0.5 + 0.5 * sin(_wiggle_phase * 2.2)
		var badge_pos := Vector2(0.0, -radius - 16.0 - pulse * 3.0)
		var badge_r := lerpf(12.0, 15.5, warn_t) + pulse * 3.5
		progress_ring.draw_circle(badge_pos, badge_r + 3.2, ink)
		progress_ring.draw_circle(badge_pos, badge_r, Color(1.0, 0.68, 0.14, 1.0).lerp(Color(1.0, 0.22, 0.14, 1.0), warn_t).lerp(Color(1.0, 0.95, 0.28, 1.0), pulse * 0.45))
		# Exclamation bar and dot
		progress_ring.draw_line(badge_pos + Vector2(0.0, -7.5), badge_pos + Vector2(0.0, 2.0), ink, 4.2, true)
		progress_ring.draw_circle(badge_pos + Vector2(0.0, 6.8), 2.4, ink)

