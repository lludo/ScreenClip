#!/bin/bash
# Integrity verification alone can succeed even when the app fails its own designated
# requirement. Test that requirement explicitly so a stale signing identity blocks release.
set -euo pipefail
app="${1:?Usage: bash scripts/verify-signing-requirement.sh APP}"
codesign --verify --deep --strict "$app"
requirements=$(codesign --display --requirements - "$app")
# Ad-hoc signatures display their synthesized requirement with a leading "# ".
requirement=$(printf '%s\n' "$requirements" | sed -n -e 's/^designated => //p' -e 's/^# designated => //p')
if [[ -z "$requirement" ]]; then
    printf '%s\n' "No designated signing requirement found: $app" >&2
    exit 1
fi
if ! codesign --verify --strict --test-requirement "=$requirement" "$app"; then
    printf '%s\n' 'The app does not satisfy its own designated signing requirement. Re-sign without preserving requirements before publishing.' >&2
    exit 1
fi
