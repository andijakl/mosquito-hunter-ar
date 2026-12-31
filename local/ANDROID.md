# Android app and Google Play

The app is built from the same files as the web version. `local/build_android.sh` makes a temporary copy, replaces the parts that need a browser, and exports it. Nothing in the project itself changes, so new Pillowfort versions can still be dropped in as described in [UPDATE.md](UPDATE.md).

## What is different in the app

| Part | Browser | App |
|---|---|---|
| Camera | JavaScript | `android/java/.../ArCameraPlugin.java`, a small Godot plugin for Android's Camera2 API, and `android/port/android_camera.gd`. Motion and depth estimation are inherited from the game |
| Display of the camera image | At most 384 pixels wide | `android/port/camera_image.gdshader`, up to 1280x720 |
| Scores and settings | Browser storage | `android/port/storage.gd`, a file on the phone |
| Back button, pause when switching apps, link to the privacy policy | - | `android/port/android_app.gd` |
| Name, permissions, Android versions | - | `android/export_preset.cfg` |
| Changes to project files | - | `android/prepare.py`, also checks that the parts above still fit the game |

### Why not Godot's own camera support?

Godot 4.5 has a `CameraServer` for Android. It was tried first and has two problems in version 4.5.2: the app can crash, because the camera thread overwrites an image while it is drawn, and the colors are wrong on devices with separate color planes. Both are in the engine and can't be solved in the game. If a later Godot version solves them, the plugin can be replaced; only `android_camera.gd` uses it.

## Requirements

Linux, or WSL on Windows, on a 64-bit Intel or AMD processor, with `python3`, `curl` and `unzip`. Android Studio and an installed Godot are not needed.

The first build downloads everything else to `~/.cache/mosquito-hunter-build` (about 3 GB on the disk), later builds reuse it:

| Tool | Version | Where it is set |
|---|---|---|
| Godot and its Android build template | As in `project.godot`, currently 4.5.2 | `project.godot` |
| Java (Temurin) | 17 | `build_android.sh` |
| Android SDK | Platform 36, build tools 35.0.1 | `COMPILE_SDK`, `BUILD_TOOLS` in `build_android.sh` |
| Oldest and targeted Android version | 7 (API level 24), 16 (API level 36) | `android/export_preset.cfg` |

This accepts the [license of the Android SDK](https://developer.android.com/studio/terms) for you.

## New version, step by step

1. Bring in the Pillowfort version, following steps 1 to 5 in [UPDATE.md](UPDATE.md).
2. Increase the version in `local/android/version.txt`. Google Play accepts every version only once.
3. Build the test version and install it on a phone, see below:

   ```bash
   ./local/build_android.sh apk
   ```

4. Build the version for Google Play:

   ```bash
   ./local/build_android.sh aab
   ```

5. Upload `build/android/mosquito-hunter-ar-<version>.aab` in the Play Console.

If the build stops with "The Android version doesn't fit this Pillowfort version yet", Pillowfort renamed or removed something that the app uses. The message lists what is missing. Adapt the files in `local/android/port`, then the check in `prepare.py`.

## What the build script does

`build_android.sh` runs these steps. All changes happen in a temporary folder that is deleted afterwards.

1. Checks with `fixes.py` that our fixes are in the game, and stops if one is missing.
2. Downloads missing tools and compares their checksums.
3. Copies the project, then `android/prepare.py` replaces the camera and storage code, adds `android_app.gd`, and creates the export settings with the version from `version.txt`. Version 1.2.3 becomes version code 10203.
4. Unpacks Godot's Android template, sets the Android version, adds the camera plugin and changes the manifest: the camera is optional, the plugin is registered, the new back navigation is off.
5. Imports the assets and exports the app with Godot, which runs Gradle.
6. Copies the result to `build/android`. The `apk` is signed with a test key that is created automatically, the `aab` with your upload key.

If the export fails, the complete log is in `build/android.log`.

## Install the test version on a phone

Copy the `.apk` file from `build/android` to the phone and open it there. Android asks for permission to install apps from this source.

The test version is signed with a different key than the one from Google Play. Uninstall one before installing the other.

What to test, in addition to the list in [UPDATE.md](UPDATE.md):

- First start: the permission dialog appears, the live image starts afterwards. Refuse it once: the game continues in the virtual room.
- The camera image is upright and not distorted, in portrait and in both landscape directions. Colors are right (no blue faces).
- Switch to another app during a round and return: the game is paused, the camera image comes back.
- Play several rounds in a row: the camera starts every time.
- Back button: pauses the round, returns from the settings, closes the app on the title screen.
- Close the app completely and start it again: scores and settings are still there.

## Upload key, once

```bash
./local/android_key.sh
```

This creates a key and its password in `~/.android-keys/mosquito-hunter`, outside of the project. **Make a backup.** Never commit it. Google signs the final app with its own key (Play App Signing), so a lost upload key can be reset by Google, but this takes time.

## First release on Google Play

1. **Decide the package name.** It is `io.github.andijakl.mosquitohunter` in `android/export_preset.cfg` and can never be changed after the first upload.
2. **Create a developer account** in the [Play Console](https://play.google.com/console), US$25 once.
   - Personal account: if created after November 13, 2023, a [closed test](https://support.google.com/googleplay/android-developer/answer/14151465) with at least 12 testers for 14 days without interruption is required before the release.
   - Organization account: needs a D-U-N-S number. The rule about the 12 testers only mentions personal accounts.
   - Google shows some of the developer's contact data publicly. Check what is displayed before you publish.
3. **Publish the privacy policy.** It is in `docs/privacy.html` and goes online at https://andijakl.github.io/mosquito-hunter-ar/privacy.html with the next push to `main`. It has to be online before the review.
4. **Create the app** in the Play Console: game, free, default language German. Accept Play App Signing.
5. **Fill in "App content":**

   | Form | Answer for this version |
   |---|---|
   | Privacy policy | The address above |
   | Ads | No ads |
   | App access | Everything is available without login |
   | Data safety | No data collected, no data shared. The camera image is only processed on the device, which [doesn't count as collecting](https://support.google.com/googleplay/android-developer/answer/10787469) |
   | Content rating | Fill in the questionnaire: cartoon insects are shot with a cannon |
   | Target audience | Your decision. If children under 13 are included, the additional rules of the Families policy apply |

6. **Store listing:** texts and graphics are in `local/android/store`. Take at least 2 screenshots on a real phone, 4 or more with at least 1080 pixels are recommended.
7. **Upload the `.aab`** to the internal test first. It's available within a short time to testers you choose. Continue with the closed test, then apply for production.

Please check the current forms in the Play Console, Google changes them regularly. The requirements above are from December 2026.

## Google Play requirements covered by the build

- App bundle (`.aab`) with 64-bit code
- Targets Android 16 (API level 36), [required](https://developer.android.com/google/play/requirements/target-sdk) since August 31, 2026
- Only permission: camera. No internet access, no advertising ID
- Runs on Android 7 or newer

## Known limitations

- On Android 16, the back button only works because `build_android.sh` switches off the new back navigation (`enableOnBackInvokedCallback`). Google calls this a temporary solution. When changing to a newer Godot version, check if it is still needed.
- The game assumes a horizontal field of view of 76 degrees, like in the browser. Mosquitos stay attached to the image in any case, but a full turn may not match exactly.
- Depth is relative and coarse, with 8 x 14 square cells in portrait format. The depth display only colors cells with a measurement, so parts of the image stay empty, especially plain walls, sky, and the side the camera turns to. Results with real videos are in [UPDATE.md](UPDATE.md#how-well-the-depth-estimation-works).
