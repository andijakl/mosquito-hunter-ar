extends Node2D
class_name ComicParticleBurst

enum BurstKind {
	STANDARD_KILL,
	SPEEDSTER_KILL,
	ARMOR_CRACK,
	ARMORED_KILL,
	GOLDEN_KILL,
	EGG_POP,
	EGG_HATCH,
}

enum ShapeType {
	STAR4,
	STAR5,
	SHARD,
	STREAK,
	CONFETTI,
	DIAMOND,
	DOT,
}

const INK_COLOR := Color(0.06, 0.06, 0.09, 1.0)

var _particles: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _elapsed: float = 0.0
var _max_duration: float = 0.7


func setup(kind: BurstKind, scale_mult: float = 1.0) -> void:
	_particles.clear()
	_rings.clear()
	_elapsed = 0.0

	match kind:
		BurstKind.STANDARD_KILL:
			_max_duration = 0.62
			_add_ring(14.0 * scale_mult, 84.0 * scale_mult, 7.5, Color(1.0, 0.92, 0.22, 1.0), 0.24)
			var cols: Array[Color] = [
				Color(1.0, 0.92, 0.16, 1.0),
				Color(1.0, 0.68, 0.12, 1.0),
				Color(1.0, 0.98, 0.85, 1.0),
				Color(1.0, 0.34, 0.18, 1.0),
			]
			for i in range(18):
				var ang := (float(i) / 18.0) * TAU + randf_range(-0.22, 0.22)
				var spd := randf_range(170.0, 420.0) * scale_mult
				var shape := ShapeType.STAR4 if i % 3 == 0 else (ShapeType.STAR5 if i % 3 == 1 else ShapeType.DOT)
				_add_particle(
					Vector2.ZERO,
					Vector2(cos(ang), sin(ang)) * spd,
					randf() * TAU,
					randf_range(-10.0, 10.0),
					randf_range(9.0, 18.0) * scale_mult,
					cols[i % cols.size()],
					shape,
					520.0,
					3.4,
					randf_range(0.32, 0.56),
					false
				)

		BurstKind.SPEEDSTER_KILL:
			_max_duration = 0.64
			_add_ring(16.0 * scale_mult, 105.0 * scale_mult, 8.0, Color(0.32, 1.0, 0.58, 1.0), 0.22)
			_add_ring(8.0 * scale_mult, 74.0 * scale_mult, 5.0, Color(0.42, 0.98, 1.0, 1.0), 0.18)
			var cols: Array[Color] = [
				Color(0.34, 1.0, 0.48, 1.0),
				Color(0.32, 0.96, 1.0, 1.0),
				Color(0.92, 1.0, 0.42, 1.0),
				Color(1.0, 1.0, 1.0, 1.0),
			]
			for i in range(24):
				var ang := (float(i) / 24.0) * TAU + randf_range(-0.18, 0.18)
				var spd := randf_range(260.0, 620.0) * scale_mult
				var shape := ShapeType.STREAK if i % 2 == 0 else ShapeType.STAR4
				_add_particle(
					Vector2.ZERO,
					Vector2(cos(ang), sin(ang)) * spd,
					ang,
					0.0 if shape == ShapeType.STREAK else randf_range(-14.0, 14.0),
					randf_range(10.0, 20.0) * scale_mult,
					cols[i % cols.size()],
					shape,
					260.0,
					4.5,
					randf_range(0.26, 0.54),
					true
				)

		BurstKind.ARMOR_CRACK:
			_max_duration = 0.66
			_add_ring(12.0 * scale_mult, 92.0 * scale_mult, 9.0, Color(0.92, 0.95, 1.0, 1.0), 0.20)
			var spark_cols: Array[Color] = [
				Color(1.0, 1.0, 1.0, 1.0),
				Color(0.84, 0.92, 1.0, 1.0),
				Color(1.0, 0.88, 0.45, 1.0),
			]
			var chip_cols: Array[Color] = [
				Color(0.68, 0.72, 0.82, 1.0),
				Color(0.56, 0.34, 0.78, 1.0),
				Color(0.85, 0.88, 0.95, 1.0),
			]
			# Crisp metallic sparks
			for i in range(14):
				var ang := randf() * TAU
				var spd := randf_range(260.0, 560.0) * scale_mult
				_add_particle(
					Vector2.ZERO,
					Vector2(cos(ang), sin(ang)) * spd,
					ang,
					0.0,
					randf_range(10.0, 18.0) * scale_mult,
					spark_cols[i % spark_cols.size()],
					ShapeType.STREAK,
					480.0,
					4.2,
					randf_range(0.22, 0.40),
					false
				)
			# Jagged metallic armor chips
			for i in range(10):
				var ang := randf_range(-PI * 0.95, -PI * 0.05) + randf_range(-0.3, 0.3)
				var spd := randf_range(160.0, 380.0) * scale_mult
				_add_particle(
					Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0)),
					Vector2(cos(ang), sin(ang)) * spd,
					randf() * TAU,
					randf_range(-15.0, 15.0),
					randf_range(10.0, 17.0) * scale_mult,
					chip_cols[i % chip_cols.size()],
					ShapeType.SHARD,
					1150.0,
					1.6,
					randf_range(0.40, 0.62),
					false
				)

		BurstKind.ARMORED_KILL:
			_max_duration = 0.76
			_add_ring(16.0 * scale_mult, 124.0 * scale_mult, 10.5, Color(1.0, 0.42, 0.58, 1.0), 0.28)
			_add_ring(10.0 * scale_mult, 88.0 * scale_mult, 6.5, Color(1.0, 0.86, 0.26, 1.0), 0.22)
			var cols: Array[Color] = [
				Color(0.76, 0.26, 0.88, 1.0),
				Color(0.96, 0.28, 0.46, 1.0),
				Color(1.0, 0.84, 0.22, 1.0),
				Color(0.92, 0.78, 1.0, 1.0),
			]
			for i in range(26):
				var ang := (float(i) / 26.0) * TAU + randf_range(-0.2, 0.2)
				var spd := randf_range(180.0, 500.0) * scale_mult
				var shape := ShapeType.SHARD if i % 2 == 0 else ShapeType.STAR5
				_add_particle(
					Vector2.ZERO,
					Vector2(cos(ang), sin(ang)) * spd,
					randf() * TAU,
					randf_range(-12.0, 12.0),
					randf_range(11.0, 22.0) * scale_mult,
					cols[i % cols.size()],
					shape,
					840.0,
					2.4,
					randf_range(0.40, 0.72),
					false
				)

		BurstKind.GOLDEN_KILL:
			_max_duration = 0.92
			_add_ring(18.0 * scale_mult, 145.0 * scale_mult, 11.0, Color(1.0, 0.88, 0.16, 1.0), 0.34)
			_add_ring(12.0 * scale_mult, 102.0 * scale_mult, 7.0, Color(1.0, 0.98, 0.82, 1.0), 0.25)
			var cols: Array[Color] = [
				Color(1.0, 0.86, 0.10, 1.0),
				Color(1.0, 0.96, 0.48, 1.0),
				Color(1.0, 0.68, 0.08, 1.0),
				Color(1.0, 1.0, 0.92, 1.0),
				Color(1.0, 0.42, 0.18, 1.0),
			]
			for i in range(34):
				var ang := (float(i) / 34.0) * TAU + randf_range(-0.18, 0.18)
				var spd := randf_range(160.0, 520.0) * scale_mult
				var shape := ShapeType.CONFETTI
				if i % 3 == 0:
					shape = ShapeType.STAR5
				elif i % 3 == 1:
					shape = ShapeType.DIAMOND
				_add_particle(
					Vector2.ZERO,
					Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -75.0),
					randf() * TAU,
					randf_range(-13.0, 13.0),
					randf_range(10.0, 21.0) * scale_mult,
					cols[i % cols.size()],
					shape,
					420.0 if shape == ShapeType.CONFETTI else 580.0,
					2.6 if shape == ShapeType.CONFETTI else 3.2,
					randf_range(0.48, 0.88),
					true
				)

		BurstKind.EGG_POP:
			_max_duration = 0.68
			_add_ring(14.0 * scale_mult, 98.0 * scale_mult, 8.5, Color(0.62, 1.0, 0.28, 1.0), 0.24)
			_add_ring(8.0 * scale_mult, 66.0 * scale_mult, 5.5, Color(1.0, 0.94, 0.32, 1.0), 0.18)
			var cols: Array[Color] = [
				Color(0.58, 0.98, 0.24, 1.0),
				Color(0.86, 1.0, 0.32, 1.0),
				Color(0.28, 0.88, 0.44, 1.0),
				Color(1.0, 0.98, 0.78, 1.0),
			]
			for i in range(22):
				var ang := (float(i) / 22.0) * TAU + randf_range(-0.22, 0.22)
				var spd := randf_range(140.0, 400.0) * scale_mult
				var shape := ShapeType.DOT if i % 2 == 0 else ShapeType.STAR4
				_add_particle(
					Vector2.ZERO,
					Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -45.0),
					randf() * TAU,
					randf_range(-10.0, 10.0),
					randf_range(9.0, 19.0) * scale_mult,
					cols[i % cols.size()],
					shape,
					740.0,
					2.8,
					randf_range(0.32, 0.60),
					false
				)

		BurstKind.EGG_HATCH:
			_max_duration = 0.74
			_add_ring(16.0 * scale_mult, 118.0 * scale_mult, 9.5, Color(1.0, 0.44, 0.18, 1.0), 0.28)
			var cols: Array[Color] = [
				Color(1.0, 0.42, 0.18, 1.0),
				Color(1.0, 0.84, 0.20, 1.0),
				Color(0.68, 0.96, 0.28, 1.0),
				Color(0.95, 0.96, 0.88, 1.0),
			]
			for i in range(20):
				var ang := (float(i) / 20.0) * TAU + randf_range(-0.2, 0.2)
				var spd := randf_range(160.0, 440.0) * scale_mult
				var shape := ShapeType.SHARD if i % 2 == 0 else ShapeType.DOT
				_add_particle(
					Vector2.ZERO,
					Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -60.0),
					randf() * TAU,
					randf_range(-14.0, 14.0),
					randf_range(9.0, 18.0) * scale_mult,
					cols[i % cols.size()],
					shape,
					880.0,
					2.2,
					randf_range(0.36, 0.66),
					false
				)

	queue_redraw()


