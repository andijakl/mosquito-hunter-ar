package io.github.andijakl.arcamera;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.content.Context;
import android.graphics.ImageFormat;
import android.hardware.camera2.CameraCaptureSession;
import android.hardware.camera2.CameraCharacteristics;
import android.hardware.camera2.CameraDevice;
import android.hardware.camera2.CameraManager;
import android.hardware.camera2.CaptureRequest;
import android.hardware.camera2.params.StreamConfigurationMap;
import android.media.Image;
import android.media.ImageReader;
import android.os.Handler;
import android.os.HandlerThread;
import android.util.Log;
import android.util.Size;
import android.view.Surface;

import androidx.annotation.NonNull;

import org.godotengine.godot.Dictionary;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Collections;

/**
 * Delivers the live images of the back camera to the game, see android_camera.gd.
 *
 * Godot 4.5 has its own camera support, but on Android it can crash, because an image may be
 * overwritten while it is drawn. Also, the colors are wrong on phones with separate color planes.
 *
 * Everything related to the camera runs on one background thread. The game asks for the latest image
 * whenever it is ready for it. Android takes the camera away from apps in the background, so it is
 * closed and opened again when the user switches between apps.
 */
public class ArCameraPlugin extends GodotPlugin {
	private static final String TAG = "ArCamera";

	// Same values as in android_camera.gd
	private static final int STATE_CLOSED = 0;
	private static final int STATE_ACTIVE = 1;
	private static final int STATE_NO_CAMERA = 2;
	private static final int STATE_IN_USE = 3;
	private static final int STATE_ERROR = 4;

	private static final int ANALYSIS_WIDTH = 320;

	private static final class Frame {
		int width;
		int height;
		int smallWidth;
		int smallHeight;
		int rotation;
		byte[] y = new byte[0];
		byte[] cbcr = new byte[0];
		byte[] small = new byte[0];

		void setSize(int newWidth, int newHeight) {
			int factor = Math.max(1, Math.round(newWidth / (float) ANALYSIS_WIDTH));
			if (width != newWidth || height != newHeight) {
				width = newWidth;
				height = newHeight;
				smallWidth = newWidth / factor;
				smallHeight = newHeight / factor;
				y = new byte[width * height];
				cbcr = new byte[(width / 2) * (height / 2) * 2];
				small = new byte[smallWidth * smallHeight];
			}
		}
	}

	private final Object frameLock = new Object();
	private Frame writeFrame = new Frame(); // Only used by the camera thread
	private Frame readyFrame = new Frame(); // Guarded by frameLock
	private Frame readFrame = new Frame(); // Only used by the game
	private boolean hasNewFrame = false; // Guarded by frameLock

	private volatile int state = STATE_CLOSED;
	private volatile boolean isWanted = false; // The game wants to have images
	private volatile boolean isPaused = false; // The app is in the background

	// Only used by the camera thread
	private HandlerThread thread;
	private Handler handler;
	private CameraDevice device;
	private CameraCaptureSession session;
	private ImageReader reader;
	private boolean isOpening = false;
	private int sensorOrientation = 90;
	private boolean isFrontCamera = false;

	public ArCameraPlugin(Godot godot) {
		super(godot);
	}

	@NonNull
	@Override
	public String getPluginName() {
		return "ArCamera";
	}

	/** Starts the camera in the background. The permission has to be granted already. */
	@UsedByGodot
	public void open() {
		isWanted = true;
		state = STATE_ACTIVE;
		synchronized (frameLock) {
			hasNewFrame = false;
		}
		getHandler().post(this::openDevice);
	}

	@UsedByGodot
	public void close() {
		isWanted = false;
		state = STATE_CLOSED;
		getHandler().post(this::closeDevice);
	}

	@UsedByGodot
	public int getState() {
		return state;
	}

