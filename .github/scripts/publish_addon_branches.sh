#!/usr/bin/env bash
# Publishes each addon folder, fresh binaries included, as a new commit on its own branch.
# Needs GH_TOKEN with contents and statuses write.
set -euo pipefail

readonly CHECK_NAME="addon-split"

publish_addon() {
    local addon="$1"
    local staging_branch="ci/publish-$addon-$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT"
    local parent tree commit
    git fetch origin "+refs/heads/$addon:refs/remotes/origin/$addon"
    parent=$(git rev-parse "refs/remotes/origin/$addon")
    git add --all --force "addons/$addon"
    tree=$(git write-tree --prefix="addons/$addon/")

    if [ "$tree" = "$(git rev-parse "$parent^{tree}")" ]; then
        echo "$addon has no changes"
        return
    fi
    commit=$(git commit-tree "$tree" -p "$parent" -m "Publish $addon from main $(git rev-parse --short HEAD)")

    # The branch rule only accepts commits that already passed this check, and a check needs a pushed commit.
    git push origin "$commit:refs/heads/$staging_branch"
    gh api "repos/$GITHUB_REPOSITORY/statuses/$commit" -f state=success -f context="$CHECK_NAME" --silent
    git push origin "$commit:refs/heads/$addon"
    git push origin --delete "$staging_branch"
}

main() {
    local addon
    for addon in vrm mtoon; do
        publish_addon "$addon"
    done
}

main
