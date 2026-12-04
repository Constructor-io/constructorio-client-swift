#!/usr/bin/env bash
# Writes the SDK version into Info.plist and Constants.sdkVersion, then checks both agree.
#   Usage: scripts/set-version.sh X.Y.Z
# master keeps the 0.0.0 placeholder. The release workflow runs this on a detached
# release commit, so only the tagged commit (what SwiftPM resolves) has the real version.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

VERSION="${1:-}"; VERSION="${VERSION#v}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: version must be X.Y.Z (got '$VERSION')" >&2; exit 1; }

/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" AutocompleteClient/Info.plist
sed -i '' "s/^\( *static let sdkVersion = \)\".*\"/\1\"$VERSION\"/" AutocompleteClient/Constants/Constants.swift

"$(dirname "$0")/check-version.sh" "$VERSION"