	/** Returns the latest image, or an empty dictionary if there is no new one. */
	@UsedByGodot
	public Dictionary getFrame() {
		Dictionary result = new Dictionary();
		synchronized (frameLock) {
			if (!hasNewFrame || !isWanted) {
				return result;
			}
			hasNewFrame = false;
			Frame frame = readyFrame;
			readyFrame = readFrame;
			readFrame = frame;
		}
		result.put("width", readFrame.width);
		result.put("height", readFrame.height);
		result.put("small_width", readFrame.smallWidth);
		result.put("small_height", readFrame.smallHeight);
		result.put("rotation", readFrame.rotation);
		result.put("y", readFrame.y);
		result.put("cbcr", readFrame.cbcr);
		result.put("small", readFrame.small);
		return result;
	}

	@Override
	public void onMainPause() {
		isPaused = true;
		if (handler != null) {
			handler.post(this::closeDevice);
		}
	}

	@Override
	public void onMainResume() {
		isPaused = false;
		if (isWanted) {
			state = STATE_ACTIVE;
			getHandler().post(this::openDevice);
		}
	}

	@Override
	public void onMainDestroy() {
		isWanted = false;
		synchronized (this) {
			if (thread != null) {
				handler.post(this::closeDevice);
				thread.quitSafely();
				thread = null;
				handler = null;
			}
		}
	}

	private synchronized Handler getHandler() {
		if (thread == null) {
			thread = new HandlerThread("ArCamera");
			thread.start();
			handler = new Handler(thread.getLooper());
		}
		return handler;
	}

	private void fail(int newState, String message, Throwable error) {
		Log.w(TAG, message, error);
		closeDevice();
		if (isWanted) {
			state = newState;
		}
	}

