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

exit $fail
