#!/usr/bin/env bash
# Builds ConstructorAutocomplete.xcframework (iOS device + iOS Simulator) and zips it.
#   Usage: scripts/build-xcframework.sh
#          IPHONEOS_DEPLOYMENT_TARGET=16.0 scripts/build-xcframework.sh   # choose the minimum iOS version
#          (default: the project's setting; 15.0 on Xcode 27 and later, which reject anything lower)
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

# The project currently targets iOS 11.0, which Xcode 27 and later reject.
# Thus, the script will fail if it's run with Xcode 27 or later without adjusting the deployment target.
# This raises the minimum target version for this build only. Set IPHONEOS_DEPLOYMENT_TARGET to choose your own.
XCODE_MAJOR="$(xcodebuild -version | awk 'NR==1 { split($2, v, "."); print v[1] }')"
DEPLOYMENT_TARGET_ARGS=()
if [[ -n "${IPHONEOS_DEPLOYMENT_TARGET:-}" ]]; then
  DEPLOYMENT_TARGET_ARGS=("IPHONEOS_DEPLOYMENT_TARGET=$IPHONEOS_DEPLOYMENT_TARGET")
elif (( XCODE_MAJOR >= 27 )); then
  DEPLOYMENT_TARGET_ARGS=("IPHONEOS_DEPLOYMENT_TARGET=15.0")
fi

archive() { # <destination> <archive path>
  echo "Archiving for $1..."
  xcodebuild archive -quiet \
    -project AutocompleteClient.xcodeproj -scheme "$NAME" -configuration Release \
    -destination "$1" -archivePath "$2" \
    SKIP_INSTALL=NO BUILD_LIBRARY_FOR_DISTRIBUTION=YES CODE_SIGNING_ALLOWED=NO \
    ${DEPLOYMENT_TARGET_ARGS[@]+"${DEPLOYMENT_TARGET_ARGS[@]}"}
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

PLIST="$XCFRAMEWORK/ios-arm64/$NAME.framework/Info.plist"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST")"
MIN_IOS="$(/usr/libexec/PlistBuddy -c 'Print :MinimumOSVersion' "$PLIST")"
echo
echo "Built $NAME $VERSION (minimum iOS $MIN_IOS)"
echo "  $XCFRAMEWORK"
echo "  $ZIP"
