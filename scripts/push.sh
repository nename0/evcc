#!/usr/bin/env bash
set -euo pipefail

branch=refs/heads/my-deployment-$SITE
"$(dirname "$0")/candidate.sh"
git push --atomic --force-with-lease="$branch:$BEFORE" origin \
    "$COMMIT:$branch" "$COMMIT:refs/tags/$TAG"
