#!/bin/sh
set -eu

: "${GITHUB_TOKEN:?set GITHUB_TOKEN in .env}"
schedule=${DISPATCH_SCHEDULE:-/schedule}

field_matches() {
    [ "$1" = "*" ] && return 0
    for value in $(echo "$1" | tr , ' '); do
        [ "$value" -eq "$2" ] && return 0
    done
    return 1
}

dispatch() {
    if curl -fsS -o /dev/null --max-time 30 -X POST \
        -H "Accept: application/vnd.github+json" \
        -H "Authorization: Bearer $GITHUB_TOKEN" \
        -H "X-GitHub-Api-Version: 2022-11-28" \
        -d "{\"ref\":\"$2\"}" \
        "https://api.github.com/repos/$1/actions/workflows/$3/dispatches"; then
        echo "$(date -u +%FT%TZ) dispatched $3 on $1@$2"
    else
        echo "$(date -u +%FT%TZ) failed to dispatch $3 on $1@$2" >&2
    fi
}

scheduled_jobs() {
    grep -Ev '^[[:space:]]*(#|$)' "$schedule" || true
}

echo "dispatching on this schedule (UTC):"
scheduled_jobs

while :; do
    sleep $((60 - $(date +%s) % 60))
    set -- $(date -u '+%M %H')
    now_minute=$1 now_hour=$2
    scheduled_jobs | while read -r minute hour repository ref workflow; do
        if field_matches "$minute" "$now_minute" && field_matches "$hour" "$now_hour"; then
            dispatch "$repository" "$ref" "$workflow"
        fi
    done
done
