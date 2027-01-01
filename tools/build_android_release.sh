#!/usr/bin/env bash
# Build a signed release APK for the "Android" export preset.
#
# Usage:
#   tools/build_android_release.sh [--bump] [--version-name NAME]
#
# Signing credentials are read from the standard Godot environment variables:
#   GODOT_ANDROID_KEYSTORE_RELEASE_PATH   (default: ~/.android-keys/tycoop-release.jks)
#   GODOT_ANDROID_KEYSTORE_RELEASE_USER   (default: tycoop)
#   GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD (prompted silently if unset)
# They are never written to the repo. See docs/RELEASE.md.
#
# Options:
#   --bump                increment version/code in export_presets.cfg before exporting
#   --version-name NAME   also set version/name in export_presets.cfg
#
# Requirements (see docs/RELEASE.md):
#   - Godot 4.8 editor binary in PATH (or GODOT_BIN=...)
#   - Godot 4.8 export templates installed (android_release.apk)
#   - Android SDK with platform-tools, platforms;android-36, build-tools;36.1.0
#     configured in Godot Editor Settings (export/android/android_sdk_path)
#   - JDK 17+ configured in Godot Editor Settings (export/android/java_sdk_path)
#   - a release keystore

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PRESET="${ANDROID_PRESET:-Android}"
GODOT_BIN="${GODOT_BIN:-godot}"
OUT_DIR="${OUT_DIR:-$ROOT/build}"
BUILD_DIR="$OUT_DIR/android"
PRESET_FILE="$ROOT/export_presets.cfg"

BUMP=0
VERSION_NAME_OVERRIDE=""

die() { echo "error: $*" >&2; exit 1; }
info() { echo "[release] $*"; }

usage() {
	sed -n '2,28p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
	case "$1" in
		--bump) BUMP=1 ;;
		--version-name)
			[ $# -ge 2 ] || die "--version-name needs a value"
			VERSION_NAME_OVERRIDE="$2"
			shift
			;;
		-h|--help) usage; exit 0 ;;
		*) die "unknown option: $1 (try --help)" ;;
	esac
	shift
done

[ -f "$PRESET_FILE" ] || die "missing export_presets.cfg"
grep -q "^name=\"$PRESET\"$" "$PRESET_FILE" || die "export preset \"$PRESET\" not found in export_presets.cfg"

# --- optional version edits -------------------------------------------------
if [ "$BUMP" -eq 1 ]; then
	code="$(grep -m1 '^version/code=' "$PRESET_FILE" | cut -d= -f2)"
	case "$code" in ''|*[!0-9]*) die "version/code in export_presets.cfg is not a number: '$code'" ;; esac
	new_code=$((code + 1))
	sed -i "s/^version\/code=.*/version\/code=${new_code}/" "$PRESET_FILE"
	info "version/code: $code -> $new_code"
fi
if [ -n "$VERSION_NAME_OVERRIDE" ]; then
	sed -i "s/^version\/name=.*/version\/name=\"${VERSION_NAME_OVERRIDE}\"/" "$PRESET_FILE"
	info "version/name -> $VERSION_NAME_OVERRIDE"
fi

VERSION_NAME="$(grep -m1 '^version/name=' "$PRESET_FILE" | cut -d'"' -f2)"
VERSION_CODE="$(grep -m1 '^version/code=' "$PRESET_FILE" | cut -d= -f2)"
[ -n "$VERSION_NAME" ] || die "could not read version/name from export_presets.cfg"
[ -n "$VERSION_CODE" ] || die "could not read version/code from export_presets.cfg"
GIT_SHA="$(git rev-parse --short HEAD 2>/dev/null || echo nogit)"
OUT_FILE="$BUILD_DIR/tycoop-v${VERSION_NAME}-b${VERSION_CODE}-${GIT_SHA}.apk"

# --- prerequisites ----------------------------------------------------------
command -v "$GODOT_BIN" >/dev/null 2>&1 || die "godot binary not found (set GODOT_BIN=/path/to/godot)"
GODOT_VERSION="$("$GODOT_BIN" --version 2>/dev/null | head -1)"
case "$GODOT_VERSION" in
	4.8.*) ;;
	*) die "Godot 4.8 required, found: ${GODOT_VERSION:-unknown}" ;;
esac
TPL_VERSION="${GODOT_VERSION%%.official*}" # e.g. 4.8.stable
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
TPL_DIR="$DATA_HOME/godot/export_templates/$TPL_VERSION"
[ -f "$TPL_DIR/android_release.apk" ] || die "missing Android export templates in $TPL_DIR
  Download Godot_v4.8-stable_export_templates.tpz and extract templates/ into $TPL_DIR (see docs/RELEASE.md)."

