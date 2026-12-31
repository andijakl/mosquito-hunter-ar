Please improve the depth estimation of the AR camera mode with this tested version. Apply the code exactly as given: don't rewrite, simplify or re-tune it. Only `scripts/camera_feed_controller.gd` and `scripts/ar_scan_overlay.gd` change; keep everything else, especially the motion estimation.

What was wrong, measured with real phone videos in portrait format and a 3D reconstruction of the scene:
- The image was squeezed to 64 x 48 pixels, so in portrait format each block was 2.4 times as high as wide. Now the blocks are square, with as many rows as needed.
- Depth that increases towards the top of the image (floor, lawn, table) was mistaken for a rolled phone and removed. The remaining values were partly random. Near and far are now in the right order in 91 % instead of 74 % of all comparisons.
- Turning the phone on the spot showed false depth in 29 % of the frames. Now this is practically gone.
- The work is spread over several frames to avoid stutter.

## 1. Edits in `scripts/camera_feed_controller.gd`

**1.** Find:
```gdscript
const DEPTH_GRID_ROWS := 6
const DEPTH_BLOCK_SIZE := 8 # The blocks cover the entire image: 8 x 6 blocks on 64 x 48 pixels
```
Replace with:
```gdscript
const DEPTH_MIN_ROWS := 6
const DEPTH_MAX_ROWS := 14
const DEPTH_BLOCK_SIZE := 8 # The blocks cover the entire image and are square: 8 x 14 on 64 x 112 pixels for 9:16
```

**2.** Find:
```gdscript
const DEPTH_SEARCH_VERT_PX := 2
```
Replace with:
```gdscript
const DEPTH_SEARCH_VERT_PX := 3
```

**3.** Find:
```gdscript
const DEPTH_ESTIMATE_EVERY_FRAMES := 3 # Limits the computing time on phones
```
Replace with:
```gdscript
const DEPTH_ESTIMATE_EVERY_FRAMES := 3 # Limits the computing time on phones
const DEPTH_BLOCKS_PER_FRAME := 38 # A measurement is spread over several frames to avoid stutter
```

**4.** Find:
```gdscript
const DEPTH_DISCONTINUITY_THRESHOLD := 0.22
const DEPTH_SMOOTH_ALPHA := 0.35
```
Replace with:
```gdscript
const DEPTH_DISCONTINUITY_THRESHOLD := 0.35
const DEPTH_SMOOTH_ALPHA := 0.35
const DEPTH_MAX_NEIGHBOUR_STEP := 0.2
```

**5.** Find:
```gdscript

var _depth_keyframes: Array[Dictionary] = []
```
Replace with:
```gdscript

var _depth_rows: int = DEPTH_MIN_ROWS
var _depth_h: int = DEPTH_MIN_ROWS * DEPTH_BLOCK_SIZE # Image height for the depth estimation
var _depth_keyframes: Array[Dictionary] = []
```

**6.** Find:
```gdscript
var _depth_luma: PackedByteArray = PackedByteArray()
```
Replace with:
```gdscript
var _depth_luma: PackedByteArray = PackedByteArray()
var _depth_job: Dictionary = {} # Measurement in progress
var _depth_job_steps: Vector2i = Vector2i.ZERO # Cells the map has moved since the measurement started
```

**7.** Find:
```gdscript
	_depth_keyframes.clear()
```
Replace with:
```gdscript
	_depth_keyframes.clear()
	_depth_job = {}
```

**8.** Find:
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
	# As many rows as needed for square blocks, so that the image isn't squeezed in portrait format
	var rows := clampi(
		roundi(float(img.get_height()) / float(img.get_width()) * DEPTH_GRID_COLS), DEPTH_MIN_ROWS, DEPTH_MAX_ROWS
	)
	if rows != _depth_rows:
		_reset_depth_state()
		_depth_rows = rows
		_depth_h = rows * DEPTH_BLOCK_SIZE
	small.resize(FLOW_W * 2, _depth_h * 2, Image.INTERPOLATE_BILINEAR)
	small.shrink_x2()
	var cur_luma: PackedByteArray = small.get_data()
	if cur_luma.size() != FLOW_W * _depth_h:
		return
