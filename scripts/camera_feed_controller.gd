extends Node
class_name CameraFeedController

## Manages live Web/Mobile AR camera feed via navigator.mediaDevices.getUserMedia
## and real-time optical-flow motion estimation from the live camera frames
## (without using JavaScriptBridge.eval()).
##
## The motion estimation and the stream cleanup were tuned and tested against known camera movement.
## Keep their logic and constants unchanged when updating other parts of the game.

signal camera_status_changed(active: bool, status_text: String)
signal camera_frame_updated(texture: ImageTexture)
signal camera_error(message: String)
signal motion_delta(dyaw: float, dpitch: float)
signal depth_map_updated(depth_map: PackedFloat32Array, cols: int, rows: int)
signal vertical_edges_updated(spots: Array)
signal depth_keyframe_captured(keyframe_count: int, baseline_progress: float, has_depth: bool)
signal camera_darkness_changed(is_dark: bool, mean_luma: float)

const MAX_FEED_DIM := 384
const FLOW_W := 64
const FLOW_H := 48
const BLOCK_SIZE := 8
const SEARCH_RADIUS := 7
const GRID_COLS := 4
const GRID_ROWS := 3
const CAPTURE_INTERVAL := 0.05 # ~20 FPS live camera capture + optical flow
const MOTION_DEADZONE_PX := 0.06
const MIN_TEXTURE_GRADIENT := 2.5 # Mean brightness step per pixel a block needs to vote on an axis
const MAX_PIXEL_ERROR := 40.0 # Brightness difference above which a pixel is ignored as outlier
const MAX_MATCH_ERROR := 30.0 # Mean brightness difference above which frames do not match at all
const REFERENCE_MAX_SHIFT_PX := 1.0 # Keep the same reference frame until the image moved this far
const MOTION_SMOOTH_RATE := 24.0

var fov_x_rad: float = deg_to_rad(76.0)
var fov_y_rad: float = deg_to_rad(48.0)

var is_camera_active: bool = false
var is_requesting: bool = false
var has_live_frame: bool = false

const DARK_LUMA_ENTER_THRESHOLD := 14.0
const DARK_LUMA_EXIT_THRESHOLD := 20.0
const DARK_ENTER_FRAMES := 6
const DARK_EXIT_FRAMES := 4

var current_mean_luma: float = 255.0
var is_camera_too_dark: bool = false
var _dark_frame_streak: int = 0
var _bright_frame_streak: int = 0

var _video_el: JavaScriptObject
var _canvas_el: JavaScriptObject
var _canvas_ctx: JavaScriptObject
var _media_stream: JavaScriptObject
var _media_devices_ref: JavaScriptObject

var _cb_stream_ok: JavaScriptObject
var _cb_stream_err: JavaScriptObject
var _cb_play_err: JavaScriptObject
var _stream_promise: JavaScriptObject
# Static: must outlive this node, see _discard_pending_stream()
static var _cb_discard_stream: JavaScriptObject

var _tried_fallback_constraints: bool = false
var _request_started_ms: int = 0
var _capture_accum: float = 0.0
var _frame_texture: ImageTexture
var _ref_luma: PackedByteArray = PackedByteArray()
var _ref_shift: Vector2 = Vector2.ZERO # Shift relative to _ref_luma that was already applied
var _pending_dyaw: float = 0.0
var _pending_dpitch: float = 0.0

# Additive keyframe depth estimation & vertical edge detection state
const DEPTH_GRID_COLS := 8
const DEPTH_MIN_ROWS := 6
const DEPTH_MAX_ROWS := 14
const DEPTH_BLOCK_SIZE := 8 # The blocks cover the entire image and are square: 8 x 14 on 64 x 112 pixels for 9:16
const DEPTH_MAX_KEYFRAMES := 6
const DEPTH_MIN_KEYFRAME_SAVE_PX := 2.5
const DEPTH_MIN_BASELINE_PX := 6.0
const DEPTH_MAX_BASELINE_PX := 16.0
const DEPTH_IDEAL_BASELINE_PX := 10.0
const DEPTH_MAX_VERTICAL_DRIFT_PX := 5.0
const DEPTH_SEARCH_NEAR_PX := 7
const DEPTH_SEARCH_FAR_PX := 4
const DEPTH_SEARCH_VERT_PX := 3
const DEPTH_MIN_BLOCK_TEXTURE := 250.0 # Sum of squared horizontal brightness steps within a block
const DEPTH_MAX_BLOCK_ERROR := 14 # Mean brightness difference above which a block has no match
const DEPTH_ESTIMATE_EVERY_FRAMES := 3 # Limits the computing time on phones
const DEPTH_BLOCKS_PER_FRAME := 38 # A measurement is spread over several frames to avoid stutter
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
const DEPTH_EDGE_GRAD_THRESHOLD := 10.0
const DEPTH_DISCONTINUITY_THRESHOLD := 0.35
const DEPTH_SMOOTH_ALPHA := 0.35
const DEPTH_MAX_NEIGHBOUR_STEP := 0.2
const DEPTH_SPOT_TTL_SEC := 4.5
const DEPTH_MAX_LANDING_SPOTS := 8

