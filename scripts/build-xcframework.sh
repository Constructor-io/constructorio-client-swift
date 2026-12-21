#!/usr/bin/env bash
# Builds ConstructorAutocomplete.xcframework (iOS device + iOS Simulator) and zips it.
#   Usage: scripts/build-xcframework.sh
#   Output: build/ConstructorAutocomplete.xcframework and build/ConstructorAutocomplete.xcframework.zip
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

NAME="ConstructorAutocomplete"
OUT_DIR="build"
WORK_DIR="$OUT_DIR/xcframework-temp"
XCFRAMEWORK="$OUT_DIR/$NAME.xcframework"
ZIP="$XCFRAMEWORK.zip"

rm -rf "$WORK_DIR" "$XCFRAMEWORK" "$ZIP"
mkdir -p "$WORK_DIR"

archive() { # <destination> <archive path>
  echo "Archiving for $1..."
  xcodebuild archive -quiet \
    -project AutocompleteClient.xcodeproj -scheme "$NAME" -configuration Release \
    -destination "$1" -archivePath "$2" \
    SKIP_INSTALL=NO BUILD_LIBRARY_FOR_DISTRIBUTION=YES CODE_SIGNING_ALLOWED=NO
}

archive "generic/platform=iOS" "$WORK_DIR/ios.xcarchive"
archive "generic/platform=iOS Simulator" "$WORK_DIR/sim.xcarchive"

echo "Creating $XCFRAMEWORK..."
xcodebuild -create-xcframework \
  -framework "$WORK_DIR/ios.xcarchive/Products/Library/Frameworks/$NAME.framework" \
  -framework "$WORK_DIR/sim.xcarchive/Products/Library/Frameworks/$NAME.framework" \
  -output "$XCFRAMEWORK"

# ditto keeps the bundle layout (and any symlinks) intact, the way Xcode expects it
ditto -c -k --sequesterRsrc --keepParent "$XCFRAMEWORK" "$ZIP"
rm -rf "$WORK_DIR"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$XCFRAMEWORK/ios-arm64/$NAME.framework/Info.plist")"
echo
echo "Built $NAME $VERSION"
echo "  $XCFRAMEWORK"
echo "  $ZIP"
echo "  SHA-256: $(shasum -a 256 "$ZIP" | cut -d' ' -f1)"
