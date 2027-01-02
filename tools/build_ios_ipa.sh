#!/usr/bin/env bash
# Builds an iPhone app file (.ipa) without an Apple developer account. macOS + Xcode (or the GitHub Mac, .github/workflows/ios.yml).
# Usage (from the project root):
#   bash tools/build_ios_ipa.sh [output.ipa]
#   SIMULATOR=1 bash tools/build_ios_ipa.sh [output.app]   # app for the iPhone simulator of Xcode, with tests/ inside (debug)
# The .ipa is NOT signed: an iPhone only runs signed apps, so it has to be signed while installing (docs/mobile_build.md 2-6).
# RECORDS_URL / RECORDS_GROUP: same as tools/build_android.sh. Empty = records are off. Never commit the URL (public repository).
# The working copy is not touched: it exports a clean copy of HEAD, stamped with the date and commit.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SIMULATOR="${SIMULATOR:-}"
OUTPUT="${1:-$ROOT/build/ios/appetiles.$([[ -n "$SIMULATOR" ]] && echo app || echo ipa)}"
[[ "$(uname)" == "Darwin" ]] || { echo "iPhone apps can only be built on macOS with Xcode"; exit 1; }
command -v xcodebuild >/dev/null || { echo "missing: Xcode"; exit 1; }
[[ -x "$GODOT" ]] || { echo "Godot not found: $GODOT (set GODOT_BIN)"; exit 1; }
mkdir -p "$(dirname "$OUTPUT")"
OUTPUT="$(cd "$(dirname "$OUTPUT")" && pwd)/$(basename "$OUTPUT")"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/src" "$WORK/out"
git -C "$ROOT" archive HEAD | tar -x -C "$WORK/src"
cd "$WORK/src"

# The name under the icon comes from config/name on iOS (Android has its own field). Changing it only in this copy keeps the save folder on other systems.
STAMP="$(TZ=Asia/Seoul date +%m%d-%H%M) $(git -C "$ROOT" rev-parse --short=7 HEAD)"
STAMP="$STAMP" perl -pi -e 's|^config/name=.*|config/version="$ENV{STAMP}"\nconfig/name="Appetiles"|' project.godot
# Godot refuses to export without a team ID. This one is a placeholder: the app is signed later with the ID of whoever installs it.
perl -pi -e 's|^application/app_store_team_id=""|application/app_store_team_id="ABCDE12345"|; s|^application/export_project_only=.*|application/export_project_only=true|' export_presets.cfg
if [[ -n "${RECORDS_URL:-}" ]]; then
  [[ "$RECORDS_URL" =~ ^https://script\.google\.com/[A-Za-z0-9_/.-]+/exec$ ]] || { echo "RECORDS_URL must be the web app link that ends with /exec"; exit 1; }
  printf '\n[records]\n\nurl="%s"\ngroup="%s"\n' "$RECORDS_URL" "${RECORDS_GROUP:-테스터}" >> project.godot
fi

KIND=release; CONFIGURATION=Release; SDK=iphoneos; DESTINATION="generic/platform=iOS"
if [[ -n "$SIMULATOR" ]]; then
  KIND=debug; CONFIGURATION=Debug; SDK=iphonesimulator; DESTINATION="generic/platform=iOS Simulator"
  # The engine's simulator library holds x86_64 code only, so this app needs an Intel Mac.
  # The simulator has no real Metal device for the mobile renderer, and the screen checks (tests/smoke) run inside the app.
  perl -pi -e 's|^renderer/rendering_method=.*|renderer/rendering_method="gl_compatibility"|' project.godot
  perl -pi -e 's|^exclude_filter="tests/\*, |exclude_filter="|' export_presets.cfg
fi

"$GODOT" --headless --path . --import > "$WORK/import.log" 2>&1 || true
"$GODOT" --headless --path . "--export-$KIND" iOS "$WORK/out/appetiles.ipa" > "$WORK/export.log" 2>&1 || true
if [[ ! -d "$WORK/out/appetiles.xcodeproj" ]]; then
  grep -E "ERROR|rror:" "$WORK/export.log" | head -20
  echo "Export failed (no Xcode project)"; exit 1
fi
if ! xcodebuild -project "$WORK/out/appetiles.xcodeproj" -scheme appetiles -configuration "$CONFIGURATION" -sdk "$SDK" \
    -destination "$DESTINATION" -derivedDataPath "$WORK/derived" ${SIMULATOR:+ARCHS=x86_64} \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build > "$WORK/xcode.log" 2>&1; then
  grep -v "warning:" "$WORK/xcode.log" | grep -E "error:|ld:|Undefined|not found" | head -20
  tail -5 "$WORK/xcode.log"
  echo "Xcode build failed"; exit 1
fi
APP="$WORK/derived/Build/Products/$CONFIGURATION-$SDK/appetiles.app"
[[ -d "$APP" ]] || { echo "no app at $APP"; exit 1; }

# What ended up inside (read back from the built app, not from the settings).
for key in CFBundleDisplayName CFBundleIdentifier CFBundleShortVersionString MinimumOSVersion DTSDKName; do
  echo "  $key: $(/usr/libexec/PlistBuddy -c "Print :$key" "$APP/Info.plist" 2>/dev/null)"
done
echo "  program: $(lipo -archs "$APP/appetiles"), game data: $(du -h "$APP/appetiles.pck" | cut -f1), icons: $(ls "$APP" | grep -c '^AppIcon')"

rm -rf "$OUTPUT"
if [[ -n "$SIMULATOR" ]]; then
  cp -R "$APP" "$OUTPUT"
else
  mkdir "$WORK/Payload" && cp -R "$APP" "$WORK/Payload/"
  (cd "$WORK" && zip -qr "$OUTPUT" Payload)
fi
echo "Built: $OUTPUT ($STAMP, $(du -sh "$OUTPUT" | cut -f1), records: $([[ -n "${RECORDS_URL:-}" ]] && echo "on, ${RECORDS_GROUP:-테스터}" || echo off))"
