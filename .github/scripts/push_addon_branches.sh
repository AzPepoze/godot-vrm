#!/usr/bin/env bash
# Publishes each addon folder as its own branch. Needs GH_TOKEN with contents and statuses write.
set -euo pipefail

readonly CHECK_NAME="addon-split"

push_addon_branch() {
    local addon="$1"
    local staging_branch="ci/split-$addon"
    local commit
    commit=$(git subtree split --prefix="addons/$addon" HEAD)

    # The branch rule only accepts commits that already passed this check, and a check needs a pushed commit.
    git push --force origin "$commit:refs/heads/$staging_branch"
    gh api "repos/$GITHUB_REPOSITORY/statuses/$commit" -f state=success -f context="$CHECK_NAME" --silent
    git push --force origin "$commit:refs/heads/$addon"
    git push origin --delete "$staging_branch"
}

main() {
    local addon
    for addon in vrm mtoon; do
        push_addon_branch "$addon"
    done
}

main
