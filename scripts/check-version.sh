#!/usr/bin/env bash
# Fails unless the SDK version is the same everywhere it is stored.
#   Usage: scripts/check-version.sh [expected-version]
# The version lives in AutocompleteClient/Info.plist (CFBundleShortVersionString) and in
# Constants.sdkVersion, which is what the SDK sends in the `c` request parameter.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

PLIST_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' AutocompleteClient/Info.plist)"
CODE_VERSION="$(sed -n 's/^ *static let sdkVersion = "\(.*\)".*/\1/p' AutocompleteClient/Constants/Constants.swift)"

[ -n "$CODE_VERSION" ] || { echo "ERROR: couldn't read Constants.sdkVersion" >&2; exit 1; }
[ "$PLIST_VERSION" = "$CODE_VERSION" ] || {
  echo "ERROR: Info.plist ($PLIST_VERSION) and Constants.sdkVersion ($CODE_VERSION) disagree" >&2; exit 1; }
if [ -n "${1:-}" ] && [ "$1" != "$PLIST_VERSION" ]; then
  echo "ERROR: expected version $1 but the code says $PLIST_VERSION" >&2; exit 1
fi
echo "Version is consistent: $PLIST_VERSION"
