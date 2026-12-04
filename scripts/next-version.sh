#!/usr/bin/env bash
# Prints the next release version, worked out from the highest vX.Y.Z tag.
#   Usage: scripts/next-version.sh <patch|minor|major|X.Y.Z>
# Needs the release tags locally (git fetch --tags). The source on master holds a 0.0.0
# placeholder, so the tags are the only record of what has been released.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BUMP="${1:-}"; BUMP="${BUMP#v}"

CURRENT="$(git tag --list 'v*' | sed -n 's/^v\([0-9]*\.[0-9]*\.[0-9]*\)$/\1/p' | sort -V | tail -n1)"
[ -n "$CURRENT" ] || { echo "ERROR: no vX.Y.Z tags found. Run 'git fetch --tags' first." >&2; exit 1; }
[[ "$CURRENT" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]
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
  || { echo "ERROR: $NEW must be higher than the latest release v$CURRENT" >&2; exit 1; }
if git rev-parse -q --verify "refs/tags/v$NEW" >/dev/null; then
  echo "ERROR: tag v$NEW already exists" >&2; exit 1
fi

echo "Latest release is v$CURRENT, next is v$NEW" >&2
echo "$NEW"
