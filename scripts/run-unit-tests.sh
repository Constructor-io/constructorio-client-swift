#!/usr/bin/env bash
# Runs the unit tests on the newest available iPhone simulator.
# The integration tests hit the live API, so they're skipped unless WITH_INTEGRATION=true.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SIM_ID="$(xcrun simctl list devices available | grep -E '^ +iPhone' | tail -n1 | grep -oE '[0-9A-F-]{36}')"
[ -n "$SIM_ID" ] || { echo "ERROR: no iPhone simulator available" >&2; exit 1; }
xcrun simctl bootstatus "$SIM_ID" -b >/dev/null

ARGS=(test -project AutocompleteClient.xcodeproj -scheme ConstructorAutocomplete
      -destination "platform=iOS Simulator,id=$SIM_ID" -quiet)
if [ "${WITH_INTEGRATION:-false}" != "true" ]; then
  for c in ConstructorIOIntegrationTests ConstructorIOQuizIntegrationTests; do
    ARGS+=("-skip-testing:AutocompleteClientTests/$c")
  done
fi
if xcodebuild "${ARGS[@]}"; then
  echo "** TEST SUCCEEDED **"
else
  echo "** TEST FAILED **" >&2
  exit 1
fi
