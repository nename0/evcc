#!/usr/bin/env bash
set -euo pipefail

site=${1:?site}
expected=${2:-}
[[ $site == wd || $site == oe ]] || exit 1
branch=my-deployment-$site
before=$(git rev-parse "origin/$branch")
echo "before=$before" >> "$GITHUB_OUTPUT"
if [[ -n $expected && $expected != "$before" ]]; then
    echo "Branch advanced since the push. Skipping superseded commit."
    exit 0
fi

# Keep fork tags out of upstream version selection.
git fetch --quiet --no-tags "${UPSTREAM:-https://github.com/evcc-io/evcc.git}" \
    'refs/tags/*:refs/tags/upstream/*'
releases=$(git tag -l 'upstream/*' | sed -nE 's|^upstream/([0-9]+\.[0-9]+\.[0-9]+)$|\1|p' | sort -Vr)
latest=${releases%%$'\n'*}
[[ -n $latest ]] || { echo "No upstream releases" >&2; exit 1; }
base=
while read -r version; do
    if git merge-base --is-ancestor "refs/tags/upstream/$version" "$before"; then
        base=$version
        break
    fi
done <<< "$releases"
[[ -n $base ]] || { echo "No upstream base for $branch" >&2; exit 1; }
old=refs/tags/upstream/$base
if [[ -n $(git rev-list --merges "$old..$before") ]]; then
    echo "Expected a linear deployment branch" >&2
    exit 1
fi

target=$latest
if [[ -n $expected ]]; then target=$base; fi
prefix=my-$site-$target-
revision=$(git tag -l "$prefix*" | sed -nE "s/^${prefix//./\\.}([1-9][0-9]*)$/\\1/p" | sort -n | tail -1)
if [[ -n $revision ]]; then
    previous=$prefix$revision
    if [[ -z $expected || $(git rev-parse "$previous^{commit}") == "$before" ]]; then
        echo "existing=$previous" >> "$GITHUB_OUTPUT"
        exit 0
    fi
fi
tag=$prefix$(( ${revision:-0} + 1 ))
echo "$branch: $base -> $target ($tag)"
git switch --quiet --detach "$before"
git config user.name 'evcc deployment automation'
git config user.email '26363498+nename0@users.noreply.github.com'
if [[ $base != "$target" ]]; then
    if ! git rebase --onto "refs/tags/upstream/$target" "$old"; then
        {
            printf 'Rebase of %s (%s) from %s to %s stopped.\n\n' "$branch" "$before" "$base" "$target"
            git show -s --format='Commit %H %s' REBASE_HEAD || true
            git diff --name-only --diff-filter=U
        } > ../conflict.txt
        git rebase --abort || true
        exit 1
    fi
fi
git merge-base --is-ancestor "refs/tags/upstream/$target" HEAD
git bundle create ../candidate.bundle HEAD "^refs/tags/upstream/$target"
{
    echo "tag=$tag"
    echo "commit=$(git rev-parse HEAD)"
} >> "$GITHUB_OUTPUT"
