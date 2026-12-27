Please replace the depth estimation of the AR camera mode with this tested version. Apply the code exactly as given: don't rewrite, simplify or re-tune it. Only `scripts/camera_feed_controller.gd` changes; keep everything else, especially the motion estimation.

What was wrong, measured with rendered rooms of known geometry:
- Near and far were swapped. With parallax, near objects move more than far ones, not less.
- Turning the camera moves the entire image and reveals no depth, but was used as if it was parallax. Now the motion common to all blocks is removed first, and the depth map is only updated if the rest is clearly above the noise.
- The depth map stuck to the screen while the camera panned. Now it moves along with the room.
- It was slow. Now depth is only measured every third frame, and edges are only searched when requested.

## 1. Edits

**A.** Find:
```gdscript
const DEPTH_BLOCK_SIZE := 6
```
Replace with:
```gdscript
const DEPTH_BLOCK_SIZE := 8 # The blocks cover the entire image: 8 x 6 blocks on 64 x 48 pixels
```

**B.** Find:
```gdscript
const DEPTH_MIN_BASELINE_PX := 4.0
```
Replace with:
```gdscript
const DEPTH_MIN_BASELINE_PX := 6.0
```

**C.** Find:
```gdscript
const DEPTH_IDEAL_BASELINE_PX := 7.0
```
Replace with:
```gdscript
const DEPTH_IDEAL_BASELINE_PX := 10.0
```

**D.** Find:
```gdscript
const DEPTH_SEARCH_EXTRA_PX := 6
```
Replace with:
```gdscript
const DEPTH_SEARCH_NEAR_PX := 7
const DEPTH_SEARCH_FAR_PX := 4
```

**E.** Find:
```gdscript
const DEPTH_MIN_BLOCK_GRADIENT := 2.2
const DEPTH_MAX_BLOCK_SAD := 36.0
```
Replace with:
```gdscript
const DEPTH_MIN_BLOCK_TEXTURE := 250.0 # Sum of squared horizontal brightness steps within a block
const DEPTH_MAX_BLOCK_ERROR := 14 # Mean brightness difference above which a block has no match
const DEPTH_ESTIMATE_EVERY_FRAMES := 3 # Limits the computing time on phones
const DEPTH_MIN_NEW_MOTION_PX := 1.0
const DEPTH_MIN_CELLS := 10
const DEPTH_MIN_PARALLAX_PX := 0.95 # Less than this can't be distinguished from a camera that only turns
const DEPTH_KEEP_PARALLAX_PX := 0.8
const DEPTH_MIN_PARALLAX_TO_NOISE := 4.0
const DEPTH_CONFIDENCE_DECAY := 0.93
const DEPTH_CONFIDENCE_FADE := 0.8
const DEPTH_UNIQUENESS := 1.2
const DEPTH_FIT_ITERATIONS := 5
const DEPTH_FIT_OUTLIER_PX := 0.35
const DEPTH_FIT_PRIOR: Array[float] = [0.001, 0.001, 0.001, 0.05, 0.05, 0.05]
const DEPTH_EDGE_MIN_GRADIENT := 4.0 # Also a depth edge has to be visible, to know its exact position
```

**F.** Find:
```gdscript
var _depth_baseline_span_px: float = 0.0
```
Replace with:
```gdscript
var _depth_baseline_span_px: float = 0.0
var _depth_image_size: Vector2 = Vector2(384, 216)
var _depth_map_shift: Vector2 = Vector2.ZERO # Image shift for which the cells of the depth map apply
var _depth_measured_shift: Vector2 = Vector2.INF
var _depth_frames_since_estimate: int = 0
var _depth_parallax_px: float = 0.0 # Average over the last measurements
var _depth_has_parallax: bool = false
var _depth_last_spread_px: float = 0.0
var _depth_last_noise_px: float = 0.0
var _depth_luma: PackedByteArray = PackedByteArray()
var _vertical_edges_dirty: bool = false
```

