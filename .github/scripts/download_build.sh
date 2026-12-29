#!/usr/bin/env bash
# Downloads the binaries that "Build and Update Binaries" already made for a commit.
# Usage: download_build.sh <commit> <folder>. Needs GH_TOKEN.
set -euo pipefail

readonly COMMIT="${1:?usage: download_build.sh <commit> <folder>}"
readonly FOLDER="${2:?usage: download_build.sh <commit> <folder>}"
readonly WORKFLOW="build_bin.yml"

main() {
    local run
    run=$(gh run list --workflow "$WORKFLOW" --commit "$COMMIT" --status success --limit 1 --json databaseId --jq '.[0].databaseId // empty')
    if [ -z "$run" ]; then
        echo "::error::No finished build for $COMMIT. Wait for \"Build and Update Binaries\" to turn green on this commit, then re-run this job"
        exit 1
    fi
    echo "Using the binaries from run $run"
    gh run download "$run" --pattern 'binary-*' --dir "$FOLDER"
}

main
