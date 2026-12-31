# Updating to a new Pillowfort version

How to bring a new Pillowfort release into this folder, check our fixes, and build a version that runs outside of Pillowfort. All commands run in WSL, in the project folder.

## Steps

1. **Replace the files.** These belong to Pillowfort and get replaced: `assets`, `scenes`, `scripts`, `pillowfort`, `project.godot`, `LICENSES.txt`. It's best to remove the old folders first, otherwise files that no longer exist in the new version stay behind.

   Everything else is ours, **keep it**, especially `local`, the `pillowfort-prompt*.md` files, `export_presets.cfg`, `docs`, `README.md`, `LICENSE`, `THIRD-PARTY.txt`, and the hidden `.git`, `.github`, `.gitignore` and `.gitattributes`.

   Afterwards, `git status` and `git diff` show what Pillowfort changed. If there are new fonts, add them to `THIRD-PARTY.txt`.

   Check that no personal data gets published. In particular, Pillowfort's credits text contains a personal name (`lic_credits_body` in `scripts/game_state.gd`, German and English), which is replaced with a neutral wording here.

2. **Check the fixes.** This changes nothing:

   ```bash
   python3 local/fixes.py
   ```

   - `OK`: the fix is there, exactly as we wrote it.
   - `OK, extended by Pillowfort`: our code is there, plus additional lines. This is fine.
   - `MISSING`: the fix got lost or was changed.
   - `MANUAL`: Pillowfort changed the surrounding code, so the script can't restore it. Look up the edit in `pillowfort-prompt.md` (`pillowfort-prompt-depth.md` for names starting with "depth", `pillowfort-prompt-ui.md` for "ui") and transfer it by hand.

3. **Only if something is missing, restore it:**

   ```bash
   python3 local/fixes.py --apply
   ```

   The previous scripts are saved in `local/backup`. If Pillowfort extended a function that has to be restored, its additions to this function are lost. Compare with the backup in this case. Also send the matching `pillowfort-prompt*.md` to Pillowfort again (one at a time, together they are too long), so that the next version contains the fixes.

4. **Build.** The first run downloads the Godot version given in `project.godot` to `~/.cache/mosquito-hunter-build`:

   ```bash
   ./local/build_web.sh
   ```

5. **Start the web server and test** at http://localhost:8060 in Chrome or Edge on Windows:

   ```bash
   python3 -m http.server 8060 --bind 127.0.0.1 --directory build/web
   ```

   If the old version still shows up, reload with Ctrl+F5.

6. **Publish.** Commit and push to `main`. GitHub Actions then builds the game again and updates the GitHub Pages site, which takes a few minutes. The build stops if a fix is missing, and the previous version stays online:

   ```bash
   git add -A && git commit -m "Update to new Pillowfort version" && git push
   ```

7. **Android app** (optional): see [ANDROID.md](ANDROID.md). The build script checks whether the app still fits the new version.

## What to test

- Allow the camera: the live image appears. With the depth display turned on in the settings, the badge at the bottom left says "LIVE-KAMERA AKTIV".
- Pan slowly: mosquitos stay attached to the room and don't move along with the camera.
- Pan quickly and return to the start: mosquitos are roughly where they were before.
- Depth display: move the phone sideways in front of a near object. It turns red or yellow, the background blue. If you only turn on the spot, the badge asks for sideways movement.
- Cover the camera: a readable notice appears below the top bar, and disappears when the camera is free again.
- Finish a round: the camera light turns off.
- Reload, start a round, and only answer the permission prompt after the round is over: the camera light must not stay on.
- Change the difficulty and play a round, then reload: the difficulty and your score are still there.
- Phone (needs HTTPS): portrait and landscape, no stuttering.

## Which fixes, and why

The exact code is in `pillowfort-prompt.md`, for the depth estimation in `pillowfort-prompt-depth.md` (it builds on the depth estimation that Pillowfort has since 2026-12-28), and for the user interface in `pillowfort-prompt-ui.md`. The script reads it from there, so new fixes to these functions also need to be changed in these files.

