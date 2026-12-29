#!/bin/bash
#
# lib.sh - Common functions for the build scripts
#
# Derived from fb2k-components-mac-suite, MIT License, (c) 2025 Jenda Legenda.
# See THIRD-PARTY-NOTICES.md.
#
# Source this file from the other scripts:
#   SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
#   source "$SCRIPT_DIR/lib.sh"
#
# Required variables (set before sourcing):
#   PROJECT_NAME - Component name (e.g., "foo_mini_playback_controls")
#
# Optional variables:
#   BUILD_CONFIG - Debug or Release (default: Release)
#

# Ensure PROJECT_NAME is set
if [ -z "$PROJECT_NAME" ]; then
    echo "Error: PROJECT_NAME must be set before sourcing lib.sh"
    exit 1
fi

# Paths
SCRIPT_DIR="${SCRIPT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
PROJECT_DIR="${PROJECT_DIR:-$(cd "$SCRIPT_DIR/.." && pwd)}"
BUILD_CONFIG="${BUILD_CONFIG:-Release}"

# foobar2000 v2 component paths
FOOBAR_COMPONENTS="$HOME/Library/foobar2000-v2/user-components"
COMPONENT_FOLDER="$FOOBAR_COMPONENTS/$PROJECT_NAME"

# Build output paths (local to project)
BUILD_DIR="$PROJECT_DIR/build"
COMPONENT_PATH="$BUILD_DIR/$BUILD_CONFIG/$PROJECT_NAME.component"
DEST_PATH="$COMPONENT_FOLDER/$PROJECT_NAME.component"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Print functions
print_status() {
    echo -e "${BLUE}==>${NC} $1"
}

print_success() {
    echo -e "${GREEN}==>${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}==>${NC} $1"
}

print_error() {
    echo -e "${RED}==>${NC} $1"
}

print_info() {
    echo -e "${CYAN}   ${NC} $1"
}

