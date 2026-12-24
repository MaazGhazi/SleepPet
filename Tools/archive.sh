#!/bin/bash
# Usage: archive.sh <build number> <output .xcarchive>
# Packages the release version. No Apple account is needed: the apps get a placeholder signature that
# carries their permissions, and Apple's real signature replaces it when the archive is exported.
set -euo pipefail
xcodebuild archive \
  -project SleepPet.xcodeproj \
  -scheme Dozy \
  -destination "generic/platform=iOS" \
  -archivePath "$2" \
  CURRENT_PROJECT_VERSION="$1" \
  CODE_SIGNING_ALLOWED=NO

phone="$2/Products/Applications/Dozy.app"
watch="$phone/Watch/Dozy Watch App.app"
codesign --force --sign - --entitlements SleepPet/SleepPet.entitlements "$watch"
codesign --force --sign - --entitlements Phone/Dozy.entitlements "$phone"
codesign --verify --deep --strict "$phone"
codesign -d --entitlements - --xml "$watch" 2>/dev/null | grep -q com.apple.developer.healthkit
codesign -d --entitlements - --xml "$phone" 2>/dev/null | grep -q com.apple.developer.game-center
for app in "$phone" "$watch"; do
  [ -f "$app/PrivacyInfo.xcprivacy" ]
  [ "$(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$app/Info.plist")" = "$1" ]
done
echo "Archive is ready"
