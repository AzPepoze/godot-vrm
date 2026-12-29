#!/usr/bin/env bash
# Puts each binary from its own build into addons/vrm/bin. Fails when one is missing.
set -euo pipefail

readonly ARTIFACTS="${1:?usage: collect_binaries.sh <artifacts folder>}"
readonly BIN_DIR="addons/vrm/bin"
readonly TARGETS=(template_debug template_release)

collect() {
    local platform="$1" target="$2" name="$3"
    local source
    source=$(find "$ARTIFACTS/binary-$platform-$target-single" -name "$name" -print -quit)
    if [ -z "$source" ]; then
        echo "::error::$name is missing from the $platform $target build"
        return 1
    fi
    cp -r "$source" "$BIN_DIR/"
}

main() {
    local target
    rm -rf "$BIN_DIR"/libvrm_physics.*
    for target in "${TARGETS[@]}"; do
        collect linux "$target" "libvrm_physics.linux.$target.x86_64.so"
        collect windows "$target" "libvrm_physics.windows.$target.x86_64.dll"
        collect macos "$target" "libvrm_physics.macos.$target.framework"
    done
    find "$BIN_DIR" -name "libvrm_physics.*" -type f -exec sha256sum {} +
}

main