	// The game only calls open() after it has received the permission. If the user withdraws it later,
	// openCamera() throws an exception, which is handled.
	@SuppressLint("MissingPermission")
	private void openDevice() {
		if (!isWanted || isPaused || isOpening || device != null) {
			return;
		}
		Activity activity = getActivity();
		if (activity == null) {
			return;
		}
		try {
			CameraManager manager = (CameraManager) activity.getSystemService(Context.CAMERA_SERVICE);
			String id = chooseCamera(manager);
			if (id == null) {
				fail(STATE_NO_CAMERA, "No camera found", null);
				return;
			}
			CameraCharacteristics info = manager.getCameraCharacteristics(id);
			Integer orientation = info.get(CameraCharacteristics.SENSOR_ORIENTATION);
			Integer facing = info.get(CameraCharacteristics.LENS_FACING);
			sensorOrientation = orientation != null ? orientation : 90;
			isFrontCamera = facing != null && facing == CameraCharacteristics.LENS_FACING_FRONT;

			StreamConfigurationMap map = info.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP);
			Size[] sizes = map != null ? map.getOutputSizes(ImageFormat.YUV_420_888) : null;
			int[][] candidates = new int[sizes != null ? sizes.length : 0][];
			for (int i = 0; i < candidates.length; i++) {
				candidates[i] = new int[] {sizes[i].getWidth(), sizes[i].getHeight()};
			}
			int[] size = PlaneConverter.chooseSize(candidates);
			if (size == null) {
				fail(STATE_ERROR, "No usable image size", null);
				return;
			}
			reader = ImageReader.newInstance(size[0], size[1], ImageFormat.YUV_420_888, 3);
			reader.setOnImageAvailableListener(this::onImage, handler);
			isOpening = true;
			manager.openCamera(id, new DeviceCallback(), handler);
		} catch (Exception e) {
			isOpening = false;
			fail(STATE_ERROR, "Could not open the camera", e);
		}
	}

	private static String chooseCamera(CameraManager manager) throws Exception {
		String[] ids = manager.getCameraIdList();
		for (String id : ids) { // The first one on the back is the main camera
			Integer facing = manager.getCameraCharacteristics(id).get(CameraCharacteristics.LENS_FACING);
			if (facing != null && facing == CameraCharacteristics.LENS_FACING_BACK) {
				return id;
			}
		}
		return ids.length > 0 ? ids[0] : null;
	}

	private final class DeviceCallback extends CameraDevice.StateCallback {
		@Override
		public void onOpened(@NonNull CameraDevice camera) {
			isOpening = false;
			device = camera;
			if (!isWanted || isPaused || reader == null) {
				closeDevice(); // The round ended or the app was left in the meantime
				return;
			}
			startSession(camera);
		}

		@Override
		public void onDisconnected(@NonNull CameraDevice camera) {
			handleLoss(camera, STATE_IN_USE, "Another app uses the camera");
		}

		@Override
		public void onError(@NonNull CameraDevice camera, int error) {
			boolean inUse = error == ERROR_CAMERA_IN_USE || error == ERROR_MAX_CAMERAS_IN_USE;
			handleLoss(camera, inUse ? STATE_IN_USE : STATE_ERROR, "Camera error " + error);
		}

		private void handleLoss(CameraDevice camera, int newState, String message) {
			isOpening = false;
			if (device != null && device != camera) {
				camera.close(); // Belongs to an earlier session
				return;
			}
			device = camera;
			if (isPaused) {
				closeDevice(); // Expected, it is opened again when the user returns
			} else {
				fail(newState, message, null);
			}
		}
	}

	@SuppressWarnings("deprecation") // The replacement needs Android 9
	private void startSession(CameraDevice camera) {
		try {
			Surface surface = reader.getSurface();
			CaptureRequest.Builder request = camera.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW);
			request.addTarget(surface);
			request.set(CaptureRequest.CONTROL_AF_MODE, CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_VIDEO);
			camera.createCaptureSession(Collections.singletonList(surface), new CameraCaptureSession.StateCallback() {
				@Override
				public void onConfigured(@NonNull CameraCaptureSession newSession) {
					if (device != camera) {
						return;
					}
					session = newSession;
					try {
						newSession.setRepeatingRequest(request.build(), null, handler);
					} catch (Exception e) {
						fail(STATE_ERROR, "Could not start the camera", e);
					}
				}

				@Override
				public void onConfigureFailed(@NonNull CameraCaptureSession newSession) {
					if (device == camera) {
						fail(STATE_ERROR, "Could not configure the camera", null);
					}
				}
			}, handler);
		} catch (Exception e) {
			fail(STATE_ERROR, "Could not start the camera", e);
		}
	}

	private void closeDevice() {
		if (isOpening) {
			return; // onOpened() closes it
		}
		session = null; // Closed together with the device
		if (device != null) {
			device.close();
			device = null;
		}
		if (reader != null) {
			reader.close();
			reader = null;
		}
	}

	private void onImage(ImageReader source) {
		if (source != reader) {
			return;
		}
		try (Image image = source.acquireLatestImage()) {
			if (image == null || !isWanted) {
				return;
			}
			Image.Plane[] planes = image.getPlanes();
			Frame frame = writeFrame;
			frame.setSize(image.getWidth(), image.getHeight());
			PlaneConverter.copyPlane(planes[0].getBuffer(), planes[0].getRowStride(), planes[0].getPixelStride(),
					frame.width, frame.height, frame.y);
			PlaneConverter.interleave(planes[1].getBuffer(), planes[1].getRowStride(), planes[1].getPixelStride(),
					planes[2].getBuffer(), planes[2].getRowStride(), planes[2].getPixelStride(),
					frame.width / 2, frame.height / 2, frame.cbcr);
			PlaneConverter.shrink(frame.y, frame.width, frame.height, frame.width / frame.smallWidth, frame.small);
			frame.rotation = getImageRotation();
			synchronized (frameLock) {
				writeFrame = readyFrame;
				readyFrame = frame;
				hasNewFrame = true;
			}
		} catch (RuntimeException e) {
			Log.w(TAG, "Skipped an image", e); // For example, if the camera is closed at the same time
		}
	}

	/** Clockwise rotation in degrees that turns the image upright on the screen. */
	@SuppressWarnings("deprecation") // The replacement needs Android 11
	private int getImageRotation() {
		Activity activity = getActivity();
		int display = 0;
		if (activity != null) {
			switch (activity.getWindowManager().getDefaultDisplay().getRotation()) {
				case Surface.ROTATION_90: display = 90; break;
				case Surface.ROTATION_180: display = 180; break;
				case Surface.ROTATION_270: display = 270; break;
				default: break;
			}
		}
		return (sensorOrientation + (isFrontCamera ? display : 360 - display)) % 360;
	}
}
