#!/usr/bin/env bash
set -euo pipefail

title="[$SITE] Automatic evcc rebase failed"
issue=$(gh issue list --state open --search "in:title \"$title\"" --json number,title |
    jq -r --arg title "$title" '[.[] | select(.title == $title)][0].number // empty')
if [[ $1 == close ]]; then
    if [[ -n $issue ]]; then gh issue close "$issue"; fi
    exit 0
fi
{
    echo
    echo "Resolve the conflict locally on my-deployment-$SITE, push with --force-with-lease and rerun Update deployments."
    echo
    echo "[Workflow run]($GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID)"
    echo
    echo '🤖 Generated with [OpenAI Codex](https://openai.com/codex/)'
} >> conflict.txt
if [[ -n $issue ]]; then
    gh issue edit "$issue" --body-file conflict.txt
else
    gh issue create --title "$title" --body-file conflict.txt
fi
