#!/usr/bin/env bash
# Opens the simulator build (SIMULATOR=1 tools/build_ios_ipa.sh) on simulated iPhones and runs some screen checks inside the app. macOS + Xcode.
# Usage: bash tools/ios_simulator.sh <appetiles.app> <output folder>
# Output per device: start.png (first screen), <check>.log and the pictures the checks take.
set -uo pipefail

APP="$1"; OUT="$2"; ID="com.appetiles.game"
DEVICES=("iPhone 17 Pro" "iPhone 17 Pro Max" "iPhone 16e" "iPad (A16)")
CHECKS=("layout plain" "input swipe" "tutorial rule" "menu swipe" "lesson gardener")
mkdir -p "$OUT"
xcrun simctl list devices available > "$OUT/devices.txt"
failed=0; opened=0

# <device id> <folder> <check name> <argument>: runs one tests/smoke script inside the app and waits for its last line.
run_check() {
  local log="$2/$3_$4.log"
  xcrun simctl launch --console-pty --terminate-running-process "$1" "$ID" -s "res://tests/smoke/smoke_$3.gd" -- "$4" > "$log" 2>&1 &
  local pid=$!
  for _ in $(seq 1 90); do
    grep -q '^SMOKE\[' "$log" && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 1
  done
  xcrun simctl terminate "$1" "$ID" >/dev/null 2>&1
  wait "$pid" 2>/dev/null
  if grep -q '^SMOKE\[.*PASS' "$log"; then echo "  ok   $3 $4"; else echo "  FAIL $3 $4"; grep -E "FAIL|ERROR|SMOKE" "$log" | head -8; failed=$((failed + 1)); fi
}

for name in "${DEVICES[@]}"; do
  device="$(grep -F "    $name (" "$OUT/devices.txt" | grep -oE '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}' | tail -1)"
  [[ -n "$device" ]] || { echo "$name: not installed here, skipped"; continue; }
  echo "$name"
  dir="$OUT/${name//[ ()]/_}"; mkdir -p "$dir"
  xcrun simctl bootstatus "$device" -b > "$dir/boot.log" 2>&1 || { echo "  FAIL boot"; failed=$((failed + 1)); continue; }
  xcrun simctl install "$device" "$APP" || { echo "  FAIL install"; failed=$((failed + 1)); continue; }
  xcrun simctl launch "$device" "$ID" --log > "$dir/start.log" 2>&1
  sleep 12
  xcrun simctl io "$device" screenshot "$dir/start.png" >/dev/null 2>&1
  opened=$((opened + 1))
  for check in "${CHECKS[@]}"; do run_check "$device" "$dir" $check; done
  shots="$(xcrun simctl get_app_container "$device" "$ID" data)/Documents"
  find "$shots" -name '*.png' -exec cp {} "$dir/" \;
  xcrun simctl shutdown "$device" >/dev/null 2>&1
done
echo "simulator: $opened devices opened, $failed failed"
[[ $opened -gt 0 && $failed -eq 0 ]]
