class_name ComicPanelDecor
extends Control

## Lightweight comic-arcade & AR target-range UI chrome overlay.
## Draws crisp hazard stripes, corner rivets, AR viewfinder brackets,
## comic halftone dots, or stat-card top accent bars without blocking input.

@export_enum("HeaderBanner", "WindowBackdrop", "StatAccent") var decor_mode: int = 0:
	set(value):
		decor_mode = value
		queue_redraw()

@export var accent_color: Color = Color(1.0, 0.82, 0.14, 1.0):
	set(value):
		accent_color = value
		queue_redraw()

@export var secondary_color: Color = Color(0.22, 0.72, 0.84, 1.0):
	set(value):
		secondary_color = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	var s := size
	if s.x <= 4.0 or s.y <= 4.0:
		return

	match decor_mode:
		0:
			_draw_header_banner(s)
		1:
			_draw_window_backdrop(s)
		2:
			_draw_stat_accent(s)


func _draw_header_banner(s: Vector2) -> void:
	var ink := Color(0.04, 0.05, 0.07, 1.0)

	# Subtle top specular highlight band inside the header
	draw_rect(Rect2(12.0, 4.0, maxf(0.0, s.x - 24.0), 4.0), Color(1.0, 1.0, 1.0, 0.14))

	# Subtle diagonal comic speed/grid lines in background
	var stripe_col := Color(1.0, 1.0, 1.0, 0.04)
	var step := 22.0
	var x := -s.y
	while x < s.x + s.y:
		var pts := PackedVector2Array([
			Vector2(x, 0.0),
			Vector2(x + 8.0, 0.0),
			Vector2(x + 8.0 - s.y * 0.45, s.y),
			Vector2(x - s.y * 0.45, s.y),
		])
		draw_colored_polygon(pts, stripe_col)
		x += step

	# Bottom hazard caution stripe trim (just above the 4px header bottom border)
	var bar_h := 7.0
	var bar_y := s.y - bar_h - 4.0
	draw_rect(Rect2(0.0, bar_y - 2.0, s.x, 2.0), ink)
	draw_rect(Rect2(0.0, bar_y, s.x, bar_h), Color(0.07, 0.09, 0.12, 1.0))

	var haz_w := 14.0
	var hx := -bar_h
	while hx < s.x + bar_h:
		var hpts := PackedVector2Array([
			Vector2(hx, bar_y + bar_h),
			Vector2(hx + haz_w * 0.55, bar_y + bar_h),
			Vector2(hx + haz_w * 0.55 + bar_h, bar_y),
			Vector2(hx + bar_h, bar_y),
		])
		draw_colored_polygon(hpts, accent_color)
		hx += haz_w

	# 4 comic corner rivets
	var rivet_margin_x := 14.0
	var rivet_top_y := 13.0
	var rivet_bot_y := maxf(rivet_top_y + 12.0, bar_y - 12.0)
	var rivets := [
		Vector2(rivet_margin_x, rivet_top_y),
		Vector2(s.x - rivet_margin_x, rivet_top_y),
		Vector2(rivet_margin_x, rivet_bot_y),
		Vector2(s.x - rivet_margin_x, rivet_bot_y),
	]
	for pos in rivets:
		_draw_rivet(pos)

	# Subtle AR target reticle accents on left & right mid-edges (when wide enough)
	if s.x >= 440.0:
		var mid_y := (bar_y) * 0.5
		_draw_mini_reticle(Vector2(34.0, mid_y), 9.0, Color(accent_color.r, accent_color.g, accent_color.b, 0.42))
		_draw_mini_reticle(Vector2(s.x - 34.0, mid_y), 9.0, Color(accent_color.r, accent_color.g, accent_color.b, 0.42))


func _draw_rivet(center: Vector2) -> void:
	draw_circle(center, 4.6, Color(0.04, 0.05, 0.07, 1.0))
	draw_circle(center, 2.8, Color(0.76, 0.82, 0.88, 0.92))
	draw_circle(center + Vector2(-0.8, -0.8), 1.0, Color(1.0, 1.0, 1.0, 0.9))


func _draw_mini_reticle(center: Vector2, r: float, col: Color) -> void:
	draw_arc(center, r, 0.0, TAU, 20, col, 1.8, true)
	draw_line(center + Vector2(-r - 4.0, 0.0), center + Vector2(-r + 3.0, 0.0), col, 1.8, true)
	draw_line(center + Vector2(r - 3.0, 0.0), center + Vector2(r + 4.0, 0.0), col, 1.8, true)
	draw_line(center + Vector2(0.0, -r - 4.0), center + Vector2(0.0, -r + 3.0), col, 1.8, true)
	draw_line(center + Vector2(0.0, r - 3.0), center + Vector2(0.0, r + 4.0), col, 1.8, true)
	draw_circle(center, 1.6, col)


func _draw_window_backdrop(s: Vector2) -> void:
	# Subtle comic halftone dots in bottom-left and bottom-right corners
	var dot_col := Color(secondary_color.r, secondary_color.g, secondary_color.b, 0.08)
	var spacing := 14.0
	var cols := 7
	var rows := 5
	for row in range(rows):
		for col_i in range(cols):
			var dist := float(row + col_i)
			var radius := clampf(3.4 - dist * 0.42, 0.8, 3.4)
			if radius <= 0.9:
				continue
			var lx := 14.0 + float(col_i) * spacing
			var by := s.y - 14.0 - float(row) * spacing
			draw_circle(Vector2(lx, by), radius, dot_col)
			var rx := s.x - 14.0 - float(col_i) * spacing
			draw_circle(Vector2(rx, by), radius, dot_col)

	# Crisp AR viewfinder corner brackets at bottom-left and bottom-right
	var b_col := Color(accent_color.r, accent_color.g, accent_color.b, 0.34)
	var pad := 11.0
	var arm := 18.0
	var w := 2.5
	# Bottom-left bracket
	draw_line(Vector2(pad, s.y - pad - arm), Vector2(pad, s.y - pad), b_col, w, true)
	draw_line(Vector2(pad, s.y - pad), Vector2(pad + arm, s.y - pad), b_col, w, true)
	# Bottom-right bracket
	draw_line(Vector2(s.x - pad, s.y - pad - arm), Vector2(s.x - pad, s.y - pad), b_col, w, true)
	draw_line(Vector2(s.x - pad, s.y - pad), Vector2(s.x - pad - arm, s.y - pad), b_col, w, true)


func _draw_stat_accent(s: Vector2) -> void:
	# Bold colored top bar inset cleanly at top of stat card + subtle corner ticks
	var bar_rect := Rect2(4.0, 0.0, maxf(0.0, s.x - 8.0), 5.0)
	draw_rect(bar_rect, accent_color)
	draw_circle(Vector2(6.0, s.y - 6.0), 2.2, Color(accent_color.r, accent_color.g, accent_color.b, 0.45))
	draw_circle(Vector2(s.x - 6.0, s.y - 6.0), 2.2, Color(accent_color.r, accent_color.g, accent_color.b, 0.45))
