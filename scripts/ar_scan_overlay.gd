extends Node2D
class_name ArScanOverlay

## Comic-styled AR visual feedback overlay rendered over the live camera feed:
## - Keyframe capture viewfinder corner pulses
## - Depth-lock cyan scanline wave
## - Subtle animated horizontal pan chevrons when horizontal movement is needed for depth
## - Highlighted vertical edge brackets & depth-confirmed diamond nodes
## - Pulsing target beacons on edges where mosquitos are approaching or laying eggs

var _time: float = 0.0
var _keyframe_flash: float = 0.0
var _depth_sweep: float = 1.0
var _has_depth: bool = false
var _baseline_progress: float = 0.0
var _keyframe_count: int = 0
var _max_keyframes: int = 6
var _edge_markers: Array[Dictionary] = []
var _nesting_beacons: Array[Dictionary] = []
var _viewport_size: Vector2 = Vector2(1280, 720)


func trigger_keyframe_pulse() -> void:
	_keyframe_flash = 1.0


func trigger_depth_sweep() -> void:
	_depth_sweep = 0.0


func update_overlay(
	delta: float,
	vp_size: Vector2,
	scan_status: Dictionary,
	edge_markers: Array[Dictionary],
	nesting_beacons: Array[Dictionary]
) -> void:
	_time += delta
	_viewport_size = vp_size
	_has_depth = bool(scan_status.get("has_depth", false))
	_baseline_progress = clampf(float(scan_status.get("baseline_progress", 0.0)), 0.0, 1.0)
	_keyframe_count = int(scan_status.get("keyframe_count", 0))
	_max_keyframes = maxi(1, int(scan_status.get("max_keyframes", 6)))
	_edge_markers = edge_markers
	_nesting_beacons = nesting_beacons

	if _keyframe_flash > 0.0:
		_keyframe_flash = maxf(0.0, _keyframe_flash - delta * 2.6)
	if _depth_sweep < 1.0:
		_depth_sweep = minf(1.0, _depth_sweep + delta * 1.9)

	queue_redraw()


