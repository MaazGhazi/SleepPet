#!/bin/bash
# Usage: walkthrough.sh <path to .app> <output folder>
# Films the app's demo tour in the watch simulator. Needs a Mac with Xcode.
set -euo pipefail
set -m # lets the recorder receive Ctrl-C, which is how it finishes the file
app=$1
out=$2
bundle=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$app/Info.plist")
mkdir -p "$out"
watch=$(xcrun simctl list devices available | grep -E 'Watch (Ultra|Series)' \
  | grep -oE '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}' | head -1 || true)
[ -n "$watch" ] || { echo "No watch simulator found"; exit 1; }
now() { python3 -c 'import time; print(time.time())'; }

xcrun simctl bootstatus "$watch" -b
xcrun simctl install "$watch" "$app"
marks="$(xcrun simctl get_app_container "$watch" "$bundle" data)/Documents/tour.txt"
# Opened once first, because the first launch is slow.
SIMCTL_CHILD_DOZY_DEMO_NIGHTS=0 xcrun simctl launch "$watch" "$bundle"
sleep 8

play() {
  rm -f "$marks"
  SIMCTL_CHILD_DOZY_DEMO_NIGHTS=0 SIMCTL_CHILD_DOZY_TOUR=1 \
    xcrun simctl launch --terminate-running-process "$watch" "$bundle"
}
finished() { grep -q ' end$' "$marks" 2>/dev/null; }

xcrun simctl io "$watch" recordVideo --codec=h264 --force "$out/raw.mp4" 2> "$out/recorder.log" &
recorder=$!
for _ in $(seq 60); do grep -q "Recording started" "$out/recorder.log" && break; sleep 0.5; done
now > "$out/started.txt"
play
for _ in $(seq 150); do finished && break; sleep 1; done
kill -INT "$recorder" 2>/dev/null || true
for _ in $(seq 30); do kill -0 "$recorder" 2>/dev/null || break; sleep 1; done
kill -9 "$recorder" 2>/dev/null || true
cp "$marks" "$out/marks.txt" || true
cat "$out/recorder.log" "$out/marks.txt" || true
ls -l "$out"

# If this simulator can't record video, photograph the tour as fast as possible instead.
if [ ! -f "$out/raw.mp4" ] || [ "$(stat -f%z "$out/raw.mp4")" -lt 50000 ]; then
  echo "No usable recording; taking frames instead"
  mkdir -p "$out/frames"
  play
  for _ in $(seq 600); do
    xcrun simctl io "$watch" screenshot --type=jpeg "$out/frames/$(now).jpg" 2>/dev/null || true
    finished && break
  done
  cp "$marks" "$out/marks.txt"
fi
xcrun simctl shutdown "$watch"