var _depth_rows: int = DEPTH_MIN_ROWS
var _depth_h: int = DEPTH_MIN_ROWS * DEPTH_BLOCK_SIZE # Image height for the depth estimation
var _depth_keyframes: Array[Dictionary] = []
var _depth_map: PackedFloat32Array = PackedFloat32Array()
var _depth_confidence: PackedFloat32Array = PackedFloat32Array()
var _has_depth_map: bool = false
var _depth_track_yaw: float = 0.0
var _depth_track_pitch: float = 0.0
var _vertical_edge_spots: Array[Dictionary] = []
var _vertical_edge_updated_sec: float = -100.0
var _last_keyframe_sec: float = -100.0
var _last_depth_sec: float = -100.0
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
var _depth_job: Dictionary = {} # Measurement in progress
var _depth_job_steps: Vector2i = Vector2i.ZERO # Cells the map has moved since the measurement started
var _vertical_edges_dirty: bool = false


func _exit_tree() -> void:
	stop_camera()


func _process(delta: float) -> void:
	if not is_camera_active:
		return

	_capture_accum += delta
	if _capture_accum >= CAPTURE_INTERVAL:
		_capture_accum = fmod(_capture_accum, CAPTURE_INTERVAL)
		_capture_video_frame()

	# Smoothly drain estimated optical-flow motion across render frames
	if absf(_pending_dyaw) > 0.00005 or absf(_pending_dpitch) > 0.00005:
		var frac := minf(1.0, delta * MOTION_SMOOTH_RATE)
		var step_yaw := _pending_dyaw * frac
		var step_pitch := _pending_dpitch * frac
		_pending_dyaw -= step_yaw
		_pending_dpitch -= step_pitch
		_depth_track_yaw += step_yaw
		_depth_track_pitch += step_pitch
		motion_delta.emit(step_yaw, step_pitch)


func request_camera() -> void:
	var now_ms := Time.get_ticks_msec()
	if is_requesting and (now_ms - _request_started_ms) < 5000:
		return

	if not OS.has_feature("web"):
		_fail_camera("Live-Kamera nur im Browser verfügbar – Zimmer-Modus aktiv.")
		return

	var navigator: JavaScriptObject = JavaScriptBridge.get_interface("navigator")
	if navigator == null:
		_fail_camera("Kamera-API nicht verfügbar – Zimmer-Modus aktiv.")
		return

	var media_devices: Variant = navigator.mediaDevices
	if not (media_devices is JavaScriptObject):
		_fail_camera("Kamera nicht verfügbar (HTTPS erforderlich) – Zimmer-Modus aktiv.")
		return

	_media_devices_ref = media_devices as JavaScriptObject
	if _media_devices_ref.getUserMedia == null:
		_fail_camera("Kamera-Zugriff vom Browser nicht unterstützt – Zimmer-Modus aktiv.")
		return

	_cleanup_stream_only()
	is_requesting = true
	_request_started_ms = now_ms
	_tried_fallback_constraints = false

	# Prefer rear environment camera with ideal constraints (never strict exact)
	var facing_obj: JavaScriptObject = JavaScriptBridge.create_object("Object")
	facing_obj.ideal = "environment"

	var width_obj: JavaScriptObject = JavaScriptBridge.create_object("Object")
	width_obj.ideal = 640

	var height_obj: JavaScriptObject = JavaScriptBridge.create_object("Object")
	height_obj.ideal = 360

	var video_opts: JavaScriptObject = JavaScriptBridge.create_object("Object")
	video_opts.facingMode = facing_obj
	video_opts.width = width_obj
	video_opts.height = height_obj

	var constraints: JavaScriptObject = JavaScriptBridge.create_object("Object")
	constraints.video = video_opts
	constraints.audio = false

	_cb_stream_ok = JavaScriptBridge.create_callback(_on_camera_stream_ok)
	_cb_stream_err = JavaScriptBridge.create_callback(_on_camera_stream_err)

	camera_status_changed.emit(false, "KAMERA STARTET...")
	var promise: Variant = _media_devices_ref.getUserMedia(constraints)
	if promise is JavaScriptObject:
		_stream_promise = promise
		_stream_promise.then(_cb_stream_ok, _cb_stream_err)
	else:
		_fail_camera("Kamera konnte nicht gestartet werden – Zimmer-Modus aktiv.")


