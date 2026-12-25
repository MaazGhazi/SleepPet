#!/bin/bash
# Usage: screenshots.sh <path to .app> <output folder>
# Photographs each stage and screen on a small and a large watch simulator. Needs a Mac with Xcode.
set -euo pipefail
app=$1
out=$2
bundle=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$app/Info.plist")
mkdir -p "$out"

find_watch() { # first available simulator whose name matches the pattern
  xcrun simctl list devices available | grep -E "$1" | grep -oE '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}' | head -1 || true
}

photograph() { # <folder> <simulator id>
  local folder="$out/$1" watch=$2
  mkdir -p "$folder"
  xcrun simctl bootstatus "$watch" -b
  xcrun simctl install "$watch" "$app"

  shot() { # <name> <nights> <page>
    SIMCTL_CHILD_DOZY_DEMO_NIGHTS=$2 SIMCTL_CHILD_DOZY_PAGE=$3 \
      xcrun simctl launch --terminate-running-process "$watch" "$bundle"
    sleep 6
    xcrun simctl io "$watch" screenshot "$folder/$1.png"
  }
  shot 0-warmup 0 pet # the first launch is slow, so its picture is thrown away
  rm "$folder/0-warmup.png"
  shot 1-newborn 0 pet
  shot 2-first-night 1 pet
  shot 3-baby 3 pet
  shot 4-kid 10 pet
  shot 5-teen 20 pet
  shot 6-grown 32 pet
  shot 6-asleep 3 asleep
  shot 6-grown-asleep 32 asleep
  shot 7-last-night 10 night
  shot 8-settings 10 settings

  # A normal launch, which should ask for permission to read sleep.
  xcrun simctl launch --terminate-running-process "$watch" "$bundle"
  sleep 10
  xcrun simctl io "$watch" screenshot "$folder/9-first-launch.png"
  xcrun simctl shutdown "$watch"
}

xcrun simctl list devices available | grep -i watch || true
small=$(find_watch 'Watch SE.*40mm')
[ -n "$small" ] || small=$(find_watch 'Watch.*4[0-2]mm')
large=$(find_watch 'Watch Ultra')
[ -n "$large" ] || large=$(find_watch 'Watch.*4[4-9]mm')
[ -n "$small$large" ] || { echo "No watch simulators found"; exit 1; }
if [ -n "$small" ]; then photograph small "$small"; fi
if [ -n "$large" ]; then photograph large "$large"; fi
