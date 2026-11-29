#!/usr/bin/env bash
# Usage: credits.sh <tag>
# Needs GH_TOKEN and GH_REPO. Optional: EXCLUDE (space-separated logins),
# DRY_RUN=true to print the new body instead of saving it.
# Sourcing this file only defines the functions, so the tests can call them.
set -euo pipefail

MARKER='<!-- release-credits -->'

# Reads GitHub-generated release notes on stdin. Prints each contributor login
# once, in order of first appearance, one per line, without the leading "@".
# Leaves out bots (logins ending in "[bot]") and every login in $EXCLUDE.
contributors() {
    # Only GitHub writes " by @login in https://", so commit-title text such as
    # "@ts-ignore" is never mistaken for a login.
    sed -nE 's#^\* .* by @([A-Za-z0-9-]+(\[bot\])?) in https://.*#\1#p' |
        awk -v exclude="${EXCLUDE:-}" '
            BEGIN { n = split(exclude, list, " "); for (i = 1; i <= n; i++) skip[tolower(list[i])] = 1 }
            /\[bot\]$/ || skip[tolower($0)] || seen[tolower($0)]++ { next }
            { print }'
}

# Reads GitHub-generated release notes on stdin and prints the
# "made their first contribution" lines, without bots.
new_contributors() {
    sed -n '/^## New Contributors/,/^$/p' | grep '^\* @' | grep -vF '[bot]' || true
}

# "@a", "@a and @b", "@a, @b and @c"
join_mentions() {
    local -a logins=("$@")
    local n=${#logins[@]} out='' i
    for ((i = 0; i < n; i++)); do
        if ((i == 0)); then
            out="@${logins[i]}"
        elif ((i == n - 1)); then
            out+=" and @${logins[i]}"
        else
            out+=", @${logins[i]}"
        fi
    done
    printf '%s' "$out"
}

# The previous release of the same component: same text before the version
# ("web-" for web-v1.2.3, "" for v1.2.3), created before this release.
previous_tag() {
    local tag=$1 created=$2 prefix
    prefix=$(sed -E 's/v?[0-9]+\.[0-9]+\.[0-9]+.*$//' <<<"$tag")
    gh api --paginate "repos/$GH_REPO/releases?per_page=100" |
        jq -rs --arg p "$prefix" --arg tag "$tag" --arg created "$created" '
            add
            | map(select(
                (.draft | not)
                and .tag_name != $tag
                and .created_at < $created
                and (.tag_name | startswith($p))
                and (.tag_name[($p | length):] | test("^v?[0-9]+\\.[0-9]+\\.[0-9]+(-.+)?$"))))
            | sort_by(.created_at) | last | .tag_name // empty'
}

main() {
    local tag=$1 release body created prev notes
    local -a logins
    release=$(gh api "repos/$GH_REPO/releases/tags/$tag")
    body=$(jq -r '.body // ""' <<<"$release")
    created=$(jq -r .created_at <<<"$release")

    if grep -qF "$MARKER" <<<"$body"; then
        echo "$tag already has a contributors section"
        return 0
    fi

    prev=$(previous_tag "$tag" "$created")
    notes=$(gh api -X POST "repos/$GH_REPO/releases/generate-notes" \
        -f tag_name="$tag" ${prev:+-f previous_tag_name="$prev"} --jq .body)

    mapfile -t logins < <(contributors <<<"$notes")
    if ((${#logins[@]} == 0)); then
        echo "$tag: no contributors to credit"
        return 0
    fi

    local section first_timers
    section="$MARKER"$'\n'"### Contributors"$'\n\n'"Thanks to $(join_mentions "${logins[@]}") for contributing to this release!"
    first_timers=$(new_contributors <<<"$notes")
    if [[ -n $first_timers ]]; then
        section+=$'\n\n'"#### New Contributors"$'\n\n'"$first_timers"
    fi

    local new_body="${body%$'\n'}"$'\n\n'"$section"$'\n'
    if [[ ${DRY_RUN:-false} == true ]]; then
        printf '%s' "$new_body"
    else
        gh release edit "$tag" --notes-file - <<<"$new_body" >/dev/null
        echo "$tag: credited ${#logins[@]} contributor(s) (since ${prev:-the first commit})"
    fi
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
