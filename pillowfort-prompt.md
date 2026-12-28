Please apply these tested fixes to the AR camera mode. Apply the code exactly as given: don't rewrite, simplify or re-tune it. Change nothing else.

What they fix: slow camera movement was lost in the motion estimation; mosquitos slid relative to the camera image on portrait screens; the camera stayed on if the permission prompt was answered after the round; the error message was misleading when the game is embedded.

## 1. `scripts/game_arena.gd`

Replace the function `_on_camera_motion_delta` with:
```gdscript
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
```

## 2. Camera permission of the web player

The browser blocks the camera because of how the game is embedded; game code can't lift this. The iframe, and every iframe around it, needs `allow="camera"`. If it has a `sandbox` attribute, it also needs `allow-same-origin` (then serve the game from a different origin than the surrounding page). HTTPS is required, and no `Permissions-Policy` header may block the camera. If you can't change this, tell me clearly instead of adding workarounds, and tell me if I can open the game directly in its own tab.

## 3. Future updates

Treat the fixed scripts as the current state. Make small targeted edits later instead of regenerating them.

## 4. `scripts/camera_feed_controller.gd`

Apply edits A to M:

**A.** Find:
```gdscript
## (without using JavaScriptBridge.eval()).
```
Replace with:
```gdscript
## (without using JavaScriptBridge.eval()).
##
## The motion estimation and the stream cleanup were tuned and tested against known camera movement.
## Keep their logic and constants unchanged when updating other parts of the game.
```
**B.** Find:
```gdscript
const SEARCH_RADIUS := 6
```
Replace with:
```gdscript
const SEARCH_RADIUS := 7
```
**C.** Find:
```gdscript
const MOTION_DEADZONE_PX := 0.06
```
Replace with:
```gdscript
const MOTION_DEADZONE_PX := 0.06
const MIN_TEXTURE_GRADIENT := 2.5 # Mean brightness step per pixel a block needs to vote on an axis
const MAX_PIXEL_ERROR := 40.0 # Brightness difference above which a pixel is ignored as outlier
const MAX_MATCH_ERROR := 30.0 # Mean brightness difference above which frames do not match at all
const REFERENCE_MAX_SHIFT_PX := 1.0 # Keep the same reference frame until the image moved this far
```
**D.** Find:
```gdscript
var _cb_play_err: JavaScriptObject
```
Replace with:
```gdscript
var _cb_play_err: JavaScriptObject
var _stream_promise: JavaScriptObject
# Static: must outlive this node, see _discard_pending_stream()
static var _cb_discard_stream: JavaScriptObject
```
**E.** Find:
```gdscript
var _prev_luma: PackedByteArray = PackedByteArray()
```
Replace with:
```gdscript
var _ref_luma: PackedByteArray = PackedByteArray()
var _ref_shift: Vector2 = Vector2.ZERO # Shift relative to _ref_luma that was already applied
```
**F.** Replace every remaining `_prev_luma.clear()` with `_ref_luma.clear()`.