| Fix | Without it | Edits |
|---|---|---|
| Motion is measured against a reference frame, refined over the entire image, without aliasing | Slow camera movement is lost, mosquitos drift | B, C, E, F, M |
| Motion is scaled to the visible part of the camera image (`game_arena.gd`) | Mosquitos slide relative to the image, especially in portrait format | section 1 |
| Late or duplicate camera streams are stopped | Camera stays on after the round | D, G, H, I, J, L |
| Error message for embedded pages | "Permission denied", although the page is blocked by its iframe | K |
| Depth estimation: square blocks in portrait format, near and far in the right order, turning the camera isn't mistaken for parallax, computing time spread over several frames. The depth display only colors measured cells | Mosquitos get the wrong size at edges, edges are rated by random values, stuttering | `pillowfort-prompt-depth.md` |
| "Too dark" notice has a proper width, also on phones and in the tutorial | The text covers the crosshair, with one letter per line | `pillowfort-prompt-ui.md` |
| Settings button at the top right of the title screen lies above the scroll area | The button does nothing | `pillowfort-prompt-ui.md` |
| Note in the code to keep the logic | Pillowfort might rewrite it | A |
| `export_presets.cfg` with `include_filter="*.json"` | No web export; without the filter, the mosquito animations are missing | - |

## How well the depth estimation works

Measured on 2026-12-31 with four phone videos in portrait format (moving like when playing, sideways past a near object, turning on the spot). The true distances come from a 3D reconstruction of the scene with COLMAP. The videos are private and not part of the repository.

| | Before | Now |
|---|---|---|
| Near and far in the right order | 74 % | 91 % |
| Only cells at the same height in the image (guessing: 50 %) | 68 % | 81 % |
| Frames with false depth, if the phone only turns | 29 % | 0.1 % |
| Part of the visible image with a depth value | 46 % | 52 % |
| Landing spots with a measured depth jump that are at a real one (without a measured jump) | 23 % (29 %) | 28 % (16 %) |

- Simply assuming that lower parts of the image are closer is right in 94 % of the cases in these outdoor scenes. The second row is therefore the more meaningful one.
- The turn-only test combines real images (a panorama from the videos) with the real hand rotations, but without any change of position.
- Depth is a hint for landing spots, not a guarantee: overall, about a third of the best spots are at a real depth step, as before. The others are visible edges, such as window frames.
- The videos have a field of view of 62 degrees along the long side, the game assumes 76. This hardly affects the depth, but one full turn of the phone in portrait format is about two turns in the game.

## Saving scores and settings

The game saves through a JavaScript object that Pillowfort provides (`pillowfortGodotBridge`). Outside of Pillowfort, `local/pillowfort_bridge.js` provides the same object and keeps the data in the local storage of the browser. `local/build_web.sh` adds it to the web page; it is not included if you export directly from the Godot editor.

No game code is changed for this, so Pillowfort updates can't overwrite it. `local/fixes.py` reports if a new version uses functions that our file doesn't provide yet.

Data is stored per browser and web address. Scores from `localhost` and from Pillowfort don't show up on your web space. Clearing the browser data deletes them.

## Why the camera doesn't work inside Pillowfort

This is not a bug in the game. The browser blocks the camera if the surrounding page doesn't allow it: the iframe needs `allow="camera"`, and with a `sandbox` attribute also `allow-same-origin`. Opened directly in a tab, the game works. Outside of `localhost`, it needs HTTPS.

## Known limitations outside of Pillowfort

- Depth is relative (nearer or farther) and coarse, with 8x14 square blocks in portrait format (8x6 in landscape). It needs textured surfaces and a sideways movement of the camera.
- Two images alone don't reveal the direction of the movement. The code assumes that the camera moves to the side it turns to, as with a phone held in front of the body. If you walk around an object while keeping it in view, near and far can be swapped.

## History

| Release | Result |
|---|---|
| 2026-12-23 | First version, all fixes created |
| 2026-12-25 | Added saving outside of Pillowfort. All fixes still included, nothing to restore. New: tutorial, difficulty levels, eggs, AR depth scan |
| 2026-12-27 | All previous fixes still included. Depth estimation corrected (`pillowfort-prompt-depth.md`). New: depth display setting, paranoia also in other modes, music per difficulty |
| 2026-12-28 | Motion and depth fixes taken over by Pillowfort without changes. New: pause menu, "too dark" notice (layout corrected, `pillowfort-prompt-ui.md`), on-screen keyboard for the player name, splash screen. Also fixed: settings button at the top right |
| 2026-12-28, second release | All fixes taken over by Pillowfort, nothing to restore. New: buzzing sounds of the mosquitos, improved hit sounds. Android app added (`ANDROID.md`) |
| 2026-12-29 | All fixes still included, nothing to restore. New: easier difficulty levels, licenses and credits screen (name replaced with a neutral wording). Android app adapted to the changed settings screen |
| 2026-12-31 | No new Pillowfort version. Depth estimation improved for portrait format with real videos (new `pillowfort-prompt-depth.md`), clearer depth display |
