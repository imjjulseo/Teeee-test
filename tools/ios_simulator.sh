#!/usr/bin/env bash
# Opens the simulator build (SIMULATOR=1 tools/build_ios_ipa.sh) on one simulated iPhone or iPad and runs screen checks inside the app. macOS + Xcode.
# Usage: bash tools/ios_simulator.sh <appetiles.app> <output folder> "<device name>" ["<check> <argument>" ...]
# Output: <output folder>/<device>/start.png (first screen), <check>.log and the pictures the checks take.
# Every step has its own time limit: a simulator that hangs must not use up the whole run.
set -uo pipefail

APP="$1"; OUT="$2"; NAME="$3"; shift 3
CHECKS=("$@"); ID="com.appetiles.game"
DIR="$OUT/${NAME//[ ()]/_}"; mkdir -p "$DIR"
failed=0

say() { echo "$(date +%H:%M:%S) $*"; }
# <seconds> <command...>: stops the command when the time is up (macOS has no `timeout`).
limit() { perl -e 'alarm shift; exec @ARGV or exit 127' "$@"; }
give_up() { say "  FAIL $1"; tail -5 "$DIR/setup.log"; exit 1; }

# <check> <argument>: runs one tests/smoke script inside the app and waits for its last line.
run_check() {
  local log="$DIR/$1_$2.log"
  limit 170 xcrun simctl launch --console-pty --terminate-running-process "$DEVICE" "$ID" -s "res://tests/smoke/smoke_$1.gd" -- "$2" > "$log" 2>&1 &
  local pid=$!
  for _ in $(seq 1 160); do
    grep -q '^SMOKE\[' "$log" && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 1
  done
  limit 20 xcrun simctl terminate "$DEVICE" "$ID" >/dev/null 2>&1
  kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
  if grep -q '^SMOKE\[.*PASS' "$log"; then
    say "  ok   $1 $2"; grep -E "viewport|safe area:" "$log" | sort -u | head -4
  else
    say "  FAIL $1 $2"; grep -E "FAIL|ERROR|SMOKE" "$log" | head -8; tail -5 "$log"; failed=$((failed + 1))
  fi
}

DEVICE="$(limit 60 xcrun simctl list devices available | tee "$OUT/devices.txt" | grep -F "    $NAME (" | grep -oE '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}' | head -1)"  # the oldest iOS on this Mac: iOS 26 never finished starting on an Intel Mac (1/2)
if [[ -z "$DEVICE" ]]; then say "$NAME is not on this Mac. It has:"; grep -E "^--|iPhone|iPad" "$OUT/devices.txt"; exit 1; fi
say "$NAME: starting ($(grep -E "^-- iOS" "$OUT/devices.txt" | head -1))"
limit 540 xcrun simctl bootstatus "$DEVICE" -b > "$DIR/setup.log" 2>&1 || give_up "the simulator did not start"
say "  started"
limit 120 xcrun simctl install "$DEVICE" "$APP" >> "$DIR/setup.log" 2>&1 || give_up "the app did not install"
say "  installed"
limit 60 xcrun simctl launch "$DEVICE" "$ID" >> "$DIR/setup.log" 2>&1 || give_up "the app did not open"
sleep 20
limit 60 xcrun simctl io "$DEVICE" screenshot "$DIR/start.png" >> "$DIR/setup.log" 2>&1
# A blank screen has only a few colours.
limit 30 sips -Z 400 -s format bmp "$DIR/start.png" --out "$DIR/start.bmp" >/dev/null 2>&1
colours="$(python3 -c 'import sys; d=open(sys.argv[1],"rb").read()[54:]; print(len({d[i:i+3] for i in range(0,len(d)-3,4)}))' "$DIR/start.bmp" 2>/dev/null || echo 0)"
rm -f "$DIR/start.bmp"
if [[ "$colours" -gt 200 ]]; then say "  ok   first screen drawn ($colours colours)"; else say "  FAIL first screen is blank ($colours colours)"; failed=$((failed + 1)); fi
for check in "${CHECKS[@]}"; do run_check $check; done

data="$(limit 30 xcrun simctl get_app_container "$DEVICE" "$ID" data 2>/dev/null)"
[[ -n "$data" ]] && find "$data/Documents" -name '*.png' -exec cp {} "$DIR/" \;
limit 60 xcrun simctl shutdown "$DEVICE" >/dev/null 2>&1
say "$NAME: $failed failed"
[[ $failed -eq 0 ]]