**G.** In `request_camera`: Find:
```gdscript
		(promise as JavaScriptObject).then(_cb_stream_ok, _cb_stream_err)
```
Replace with:
```gdscript
		_stream_promise = promise
		_stream_promise.then(_cb_stream_ok, _cb_stream_err)
```
**H.** In `_on_camera_stream_ok`: Find:
```gdscript
	is_requesting = false
	if not is_inside_tree() or args.is_empty():
```
Replace with:
```gdscript
	if not is_requesting or not is_inside_tree():
		_stop_late_stream(args) # Cancelled, or another request was faster
		return
	is_requesting = false
	if args.is_empty():
```
**I.** In `_on_camera_stream_err`: Find:
```gdscript
	if not is_inside_tree():
		is_requesting = false
		return
```
Replace with:
```gdscript
	if not is_requesting or not is_inside_tree():
		return
```
**J.** Same function: Find:
```gdscript
			(fallback_promise as JavaScriptObject).then(_cb_stream_ok, _cb_stream_err)
```
Replace with:
```gdscript
			_stream_promise = fallback_promise
			_stream_promise.then(_cb_stream_ok, _cb_stream_err)
```
**K.** End of the same function, plus a new function: Find:
```gdscript
	_fail_camera(msg)
```
Replace with:
```gdscript
	# Embedded pages get the same errors if the host page doesn't delegate the camera to its iframe.
	# The user can't fix that through the browser permissions, so point to the actual solution.
	if err_name in ["NotAllowedError", "SecurityError"] and _is_embedded():
		msg = "Kamera in eingebetteter Ansicht blockiert oder verweigert – Spiel in eigenem Tab öffnen."

	print("Camera request failed: ", err_name, " (embedded: ", _is_embedded(), ")")
	_fail_camera(msg)


func _is_embedded() -> bool:
	var location: JavaScriptObject = JavaScriptBridge.get_interface("location")
	if location == null:
		return false
	var ancestors: Variant = location.ancestorOrigins # Not available in all browsers
	return ancestors is JavaScriptObject and int(ancestors.length) > 0
```
**L.** Replace `stop_camera` and `_cleanup_stream_only` (they follow each other) with:
```gdscript
func stop_camera() -> void:
	_discard_pending_stream()
	is_requesting = false
	is_camera_active = false
	has_live_frame = false
	_ref_luma.clear()
	_pending_dyaw = 0.0
	_pending_dpitch = 0.0
	_cleanup_stream_only()
	camera_status_changed.emit(false, "ZIMMER-MODUS")


## If the user answers the permission prompt after the round is over, nobody would own the
## stream anymore and the camera would stay on. Make sure a late stream is stopped right away.
func _discard_pending_stream() -> void:
	if not is_requesting or _stream_promise == null:
		return
	if _cb_discard_stream == null:
		_cb_discard_stream = JavaScriptBridge.create_callback(_stop_late_stream)
	_stream_promise.then(_cb_discard_stream, _cb_discard_stream)
	_stream_promise = null


static func _stop_late_stream(args: Array) -> void:
	# Also receives the error object if the request was rejected; that one has no tracks
	if not args.is_empty() and args[0] is JavaScriptObject and args[0].getTracks != null:
		_stop_tracks(args[0])


static func _stop_tracks(stream: JavaScriptObject) -> void:
	var tracks: Variant = stream.getTracks()
	if tracks is JavaScriptObject:
		for i in range(int(tracks.length)):
			var track: Variant = tracks[i]
			if track is JavaScriptObject:
				(track as JavaScriptObject).stop()


func _cleanup_stream_only() -> void:
	if _media_stream != null:
		_stop_tracks(_media_stream)
		_media_stream = null
	if _video_el != null:
		_video_el.srcObject = null
		var parent_node: Variant = _video_el.parentNode
		if parent_node is JavaScriptObject:
			(parent_node as JavaScriptObject).removeChild(_video_el)
		_video_el = null
	_canvas_el = null
	_canvas_ctx = null
```
**M.** Replace everything from `func _process_optical_flow` up to and including `_block_mad` with the following. Keep `_block_sad` after it.
```gdscript
func _process_optical_flow(img: Image) -> void:
	var small := img.duplicate() as Image
	small.convert(Image.FORMAT_L8)
	# Average pixels first; directly scaling to the target size skips most of them, and the resulting
	# aliasing disturbs the sub-pixel motion estimation
	small.shrink_x2()
	small.shrink_x2()
	small.resize(FLOW_W, FLOW_H, Image.INTERPOLATE_BILINEAR)
	var cur_luma: PackedByteArray = small.get_data()
	if cur_luma.size() != FLOW_W * FLOW_H:
		return

	if _ref_luma.size() == cur_luma.size():
		# Measure against a reference frame instead of the previous frame. Otherwise, every shift of
		# a slow pan is below the deadzone and gets lost, plus sub-pixel errors add up each frame.
		var estimate := estimate_motion_from_luma(_ref_luma, cur_luma, FLOW_W, FLOW_H, _ref_shift)
		if estimate.is_finite():
			var shift := estimate - _ref_shift
			if absf(shift.x) > MOTION_DEADZONE_PX or absf(shift.y) > MOTION_DEADZONE_PX:
				# Image moving left (shift.x < 0) means camera panned right (+dyaw).
				# Image moving up (shift.y < 0) means camera tilted down (+dpitch).
				_pending_dyaw += -(shift.x / float(FLOW_W)) * fov_x_rad
				_pending_dpitch += -(shift.y / float(FLOW_H)) * fov_y_rad
				_ref_shift = estimate
			if maxf(absf(estimate.x), absf(estimate.y)) < REFERENCE_MAX_SHIFT_PX:
				return

	_ref_luma = cur_luma
	_ref_shift = Vector2.ZERO


## Estimates the global image displacement (dx, dy) in pixels between two L8 grayscale frames.
## 1. Block matching finds the whole-pixel shift, also for fast motion. The median rejects outliers.
## 2. A least-squares fit over the entire image refines it to sub-pixel accuracy.
## `expected` is the last known shift between the frames, used if it explains the image better.
## Returns non-finite values if no estimate is possible.
static func estimate_motion_from_luma(
	prev: PackedByteArray,
	cur: PackedByteArray,
	w: int,
	h: int,
	expected: Vector2 = Vector2.ZERO
) -> Vector2:
	if prev.size() != w * h or cur.size() != w * h:
		return Vector2.INF

	var best := _refine_shift(prev, cur, w, h, Vector2i(expected.round()))
	var matched := _match_blocks(prev, cur, w, h)
	var start := Vector2i(
		roundi(expected.x if is_nan(matched.x) else matched.x),
		roundi(expected.y if is_nan(matched.y) else matched.y)
	)
	if start != Vector2i(expected.round()):
		var candidate := _refine_shift(prev, cur, w, h, start)
		if candidate.z < best.z:
			best = candidate

	# The fit is only valid close to its starting point: continue from there if it moved further
	for i in range(2):
		var next_start := Vector2i(roundi(best.x), roundi(best.y))
		if next_start == start or next_start == Vector2i(expected.round()):
			break
		var candidate := _refine_shift(prev, cur, w, h, next_start)
		if candidate.z >= best.z:
			break
		best = candidate
		start = next_start

	if best.z > MAX_MATCH_ERROR:
		return Vector2.INF
	return Vector2(best.x, best.y)


## One Lucas-Kanade step over the whole image, starting from a whole-pixel shift.
## Returns the refined shift (x, y) and the mean brightness error at the starting point (z).
static func _refine_shift(
	prev: PackedByteArray,
	cur: PackedByteArray,
	w: int,
	h: int,
	start: Vector2i
) -> Vector3:
	var limit := SEARCH_RADIUS + 1
	if absi(start.x) > limit or absi(start.y) > limit:
		return Vector3(start.x, start.y, INF)

	var offset := start.y * w + start.x
	var x0 := maxi(1, 1 - start.x)
	var x1 := mini(w - 1, w - 1 - start.x)
	var y0 := maxi(1, 1 - start.y)
	var y1 := mini(h - 1, h - 1 - start.y)

	# Average difference, to compensate for the auto exposure of the camera
	var sum_diff := 0
	var count := 0
	for y in range(y0, y1, 2):
		for i in range(y * w + x0, y * w + x1, 2):
			sum_diff += cur[i + offset] - prev[i]
			count += 1
	var mean_diff := float(sum_diff) / float(count)

	var error := 0.0
	var xx := 0.0
	var yy := 0.0
	var xy := 0.0
	var xe := 0.0
	var ye := 0.0
	for y in range(y0, y1):
		# Checkerboard pattern: half of the pixels are sufficient
		for i in range(y * w + x0 + (y & 1), y * w + x1, 2):
			var j := i + offset
			var e := float(cur[j] - prev[i]) - mean_diff
			error += absf(e)
			if absf(e) > MAX_PIXEL_ERROR:
				continue # Most likely an object that moves on its own
			# Gradient, averaged over both frames
			var gx := 0.25 * float(prev[i + 1] - prev[i - 1] + cur[j + 1] - cur[j - 1])
			var gy := 0.25 * float(prev[i + w] - prev[i - w] + cur[j + w] - cur[j - w])
			xx += gx * gx
			yy += gy * gy
			xy += gx * gy
			xe += gx * e
			ye += gy * e

	# Regularization keeps the starting point on axes without any texture
	var reg := 0.5 * float(count)
	xx += reg
	yy += reg
	var det := xx * yy - xy * xy
	var rx := clampf(-(yy * xe - xy * ye) / det, -1.5, 1.5)
	var ry := clampf(-(xx * ye - xy * xe) / det, -1.5, 1.5)
	return Vector3(start.x + rx, start.y + ry, error / float(count) * 0.5)


## Whole-pixel displacement, using grid-based coarse-to-fine block matching (SAD).
## An axis is NAN if too few blocks have texture along it.
static func _match_blocks(prev: PackedByteArray, cur: PackedByteArray, w: int, h: int) -> Vector2:
	var min_x := SEARCH_RADIUS
	var max_x := w - BLOCK_SIZE - SEARCH_RADIUS
	var min_y := SEARCH_RADIUS
	var max_y := h - BLOCK_SIZE - SEARCH_RADIUS
	if max_x < min_x or max_y < min_y:
		return Vector2(NAN, NAN)

	var dxs: Array[float] = []
	var dys: Array[float] = []
	var block_pixels := float(BLOCK_SIZE * BLOCK_SIZE)

	for gy in range(GRID_ROWS):
		var by := min_y + int(round(float(gy) * float(max_y - min_y) / float(maxi(1, GRID_ROWS - 1))))
		for gx in range(GRID_COLS):
			var bx := min_x + int(round(float(gx) * float(max_x - min_x) / float(maxi(1, GRID_COLS - 1))))

			# Skip flat blocks where motion is ambiguous. An edge only reveals motion across it, but
			# not along it (aperture problem), so each block only votes on axes where it has texture.
			var gradient := _block_gradient(prev, w, bx, by)
			var votes_x := gradient.x >= MIN_TEXTURE_GRADIENT
			var votes_y := gradient.y >= MIN_TEXTURE_GRADIENT
			if not (votes_x or votes_y):
				continue

			# Coarse search (step 2 in displacement, stride 2 in pixels)
			var best_dx := 0
			var best_dy := 0
			var best_sad := 1e18
			var dy := -SEARCH_RADIUS
			while dy <= SEARCH_RADIUS:
				var dx := -SEARCH_RADIUS
				while dx <= SEARCH_RADIUS:
					var sad := _block_sad(prev, cur, w, bx, by, dx, dy, 2)
					if sad < best_sad:
						best_sad = sad
						best_dx = dx
						best_dy = dy
					dx += 2
				dy += 2

			# Fine search around coarse winner (step 1, full block pixels)
			var cx := best_dx
			var cy := best_dy
			best_sad = 1e18
			for fdy in range(maxi(-SEARCH_RADIUS, cy - 1), mini(SEARCH_RADIUS, cy + 1) + 1):
				for fdx in range(maxi(-SEARCH_RADIUS, cx - 1), mini(SEARCH_RADIUS, cx + 1) + 1):
					var sad := _block_sad(prev, cur, w, bx, by, fdx, fdy, 1)
					if sad < best_sad:
						best_sad = sad
						best_dx = fdx
						best_dy = fdy

			# Reject poor matches (occlusion, sudden exposure jump, or out-of-range motion)
			if best_sad / block_pixels > 42.0:
				continue

			if votes_x:
				dxs.append(float(best_dx))
			if votes_y:
				dys.append(float(best_dy))

	return Vector2(_median(dxs), _median(dys))


static func _median(values: Array[float]) -> float:
	if values.size() < 2:
		return NAN
	values.sort()
	var mid := values.size() / 2
	return values[mid] if values.size() % 2 == 1 else 0.5 * (values[mid - 1] + values[mid])


## Mean absolute brightness difference between horizontal (x) and vertical (y) neighbors in the block
static func _block_gradient(img: PackedByteArray, w: int, bx: int, by: int) -> Vector2:
	var sum_x := 0
	var sum_y := 0
	for y in range(BLOCK_SIZE - 1):
		var row := (by + y) * w + bx
		for x in range(BLOCK_SIZE - 1):
			sum_x += absi(img[row + x + 1] - img[row + x])
			sum_y += absi(img[row + x + w] - img[row + x])
	return Vector2(sum_x, sum_y) / float((BLOCK_SIZE - 1) * (BLOCK_SIZE - 1))
```

## When done

This is the end of the prompt; if edit M is incomplete, stop and tell me. Check that the project loads without script errors, list the changed files, and confirm that all edits were applied exactly.
