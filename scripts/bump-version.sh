#!/usr/bin/env bash
# Bumps the SDK version in Info.plist and Constants.sdkVersion, and prints the new version.
#   Usage: scripts/bump-version.sh <patch|minor|major|X.Y.Z>
# Needs the existing release tags (git fetch --tags) to refuse a version that's already released.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BUMP="${1:-}"; BUMP="${BUMP#v}"
INFO_PLIST="AutocompleteClient/Info.plist"
CONSTANTS="AutocompleteClient/Constants/Constants.swift"

"$(dirname "$0")/check-version.sh" >&2
CURRENT="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$INFO_PLIST")"
[[ "$CURRENT" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]] || { echo "ERROR: current version '$CURRENT' isn't X.Y.Z" >&2; exit 1; }
MAJOR="${BASH_REMATCH[1]}"; MINOR="${BASH_REMATCH[2]}"; PATCH="${BASH_REMATCH[3]}"

case "$BUMP" in
  patch) NEW="$MAJOR.$MINOR.$((PATCH + 1))" ;;
  minor) NEW="$MAJOR.$((MINOR + 1)).0" ;;
  major) NEW="$((MAJOR + 1)).0.0" ;;
  *)
    [[ "$BUMP" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: use patch, minor, major or X.Y.Z (got '$BUMP')" >&2; exit 1; }
    NEW="$BUMP" ;;
esac

[ "$(printf '%s\n%s\n' "$CURRENT" "$NEW" | sort -V | tail -n1)" = "$NEW" ] && [ "$NEW" != "$CURRENT" ] \
  || { echo "ERROR: $NEW must be higher than the current version $CURRENT" >&2; exit 1; }
if git rev-parse -q --verify "refs/tags/v$NEW" >/dev/null; then
  echo "ERROR: tag v$NEW already exists" >&2; exit 1
fi

/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $NEW" "$INFO_PLIST"
sed -i '' "s/^\( *static let sdkVersion = \)\".*\"/\1\"$NEW\"/" "$CONSTANTS"

"$(dirname "$0")/check-version.sh" "$NEW" >&2
echo "$NEW"