EDITOR_SETTINGS="${XDG_CONFIG_HOME:-$HOME/.config}/godot/editor_settings-4.8.tres"
tres_get() {
	[ -f "$EDITOR_SETTINGS" ] || return 0
	sed -n "s|^$1 = \"\(.*\)\"\$|\1|p" "$EDITOR_SETTINGS" | head -1
}
SDK_PATH="$(tres_get 'export/android/android_sdk_path')"
JAVA_PATH="$(tres_get 'export/android/java_sdk_path')"
[ -n "$SDK_PATH" ] && [ -d "$SDK_PATH" ] || die "Godot Editor Settings export/android/android_sdk_path is missing or invalid ('$SDK_PATH').
  Set it to your Android SDK folder (see docs/RELEASE.md)."
[ -d "$SDK_PATH/platform-tools" ] || die "Android SDK at $SDK_PATH has no platform-tools (run sdkmanager, see docs/RELEASE.md)."
[ -d "$SDK_PATH/platforms/android-36" ] || die "Android SDK at $SDK_PATH is missing platforms;android-36 (see docs/RELEASE.md)."
[ -d "$SDK_PATH/build-tools/36.1.0" ] || die "Android SDK at $SDK_PATH is missing build-tools;36.1.0 (see docs/RELEASE.md)."
[ -n "$JAVA_PATH" ] && [ -d "$JAVA_PATH" ] || die "Godot Editor Settings export/android/java_sdk_path is missing or invalid ('$JAVA_PATH')."
command -v keytool >/dev/null 2>&1 || [ -x "$JAVA_PATH/bin/keytool" ] || die "keytool not found"

# --- signing credentials ----------------------------------------------------
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-$HOME/.android-keys/tycoop-release.jks}"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="${GODOT_ANDROID_KEYSTORE_RELEASE_USER:-tycoop}"
[ -f "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ] || die "release keystore not found: $GODOT_ANDROID_KEYSTORE_RELEASE_PATH
  Create one once with keytool (see docs/RELEASE.md) or point GODOT_ANDROID_KEYSTORE_RELEASE_PATH to it."
if [ -z "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-}" ]; then
	[ -t 0 ] || die "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD is empty (required in non-interactive runs)"
	read -r -s -p "Keystore password for ${GODOT_ANDROID_KEYSTORE_RELEASE_USER}: " GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
	echo
	export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
fi
[ -n "$GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD" ] || die "keystore password is empty"
KEYTOOL_BIN="keytool"
if ! command -v keytool >/dev/null 2>&1; then
	KEYTOOL_BIN="$JAVA_PATH/bin/keytool"
fi
"$KEYTOOL_BIN" -list -keystore "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" \
	-alias "$GODOT_ANDROID_KEYSTORE_RELEASE_USER" \
	-storepass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD >/dev/null 2>&1 \
	|| die "keystore check failed (path/alias/password). Keystore: $GODOT_ANDROID_KEYSTORE_RELEASE_PATH, alias: $GODOT_ANDROID_KEYSTORE_RELEASE_USER"

# --- export -----------------------------------------------------------------
mkdir -p "$BUILD_DIR"
rm -f "$OUT_FILE"
info "Godot $GODOT_VERSION, preset \"$PRESET\", version $VERSION_NAME ($VERSION_CODE), sha $GIT_SHA"
info "warming import cache..."
"$GODOT_BIN" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
info "exporting release APK to $OUT_FILE ..."
"$GODOT_BIN" --headless --path "$ROOT" --export-release "$PRESET" "$OUT_FILE"

[ -s "$OUT_FILE" ] || die "export did not produce $OUT_FILE"

# --- verify -----------------------------------------------------------------
SIZE="$(wc -c < "$OUT_FILE" | tr -d ' ')"
info "APK built: $OUT_FILE (${SIZE} bytes)"
if [ -x "$SDK_PATH/build-tools/36.1.0/apksigner" ]; then
	"$SDK_PATH/build-tools/36.1.0/apksigner" verify --verbose "$OUT_FILE" | grep -E "^Verifies|^Verified using" || true
elif command -v apksigner >/dev/null 2>&1; then
	apksigner verify --verbose "$OUT_FILE" | grep -E "^Verifies|^Verified using" || true
else
	"$KEYTOOL_BIN" -printcert -jarfile "$OUT_FILE" | grep -E "Owner:|SHA256:" | head -4 || true
fi
if command -v sha256sum >/dev/null 2>&1; then
	sha256sum "$OUT_FILE"
fi
info "done."