func stop_camera() -> void:
	_discard_pending_stream()
	is_requesting = false
	is_camera_active = false
	has_live_frame = false
	_ref_luma.clear()
	_pending_dyaw = 0.0
	_pending_dpitch = 0.0
	_reset_depth_state()
	_reset_brightness_state()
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


func _fail_camera(german_message: String) -> void:
	is_requesting = false
	is_camera_active = false
	has_live_frame = false
	_ref_luma.clear()
	_pending_dyaw = 0.0
	_pending_dpitch = 0.0
	_reset_depth_state()
	_reset_brightness_state()
	_cleanup_stream_only()
	camera_status_changed.emit(false, "ZIMMER-MODUS")
	camera_error.emit(german_message)


func _on_camera_stream_ok(args: Array) -> void:
	if not is_requesting or not is_inside_tree():
		_stop_late_stream(args) # Cancelled, or another request was faster
		return
	is_requesting = false
	if args.is_empty():
		return
	if not (args[0] is JavaScriptObject):
		_fail_camera("Kein Kamera-Stream erhalten – Zimmer-Modus aktiv.")
		return

	var stream: JavaScriptObject = args[0]
	_media_stream = stream

	var doc: JavaScriptObject = JavaScriptBridge.get_interface("document")
	if doc == null:
		_fail_camera("Kamera-Anzeige fehlgeschlagen – Zimmer-Modus aktiv.")
		return

	_video_el = doc.createElement("video")
	_video_el.setAttribute("playsinline", "true")
	_video_el.setAttribute("webkit-playsinline", "true")
	_video_el.setAttribute("muted", "true")
	_video_el.setAttribute("autoplay", "true")
	_video_el.muted = true
	_video_el.autoplay = true
	_video_el.playsInline = true

	# Keep video element mounted invisibly in DOM so mobile Safari/Chrome decode frames reliably
	var vstyle: Variant = _video_el.style
	if vstyle is JavaScriptObject:
		var st: JavaScriptObject = vstyle
		st.position = "fixed"
		st.left = "0px"
		st.top = "0px"
		st.width = "1px"
		st.height = "1px"
		st.opacity = "0.001"
		st.pointerEvents = "none"
		st.zIndex = "-1"
	var body: Variant = doc.body
	if body is JavaScriptObject:
		(body as JavaScriptObject).appendChild(_video_el)

	_video_el.srcObject = stream
	var play_promise: Variant = _video_el.play()
	if play_promise is JavaScriptObject:
		_cb_play_err = JavaScriptBridge.create_callback(_on_video_play_err)
		(play_promise as JavaScriptObject).catch(_cb_play_err)

	_canvas_el = doc.createElement("canvas")
	_canvas_el.width = MAX_FEED_DIM
	_canvas_el.height = int(round(float(MAX_FEED_DIM) * 9.0 / 16.0))
	var ctx_opts: JavaScriptObject = JavaScriptBridge.create_object("Object")
	ctx_opts.willReadFrequently = true
	_canvas_ctx = _canvas_el.getContext("2d", ctx_opts)

	_ref_luma.clear()
	_pending_dyaw = 0.0
	_pending_dpitch = 0.0
	_reset_depth_state()
	_reset_brightness_state()
	has_live_frame = false
	is_camera_active = true
	GameState.prefer_ar_camera = true
	camera_status_changed.emit(true, "LIVE-KAMERA AKTIV")


func _on_video_play_err(_args: Array) -> void:
	if not is_inside_tree():
		return
	# If autoplay was blocked, retry play once or let user tap KAMERA
	if _video_el != null:
		_video_el.muted = true


