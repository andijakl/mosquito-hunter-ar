# Mücken-Jäger AR

An augmented reality mosquito hunt that runs directly in the browser of your phone. Mosquitos fly through your living room: move the phone to aim, tap to shoot.

**[▶ Play now](https://andijakl.github.io/mosquito-hunter-ar/)**: open it on your phone and allow the camera. No installation needed.

| Phone | Desktop |
|---|---|
| <img src="docs/screenshot-phone.jpg" alt="Portrait view with crosshair and cannon on top of the camera image" height="320"> | <img src="docs/screenshot-desktop.jpg" alt="Landscape view with a mosquito and its eggs on top of the camera image" height="320"> |

*Screenshots with a simulated camera image.*

The game is inspired by *Mozzies*, the mosquito hunt on the Siemens SX1 from 2003, one of the first augmented reality games on a mobile phone.

I was part of the team that developed its successor, *Mozzies New Generation* (Mozzies NG). As far as I remember, it was pre-installed on the Siemens SXG75 and the BenQ-Siemens E81 and EF81. This project brings the idea back with today's web technologies.

## How to play

| | Aim | Shoot |
|---|---|---|
| **Phone with camera** | Move the phone | Tap |
| **Phone without camera** | Swipe | Tap, or tap with a second finger |
| **Desktop** | Mouse, arrow keys or WASD | Click or space |

- **Easy, normal, hard:** collect as many points as possible in 60 seconds. Missed shots cost points.
- **Time attack:** catch 15 mosquitos as fast as you can. The more you shoot, the more nervous they get.
- **Four types:** regular (100 points), fast ones with goggles (200), armored ones that take two hits (300), and the rare golden queen (500).
- **Eggs (with camera):** mosquitos lay eggs along edges they find in your room. Shoot the eggs before they hatch.

The game starts in German. You can switch to English in the settings (*Einstellungen*).

### If the camera doesn't start

- Open the game directly in the browser, not inside another app or an embedded page.
- Check that the browser is allowed to use the camera for this page.
- Without a camera, you can still play in a virtual room.

## Privacy

The camera image is only processed on your device. It is not stored or uploaded. High scores and settings are saved in your browser. Details: [privacy policy](https://andijakl.github.io/mosquito-hunter-ar/privacy.html).

## How it works

The game is made with [Godot](https://godotengine.org) 4.5 and exported to WebAssembly. It gets the camera image from the browser and estimates the movement of the phone only from this image, without motion sensors:

1. Each camera frame is scaled down to 64x48 grayscale pixels.
2. Block matching finds the rough shift compared to a reference frame, also for fast movement.
3. A least-squares fit over the entire image (Lucas-Kanade) refines it to fractions of a pixel. It compensates for exposure changes and ignores objects that move on their own.
4. The shift is converted to a rotation, so that the mosquitos stay attached to the room.

It also estimates depth, to find edges of objects where mosquitos can land:

1. The current image is compared to an earlier one from a history of up to six images. For each of 8x14 square blocks (portrait format, fewer in landscape), the game measures how far it moved.
2. Turning the phone moves the entire image. This common motion is removed. What remains is the parallax: near objects move more than far ones. If you only turn on the spot and the camera doesn't change its position, there is no parallax and therefore no depth.
3. Mosquitos prefer visible vertical edges where the depth changes. Without depth, they use the strongest visible edges.

The result is a rough relative depth (nearer or farther), not a distance in meters. To see it, turn on the depth display in the settings.

The code is in [`scripts/camera_feed_controller.gd`](scripts/camera_feed_controller.gd). As only rotation is tracked, mosquitos may drift if you walk around.

## Build it yourself

On Linux or WSL, with Python 3 and curl:

```bash
./local/build_web.sh
python3 -m http.server 8060 --bind 127.0.0.1 --directory build/web
```

Then open http://localhost:8060. The script downloads the matching Godot version on first use. Browsers only allow the camera on `localhost` and HTTPS pages.

To edit the game, open the folder in Godot 4.5.2. Every push to the `main` branch is published to GitHub Pages automatically.

### Android app

The same project can also be built as an Android app, which uses the native camera instead of the browser:

```bash
./local/build_android.sh apk
```

[`local/ANDROID.md`](local/ANDROID.md) describes how it works, how to install it, and what is needed for a release on Google Play.

### Updates

The game was created with Google Pillowfort. [`local/UPDATE.md`](local/UPDATE.md) describes how to bring in a new version from there without losing the changes made in this repository.

## License

[MIT](LICENSE), except for the parts below:

- Fonts (Bangers, Varela Round, Noto Sans, Noto Sans Symbols 2, Noto Emoji): [SIL Open Font License 1.1](assets/fonts/OFL.txt), copyright notices in [THIRD-PARTY.txt](THIRD-PARTY.txt)
- Godot Engine, part of the web version and the Android app: MIT, see [LICENSES.txt](LICENSES.txt) and [godotengine.org/license](https://godotengine.org/license/)

Code, graphics and audio were largely generated with AI. The MIT license applies to the extent that they are protected by copyright.

This is an independent fan project. It contains no code or graphics of the original game and is not affiliated with or endorsed by Siemens or Google.