**G.** Find:
```gdscript
			var has_depth_edge := depth_jump >= DEPTH_DISCONTINUITY_THRESHOLD
```
Replace with:
```gdscript
			var has_depth_edge := depth_jump >= DEPTH_DISCONTINUITY_THRESHOLD and best_edge_score >= DEPTH_EDGE_MIN_GRADIENT
```

**H.** Find:
```gdscript
	_depth_track_pitch = 0.0
```
Replace with:
```gdscript
	_depth_track_pitch = 0.0
	_depth_map_shift = Vector2.ZERO
	_depth_measured_shift = Vector2.INF
	_depth_frames_since_estimate = 0
	_depth_parallax_px = 0.0
	_depth_has_parallax = false
	_depth_luma = PackedByteArray()
	_vertical_edges_dirty = false
```

**I.** Find:
```gdscript
func get_vertical_edge_landing_spots() -> Array[Dictionary]:
	var now_sec := Time.get_ticks_msec() * 0.001
```
Replace with:
```gdscript
func get_vertical_edge_landing_spots() -> Array[Dictionary]:
	var now_sec := Time.get_ticks_msec() * 0.001
	if _vertical_edges_dirty:
		# Only search for edges when somebody needs them, this is too expensive for every frame
		_vertical_edges_dirty = false
		_detect_vertical_edge_spots(_depth_luma, now_sec)
```

**J.** Find:
```gdscript
	small.convert(Image.FORMAT_L8)
	small.shrink_x2()
	small.shrink_x2()
	small.resize(FLOW_W, FLOW_H, Image.INTERPOLATE_BILINEAR)
	var cur_luma: PackedByteArray = small.get_data()
	if cur_luma.size() != FLOW_W * FLOW_H:
		return
```
Replace with:
```gdscript
	small.convert(Image.FORMAT_L8)
	small.shrink_x2()
	small.shrink_x2()
	small.resize(FLOW_W, FLOW_H, Image.INTERPOLATE_BILINEAR)
	var cur_luma: PackedByteArray = small.get_data()
	if cur_luma.size() != FLOW_W * FLOW_H:
		return
	_depth_image_size = Vector2(img.get_size())
```

**K.** Find:
```gdscript
	var cur_shift_y := -(cam_pitch_rad / maxf(0.001, fov_y_rad)) * float(FLOW_H)
```
Replace with:
```gdscript
	var cur_shift_y := -(cam_pitch_rad / maxf(0.001, fov_y_rad)) * float(FLOW_H)
	var cur_shift := Vector2(cur_shift_x, cur_shift_y)
```

**L.** Find:
```gdscript

	# 1. Compare against a saved keyframe if the camera has moved enough horizontally
	var best_kf: Dictionary = _find_best_depth_keyframe(cur_shift_x, cur_shift_y)
	if not best_kf.is_empty():
		var kf_luma: PackedByteArray = best_kf["luma"]
		var expected_dx := cur_shift_x - float(best_kf["shift_x"])
		var expected_dy := cur_shift_y - float(best_kf["shift_y"])
		if _estimate_parallax_depth(kf_luma, cur_luma, expected_dx, expected_dy):
			_has_depth_map = true
			_last_depth_sec = now_sec
			depth_map_updated.emit(_depth_map, DEPTH_GRID_COLS, DEPTH_GRID_ROWS)

	# 2. Save a new keyframe when horizontal movement from the latest keyframe is sufficient
```
Replace with:
```gdscript
		_depth_map_shift = cur_shift

	# 1. Keep the depth map attached to the room while the camera pans
	_scroll_depth_map(cur_shift)

	# 2. Compare against a saved keyframe if the camera has moved enough horizontally
	_depth_frames_since_estimate += 1
	if (
		_depth_frames_since_estimate >= DEPTH_ESTIMATE_EVERY_FRAMES
		and not (cur_shift.distance_to(_depth_measured_shift) < DEPTH_MIN_NEW_MOTION_PX)
	):
		var best_kf: Dictionary = _find_best_depth_keyframe(cur_shift_x, cur_shift_y)
		if not best_kf.is_empty():
			_depth_frames_since_estimate = 0
			_depth_measured_shift = cur_shift
			var kf_luma: PackedByteArray = best_kf["luma"]
			var expected_dx := cur_shift_x - float(best_kf["shift_x"])
			var expected_dy := cur_shift_y - float(best_kf["shift_y"])
			if _estimate_parallax_depth(kf_luma, cur_luma, expected_dx, expected_dy):
				_last_depth_sec = now_sec
				depth_map_updated.emit(_depth_map, DEPTH_GRID_COLS, DEPTH_GRID_ROWS)

	var known_cells := 0
	for conf in _depth_confidence:
		if conf > 0.15:
			known_cells += 1
	_has_depth_map = known_cells >= DEPTH_MIN_CELLS

	# 3. Save a new keyframe when horizontal movement from the latest keyframe is sufficient
```

