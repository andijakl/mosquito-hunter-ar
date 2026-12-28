extends CameraFeedController
## Live camera of the Android app, through our own plugin (ArCameraPlugin.java) instead of the browser.
##
## Only the source of the images is replaced. The motion and depth estimation is inherited, so
## improvements in camera_feed_controller.gd also apply to the app.
##
## The game draws every camera image in full resolution. The motion estimation gets a small grayscale
## copy of the same image, about 20 times per second.

const PERMISSION := "android.permission.CAMERA"
const DISPLAY_RECT := ^"../BackdropLayer/CameraFeedRect"
const FIRST_FRAME_TIMEOUT_MS := 12000
const MAX_FRAME_AGE_SEC := 0.25 # Longer gaps can't be bridged by the motion estimation

# Same values as in ArCameraPlugin.java
const STATE_NO_CAMERA := 2
const STATE_IN_USE := 3
const STATE_ERROR := 4

var _plugin: Object
var _material: ShaderMaterial
var _y_texture: ImageTexture
var _cbcr_texture: ImageTexture
var _luma_image: Image
var _rotation: int = -1
var _last_frame_ms: int = 0


func request_camera() -> void:
	if is_requesting or is_camera_active:
		return
	is_requesting = true
	camera_status_changed.emit(false, "KAMERA STARTET...")
	if PERMISSION in OS.get_granted_permissions():
		_open_camera.call_deferred()
		return
	var tree := get_tree()
	if not tree.on_request_permissions_result.is_connected(_on_permission_result):
		tree.on_request_permissions_result.connect(_on_permission_result, CONNECT_DEFERRED)
	OS.request_permission("CAMERA")


func _on_permission_result(permission: String, granted: bool) -> void:
	if permission != PERMISSION or not is_requesting:
		return # Not our request, or the round ended in the meantime
	if granted:
		_open_camera()
	else:
		_fail_camera("Kamera-Zugriff verweigert – Zimmer-Modus aktiv.")


func _open_camera() -> void:
	if not is_requesting or not is_inside_tree():
		return
	if _plugin == null and Engine.has_singleton("ArCamera"):
		_plugin = Engine.get_singleton("ArCamera")
	if _plugin == null:
		_fail_camera("Kamera nicht verfügbar – Zimmer-Modus aktiv.")
		return
	_ref_luma.clear()
	_pending_dyaw = 0.0
	_pending_dpitch = 0.0
	_reset_depth_state()
	_reset_brightness_state()
	_luma_image = null
	_rotation = -1
	_last_frame_ms = Time.get_ticks_msec()
	has_live_frame = false
	is_requesting = false
	is_camera_active = true
	_plugin.open()
	GameState.prefer_ar_camera = true
	camera_status_changed.emit(true, "LIVE-KAMERA AKTIV")


func _process(delta: float) -> void:
	if is_camera_active:
		_fetch_frame()
	super(delta)


func _fetch_frame() -> void:
	match int(_plugin.getState()):
		STATE_NO_CAMERA:
			_fail_camera("Keine Kamera gefunden – Zimmer-Modus aktiv.")
			return
		STATE_IN_USE:
			_fail_camera("Kamera bereits in Benutzung – Zimmer-Modus aktiv.")
			return
		STATE_ERROR:
			_fail_camera("Kamera nicht verfügbar – Zimmer-Modus aktiv.")
			return
	var now := Time.get_ticks_msec()
	var frame: Dictionary = _plugin.getFrame()
	if frame.is_empty():
		if not has_live_frame and now - _last_frame_ms > FIRST_FRAME_TIMEOUT_MS:
			_fail_camera("Kamera nicht verfügbar – Zimmer-Modus aktiv.")
		return
	if now - _last_frame_ms > MAX_FRAME_AGE_SEC * 1000.0 or int(frame.rotation) != _rotation:
		# After switching apps or turning the phone, the previous image can't be compared
		_ref_luma.clear()
		_reset_depth_state()
	_last_frame_ms = now
	_rotation = int(frame.rotation)

	_luma_image = Image.create_from_data(frame.small_width, frame.small_height, false, Image.FORMAT_L8, frame.small)
	match _rotation:
		90:
			_luma_image.rotate_90(CLOCKWISE)
		180:
			_luma_image.rotate_180()
		270:
			_luma_image.rotate_90(COUNTERCLOCKWISE)
	_show_frame(frame)


func _show_frame(frame: Dictionary) -> void:
	var w := int(frame.width)
	var h := int(frame.height)
	_y_texture = _update_texture(_y_texture, Image.create_from_data(w, h, false, Image.FORMAT_R8, frame.y))
	@warning_ignore("integer_division")
	_cbcr_texture = _update_texture(
		_cbcr_texture, Image.create_from_data(w / 2, h / 2, false, Image.FORMAT_RG8, frame.cbcr)
	)
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://android_port/camera_image.gdshader")
	_material.set_shader_parameter("y_texture", _y_texture)
	_material.set_shader_parameter("cbcr_texture", _cbcr_texture)
	@warning_ignore("integer_division")
	_material.set_shader_parameter("quarter_turns", _rotation / 90)

	# The game uses the texture to determine the aspect ratio and position. The material then draws the
	# camera image in full resolution instead.
	if _frame_texture == null or Vector2i(_frame_texture.get_size()) != _luma_image.get_size():
		_frame_texture = ImageTexture.create_from_image(_luma_image)
	(get_node(DISPLAY_RECT) as TextureRect).material = _material
	has_live_frame = true
	camera_frame_updated.emit(_frame_texture)


static func _update_texture(texture: ImageTexture, image: Image) -> ImageTexture:
	if texture == null or Vector2i(texture.get_size()) != image.get_size():
		return ImageTexture.create_from_image(image)
	texture.update(image)
	return texture


## Called by the base class about 20 times per second.
func _capture_video_frame() -> void:
	if _luma_image == null:
		return
	var img := _luma_image
	_luma_image = null # Every image is only analyzed once
	_process_optical_flow(img)
	_process_depth_estimation(img)


## Called by the base class when the camera is stopped or failed.
func _cleanup_stream_only() -> void:
	_luma_image = null
	if _plugin != null:
		_plugin.close()