func _on_camera_stream_err(args: Array) -> void:
	if not is_requesting or not is_inside_tree():
		return

	var err_name := ""
	if not args.is_empty() and args[0] is JavaScriptObject:
		var err_obj: JavaScriptObject = args[0]
		if err_obj.name != null:
			err_name = str(err_obj.name)

	# Fallback to generic { video: true, audio: false } unless permission was explicitly denied
	if (
		not _tried_fallback_constraints
		and _media_devices_ref != null
		and err_name != "NotAllowedError"
		and err_name != "PermissionDeniedError"
		and err_name != "SecurityError"
	):
		_tried_fallback_constraints = true
		var fallback_constraints: JavaScriptObject = JavaScriptBridge.create_object("Object")
		fallback_constraints.video = true
		fallback_constraints.audio = false
		var fallback_promise: Variant = _media_devices_ref.getUserMedia(fallback_constraints)
		if fallback_promise is JavaScriptObject:
			_stream_promise = fallback_promise
			_stream_promise.then(_cb_stream_ok, _cb_stream_err)
			return

	var msg := "Kamera nicht verfügbar – Zimmer-Modus aktiv."
	match err_name:
		"NotAllowedError", "PermissionDeniedError":
			msg = "Kamera-Zugriff verweigert – Zimmer-Modus aktiv."
		"NotFoundError", "DevicesNotFoundError":
			msg = "Keine Kamera gefunden – Zimmer-Modus aktiv."
		"NotReadableError", "TrackStartError":
			msg = "Kamera bereits in Benutzung – Zimmer-Modus aktiv."
		"SecurityError":
			msg = "Kamera benötigt sichere Verbindung – Zimmer-Modus aktiv."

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


func _capture_video_frame() -> void:
	if _video_el == null or _canvas_ctx == null or _canvas_el == null:
		return
	var ready_state := int(_video_el.readyState)
	if ready_state < 2:
		return

	var vw := int(_video_el.videoWidth)
	var vh := int(_video_el.videoHeight)
	if vw <= 0 or vh <= 0:
		return

	# Preserve the camera's natural aspect ratio so TextureRect (STRETCH_KEEP_ASPECT_COVERED) never distorts
	var scale_f := float(MAX_FEED_DIM) / float(maxi(vw, vh))
	var cap_w := maxi(64, int(round(float(vw) * scale_f)))
	var cap_h := maxi(48, int(round(float(vh) * scale_f)))
	if int(_canvas_el.width) != cap_w or int(_canvas_el.height) != cap_h:
		_canvas_el.width = cap_w
		_canvas_el.height = cap_h

	_canvas_ctx.drawImage(_video_el, 0, 0, cap_w, cap_h)
	var data_url: String = str(_canvas_el.toDataURL("image/jpeg", 0.72))
	var comma_idx := data_url.find(",")
	if comma_idx < 0:
		return

	var b64 := data_url.substr(comma_idx + 1)
	var jpg_bytes := Marshalls.base64_to_raw(b64)
	if jpg_bytes.is_empty():
		return

	var img := Image.new()
	if img.load_jpg_from_buffer(jpg_bytes) != OK:
		return

	if _frame_texture == null or _frame_texture.get_size() != Vector2(img.get_width(), img.get_height()):
		_frame_texture = ImageTexture.create_from_image(img)
	else:
		_frame_texture.update(img)

	has_live_frame = true
	camera_frame_updated.emit(_frame_texture)
	_process_optical_flow(img)
	_process_depth_estimation(img)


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
	update_brightness_from_luma(cur_luma)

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


func _reset_brightness_state() -> void:
	var was_dark := is_camera_too_dark
	current_mean_luma = 255.0
	is_camera_too_dark = false
	_dark_frame_streak = 0
	_bright_frame_streak = 0
	if was_dark:
		camera_darkness_changed.emit(false, current_mean_luma)