```

**9.** Find:
```gdscript
## Additive keyframe parallax depth pass on a FLOW_W x FLOW_H L8 luma frame.
```
Replace with:
```gdscript
## Additive keyframe parallax depth pass on a FLOW_W x _depth_h L8 luma frame.
```

**10.** Find:
```gdscript
func process_depth_frame_from_luma(cur_luma: PackedByteArray, cam_yaw_rad: float, cam_pitch_rad: float) -> void:
	if cur_luma.size() != FLOW_W * FLOW_H:
		return
```
Replace with:
```gdscript
func process_depth_frame_from_luma(cur_luma: PackedByteArray, cam_yaw_rad: float, cam_pitch_rad: float) -> void:
	if cur_luma.size() != FLOW_W * _depth_h:
		return
```

**11.** Find:
```gdscript
	var cur_shift_y := -(cam_pitch_rad / maxf(0.001, fov_y_rad)) * float(FLOW_H)
```
Replace with:
```gdscript
	var cur_shift_y := -(cam_pitch_rad / maxf(0.001, fov_y_rad)) * float(_depth_h)
```

**12.** Find:
```gdscript
	var total_cells := DEPTH_GRID_COLS * DEPTH_GRID_ROWS
```
Replace with:
```gdscript
	var total_cells := DEPTH_GRID_COLS * _depth_rows
```

**13.** Find:
```gdscript
		_depth_frames_since_estimate >= DEPTH_ESTIMATE_EVERY_FRAMES
```
Replace with:
```gdscript
		_depth_job.is_empty()
		and _depth_frames_since_estimate >= DEPTH_ESTIMATE_EVERY_FRAMES
```

**14.** Find:
```gdscript
			var kf_luma: PackedByteArray = best_kf["luma"]
			var expected_dx := cur_shift_x - float(best_kf["shift_x"])
			var expected_dy := cur_shift_y - float(best_kf["shift_y"])
			if _estimate_parallax_depth(kf_luma, cur_luma, expected_dx, expected_dy):
				_last_depth_sec = now_sec
				depth_map_updated.emit(_depth_map, DEPTH_GRID_COLS, DEPTH_GRID_ROWS)
```
Replace with:
```gdscript
			_start_depth_job(
				best_kf["luma"], cur_luma,
				cur_shift_x - float(best_kf["shift_x"]), cur_shift_y - float(best_kf["shift_y"])
			)
	if not _depth_job.is_empty() and _continue_depth_job():
		_last_depth_sec = now_sec
		depth_map_updated.emit(_depth_map, DEPTH_GRID_COLS, _depth_rows)
```

**15.** Find:
```gdscript
	var cell := Vector2(float(FLOW_W) / DEPTH_GRID_COLS, float(FLOW_H) / DEPTH_GRID_ROWS)
```
Replace with:
```gdscript
	var cell := Vector2(float(FLOW_W) / DEPTH_GRID_COLS, float(_depth_h) / _depth_rows)
```

**16.** Find:
```gdscript
	var old_map := _depth_map.duplicate()
	var old_conf := _depth_confidence.duplicate()
	for gy in range(DEPTH_GRID_ROWS):
```
Replace with:
```gdscript
	_depth_job_steps += steps
	var old_map := _depth_map.duplicate()
	var old_conf := _depth_confidence.duplicate()
	for gy in range(_depth_rows):
```

**17.** Find:
```gdscript
			if from_x < 0 or from_x >= DEPTH_GRID_COLS or from_y < 0 or from_y >= DEPTH_GRID_ROWS:
```
Replace with:
```gdscript
			if from_x < 0 or from_x >= DEPTH_GRID_COLS or from_y < 0 or from_y >= _depth_rows:
