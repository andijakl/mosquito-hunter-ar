#!/usr/bin/env bash
# Builds the Android app from the same project as the web version.
#   ./local/build_android.sh apk    Test version, to install directly on a phone
#   ./local/build_android.sh aab    For Google Play, signed with your upload key (local/android_key.sh)
# The first run downloads Godot, Java and the Android SDK (about 1.5 GB) to ~/.cache/mosquito-hunter-build.
# This accepts the license of the Android SDK: https://developer.android.com/studio/terms
set -euo pipefail

FORMAT="${1:-}"
if [[ "$FORMAT" != apk && "$FORMAT" != aab ]]; then
	sed -n '2,6s/^# \?//p' "$0"
	exit 1
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(sed -n 's/^godot_version="\(.*\)"/\1/p' "$ROOT/project.godot")"
VERSION="${VERSION:-4.5.2-stable}"
BASE="${XDG_CACHE_HOME:-$HOME/.cache}/mosquito-hunter-build"
CACHE="$BASE/$VERSION"
TOOLS="$BASE/android"
URL="https://github.com/godotengine/godot/releases/download/$VERSION"
GODOT="$CACHE/Godot_v${VERSION}_linux.x86_64"
TEMPLATE="$CACHE/android_source.zip"
JDK="$TOOLS/jdk-17.0.21.1+2"
SDK="$TOOLS/sdk"
COMPILE_SDK=36
BUILD_TOOLS=35.0.1

KEYS="${ANDROID_KEY_FOLDER:-$HOME/.android-keys}/mosquito-hunter"
if [[ "$FORMAT" == aab && ! -f "$KEYS/upload.jks" ]]; then
	echo "There is no upload key yet. Create it once: ./local/android_key.sh"
	exit 1
fi

if ! python3 "$ROOT/local/fixes.py"; then
	echo "Not built. Restore the fixes first: python3 local/fixes.py --apply"
	exit 1
fi

# --- Tools, only downloaded once ---

download() { # URL, file, SHA-256
	curl -fL --progress-bar -o "$2.part" "$1"
	echo "$3  $2.part" | sha256sum -c --quiet -
	mv "$2.part" "$2"
}

mkdir -p "$CACHE" "$TOOLS"
if [[ ! -x "$GODOT" ]]; then
	echo "Downloading Godot $VERSION (70 MB)..."
	(
		cd "$CACHE"
		curl -fL --progress-bar -O "$URL/Godot_v${VERSION}_linux.x86_64.zip"
		curl -fsSL -O "$URL/SHA512-SUMS.txt"
		grep " Godot_v${VERSION}_linux.x86_64.zip\$" SHA512-SUMS.txt | sha512sum -c -
		python3 -m zipfile -e "Godot_v${VERSION}_linux.x86_64.zip" .
		chmod +x "$GODOT"
	)
fi
if [[ ! -f "$TEMPLATE" ]]; then
	echo "Downloading the Android build template (200 MB)..."
	python3 "$ROOT/local/fetch_template.py" "$URL/Godot_v${VERSION}_export_templates.tpz" "$TEMPLATE"
fi
if [[ ! -x "$JDK/bin/java" ]]; then
	echo "Downloading Java 17 (185 MB)..."
	download "https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz" \
		"$TOOLS/jdk17.tar.gz" 0b0ac5eab6db6abaec68c9913bcddb31321e5da411c45073d520d9c125e6f7b4
	tar -C "$TOOLS" -xzf "$TOOLS/jdk17.tar.gz"
fi
export JAVA_HOME="$JDK" ANDROID_HOME="$SDK" ANDROID_USER_HOME="$TOOLS/user" GRADLE_USER_HOME="$TOOLS/gradle"
export PATH="$JDK/bin:$PATH"
if [[ ! -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ]]; then
	echo "Downloading the Android command line tools (160 MB)..."
	download "https://dl.google.com/android/repository/commandlinetools-linux-13114758_latest.zip" \
		"$TOOLS/cmdline-tools.zip" 7ec965280a073311c339e571cd5de778b9975026cfcbe79f2b1cdcb1e15317ee
	mkdir -p "$SDK/cmdline-tools"
	unzip -q "$TOOLS/cmdline-tools.zip" -d "$SDK/cmdline-tools"
	mv "$SDK/cmdline-tools/cmdline-tools" "$SDK/cmdline-tools/latest"