func _draw() -> void:
	var vp := _viewport_size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return

	var ink := Color(0.04, 0.06, 0.09, 0.88)
	var min_dim := minf(vp.x, vp.y)
	var is_tall := vp.y > vp.x * 1.05

	# 1. Translucent depth-lock scanline wave sweeping left-to-right when depth updates
	if _depth_sweep < 1.0:
		var sx := lerpf(-60.0, vp.x + 60.0, _depth_sweep)
		var wave_alpha := sin(_depth_sweep * PI) * 0.34
		var band_w := clampf(vp.x * 0.07, 36.0, 96.0)
		draw_rect(Rect2(sx - band_w * 0.5, 0.0, band_w, vp.y), Color(0.22, 0.94, 0.98, wave_alpha * 0.45), true)
		draw_line(Vector2(sx, 0.0), Vector2(sx, vp.y), Color(0.65, 1.0, 0.96, wave_alpha * 1.3), 3.5, true)

	# 2. Comic AR viewfinder corner brackets (pulse cyan/yellow when a keyframe is captured)
	var margin := clampf(min_dim * 0.045, 22.0, 48.0) - _keyframe_flash * 8.0
	var arm := clampf(min_dim * 0.065, 34.0, 66.0)
	var base_corner_col := Color(0.26, 0.94, 0.62, 0.52) if _has_depth else Color(0.26, 0.86, 0.98, 0.48)
	var corner_col := base_corner_col.lerp(Color(1.0, 0.92, 0.24, 0.96), _keyframe_flash)
	var corner_w := 3.5 + _keyframe_flash * 2.5
	var corners := [
		[Vector2(margin, margin), Vector2(1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(vp.x - margin, margin), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(margin, vp.y - margin), Vector2(1.0, 0.0), Vector2(0.0, -1.0)],
		[Vector2(vp.x - margin, vp.y - margin), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)],
	]
	for c in corners:
		var pt: Vector2 = c[0]
		var dx: Vector2 = c[1]
		var dy: Vector2 = c[2]
		draw_line(pt, pt + dx * arm, ink, corner_w + 3.0, true)
		draw_line(pt, pt + dy * arm, ink, corner_w + 3.0, true)
		draw_line(pt, pt + dx * arm, corner_col, corner_w, true)
		draw_line(pt, pt + dy * arm, corner_col, corner_w, true)

	# 3. Horizontal movement guide chevrons when depth is not yet locked
	if not _has_depth:
		var pan_y := vp.y * (0.28 if is_tall else 0.26)
		var pulse := 0.5 + 0.5 * sin(_time * 4.2)
		var shift := sin(_time * 3.4) * 14.0
		var chev_col := Color(0.32, 0.92, 1.0, 0.48 + pulse * 0.34).lerp(Color(1.0, 0.90, 0.26, 0.82), _baseline_progress * 0.5)
		var chev_size := 15.0 if is_tall else 11.0
		for side: float in [-1.0, 1.0]:
			for k in range(2):
				var cx: float = vp.x * 0.5 + side * (clampf(vp.x * 0.16, 110.0, 210.0) + float(k) * (chev_size * 1.45) + side * shift)
				var tip := Vector2(cx + side * chev_size, pan_y)
				var top_p := Vector2(cx - side * chev_size * 0.45, pan_y - chev_size)
				var bot_p := Vector2(cx - side * chev_size * 0.45, pan_y + chev_size)
				var a_mult := 1.0 if k == 0 else 0.65
				var c_ink := Color(ink.r, ink.g, ink.b, ink.a * a_mult * 0.75)
				var c_fill := Color(chev_col.r, chev_col.g, chev_col.b, chev_col.a * a_mult)
				draw_line(top_p, tip, c_ink, 6.5, true)
				draw_line(bot_p, tip, c_ink, 6.5, true)
				draw_line(top_p, tip, c_fill, 3.4, true)
				draw_line(bot_p, tip, c_fill, 3.4, true)

	# 4. Detected vertical edge highlights (crisp comic brackets along real-world vertical edges)
	var edge_pulse := 0.5 + 0.5 * sin(_time * 4.5)
	for m in _edge_markers:
		var pos: Vector2 = m.get("pos", Vector2.ZERO)
		var sc: float = clampf(float(m.get("scale", 1.0)), 0.75, 1.30)
		var has_d: bool = bool(m.get("has_depth", false))
		var side: float = float(m.get("edge_side", 1.0))

		var half_h := (54.0 if is_tall else 42.0) * sc
		var tick_w := (14.0 if is_tall else 11.0) * sc
		var edge_col := Color(0.28, 0.98, 0.66, 0.84) if has_d else Color(0.32, 0.86, 1.0, 0.64)
		var ink_e := Color(ink.r, ink.g, ink.b, 0.78 if has_d else 0.58)

		# Dashed vertical bar along the detected edge
		var segs := 4
		var seg_step := (half_h * 2.0) / float(segs)
		for s in range(segs):
			var y0 := pos.y - half_h + float(s) * seg_step + 3.0
			var y1 := y0 + seg_step - 8.0
			draw_line(Vector2(pos.x, y0), Vector2(pos.x, y1), ink_e, 6.0, true)
			draw_line(Vector2(pos.x, y0), Vector2(pos.x, y1), edge_col, 3.0, true)

		# Top & bottom comic edge ticks pointing toward the foreground/edge side
		var top_pt := Vector2(pos.x, pos.y - half_h)
		var bot_pt := Vector2(pos.x, pos.y + half_h)
		draw_line(top_pt, top_pt + Vector2(side * tick_w, 0.0), ink_e, 6.0, true)
		draw_line(bot_pt, bot_pt + Vector2(side * tick_w, 0.0), ink_e, 6.0, true)
		draw_line(top_pt, top_pt + Vector2(side * tick_w, 0.0), edge_col, 3.0, true)
		draw_line(bot_pt, bot_pt + Vector2(side * tick_w, 0.0), edge_col, 3.0, true)

		# Center depth-confirmed diamond node
		var dia_r := (7.5 + edge_pulse * 2.0 if has_d else 5.0) * sc
		var dia_pts := PackedVector2Array([
			pos + Vector2(0.0, -dia_r),
			pos + Vector2(dia_r, 0.0),
			pos + Vector2(0.0, dia_r),
			pos + Vector2(-dia_r, 0.0),
		])
		draw_colored_polygon(dia_pts, Color(1.0, 0.90, 0.24, 0.92) if has_d else edge_col)
		var dia_outline := PackedVector2Array([
			dia_pts[0], dia_pts[1], dia_pts[2], dia_pts[3], dia_pts[0],
		])
		draw_polyline(dia_outline, ink_e, 2.2, true)

	# 5. Active egg-laying / approaching target beacons on vertical edges
	for b in _nesting_beacons:
		var pos: Vector2 = b.get("pos", Vector2.ZERO)
		var bug_pos: Vector2 = b.get("bug_pos", pos)
		var bug_visible: bool = bool(b.get("bug_visible", false))
		var is_laying: bool = bool(b.get("laying", false))
		var progress: float = clampf(float(b.get("progress", 0.0)), 0.0, 1.0)
		var sc: float = clampf(float(b.get("scale", 1.0)), 0.75, 1.30)
		var side: float = float(b.get("edge_side", 1.0))

		var b_col := Color(0.64, 1.0, 0.24, 0.95).lerp(Color(1.0, 0.42, 0.14, 0.98), progress if is_laying else 0.15)
		var b_pulse := 0.5 + 0.5 * sin(_time * (10.0 if is_laying else 6.5))

		# Subtle dashed guidance line from approaching mosquito to its chosen vertical edge
		if bug_visible and not is_laying and bug_pos.distance_to(pos) > 36.0:
			var dir := (pos - bug_pos).normalized()
			var dist := bug_pos.distance_to(pos)
			var d := 24.0
			while d < dist - 24.0:
				var p0 := bug_pos + dir * d
				var p1 := bug_pos + dir * minf(d + 12.0, dist - 24.0)
				draw_line(p0, p1, ink, 5.0, true)
				draw_line(p0, p1, b_col, 2.5, true)
				d += 24.0

		# Highlighted vertical edge rail at the target spot
		var rail_h := 56.0 * sc
		draw_line(pos + Vector2(0.0, -rail_h), pos + Vector2(0.0, rail_h), ink, 8.5, true)
		draw_line(pos + Vector2(0.0, -rail_h), pos + Vector2(0.0, rail_h), b_col, 4.5, true)
		draw_line(pos + Vector2(0.0, -rail_h), pos + Vector2(side * 16.0 * sc, -rail_h), ink, 8.0, true)
		draw_line(pos + Vector2(0.0, rail_h), pos + Vector2(side * 16.0 * sc, rail_h), ink, 8.0, true)
		draw_line(pos + Vector2(0.0, -rail_h), pos + Vector2(side * 16.0 * sc, -rail_h), b_col, 4.0, true)
		draw_line(pos + Vector2(0.0, rail_h), pos + Vector2(side * 16.0 * sc, rail_h), b_col, 4.0, true)

		# Pulsing target ring around the landing spot
		var ring_r := (26.0 + b_pulse * 8.0) * sc
		draw_arc(pos, ring_r, 0.0, TAU, 28, ink, 6.5, true)
		draw_arc(pos, ring_r, 0.0, TAU, 28, b_col, 3.4, true)