```

**18.** Find:
```gdscript
## horizontally (z) and vertically (w). z is 0 if the block can't be matched.
static func _match_depth_block(
	kf: PackedByteArray,
```
Replace with:
```gdscript
## horizontally (z) and vertically (w). z is 0 if the block can't be matched.
func _match_depth_block(
	kf: PackedByteArray,
```

**19.** Find:
```gdscript
	var min_dy := maxi(base_dy - DEPTH_SEARCH_VERT_PX, by + DEPTH_BLOCK_SIZE + 1 - FLOW_H)
```
Replace with:
```gdscript
	var min_dy := maxi(base_dy - DEPTH_SEARCH_VERT_PX, by + DEPTH_BLOCK_SIZE + 1 - _depth_h)
```

**20.** Find:
```gdscript
	if base_dx - 2 < min_dx or base_dx + 2 > max_dx or min_dy > max_dy:
```
Replace with:
```gdscript
	if base_dx - 2 < min_dx or base_dx + 2 > max_dx or min_dy > max_dy:
		return Vector4.ZERO

	# Without vertical structure, the horizontal motion can't be seen
	var texture := 0
	for y in range(maxi(1, by), mini(_depth_h - 1, by + DEPTH_BLOCK_SIZE)):
		for i in range(y * FLOW_W + maxi(1, bx), y * FLOW_W + mini(FLOW_W - 1, bx + DEPTH_BLOCK_SIZE)):
			var step := cur[i + 1] - cur[i - 1]
			texture += step * step
	if texture < 4.0 * DEPTH_MIN_BLOCK_TEXTURE:
```

**21.** Find:
```gdscript
	var sad_per_dx := PackedInt32Array()
	for dx in range(min_dx, max_dx + 1):
		var best_of_dx := 1 << 30
```
Replace with:
```gdscript
	var samples := DEPTH_BLOCK_SIZE * DEPTH_BLOCK_SIZE / 2
	var sad_per_dx := PackedInt32Array()
	sad_per_dx.resize(max_dx - min_dx + 1)
	sad_per_dx.fill(1 << 30)
	# Start with the expected displacement: bad matches can then be aborted after a few rows
	for step in range(2 * maxi(max_dx - base_dx, base_dx - min_dx) + 1):
		var dx := base_dx + ((step + 1) / 2 if step & 1 else -step / 2)
		if dx < min_dx or dx > max_dx:
			continue
		var limit := mini(1 << 30, int(best_sad * DEPTH_UNIQUENESS) + samples + 1)
```

**22.** Find:
```gdscript
				if sad >= best_of_dx:
					break
			best_of_dx = mini(best_of_dx, sad)
			if sad < best_sad:
				best_sad = sad
				best_dx = dx
				best_dy = dy
		sad_per_dx.append(best_of_dx)
```
Replace with:
```gdscript
				if sad >= limit:
					break
			if sad < limit:
				limit = sad
				sad_per_dx[dx - min_dx] = sad
				if sad < best_sad:
					best_sad = sad
					best_dx = dx
					best_dy = dy
```

**23.** Find:
```gdscript
		return Vector4.ZERO
	var samples := DEPTH_BLOCK_SIZE * DEPTH_BLOCK_SIZE / 2
	if best_sad > DEPTH_MAX_BLOCK_ERROR * samples:
```
Replace with:
```gdscript
		return Vector4.ZERO
	if best_sad > DEPTH_MAX_BLOCK_ERROR * samples:
```

**24.** Find:
```gdscript
			or by + ky < 0 or by + ky + DEPTH_BLOCK_SIZE > FLOW_H - 1
```
Replace with:
```gdscript
			or by + ky < 0 or by + ky + DEPTH_BLOCK_SIZE > _depth_h - 1
```

**25.** Find:
```gdscript
			if py < 1 or py > FLOW_H - 2:
```
Replace with:
```gdscript
			if py < 1 or py > _depth_h - 2:
```

**26.** Find:
```gdscript
	var cell_h := float(FLOW_H) / float(DEPTH_GRID_ROWS)

	for gy in range(1, DEPTH_GRID_ROWS - 1):
		var y0 := maxi(6, int(floor(float(gy) * cell_h)))
		var y1 := mini(FLOW_H - 7, int(ceil(float(gy + 1) * cell_h)))
```
Replace with:
```gdscript
	var cell_h := float(_depth_h) / float(_depth_rows)

	for gy in range(1, _depth_rows - 1):
		var y0 := maxi(6, int(floor(float(gy) * cell_h)))
		var y1 := mini(_depth_h - 7, int(ceil(float(gy + 1) * cell_h)))
```

**27.** Find:
```gdscript
			if _has_depth_map and _depth_map.size() == DEPTH_GRID_COLS * DEPTH_GRID_ROWS:
```
Replace with:
```gdscript
			if _has_depth_map and _depth_map.size() == DEPTH_GRID_COLS * _depth_rows:
```

**28.** Find:
```gdscript
			var norm_y := (float(y0 + y1) * 0.5) / float(FLOW_H)
```
Replace with:
```gdscript
			var norm_y := (float(y0 + y1) * 0.5) / float(_depth_h)
```

## 2. Functions in `scripts/camera_feed_controller.gd`

Add these functions. If one already exists, replace it completely, including the comment above it.
Delete `_estimate_parallax_depth`.

```gdscript
func get_depth_grid_size() -> Vector2i:
	return Vector2i(DEPTH_GRID_COLS, _depth_rows)


func has_depth_estimate() -> bool:
	return _has_depth_map and _depth_map.size() == DEPTH_GRID_COLS * _depth_rows


## Measures how far each block moved since the keyframe and derives its relative depth.
##
## Turning the camera moves the entire image, independent of the distance. Only a change of the camera
## position reveals depth: near objects then move more than far ones (parallax). Therefore, the motion
## that all blocks have in common is removed first. The rest is the parallax. If it isn't clearly above
## the measurement noise (camera only turned, or everything is equally far away), nothing is updated.
##
## The direction can't be determined from two images alone: this assumes that the camera moves to the
## side it turns to, as it's the case for a phone held in front of the body.
func _start_depth_job(
	kf_luma: PackedByteArray,
	cur_luma: PackedByteArray,
	expected_dx: float,
	expected_dy: float
) -> void:
	# Compensate for the auto exposure of the camera, using the part visible in both images
	var base_dx := roundi(expected_dx)
	var base_dy := roundi(expected_dy)
	var sum_diff := 0
	var count := 0
	for y in range(maxi(0, base_dy), mini(_depth_h, _depth_h + base_dy), 2):
		for x in range(maxi(0, base_dx), mini(FLOW_W, FLOW_W + base_dx), 2):
			sum_diff += cur_luma[y * FLOW_W + x] - kf_luma[(y - base_dy) * FLOW_W + x - base_dx]
			count += 1
	_depth_job_steps = Vector2i.ZERO
	_depth_job = {
		"kf": kf_luma,
		"cur": cur_luma,
		"dx": base_dx,
		"dy": base_dy,
		"direction": signf(expected_dx),
		"bias": roundi(float(sum_diff) / float(maxi(1, count))),
		"next": 0,
		"cells": PackedInt32Array(),
		"matches": PackedVector4Array(),
	}


## Matches the next blocks. Returns true if the measurement is complete and has updated the depth map.
func _continue_depth_job() -> bool:
	var kf_luma: PackedByteArray = _depth_job["kf"]
	var cur_luma: PackedByteArray = _depth_job["cur"]
	var cells: PackedInt32Array = _depth_job["cells"]
	var matches: PackedVector4Array = _depth_job["matches"]
	var first: int = _depth_job["next"]
	var last := mini(first + DEPTH_BLOCKS_PER_FRAME, DEPTH_GRID_COLS * _depth_rows)
	for idx in range(first, last):
		var m := _match_depth_block(
			kf_luma, cur_luma, idx % DEPTH_GRID_COLS * DEPTH_BLOCK_SIZE, idx / DEPTH_GRID_COLS * DEPTH_BLOCK_SIZE,
			_depth_job["dx"], _depth_job["dy"], _depth_job["bias"]
		)
		if m.z > 0.0:
			cells.append(idx)
			matches.append(m)
	_depth_job["cells"] = cells
	_depth_job["matches"] = matches
	_depth_job["next"] = last
	if last < DEPTH_GRID_COLS * _depth_rows:
		return false
	var direction: float = _depth_job["direction"]
	_depth_job = {}
	return _update_depth_from_matches(cells, matches, direction)


func _update_depth_from_matches(cells: PackedInt32Array, matches: PackedVector4Array, direction: float) -> bool:
	if cells.size() < DEPTH_MIN_CELLS:
		return false
	# Focal length in pixels of the reduced image. The field of view applies to the long image side.
	var focal := 0.5 * maxf(_depth_image_size.x, _depth_image_size.y) / tan(0.5 * maxf(0.1, fov_x_rad))
	var fx := focal * float(FLOW_W) / _depth_image_size.x
	var fy := focal * float(_depth_h) / _depth_image_size.y
	var pos: Array[Vector2] = [] # Normalized image position, halfway between both frames
	var flow: Array[Vector2] = [] # Displacement in normalized coordinates
	var weights: Array[Vector2] = [] # An edge only reveals the motion across it
	for i in range(cells.size()):
		var m := matches[i]
		var center := (
			Vector2(cells[i] % DEPTH_GRID_COLS, cells[i] / DEPTH_GRID_COLS) * DEPTH_BLOCK_SIZE
			+ Vector2.ONE * (DEPTH_BLOCK_SIZE * 0.5) - Vector2(m.x, m.y) * 0.5
		)
		pos.append(Vector2((center.x - FLOW_W * 0.5) / fx, (center.y - _depth_h * 0.5) / fy))
		flow.append(Vector2(m.x / fx, m.y / fy))
		weights.append(Vector2(m.z, m.w))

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
			# Pitch, roll and zoom are only fitted vertically. Horizontally, they look like depth: the
			# floor gets closer towards the bottom of the image, just like a rolled image moves there.
			var other := model[1] * p.x * p.y + model[2] * p.y + model[5] * p.x
			_add_equation(normal, [1.0 + p.x * p.x, 0.0, 0.0, 1.0, 0.0, 0.0], flow[i].x - other, w.x)
			_add_equation(normal, [p.x * p.y, 1.0 + p.y * p.y, -p.x, 0.0, 1.0, p.y], flow[i].y, w.y)
		model = _solve_normal_equations(normal)
		for i in range(cells.size()):
			var p := pos[i]
			residual[i] = flow[i] - Vector2(
				model[0] * (1.0 + p.x * p.x) + model[1] * p.x * p.y + model[2] * p.y + model[3] + model[5] * p.x,
				model[0] * p.x * p.y + model[1] * (1.0 + p.y * p.y) - model[2] * p.x + model[4] + model[5] * p.y
			)

	# Parallax in pixels, positive = moved more than the average = closer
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
	var by_cell := {}
	for i in range(cells.size()):
		by_cell[Vector2i(cells[i] % DEPTH_GRID_COLS, cells[i] / DEPTH_GRID_COLS)] = parallax[i]
	for i in range(cells.size()):
		# A single block that differs from all of its neighbours is a wrong match
		var cell := Vector2i(cells[i] % DEPTH_GRID_COLS, cells[i] / DEPTH_GRID_COLS)
		var closest := INF
		var neighbours := 0
		for ny in range(cell.y - 1, cell.y + 2):
			for nx in range(cell.x - 1, cell.x + 2):
				var other := Vector2i(nx, ny)
				if other != cell and by_cell.has(other):
					closest = minf(closest, absf(float(by_cell[other]) - parallax[i]))
					neighbours += 1
		if neighbours < 2 or closest > DEPTH_MAX_NEIGHBOUR_STEP * spread:
			continue
		var gx := cell.x + _depth_job_steps.x
		var gy := cell.y + _depth_job_steps.y
		if gx < 0 or gx >= DEPTH_GRID_COLS or gy < 0 or gy >= _depth_rows:
			continue
		var idx := gy * DEPTH_GRID_COLS + gx
		var depth_val := clampf((near_px - parallax[i]) / spread, 0.0, 1.0)
		if _depth_confidence[idx] <= 0.05:
			_depth_map[idx] = depth_val
		else:
			_depth_map[idx] = lerpf(_depth_map[idx], depth_val, DEPTH_SMOOTH_ALPHA)
		_depth_confidence[idx] = minf(1.0, _depth_confidence[idx] + 0.35)
	return true
```

## 3. Edits in `scripts/ar_scan_overlay.gd`

**1.** Find:
```gdscript
				# Keep overlay clearly transparent so live camera & mosquitos remain easy to see
				col.a = lerpf(0.16, 0.44, conf)
```
Replace with:
```gdscript
				# Only cells with a measurement are colored, the camera and mosquitos stay visible below
				col.a = lerpf(0.35, 0.60, conf) if conf > 0.15 else 0.0
```

**2.** Find:
```gdscript
	# Smooth bilinear-interpolated transparent depth estimation heatmap
```
Replace with:
```gdscript
	# Transparent depth estimation heatmap. Sharp cells show what was really measured
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
```

## When done

This is the end of the prompt; if this section is missing, stop and tell me. Check that the project loads without script errors, and confirm that all edits were applied exactly. Treat this version as the current state and don't regenerate it in later updates.
