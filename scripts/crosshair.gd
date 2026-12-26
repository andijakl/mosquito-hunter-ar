extends Node2D
class_name CrosshairReticle

@export var outer_radius: float = 42.0
@export var inner_gap: float = 11.0
@export var tick_length: float = 20.0

var _base_outer_radius: float = 42.0
var _base_inner_gap: float = 11.0
var _base_tick_length: float = 20.0
var _base_captured: bool = false

var is_locked_on: bool = false
var _kick_amount: float = 0.0
var _kick_vel: float = 0.0
var _rot_kick: float = 0.0
var _pulse_time: float = 0.0

var _hit_marker_timer: float = 0.0
var _hit_marker_duration: float = 0.22
var _hit_marker_color: Color = Color(1.0, 0.96, 0.25, 1.0)
var _hit_marker_style: int = 0 # 0 = none, 1 = normal X, 2 = armor diamond/ricochet, 3 = celebratory double-X
var _miss_flash_timer: float = 0.0


func _ready() -> void:
	_capture_base_metrics()


func _capture_base_metrics() -> void:
	if _base_captured:
		return
	_base_captured = true
	_base_outer_radius = outer_radius
	_base_inner_gap = inner_gap
	_base_tick_length = tick_length


func set_reticle_scale(scale_mult: float) -> void:
	_capture_base_metrics()
	var s := clampf(scale_mult, 0.75, 1.65)
	outer_radius = _base_outer_radius * s
	inner_gap = _base_inner_gap * s
	tick_length = _base_tick_length * s
	queue_redraw()


func _process(delta: float) -> void:
	_pulse_time += delta * (9.5 if is_locked_on else 3.0)

	# Damped spring snap-back for crisp recoil feel
	var spring_k := 310.0
	var damping := 22.0
	var accel := -spring_k * _kick_amount - damping * _kick_vel
	_kick_vel += accel * delta
	_kick_amount += _kick_vel * delta
	if absf(_kick_amount) < 0.08 and absf(_kick_vel) < 0.5:
		_kick_amount = 0.0
		_kick_vel = 0.0

	_rot_kick = lerpf(_rot_kick, 0.0, clampf(delta * 18.0, 0.0, 1.0))
	rotation = _rot_kick

	if _hit_marker_timer > 0.0:
		_hit_marker_timer = maxf(0.0, _hit_marker_timer - delta)
	if _miss_flash_timer > 0.0:
		_miss_flash_timer = maxf(0.0, _miss_flash_timer - delta)

	queue_redraw()


func trigger_shot_kick(outcome: String = "miss") -> void:
	match outcome:
		"miss":
			_kick_amount = 8.5
			_kick_vel = 55.0
			_rot_kick = randf_range(-0.04, 0.04)
			_hit_marker_style = 0
			_hit_marker_timer = 0.0
			_miss_flash_timer = 0.14
		"armor":
			_kick_amount = 20.0
			_kick_vel = 135.0
			_rot_kick = randf_range(-0.14, 0.14)
			_hit_marker_style = 2
			_hit_marker_color = Color(0.88, 0.94, 1.0, 1.0)
			_hit_marker_duration = 0.26
			_hit_marker_timer = _hit_marker_duration
			_miss_flash_timer = 0.0
		"speedster":
			_kick_amount = 19.0
			_kick_vel = 140.0
			_rot_kick = randf_range(-0.12, 0.12)
			_hit_marker_style = 3
			_hit_marker_color = Color(0.35, 1.0, 0.56, 1.0)
			_hit_marker_duration = 0.26
			_hit_marker_timer = _hit_marker_duration
			_miss_flash_timer = 0.0
		"armored_kill":
			_kick_amount = 22.0
			_kick_vel = 155.0
			_rot_kick = randf_range(-0.15, 0.15)
			_hit_marker_style = 3
			_hit_marker_color = Color(1.0, 0.45, 0.62, 1.0)
			_hit_marker_duration = 0.28
			_hit_marker_timer = _hit_marker_duration
			_miss_flash_timer = 0.0
		"golden":
			_kick_amount = 24.0
			_kick_vel = 175.0
			_rot_kick = randf_range(-0.16, 0.16)
			_hit_marker_style = 3
			_hit_marker_color = Color(1.0, 0.9, 0.18, 1.0)
			_hit_marker_duration = 0.34
			_hit_marker_timer = _hit_marker_duration
			_miss_flash_timer = 0.0
		_:
			# Standard hit/kill
			_kick_amount = 17.5
			_kick_vel = 120.0
			_rot_kick = randf_range(-0.1, 0.1)
			_hit_marker_style = 1
			_hit_marker_color = Color(1.0, 0.96, 0.3, 1.0)
			_hit_marker_duration = 0.22
			_hit_marker_timer = _hit_marker_duration
			_miss_flash_timer = 0.0