**M.** Find:
```gdscript
	# 3. Detect vertical edges (intensity gradients + horizontal depth discontinuities)
	_detect_vertical_edge_spots(cur_luma, now_sec)
```
Replace with:
```gdscript
	# 4. Vertical edges are detected on demand, see get_vertical_edge_landing_spots()
	_depth_luma = cur_luma
	_vertical_edges_dirty = true
```

## 2. Functions

Delete `_depth_block_horiz_grad` and `_depth_block_sad`. Replace these functions including their comments, or add them if they don't exist yet:
```gdscript
## Moves the depth map by whole cells, so that each value stays at the same place in the room.
func _scroll_depth_map(cur_shift: Vector2) -> void:
	var cell := Vector2(float(FLOW_W) / DEPTH_GRID_COLS, float(FLOW_H) / DEPTH_GRID_ROWS)
	var steps := Vector2i(((cur_shift - _depth_map_shift) / cell).round())
	if steps == Vector2i.ZERO:
		return
	_depth_map_shift += Vector2(steps) * cell
	var old_map := _depth_map.duplicate()
	var old_conf := _depth_confidence.duplicate()
	for gy in range(DEPTH_GRID_ROWS):
		for gx in range(DEPTH_GRID_COLS):
			var idx := gy * DEPTH_GRID_COLS + gx
			var from_x := gx - steps.x
			var from_y := gy - steps.y
			if from_x < 0 or from_x >= DEPTH_GRID_COLS or from_y < 0 or from_y >= DEPTH_GRID_ROWS:
				_depth_map[idx] = 0.5
				_depth_confidence[idx] = 0.0
			else:
				_depth_map[idx] = old_map[from_y * DEPTH_GRID_COLS + from_x]
				_depth_confidence[idx] = old_conf[from_y * DEPTH_GRID_COLS + from_x]


## Measures how far each block moved since the keyframe and derives its relative depth.
##
## Turning the camera moves the entire image, independent of the distance. Only a change of the camera
## position reveals depth: near objects then move more than far ones (parallax). Therefore, the motion
## that all blocks have in common is removed first. The rest is the parallax. If it isn't clearly above
## the measurement noise (camera only turned, or everything is equally far away), nothing is updated.
##
## The direction can't be determined from two images alone: this assumes that the camera moves to the
## side it turns to, as it's the case for a phone held in front of the body.
func _estimate_parallax_depth(
	kf_luma: PackedByteArray,
	cur_luma: PackedByteArray,
	expected_dx: float,
	expected_dy: float
) -> bool:
	# Focal length in pixels of the reduced image. The field of view applies to the long image side.
	var focal := 0.5 * maxf(_depth_image_size.x, _depth_image_size.y) / tan(0.5 * maxf(0.1, fov_x_rad))
	var fx := focal * float(FLOW_W) / _depth_image_size.x
	var fy := focal * float(FLOW_H) / _depth_image_size.y

	# Compensate for the auto exposure of the camera, using the part visible in both images
	var base_dx := roundi(expected_dx)
	var base_dy := roundi(expected_dy)
	var sum_diff := 0
	var count := 0
	for y in range(maxi(0, base_dy), mini(FLOW_H, FLOW_H + base_dy), 2):
		for x in range(maxi(0, base_dx), mini(FLOW_W, FLOW_W + base_dx), 2):
			sum_diff += cur_luma[y * FLOW_W + x] - kf_luma[(y - base_dy) * FLOW_W + x - base_dx]
			count += 1
	var bias := roundi(float(sum_diff) / float(maxi(1, count)))

	var cells: Array[int] = []
	var pos: Array[Vector2] = [] # Normalized image position, halfway between both frames
	var flow: Array[Vector2] = [] # Displacement in normalized coordinates
	var weights: Array[Vector2] = [] # An edge only reveals the motion across it
	for gy in range(DEPTH_GRID_ROWS):
		for gx in range(DEPTH_GRID_COLS):
			var bx := gx * DEPTH_BLOCK_SIZE
			var by := gy * DEPTH_BLOCK_SIZE
			var m := _match_depth_block(kf_luma, cur_luma, bx, by, base_dx, base_dy, bias)
			if m.z <= 0.0:
				continue
			var center := Vector2(bx, by) + Vector2.ONE * (DEPTH_BLOCK_SIZE * 0.5) - Vector2(m.x, m.y) * 0.5
			cells.append(gy * DEPTH_GRID_COLS + gx)
			pos.append(Vector2((center.x - FLOW_W * 0.5) / fx, (center.y - FLOW_H * 0.5) / fy))
			flow.append(Vector2(m.x / fx, m.y / fy))
			weights.append(Vector2(m.z, m.w))
	if cells.size() < DEPTH_MIN_CELLS:
		return false

	# Common motion: turn (yaw, pitch, roll), sideways / vertical movement, and zoom
	var model := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var residual: Array[Vector2] = []
	residual.resize(cells.size())
	for iteration in range(DEPTH_FIT_ITERATIONS):
		var normal := PackedFloat64Array()
		normal.resize(42) # 6 rows with 6 columns + right side
		for i in range(6):
			normal[i * 7 + i] = DEPTH_FIT_PRIOR[i]
		for i in range(cells.size()):
			var p := pos[i]
			var w := weights[i]
			if iteration > 0:
				# Blocks at other distances don't follow the common motion: reduce their influence
				w.x /= 1.0 + pow(residual[i].x * fx / DEPTH_FIT_OUTLIER_PX, 2.0)
				w.y /= 1.0 + pow(residual[i].y * fy / DEPTH_FIT_OUTLIER_PX, 2.0)
			# Zoom is only fitted vertically. Horizontally, it looks like a wall seen at an angle.
			_add_equation(normal, [1.0 + p.x * p.x, p.x * p.y, p.y, 1.0, 0.0, 0.0], flow[i].x - model[5] * p.x, w.x)
			_add_equation(normal, [p.x * p.y, 1.0 + p.y * p.y, -p.x, 0.0, 1.0, p.y], flow[i].y, w.y)
		model = _solve_normal_equations(normal)
		for i in range(cells.size()):
			var p := pos[i]
			residual[i] = flow[i] - Vector2(
				model[0] * (1.0 + p.x * p.x) + model[1] * p.x * p.y + model[2] * p.y + model[3] + model[5] * p.x,
				model[0] * p.x * p.y + model[1] * (1.0 + p.y * p.y) - model[2] * p.x + model[4] + model[5] * p.y
			)

	# Parallax in pixels, positive = moved more than the average = closer
	var direction := signf(expected_dx)
	var parallax: Array[float] = []
	var noise: Array[float] = []
	for i in range(cells.size()):
		parallax.append(residual[i].x * fx * direction)
		noise.append(absf(residual[i].y * fy))
	var sorted: Array[float] = parallax.duplicate()
	sorted.sort()
	noise.sort()
	var far_px := sorted[int(sorted.size() * 0.1)]
	var near_px := sorted[int(sorted.size() * 0.9)]
	var spread := near_px - far_px
	_depth_last_spread_px = spread
	_depth_last_noise_px = noise[noise.size() / 2]
	# Single measurements can be wrong: average the parallax, and let the depth fade without it
	var clear := spread >= DEPTH_MIN_PARALLAX_TO_NOISE * _depth_last_noise_px
	_depth_parallax_px = lerpf(_depth_parallax_px, minf(spread, 2.0) if clear else 0.5, 0.3)
	_depth_has_parallax = _depth_parallax_px >= (DEPTH_KEEP_PARALLAX_PX if _depth_has_parallax else DEPTH_MIN_PARALLAX_PX)

	for i in range(_depth_confidence.size()):
		_depth_confidence[i] *= DEPTH_CONFIDENCE_DECAY if _depth_has_parallax else DEPTH_CONFIDENCE_FADE
	if not _depth_has_parallax or not clear or spread < DEPTH_KEEP_PARALLAX_PX:
		return false
	for i in range(cells.size()):
		var idx := cells[i]
		var depth_val := clampf((near_px - parallax[i]) / spread, 0.0, 1.0)
		if _depth_confidence[idx] <= 0.05:
			_depth_map[idx] = depth_val
		else:
			_depth_map[idx] = lerpf(_depth_map[idx], depth_val, DEPTH_SMOOTH_ALPHA)
		_depth_confidence[idx] = minf(1.0, _depth_confidence[idx] + 0.35)
	return true


## Displacement of a block since the keyframe with sub-pixel accuracy (x, y), and how reliable it is
## horizontally (z) and vertically (w). z is 0 if the block can't be matched.
static func _match_depth_block(
	kf: PackedByteArray,
	cur: PackedByteArray,
	bx: int,
	by: int,
	base_dx: int,
	base_dy: int,
	bias: int
) -> Vector4:
	# Near objects move further than the average, far ones less
	var dir := signi(base_dx)
	var from_dx := base_dx - (DEPTH_SEARCH_FAR_PX if dir >= 0 else DEPTH_SEARCH_NEAR_PX)
	var to_dx := base_dx + (DEPTH_SEARCH_NEAR_PX if dir >= 0 else DEPTH_SEARCH_FAR_PX)
	# The block has to be inside of the keyframe, including a border of one pixel for the gradients
	var min_dx := maxi(from_dx, bx + DEPTH_BLOCK_SIZE + 1 - FLOW_W)
	var max_dx := mini(to_dx, bx - 1)
	var min_dy := maxi(base_dy - DEPTH_SEARCH_VERT_PX, by + DEPTH_BLOCK_SIZE + 1 - FLOW_H)
	var max_dy := mini(base_dy + DEPTH_SEARCH_VERT_PX, by - 1)
	if base_dx - 2 < min_dx or base_dx + 2 > max_dx or min_dy > max_dy:
		return Vector4.ZERO

	var best_dx := 0
	var best_dy := 0
	var best_sad := 1 << 30
	var sad_per_dx := PackedInt32Array()
	for dx in range(min_dx, max_dx + 1):
		var best_of_dx := 1 << 30
		for dy in range(min_dy, max_dy + 1):
			var sad := 0
			for y in range(DEPTH_BLOCK_SIZE):
				var row := (by + y) * FLOW_W + bx
				var row_kf := row - dy * FLOW_W - dx
				for x in range(y & 1, DEPTH_BLOCK_SIZE, 2):
					sad += absi(cur[row + x] - kf[row_kf + x] - bias)
				if sad >= best_of_dx:
					break
			best_of_dx = mini(best_of_dx, sad)
			if sad < best_sad:
				best_sad = sad
				best_dx = dx
				best_dy = dy
		sad_per_dx.append(best_of_dx)
	# A minimum at the border of the search range isn't a real minimum
	if best_dx == min_dx or best_dx == max_dx:
		return Vector4.ZERO
	var samples := DEPTH_BLOCK_SIZE * DEPTH_BLOCK_SIZE / 2
	if best_sad > DEPTH_MAX_BLOCK_ERROR * samples:
		return Vector4.ZERO
	# Ambiguous if a different displacement matches almost as well
	for i in range(sad_per_dx.size()):
		if absi(min_dx + i - best_dx) >= 3 and sad_per_dx[i] < best_sad * DEPTH_UNIQUENESS + samples:
			return Vector4.ZERO

	# Sub-pixel refinement with Lucas-Kanade steps within the block
	var shift := Vector2(best_dx, best_dy)
	var xx := 0.0
	var yy := 0.0
	for iteration in range(2):
		var kx := floori(-shift.x)
		var ky := floori(-shift.y)
		var ax := -shift.x - kx
		var ay := -shift.y - ky
		if (
			bx + kx < 1 or bx + kx + DEPTH_BLOCK_SIZE + 1 > FLOW_W - 1
			or by + ky < 0 or by + ky + DEPTH_BLOCK_SIZE > FLOW_H - 1
		):
			break
		var w00 := (1.0 - ax) * (1.0 - ay)
		var w10 := ax * (1.0 - ay)
		var w01 := (1.0 - ax) * ay
		var w11 := ax * ay
		xx = 0.0
		yy = 0.0
		var xy := 0.0
		var xe := 0.0
		var ye := 0.0
		for y in range(DEPTH_BLOCK_SIZE):
			var py := by + y
			if py < 1 or py > FLOW_H - 2:
				continue
			for x in range(DEPTH_BLOCK_SIZE):
				var px := bx + x
				if px < 1 or px > FLOW_W - 2:
					continue
				var i := py * FLOW_W + px
				var j := i + ky * FLOW_W + kx
				var e := (
					float(cur[i] - bias) - w00 * kf[j] - w10 * kf[j + 1]
					- w01 * kf[j + FLOW_W] - w11 * kf[j + FLOW_W + 1]
				)
				var grad_x := 0.5 * float(cur[i + 1] - cur[i - 1])
				var grad_y := 0.5 * float(cur[i + FLOW_W] - cur[i - FLOW_W])
				xx += grad_x * grad_x
				yy += grad_y * grad_y
				xy += grad_x * grad_y
				xe += grad_x * e
				ye += grad_y * e
		if xx < DEPTH_MIN_BLOCK_TEXTURE:
			return Vector4.ZERO # No vertical structure, horizontal motion is unknown
		var reg := 0.1 * DEPTH_MIN_BLOCK_TEXTURE
		var det := (xx + reg) * (yy + reg) - xy * xy
		shift.x -= ((yy + reg) * xe - xy * ye) / det
		shift.y -= ((xx + reg) * ye - xy * xe) / det
	if xx <= 0.0 or absf(shift.x - best_dx) > 1.2 or absf(shift.y - best_dy) > 1.5:
		return Vector4.ZERO
	return Vector4(shift.x, shift.y, 1.0, clampf(yy / (4.0 * DEPTH_MIN_BLOCK_TEXTURE), 0.05, 1.0))


## Adds one weighted equation (coefficients * parameters = value) to the least-squares system.
static func _add_equation(normal: PackedFloat64Array, coeff: Array[float], value: float, weight: float) -> void:
	for r in range(6):
		var c := coeff[r] * weight
		if c == 0.0:
			continue
		for k in range(6):
			normal[r * 7 + k] += c * coeff[k]
		normal[r * 7 + 6] += c * value


## Gaussian elimination. The matrix is always positive definite because of the prior.
static func _solve_normal_equations(m: PackedFloat64Array) -> PackedFloat64Array:
	for col in range(6):
		for r in range(col + 1, 6):
			var f := m[r * 7 + col] / m[col * 7 + col]
			for k in range(col, 7):
				m[r * 7 + k] -= f * m[col * 7 + k]
	var result := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	for r in range(5, -1, -1):
		var v := m[r * 7 + 6]
		for k in range(r + 1, 6):
			v -= m[r * 7 + k] * result[k]
		result[r] = v / m[r * 7 + r]
	return result
```

## When done

This is the end of the prompt; if the last function is incomplete, stop and tell me. Check that the project loads without script errors, and confirm that all edits were applied exactly. Treat this version as the current state and don't regenerate it in later updates.