func update_brightness_from_luma(luma: PackedByteArray) -> void:
	var total_px := luma.size()
	if total_px <= 0:
		return
	var sum_luma := 0
	var sample_count := 0
	for i in range(0, total_px, 4):
		sum_luma += luma[i]
		sample_count += 1
	if sample_count <= 0:
		return
	current_mean_luma = float(sum_luma) / float(sample_count)
	if not is_camera_too_dark:
		if current_mean_luma < DARK_LUMA_ENTER_THRESHOLD:
			_dark_frame_streak += 1
			_bright_frame_streak = 0
			if _dark_frame_streak >= DARK_ENTER_FRAMES:
				is_camera_too_dark = true
				camera_darkness_changed.emit(true, current_mean_luma)
		else:
			_dark_frame_streak = 0
	else:
		if current_mean_luma >= DARK_LUMA_EXIT_THRESHOLD:
			_bright_frame_streak += 1
			_dark_frame_streak = 0
			if _bright_frame_streak >= DARK_EXIT_FRAMES:
				is_camera_too_dark = false
				camera_darkness_changed.emit(false, current_mean_luma)
		else:
			_bright_frame_streak = 0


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


static func _block_sad(
	prev: PackedByteArray,
	cur: PackedByteArray,
	w: int,
	bx: int,
	by: int,
	dx: int,
	dy: int,
	step: int
) -> float:
	var sad := 0.0
	var y := 0
	while y < BLOCK_SIZE:
		var row_cur := (by + y) * w + bx
		var row_prev := (by + y - dy) * w + bx - dx
		var x := 0
		while x < BLOCK_SIZE:
			sad += absf(float(cur[row_cur + x]) - float(prev[row_prev + x]))
			x += step
		y += step
	return sad


# ==============================================================================
# Additive Keyframe Depth Estimation & Vertical Edge Detection
# ==============================================================================

func _reset_depth_state() -> void:
	_depth_keyframes.clear()
	_depth_job = {}
	_depth_map = PackedFloat32Array()
	_depth_confidence = PackedFloat32Array()
	_has_depth_map = false
	_depth_track_yaw = 0.0
	_depth_track_pitch = 0.0
	_depth_map_shift = Vector2.ZERO
	_depth_measured_shift = Vector2.INF
	_depth_frames_since_estimate = 0
	_depth_parallax_px = 0.0
	_depth_has_parallax = false
	_depth_luma = PackedByteArray()
	_vertical_edges_dirty = false
	_vertical_edge_spots.clear()
	_vertical_edge_updated_sec = -100.0
	_last_keyframe_sec = -100.0
	_last_depth_sec = -100.0
	_depth_baseline_span_px = 0.0


func get_depth_map() -> PackedFloat32Array:
	return _depth_map


func get_depth_confidence() -> PackedFloat32Array:
	return _depth_confidence


func get_depth_grid_size() -> Vector2i:
	return Vector2i(DEPTH_GRID_COLS, _depth_rows)


func has_depth_estimate() -> bool:
	return _has_depth_map and _depth_map.size() == DEPTH_GRID_COLS * _depth_rows


func get_depth_scan_status() -> Dictionary:
	var mean_conf := 0.0
	var valid_cnt := 0
	for c in _depth_confidence:
		if c > 0.05:
			mean_conf += c
			valid_cnt += 1
	if valid_cnt > 0:
		mean_conf /= float(valid_cnt)
	return {
		"keyframe_count": _depth_keyframes.size(),
		"max_keyframes": DEPTH_MAX_KEYFRAMES,
		"has_depth": has_depth_estimate(),
		"baseline_progress": clampf(_depth_baseline_span_px / DEPTH_MIN_BASELINE_PX, 0.0, 1.0),
		"confidence": clampf(mean_conf, 0.0, 1.0),
		"edge_count": get_vertical_edge_landing_spots().size(),
		"last_keyframe_sec": _last_keyframe_sec,
		"last_depth_sec": _last_depth_sec,
	}


## Returns detected vertical-edge landing spots in camera-normalized screen coordinates.
## Each entry: { "screen_uv": Vector2, "depth": float (0 near..1 far), "scale": float,
## "edge_strength": float, "has_depth": bool, "edge_side": float (-1 or +1) }
func get_vertical_edge_landing_spots() -> Array[Dictionary]:
	var now_sec := Time.get_ticks_msec() * 0.001
	if _vertical_edges_dirty:
		# Only search for edges when somebody needs them, this is too expensive for every frame
		_vertical_edges_dirty = false
		_detect_vertical_edge_spots(_depth_luma, now_sec)
	if (now_sec - _vertical_edge_updated_sec) > DEPTH_SPOT_TTL_SEC:
		return []
	return _vertical_edge_spots.duplicate(true)


