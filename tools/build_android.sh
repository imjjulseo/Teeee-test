#!/usr/bin/env bash
# Builds a test APK (release template, signed with a test key) from the "Android" export preset. Linux (cloud session) or macOS.
# Usage (from the project root):
#   KEYSTORE=/path/appetiles-test.keystore bash tools/build_android.sh [output.apk]
# Needs: JDK 17+, apksigner + adb + zipalign (Ubuntu: apt-get install apksigner adb zipalign) and the Android export templates of the same Godot version.
# KEYSTORE: always use the same file. An APK signed with another key does not install over the old one, and removing the app deletes the save.
#   alias androiddebugkey, password android (KEYSTORE_USER / KEYSTORE_PASS to change). docs/mobile_build.md 1-5.
# RECORDS_URL: where the build sends its play records (the Apps Script web app of the sheet, docs/records_setup.md). Empty = records are off.
#   It is never written into the repository, which is public. RECORDS_GROUP: the group written on every row (테스터 / 팀원 / 개발).
# The working copy is not touched: it exports a clean copy of HEAD, stamped with the date and commit (shown on the settings debug button).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT_BIN:?set GODOT_BIN to the Godot binary}"
KEYSTORE="${KEYSTORE:?set KEYSTORE to the test keystore}"
OUTPUT="$(realpath -m "${1:-$ROOT/build/android/appetiles.apk}")"
# The signing tool cannot read a path with Korean letters in it: the export fails at the last step.
LC_ALL=C grep -q '[^ -~]' <<< "$OUTPUT" && { echo "use an English path and file name for the APK: $OUTPUT"; exit 1; }
JAVA_HOME="${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v javac || command -v java)")")")}"
for tool in apksigner adb zipalign; do
  command -v "$tool" >/dev/null || { echo "missing: $tool"; exit 1; }
done

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/sdk/platform-tools" "$WORK/sdk/build-tools/35.0.0" "$WORK/config/godot" "$(dirname "$OUTPUT")"
ln -s "$(command -v adb)" "$WORK/sdk/platform-tools/adb"
ln -s "$(command -v apksigner)" "$WORK/sdk/build-tools/35.0.0/apksigner"
ln -s "$(command -v zipalign)" "$WORK/sdk/build-tools/35.0.0/zipalign"
cat > "$WORK/config/godot/editor_settings-4.7.tres" <<CONFIG
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$WORK/sdk"
CONFIG

git -C "$ROOT" archive HEAD | tar -x -C "$WORK" --one-top-level=src
STAMP="$(TZ=Asia/Seoul date +%m%d-%H%M) $(git -C "$ROOT" rev-parse --short=7 HEAD)"
sed -i.bak "s|^config/name=|config/version=\"$STAMP\"\nconfig/name=|" "$WORK/src/project.godot"
rm "$WORK/src/project.godot.bak"
if [[ -n "${RECORDS_URL:-}" ]]; then
  [[ "$RECORDS_URL" =~ ^https://script\.google\.com/[A-Za-z0-9_/.-]+/exec$ ]] || { echo "RECORDS_URL must be the web app link that ends with /exec"; exit 1; }
  printf '\n[records]\n\nurl="%s"\ngroup="%s"\n' "$RECORDS_URL" "${RECORDS_GROUP:-테스터}" >> "$WORK/src/project.godot"
fi

export XDG_CONFIG_HOME="$WORK/config"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYSTORE"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="${KEYSTORE_USER:-androiddebugkey}"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${KEYSTORE_PASS:-android}"
"$GODOT" --headless --path "$WORK/src" --import > "$WORK/import.log" 2>&1 || true
rm -f "$OUTPUT"
"$GODOT" --headless --path "$WORK/src" --export-release Android "$OUTPUT" > "$WORK/export.log" 2>&1 || true
if [[ ! -f "$OUTPUT" ]] || ! apksigner verify "$OUTPUT" 2>/dev/null; then
  grep -E "ERROR|rror:" "$WORK/export.log" | head -20
  echo "Export failed"
  exit 1
fi
echo "Built: $OUTPUT ($STAMP, $(du -h "$OUTPUT" | cut -f1), records: $([[ -n "${RECORDS_URL:-}" ]] && echo "on, ${RECORDS_GROUP:-테스터}" || echo off))"