func _add_ring(start_r: float, end_r: float, width: float, col: Color, duration: float) -> void:
	_rings.append({
		"start_r": start_r,
		"end_r": end_r,
		"width": width,
		"color": col,
		"life": 0.0,
		"max_life": duration,
	})


func _add_particle(
	p_pos: Vector2,
	p_vel: Vector2,
	p_rot: float,
	p_rot_vel: float,
	p_size: float,
	p_col: Color,
	p_shape: int,
	p_grav: float,
	p_drag: float,
	p_max_life: float,
	p_twinkle: bool
) -> void:
	_particles.append({
		"pos": p_pos,
		"vel": p_vel,
		"rot": p_rot,
		"rot_vel": p_rot_vel,
		"size": p_size,
		"color": p_col,
		"shape": p_shape,
		"gravity": p_grav,
		"drag": p_drag,
		"life": 0.0,
		"max_life": p_max_life,
		"twinkle": p_twinkle,
		"phase": randf() * TAU,
	})


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _max_duration:
		queue_free()
		return

	for r in _rings:
		var life: float = float(r["life"]) + delta
		r["life"] = life

	for p in _particles:
		var life: float = float(p["life"]) + delta
		p["life"] = life
		var max_l: float = float(p["max_life"])
		if life >= max_l:
			continue
		var vel: Vector2 = p["vel"]
		var drag: float = float(p["drag"])
		var grav: float = float(p["gravity"])
		vel *= maxf(0.0, 1.0 - drag * delta)
		vel.y += grav * delta
		p["vel"] = vel
		var pos: Vector2 = p["pos"]
		pos += vel * delta
		p["pos"] = pos
		var shape: int = int(p["shape"])
		if shape == ShapeType.STREAK and vel.length_squared() > 10.0:
			p["rot"] = vel.angle()
		else:
			p["rot"] = float(p["rot"]) + float(p["rot_vel"]) * delta

	queue_redraw()