func _process_depth_estimation(img: Image) -> void:
	var small := img.duplicate() as Image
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
	_depth_image_size = Vector2(img.get_size())
	var cur_yaw := _depth_track_yaw + _pending_dyaw
	var cur_pitch := _depth_track_pitch + _pending_dpitch
	process_depth_frame_from_luma(cur_luma, cur_yaw, cur_pitch)


## Additive keyframe parallax depth pass on a FLOW_W x _depth_h L8 luma frame.
## Callable directly with synthetic frames for headless verification.
func process_depth_frame_from_luma(cur_luma: PackedByteArray, cam_yaw_rad: float, cam_pitch_rad: float) -> void:
	if cur_luma.size() != FLOW_W * _depth_h:
		return

	var cur_shift_x := -(cam_yaw_rad / maxf(0.001, fov_x_rad)) * float(FLOW_W)
	var cur_shift_y := -(cam_pitch_rad / maxf(0.001, fov_y_rad)) * float(_depth_h)
	var cur_shift := Vector2(cur_shift_x, cur_shift_y)
	var now_sec := Time.get_ticks_msec() * 0.001

	# Ensure depth map buffers are initialized
	var total_cells := DEPTH_GRID_COLS * _depth_rows
	if _depth_map.size() != total_cells:
		_depth_map.resize(total_cells)
		_depth_confidence.resize(total_cells)
		for i in range(total_cells):
			_depth_map[i] = 0.5
			_depth_confidence[i] = 0.0
		_depth_map_shift = cur_shift

	# 1. Keep the depth map attached to the room while the camera pans
	_scroll_depth_map(cur_shift)

	# 2. Compare against a saved keyframe if the camera has moved enough horizontally
	_depth_frames_since_estimate += 1
	if (
		_depth_job.is_empty()
		and _depth_frames_since_estimate >= DEPTH_ESTIMATE_EVERY_FRAMES
		and not (cur_shift.distance_to(_depth_measured_shift) < DEPTH_MIN_NEW_MOTION_PX)
	):
		var best_kf: Dictionary = _find_best_depth_keyframe(cur_shift_x, cur_shift_y)
		if not best_kf.is_empty():
			_depth_frames_since_estimate = 0
			_depth_measured_shift = cur_shift
			_start_depth_job(
				best_kf["luma"], cur_luma,
				cur_shift_x - float(best_kf["shift_x"]), cur_shift_y - float(best_kf["shift_y"])
			)
	if not _depth_job.is_empty() and _continue_depth_job():
		_last_depth_sec = now_sec
		depth_map_updated.emit(_depth_map, DEPTH_GRID_COLS, _depth_rows)

	var known_cells := 0
	for conf in _depth_confidence:
		if conf > 0.15:
			known_cells += 1
	_has_depth_map = known_cells >= DEPTH_MIN_CELLS

	# 3. Save a new keyframe when horizontal movement from the latest keyframe is sufficient
	var should_save := _depth_keyframes.is_empty()
	if not should_save:
		var last_kf: Dictionary = _depth_keyframes[_depth_keyframes.size() - 1]
		var dist_x := absf(cur_shift_x - float(last_kf["shift_x"]))
		var dist_y := absf(cur_shift_y - float(last_kf["shift_y"]))
		if dist_x >= DEPTH_MIN_KEYFRAME_SAVE_PX or dist_y >= DEPTH_MIN_KEYFRAME_SAVE_PX * 1.5:
			should_save = true
	if should_save:
		_depth_keyframes.append({
			"luma": cur_luma.duplicate(),
			"yaw": cam_yaw_rad,
			"pitch": cam_pitch_rad,
			"shift_x": cur_shift_x,
			"shift_y": cur_shift_y,
			"time_sec": now_sec,
		})
		while _depth_keyframes.size() > DEPTH_MAX_KEYFRAMES:
			_depth_keyframes.remove_at(0)
		var min_sx := cur_shift_x
		var max_sx := cur_shift_x
		for kf in _depth_keyframes:
			var sx := float(kf["shift_x"])
			min_sx = minf(min_sx, sx)
			max_sx = maxf(max_sx, sx)
		_depth_baseline_span_px = max_sx - min_sx
		_last_keyframe_sec = now_sec
		depth_keyframe_captured.emit(
			_depth_keyframes.size(),
			clampf(_depth_baseline_span_px / DEPTH_MIN_BASELINE_PX, 0.0, 1.0),
			_has_depth_map
		)

	# 4. Vertical edges are detected on demand, see get_vertical_edge_landing_spots()
	_depth_luma = cur_luma
	_vertical_edges_dirty = true