func set_locked_on(locked: bool) -> void:
	if is_locked_on != locked:
		is_locked_on = locked
		queue_redraw()


func _draw() -> void:
	var r := maxf(24.0, outer_radius + _kick_amount + (sin(_pulse_time) * 3.0 if is_locked_on else 0.0))
	var main_col := Color(1.0, 0.92, 0.15, 1.0) if is_locked_on else Color(1.0, 0.25, 0.22, 0.95)
	if _miss_flash_timer > 0.0:
		main_col = main_col.lerp(Color(0.72, 0.72, 0.76, 0.85), clampf(_miss_flash_timer / 0.14, 0.0, 1.0) * 0.65)
	var ink_col := Color(0.06, 0.06, 0.08, 0.95)

	# Bold comic ink outer ring + colored ring
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, ink_col, 9.0, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, main_col, 4.5, true)

	# Four crosshair arms (top, bottom, left, right)
	var dirs: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
	for d in dirs:
		var p1: Vector2 = d * maxf(6.0, inner_gap + _kick_amount * 0.42)
		var p2: Vector2 = d * (r + tick_length * 0.65)
		draw_line(p1, p2, ink_col, 8.5, true)
		draw_line(p1, p2, main_col, 4.0, true)

	# Outcome-specific comic hit-marker
	if _hit_marker_timer > 0.0 and _hit_marker_style > 0:
		var t := clampf(_hit_marker_timer / maxf(0.01, _hit_marker_duration), 0.0, 1.0)
		var alpha := clampf(t * 1.4, 0.0, 1.0)
		var hm_ink := Color(0.06, 0.06, 0.09, alpha * 0.96)
		var hm_col := Color(_hit_marker_color.r, _hit_marker_color.g, _hit_marker_color.b, alpha)
		var spread := lerpf(1.22, 0.88, t)
		var diags: Array[Vector2] = [
			Vector2(1.0, 1.0).normalized(),
			Vector2(-1.0, 1.0).normalized(),
			Vector2(-1.0, -1.0).normalized(),
			Vector2(1.0, -1.0).normalized(),
		]
		if _hit_marker_style == 2:
			# Metallic armor ricochet diamond + chevron ticks
			var d_rad := 26.0 * spread
			var d_pts := PackedVector2Array([
				Vector2(0.0, -d_rad),
				Vector2(d_rad, 0.0),
				Vector2(0.0, d_rad),
				Vector2(-d_rad, 0.0),
				Vector2(0.0, -d_rad),
			])
			draw_polyline(d_pts, hm_ink, 8.5, true)
			draw_polyline(d_pts, hm_col, 4.2, true)
			for d in diags:
				var a := d * (18.0 * spread)
				var b := d * (36.0 * spread)
				draw_line(a, b, hm_ink, 7.5, true)
				draw_line(a, b, hm_col, 3.5, true)
		else:
			# Snappy comic X hit-marker (double-burst for special/rare kills)
			var inner_d := 11.0 * spread
			var outer_d := (34.0 if _hit_marker_style == 3 else 28.0) * spread
			for d in diags:
				var a := d * inner_d
				var b := d * outer_d
				draw_line(a, b, hm_ink, 9.5, true)
				draw_line(a, b, hm_col, 4.8, true)
			if _hit_marker_style == 3:
				draw_arc(Vector2.ZERO, (r + 12.0) * spread, 0.0, TAU, 36, hm_ink, 6.0, true)
				draw_arc(Vector2.ZERO, (r + 12.0) * spread, 0.0, TAU, 36, hm_col, 2.8, true)

	# Center dot
	draw_circle(Vector2.ZERO, 5.5, ink_col)
	draw_circle(Vector2.ZERO, 3.0, Color(1.0, 1.0, 1.0, 1.0) if is_locked_on else main_col)
