#!/usr/bin/env bash
# Sends a released version to the Godot Asset Library. A moderator there approves it.
# Usage: update_asset_library.sh <tag> | --check-login. Needs GODOT_ASSET_LIB_USER and GODOT_ASSET_LIB_PASSWORD.
set -euo pipefail

# ============================
# Config
# ============================

readonly TAG="${1:?usage: update_asset_library.sh <tag> | --check-login}"
readonly VERSION="${TAG#v}"
readonly ASSET_ID="${ASSET_ID:-5222}"
readonly API="${ASSET_LIBRARY_API:-https://godotengine.org/asset-library/api}"
readonly REPO_URL="https://github.com/AzPepoze/godot-vrm"
readonly DOWNLOAD_URL="$REPO_URL/releases/download/$TAG/godot-vrm-$TAG.zip"
# Links hold the tag, so moving a picture later does not break the published page.
readonly IMAGES_URL="https://media.githubusercontent.com/media/AzPepoze/godot-vrm/$TAG/docs/images"
readonly ICON="logo.png"
readonly PREVIEWS=(overview.png environment-collision-vrm0.png import-vrm1.png)

# ============================
# Helpers
# ============================

fail() {
    echo "::error::$1" >&2
    exit 1
}

# The body comes from stdin, so secrets never show up in the process list.
post() {
    local path="$1" answer
    answer=$(curl --silent --show-error --max-time 60 -H "Content-Type: application/json" --data @- "$API/$path")
    jq -e . >/dev/null 2>&1 <<<"$answer" || fail "The Asset Library gave no readable answer for $path"
    if jq -e 'has("error")' >/dev/null <<<"$answer"; then
        fail "The Asset Library refused $path: $(jq -r .error <<<"$answer")"
    fi
    echo "$answer"
}

get() {
    curl --silent --show-error --fail --max-time 60 "$API/$1"
}

check_links() {
    local link
    for link in "$DOWNLOAD_URL" "$IMAGES_URL/$ICON" "${PREVIEWS[@]/#/$IMAGES_URL/}"; do
        curl --silent --fail --location --head --max-time 60 --output /dev/null "$link" || fail "Link does not work: $link"
    done
}

log_in() {
    jq -n '{username: env.GODOT_ASSET_LIB_USER, password: env.GODOT_ASSET_LIB_PASSWORD}' | post login | jq -r .token
}

# An update that still waits for a moderator is changed instead of sending a second one.
find_waiting_edit() {
    get "asset/edit?asset=$ASSET_ID&status=new+in_review" | jq -r '.result[0].edit_id // empty'
}

# The library empties each field of a waiting update that is not sent again, so its other changes are kept here.
build_edit() {
    local current="$1"
    jq --arg version "$VERSION" --arg download "$DOWNLOAD_URL" --arg images "$IMAGES_URL" --arg icon "$ICON" '
        (if has("edit_id") then
            {title, description, category_id, godot_version, cost, browse_url, issues_url} | with_entries(select(.value != null))
        else {} end) + {
            token: env.ASSET_LIBRARY_TOKEN,
            version_string: $version,
            download_provider: "Custom",
            download_commit: $download,
            icon_url: "\($images)/\($icon)",
            previews: [
                [(.previews | sort_by(.preview_id | tonumber)), $ARGS.positional] | transpose[] | {
                    enabled: true,
                    type: "image",
                    link: "\($images)/\(.[1])",
                    thumbnail: "\($images)/\(.[1])"
                } + (if .[0].edit_preview_id then {edit_preview_id: .[0].edit_preview_id}
                    else {operation: "update", preview_id: .[0].preview_id} end)
            ]
        }' --args "${PREVIEWS[@]}" <<<"$current"
}

# ============================
# Entry point
# ============================

main() {
    if [ -z "${GODOT_ASSET_LIB_USER:-}" ] || [ -z "${GODOT_ASSET_LIB_PASSWORD:-}" ]; then
        echo "::warning::Asset Library not updated: its login is not set in the repository secrets"
        return
    fi
    if [ "$TAG" = "--check-login" ]; then
        log_in >/dev/null
        echo "::notice::The Asset Library login works"
        return
    fi

    [[ "$TAG" == v[0-9]* ]] || fail "Not a version tag: $TAG"

    local current path waiting sent
    path="asset/$ASSET_ID"
    current=$(get "$path")
    if [ "$(jq -r .version_string <<<"$current")" = "$VERSION" ]; then
        echo "The Asset Library already has $VERSION"
        return
    fi
    waiting=$(find_waiting_edit)
    if [ -n "$waiting" ]; then
        path="asset/edit/$waiting"
        current=$(get "$path")
        [ "$(jq -r .status <<<"$current")" = new ] || fail "A moderator is already looking at an older update, run this again after that: ${API%/api}/$path"
    fi
    [ "$(jq '.previews | length' <<<"$current")" -eq "${#PREVIEWS[@]}" ] || fail "The page does not have ${#PREVIEWS[@]} pictures any more, update PREVIEWS"
    check_links

    ASSET_LIBRARY_TOKEN=$(log_in)
    export ASSET_LIBRARY_TOKEN
    sent=$(build_edit "$current" | post "$path")
    echo "::notice::Sent $VERSION, a moderator has to approve it: ${API%/api}/$(jq -r .url <<<"$sent")"
}

main