# Build the component into build/<config>/
# Usage: do_build [--clean]
do_build() {
    cd "$PROJECT_DIR" || { print_error "Cannot enter project directory: $PROJECT_DIR"; return 1; }

    # foobar2000 SDK: FB2K_SDK_PATH, or SDK-2025-03-07 in the repository root
    local sdk="${FB2K_SDK_PATH:-SDK-2025-03-07}"
    local libs=(
        "$sdk/foobar2000/SDK/build/Release/libfoobar2000_SDK.a"
        "$sdk/foobar2000/helpers/build/Release/libfoobar2000_SDK_helpers.a"
        "$sdk/foobar2000/foobar2000_component_client/build/Release/libfoobar2000_component_client.a"
        "$sdk/foobar2000/shared/build/Release/libshared.a"
        "$sdk/pfc/build/Release/libpfc-Mac.a"
    )
    local lib
    for lib in "${libs[@]}"; do
        if [ ! -f "$lib" ]; then
            print_error "Missing $lib - see \"Building from source\" in README.md"
            return 1
        fi
    done

    # Version from src/version.h (single source of truth)
    local version
    version="$(sed -n 's/.*_VERSION[[:space:]]*"\([^"]*\)".*/\1/p' src/version.h)"
    if [ -z "$version" ]; then
        print_error "No version found in src/version.h"
        return 1
    fi

    local target=(-arch arm64 -arch x86_64 -mmacosx-version-min=12.0)
    local flags=(
        "${target[@]}" -std=gnu++17 -fobjc-arc -g -Wall
        -isystem "$sdk" -isystem "$sdk/foobar2000" -isystem "$sdk/pfc"
    )
    if [ "$BUILD_CONFIG" = "Debug" ]; then
        flags+=(-O0)    # not DEBUG=1: that needs Debug builds of the SDK libraries
    else
        flags+=(-Os)
    fi

    if [ "$1" = "--clean" ]; then
        print_status "Cleaning build directory..."
        rm -rf "$BUILD_DIR"
    fi

    # Start from nothing, so a failed build never leaves an old component to install.
    local obj_dir="$BUILD_DIR/$BUILD_CONFIG/obj"
    rm -rf "$COMPONENT_PATH" "$obj_dir"
    mkdir -p "$COMPONENT_PATH/Contents/MacOS" "$obj_dir" || return 1

    print_status "Building $PROJECT_NAME $version ($BUILD_CONFIG)"

    # Compile all files at once, then show each file's messages in turn.
    local sources=(src/*/*.mm) pids=() objects=() failed=false i name
    for i in "${!sources[@]}"; do
        name="$(basename "${sources[$i]}" .mm)"
        objects+=("$obj_dir/$name.o")
        xcrun clang++ "${flags[@]}" -c "${sources[$i]}" -o "$obj_dir/$name.o" 2> "$obj_dir/$name.log" &
        pids+=($!)
    done
    for i in "${!sources[@]}"; do
        wait "${pids[$i]}" || failed=true
        cat "${objects[$i]%.o}.log" >&2
    done

    local binary="$COMPONENT_PATH/Contents/MacOS/$PROJECT_NAME"
    if [ "$failed" = true ] ||
       ! xcrun clang++ "${target[@]}" -bundle -dead_strip "${objects[@]}" "${libs[@]}" \
             -framework Cocoa -framework QuartzCore -framework Security -o "$binary" ||
       ! sed -e "s/\$(EXECUTABLE_NAME)/$PROJECT_NAME/" \
             -e "s/\$(MARKETING_VERSION)/$version/" \
             -e "s/\$(CURRENT_PROJECT_VERSION)/$version/" \
             Resources/Info.plist > "$COMPONENT_PATH/Contents/Info.plist" ||
       ! codesign --force --sign - "$COMPONENT_PATH"; then
        rm -rf "$COMPONENT_PATH"
        print_error "BUILD FAILED"
        return 1
    fi

    print_success "BUILD SUCCEEDED"
    print_info "Output: $COMPONENT_PATH"
    print_info "Size: $(du -h "$binary" | cut -f1 | tr -d ' ')"
    print_info "Architectures: $(lipo -archs "$binary")"
}

# Install the component to foobar2000
# Usage: do_install
do_install() {
    cd "$PROJECT_DIR"

    # Check if component exists
    if [ ! -d "$COMPONENT_PATH" ]; then
        print_error "Component not found at: $COMPONENT_PATH"
        print_error "Run build first"
        return 1
    fi

    # Create component folder if it doesn't exist
    if [ ! -d "$COMPONENT_FOLDER" ]; then
        print_status "Creating component directory..."
        mkdir -p "$COMPONENT_FOLDER"
    fi

    # Remove existing installation
    if [ -d "$DEST_PATH" ]; then
        print_status "Removing existing installation..."
        rm -rf "$DEST_PATH"
    fi

    # Copy component
    print_status "Installing component..."
    cp -R "$COMPONENT_PATH" "$DEST_PATH"

    # Clear macOS extended attributes and touch binary to invalidate dyld cache
    xattr -cr "$DEST_PATH" 2>/dev/null || true
    touch "$DEST_PATH/Contents/MacOS/$PROJECT_NAME" 2>/dev/null || true

    # Verify installation
    if [ -d "$DEST_PATH" ]; then
        print_success "Component installed successfully!"
        print_info "Location: $DEST_PATH"
        echo ""
        print_warning "Restart foobar2000 to load the component"
        return 0
    else
        print_error "Installation failed!"
        return 1
    fi
}

# Clean build artifacts
# Usage: do_clean
do_clean() {
    cd "$PROJECT_DIR"

    print_status "Cleaning $PROJECT_NAME..."

    if [ -d "$BUILD_DIR" ]; then
        rm -rf "$BUILD_DIR"
        print_success "Removed build directory"
    fi

    print_success "Clean complete"
}

# Parse common command line arguments
# Sets: BUILD_CONFIG, CLEAN_FIRST, INSTALL_AFTER
parse_build_args() {
    CLEAN_FIRST=false
    INSTALL_AFTER=false

    while [[ $# -gt 0 ]]; do
        case $1 in
            --debug)
                BUILD_CONFIG="Debug"
                shift
                ;;
            --release)
                BUILD_CONFIG="Release"
                shift
                ;;
            --clean)
                CLEAN_FIRST=true
                shift
                ;;
            --install)
                INSTALL_AFTER=true
                shift
                ;;
            --help|-h)
                return 1
                ;;
            *)
                print_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    # Re-compute paths with possibly updated BUILD_CONFIG
    COMPONENT_PATH="$BUILD_DIR/$BUILD_CONFIG/$PROJECT_NAME.component"

    return 0
}

# Parse install arguments
parse_install_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --config)
                if [ "$2" != "Debug" ] && [ "$2" != "Release" ]; then
                    print_error "Invalid --config value: $2 (must be Debug or Release)"
                    return 1
                fi
                BUILD_CONFIG="$2"
                shift 2
                ;;
            --help|-h)
                return 1
                ;;
            *)
                print_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    # Re-compute paths with possibly updated BUILD_CONFIG
    COMPONENT_PATH="$BUILD_DIR/$BUILD_CONFIG/$PROJECT_NAME.component"

    return 0
}