func _draw() -> void:
	# 1. Draw comic shockwave rings
	for r in _rings:
		var life: float = float(r["life"])
		var max_l: float = float(r["max_life"])
		if life >= max_l or max_l <= 0.0:
			continue
		var t := clampf(life / max_l, 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - t, 3.0)
		var rad := lerpf(float(r["start_r"]), float(r["end_r"]), ease_t)
		var w := lerpf(float(r["width"]), 1.5, t)
		var alpha := 1.0 - t
		var col: Color = r["color"]
		var ink := Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, alpha * 0.92)
		var fill := Color(col.r, col.g, col.b, alpha)
		draw_arc(Vector2.ZERO, rad, 0.0, TAU, 32, ink, w + 4.5, true)
		draw_arc(Vector2.ZERO, rad, 0.0, TAU, 32, fill, w, true)

	# 2. Draw comic particles with bold black outlines
	for p in _particles:
		var life: float = float(p["life"])
		var max_l: float = float(p["max_life"])
		if life >= max_l or max_l <= 0.0:
			continue
		var t := clampf(life / max_l, 0.0, 1.0)
		var alpha := 1.0 if t < 0.62 else clampf(1.0 - (t - 0.62) / 0.38, 0.0, 1.0)
		var pop_scale := 1.0
		if t < 0.14:
			pop_scale = lerpf(0.4, 1.18, t / 0.14)
		elif t > 0.7:
			pop_scale = lerpf(1.0, 0.35, (t - 0.7) / 0.3)

		var pos: Vector2 = p["pos"]
		var rot: float = float(p["rot"])
		var sz: float = float(p["size"]) * pop_scale
		var col: Color = p["color"]
		if bool(p["twinkle"]):
			var tw_wave := 0.5 + 0.5 * sin(_elapsed * 28.0 + float(p["phase"]))
			col = col.lerp(Color.WHITE, tw_wave * 0.45)
		var fill := Color(col.r, col.g, col.b, alpha)
		var ink := Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, alpha * 0.95)
		var shape: int = int(p["shape"])

		match shape:
			ShapeType.STAR4:
				_draw_star(pos, rot, sz, sz * 0.36, 4, fill, ink)
			ShapeType.STAR5:
				_draw_star(pos, rot, sz, sz * 0.44, 5, fill, ink)
			ShapeType.SHARD:
				_draw_shard(pos, rot, sz, fill, ink)
			ShapeType.STREAK:
				_draw_streak(pos, rot, sz, fill, ink)
			ShapeType.CONFETTI:
				_draw_confetti(pos, rot, sz, float(p["phase"]), fill, ink)
			ShapeType.DIAMOND:
				_draw_diamond(pos, rot, sz, fill, ink)
			ShapeType.DOT:
				draw_circle(pos, sz * 0.48 + 2.4, ink)
				draw_circle(pos, sz * 0.48, fill)


