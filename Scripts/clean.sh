#!/bin/bash
#
# clean.sh - Clean foo_jl_mini_playback_controls build artifacts
#
# Usage:
#   ./Scripts/clean.sh

set -e

# Component configuration
PROJECT_NAME="foo_jl_mini_playback_controls"

# Load common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
source "$SCRIPT_DIR/lib.sh"

# Run clean
do_clean
