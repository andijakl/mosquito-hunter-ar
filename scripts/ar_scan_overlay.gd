extends Node2D
class_name ArScanOverlay

## Transparent color-coded depth estimation overlay rendered over the live camera feed
## when the player enables "Depth Display" in Settings.
## Replaces the old bracket/reticle overlay with a smooth translucent depth heatmap
## (warm coral/orange = near, emerald/cyan = mid, cool indigo/blue = far).

var _time: float = 0.0
var _viewport_size: Vector2 = Vector2(1280, 720)
var _camera_rect: Rect2 = Rect2(0, 0, 1280, 720)
var _has_depth: bool = false
var _depth_cols: int = 8
var _depth_rows: int = 6
var _depth_img: Image
var _depth_tex: ImageTexture


func update_depth_overlay(
	delta: float,
	vp_size: Vector2,
	camera_rect: Rect2,
	depth_map: PackedFloat32Array,
	depth_confidence: PackedFloat32Array,
	grid_size: Vector2i,
	has_depth: bool
) -> void:
	_time += delta
	_viewport_size = vp_size
	_camera_rect = camera_rect
	_has_depth = has_depth

	var cols := maxi(1, grid_size.x)
	var rows := maxi(1, grid_size.y)
	var expected := cols * rows

	if _depth_img == null or _depth_cols != cols or _depth_rows != rows:
		_depth_cols = cols
		_depth_rows = rows
		_depth_img = Image.create(cols, rows, false, Image.FORMAT_RGBA8)
		_depth_tex = ImageTexture.create_from_image(_depth_img)

	var pulse := 0.5 + 0.5 * sin(_time * 2.4)
	if has_depth and depth_map.size() == expected:
		var has_conf := depth_confidence.size() == expected
		for y in range(rows):
			for x in range(cols):
				var idx := y * cols + x
				var d := clampf(depth_map[idx], 0.0, 1.0)
				var conf := clampf(depth_confidence[idx], 0.0, 1.0) if has_conf else 0.75
				var col := _depth_to_color(d)
				# Only cells with a measurement are colored, the camera and mosquitos stay visible below
				col.a = lerpf(0.35, 0.60, conf) if conf > 0.15 else 0.0
				_depth_img.set_pixel(x, y, col)
	else:
		# Subtle translucent scanning wash while initial sideways parallax baseline is still being gathered
		for y in range(rows):
			for x in range(cols):
				var wave := 0.5 + 0.5 * sin(_time * 3.0 + float(x) * 0.55 + float(y) * 0.35)
				var col := Color(0.16, 0.72, 0.90, 0.12 + 0.09 * wave * (0.6 + 0.4 * pulse))
				_depth_img.set_pixel(x, y, col)

	_depth_tex.update(_depth_img)
	queue_redraw()


func _depth_to_color(depth_01: float) -> Color:
	# 0.0 (near) -> warm coral-orange -> gold -> emerald-cyan (mid) -> deep blue (far, 1.0)
	var t := clampf(depth_01, 0.0, 1.0)
	var c_near := Color(1.0, 0.28, 0.14, 1.0)
	var c_mid_near := Color(1.0, 0.80, 0.16, 1.0)
	var c_mid_far := Color(0.14, 0.88, 0.74, 1.0)
	var c_far := Color(0.16, 0.30, 0.94, 1.0)
	if t < 0.33:
		return c_near.lerp(c_mid_near, t / 0.33)
	if t < 0.66:
		return c_mid_near.lerp(c_mid_far, (t - 0.33) / 0.33)
	return c_mid_far.lerp(c_far, (t - 0.66) / 0.34)


func _draw() -> void:
	if _viewport_size.x <= 1.0 or _viewport_size.y <= 1.0:
		return
	if _depth_tex == null:
		return

	var draw_rect_area := _camera_rect
	if draw_rect_area.size.x <= 1.0 or draw_rect_area.size.y <= 1.0:
		draw_rect_area = Rect2(Vector2.ZERO, _viewport_size)

	# Transparent depth estimation heatmap. Sharp cells show what was really measured
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_texture_rect(_depth_tex, draw_rect_area, false)

	# Compact horizontal color-bar legend at bottom-right so Near/Far colors are self-explanatory
	var is_tall := _viewport_size.y > _viewport_size.x * 1.05
	var bar_w := 220.0 if is_tall else 160.0
	var bar_h := 18.0 if is_tall else 12.0
	var pad := 24.0 if is_tall else 18.0
	var bx := _viewport_size.x - pad - bar_w
	var by := _viewport_size.y - pad - bar_h
	var bg_rect := Rect2(bx - 6.0, by - 6.0, bar_w + 12.0, bar_h + 12.0)
	draw_rect(bg_rect, Color(0.05, 0.08, 0.12, 0.72), true)
	draw_rect(bg_rect, Color(0.04, 0.05, 0.07, 0.95), false, 2.0)

	var steps := 24
	var step_w := bar_w / float(steps)
	for i in range(steps):
		var t := float(i) / float(steps - 1)
		var c := _depth_to_color(t)
		c.a = 0.90
		draw_rect(Rect2(bx + float(i) * step_w, by, step_w + 0.5, bar_h), c, true)
