#!/usr/bin/env bash
set -euo pipefail

[[ $SITE == wd || $SITE == oe ]]
[[ $TAG =~ ^my-$SITE-([0-9]+\.[0-9]+\.[0-9]+)-[1-9][0-9]*$ ]]
base=${BASH_REMATCH[1]}
git fetch -q --no-tags "${UPSTREAM:-https://github.com/evcc-io/evcc.git}" "refs/tags/$base"
git update-ref "refs/tags/$base" FETCH_HEAD
upstream=$(git rev-parse 'FETCH_HEAD^{commit}')
git fetch -q --no-tags ../candidate.bundle HEAD
[[ $(git rev-parse FETCH_HEAD) == "$COMMIT" ]]
git merge-base --is-ancestor "$upstream" "$COMMIT"
