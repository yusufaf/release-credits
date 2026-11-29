#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source=SCRIPTDIR/../credits.sh
source ../credits.sh

fail=0
check() {
    if [[ $2 == "$3" ]]; then
        echo "ok   $1"
    else
        echo "FAIL $1"; echo "  want: $(printf '%q' "$3")"; echo "  got:  $(printf '%q' "$2")"
        fail=1
    fi
}

notes=$(cat quizaroni-v0.7.0.md)

EXCLUDE=''
check 'contributors: PR authors in order, once each, no bots, no @ts-ignore' \
    "$(contributors <<<"$notes" | paste -sd ' ')" \
    'yusufaf TariQMah mamoun123121314 ZiadtahaM rishav-raj-genx'

EXCLUDE='yusufaf ZiadtahaM'
check 'contributors: EXCLUDE drops listed logins' \
    "$(contributors <<<"$notes" | paste -sd ' ')" \
    'TariQMah mamoun123121314 rishav-raj-genx'
EXCLUDE=''

check 'contributors: empty notes give nothing' "$(contributors <<<'')" ''

check 'new_contributors: four first-timers' \
    "$(new_contributors <<<"$notes" | wc -l | tr -d ' ')" '4'

check 'join_mentions: one'   "$(join_mentions a)" '@a'
check 'join_mentions: two'   "$(join_mentions a b)" '@a and @b'
check 'join_mentions: three' "$(join_mentions a b c)" '@a, @b and @c'

tags=$'v0.6.4
v0.7.0
v0.10.0
web-v9.0.0
api-v1.0.0
v0.7.0-rc.1
v0.6.10'
check 'pick_previous: numeric order, other components ignored' "$(pick_previous v0.7.0 <<<"$tags")" 'v0.6.10'
check 'pick_previous: stable release skips prereleases' "$(pick_previous v0.7.0 <<<$'v0.6.4
v0.7.0-rc.1')" 'v0.6.4'
check 'pick_previous: prerelease counts from earlier prerelease' "$(pick_previous v0.7.0-rc.2 <<<$'v0.6.4
v0.7.0-rc.1')" 'v0.7.0-rc.1'
mono=$'sfn-diagram-v1.2.0
sfn-diagram-react-v1.4.0
sfn-diagram-v1.1.9
v3.0.0'
check 'pick_previous: component prefix does not match a longer component' "$(pick_previous sfn-diagram-v1.3.0 <<<"$mono")" 'sfn-diagram-v1.2.0'
check 'pick_previous: no v in tags' "$(pick_previous rym-1.2.0 <<<$'rym-1.1.0
rym-1.10.0')" 'rym-1.1.0'
check 'pick_previous: first release of a component gives nothing' "$(pick_previous rym-v1.0.0 <<<"$mono")" ''

EXCLUDE=''
check 'contributors: Copilot and ghost are left out'     "$(contributors <<<$'* a by @Copilot in https://x
* b by @ghost in https://x
* c by @me in https://x')" 'me'

exit $fail
