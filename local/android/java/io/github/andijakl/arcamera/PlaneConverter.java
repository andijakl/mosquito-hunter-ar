package io.github.andijakl.arcamera;

import java.nio.ByteBuffer;

/**
 * Copies the image planes of the camera to compact arrays. Depending on the phone, rows have padding
 * at the end, and the two color planes are either separate or share their memory.
 */
final class PlaneConverter {
	private PlaneConverter() {}

	/** Copies a plane with one byte per pixel, without the padding. */
	static void copyPlane(ByteBuffer source, int rowStride, int pixelStride, int width, int height, byte[] target) {
		if (pixelStride == 1 && rowStride == width) {
			source.position(0);
			source.get(target, 0, width * height);
			return;
		}
		byte[] row = new byte[(width - 1) * pixelStride + 1];
		for (int y = 0; y < height; y++) {
			source.position(y * rowStride);
			source.get(row, 0, row.length);
			for (int x = 0, out = y * width; x < width; x++, out++) {
				target[out] = row[x * pixelStride];
			}
		}
	}

	/** Combines both color planes to pairs of Cb and Cr. */
	static void interleave(ByteBuffer cb, int cbRowStride, int cbPixelStride, ByteBuffer cr, int crRowStride,
			int crPixelStride, int width, int height, byte[] target) {
		byte[] cbRow = new byte[(width - 1) * cbPixelStride + 1];
		byte[] crRow = new byte[(width - 1) * crPixelStride + 1];
		int out = 0;
		for (int y = 0; y < height; y++) {
			cb.position(y * cbRowStride);
			cb.get(cbRow, 0, cbRow.length);
			cr.position(y * crRowStride);
			cr.get(crRow, 0, crRow.length);
			for (int x = 0; x < width; x++) {
				target[out++] = cbRow[x * cbPixelStride];
				target[out++] = crRow[x * crPixelStride];
			}
		}
	}

	/** Shrinks a plane by a whole number. Every target pixel is the average of factor x factor pixels. */
	static void shrink(byte[] source, int width, int height, int factor, byte[] target) {
		int targetWidth = width / factor;
		int targetHeight = height / factor;
		int count = factor * factor;
		int[] sums = new int[targetWidth];
		for (int ty = 0; ty < targetHeight; ty++) {
			java.util.Arrays.fill(sums, 0);
			for (int y = ty * factor; y < (ty + 1) * factor; y++) {
				int in = y * width;
				for (int tx = 0; tx < targetWidth; tx++) {
					int sum = 0;
					for (int i = 0; i < factor; i++) {
						sum += source[in++] & 0xFF;
					}
					sums[tx] += sum;
				}
			}
			for (int tx = 0; tx < targetWidth; tx++) {
				target[ty * targetWidth + tx] = (byte) ((sums[tx] + count / 2) / count);
			}
		}
	}

	/** The size with the least distance to 1280x720. 16:9 matches the field of view the game assumes. */
	static int[] chooseSize(int[][] sizes) {
		int[] best = null;
		double bestScore = Double.MAX_VALUE;
		for (int[] size : sizes) {
			int width = size[0];
			int height = size[1];
			if (width % 2 != 0 || height % 2 != 0) {
				continue;
			}
			double score = Math.abs((double) width / height - 16.0 / 9.0) + Math.abs(width - 1280) / 1280.0
					+ (width > 1920 ? 10.0 : 0.0); // Too slow, only if there is nothing else
			if (score < bestScore) {
				bestScore = score;
				best = size;
			}
		}
		return best;
	}
}
