#!/bin/bash
#
# package.sh - Pack the built component into dist/foo_jl_mini_playback_controls.fb2k-component
#
# Usage:
#   ./Scripts/build.sh && ./Scripts/package.sh

set -e

PROJECT_NAME="foo_jl_mini_playback_controls"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
source "$SCRIPT_DIR/lib.sh"

[ -d "$COMPONENT_PATH" ] || { print_error "Not built yet: $COMPONENT_PATH"; exit 1; }

STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT

# foobar2000 expects macOS binaries in a "mac" folder inside the archive.
mkdir -p "$STAGING/mac" "$PROJECT_DIR/dist"
cp -R "$COMPONENT_PATH" "$STAGING/mac/"
xattr -cr "$STAGING/mac"

# Debug symbols carry the full paths of the build machine, including the user name.
# Strip them, sign again (stripping breaks the signature), and refuse to pack leftovers.
STAGED="$STAGING/mac/$PROJECT_NAME.component"
strip -S "$STAGED/Contents/MacOS/$PROJECT_NAME"
codesign --force --sign - "$STAGED"
if LC_ALL=C /usr/bin/grep -rqa "/Users/" "$STAGED"; then
    print_error "The component still contains a home folder path, not packaging it"
    exit 1
fi

OUTPUT="$PROJECT_DIR/dist/$PROJECT_NAME.fb2k-component"
rm -f "$OUTPUT"
(cd "$STAGING" && zip -qrX "$OUTPUT" mac)
print_success "Created $OUTPUT"