func _draw_star(center: Vector2, rot: float, outer_r: float, inner_r: float, points: int, fill: Color, ink: Color) -> void:
	var outer_pts := PackedVector2Array()
	var inner_pts := PackedVector2Array()
	var total := points * 2
	for i in range(total):
		var ang := rot + (float(i) / float(total)) * TAU
		var r := outer_r if i % 2 == 0 else inner_r
		var dir := Vector2(cos(ang), sin(ang))
		outer_pts.append(center + dir * (r + 2.6))
		inner_pts.append(center + dir * r)
	draw_colored_polygon(outer_pts, ink)
	draw_colored_polygon(inner_pts, fill)


func _draw_shard(center: Vector2, rot: float, sz: float, fill: Color, ink: Color) -> void:
	var raw: Array[Vector2] = [
		Vector2(sz * 0.95, 0.0),
		Vector2(sz * 0.15, sz * 0.58),
		Vector2(-sz * 0.85, sz * 0.25),
		Vector2(-sz * 0.55, -sz * 0.55),
		Vector2(sz * 0.25, -sz * 0.48),
	]
	var outer_pts := PackedVector2Array()
	var inner_pts := PackedVector2Array()
	for v in raw:
		var rv := v.rotated(rot)
		outer_pts.append(center + rv * 1.24)
		inner_pts.append(center + rv)
	draw_colored_polygon(outer_pts, ink)
	draw_colored_polygon(inner_pts, fill)


func _draw_streak(center: Vector2, rot: float, sz: float, fill: Color, ink: Color) -> void:
	var dir := Vector2(cos(rot), sin(rot))
	var p1 := center - dir * (sz * 1.25)
	var p2 := center + dir * (sz * 1.25)
	draw_line(p1, p2, ink, maxf(5.5, sz * 0.34 + 3.5), true)
	draw_line(p1, p2, fill, maxf(2.6, sz * 0.22), true)


func _draw_confetti(center: Vector2, rot: float, sz: float, phase: float, fill: Color, ink: Color) -> void:
	var flutter := 0.35 + 0.65 * absf(cos(_elapsed * 14.0 + phase))
	var hw := sz * 0.62
	var hh := sz * 0.34 * flutter
	var raw: Array[Vector2] = [
		Vector2(-hw, -hh),
		Vector2(hw, -hh),
		Vector2(hw, hh),
		Vector2(-hw, hh),
	]
	var outer_pts := PackedVector2Array()
	var inner_pts := PackedVector2Array()
	for v in raw:
		var rv := v.rotated(rot)
		outer_pts.append(center + rv + rv.normalized() * 2.4)
		inner_pts.append(center + rv)
	draw_colored_polygon(outer_pts, ink)
	draw_colored_polygon(inner_pts, fill)


func _draw_diamond(center: Vector2, rot: float, sz: float, fill: Color, ink: Color) -> void:
	var raw: Array[Vector2] = [
		Vector2(0.0, -sz * 0.95),
		Vector2(sz * 0.62, 0.0),
		Vector2(0.0, sz * 0.95),
		Vector2(-sz * 0.62, 0.0),
	]
	var outer_pts := PackedVector2Array()
	var inner_pts := PackedVector2Array()
	for v in raw:
		var rv := v.rotated(rot)
		outer_pts.append(center + rv * 1.25)
		inner_pts.append(center + rv)
	draw_colored_polygon(outer_pts, ink)
	draw_colored_polygon(inner_pts, fill)