func _find_best_depth_keyframe(cur_shift_x: float, cur_shift_y: float) -> Dictionary:
	var best_kf: Dictionary = {}
	var best_score := 1e18
	for kf in _depth_keyframes:
		var dx := absf(cur_shift_x - float(kf["shift_x"]))
		var dy := absf(cur_shift_y - float(kf["shift_y"]))
		if dx < DEPTH_MIN_BASELINE_PX or dx > DEPTH_MAX_BASELINE_PX:
			continue
		if dy > DEPTH_MAX_VERTICAL_DRIFT_PX:
			continue
		var score := absf(dx - DEPTH_IDEAL_BASELINE_PX) + dy * 0.6
		if score < best_score:
			best_score = score
			best_kf = kf
	return best_kf


## Moves the depth map by whole cells, so that each value stays at the same place in the room.
func _scroll_depth_map(cur_shift: Vector2) -> void:
	var cell := Vector2(float(FLOW_W) / DEPTH_GRID_COLS, float(_depth_h) / _depth_rows)
	var steps := Vector2i(((cur_shift - _depth_map_shift) / cell).round())
	if steps == Vector2i.ZERO:
		return
	_depth_map_shift += Vector2(steps) * cell
	_depth_job_steps += steps
	var old_map := _depth_map.duplicate()
	var old_conf := _depth_confidence.duplicate()
	for gy in range(_depth_rows):
		for gx in range(DEPTH_GRID_COLS):
			var idx := gy * DEPTH_GRID_COLS + gx
			var from_x := gx - steps.x
			var from_y := gy - steps.y
			if from_x < 0 or from_x >= DEPTH_GRID_COLS or from_y < 0 or from_y >= _depth_rows:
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


