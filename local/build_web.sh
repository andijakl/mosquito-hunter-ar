#!/usr/bin/env bash
# Builds the web version into build/web. Downloads the matching Godot version on first use.
# Use --force to build even if fixes are missing.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(sed -n 's/^godot_version="\(.*\)"/\1/p' "$ROOT/project.godot")"
VERSION="${VERSION:-4.5.2-stable}"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/mosquito-hunter-build/$VERSION"
URL="https://github.com/godotengine/godot/releases/download/$VERSION"
GODOT="$CACHE/Godot_v${VERSION}_linux.x86_64"
TEMPLATE="$CACHE/web_nothreads_release.zip"

if ! python3 "$ROOT/local/fixes.py" && [[ "${1:-}" != "--force" ]]; then
	echo "Not built. Restore the fixes first: python3 local/fixes.py --apply"
	exit 1
fi

mkdir -p "$CACHE"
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
	echo "Downloading the web export template (9 MB)..."
	python3 "$ROOT/local/fetch_template.py" "$URL/Godot_v${VERSION}_export_templates.tpz" "$TEMPLATE"
fi

# Export from a temporary copy, so that the project itself stays unchanged
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP:?}"' EXIT
mkdir "$TMP/project" "$TMP/out" "$TMP/godot"
tar -C "$ROOT" --exclude=./build --exclude=./videos --exclude=./local --exclude=./.godot --exclude=./.git -cf - . | tar -C "$TMP/project" -xf -
sed -i "s#^custom_template/release=.*#custom_template/release=\"$TEMPLATE\"#" "$TMP/project/export_presets.cfg"

export XDG_DATA_HOME="$TMP/godot" XDG_CONFIG_HOME="$TMP/godot" XDG_CACHE_HOME="$TMP/godot"
# Without the import cache (.godot), fonts and images have to be imported before the export.
# Errors about missing imports are normal here, so only the export is checked.
echo "Importing assets..."
timeout 300 "$GODOT" --headless --path "$TMP/project" --import >"$TMP/import.log" 2>&1 || true

echo "Exporting..."
if ! timeout 300 "$GODOT" --headless --path "$TMP/project" --export-release Web "$TMP/out/index.html" >"$TMP/log" 2>&1 \
	|| grep -qE 'SCRIPT ERROR|Parse Error' "$TMP/log" || [[ ! -s "$TMP/out/index.pck" ]]; then
	grep -E 'ERROR|Error' -A3 "$TMP/log" | head -40 || true
	echo "Export failed, build/web was not changed."
	exit 1
fi

# Outside of Pillowfort, scores and settings are saved in the browser
cp "$ROOT/local/pillowfort_bridge.js" "$TMP/out/"
sed -i 's#</head>#<script src="pillowfort_bridge.js"></script>\n\t</head>#' "$TMP/out/index.html"
if ! grep -q 'pillowfort_bridge.js' "$TMP/out/index.html"; then
	echo "Could not add pillowfort_bridge.js to index.html, build/web was not changed."
	exit 1
fi

# Icon for the browser tab and the home screen of the phone, instead of the Godot logo
cp "$ROOT/assets/sprites/icon_mosquito.png" "$TMP/out/index.icon.png"
cp "$ROOT/assets/sprites/icon_mosquito.png" "$TMP/out/index.apple-touch-icon.png"

# The licenses require that their texts are part of the published version
mkdir "$TMP/out/licenses"
cp "$ROOT/LICENSE" "$ROOT/LICENSES.txt" "$ROOT/THIRD-PARTY.txt" "$ROOT/assets/fonts/OFL.txt" "$TMP/out/licenses/"

# Google Play requires a public privacy policy for the Android app
cp "$ROOT/docs/privacy.html" "$TMP/out/"

mkdir -p "$ROOT/build/web"
touch "$ROOT/build/.gdignore" # Godot must not import the exported files
cp -r "$TMP/out/"* "$ROOT/build/web/"
echo "Done: build/web"
echo "Start:  python3 -m http.server 8060 --bind 127.0.0.1 --directory $ROOT/build/web"
echo "Open:   http://localhost:8060"
