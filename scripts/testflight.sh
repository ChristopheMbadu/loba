#!/bin/bash
# Run on the release Mac with the team signed in under Xcode > Settings > Accounts.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
project="$root/ios/Loba.xcodeproj"
bundle_id="com.congolingo.loba"
# A unique directory keeps every signed archive available in Xcode Organizer.
archive_dir="$HOME/Library/Developer/Xcode/Archives/$(date +%Y-%m-%d)"
if [[ $# == 0 ]]; then
  mkdir -p "$archive_dir"
  archive="$archive_dir/CongoLingo-$(date +%H%M%S)-$$.xcarchive"
  xcodebuild -project "$project" -scheme Loba -configuration Release \
    -destination 'generic/platform=iOS' -archivePath "$archive" \
    -onlyUsePackageVersionsFromResolvedFile -allowProvisioningUpdates archive
elif [[ $# == 2 && "$1" == --archive ]]; then
  archive="$2"
else
  echo "Usage: $0 [--archive path/to/CongoLingo.xcarchive]" >&2
  exit 2
fi

plist="$archive/Info.plist"
plist_value() { /usr/libexec/PlistBuddy -c "Print :ApplicationProperties:$1" "$plist"; }
if [[ "$(plist_value CFBundleIdentifier)" != "$bundle_id" ]]; then
  echo "Expected a CongoLingo archive at $archive" >&2
  exit 1
fi
echo "Uploading CongoLingo $(plist_value CFBundleShortVersionString) ($(plist_value CFBundleVersion))"
echo "Archive for upload retries: $archive"
export_dir="$(mktemp -d "${TMPDIR:-/tmp}/congolingo-upload.XXXXXXXX")"
trap 'rm -rf "$export_dir"' EXIT
xcodebuild -exportArchive -archivePath "$archive" -exportPath "$export_dir" \
  -exportOptionsPlist "$root/ios/TestFlightExport.plist" -allowProvisioningUpdates
