#!/usr/bin/env bash
# Creates the upload key for Google Play, once. It proves that an update comes from you.
# The key and its password are stored outside of the project, so they can't end up on GitHub.
set -euo pipefail

KEYS="${ANDROID_KEY_FOLDER:-$HOME/.android-keys}/mosquito-hunter"
if [[ -e "$KEYS/upload.jks" ]]; then
	echo "The key already exists and was not changed: $KEYS"
	exit 0
fi
KEYTOOL="$(ls "${XDG_CACHE_HOME:-$HOME/.cache}"/mosquito-hunter-build/android/jdk-17*/bin/keytool 2>/dev/null | head -1 || true)"
KEYTOOL="${KEYTOOL:-$(command -v keytool || true)}"
if [[ -z "$KEYTOOL" ]]; then
	echo "Java is missing. Run ./local/build_android.sh apk first, it downloads Java."
	exit 1
fi

umask 077
mkdir -p "$KEYS"
head -c 24 /dev/urandom | base64 | tr -d '/+=\n' >"$KEYS/password.txt"
# The certificate is public, so it contains only the name of the app
"$KEYTOOL" -genkeypair -keystore "$KEYS/upload.jks" -storepass:file "$KEYS/password.txt" -alias upload \
	-keyalg RSA -keysize 4096 -validity 10000 -dname "CN=Muecken-Jaeger AR"
echo "Created: $KEYS"
echo "Now make a backup of this folder, for example in your password manager."