## Displacement of a block since the keyframe with sub-pixel accuracy (x, y), and how reliable it is
## horizontally (z) and vertically (w). z is 0 if the block can't be matched.
func _match_depth_block(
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
	var min_dy := maxi(base_dy - DEPTH_SEARCH_VERT_PX, by + DEPTH_BLOCK_SIZE + 1 - _depth_h)
	var max_dy := mini(base_dy + DEPTH_SEARCH_VERT_PX, by - 1)
	if base_dx - 2 < min_dx or base_dx + 2 > max_dx or min_dy > max_dy:
		return Vector4.ZERO

	# Without vertical structure, the horizontal motion can't be seen
	var texture := 0
	for y in range(maxi(1, by), mini(_depth_h - 1, by + DEPTH_BLOCK_SIZE)):
		for i in range(y * FLOW_W + maxi(1, bx), y * FLOW_W + mini(FLOW_W - 1, bx + DEPTH_BLOCK_SIZE)):
			var step := cur[i + 1] - cur[i - 1]
			texture += step * step
	if texture < 4.0 * DEPTH_MIN_BLOCK_TEXTURE:
		return Vector4.ZERO

	var best_dx := 0
	var best_dy := 0
	var best_sad := 1 << 30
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
		for dy in range(min_dy, max_dy + 1):
			var sad := 0
			for y in range(DEPTH_BLOCK_SIZE):
				var row := (by + y) * FLOW_W + bx
				var row_kf := row - dy * FLOW_W - dx
				for x in range(y & 1, DEPTH_BLOCK_SIZE, 2):
					sad += absi(cur[row + x] - kf[row_kf + x] - bias)
				if sad >= limit:
					break
			if sad < limit:
				limit = sad
				sad_per_dx[dx - min_dx] = sad
				if sad < best_sad:
					best_sad = sad
					best_dx = dx
					best_dy = dy
	# A minimum at the border of the search range isn't a real minimum
	if best_dx == min_dx or best_dx == max_dx:
		return Vector4.ZERO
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
			or by + ky < 0 or by + ky + DEPTH_BLOCK_SIZE > _depth_h - 1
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
			if py < 1 or py > _depth_h - 2:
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


func _detect_vertical_edge_spots(cur_luma: PackedByteArray, now_sec: float) -> void:
	var candidates: Array[Dictionary] = []
	var cell_w := float(FLOW_W) / float(DEPTH_GRID_COLS)
	var cell_h := float(_depth_h) / float(_depth_rows)

	for gy in range(1, _depth_rows - 1):
		var y0 := maxi(6, int(floor(float(gy) * cell_h)))
		var y1 := mini(_depth_h - 7, int(ceil(float(gy + 1) * cell_h)))
		if y1 <= y0:
			continue
		for gx in range(1, DEPTH_GRID_COLS - 1):
			var x0 := maxi(4, int(floor(float(gx) * cell_w)))
			var x1 := mini(FLOW_W - 5, int(ceil(float(gx + 1) * cell_w)))
			if x1 <= x0:
				continue

			# Find strongest vertical edge column inside this grid cell
			var best_col_x := (x0 + x1) / 2
			var best_edge_score := 0.0
			var best_signed_grad := 0.0
			for x in range(x0, x1):
				var sum_hx := 0.0
				var sum_signed := 0.0
				var sum_vy := 0.0
				var rows := 0
				for y in range(y0, y1):
					var i := y * FLOW_W + x
					var diff_x := float(cur_luma[i + 1]) - float(cur_luma[i - 1])
					var diff_y := float(cur_luma[i + FLOW_W]) - float(cur_luma[i - FLOW_W])
					sum_hx += absf(diff_x)
					sum_signed += diff_x
					sum_vy += absf(diff_y)
					rows += 1
				if rows > 0:
					var mean_hx := sum_hx / float(rows)
					var mean_vy := sum_vy / float(rows)
					# Favor crisp vertical edges (strong horizontal gradient, lower vertical gradient)
					var col_score := mean_hx - 0.35 * mean_vy
					if col_score > best_edge_score:
						best_edge_score = col_score
						best_col_x = x
						best_signed_grad = sum_signed / float(rows)

			# Check horizontal depth discontinuity across neighboring depth blocks
			var idx := gy * DEPTH_GRID_COLS + gx
			var idx_l := gy * DEPTH_GRID_COLS + (gx - 1)
			var idx_r := gy * DEPTH_GRID_COLS + (gx + 1)
			var has_depth := false
			var depth_jump := 0.0
			var est_depth := 0.5
			if _has_depth_map and _depth_map.size() == DEPTH_GRID_COLS * _depth_rows:
				if _depth_confidence[idx] > 0.15:
					est_depth = _depth_map[idx]
					has_depth = true
				if _depth_confidence[idx_l] > 0.15 and _depth_confidence[idx_r] > 0.15:
					depth_jump = absf(_depth_map[idx_r] - _depth_map[idx_l])
					# Anchor landing spot to the nearer (foreground) side of the vertical edge
					est_depth = minf(_depth_map[idx_l], _depth_map[idx_r])
					has_depth = true

			var has_depth_edge := depth_jump >= DEPTH_DISCONTINUITY_THRESHOLD and best_edge_score >= DEPTH_EDGE_MIN_GRADIENT
			if best_edge_score < DEPTH_EDGE_GRAD_THRESHOLD and not has_depth_edge:
				continue

			var combined_score := best_edge_score + (depth_jump * 45.0 if has_depth_edge else 0.0)
			var norm_x := (float(best_col_x) + 0.5) / float(FLOW_W)
			var norm_y := (float(y0 + y1) * 0.5) / float(_depth_h)
			var edge_side := 1.0 if best_signed_grad >= 0.0 else -1.0
			var scale_est := lerpf(1.22, 0.78, clampf(est_depth, 0.0, 1.0))

			candidates.append({
				"screen_uv": Vector2(norm_x, norm_y),
				"depth": clampf(est_depth, 0.0, 1.0),
				"scale": scale_est,
				"edge_strength": combined_score,
				"has_depth": has_depth,
				"edge_side": edge_side,
			})

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["edge_strength"]) > float(b["edge_strength"])
	)

	# Non-maximum suppression so landing spots stay well spaced
	var selected: Array[Dictionary] = []
	for cand in candidates:
		var uv: Vector2 = cand["screen_uv"]
		var too_close := false
		for kept in selected:
			var kept_uv: Vector2 = kept["screen_uv"]
			if uv.distance_to(kept_uv) < 0.14:
				too_close = true
				break
		if not too_close:
			selected.append(cand)
			if selected.size() >= DEPTH_MAX_LANDING_SPOTS:
				break

	_vertical_edge_spots = selected
	_vertical_edge_updated_sec = now_sec
	vertical_edges_updated.emit(_vertical_edge_spots)