fi
if [[ ! -d "$SDK/platforms/android-$COMPILE_SDK" || ! -d "$SDK/build-tools/$BUILD_TOOLS" || ! -d "$SDK/platform-tools" ]]; then
	echo "Downloading the Android SDK..."
	(yes || true) | "$SDK/cmdline-tools/latest/bin/sdkmanager" --licenses >/dev/null
	"$SDK/cmdline-tools/latest/bin/sdkmanager" "platform-tools" "platforms;android-$COMPILE_SDK" "build-tools;$BUILD_TOOLS" >/dev/null
fi

# --- Temporary Android project ---

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP:?}"' EXIT
mkdir -p "$TMP/project/android/build" "$TMP/home/godot"
tar -C "$ROOT" --exclude=./build --exclude=./videos --exclude=./local --exclude=./docs --exclude=./.godot --exclude=./.git -cf - . | tar -C "$TMP/project" -xf -
python3 "$ROOT/local/android/prepare.py" "$TMP/project" "$FORMAT"

unzip -q "$TEMPLATE" -d "$TMP/project/android/build"
chmod +x "$TMP/project/android/build/gradlew"
touch "$TMP/project/android/build/.gdignore"
echo "${VERSION/-/.}" >"$TMP/project/android/.build_version"
# Google Play requires a newer Android version than the default of Godot 4.5
sed -i "s/^\( *compileSdk *: *\)[0-9]*/\1$COMPILE_SDK/" "$TMP/project/android/build/config.gradle"
echo "android.suppressUnsupportedCompileSdk=$COMPILE_SDK" >>"$TMP/project/android/build/gradle.properties"
grep -q "compileSdk *: *$COMPILE_SDK" "$TMP/project/android/build/config.gradle"
# Our camera plugin is compiled together with the app
cp -r "$ROOT/local/android/java/"* "$TMP/project/android/build/src/"
MANIFEST="$TMP/project/android/build/AndroidManifest.xml"
# The game also works without a camera. Otherwise, Google Play hides it on devices that have none.
# Godot 4.5 doesn't know the new back navigation of Android 16, there the back button would leave the app.
sed -i -e 's#^    <application$#    <uses-feature android:name="android.hardware.camera" android:required="false" />\n\n&\n        android:enableOnBackInvokedCallback="false"#' \
	-e 's#^    </application>#        <meta-data android:name="org.godotengine.plugin.v2.ArCamera"\n            android:value="io.github.andijakl.arcamera.ArCameraPlugin" />\n&#' "$MANIFEST"
grep -q 'android.hardware.camera"' "$MANIFEST"
grep -q 'ArCameraPlugin' "$MANIFEST"
grep -q 'enableOnBackInvokedCallback' "$MANIFEST"

cat >"$TMP/home/godot/editor_settings-${VERSION%.*}.tres" <<EOF
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JDK"
export/android/android_sdk_path = "$SDK"
EOF

if [[ "$FORMAT" == aab ]]; then
	GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYS/upload.jks"
	GODOT_ANDROID_KEYSTORE_RELEASE_USER="upload"
	GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$KEYS/password.txt")"
else
	GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$TOOLS/test.jks"
	GODOT_ANDROID_KEYSTORE_RELEASE_USER="test"
	GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="only-for-testing"
	if [[ ! -f "$TOOLS/test.jks" ]]; then
		keytool -genkeypair -keystore "$TOOLS/test.jks" -storepass only-for-testing -alias test \
			-keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Test" 2>/dev/null
	fi
fi
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_RELEASE_USER GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
export XDG_DATA_HOME="$TMP/home" XDG_CONFIG_HOME="$TMP/home" XDG_CACHE_HOME="$TMP/home"

echo "Importing assets..."
timeout 300 "$GODOT" --headless --path "$TMP/project" --import >"$TMP/import.log" 2>&1 || true

echo "Building the app, this takes a few minutes..."
OUT="$TMP/mosquito-hunter-ar.$FORMAT"
if ! timeout 1500 "$GODOT" --headless --path "$TMP/project" --export-release Android "$OUT" >"$TMP/log" 2>&1 \
	|| grep -qE 'SCRIPT ERROR|Parse Error' "$TMP/log" || [[ ! -s "$OUT" ]]; then
	mkdir -p "$ROOT/build" && cp "$TMP/log" "$ROOT/build/android.log"
	grep -E 'ERROR|Error|error:|FAILED|went wrong' -A3 "$TMP/log" | head -40 || true
	echo "Build failed, complete log: build/android.log"
	exit 1
fi

mkdir -p "$ROOT/build/android"
touch "$ROOT/build/.gdignore"
NAME="mosquito-hunter-ar-$(cat "$ROOT/local/android/version.txt").$FORMAT"
cp "$OUT" "$ROOT/build/android/$NAME"
echo "Done: build/android/$NAME ($(du -h "$OUT" | cut -f1))"
